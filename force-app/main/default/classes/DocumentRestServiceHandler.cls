/**
** @author        Abdul
** @date          08/05/2023
** @description   This class is used to handle document handler for all Integrations
** Modification Log:
** Test class : FOSIntegrationRestServiceTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            18/05/2023     UDBTEY-1186      Initial Version
** Abinash Moharana		   12/08/2026	   MT-17593			Don't generate DealerLoan Letter for non-new ContractTypes
**
*/
public without sharing class DocumentRestServiceHandler implements IIntegrationCallback {
    private static String action;
    private static Boolean isIbt = false;
    private static Map<Id,List<Applicant__c>> applicantForm60 ; // UDBTEY 2860- Created variable to store list of applicants with form 60 - true
    private static Map<Id,List<Id>> applicantUndertaking;// UDBTEY 2860- Created variable to store list of applicants with form 60 - true
    private static Map<Id,List<Applicant__c>> panNameDeclaration;
    private static Set<Id> applicationIdsForACH = new Set<Id>();
	private static String esignType;
    private static Boolean isAchToBeCreated = true;
    /*******************************************************************************************************
   * @description Returns Integration_Checklist__c
   * @param  request
   * @param  response
   * @param  callbackChecklist 
   * @return Integration_Checklist__c
   */
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response,
                                             Integration_Checklist__c callbackChecklist){
    String requestBody = request.requestBody.toString();   
    action = Utility.getAction(request.requestURI);
    String documentMasterCheck = 'Is_System_Generated__c  = true';
    String fieldSetName = DocumentService.getFieldSetByAction(action);
                                                 
    // Integration_Checklist__c intgCheckListRecord; UDBTEY 2860 : As its never used.
    DocumentRestServiceParser parsedData = DocumentRestServiceParser.parse(requestBody);
    esignType = parsedData.eSignType;
    List<String> valideSignType = App_Constants__mdt.getInstance('Esign_Type').Value__c.split(',');                                            
    if(action == GlobalConstants.ACTION_INITIATE_ESTAMP){
         documentMasterCheck = 'Is_eStamp_Needed__c = true';    
    }  
    else if(action == GlobalConstants.ACTION_INITIATE_ESIGN || action == GlobalConstants.ESIGN_RESEND_INVITATION_INTEGRATION_MASTER){
        documentMasterCheck = 'Is_eSign_Needed__c = true';  
        if(String.isBlank(eSignType)){
            throw new GenericException('ER0054', true);
        }
        else if(!valideSignType.contains(eSignType)){
            throw new GenericException('ER0055', true);
        }
    } 
    Opportunity application = new Opportunity();                                             
    if(parsedData.applicationId != null ){
        List<Opportunity> loanApplications = Utility.getLoanApplicationRecords(new Set<String>{parsedData.applicationId}); 
       
        if(loanApplications != null && !loanApplications.isEmpty()){
            application = loanApplications[0];
                    }else{
            throw new GenericException('ER0006', true);
        }
        callbackChecklist.Loan__c = application.Id;
    }
    else if(parsedData.documentChecklistId == null){
        throw new GenericException('ER0005', true);                                    
    }   
    isAchToBeCreated = application.Total_No_of_Units__c == NULL || application.Total_No_of_Units__c  == 1;
	if(application != null && application.Repayment_Mode__c == GlobalConstants.REPAYMENT_MODE_ACH){
       List<Banking_Detail__c> bankingDetails = [Select Id, Mode_for_ACH_Mandate__c  
                                                 from Banking_Detail__c 
                                                 where Applicant__r.Loan__c=: application.Id
                                                 WITH SYSTEM_MODE];
       if(!bankingDetails.isEmpty() && bankingDetails[0].Mode_for_ACH_Mandate__c == GlobalConstants.SCANNED_NACH){
           applicationIdsForACH.add(application.Id);
       }
    }
    List<Document_Checklist__c> documentChecklistList = new List<Document_Checklist__c>();
    String statusField = DocumentService.getStatusFieldByAction(action);  
    Set<Id> updatedDocCheckListIds = new Set<Id>();
    // Process for passed documment checklist  
        if(parsedData.documentChecklistId != null){
        documentChecklistList = DocumentService.getDocumentChecklist(application.Id, parsedData.documentChecklistId);                                             
        if(documentChecklistList.isEmpty()){
            // throw exception that document checklist record not found
            throw new GenericException('ER0017', true);
        }
        else{
            // Update document checklist status 
            updatedDocCheckListIds = updateDocumentChecklist(documentChecklistList, statusField);
        }
    }  
    else{
                // Create document checklist
        documentChecklistList = processDocumentChecklist(application, documentMasterCheck);  
        // Update document checklist status 
    	updatedDocCheckListIds = updateDocumentChecklist(documentChecklistList,  statusField);
    }
    
    // update esign type on application
    if(action == GlobalConstants.ACTION_INITIATE_ESIGN){
        updateLoanApplication(application.Id, eSignType);
    }                                             
    CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(application.Application_Id__c, action);     
    if(updatedDocCheckListIds!=null && !updatedDocCheckListIds.isEmpty()){
        List<Document_Checklist__c>  docCheckRecords = DocumentService.getDocCheckListRecordByFieldSetName(fieldSetName,updatedDocCheckListIds);
        String message = DocumentService.getDocCheckListStatusByAction(docCheckRecords, statusField);
        String status;
        if(message == GlobalConstants.ALL_FAILED_TO_INITIATED){
            status = GlobalConstants.FAILURE;
        }else{
            status = GlobalConstants.SUCCESS;
        }
        CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo,message,docCheckRecords, false);  
        response.responseBody  = Blob.valueof(new CustomAPIResponse(status, data).toString());
        
        // enqueue the job to generate the documents
        if(action != GlobalConstants.ACTION_GENERATE_DOCUMENTS && !documentChecklistList.isEmpty()){
            
            if(parsedData.isCloudSignOnly == NULL || parsedData.isCloudSignOnly == 0){
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, action, documentChecklistList[0])); 
            }else if(parsedData.isCloudSignOnly == 1){
                System.enqueueJob(new GenerateDocumentQueueable(application.Id, action, documentChecklistList[0],parsedData.isCloudSignOnly)); 
            }
            
        }
        else{
            // Added as part of MT-3481 story to update fields before the partial update call
             /* commented as part of MT-12656 IBT story to use the calculated values on the fly    
                LMSService lmsServiceClass = new LMSService(application.Id);
                lmsServiceClass.validateAndUpdateRepaymentScheduleFields(true);
             */
           
            System.enqueueJob(new GetRepaymentSchedulerHandlerQueueble(application.Id, action, documentChecklistList[0]));                                          
        }
    }else {
        CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo); 
        response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.FAILURE,'ER0035', data).toString());
    }
    response.statusCode = 200;
    
    
    return callbackChecklist;
   }
   /**
   * @description create or update document checklist
   * @param  applicationId application Id
   * @param  masterFilter 
   * @return  updated list of document checklist
   */
   private static List<Document_Checklist__c> processDocumentChecklist(Opportunity loanRec, String masterFilter){
		Id applicationId = loanRec.Id;
       // Filtered Document Checklist
       List<Document_Checklist__c> filteredDocumentChecklistRecords = new List<Document_Checklist__c>();
       
       // Get existing document checklist
       List<Document_Checklist__c> documentChecklistRecords = DocumentService.getDocumentCheckList(applicationId, 'Document_Master__r.'+masterFilter, true);
       
       // Get document masters relevant to action
	   List<Document_Master__c> documentMasterRecords = getDocumentMasters(masterFilter);
       List<Document_Checklist__c> checklistToBeUpsert = new List<Document_Checklist__c>();
       Map<Id, Document_Master__c> documentMasterIdMap = new Map<Id, Document_Master__c>(documentMasterRecords);
       Map<Id, Document_Checklist__c> documentMasterIdCheckListMap = new Map<Id, Document_Checklist__c>();
       
       // Create map of master id and document checklist instance
       for(Document_Checklist__c checklist: documentChecklistRecords) {
           documentMasterIdCheckListMap.put(checklist.Document_Master__c, checklist);
           // Check if dms identifier is present in checklist then remove that document checklist from documentChecklistRecords instance
       }  
       
       Set<Id> allMasterIds = new Set<Id>();
       allMasterIds.addAll(documentMasterIdMap.keySet());

       //MT-17593 changes
       Id dealerLoanApprovalLetterId;
       String docName = App_Constants__mdt.getInstance('Email_API_dealerLoanApprovalLetter').Value__c;
       for (Id key : documentMasterIdMap.keySet()) {
           if (documentMasterIdMap.get(key).Document_Name__c == docName) {
               dealerLoanApprovalLetterId = key;
               break;
           }
       }
       // Remove master ids for which document checklist already present
       allMasterIds.removeAll(documentMasterIdCheckListMap.keySet());
       
       //MT-17593 changes
       if (loanRec.Contract_Type__c != 'New'){
           allMasterIds.remove(dealerLoanApprovalLetterId);
       }
       
       // Create new document checklist for the remaning masters
       queryValidApplicants(new List<Id>{applicationId}); // UDBTEY 2860- Querying all applicants under a loan application and generating map
       
       if(action == GlobalConstants.ACTION_GENERATE_DOCUMENTS){
        for(Id masterId: allMasterIds){
            checklistToBeUpsert.addAll(createChecklistCriteria(applicationId,documentMasterIdMap.get(masterId))); 
        }
       }
       // Filter Eligible Records for Checklist to be upsert //here
       for(Document_Checklist__c dc : documentChecklistRecords){
           if((dc.DMS_Identifier__c == null || dc.DMS_Identifier__c == '') && masterFilter == 'Is_System_Generated__c  = true'){
               filteredDocumentChecklistRecords.add(dc);
           } else if(masterFilter != 'Is_System_Generated__c  = true'){
               filteredDocumentChecklistRecords.add(dc);
           }
       }
       // Add existing document checklist
       checklistToBeUpsert.addAll(filteredDocumentChecklistRecords);   
       return checklistToBeUpsert;    
   }
    /**
    * @description UDBTEY 2860- Created a function to query all the applicants which meet the form 560 and name and address undetaking criteria
    * @author Rohit Goel | 18-09-2023 
    * @param applicationId 
    * @return Map<Id, List<Id>> 
    **/
    private static void queryValidApplicants(List<Id> applicationId){
        applicantForm60 = new Map<Id,List<Applicant__c>>();
        applicantUndertaking = new Map<Id,List<Id>>();
        panNameDeclaration = new Map<Id,List<Applicant__c>>();
        for(Applicant__c app : [SELECT Id,Name, Loan__c,Use_Form_60__c,Name_Address_Undertaking__c, Require_PAN_Name_Declaration__c from Applicant__c where Loan__c IN: applicationId WITH SYSTEM_MODE ]){
            if(app.Use_Form_60__c == true){
                if(applicantForm60.containsKey(app.Loan__c)){
                    applicantForm60.get(app.Loan__c).add(app);
                }
                else{
                    applicantForm60.put(app.Loan__c, new List<Applicant__c>{app});
                }
            }
           
            if(app.Name_Address_Undertaking__c == true){
                if(applicantUndertaking.containsKey(app.Loan__c)){
                    applicantUndertaking.get(app.Loan__c).add(app.Id);
                }
            else{
                    applicantUndertaking.put(app.Loan__c, new List<Id>{app.Id});
                }
            }
            
            if(app.Require_PAN_Name_Declaration__c == true){
                if(panNameDeclaration.containsKey(app.Loan__c)){
                    panNameDeclaration.get(app.Loan__c).add(app);
                }
                else{
                    panNameDeclaration.put(app.Loan__c, new List<Applicant__c>{app});
                }
            }
    }
}
/**
* @description UDBTEY 2860- This function creates multiple entries of document checklist depending on the criteria.
* @author Rohit Goel | 18-09-2023 
* @param applicationId 
* @param docMaster 
* @return Document_Checklist__c 
**/
private static List<Document_Checklist__c> createChecklistCriteria(Id applicationId , Document_Master__c docMaster){
    List<Document_Checklist__c> tempList = new List<Document_Checklist__c>();
    if(docmaster.Related_To__c == GlobalConstants.APPLICANT){
        if(docMaster.Document_Name__c.startsWithIgnoreCase(GlobalConstants.NAME_AND_ADDRESS_UNDERTAKING) && applicantUndertaking.containsKey(applicationId)){
            for(Integer i = 0;i< applicantUndertaking.get(applicationId).size() ; i++){
                tempList.add(createChecklistInstance(applicationId,applicantUndertaking.get(applicationId)[i],docMaster));
            } 
        }
        if(docMaster.Document_Name__c.startsWithIgnoreCase(GlobalConstants.PAN_NAME_DECLARATION) && panNameDeclaration.containsKey(applicationId)){
            for(Integer i = 0;i< panNameDeclaration.get(applicationId).size() ; i++){
                Applicant__c appliRec = panNameDeclaration.get(applicationId)[i];
                Document_Checklist__c docRec = createChecklistInstance(applicationId,appliRec.Id,docMaster);
                docRec.Document_Name__c += '-'+ appliRec.Name;
                tempList.add(docRec);
            } 
        }
        if(docMaster.Document_Name__c.startsWithIgnoreCase(GlobalConstants.FORM_60) && applicantForm60.containsKey(applicationId)){
            for(Integer i = 0; i< applicantForm60.get(applicationId).size() ; i++){
                Applicant__c appliRec = applicantForm60.get(applicationId)[i];
                Document_Checklist__c docRec = createChecklistInstance(applicationId,appliRec.Id,docMaster);
                docRec.Document_Name__c += '-'+appliRec.Name;
                tempList.add(docRec);
            }
        }
    } 
    else if(docMaster.Related_To__c == GlobalConstants.LOAN_APPLICATION){
        String euldName = System.Label.End_Use_of_Loan_Declaration; 
        if(docMaster.Document_Name__c == euldName && isIbt){
           tempList.add(createChecklistInstance(applicationId,null,docMaster));
        } else if (docMaster.Document_Name__c == 'ACH Form' && isAchToBeCreated){
            tempList.add(createChecklistInstance(applicationId,null,docMaster));
        } else if(docMaster.Document_Name__c != euldName && docMaster.Document_Name__c != 'ACH Form'){
           tempList.add(createChecklistInstance(applicationId,null,docMaster));
        }
    }
    return tempList;
}
    /**
     * @description This method create document checklist instance for passed application and document master
     * @param applicationId  Loan Application Record Id
     * @param docMaster document master instance
     * @return document checklist instance
     */
    private static Document_Checklist__c createChecklistInstance(Id applicationId, Id applicantId,Document_Master__c docMaster){
        Document_Checklist__c docChecklist = new Document_Checklist__c();
        docChecklist.Loan__c = applicationId;
        docChecklist.Applicant__c = applicantId;
        docChecklist.Document_Master__c = docMaster.Id;
        docChecklist.Document_Name__c = docMaster.Document_Name__c;
        docChecklist.Order__c = docMaster.Order__c;
        docChecklist.Content_Type__c = 'application/pdf';
        docChecklist.Is_System_Generated__c = docMaster.Is_System_Generated__c;
        docChecklist.Is_eSign_Needed__c = docMaster.Is_eSign_Needed__c;
        docChecklist.Is_eStamp_Needed__c = docMaster.Is_eStamp_Needed__c;
        return docChecklist;
    }
     /**
     * @description This method update document checklist status
     * @param documentcheckList  Loan Application Record Id
     * @param statusField status field to be updated
     * @return Set<Id>
     */
    private static Set<Id> updateDocumentChecklist(List<Document_Checklist__c> documentcheckList, String statusField){
        Set<Id> updatedDoccheckListIds = new Set<Id>();
        Set<Integer> updatedDoccheckListIndex = new Set<Integer>();
        Integer index = 0;
        for(Document_Checklist__c document: documentcheckList){
            String statusValue = (String)document.get(statusField);
            String stage = 'document generation';
            boolean isPreviousStageCompleted = false;
            stage = ( statusField == 'eStamp_Status__c') ? 'estamp' : ( statusField == 'eSign_Status__c' ? 'esign' : stage );
            if(statusField == 'Document_Generation_Status__c'){
                isPreviousStageCompleted = true;
            }
            else if(statusField == 'eStamp_Status__c' && 
                    ((document.Is_System_Generated__c && document.Document_Generation_Status__c == 'Completed') || !document.Is_System_Generated__c )
                    ){
                isPreviousStageCompleted = true;
            }
            else if(statusField == 'eSign_Status__c' && 
                    ((document.Is_eStamp_Needed__c && document.eStamp_Status__c == 'Completed') || !document.Is_eStamp_Needed__c ) 
                    && ((document.Is_System_Generated__c && document.Document_Generation_Status__c == 'Completed') || !document.Is_System_Generated__c )){
                isPreviousStageCompleted = true;
            }
            Boolean isResend = statusField == 'eSign_Status__c' && statusValue == GlobalConstants.ESIGN_IN_PROGRESS;
            if(statusField == 'eStamp_Status__c' && statusValue == 'DMS - Failed'){
                document.Integration_Stage_Message__c = '';
                updatedDoccheckListIndex.add(index);
			}
            else if((statusValue == null || statusValue == GlobalConstants.NOT_INITIATED || isResend || statusValue.contains('Failed') || String.isBlank(statusValue))){
                if(isPreviousStageCompleted ){
                    document.put(statusField, isResend ? statusValue : GlobalConstants.INITIATED); 
                	document.Integration_Stage_Message__c = '';
                }
                else{
                    document.Integration_Stage_Message__c = 'Not able to perform '+stage+', as previous stage is not completed.';
                    document.put(statusField, GlobalConstants.NOT_INITIATED);
                }
                updatedDoccheckListIndex.add(index);
            }
            index++;
        }
        // UDBTEY 2860 : Because its upsert, added the check for both update and insert
                    upsert as system documentcheckList;
            for(Integer docIndex : updatedDoccheckListIndex){
                updatedDoccheckListIds.add(documentcheckList[docIndex].Id);
            }
                return updatedDoccheckListIds;
    }
    /**
   * @description get document masters
   * @param  filterCondition
   * @return list of document master records
   */
   // 18-09 RG Added the related to field here
   public static List<Document_Master__c> getDocumentMasters(String filterCondition){
       String queryTemplate = 'SELECT Id, Document_Name__c,Order__c,Is_System_Generated__C,'+
                                     'Is_eStamp_Needed__c,Is_eSign_Needed__c,Related_To__c  '+
                              'FROM Document_Master__c '+
                              ' WHERE Active__c = true AND {0} WITH SYSTEM_MODE';
              return Database.query(
                           String.format(
                               queryTemplate,
                               new List<String> {
                                   String.escapeSingleQuotes(filterCondition)
                                       }
                           ));
   }
    
    /**
   * @description method is used to update opportunity
   * @param  applicationId
   * @param  eSignType
   * @return list of document master records
   */
    private void updateLoanApplication(Id applicationId, String eSignType){
        update as system new Opportunity(Id = applicationId, eSignature_Type__c = eSignType);
    }
}