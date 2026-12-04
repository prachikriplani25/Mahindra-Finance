/**
* @description Tests for RCUManagerAssignmentService (RCU Manager assigned along with the underwriter).
**/
@IsTest
private class RCUManagerAssignmentServiceTest {

    @TestSetup
    static void setup() {
        List<Address__c> addresses = TestDataFactory.createLoanApplicantAdd(1, null);
        insert addresses;
    }

    private static Id vehicleLoanRecordTypeId() {
        return Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Vehicle_Loan').getRecordTypeId();
    }

    /** Selection rules, without DML. */
    @IsTest
    static void testLoansNeedingManager() {
        Id loanId = [SELECT Id FROM Opportunity LIMIT 1].Id;
        Id branchId = [SELECT Id FROM Branch__c LIMIT 1].Id;
        Id rtId = vehicleLoanRecordTypeId();

        Opportunity oldLoan = new Opportunity(Id = loanId, RecordTypeId = rtId, Branch__c = branchId,
                                              FCU_Required__c = false, FCU_Skipped__c = false,
                                              StageName = 'Sanction', Sub_Stage__c = 'Deviation');
        Opportunity newLoan = oldLoan.clone(true, true, false, false);
        newLoan.FCU_Required__c = true;
        newLoan.Credit_Approver__c = UserInfo.getUserId();
        Map<Id, Opportunity> oldMap = new Map<Id, Opportunity>{ loanId => oldLoan };

        System.assertEquals(1, RCUManagerAssignmentService.getLoansNeedingManager(new List<Opportunity>{ newLoan }, oldMap).size(),
                            'RCU Required with underwriter assignment needs an RCU Manager');

        newLoan.FCU_Required__c = false;
        System.assertEquals(0, RCUManagerAssignmentService.getLoansNeedingManager(new List<Opportunity>{ newLoan }, oldMap).size(),
                            'RCU not required: no RCU Manager');

        newLoan.FCU_Required__c = true;
        newLoan.FCU_Skipped__c = true;
        System.assertEquals(0, RCUManagerAssignmentService.getLoansNeedingManager(new List<Opportunity>{ newLoan }, oldMap).size(),
                            'RCU skipped: no RCU Manager');

        newLoan.FCU_Skipped__c = false;
        newLoan.FCU_Manager__c = UserInfo.getUserId();
        System.assertEquals(0, RCUManagerAssignmentService.getLoansNeedingManager(new List<Opportunity>{ newLoan }, oldMap).size(),
                            'RCU Manager already assigned');
    }

    /** End to end: FOS sends RCU Required = true at Sanction / Deviation and the underwriter is assigned. */
    @IsTest
    static void testManagerAssignedFromBranchMapping() {
        Opportunity loan = [SELECT Id, Branch__c FROM Opportunity LIMIT 1];
        if (loan.Branch__c == null) {
            loan.Branch__c = [SELECT Id FROM Branch__c LIMIT 1].Id;
        }
        // existing active users (User is setup data, visible in tests)
        List<User> users = [SELECT Id FROM User WHERE IsActive = true AND UserType = 'Standard'
                            AND Id != :UserInfo.getUserId() LIMIT 2];
        System.assertEquals(2, users.size(), 'Two active users needed for the test');
        insert new List<User_Branch_Mapping__c>{
            new User_Branch_Mapping__c(Branch__c = loan.Branch__c, User__c = users[0].Id,
                                       Type__c = RCUManagerAssignmentService.UB_TYPE_MANAGER, Is_Active__c = true),
            new User_Branch_Mapping__c(Branch__c = loan.Branch__c, User__c = users[1].Id,
                                       Type__c = RCUManagerAssignmentService.UB_TYPE_EXECUTIVE, Is_Active__c = true)
        };

        Test.startTest();
        update new Opportunity(Id = loan.Id, RecordTypeId = vehicleLoanRecordTypeId(), Branch__c = loan.Branch__c,
                               StageName = 'Sanction', Sub_Stage__c = 'Deviation',
                               FCU_Required__c = true, FCU_Skipped__c = false, FCU_Manager__c = null,
                               Credit_Approver__c = UserInfo.getUserId());
        Test.stopTest();

        Opportunity result = [SELECT FCU_Manager__c FROM Opportunity WHERE Id = :loan.Id];
        System.assertEquals(users[0].Id, result.FCU_Manager__c, 'RCU Manager assigned from branch mapping');
        System.assertEquals(1, [SELECT COUNT() FROM OpportunityTeamMember WHERE OpportunityId = :loan.Id
                                AND TeamMemberRole = :RCUManagerAssignmentService.TEAM_ROLE_MANAGER], 'Manager added to loan team');
    }
}