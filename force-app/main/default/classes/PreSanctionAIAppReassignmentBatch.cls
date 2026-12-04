/**
 * @description       : Batch class that moves Loan Applications at Stage = Sanction,
 *                      Sub Stage = System Verification 1 to Sub Stage = Deviation when
 *                      both of the following conditions are true:
 *                        - SV1_Resubmission_Date_Time__c is older than the configured timer
 *                        - Pre_Sanction_AI_Integration_Status__c is blank (AI has not yet
 *                          processed the resubmission)
 *
 *                      Acts as a safety-net for cases where the async Pre-Sanction CPC AI
 *                      flow did not fire or complete in time after SV1 resubmission.
 *
 *                      Timer threshold is driven by the App_Constants custom metadata key
 *                      Pre_Sanction_SV1_Reassignment_Timer (default: 15 minutes) so it
 *                      can be adjusted without a deployment.
 *
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 03-04-2026
 * @last modified by  : Deepesh Bansal
**/
public with sharing class PreSanctionAIAppReassignmentBatch
        implements Database.Batchable<SObject>, Schedulable {

    private static final String TIMER_METADATA_KEY   = 'Pre_Sanction_SV1_Reassignment_Timer';
    private static final String SUB_STAGE_SV1        = 'System Verification 1';
    private static final Integer DEFAULT_TIMER_MINUTES = 15;

    private Integer reassignmentTimerMinutes;

    /**
     * @description Default constructor — reads the timer value from App_Constants metadata.
     *              Falls back to DEFAULT_TIMER_MINUTES (15) when the record is absent.
     **/
    public PreSanctionAIAppReassignmentBatch() {
        App_Constants__mdt timerMdt = App_Constants__mdt.getInstance(TIMER_METADATA_KEY);
        this.reassignmentTimerMinutes = timerMdt?.Value__c != null
            ? Integer.valueOf(timerMdt.Value__c)
            : DEFAULT_TIMER_MINUTES;
    }

    /**
     * @description Test-injectable constructor — bypasses metadata lookup.
     * @param timerMinutes  Minutes past SV1 Resubmission Date/Time before an application
     *                      is moved to Sub Stage = Deviation
     **/
    @TestVisible
    private PreSanctionAIAppReassignmentBatch(Integer timerMinutes) {
        this.reassignmentTimerMinutes = timerMinutes;
    }

    /**
     * @description Start method — returns Opportunities at Stage = Sanction,
     *              Sub Stage = System Verification 1 whose SV1_Resubmission_Date_Time__c
     *              is older than the configured threshold and whose
     *              Pre_Sanction_AI_Integration_Status__c is still blank.
     * @param bc BatchableContext
     * @return Database.QueryLocator
     **/
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Datetime thresholdTime = System.now().addMinutes(-reassignmentTimerMinutes);
        return Database.getQueryLocator([
            SELECT Id, Sub_Stage__c
            FROM Opportunity
            WHERE StageName                          = :GlobalConstants.SANCTION_STAGE
            AND   Sub_Stage__c                       = :SUB_STAGE_SV1
            AND   SV1_Resubmission_Date_Time__c     <= :thresholdTime
            AND   Pre_Sanction_AI_Outcome__c = null
            WITH SYSTEM_MODE
        ]);
    }

    /**
     * @description Execute method — updates Sub_Stage__c to Deviation on the batch scope.
     * @param bc    BatchableContext
     * @param scope List of matching Opportunity records
     **/
    public void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        try {
            List<Opportunity> oppsToUpdate = new List<Opportunity>();
            List<Approval__c> approvalToUpdate = new List<Approval__c>();
            Map<Id, List<Approval__c>> approvalMap = new Map<Id, List<Approval__c>>();
            List<Id> oppIds = new List<Id>();
            for(Opportunity oppRecord : scope){
                oppIds.add(oppRecord.Id);
            }
            if(oppIds != null && !oppIds.isEmpty()){
                List<Approval__c> approvalList = [SELECT Id, Loan__c FROM Approval__c WHERE  Loan__c IN: oppIds AND Approval_Status__c =: GlobalConstants.SUBMITTED ORDER BY Createddate DESC];
                for(Approval__c approvalRec : approvalList){
                    if(approvalMap.containsKey(approvalRec.Loan__c)){
                        approvalMap.get(approvalRec.Loan__c).add(approvalRec);
                    } else{
                        approvalMap.put(approvalRec.Loan__c, new List<Approval__c>{approvalRec});
                    }
                }
            }
            for (Opportunity opp : scope) {
                oppsToUpdate.add(new Opportunity(
                    Id           = opp.Id,
                    Sub_Stage__c = GlobalConstants.OPP_SUB_STAGE_DEVIATION
                ));
                if(approvalMap.containsKey(opp.Id)){
                    for(Approval__c appRec : approvalMap.get(opp.Id)){
                        appRec.Submit_For_Approval__c = true;
                        approvalToUpdate.add(appRec);
                    }
                }
            }
            if (!oppsToUpdate.isEmpty()) {
                update as System oppsToUpdate;
            }
            if (!approvalToUpdate.isEmpty()) {
                update as System approvalToUpdate;
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
        } finally {
            Log.saveLogs();
        }
    }

    /**
     * @description Finish method — no post-processing required.
     * @param bc BatchableContext
     **/
    public void finish(Database.BatchableContext bc) {
    }

    /**
     * @description Schedulable execute method — enqueues a fresh batch with default settings.
     * @param ctx SchedulableContext
     **/
    public void execute(SchedulableContext ctx) {
        Database.executeBatch(new PreSanctionAIAppReassignmentBatch(), 1);
    }
}