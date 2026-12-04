/**========================================================================================
* @author : BranchOpsScreenController
* @description Controller Class of Branch Ops Screen
* Created Date: [10/26/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  10/26/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
public  with sharing class BranchOpsScreenController {

     /**
    * @description method to call dms api and update document checklist record
    * @param  base64 base64 file content
    * @param recordId parent record id
    * @param documentChecklistRecord document checklist record
    * @return Id
    */
    @AuraEnabled
    public static Id uploadDocument(String base64, Id recordId , string documentChecklistRecord) {
        if(String.isNotBlank(documentChecklistRecord)){
            Document_Checklist__c doc = (Document_Checklist__c)JSON.deserialize(documentChecklistRecord, Document_Checklist__c.class);
            DocumentUploadController.uploadDocument(base64, recordId, doc);
            return doc.Id;
        }else{
            return null;
        }
    }
    
     /**
    * @description getNumberOfInstallments
    * @param recordId parent record id
    * @return  Integer
    */
    @AuraEnabled
    public static Integer getNumberOfInstallments(String recordId) {
        if(String.isNotBlank(recordId)){
            List<Repayment_Detail__c> repayment = [Select Id, Installments__c From Repayment_Detail__c Where Loan_Application__c  =:recordId WITH USER_MODE LIMIT 1];
            if(repayment.size() > 0){
                return (Integer)repayment[0].Installments__c;
            }
        }
        return null;
    }
    
    /**
    * @description method to call dms api and update document checklist record
    * @param documentChecklistRecord document checklist record
    * @return Document_Checklist__c
    */
    @AuraEnabled
    public static Document_Checklist__c getOtherDocument(String documentChecklistRecord) {
        if(String.isNotBlank(documentChecklistRecord)){
            Document_Checklist__c otherDoc = new Document_checklist__c();
            Document_Checklist__c doc = (Document_Checklist__c)JSON.deserialize(documentChecklistRecord, Document_Checklist__c.class);
        	List<Document_Checklist__c> otherDocs = [Select Id, Checklist_Id__c, Loan__c, Content_Type__c 
                                                     From Document_Checklist__c
                                              		 Where Related_Document_Checklist__c = :doc.Id 
                                                     WITH USER_MODE Limit 1 ];
            List<Document_Master__c> otherMaster = [Select Id From Document_Master__c
                                              		 Where Document_Name__c = 'Others' 
                                                    WITH USER_MODE Limit 1 ];
            if(otherDocs.size() > 0){
                otherDoc.Id = otherDocs[0].Id;
            }else{
                otherDoc.Loan__c = doc.Loan__c;
                otherDoc.Document_Master__c = otherMaster[0].Id;
                otherDoc.Category__c = 'Other Documents';
                otherDoc.Related_Document_Checklist__c = doc.Id;
            }

            otherDoc.Document_Name__c = doc.Document_Name__c;
            otherDoc.Content_Type__c = doc.Content_Type__c;
            upsert as user otherDoc;
            return [Select Id, Checklist_Id__c, Loan__c, Content_Type__c 
                    From Document_Checklist__c
                    Where Id = :otherDoc.Id WITH SYSTEM_MODE Limit 1 ];
        }
        return null;
    }
    
    /**
    * @description method to call dms api and update document checklist record
    * @param recordId parent record id
    */
    @AuraEnabled
    public static String submitVerification(String recordId, String comments ) {
        String verificationStatus;
        try{
            if(String.isNotBlank(recordId)){
                
                List<Task> tvrTasks = [Select Id, Subject, Type 
                                       From Task 
                                       Where Loan__c =:recordId And Status != 'Completed' 
                                       And Type = :GlobalConstants.PHYSICAL_DOCUMENT_REVIEW WITH USER_MODE];
                if(tvrTasks.size() > 0){
                    for(Task tvrTask : tvrTasks){
                        tvrTask.status = 'Completed';
                    }     
                }else{
                    throw new GenericException('No task found for physical document review');
                }
                List<AggregateResult> agreegateResults = [Select count(Id) documents,Loan__c Id, loan__r.BE_E_mail__c email, loan__r.OwnerId owner,
                                                          		Physical_Copy_Verification_Status__c status 
                                                          From Document_Checklist__c
                                                          Where Loan__c = :recordId And 
                                                          		Physical_Copy_Verification_Status__c Not In ('Verified','Not applicable') And 
                                                          		(( Document_Master__r.Physical_Copy_Required__c = 'Yes') OR 
                                                                 	(Is_Physical_Signed__c = true AND esign_Status__c != 'completed'))
                                                          WITH USER_MODE 
                                                          group by Physical_Copy_Verification_Status__c,Loan__c,loan__r.BE_E_mail__c,loan__r.OwnerId,loan__r.Application_Id__c];

                boolean dontHaveDeferredDocs = true;
                for(AggregateResult result : agreegateResults){
                    if((String)result.get('status') == 'Deferred' && (Integer)result.get('documents') >= 1){
                        dontHaveDeferredDocs = false;
                    }
                }
                
                if(dontHaveDeferredDocs){
                    verificationStatus = 'Completed';
                    Update as system new Opportunity(Id = recordId, Branch_Ops_Verification_Status__c='Completed', 
                                                     Physical_Verification_Completion_Date__c = Date.today(), Branch_Ops_Comments__c  =comments);
                }else{
                    verificationStatus = 'Completed with Deferred';
                    Update as system new Opportunity(Id = recordId, Branch_Ops_Verification_Status__c='Completed with Deferred', 
                                                     Physical_Verification_Completion_Date__c = Date.today(), Branch_Ops_Comments__c  =comments); 
                }
                
                List<Opportunity> loans = [Select Id, BE_E_mail__c, OwnerId 
                                           From Opportunity 
                                           Where Id =:recordId
                                           WITH SYSTEM_MODE];
                List<EmailTemplate> templates = [SELECT Id,DeveloperName 
                                                 FROM EmailTemplate 
                                                 WHERE (DeveloperName = :GlobalConstants.PENDING_VERIFICATION_DOCUMENTS OR 
                                                        DeveloperName = :GlobalConstants.COMPLETED_VERIFICATION_DOCUMENTS) 
                                                 WITH SYSTEM_MODE];
                Id pendingTemplate;
                Id completedTemplate;
                for(EmailTemplate template : templates){
                    if(template.DeveloperName == GlobalConstants.PENDING_VERIFICATION_DOCUMENTS){
                        pendingTemplate = template.Id;
                    }else{
                        completedTemplate = template.Id;
                    }
                }
                Messaging.SingleEmailMessage[] messages = new List<Messaging.SingleEmailMessage>();
                if(agreegateResults.size() > 0){
                    AggregateResult result = agreegateResults[0];
                    Messaging.SingleEmailMessage message = sendEmail((Id)result.get('Id'), (String)result.get('email'), (Id)result.get('owner'), pendingTemplate);
                    messages.add(message);
                }else{
                    Update as user tvrTasks;
                    Messaging.SingleEmailMessage message = sendEmail(loans[0].Id, loans[0].BE_E_mail__c, loans[0].OwnerId, completedTemplate);
                    messages.add(message);
                }
                if(System.Label.Enable_Email_Message == 'true' && messages.size() > 0){
                    Messaging.SendEmailResult[] results = Messaging.sendEmail(messages);
                }
            }
        }catch(Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return verificationStatus;
        
    }
    
    /**
    * @description sendEmail
    * @param loanId
    * @param email
    * @param targetId
    * @param templateId
    * @return Messaging.SingleEmailMessage
    */
    private static Messaging.SingleEmailMessage sendEmail(Id loanId, String email, Id targetId,
                                                          Id templateId){
        Messaging.SingleEmailMessage message = new Messaging.SingleEmailMessage();
        message.setTargetObjectId(targetId);
        message.setUseSignature(false);
        message.setBccSender(false);
        message.setSaveAsActivity(false);
        message.setTemplateID(templateId);
        message.setWhatId(loanId);
        message.setTreatTargetObjectAsRecipient(false);
        message.setOrgWideEmailAddressId(Utility.getOrgWideEmailId()); 
        message.toAddresses = new String[] {email};  
        return message;
    }
    
}