/**
** @author        Abdul
** @date          30/05/2025
** @description   This class is used to enqueue job using finalizer
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            30/05/2023     UDBTEY-1302      Initial Version
**
*/
public class DocumentFinalizer implements Finalizer{
    
    Id applicationId;
    String action;
    Document_Checklist__c documentChecklist;
    
    /**
     * @description constructor
     * @param applicationId
     * @param action
     */
    public DocumentFinalizer(Id applicationId, String action){
        this.applicationId = applicationId;
        this.action = action;
    }
    
    /**
     * @description constructor
     * @param applicationId
     * @param action
     * @param documentChecklist
     */
    public DocumentFinalizer(Id applicationId, String action, Document_Checklist__c documentChecklist){
        this.applicationId = applicationId;
        this.action = action;
        this.documentChecklist = documentChecklist;
        
    }
    
  /********************************************************
    *  Method Name: execute
    *  Author Name: Abdul Hussain
    * @description To notify FOS 
    * @param ctx FinalizerContext
    */
    public void execute(FinalizerContext ctx) {
        if(documentChecklist != null){
            if(documentChecklist.eStamp_Status__c == GlobalConstants.ESTAMP_ADD_TO_DMS){
            	System.enqueueJob(new GenerateDocumentQueueable(applicationId, 'initiateestamp', documentChecklist));
        	}
        }
        else if(action != null){
            String status;
            
            String queryAction = action == GlobalConstants.ACTION_INITIATE_REVOKEESTAMP ? 'initiateestamp' : action == GlobalConstants.ACTION_INITIATE_REVOKEESIGN ? 'initiateesign' : action;
            String fieldSetName = DocumentService.getFieldSetByAction(queryAction);
            
            String actionField = DocumentService.getIsRequiredFieldByAction(queryAction);

            List<Document_Checklist__c> documentChecklistRecords = DocumentService.getDocumentChecklistByAction(applicationId, actionField);

            String message = DocumentService.getDocCheckListStatusByActionFOS(documentChecklistRecords, queryAction);

            Set<Id> updatedDocCheckListIds = new Set<Id>();
            for(Document_Checklist__c docCheck: documentChecklistRecords){
                updatedDocCheckListIds.add(docCheck.Id);
            }

            if(message == GlobalConstants.ALL_COMPLETED || message == GlobalConstants.PARTIALLY_COMPLETED){
                status = GlobalConstants.SUCCESS;
            }else{
                status = GlobalConstants.FAILURE;
            }

            documentchecklistRecords  = DocumentService.getDocCheckListRecordByFieldSetName(fieldSetName,updatedDocCheckListIds);
            List<Opportunity> loanApplicationList = Utility.getLoanApplicationExternalId(applicationId);
            if(!loanApplicationList.isEmpty()){
                String base64Data = getBase64ForApprovalLetter(status, loanApplicationList[0]); // MT-16723
                // Notify FOS on complete stage
                CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(loanApplicationList[0].Application_Id__c, action);
               
                FOSAPIIntegrationHandler.sendNotification(loanApplicationList[0].Id, new CustomAPIResponse(status, new CustomAPIResponse.Data(requestInfo, 
                                                                                                                              message,documentchecklistRecords, 
                                                                                                                              false)));
                sendApprovalLetterEmail(status, loanApplicationList[0], base64Data); // MT-16723
            }
        }
       
    }
    
    // MT-16723 changes starts
    private static String getBase64ForApprovalLetter(String status, Opportunity loanApp) {
        if(status == GlobalConstants.SUCCESS && loanApp.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW){                
            String whichDoc = App_Constants__mdt.getInstance('Email_API_dealerLoanApprovalLetter').Value__c;
            List<Document_Checklist__c> docList = [SELECT Id FROM Document_Checklist__c 
                                                   WHERE Loan__c = :loanApp.Id                                                    
                                                   AND Document_Name__c = :whichDoc 
                                                   AND Active__c = true
                                                   ORDER BY CreatedDate DESC LIMIT 1];
            
            Id docId = docList.isEmpty() ? null : docList[0].Id;
            if(docId != null) {
                DMSGetDocumentHandler.deferDML();
                return EmailAPIIntegrationHandler.getBase64forAttachment(docId);
            }
        }
        return '';
    }

    private static void sendApprovalLetterEmail(String status, Opportunity loanApp, String base64Data) {
        if(status == GlobalConstants.SUCCESS && loanApp.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW) { 
            EmailAPIIntegrationHandler emailHandlerFinal = new EmailAPIIntegrationHandler(loanApp.Id, base64Data);
            emailHandlerFinal.processEmailNotification();
        }
    }
    // MT-16723 changes ends
}