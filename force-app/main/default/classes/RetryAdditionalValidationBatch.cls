/**
 * @description       : Batch class will pick all the loan applications-
 * 						where Additional Validation is failed and make a callout to Additional Validation(s) API
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 30-10-2024
 * @last modified by  : Deepesh Bansal
**/
public with sharing  class RetryAdditionalValidationBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Schedulable{

    /**
   * @description 
   * @author Deepesh Bansal | 30-10-2024 
   * @param bc 
   * @return Database.QueryLocator 
   **/
   public List<Opportunity> start(Database.BatchableContext bc){
    Integer chainDepth = Integer.ValueOf(App_Constants__mdt.getInstance('Additional_Mapping_Queueable_Chain_Depth').Value__c);
        
        return [Select Id from Opportunity WHERE  Pre_DO_Validation_Send_Back__c includes ('PCL API Error','Eligibility API Error') 
                                                    AND  (PreDO_Validation_Retry_count__c = null OR PreDO_Validation_Retry_count__c < :chainDepth)
                                                    AND  RecordType.DeveloperName =: GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_API_NAME 
                                                    AND  StageName =: GlobalConstants.STAGE_PRE_DO 
                                                    AND  Sub_Stage__c =:GlobalConstants.VALIDATION_FAILED WITH SYSTEM_MODE];
        
   }
    /**
   * @description 
   * @author Deepesh Bansal | 30-10-2024 
   * @param bc 
   * @param scope 
   **/
   public void execute(Database.BatchableContext bc,List<Opportunity> scope){
       System.enqueueJob(new InvokeAdditionalValidationAPIQueueable(scope[0].Id));
   }
   /**
   * @description Finish method
   * @author Deepesh Bansal | 30-10-2024 
   * @param bc 
   **/
   public void finish(Database.BatchableContext bc){
    List<CronTrigger> jobRecord = [SELECT  Id FROM CronTrigger  where CronJobDetail.Name = 'PreDOAddValidation'];
    if(!jobRecord.isEmpty()){
        System.abortJob(jobRecord[0].Id);
    }
   }
   /**
   * @description Execute method of schedulable class
   * @author Deepesh Bansal | 30-10-2024 
   * @param sc 
   **/
   public void execute(SchedulableContext sc){
       Database.executeBatch(new RetryAdditionalValidationBatch(), 1);
   }

   /** @description To form the cormExpression with delay //Added as a part of MT-3013
     * @return  String
     */    
    public static String createCornExp() {
        App_Constants__mdt delayMdt = App_Constants__mdt.getInstance('PreDORetryDelayDuration');
        Integer delay = Integer.valueOf(delayMdt.value__c);
        Integer newMinute = (Datetime.now().addMinutes(delay)).minute();
        String cornExp = '0 '+ newMinute +' * * * ?';
        return cornExp;
    }
}