/**
** @author        Sayalee 
** @date          24/02/2024
** @description   This class is used get Repayment Schedules before Document Generation
** Test class : GetRepaymentSchedulerHandlerQueuebleTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni       24/02/2024       UDBTEY-5489    Initial Version
**
*/
public class GetRepaymentSchedulerHandlerQueueble implements System.Queueable,Database.AllowsCallouts{
		
    Id applicationId;
    String action;
    String message;
    Document_Checklist__c docChecklistRec;
    
    public GetRepaymentSchedulerHandlerQueueble(Id applicationId, String action, Document_Checklist__c docChecklistRec){
        this.applicationId = applicationId;
        this.action = action;
        this.docChecklistRec = docChecklistRec;
    } 
    
    public void execute(QueueableContext context) {
      
        Boolean sendDocGenerationFailureNotification = false;
        List<Document_Checklist__c> documentChecklistRecords;
        Integer statusCode ;
        try{
           
            LMSSetRepaymentScheduleHandler.allowOpportunityUpdate = FALSE;
            LMSSetRepaymentScheduleHandler.allowLoanAssetUpdate = FALSE;
            LMSSetRepaymentScheduleHandler.deferDML();
            Opportunity opprtRecord = [SELECT Id,CreatedDate,Update_API_Counter__c From Opportunity WHERE Id=:applicationId WITH SYSTEM_MODE];

            Boolean moveToNextStage = true;
            LMS_Mappings__mdt moveToNextStageCongMtd = LMS_Mappings__mdt.getInstance('Skip_MoveToNext_Stage_Flag_Date');
            if(opprtRecord.Update_API_Counter__c == null){
                if(moveToNextStageCongMtd != null && moveToNextStageCongMtd.Value__c != null){
                    moveToNextStage = opprtRecord.CreatedDate <= DateTime.valueOf(moveToNextStageCongMtd.Value__c) ? false : true;
                }
            }
            else{
                moveToNextStage =false;
            }
            LMSSetRepaymentScheduleHandler lmsSetRepHandler = new LMSSetRepaymentScheduleHandler(applicationId,moveToNextStage);
            
            IntegrationUtility.ResponseWrapper  response = lmsSetRepHandler.updateApplication();

            String fieldSetName = DocumentService.getFieldSetByAction(GlobalConstants.ACTION_GENERATE_DOCUMENTS);
            String actionField = DocumentService.getIsRequiredFieldByAction(GlobalConstants.ACTION_GENERATE_DOCUMENTS);
            documentChecklistRecords = DocumentService.getDocumentChecklistByAction(applicationId, actionField);
            IntegrationUtility.ResponseWrapper responseWrap;
            statusCode = response != null ? response.statusCode : statusCode;
            
            if (response != null && response.statusCode == 200) {
                // Check for failureMessage in the response - if present, skip next API call
                Map < String, Object > result = response.response != null ? (Map < String, Object > ) System.JSON.deserializeUntyped(response.response) : null;
                String failureMessage = result != null && result.containsKey('failureMessage') && result.get('failureMessage') != null ? (String) result.get('failureMessage') : null;
                
                if (String.isNotBlank(failureMessage)) {
                    // API returned 200 but has failure message - skip calling next API
                    message = 'Update API succeeded with partial failure: ' + failureMessage;
                    sendDocGenerationFailureNotification = true;
                } else {
                    // Full success - proceed with Repayment Schedule API
                    LMSGetRepaymentScheduleHandler.allowOpportunityUpdate = FALSE;
                    LMSGetRepaymentScheduleHandler repaymentSchedules = new LMSGetRepaymentScheduleHandler(applicationId);
                    responseWrap = repaymentSchedules.getRepaymentSchedule();
                    statusCode = responseWrap != null ? responseWrap.statusCode : statusCode;
                    if(responseWrap != NULL && responseWrap.statusCode == 200){
                        //Generating Documents
                        List<Action_Event__e> actionEvents = new List<Action_Event__e>();
                        actionEvents.add(new Action_Event__e(Action__c= GlobalConstants.ACTION_GENERATE_DOCUMENTS, Application_Id__c = applicationId));
                        // Call method to publish events
                        List<Database.SaveResult> results = EventBus.publish(actionEvents);
                    } else {
                        LMSGetRepaymentScheduleHandler.responseWrapper repaymentResponse = LMSGetRepaymentScheduleHandler.parse(responseWrap.response);
                        message = 'Update API has failed with status code as ' + responseWrap.statusCode + ' and error is ' + repaymentResponse.errorDesc;
                        sendDocGenerationFailureNotification = true;
                    }
                }
            } else {
                Map < String, Object > result = (Map < String, Object > ) System.JSON.deserializeUntyped(response.response);
                String errorDesc = result.containsKey('errorDesc') ? (String) result.get('errorDesc') : 'Unknown error occurred';
                message = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + errorDesc;
                sendDocGenerationFailureNotification = true;
            }
        }Catch(Exception e){
            Log.error(e, Log.SeverityType.High);
            sendDocGenerationFailureNotification = true;
        }finally{
            if(sendDocGenerationFailureNotification){
                Boolean isRetry = false;
                Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
                if(retryErrorCode.contains(statusCode)) {
                    isRetry = true;
                }
                if(String.isBlank(message)){
                     message = 'Update API has failed with status code as ' + statusCode;
                }
                sendDocFailureFOSNotification(message, documentChecklistRecords, isRetry );
            }
            LMSSetRepaymentScheduleHandler.allowLoanAssetUpdate = TRUE;
            LMSSetRepaymentScheduleHandler.allowOpportunityUpdate = TRUE;
            LMSSetRepaymentScheduleHandler.performDML();
            Log.saveLogs();
        }
    }
/**
    * @description sendDocFailureFOSNotification - Sending Document Generation Failure Notification to FOS 
    * @param String message, List<Document_Checklist__c> docChecklists
    * @return void
    */
    public void sendDocFailureFOSNotification(String message, List<Document_Checklist__c> docChecklists, Boolean isRetry ){
        String retryLimitStr = LMS_Mappings__mdt.getInstance('Retry_Limit').Value__c ;
        Integer retryLimit = retryLimitStr != null ? Integer.valueOf(retryLimitStr) -1  : null;
        // Update document checklist record status to Failed to allow re-try
        for(Document_Checklist__c docChecklist : docChecklists){
            if(docChecklist.Document_Generation_Status__c == GlobalConstants.INITIATED){
                docChecklist.Retry_Count__c = docChecklist.Retry_Count__c!= null ? docChecklist.Retry_Count__c : 0;
                if( isRetry &&  docChecklist.Retry_Count__c < retryLimit){
                    docChecklist.Retry_Count__c += 1;
                } else {
                    isRetry = false;
                    docChecklist.Retry_Count__c = 0;
                    docChecklist.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_FAILED;
                }
            }
        }
        update as system docChecklists;   
        
        
        List<Opportunity> loanApplicationList = Utility.getLoanApplicationExternalId(applicationId);
        if(isRetry && !Test.isRunningTest() ){
            System.enqueueJob(new GetRepaymentSchedulerHandlerQueueble(applicationId, action,docChecklistRec));
        } else {
            // forming response wrapper
            CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(loanApplicationList[0].Application_Id__c, GlobalConstants.ACTION_GENERATE_DOCUMENTS);
            CustomAPIResponse.Data custrespData =  new CustomAPIResponse.Data(requestInfo,message,docChecklists,false);
            CustomAPIResponse customAPIresp = new CustomAPIResponse(GlobalConstants.FAILED,custrespData);
            
            // call the FOS notification queueable job
            FOSNotificationQueueable fosNotifiQueueJob = new FOSNotificationQueueable(loanApplicationList[0].Id,customAPIresp);
            if(!Test.isRunningTest() ){
                System.enqueueJob(fosNotifiQueueJob);
            }
            
        }
        //FOSAPIIntegrationHandler.sendNotification(loanApplicationList[0].Id, new CustomAPIResponse(GlobalConstants.FAILED, new CustomAPIResponse.Data(requestInfo, 
                                                                                                                              //   message,docChecklists, 
                                                                                                                              //  false)));
    }
}