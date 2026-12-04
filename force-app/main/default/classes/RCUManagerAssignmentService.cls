/**
* @description Assigns the RCU (FCU) Manager on the loan application together with the underwriter.
*
*              RCU Required (FCU_Required__c) is sent by FOS. When it is true, the RCU Manager of the loan's branch
*              (User_Branch_Mapping__c, Type = FCU Manager, active) must be set on the loan, and the manager (Edit) and
*              the branch RCU Executives (Read) added to the loan team. When RCU Required is false no RCU task is created,
*              so no RCU Manager is needed and nothing is done here.
*
*              This was done only by the record-triggered flow FCU_Field_Update_Flow. That flow does not start when
*              Primary_Applicant__c, Interest_rate__c or Sherlock_Integration_Status__c change in the same save, which is
*              the case for the FOS update at Sanction / Deviation (RCU Required = true is sent along with the loan data,
*              and the underwriter is assigned in the same transaction). So the RCU Manager was never assigned.
*              This class does the same assignment from the loan trigger, independent of those flow entry conditions.
*              When no active RCU Manager is mapped for the branch nothing is done here; the flow keeps marking RCU as
*              Skipped in that case.
* @testClass RCUManagerAssignmentServiceTest
**/
public without sharing class RCUManagerAssignmentService {

    public static final String UB_TYPE_MANAGER = 'FCU Manager';
    public static final String UB_TYPE_EXECUTIVE = 'FCU Executives';
    public static final String TEAM_ROLE_MANAGER = 'FCU Manager';
    public static final String TEAM_ROLE_EXECUTIVE = 'FCU Executives';

    /** Same record types as the RCU manager assignment in FCU_Field_Update_Flow. */
    private static final Set<String> RCU_RECORD_TYPES = new Set<String>{ 'OneApp', 'Vehicle_Loan' };

    /** Loans already handled in this transaction (the manager update re-fires the trigger). */
    private static Set<Id> processedLoanIds = new Set<Id>();

    /**
     * @description Called from LoanTriggerHandler.afterUpdate.
     * @param newLoans Trigger.new
     * @param oldLoans Trigger.oldMap
     */
    public static void assignRcuManagers(List<Opportunity> newLoans, Map<Id, Opportunity> oldLoans) {
        try {
            List<Opportunity> loans = getLoansNeedingManager(newLoans, oldLoans);
            if (!loans.isEmpty()) {
                assign(loans);
            }
        } catch (Exception ex) {
            // never block the FOS / underwriter save because of the RCU manager assignment
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
        }
    }

    /**
     * @description Loans where RCU is required, not skipped, the RCU Manager is still blank and something relevant
     *              changed in this save (RCU Required set, underwriter assigned, stage / sub stage / branch changed).
     * @param newLoans
     * @param oldLoans
     * @return List<Opportunity>
     */
    @TestVisible
    private static List<Opportunity> getLoansNeedingManager(List<Opportunity> newLoans, Map<Id, Opportunity> oldLoans) {
        List<Opportunity> result = new List<Opportunity>();
        if (newLoans == null || oldLoans == null) {
            return result;
        }
        Set<Id> rcuRecordTypeIds = getRcuRecordTypeIds();
        for (Opportunity loan : newLoans) {
            Opportunity oldLoan = oldLoans.get(loan.Id);
            if (oldLoan == null || processedLoanIds.contains(loan.Id)
                || !rcuRecordTypeIds.contains(loan.RecordTypeId)
                || loan.FCU_Required__c != true
                || loan.FCU_Skipped__c == true
                || loan.FCU_Manager__c != null
                || loan.Branch__c == null) {
                continue;
            }
            Boolean relevantChange = loan.FCU_Required__c != oldLoan.FCU_Required__c
                || loan.Credit_Approver__c != oldLoan.Credit_Approver__c
                || loan.StageName != oldLoan.StageName
                || loan.Sub_Stage__c != oldLoan.Sub_Stage__c
                || loan.Branch__c != oldLoan.Branch__c;
            if (relevantChange) {
                result.add(loan);
            }
        }
        return result;
    }

    /**
     * @description Sets FCU_Manager__c from the branch mapping and rebuilds the RCU loan team members,
     *              same as FCU_Field_Update_Flow (manager = Edit, RCU executives = Read).
     * @param loans
     */
    private static void assign(List<Opportunity> loans) {
        Set<Id> branchIds = new Set<Id>();
        for (Opportunity loan : loans) {
            branchIds.add(loan.Branch__c);
        }
        Map<Id, Id> managerByBranch = new Map<Id, Id>();
        Map<Id, List<Id>> executivesByBranch = new Map<Id, List<Id>>();
        for (User_Branch_Mapping__c mapping : [SELECT Id, Branch__c, User__c, Type__c
                                               FROM User_Branch_Mapping__c
                                               WHERE Branch__c IN :branchIds
                                               AND Type__c IN (:UB_TYPE_MANAGER, :UB_TYPE_EXECUTIVE)
                                               AND Is_Active__c = true
                                               AND User__c != null
                                               AND User__r.IsActive = true
                                               WITH SYSTEM_MODE
                                               ORDER BY CreatedDate ASC]) {
            if (mapping.Type__c == UB_TYPE_MANAGER) {
                if (!managerByBranch.containsKey(mapping.Branch__c)) {
                    managerByBranch.put(mapping.Branch__c, mapping.User__c);
                }
            } else {
                if (!executivesByBranch.containsKey(mapping.Branch__c)) {
                    executivesByBranch.put(mapping.Branch__c, new List<Id>());
                }
                executivesByBranch.get(mapping.Branch__c).add(mapping.User__c);
            }
        }

        List<Opportunity> loansToUpdate = new List<Opportunity>();
        List<OpportunityTeamMember> teamToInsert = new List<OpportunityTeamMember>();
        Set<Id> assignedLoanIds = new Set<Id>();
        for (Opportunity loan : loans) {
            Id managerId = managerByBranch.get(loan.Branch__c);
            if (managerId == null) {
                // no active RCU Manager for the branch: RCU is marked Skipped by FCU_Field_Update_Flow
                continue;
            }
            processedLoanIds.add(loan.Id);
            assignedLoanIds.add(loan.Id);
            loansToUpdate.add(new Opportunity(Id = loan.Id, FCU_Manager__c = managerId));
            teamToInsert.add(new OpportunityTeamMember(OpportunityId = loan.Id, UserId = managerId,
                                                       TeamMemberRole = TEAM_ROLE_MANAGER, OpportunityAccessLevel = 'Edit'));
            if (executivesByBranch.containsKey(loan.Branch__c)) {
                for (Id executiveId : executivesByBranch.get(loan.Branch__c)) {
                    if (executiveId != managerId) {
                        teamToInsert.add(new OpportunityTeamMember(OpportunityId = loan.Id, UserId = executiveId,
                                                                   TeamMemberRole = TEAM_ROLE_EXECUTIVE, OpportunityAccessLevel = 'Read'));
                    }
                }
            }
        }
        if (loansToUpdate.isEmpty()) {
            return;
        }

        update as system loansToUpdate;

        // replace the old RCU manager / executive team members, as the flow does
        List<OpportunityTeamMember> oldTeam = [SELECT Id FROM OpportunityTeamMember
                                               WHERE OpportunityId IN :assignedLoanIds
                                               AND TeamMemberRole IN (:TEAM_ROLE_MANAGER, :TEAM_ROLE_EXECUTIVE)
                                               WITH SYSTEM_MODE];
        if (!oldTeam.isEmpty()) {
            Database.delete(oldTeam, false, AccessLevel.SYSTEM_MODE);
        }
        List<Database.SaveResult> results = Database.insert(teamToInsert, false, AccessLevel.SYSTEM_MODE);
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                Log.error('RCU loan team member not added: ' + result.getErrors()[0].getMessage(), Log.SeverityType.Medium);
            }
        }
        Log.saveLogs();
    }

    private static Set<Id> getRcuRecordTypeIds() {
        Set<Id> ids = new Set<Id>();
        Map<String, Schema.RecordTypeInfo> infos = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName();
        for (String developerName : RCU_RECORD_TYPES) {
            if (infos.containsKey(developerName)) {
                ids.add(infos.get(developerName).getRecordTypeId());
            }
        }
        return ids;
    }
}