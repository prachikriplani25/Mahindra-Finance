/**
 * @description       : 
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 02-02-2024
 * @last modified by  : Rohit Goel
**/
public with sharing class RetryLMSFailureBatch implements  System.Schedulable, database.stateful{
    
    Opportunity opportunity;
    
    public RetryLMSFailureBatch (){
        opportunity = getNextApplication();
    }
    public RetryLMSFailureBatch(Opportunity opp){
        opportunity = opp;
    }
   
    /**
    * @description Execute method of schedulable class
    * @author Rohit Goel | 24-11-2023 
    * @param sc 
    **/
    public void execute(SchedulableContext sc){
        //Database.executeBatch(new RetryLMSFailureBatch(),1);
        List<Related_Loan_Application__c > lstRla = new List<Related_Loan_Application__c >();
        if(opportunity != null ){
            boolean retryRLA = true;
            if(opportunity.LMS_Integration_Status__c.contains('Error') || opportunity.PDD_Integration_Status__c == GlobalConstants.PUSH_PDD_API_ERROR){ //MT-17578 Added OR condition
                System.enqueueJob(new InvokeTALMSAPIQueueable(opportunity.Id,0));
                retryRLA = false;
            }
            if(retryRLA){
                for(Related_Loan_Application__c  rla : opportunity.Related_Loan_Applications__r){
                rla.LMS_Process_Started__c = false;
                lstRla.add(rla);
                }
                if(!lstRla.isEmpty()){
                    update lstRla;
                    InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(opportunity.Id);
                }
            }
            

            opportunity.Retry_LMS_Integration__c = false;
            update opportunity;
            
            Opportunity opp = getNextApplication();
            
            if(opp != null){
                App_Constants__mdt frequency  = App_Constants__mdt.getInstance('LMS_Retry_Batch_Gap');
                Datetime now = Datetime.now().addMinutes(Integer.valueOf(frequency.Value__c));
                String sch =  now.second() + ' ' + now.minute() + ' ' + now.hour() + ' ' + now.day() + ' ' + now.month() + ' ? ' + now.year();
               
                String jobID = System.schedule('LMS Retry'+String.valueOf(System.now()), sch, new RetryLMSFailureBatch(opp));
            }
        }
    }
    
    
    private Opportunity getNextApplication(){
        List<Opportunity> oppList = [Select id, Retry_LMS_Integration__c,LMS_Integration_Status__c,PDD_Integration_Status__c, //MT-17578
                                (SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Applications__r WHERE LMS_Integration_Status__c LIKE '%Error') from Opportunity 
                                 where recordtype.DeveloperName =: GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_API_NAME
                                 AND Retry_LMS_Integration__c = TRUE];
        if(!OppList.isEmpty()){
            return OppList[0];
        }
        return null;
    }
}