/**
 * @description       : Batch class will pick the record and trigger the AI notification API from Mahindra.
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 25-08-2025
 * @last modified by  : Deepesh Bansal
**/
public with sharing class MahindraAIIntegrationBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Schedulable{
    /**
     * @description 
     * @author Deepesh Bansal | 25-08-2025 
     * @param bc 
     * @return Database.QueryLocator 
     **/
    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, StageName FROM Opportunity ';
        App_Constants__mdt mahindraAIBatchFilter = App_Constants__mdt.getInstance('MAHINDRA_AI_BATCH_FILTER');
        if(mahindraAIBatchFilter != null){
            query += mahindraAIBatchFilter.Value__c != null ? mahindraAIBatchFilter.Value__c : mahindraAIBatchFilter.Value_Long__c ;
        }
        return Database.getQueryLocator(query);
    }

    /**
     * @description 
     * @author Deepesh Bansal | 25-08-2025
     * @param bc 
     * @param scope 
     **/
    public void execute(Database.BatchableContext bc,List<Opportunity> scope){ 
        try{
            MahindraAIIntegrationHandler.callMahindraAIAPI(scope);
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        } finally{
            Log.saveLogs();
        }
        
    }

    /**
     * @description Finish method
     * @author Deepesh Bansal | 25-08-2025
     * @param bc 
     **/
    public void finish(Database.BatchableContext bc){
        System.debug(LoggingLevel.Info,'Finish');
    }

    /**
     * @description Execute method of schedulable class
     * @author Deepesh Bansal | 25-08-2025
     * @param sc 
     **/
    public void execute(SchedulableContext sc){
        App_Constants__mdt mahindraAIBatchLimit = App_Constants__mdt.getInstance('MAHINDRA_AI_BATCH_LIMIT');
        Database.executeBatch(new MahindraAIIntegrationBatch(), mahindraAIBatchLimit?.Value__c != null ? Integer.valueOf(mahindraAIBatchLimit.Value__c) : 1);
    }
}