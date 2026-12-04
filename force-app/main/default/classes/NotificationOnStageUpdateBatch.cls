/**
 * @description       : Batch class that picks up the record for which status update notification has to be triggered. 
 *
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 17-04-2026
 * @last modified by  : Deepesh Bansal
**/
public with sharing class NotificationOnStageUpdateBatch
        implements Database.Batchable<Sobject>, Schedulable, Database.AllowsCallouts, Database.Stateful {

    /**
     * @description Start method — returns the pre-built wrapper list.
     * @param bc BatchableContext
     * @return Iterable<ApplicationWrapper>
     **/
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Datetime defaultDt = System.now().addMinutes(-15);
        String formattedDefaultDt = defaultDt.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
        App_Constants__mdt applicationNotificationWindow = App_Constants__mdt.getInstance('Application_Notification_Window');
        App_Constants__mdt additionalNotificationFilter = App_Constants__mdt.getInstance('Additional_Notification_Filter');
        String opportunityQuery = 'SELECT Id, Application_Id__c FROM Opportunity';
        if(applicationNotificationWindow == null || applicationNotificationWindow.Value__c == null){
            opportunityQuery += ' WHERE Stage_Last_Updated__c >= ' + formattedDefaultDt;
        } else{
            Datetime targetDt = System.now().addMinutes(-Integer.valueOf(applicationNotificationWindow.Value__c));
            String formattedDt = targetDt.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
            opportunityQuery += ' WHERE Stage_Last_Updated__c >= ' + formattedDt;
        }
        if(additionalNotificationFilter != null && additionalNotificationFilter.Value__c != null){
            opportunityQuery += additionalNotificationFilter.Value__c;
        }
        system.debug(opportunityQuery);
        system.debug(Integer.valueOf(applicationNotificationWindow.Value__c));
        return Database.getQueryLocator(opportunityQuery);
    }

    /**
     * @description Execute method — retries the FOS notification for one record at a time.
     *              On success the Integration Checklist is flagged to stop retrying.
     *              On failure the retry counter is incremented.
     * @param bc    BatchableContext
     * @param scope Single-element list of ApplicantWrapper
     **/
    public void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        try {
            if (scope.size() > 1) {
                throw new GenericException('This Batch only takes one record at a time.');
            }

            Opportunity opp = scope[0];
            if(opp.Application_Id__c != null){
                PosidexStatusPushIntegrationHandler.sendDedupeAcceptanceStatus(opp.Application_Id__c);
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
        Database.executeBatch(new NotificationOnStageUpdateBatch(), 1);
    }

}