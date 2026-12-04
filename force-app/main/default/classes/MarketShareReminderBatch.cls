/**
** @author        Muukund Mundada
** @date          14/11/2025
** @description   This is a controller class for internalExposureDisplay LWC Component
** Test class : MarketShareReminderBatchTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Mukund           	14/11/2025      Initial Version
**
*/
public without sharing class MarketShareReminderBatch implements Database.Batchable<SObject>, Schedulable {

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new MarketShareReminderBatch(), 50);
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {

        // Get configurable Work Contract key (default = AFED)
        list<String> workContract =new List<String>();
        App_Constants__mdt config = App_Constants__mdt.getInstance('FESMarketShare');
        if(config != null && String.isNotBlank(config.Value__c)){
            workContract=config.Value__c.split(',');
        }

        // Query ABMs whose Employee Master has matching Work Contract
        return Database.getQueryLocator([
            SELECT Id, Name, Email
            FROM User
            WHERE Id IN (
                SELECT User__c
                FROM User_Branch__c
                WHERE Work_Contract__c IN :workContract
            )
            AND IsActive = TRUE
        ]);
    }

    public void execute(Database.BatchableContext bc, List<User> scope) {
         if (scope.isEmpty()) {
            return;
         }
        Date todayDate = Date.today();
        
        // Collect all user Ids
        Set<Id> userIds = new Set<Id>();
        for (User u : scope) {
            userIds.add(u.Id);
        }
        
        // Query all Market Share records for today in one shot
        Set<Id> usersWithRecord = new Set<Id>();
        
        for (AggregateResult ar : [SELECT CreatedById cid, COUNT(Id) recordCount FROM Market_Share__c WHERE CreatedById IN :userIds AND CreatedDate = :todayDate GROUP BY CreatedById]) {
            if((integer)ar.get('recordCount')>0){
                usersWithRecord.add((Id)ar.get('cid'));
            }
        }
        
        // Final list of users with NO record today
        List<User> usersToEmail = new List<User>();
        for (User u : scope) {
            if (!usersWithRecord.contains(u.Id)) {
                usersToEmail.add(u);
            }
        }
        
        // If no user needs email → skip
        if (usersToEmail.isEmpty()) {
            return;
        }
        
        sendBulkEmail(usersToEmail);
        
        
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('ABM Reminder Batch finished');
    }

    // Bulk email sending
    private void sendBulkEmail(List<User> usersToEmail) {
        
        Id templateId = getTemplateId();
        
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        
        for (User u : usersToEmail) {
            Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
            msg.setTemplateId(templateId);
            msg.setTargetObjectId(u.Id);
            msg.setSaveAsActivity(false);
            emails.add(msg);
        }
        
        // Send all emails in one call
        Messaging.sendEmail(emails);
    }

    // Fetch Email Template Id
    private Id getTemplateId(){
        return [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'ABM_Reminder_Template' LIMIT 1].Id;
    }

}