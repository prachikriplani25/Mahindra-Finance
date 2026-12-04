/**
 * @description       : Batch class will pick all the loan applications-
 * 						where RC limit is not available and make a callout to RC API
 * @author            : Krishna Chandra
 * @group             : 
 * @last modified on  : 20-06-2024
 * @last modified by  : Krishna Chandra
**/
public with sharing  class RetryRCLimitBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Schedulable{
     /**
    * @description 
    * @author Krishna Chandra | 20-06-2024 
    * @param bc 
    * @return Database.QueryLocator 
    **/
    public List<Opportunity> start(Database.BatchableContext bc){
        String rcLimit = GlobalConstants.RC_LIMIT_NOT_AVAILABLE;
        String vehicleType = GlobalConstants.VEHICLE_TYPE_TRACTOR;
        return [Select Id,Loan_Asset__c,RC_Limit_Status__c,Sanctioned_Loan_Amount__c from Opportunity WHERE RC_Limit_Status__c =: rcLimit and Vehicle_Type__c =: vehicleType];
    }
     /**
    * @description 
    * @author Krishna Chandra | 20-06-2024 
    * @param bc 
    * @param scope 
    **/
    public void execute(Database.BatchableContext bc,List<Opportunity> scope){
        RCLimitOperations rcLimit = new RCLimitOperations(scope);
        System.enqueueJob(rcLimit);
    }
    /**
    * @description Finish method
    * @author Krishna Chandra | 20-06-2024 
    * @param bc 
    **/
    public void finish(Database.BatchableContext bc){
        System.debug(LoggingLevel.Info,'Finish');
    }
    /**
    * @description Execute method of schedulable class
    * @author Krishna Chandra | 20-06-2024 
    * @param sc 
    **/
    public void execute(SchedulableContext sc){
        Database.executeBatch(new RetryRCLimitBatch());
    }
}