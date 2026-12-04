/**
 * @description       : Batch class to retry failed DO Generation attempts using Queueable
 * @author            : Nikhil
 * @group             : 
 * @last modified on  : 16-01-2026
 * @last modified by  : Nikhil
**/
public with sharing class RetryDOGenerationBatch implements Database.Batchable<sObject>, System.Schedulable, Database.AllowsCallouts {

    /**
    * @description Start method to fetch Opportunities marked for retry
    * @param bc Database.BatchableContext
    * @return Database.QueryLocator
    **/
    public Database.QueryLocator start(Database.BatchableContext bc){ 
       
        
        String query = 'SELECT Id, Is_Do_Generation_Successful__c,DO_Number__c,LMS_Integration_Status__c, Retry_Count__c, ' +
                       '(SELECT Id, Do_Generation_Status__c, Retry_Count__c FROM Related_Loan_Applications__r) ' +
                       'FROM Opportunity ' +
                       'WHERE Retry_LMS_Integration__c = TRUE';
                       
        return Database.getQueryLocator(query);
    }
    
    /**
    * @description Execute method to retry DO Generation
    * @param bc Database.BatchableContext
    * @param scope List<Opportunity>
    **/
    public void execute(Database.BatchableContext bc, List<Opportunity> scope){
        if(scope != null && !scope.isEmpty()){
            try{
                if(scope.size() > 1){
                    throw new GenericException('Only one Opportunity can be processed at a time.');
                }
                Opportunity loanApplication = scope[0];
                if(loanApplication != null){
                    InvokeLMSRetryService.validateApplicationStatus(loanApplication.Id);
                    loanApplication.Retry_LMS_Integration__c = false;
                    update AS SYSTEM loanApplication;
                }
            }
            catch(Exception ex)
            {
                Log.error(ex, Log.SeverityType.High);
            }
        }
    }
    
    /**
    * @description Finish method
    * @param bc Database.BatchableContext
    **/
    public void finish(Database.BatchableContext bc){
         System.debug(LoggingLevel.Info, 'RetryDOGenerationBatch Finished');
    }
    
     /**
    * @description Execute method for Schedulable
    * @param sc SchedulableContext
    **/
    public void execute(System.SchedulableContext sc){
        
        Database.executeBatch(new RetryDOGenerationBatch(), 1);
            
        App_Constants__mdt frequency = App_Constants__mdt.getInstance('LMS_Retry_Batch_Gap');
        Integer minutes = frequency != null && frequency.Value__c != null ? Integer.valueOf(frequency.Value__c) : 10;
        
        Datetime scheduledTime = Datetime.now().addMinutes(minutes);
        String cronExp = scheduledTime.second() + ' ' + scheduledTime.minute() + ' ' + scheduledTime.hour() + ' ' + scheduledTime.day() + ' ' + scheduledTime.month() + ' ? ' + scheduledTime.year();
        
        // Uniqueness of job name to permit multiple concurrent schedules? 
        // Or single chain? Usually single chain.
        System.schedule('DO Generation Retry ' + String.valueOf(System.now()), cronExp, new RetryDOGenerationBatch());
    }
   
}