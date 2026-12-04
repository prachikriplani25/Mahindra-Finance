/**
 * @description       :This batch class will pick the records where the FCU Required flag is false and update it to true when the opportunity is in the Post Sanction stage.
 * @author            :Akhilesh Singh
 * @group             : 
 * @last modified on  : 02-12-2025
 * @last modified by  : Akhilesh Singh
**/
public without sharing class FCURequiredFlagUpdate implements Schedulable,Database.Batchable<sObject>{
    /**
    * @description start method
    * @param bc batchablecontext
    * @return query locator
    **/
    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id,FCU_Required__c FROM Opportunity ';
        App_Constants__mdt fcuRequiredFlagFilter = App_Constants__mdt.getInstance('FCURequiredFlagUpdate');
        if(fcuRequiredFlagFilter != null){
            query += fcuRequiredFlagFilter.Value__c != null ? fcuRequiredFlagFilter.Value__c : fcuRequiredFlagFilter.Value_Long__c ;
        }
         return Database.getQueryLocator(query);
    }
    
    /**
    * @description execute method
    * @param bc batchablecontext
    * @param opportunityList list of sobject
    **/
    public void execute(Database.BatchableContext bc, List<Opportunity> opportunityList){
        try{
            List<Opportunity> finalUpdateList = new List<Opportunity>();
            if(!opportunityList.isEmpty()){
                for(Opportunity checkRecord : opportunityList){
                    checkRecord.FCU_Required__c = true ;
                    finalUpdateList.add(checkRecord);
                }} 
            if(finalUpdateList.size() > 0){
                Database.update(finalUpdateList, false, AccessLevel.SYSTEM_MODE);
            }
            
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
        
    }
    
    /**
    * @description finish method
    * @param bc batchablecontext
    **/
    public void finish(Database.BatchableContext bc) {
        System.debug('Batch Processing Completed');
    }
    
    /**
    * @description execute method
    * @param sc SchedulableContext
    **/
    public void execute(SchedulableContext sc) {
        Database.executebatch(new FCURequiredFlagUpdate());
    }
}