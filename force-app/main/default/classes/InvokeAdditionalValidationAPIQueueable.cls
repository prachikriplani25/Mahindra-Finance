/**
 * @description       : This is a queueable class which will call all Validation API sequentially.
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 29-10-2024
 * @last modified by  : Deepesh Bansal
**/
public with sharing class InvokeAdditionalValidationAPIQueueable implements System.Queueable,Database.AllowsCallouts {
    Id opportunityId;
    Decimal count;
    Boolean endSequenceFlag = false ;
    public static string PCL_API_ERROR = 'PCL API Error';
    public static string ELIGINILITY_API_ERROR = 'Eligibility API Error';
    public static Map<String,Integration_Checklist__c> integrationChecklistMap = new Map<String,Integration_Checklist__c>();
    public static Map<String,List<ContentVersion>> contentVersionMap = new Map<String,List<ContentVersion>>();
    public static List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
    public static List<ContentVersion> contentVersionList = new List<ContentVersion>();
    public InvokeAdditionalValidationAPIQueueable(Id opportunityId){
        this.opportunityId = opportunityId;
    }
    /**
    * @description 
    * @author Deepesh Bansal | 29-10-2024
    * @param qtx 
    **/
    public void execute(QueueableContext qtx) {
        Boolean nextRetry = false;
        List<String> validationListOld = new List<String>();
        List<String> validationList = new List<String>();
        List<String> sendBackTaskTypes = new List<String> {};
        Integer chainDepth =Integer.ValueOf(App_Constants__mdt.getInstance('Additional_Mapping_Queueable_Chain_Depth').Value__c);
                
        
        try{
            Opportunity currentOpportunity = getOpportunityInfo();
            this.count = currentOpportunity.PreDO_Validation_Retry_count__c != null ? currentOpportunity.PreDO_Validation_Retry_count__c+1 : 1;
            System.debug(LoggingLevel.INFO, 'this.count : '+this.count);   
            validationListOld  = currentOpportunity.Pre_DO_Validation_Send_Back__c.split(';'); 
             //Step 5 - PCL API Validation
             
                List<AdditionalValidationService.Validation> pclValidations = new List<AdditionalValidationService.Validation>();
                //  pclValidations = AdditionalValidationService.PCLAPIValidation(currentOpportunity);
                System.debug(LoggingLevel.INFO, 'pclValidations : '+pclValidations);
                if(!pclValidations.isEmpty()){
                    for(AdditionalValidationService.Validation validation : pclValidations){
                        validationList.add(validation.description);
                    }
                }
             
             
                //Step 6 - //EligibilityCheck API Call.
                List<AdditionalValidationService.Validation> eligibilityValidations = new List<AdditionalValidationService.Validation>();
                //   eligibilityValidations = AdditionalValidationService.eligibilityAPIValidation(currentOpportunity);
                if(!eligibilityValidations.isEmpty()){
                    for(AdditionalValidationService.Validation validation : eligibilityValidations){
                        validationList.add(validation.description);
                    }
                }
            

            if(validationList.isEmpty()){
                //update the success here

                /** if Validations in retry are emply remove existing API errors from Old List*/

                if(validationListOld.contains(PCL_API_ERROR)){
                    Integer result = validationListOld.indexOf(PCL_API_ERROR);
                    validationListOld.remove(result);
                }
                if(validationListOld.contains(ELIGINILITY_API_ERROR)){
                    Integer result = validationListOld.indexOf(ELIGINILITY_API_ERROR);
                    validationListOld.remove(result);
                }
                currentOpportunity.Pre_DO_Validation_Send_Back__c = formatMultiSelectPicklist(validationListOld);
                this.endSequenceFlag = true;
             }else{
                for(string str : validationList){
                    if(!validationListOld.contains(str)){
                        validationListOld.add(str);
                    }
                }

                /** if Validations in retry Doesnot contains Existing APi errors remove existing API errors from Old List*/
                if(!validationList.contains(ELIGINILITY_API_ERROR)){
                    
                    if(validationListOld.contains(ELIGINILITY_API_ERROR)){
                        Integer result = validationListOld.indexOf(ELIGINILITY_API_ERROR);
                        validationListOld.remove(result);
                    }
                }
                if(!validationList.contains(PCL_API_ERROR)){
                    
                    if(validationListOld.contains(PCL_API_ERROR)){
                        Integer result = validationListOld.indexOf(PCL_API_ERROR);
                        validationListOld.remove(result);
                    }
                }

                //if the Retry Ecountered Api error again Send it for Retry again.
                if(!validationList.contains(ELIGINILITY_API_ERROR) && !validationList.contains(PCL_API_ERROR)){
                    this.endSequenceFlag = true;
                }
                currentOpportunity.Pre_DO_Validation_Send_Back__c = formatMultiSelectPicklist(validationListOld);
                currentOpportunity.PreDO_Validation_Retry_count__c = this.count;
                
            }
            
            if(this.count < chainDepth && this.endSequenceFlag == false && !Test.isRunningTest()){
                nextRetry = true;
            } else if(this.count == chainDepth && this.endSequenceFlag == false && !Test.isRunningTest()){
                nextRetry = false;
                currentOpportunity.PreDO_Validation_Retry_count__c = this.count;
            }
            // Update Opportuntiy
            UPDATE AS SYSTEM currentOpportunity;
             //if retry is true try Validations Again.
            if(nextRetry){
                System.debug(LoggingLevel.INFO, 'retry triggred triggred');
                System.enqueueJob(new InvokeAdditionalValidationAPIQueueable(currentOpportunity.Id));
            }
            //Check if API errors are resolved. then Notify FOS
            if(this.endSequenceFlag){
                // notify to FOS
                System.debug(LoggingLevel.INFO, 'FOS Notification triggred');
                //  FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(currentOpportunity,sendBackTaskTypes);
            }
            //insert Integration checklist records.
            updateChecklistAndContentVersion();
            
        }
        catch(Exception ex){
            System.debug(LoggingLevel.INFO,' exception :' + ex.getMessage() +' LN : '+ex.getLineNumber());
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
    /**
    * @description insert Checklist records
    * @author nikhil | 19-11-2024 
    * @return void 
    **/
   public static void updateChecklistAndContentVersion(){

        List<ContentVersion> contentVersionsToBeInserted = new List<ContentVersion>();
        if(!integrationChecklistMap.values().isEmpty()){
            upsert integrationChecklistMap.values();
        }
        if(!contentVersionMap.keySet().isEmpty()){
            List<ContentVersion> tempContentVersionList = new List<ContentVersion>();
            for(String tempMapKey : contentVersionMap.keySet()){
                tempContentVersionList = contentVersionMap.get(tempMapKey);
                for(ContentVersion tempContentVersion : tempContentVersionList){
                    tempContentVersion.FirstPublishLocationId = integrationChecklistMap.get(tempMapKey).Id;
                    contentVersionsToBeInserted.add(tempContentVersion);
                }
            }
        }
         if(!contentVersionsToBeInserted.isEmpty()){
              insert contentVersionsToBeInserted;
         }
         //Clearing MAP after Insert.
        integrationChecklistMap.clear();
        contentVersionsToBeInserted.clear();
    }

    /**
    * @description Querying Opportunity
    * @author Deepesh Bansal | 29-10-2024 
    * @return Opportunity 
    **/
    private Opportunity getOpportunityInfo(){
        Opportunity opp = [SELECT Id,Pre_DO_Validation_Send_Back__c,Parent_Contract_Status__c,Loan_Account_Number__c,Contract_Type__c,
                            PreDO_Validation_Retry_count__c,CPC_TVR_Task_Status__c,Vehicle_Type__c,Disbursement_Details_Send_Back__c,
                            Disbursement_Details_CPC_Remarks__c,RC_Limit_Status__c,Pre_DO_Validation_Remarks__c,
                            Application_Id__c,StageName
                             FROM Opportunity WHERE Id =: opportunityId WITH SYSTEM_MODE];
        return opp;
    }

    /** @description To String for the multiselect picklist //Added as a part of MT-3013
     * @param values 
     * @return  String
     */    
    public static String formatMultiSelectPicklist(List<String> values) {
        if (values == null) {
            return null;
        }
        return String.join(values, ';');
    }

    /**
    * @description wrapper to hold system validation errors
    */
    public class Validation{
        
        /*property for holding unique identifier*/
        public String error_code;
        
        /*property for description*/
        public String description;
        
    }
}