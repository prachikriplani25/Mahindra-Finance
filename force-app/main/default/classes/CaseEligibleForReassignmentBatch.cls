/**
 * @description       : Batch class that flags Cases as Eligible_For_reassignment__c = true when
 *                      the Case has been owned by the configured AI queue beyond the configured
 *                      timer threshold.
 *                      Both the queue developer name and the timer (in minutes) are driven by
 *                      App_Constants custom metadata so they can be changed without a deployment.
 *                      Metadata keys:
 *                        - CPC_AI_Queue_Owner_Name  : DeveloperName of the queue  (default: CPC_AI_Queue)
 *                        - CPC_AI_Queue_Reassignment_Timer : Minutes before eligibility (default: 15)
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 04-03-2026
 * @last modified by  : Deepesh Bansal
**/
public with sharing class CaseEligibleForReassignmentBatch implements Database.Batchable<SObject>, Schedulable {

    private String queueDeveloperName;
    private Integer reassignmentTimerMinutes;
    private Id queueId;
    private Id executiveQueueId;
    private String executiveQueueDeveloperName;

    /**
     * @description Default constructor — reads queue name and timer from App_Constants metadata
     **/
    public CaseEligibleForReassignmentBatch() {
        App_Constants__mdt timerMdt    = App_Constants__mdt.getInstance('CPC_AI_Queue_Reassignment_Timer');
        App_Constants__mdt queueNameMdt = App_Constants__mdt.getInstance('CPC_AI_Queue_Owner_Name');
        App_Constants__mdt executiveQueueNameMdt = App_Constants__mdt.getInstance('CPC_Executive_Queue_Owner_Name');

        this.reassignmentTimerMinutes = timerMdt?.Value__c != null
            ? Integer.valueOf(timerMdt.Value__c)
            : 15;

        this.queueDeveloperName = queueNameMdt?.Value__c != null
            ? queueNameMdt.Value__c
            : GlobalConstants.CPC_AI_QUEUE;

        this.executiveQueueDeveloperName = executiveQueueNameMdt?.Value__c != null
            ? executiveQueueNameMdt.Value__c
            : GlobalConstants.CPC_EXECUTIVES;

        resolveQueueId();
        exeutiveAssignQueueId();
    }

    /**
     * @description Test-injectable constructor — bypasses metadata lookup
     * @param queueDevName  DeveloperName of the queue to filter on
     * @param timerMinutes  Minutes past creation before a Case becomes eligible
     **/
    @TestVisible
    private CaseEligibleForReassignmentBatch(String queueDevName, Integer timerMinutes, String executiveQueueDeveloperName) {
        this.queueDeveloperName       = queueDevName;
        this.reassignmentTimerMinutes = timerMinutes;
        this.executiveQueueDeveloperName = executiveQueueDeveloperName;
        resolveQueueId();
        exeutiveAssignQueueId();
    }

    /**
     * @description Resolves the Group Id for the configured queue developer name
     **/
    private void resolveQueueId() {
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
            AND DeveloperName = :queueDeveloperName
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        this.queueId = queues.isEmpty() ? null : queues[0].Id;
    }

    /**
     * @description Resolves the Group Id for the configured queue developer name
     **/
    private void exeutiveAssignQueueId() {
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
            AND DeveloperName = :executiveQueueDeveloperName
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        this.executiveQueueId = queues.isEmpty() ? null : queues[0].Id;
    }

    /**
     * @description Start method — returns Cases older than the timer threshold owned by the AI queue
     *              and not yet flagged for reassignment
     * @param bc
     * @return Database.QueryLocator
     **/
    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (queueId == null) {
            return Database.getQueryLocator([SELECT Id FROM Case WHERE Id = null]);
        }
        Datetime thresholdTime = System.now().addMinutes(-reassignmentTimerMinutes);
        return Database.getQueryLocator([
            SELECT Id, Eligible_For_reassignment__c, Type
            FROM Case
            WHERE OwnerId = :queueId
            AND CreatedDate <= :thresholdTime
            AND Eligible_For_reassignment__c != true
            WITH SYSTEM_MODE
        ]);
    }

    /**
     * @description Execute method — sets Eligible_For_reassignment__c = true on the batch scope
     * @param bc
     * @param scope
     **/
    public void execute(Database.BatchableContext bc, List<Case> scope) {
        try {
            List<String> caseTypesExecutive = new List<String>();
            App_Constants__mdt aiExecutiveCaseType = App_Constants__mdt.getInstance('AI_Case_Type_For_Executive');
            if(aiExecutiveCaseType != null && aiExecutiveCaseType.Value__c != null){
                caseTypesExecutive = aiExecutiveCaseType.Value__c.split(';');
            }
            List<Case> casesToUpdate = new List<Case>();
            for (Case c : scope) {
                if(caseTypesExecutive.contains(c.Type)){
                    casesToUpdate.add(new Case(Id = c.Id, OwnerId = executiveQueueId));
                } else{
                    casesToUpdate.add(new Case(Id = c.Id, Eligible_For_reassignment__c = true));
                }
            }
            if (!casesToUpdate.isEmpty()) {
                update as System casesToUpdate;
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
        } finally {
            Log.saveLogs();
        }
    }

    /**
     * @description Finish method — no post-processing required
     * @param bc
     **/
    public void finish(Database.BatchableContext bc) {
    }

    /**
     * @description Schedulable execute method
     * @param ctx
     **/
    public void execute(SchedulableContext ctx) {
        Database.executeBatch(new CaseEligibleForReassignmentBatch(), 30);
    }
}