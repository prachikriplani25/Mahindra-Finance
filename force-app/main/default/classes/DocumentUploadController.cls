/**========================================================================================
* @author : DocumentUploadController
* @description Controller Class of Upload Document Component
* Created Date: [08/06/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  08/06/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
public without sharing class DocumentUploadController {

    /**
    * @description method to call dms api and update document checklist record
    * @param  base64 base64 file content
    * @param recordId parent record id
    * @param documentChecklistRecord document checklist record
    */
    @AuraEnabled
    public static void uploadDocument(String base64, Id recordId, Document_Checklist__c documentChecklistRecord) {
        try{
        	DMSAddIntegrationHandler.addDMSDocument(recordId, EncodingUtil.base64Decode(base64), documentChecklistRecord, '');
        }catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
    }
    
    /**
    * @description method to get deffered document checklist records
    * @param  recordId parent recordId
    * @return List<Document_Checklist__c> deffered document checklist records
    */
    @AuraEnabled(Cacheable = true)
    public static List<Document_Checklist__c> getCheckists(Id recordId) {
        Id loanId = recordId != null && recordId.getSobjectType() == Opportunity.SobjectType? recordId:  null;
        
        Id applicantId = recordId != null && recordId.getSobjectType() == Applicant__c.SobjectType? recordId:  null;
        return [Select Id, Applicant__c, Loan__c,Remarks__c,Document_Master__r.Document_Name__c , Document_Name__c , Content_Type__c, Status__c, View_Document__c,Loan__r.Application_Id__c From Document_Checklist__c Where Status__c = 'Deferred' And Loan__c = :loanId WITH SYSTEM_MODE];
    }

    /**
    * @description method to get create manual underwriter document checklist
    * @param  fileName
    * @param  loanApplicationId
    * @param  contentType
    * @return List<Document_Checklist__c> 
    */
    @AuraEnabled
    public static Document_Checklist__c getOtherDocCheckList(String fileName,
                                                             Id loanApplicationId,
                                                             String contentType) {
     Document_Checklist__c docChecklist;
     try{
       
        List<Document_Master__c> otherCategoryDocMaster = [SELECT Id From Document_Master__c
                                                                WHERE Active__c = TRUE
                                                                AND Document_Category__c = 'Others'
                                                                AND Document_Sub_Category__c = 'Others'
                                                                AND Document_Name__c = 'Others'
                                                                WITH SYSTEM_MODE
                                                                LIMIT 1                  
                                                                ];
        if(otherCategoryDocMaster!=null && !otherCategoryDocMaster.isEmpty()){
             docChecklist =  new Document_Checklist__c(Document_Name__c=fileName,
                                                        Document_Master__c = otherCategoryDocMaster[0].Id,
                                                        Loan__c =loanApplicationId,
                                                        Content_Type__c = contentType,
                                                        Document_Received_Date__c = System.Now(),
                                                        Uploaded_by__c = isCreditUser() ? 'Credit User' : 'Sales User'
                                                        );
             Insert as system docChecklist;

             docChecklist = [SELECT Id, Applicant__c, Loan__c,Remarks__c,
                                    Document_Master__r.Document_Name__c , Document_Name__c , 
                                    Content_Type__c, Status__c, View_Document__c,
                                    Loan__r.Application_Id__c,Checklist_ID__c
                            From Document_Checklist__c 
                            WHERE Id=:docChecklist.Id 
                            WITH SYSTEM_MODE Limit 1];
         }           
        }catch(Exception ex){
			AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());throw e;
            //new AuraHandledException(ex.getMessage());
        }                                                                  
      return  docChecklist;                                                                
    }

       /**
    * @description method to get create manual underwriter document checklist
    * @param  fileName
    * @param  loanApplicationId
    * @param  contentType
    * @return List<Document_Checklist__c> 
    */
    @AuraEnabled
    public static Document_Checklist__c getUnderwriterDocCheckList(String fileName,
                                                             Id loanApplicationId,
                                                             String contentType) {
     Document_Checklist__c docChecklist;
     try{
       
        List<Document_Master__c> underwriterDocMaster = [SELECT Id From Document_Master__c
                                                                WHERE Active__c = TRUE
                                                                AND Document_Name__c =: GlobalConstants.UNDERWRITER_UPLOADED_DOCUMENT_NAME
                                                                WITH SYSTEM_MODE
                                                                LIMIT 1                  
                                                                ];
        if(underwriterDocMaster!=null && !underwriterDocMaster.isEmpty()){
             docChecklist =  new Document_Checklist__c(Document_Name__c=fileName,
                                                        Document_Master__c = underwriterDocMaster[0].Id,
                                                        Loan__c =loanApplicationId,
                                                        Content_Type__c = contentType,
                                                        Document_Received_Date__c = System.Now(),
                                                        Uploaded_by__c = isCreditUser() ? 'Credit User' : 'Sales User'
                                                        );
             Insert as system docChecklist;

             docChecklist = [SELECT Id, Applicant__c, Loan__c,Remarks__c,
                                    Document_Master__r.Document_Name__c , Document_Name__c , 
                                    Content_Type__c, Status__c, View_Document__c,
                                    Loan__r.Application_Id__c,Checklist_ID__c
                            From Document_Checklist__c 
                            WHERE Id=:docChecklist.Id 
                            WITH SYSTEM_MODE Limit 1];
         }           
        }catch(Exception ex){
			AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
            //new AuraHandledException(ex.getMessage());
        }                                                                  
      return  docChecklist;                                                                
    }


    /**
    * @description method to get create document checklist under RC Limit master
    * @param  fileName
    * @param  loanApplicationId
    * @param  contentType
    * @return List<Document_Checklist__c> 
    */
    @AuraEnabled
    public static Document_Checklist__c getRCLimitDocCheckList(String fileName,
                                                               Id loanApplicationId,
                                                               String contentType) {
     Document_Checklist__c docChecklist;
     try{
       
        List<Document_Master__c> rcLimitDocMaster = [SELECT Id,Document_Name__c From Document_Master__c
                                                     WHERE Active__c = TRUE
                                                     AND Document_Category__c = 'Customer Profile Documents'
                                                     AND Document_Name__c = 'RC Limit Document'
                                                     WITH SYSTEM_MODE
                                                     LIMIT 1                  
                                                     ];
        if(rcLimitDocMaster!=null && !rcLimitDocMaster.isEmpty()){
            
            docChecklist =  new Document_Checklist__c(Document_Name__c= rcLimitDocMaster[0].Document_Name__c,
                                                      Document_Master__c = rcLimitDocMaster[0].Id,
                                                      Loan__c =loanApplicationId,
                                                      Content_Type__c = contentType,
                                                      Document_Received_Date__c = System.Now()
                                                     );
            Insert AS SYSTEM docChecklist;

             docChecklist = [SELECT Id, Applicant__c, Loan__c,Remarks__c,
                                    Document_Master__r.Document_Name__c , Document_Name__c , 
                                    Content_Type__c, Status__c, View_Document__c,
                                    Loan__r.Application_Id__c,Checklist_ID__c
                            From Document_Checklist__c 
                            WHERE Id=:docChecklist.Id 
                            WITH SYSTEM_MODE Limit 1];
         }           
        }catch(Exception ex){
			AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }                                                                  
      return  docChecklist;                                                                
    }
    /**
    * @description method to call dms api and update document checklist record and send notification to FOS
    * @param  base64 base64 file content
    * @param recordId parent record id
    * @param documentChecklistRecord document checklist record
    */
    @AuraEnabled
    public static void submitRCSendBack(String base64, Id recordId , Document_Checklist__c documentChecklistRecord) {
        try{
            //Adding Document to DMS
            if(String.isNotBlank(base64) && documentChecklistRecord != NULL ){
                 DMSAddIntegrationHandler.addDMSDocument(recordId, EncodingUtil.base64Decode(base64), documentChecklistRecord,'');
            }
            //Sending Notification to FOS
			List<String> sendBackTypes = new List<String>();
            for(FOSNotificationTaskStatusFieldsSettings__mdt currentMetadata : [SELECT Id, Task_Type__c FROM FOSNotificationTaskStatusFieldsSettings__mdt WHERE Stage__c = 'Pre-DO' AND IsActive__c = TRUE]){
                sendBackTypes.add(currentMetadata.Task_Type__c);
            }
            List<Opportunity> currentOppty = LoanApplicationService.getLoanApplication(recordId);
            for(Opportunity currentOpp : currentOppty){
                currentOpp.RC_Limit_Status__c = 'Send Back';
            } 
            update AS SYSTEM currentOppty;
            // FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(currentOppty[0],sendBackTypes);
        }catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
    }

    // create a method to check whether the user is credit user using the user branch mapping with type credit manager
    @AuraEnabled(Cacheable = true)
    public static Boolean isCreditUser() {
        try {
            List<User_Branch_Mapping__c> userBranchMapping = [SELECT Id FROM User_Branch_Mapping__c WHERE User__c = :UserInfo.getUserId() AND Type__c = 'Credit Manager' LIMIT 1];
            return !userBranchMapping.isEmpty();
        } catch (Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
    }

     /**
    * @description method to get document checklist records by loan id
    * @param  loanApplicationRecId Id of the loan application record
    * @return List<Document_Checklist__c> document checklist records
    */
    @AuraEnabled(Cacheable = true)
    public static List<Document_Checklist__c> getUploadedDocuments(Id loanApplicationRecId) {
        
        List<Document_Checklist__c> documentchecklistRecords = new List<Document_Checklist__c>();
        if(loanApplicationRecId == null) {
            return documentchecklistRecords;
        }
        try{
            // Fetching document checklist records for the given loan application record ID
           
            String uploadedBy = isCreditUser() ? 'Credit User' : 'Sales User';
            documentchecklistRecords =  [SELECT Id, Applicant__c, Loan__c,Remarks__c,
                                            Document_Master__r.Document_Name__c , Document_Name__c , 
                                            Content_Type__c, Status__c, View_Document__c,
                                            Loan__r.Application_Id__c,Checklist_ID__c,DMS_Identifier__c
                                            From Document_Checklist__c 
                                            WHERE Loan__c =:loanApplicationRecId
                                            AND Uploaded_by__c =:uploadedBy
                                            WITH SYSTEM_MODE ];
        }catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }

       return documentchecklistRecords; 
    }

    /**
     * @description method to check if there is any pending approval record exists for the given application    
     * @param applicationId Id of the loan application record
     * @return Boolean true if pending approval record exists, false otherwise
     */
     @AuraEnabled(Cacheable = true)
     public static Boolean isPendingApprovalRecordExists(Id applicationId){
            Set<String> aprovalStatuses = new Set<String>{GlobalConstants.APPROVED,GlobalConstants.SEND_BACK};
            Boolean isPendingApprovalRecordExists = false;
         try{
            // query Approval__c latest record which status is not approved or sent back
            List<Approval__c> approvalRecords = [SELECT Id From Approval__c 
                                                        WHERE Loan__c=:applicationId 
                                                        AND Approval_Status__c NOT IN:aprovalStatuses
                                                        ORDER BY CreatedDate DESC
                                                        LIMIT 1];
            
            if(approvalRecords != null && !approvalRecords.isEmpty()){
                isPendingApprovalRecordExists = true;
            }
         }catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
        return isPendingApprovalRecordExists;
     }

}