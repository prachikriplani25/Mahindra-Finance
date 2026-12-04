/**
** @author        Abdul
** @date          30/05/2025
** @description   This class is used to generate documents in Async process
** Test class : GenerateDocumentQueueableTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            30/05/2023     UDBTEY-1302      Initial Version
**
*/
public without sharing class GenerateDocumentQueueable implements Queueable,Database.AllowsCallouts {
    
    Id applicationId;
    String action;
    Document_Checklist__c docChecklistRec;
	boolean isSuccess = false;
    Integer queueableDepth = 1;
    Boolean isRetry = false;
    Boolean isNextJobEnqueued = false;
    Set<String> alreadyProcessedId = new Set<String>();
    public static String vendor;
    Integer retryLimit ;
    Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
    Integer isCloudSignOnly;
    
    /**
     * @description constructor
     * @param applicationId
     * @param action
     * @param docChecklistRec
     */
 	public GenerateDocumentQueueable(Id applicationId, String action, Document_Checklist__c docChecklistRec, Integer isCloudSignOnly){
        this.applicationId = applicationId;
        this.action = action;
        this.docChecklistRec = docChecklistRec;
        this.isCloudSignOnly = isCloudSignOnly;
    }
    
    /**
     * @description constructor
     * @param applicationId
     * @param action
     * @param docChecklistRec
     */
 	public GenerateDocumentQueueable(Id applicationId, String action, Document_Checklist__c docChecklistRec){
        this.applicationId = applicationId;
        this.action = action;
        this.docChecklistRec = docChecklistRec;
    }
    /**
     * @description constructor
     * @param applicationId
     * @param action
     * @param docChecklistRec
     * @param alreadyProcessedId
     */
 	public GenerateDocumentQueueable(Id applicationId, String action, Document_Checklist__c docChecklistRec, Set<String> alreadyProcessedId){
        this.applicationId = applicationId;
        this.action = action;
        this.docChecklistRec = docChecklistRec;
        this.alreadyProcessedId = alreadyProcessedId;
    }
    
    /**
     * @description constructor
     * @param depth
     */
    public GenerateDocumentQueueable(Integer depth) {
        queueableDepth = depth;
    }
    
    /**
     * @description set depth of queueable
     * @param queueableDepth
     */
    public void setQueueableDepth(Integer queueableDepth){
        this.queueableDepth = queueableDepth;
    }

    /********************************************************
    *  Method Name: execute
    *  Author Name: Abdul Hussain
    * @description To get Ops User CheckList Items
    * @param context QueueableContext
    */
    public void execute(QueueableContext context) {
        String retryLimitStr = LMS_Mappings__mdt.getInstance('Retry_Limit').Value__c;
        retryLimit = retryLimitStr != null ? Integer.valueOf(retryLimitStr) - 1 : null;
        Boolean callNextAction = true;
        String statusField = DocumentService.getStatusFieldByAction(action);
        
        if(docChecklistRec != null){
            try{
                alreadyProcessedId.add(docChecklistRec.Id);
                // for generatedocuments action   
                if(action == GlobalConstants.ACTION_GENERATE_DOCUMENTS){
                    if(docChecklistRec.Document_Generation_Status__c == GlobalConstants.INITIATED ){
                        generateDocumentAddToDMS(docChecklistRec);
                    }
                    // If Document_Generation_Status__c is DMS - Failed or Document Generation - Add to DMS start 
                    else if(docChecklistRec.Document_Generation_Status__c == GlobalConstants.DMS_FAILED ||
                            docChecklistRec.Document_Generation_Status__c == GlobalConstants.DOCUMENT_GENERATED_ADD_TO_DMS){
                                IntegrationUtility.ResponseWrapper response = DMSAddIntegrationHandler.addDocumentToDMS(docChecklistRec); 
                                if(response.statuscode == 200 && response.isSuccess){
                                    docChecklistRec.Document_Generation_Status__c = GlobalConstants.COMPLETED;   
                                } else if(retryErrorCode.contains(response.statusCode) && docChecklistRec.Retry_Count__c < retryLimit){
                                    docChecklistRec.Retry_Count__c += 1;
                                    isRetry = true;
                                    docChecklistRec.Document_Generation_Status__c = GlobalConstants.DMS_FAILED; 
                                }  else {
                                    docChecklistRec.Document_Generation_Status__c = GlobalConstants.DMS_FAILED; 
                                }
                            } // end changes Document_Generation_Status__c is DMS - Failed or Document Generation - Add to DMS start 
                }
                else if(action == GlobalConstants.LEEGALITY_ESIGN_DOCUMENT_API){
                    callNextAction = false;
                    LeegalityGetEsignDocIntegrationHandler.getEsignedDocument(docChecklistRec);
                }
                // for initiateestamp action   
                else if(action == GlobalConstants.ACTION_INITIATE_ESTAMP){
                    // If estamp status is initiated
                    if(docChecklistRec.eStamp_Status__c == GlobalConstants.INITIATED){
                        Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
                        IntegrationUtility.ResponseWrapper response = EStampIntegrationHandler.getDMSData(docChecklistRec, retryLimit,retryErrorCode);
                        isRetry = response.needRetry;
                        system.debug('isRetry'+isRetry);
                        if(!isRetry){
                            if(response != null){
                                String data = EStampIntegrationHandler.getDMSString(response);
                                if(String.isblank(data) && !isRetry){
                                    system.debug('data'+data);
                                    throw new GenericException(docChecklistRec.Document_Name__c+' file not exist for estamp');
                                }
                                // call estamp
                           		EStampIntegrationHandler.geteStamp(applicationId, docChecklistRec, retryLimit, data, retryErrorCode);
                           		isNextJobEnqueued = true;
                            }
                            else{
                                throw new GenericException(docChecklistRec.Document_Name__c+' getDMS failed for estamp');
                            }
                          
                        }
                    }
                    
                    // If estamp status is DMS - Failed or eStamped - Add to DMS
                    else if(docChecklistRec.eStamp_Status__c == GlobalConstants.DMS_FAILED ||
                            docChecklistRec.eStamp_Status__c == GlobalConstants.ESTAMP_ADD_TO_DMS){
                                IntegrationUtility.ResponseWrapper response = DMSAddIntegrationHandler.addDocumentToDMS(docChecklistRec); 
                                if(response.statuscode == 200 && response.isSuccess){
                                    docChecklistRec.eStamp_Status__c = GlobalConstants.COMPLETED;   
                                } else if(retryErrorCode.contains(response.statusCode) && docChecklistRec.Retry_Count__c < retryLimit){
                                    docChecklistRec.Retry_Count__c += 1;
                                    isRetry = true;
                                    docChecklistRec.eStamp_Status__c = GlobalConstants.DMS_FAILED; 
                                }  else {
                                    docChecklistRec.eStamp_Status__c = GlobalConstants.DMS_FAILED; 
                                }
                            }
                }
                // for initiateesign action   
                else if(action == GlobalConstants.ACTION_INITIATE_ESIGN){
                    boolean sendNotification = isTriggereSignNotification(applicationId);
                    List<ESignService.SignerInfo> allSignerInfo = new List<ESignService.SignerInfo>();
                    
                    // If esign status is initiated
                    // UDBTEY-3223 RG : Added the false condition for isphysical signed for normal scenario
                    if(docChecklistRec.Is_Physical_Signed__c == false && docChecklistRec.eSign_Status__c == GlobalConstants.INITIATED){
                        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
                        
                        // esign status updated in signApplicants method
                        if(isCloudSignOnly == NULL || isCloudSignOnly == 0){
                            response = ESignService.signApplicants(applicationId, docChecklistRec, sendNotification,retryLimit);
                            isRetry = response.needRetry;
                        } else if(isCloudSignOnly != NULL && isCloudSignOnly == 1){
                            //response = ESignService.signApplicants(applicationId, docChecklistRec, sendNotification,retryLimit,isCloudSignOnly); 
                            docChecklistRec.Only_Mahindra_Rep_Signature__c = true;
                            allSignerInfo.add(ESignService.getHsmSignerInfo(applicationId, docChecklistRec));
                            vendor = vendor == null ? App_Constants__mdt.getInstance('esign_vendor').Value__c : vendor;
                            response = vendor == GlobalConstants.LEEGALITY_VENDOR ? 
                                LeegalityEsignIntegrationHandler.getEsign(applicationId, docChecklistRec, allSignerInfo) : 
                                EsignIntegrationHandler.getEsign(applicationId, docChecklistRec, allSignerInfo,retryLimit);
                            isRetry = response.needRetry;
                        }
                    }
                    // UDBTEY-3223 RG: Added if clause if checklist record is physically signed and e-sign is initiated, e-sign request will only be sent to Mahindra Rep
                    else if(docChecklistRec.Is_Physical_Signed__c == true && docChecklistRec.eSign_Status__c == GlobalConstants.INITIATED){
                        allSignerInfo.add(ESignService.getHsmSignerInfo(applicationId, docChecklistRec));
                        vendor = vendor == null ? App_Constants__mdt.getInstance('esign_vendor').Value__c : vendor;
                        IntegrationUtility.ResponseWrapper response = vendor == GlobalConstants.LEEGALITY_VENDOR ? 
                            LeegalityEsignIntegrationHandler.getEsign(applicationId, docChecklistRec, allSignerInfo) : 
                            EsignIntegrationHandler.getEsign(applicationId, docChecklistRec, allSignerInfo,retryLimit);
                        isRetry = response.needRetry;
                    }
                    // If esign status is eSigned - Add to DMS
                    else if(docChecklistRec.eSign_Status__c == GlobalConstants.DMS_FAILED ||
                        docChecklistRec.eSign_Status__c == GlobalConstants.ESIGNED_ADD_TO_DMS){
                        IntegrationUtility.ResponseWrapper response = DMSAddIntegrationHandler.addDocumentToDMS(docChecklistRec); 
                        if(response.statuscode == 200 && response.isSuccess == true){
                            docChecklistRec.eSign_Status__c = docChecklistRec.Only_Mahindra_Rep_Signature__c == true ? GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE : GlobalConstants.COMPLETED;
                        } else if(retryErrorCode.contains(response.statusCode) && docChecklistRec.Retry_Count__c < retryLimit){
                            docChecklistRec.Retry_Count__c += 1;
                            isRetry = true;
                            docChecklistRec.eSign_Status__c = GlobalConstants.DMS_FAILED; 
                        } else {
                            docChecklistRec.eSign_Status__c = GlobalConstants.DMS_FAILED; 
                        }
                    }
                    //for resend document 
                    else if(docChecklistRec.eSign_Status__c == GlobalConstants.ESIGN_IN_PROGRESS){
                        List<Integration_Checklist__c> integChecklists = new List<Integration_Checklist__c>();
                        List<IntegrationUtility.ResponseWrapper> responses = new List<IntegrationUtility.ResponseWrapper>();
                         
                        if(isCloudSignOnly != NULL && isCloudSignOnly == 1){
                            IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
                            //response = ESignService.signApplicants(applicationId, docChecklistRec, sendNotification,retryLimit,isCloudSignOnly); 

                            allSignerInfo.add(ESignService.getHsmSignerInfo(applicationId, docChecklistRec));
                            vendor = vendor == null ? App_Constants__mdt.getInstance('esign_vendor').Value__c : vendor;
                            response = vendor == GlobalConstants.LEEGALITY_VENDOR ? 
                                LeegalityEsignIntegrationHandler.getEsign(applicationId, docChecklistRec, allSignerInfo) : 
                                EsignIntegrationHandler.getEsign(applicationId, docChecklistRec, allSignerInfo, retryLimit);
                            isRetry = response.needRetry;
                            integChecklists.add(response.checklistRecord);
                        } else {
                            responses = ESignResendInvitationIntegraionHandler.getEsignResendInvitation(docChecklistRec.Loan__c, docChecklistRec.Id);
                            for(IntegrationUtility.ResponseWrapper apiResponse : responses){
                                integChecklists.add(apiResponse.checklistRecord);
                            }
                        }

                        if(!integChecklists.isEmpty()){
                            upsert as system integChecklists;
                        }
                    } 
                } 
                
            }
            catch(Exception ex){
                String statusValue;
               
                statusValue = (statusField == 'Document_Generation_Status__c' ? 
                               				  'Document Generation - Failed':
                               				  (statusField == 'eStamp_Status__c' ? 
                                               				  'eStamp - Failed': 
                                               				  'eSign - Failed'));
    
                // Change document stage to failed
                docChecklistRec.put(statusField, statusValue);

                String errorCode ;
                if(ex.getTypeName() == 'GenericException'){
                    GenericException e = (GenericException)ex;
                    errorCode = e.errorCode;
                }
                API_Response_Mapping__mdt responseMapping = API_Response_Mapping__mdt.getInstance(errorCode);

                // Set error message
                docChecklistRec.Integration_Stage_Message__c = (responseMapping != NULL && responseMapping.Error_Message__c != NULL) ? responseMapping.Error_Message__c : ex.getMessage();

                // Create Log
                Log.error(ex, Log.SeverityType.High);
            }         
            finally{
                if(callNextAction){ 
                    // Create new instance of document checklist. Updating same instance cause issue of updating old dml identifier on the same instance
                    Document_Checklist__c checkListRec = new Document_Checklist__c(ID = docChecklistRec.Id);
                    checkListRec.put(statusField, docChecklistRec.get(statusField));
                    checkListRec.Integration_Stage_Message__c = docChecklistRec.Integration_Stage_Message__c;
                    if(action == GlobalConstants.ACTION_INITIATE_ESIGN && isCloudSignOnly != NULL && isCloudSignOnly == 1){
                        checkListRec.Only_Mahindra_Rep_Signature__c = true;
                    }
                    if(!isRetry){
                        checkListRec.Retry_Count__c = 0;
                    }
                    update AS SYSTEM checkListRec;
                    
                    // save logs
                    Log.saveLogs();
                    // This is to enqueue next document job (limit 1 enqueue per queueable)
                    if(!isNextJobEnqueued){
                        checkAndEnqueueJob(applicationId, action);
                    }
                }
            }
        }
    }

    /********************************************************
    * @description This method checks all the document status based on action and notify FOS
    * @param applicationId
    * @param action
    */
    public static void notifyFOS(String applicationId, String action) {
        
        DocumentFinalizer finalizer = new DocumentFinalizer(applicationId, action) ;
        System.attachFinalizer(finalizer);   
    }

    /********************************************************
    * @description this method checks if any document check with the passed stage found then enqueu ot for next job
    * @param applicationId
    * @param action
    */
    private  void checkAndEnqueueJob(Id applicationId, String action) {

		System.debug(LoggingLevel.INFO, 'applicationId : ' + applicationId);
        System.debug(LoggingLevel.INFO, 'action : ' + action);
        if(action != null){
            List<Document_Checklist__c> alldocumentChecklist = new List<Document_Checklist__c>();
            String statusField = DocumentService.getStatusFieldByAction(action);
            if(isRetry){
                alldocumentChecklist.add(docChecklistRec);
            } else {
                
                
                // Get all the document checklist where status is initiated
                alldocumentChecklist = DocumentService.getInitiatedAndInProgessDocumentChecklist(applicationId, statusField, action);
                if(alreadyProcessedId != null && alreadyProcessedId.size() > 0){
                    Map<Id,Document_Checklist__c> docMap = new Map<Id,Document_Checklist__c>(alldocumentChecklist);
                    for(Document_Checklist__c doc : alldocumentChecklist){
                        if(alreadyProcessedId.contains(doc.Id)){
                            docMap.remove(doc.Id);
                        }
                    }
                    if(!docMap.isEMPTY()) {
                        alldocumentChecklist = docMap.values();
                    } else {
                        alldocumentChecklist = new List<Document_Checklist__c>();
                    }
                }
            }
            // If we have records to be processed furture
            if(!alldocumentChecklist.isEMPTY()){ 
                // Queue is allowed to run only for predefined times i.e. 10 for now
                String depth = App_Constants__mdt.getInstance('Document_Queueable_Job_Limit').Value__c;
                if(this.queueableDepth < Integer.valueof(depth)){
                    this.queueableDepth++;
                    Document_Checklist__c pendingChecklist = alldocumentChecklist[0];
                    GenerateDocumentQueueable queuejob = new GenerateDocumentQueueable(applicationId, action, pendingChecklist, alreadyProcessedId);
                    queuejob.setQueueableDepth(this.queueableDepth);
                    // Skipping for test class
                    if(!Test.isRunningTest()){ 
                        System.enqueueJob(queuejob);
                    }
                }     
            }
            // When there is no record in initiated status
            else{   
                // Get Action Field i.e. either Is_System_Generated__c, eStamp_Needed__c, eSign_Needed__c based on action
                String actionField = DocumentService.getIsRequiredFieldByAction(action);

                // Get all the document checklist where the action field is true
                List<Document_Checklist__c> documentChecklist = DocumentService.getDocumentChecklistByAction(applicationId, actionField);
                boolean isInProgress = false;

                for(Document_Checklist__c docList: documentChecklist){
                    Object statusObj = docList.get(statusField);
                    String statusValue = statusObj != null ? (String)statusObj : '';
                    // If status is not completed nor failed that means document checklist is in process
                    if(statusValue != 'Completed' && statusValue != GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE && !statusValue.contains('Failed')){
                        isInProgress = true;
                    }
                }
                // If nothing in progress then notify FOS
                if(!isInProgress){
                    if(documentChecklist.size() != 0 && documentChecklist[0].Loan__r.StageName !=  GlobalConstants.DO_ISSUANCE){
                		notifyFOS(applicationId, action);
                    }
                }
            }
                
        }
    }

    /********************************************************
    *  Method Name: generateDocumentAddToDMS
    *  Author Name: Abdul Hussain
    * @description To generate and add the document to DMS
    * @param docChecklistRec
    */
    @TestVisible
    private void generateDocumentAddToDMS(Document_Checklist__c docChecklistRec){
        String vfPageName;
        Blob pdfBlob;
        Integer statusCode; 
        vfPageName = docChecklistRec.Document_Master__r.VF_PageName__c;
        String documentName = docChecklistRec.Document_Master__r.Document_Name__c;
        
        if(vfPageName != null){
            PageReference pageRef = new PageReference('/apex/' + vfPageName);
            pageRef.getParameters().put('id', applicationId);
            if(docChecklistRec.Applicant__c != null){
                pageRef.getParameters().put('applicantId', docChecklistRec.Applicant__c);
            }
            if(!Test.isRunningTest()) {    
                pdfBlob = pageRef.getContentAsPdf();  
            }else { 
                pdfBlob = Blob.valueOf('Test');
            }
            List<ContentVersion> contentVersionList = new List<ContentVersion>();
            contentVersionList.add(new ContentVersion(VersionData = pdfBlob, 
                                                      Title = docChecklistRec.Document_Name__c, 
                                                      Document_Type__c='Callout Request',
                                                      PathOnClient = docChecklistRec.Document_Name__c+'.pdf', 
                                                      FirstPublishLocationId = docChecklistRec.Id));
            
            IntegrationUtility.ResponseWrapper response = DMSAddIntegrationHandler.addDMSDocument(applicationId, pdfBlob, docChecklistRec,
                                                    GlobalConstants.DOCUMENT_GENERATED);
            statusCode = response != null ? response.statusCode : statusCode;
            if(response.statusCode == 200 && response.isSuccess == true){
            	Insert AS SYSTEM contentVersionList;
                docChecklistRec.Document_Generation_Status__c = GlobalConstants.COMPLETED;
                Utility.shareContent(Utility.getIntegrationUser(), contentVersionList[0].Id);
            }
            else{
                docChecklistRec.Document_Generation_Status__c = GlobalConstants.DMS_FAILED;
            }   
            
        	}else if(docChecklistRec != NULL && docChecklistRec.Document_Master__c != NULL && documentName != NULL && (documentName.containsIgnoreCase('Combined') || documentName.containsIgnoreCase(GlobalConstants.FORM_60))){
         	 
              IntegrationUtility.ResponseWrapper pdfGenerationResponse;
              IntegrationUtility.ResponseWrapper dmsResponse; 
              if(documentName.containsIgnoreCase('Combined')){
                CombinedDocumentIntegrationHandler.deferDML();
                pdfGenerationResponse =  CombinedDocumentIntegrationHandler.generateCombinedDocument(applicationId);
              } else if(documentName.containsIgnoreCase(GlobalConstants.FORM_60) && docChecklistRec.Applicant__c != null){
                FormSixtyDocumentIntegrationHandler.deferDML();
                pdfGenerationResponse =  FormSixtyDocumentIntegrationHandler.generateForm60Document(applicationId, docChecklistRec.Applicant__c);
              }

             /* statusCode = pdfGenerationResponse != null ? pdfGenerationResponse.statusCode : statusCode;
              /*if(pdfGenerationResponse.statusCode == 200){
    
              	  Map<String,Object> responseMap = (Map<String,Object>)JSON.deserializeUntyped(pdfGenerationResponse.response);
                  if((String)responseMap.get('status') == GlobalConstants.SUCCESS){
                      dmsResponse = DMSAddIntegrationHandler.addDMSDocument(applicationId, EncodingUtil.base64Decode((String) responseMap.get('content')), docChecklistRec,'');
                      statusCode = dmsResponse != null ? dmsResponse.statusCode : statusCode;
                      if(dmsResponse.statuscode == 200 && dmsResponse.isSuccess == true){
                          docChecklistRec.Document_Generation_Status__c = GlobalConstants.COMPLETED; 
                      }else{
                          docChecklistRec.Document_Generation_Status__c = GlobalConstants.DMS_FAILED;
                      }
                  }
                  else{
                      docChecklistRec.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_FAILED;
                  }
              }else{
                docChecklistRec.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_FAILED;
            } */
                //start Memory-optimized changes 
                List<ContentVersion> contentVers = Utility.getContentVersion(docChecklistRec.Id, docChecklistRec.Document_Name__c);
                //String fileContent;
                if(pdfGenerationResponse != null){
                    // Memory-optimized: Extract fields individually without full deserialization
                    EStampResponseWrapper stampResponse = EStampResponseWrapper.parse(pdfGenerationResponse.response);
                    pdfGenerationResponse.response = null;
                    String status = stampResponse.status;
                    String content = null;
                    String message = null;                    
                    if('success'.equals(status)) {
                        content = stampResponse.content;
                        stampResponse.content = null;
                    } else {
                        message = stampResponse.message;
                    }                   
                    // Clear response.response to free memory immediately
                    String originalResponse = pdfGenerationResponse.response;
                    pdfGenerationResponse.response = null;                    
                    if(String.isNotBlank(status) && status == 'success' && String.isNotBlank(content)){
                        pdfGenerationResponse = new IntegrationUtility.ResponseWrapper();
                        if( contentVers != null && !contentVers.isEMpty()){
                            Utility.createFileVersion(content,contentVers[0]);
                        }
                        else{
                            Utility.createContentVersion(content, docChecklistRec.Document_Name__c, docChecklistRec.Document_Name__c+'.pdf', docChecklistRec.Id);
                        }
                        docChecklistRec.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATED_ADD_TO_DMS;
                        docChecklistRec.Retry_Count__c = 0;                       
                        // Clear content immediately after use
                        content = null;
                    }else{
                        docChecklistRec.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_FAILED;
                        docChecklistRec.Integration_Stage_Message__c = message;
                    }                    
                    // Clear all variables to help GC
                    originalResponse = null;
                    status = null;
                    content = null;
                    message = null;
                }else{
                docChecklistRec.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATION_FAILED;
            } //end Memory-optimized changes              
        }else{
            throw new GenericException(GlobalConstants.DOCUMENT_GENERATION_DOAPI_EXCEPTION);
        }
        if(retryErrorCode.contains(statusCode) && docChecklistRec.Retry_Count__c < retryLimit) {
            docChecklistRec.Retry_Count__c += 1;
            isRetry = true;
            docChecklistRec.Document_Generation_Status__c = GlobalConstants.INITIATED;
        }
        // Not needed as in finally we are updating it
        //Update as System docChecklistRec;
        if(documentName.containsIgnoreCase('Combined')){
        CombinedDocumentIntegrationHandler.performDML();
        } else if(documentName.containsIgnoreCase(GlobalConstants.FORM_60)){
        FormSixtyDocumentIntegrationHandler.performDML();
        }
        //Start > added new changes related to Document generation Status > add to DMS
       if(docChecklistRec != null && docChecklistRec.Document_Generation_Status__c == GlobalConstants.DOCUMENT_GENERATED_ADD_TO_DMS){
            System.enqueueJob(new GenerateDocumentQueueable(applicationId, GlobalConstants.ACTION_GENERATE_DOCUMENTS, docChecklistRec));
            isNextJobEnqueued = true;
        }// End 
    }

    /**
     * @description this method set if notification to be send for esign request
     * @param applicantId
     * @return boolean
     */
	private boolean isTriggereSignNotification(Id applicantId){
        List<Document_Checklist__c> documentsWithApplicantEsignInitiatedStage = new List<Document_Checklist__c>(); 
        
    	//Getting all the Document Checklists related to current application and with 'is_eSign_Needed__c' checkbox checked
        for(Document_Checklist__c docCheckList: DocumentService.getDocumentChecklistByAction(applicationId, 'is_eSign_Needed__c')){
                
           //Filtering out Document Checklists having stage Applicants Esign Initiated
           if(docCheckList.eSign_Status__c == GlobalConstants.INITIATED){
                documentsWithApplicantEsignInitiatedStage.add(docCheckList);
           }
       }
            
        /*If currently, we have more than 1 Document Checklists having stage Applicants Esign Initiated, 
        then we do not have to send notification. In case there is only 1 and last Document Checklists 
        having stage Applicants Esign Initiated then only we have to send notification to applicant*/
        boolean sendNotification = false;
        if(documentsWithApplicantEsignInitiatedStage.size() == 1){
            sendNotification = true; 
        }
        return sendNotification;
    }
    
}