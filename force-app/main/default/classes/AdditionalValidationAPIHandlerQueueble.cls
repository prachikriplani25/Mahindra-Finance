/**
** @author        Sayalee  
** @date          14/11/2024
** @description   This class is used for 3 Callouts - ECC, PCL and Eligibility APIs as part of Additional Validations Check. 
**				  This class is only used in Pre-DO Stage Additional Validation flow.
** Test class : GetRepaymentSchedulerHandlerQueuebleTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni       14/11/2024       UDBTEY-3013    Initial Version
**
*/
public inherited sharing  class AdditionalValidationAPIHandlerQueueble implements System.Queueable,Database.AllowsCallouts{
    
    Opportunity currentOpportunity;
    public List<String> retryAPIS = new List<String>{'PCL API Error','Eligibility API Error'};
        
    //Maps for Integration Cheecklists and associated Request/Response Files/Content Versions
    public static Map<String,Integration_Checklist__c> integrationChecklistMap = new Map<String,Integration_Checklist__c>();
    public static Map<String,List<ContentVersion>> contentVersionMap = new Map<String,List<ContentVersion>>();
    //List holding Pre-Do Validation Errors
    List<String> preDoValidationSendbackList = new List<String>();
   
    public AdditionalValidationAPIHandlerQueueble(Opportunity currentOppty){
        this.currentOpportunity = currentOppty;
    }
    
    /**
    * @description This method Queueble's Execute methods calls performs all Pre-DO stage validations.   
    * @author Sayalee | 14/11/2024
    * @param qtx 
    **/
    public void execute(QueueableContext qtx) {
        
        try{
            
            List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();
            List<String> sendBackTaskTypes = new List<String> {};
                
                //Step 1 - Call Repayment Validation 
                AdditionalValidationService.Validation repaymentValidation = AdditionalValidationService.validateRepaymentDetail(currentOpportunity);
            if(repaymentValidation != NULL){
                validationList.add(repaymentValidation); 
                preDoValidationSendbackList.add(repaymentValidation.description);
            } 
            
            //Step 2 - Call ECC API for SOH Check
           /* AdditionalValidationService.Validation sohValidation = AdditionalValidationService.callECCAPIForSOHValidation(currentOpportunity);
            if(sohValidation != NULL){
                validationList.add(sohValidation); 
                preDoValidationSendbackList.add(sohValidation.description);
            }*/
            
            //Validations for internal BT Refinance Contract Type
            if(currentOpportunity.Contract_Type__c == GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE 
               && (currentOpportunity.Sector__c == GlobalConstants.VERTICAL_BFE || currentOpportunity.Sector__c == GlobalConstants.VERTICAL_BRE)){
                   
                   //Step 3 - Executive branch mismatch validation
                   if(!Disable_Additional_Validations__c.getInstance().Disable_Branch_Mismatch_Validation__c && !AdditionalValidationService.isValidBranch(currentOpportunity)){
                       API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('EXECUTIVE_BRANCH_MISMATCH');
                       AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                       validation.error_code = errorResponse.DeveloperName;
                       validation.description = errorResponse.Error_Message__c;
                       validationList.add(validation);
                       preDoValidationSendbackList.add(errorResponse.Error_Message__c);
                   }
                   
                   //Step 4 - Parent Vertical Mismatch Validation
                   if(!Disable_Additional_Validations__c.getInstance().Disabl_Parent_Vertical_Mismatch_Validatn__c){
                       AdditionalValidationService.Validation parentVericalVal = new AdditionalValidationService.Validation();
                       parentVericalVal = AdditionalValidationService.parentVarticalMismatchValidation(currentOpportunity);
                       if(parentVericalVal != NULL){
                           validationList.add(parentVericalVal);
                           preDoValidationSendbackList.add(parentVericalVal.description);
                       }
                   }
                   
                   //Step 5 - PCL API Validation
                   List<AdditionalValidationService.Validation> pclValidations = new List<AdditionalValidationService.Validation>();
                   /*    pclValidations = AdditionalValidationService.PCLAPIValidation(currentOpportunity,false);
                   if(!pclValidations.isEmpty()){
                       validationList.addAll(pclValidations);
                       for(AdditionalValidationService.Validation validation : pclValidations){
                           preDoValidationSendbackList.add(validation.description);
                       }
                   }*/
                   
                   //Step 6 - //EligibilityCheck API Call.
                   List<AdditionalValidationService.Validation> eligibilityValidations = new List<AdditionalValidationService.Validation>();
                   /* eligibilityValidations = AdditionalValidationService.eligibilityAPIValidation(currentOpportunity,false);
                   if(!eligibilityValidations.isEmpty()){
                       validationList.addAll(eligibilityValidations);
                       for(AdditionalValidationService.Validation validation : eligibilityValidations){
                           preDoValidationSendbackList.add(validation.description);
                       }
                   }*/
                   
                   //Step 7 - //Group Exposure API Call.
                   List<AdditionalValidationService.Validation> groupExposureValidations = new List<AdditionalValidationService.Validation>();
                   /* groupExposureValidations = AdditionalValidationService.groupExposureAPIValidation(currentOpportunity,false);
                   if(!groupExposureValidations.isEmpty()){
                       validationList.addAll(groupExposureValidations);
                       for(AdditionalValidationService.Validation validation :groupExposureValidations){
                           preDoValidationSendbackList.add(validation.description);
                       }
                   }*/
                   
               }
            
            //Step 7 - Check for Validation Errors
            boolean apiFailure = false;
            List<Case> preDOCases = CaseService.getApplicationRelatedCaseStageWise(currentOpportunity.Id,GlobalConstants.STAGE_PRE_DO,currentOpportunity);
            /* If there are any Validation failures, then we are checking if there is 
			 * PCL or Eligibility API error. If yes we will retry calling PCL and Eligibility 
			 * APIs.
			 */
            if(!validationList.isEmpty()){
                for(AdditionalValidationService.Validation validation : validationList){
                    if(retryAPIS.contains(validation.description)){
                        apiFailure = true;
                    }
                }
                //Recording all Validation Failures in Pre_DO_Validation_Send_Back__c field of Opportunity and setting Sub stage as Validation Failed.
                currentOpportunity.Pre_DO_Validation_Send_Back__c = AdditionalValidationService.formatMultiSelectPicklist(preDoValidationSendbackList);
                //currentOpportunity.Sub_Stage__c =  GlobalConstants.VALIDATION_FAILED;
                UPDATE AS SYSTEM currentOpportunity;
                //If PCL/Eligibility API Failure exists then Retry API calls
                if(apiFailure){
                    Integer enqueuedJobs = [SELECT count() FROM AsyncApexJob where ApexClass.Name = 'RetryAdditionalValidationBatch' and Status IN ('Processing','Preparing','Queued')];
                    System.debug('enqueuedJobs : '+enqueuedJobs);
                    if(enqueuedJobs <= 0){
                        //Call the batch from here
                        system.schedule('PreDOAddValidation',FOSNotificationOnTaskCompletionHandler.createCronExp(), new RetryAdditionalValidationBatch());
                    }
                }
                
            }else{
                /* When there are no Validation Failures exists, AND;
                 * If Vehicle Type is = PV OR SOT OR Tractor (With Contract Type = New); 
                 * Flow ends here, We will set stage = DO Issuance and Trigger FOS Notificaton
                 * If Vehicle Type is = Tractor OR POCL (With Contract Type != New); 
                 * RC limit API is called.
                 */

                 //this list holds the Vahicle Type values for which the RC limit will be checked.
                List<String> rcEnabledVehicleTypes  = 	App_Constants__mdt.getInstance('RC_Limit_enabled_Vehicle_Types').Value__c.split(',');
                //this list holds the Vahicle Type values for which the RC limit will Not be checked.
                List<String> rcDisabledVehicleTypes = 	App_Constants__mdt.getInstance('RC_Limit_Disabled_Vehicle_Types').Value__c.split(',');
                
                if( rcDisabledVehicleTypes.contains(currentOpportunity.Vehicle_Type__c) || (currentOpportunity.Vehicle_Type__c == GlobalConstants.VEHICLE_TYPE_TRACTOR && currentOpportunity.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW)) 
                {
                    
                    // notify to FOS  
                    if(!Test.isRunningTest()){  
                        FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(currentOpportunity,sendBackTaskTypes,preDOCases);
                    }     
                    
                    currentOpportunity.StageName = GlobalConstants.DO_ISSUANCE;
                    currentOpportunity.FOS_Stage__c = GlobalConstants.DO_ISSUANCE;
                    currentOpportunity.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
                    currentOpportunity.DO_Number__c = Utility.getDONumber(currentOpportunity.Id); // this needs to update based on format
                    
                }else if( rcEnabledVehicleTypes.contains(currentOpportunity.Vehicle_Type__c) && currentOpportunity.Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_NEW){
                             
                             RCLimitOperations.getRCLimitForRelatedDealers(new List<Opportunity> {currentOpportunity},false);
                         }
                currentOpportunity.Pre_DO_Validation_Send_Back__c = '';
                UPDATE AS SYSTEM currentOpportunity;
            }
            
            /* When there are validation errors but still no API failures.
               Notification. is triggered.*/   
            if(!validationList.isEmpty() && !apiFailure && !Test.isRunningTest()){
                // notify to FOS
                FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(currentOpportunity,sendBackTaskTypes,preDOCases);     
            }
            
            updateChecklistAndContentVersion();
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
        finally{
            Log.saveLogs();
        }   
    }     
    
    /**
    * @description This method is created to insert/update Integration Checklists and related ContentVersions.
    * @author Sayalee Kulkarni | 25-Oct-2024 
    * @return void
    **/
    public static void updateChecklistAndContentVersion(){

        Map<String,Id> tempMap = new Map<String,Id>();  
        
        //Inserting Integration Checklist
        List<ContentVersion> contentVersionsToBeInserted = new List<ContentVersion>();
        if(!integrationChecklistMap.values().isEmpty()){
            upsert integrationChecklistMap.values();
        }
        //Inserting Content Versions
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
}