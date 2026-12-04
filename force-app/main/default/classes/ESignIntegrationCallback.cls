/**
** @author        
** @date         
** @description  :  This class is used as callback service for Esign integration
** Test class : IntegrationCallBackServiceTest
***/
public without sharing class ESignIntegrationCallback implements IIntegrationCallback {
    
    /**
 * @description : execute method
 * @param request 
 * @param response 
 * @param callbackChecklist 
 * @return
 */ 
 // Exception is not thrown as this is callback and the end system will not listen this.
 public Integration_Checklist__c  execute(RestRequest request, RestResponse response,
                                         Integration_Checklist__c callbackChecklist){
    
     String requestBody = request.requestBody.toString();
     Integration_Checklist__c integChecklistRec;
     ESignJsonParser.ESignFullJsonParser parsedData = ESignJsonParser.parseEsignCallback(requestBody);
                                             
     // if document_id, docket_id and file_content is present                                        
     if(parsedData.document_id != null && parsedData.docket_id != null && parsedData.file_content != null){
         
         response.headers.put('Content-Type', 'application/json');
         response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data('Succesfully processed eSign Request with document')).toString());
         response.statusCode = 200;  
                                        
         Blob blobContent = Blob.valueOf(ParsedData.file_content);
         
           // Query integration checklist with matching document and docket id
         List<Integration_Checklist__c> intCheckList = [SELECT id, Loan__c, Applicant__c, Docket_Id__c, Document_Id__c,Document_Checklist__c
                                                        FROM Integration_Checklist__c
                                                        WHERE Document_Id__c =: ParsedData.document_id   
                                                        AND	 Docket_Id__c =: ParsedData.docket_id 
                                                                 WITH SYSTEM_MODE 
                                                        limit 1];
         if(intCheckList != null && !intCheckList.isEmpty()){
             
             integChecklistRec = intCheckList[0];
             
             // Query document checklist related to integration checklist
             List<Document_Checklist__c> docChecklistRecords = Utility.getDocumentCheckListRecords(new Set<Id>{integChecklistRec.Document_Checklist__c});
             
             if(docChecklistRecords != null && !docChecklistRecords.isEmpty()){
                 
                 Document_Checklist__c docChecklistRec = docChecklistRecords[0];
                 
                 // If esign status is not already completed
                 if(docCheckListRec.eSign_Status__c != GlobalConstants.COMPLETED){                   
                     // Get the latest integration checklist for esign master
                     Integration_Checklist__c  latestIntegrationChecklist = IntegrationService.getLatestIntegrationChecklist(docChecklistRec.id, GlobalConstants.ESIGN_INTEGRATION_MASTER);
                     
                     // If got response for the latest then only update the status
                     if(latestIntegrationChecklist.Id == integChecklistRec.Id){
                         Id conDocumentId;
                         List<ContentDocumentLink> contDocLinkList = [SELECT Id,ContentDocumentId 
                                                                      FROM ContentDocumentLink 
                                                                      WHERE LinkedEntityId =: docChecklistRec.Id
                                                                      AND ContentDocument.Title =: docChecklistRec.Document_Name__c
                                                                         WITH SYSTEM_MODE
                                                                      LIMIT 1];
                         
                         ContentVersion contVers = new ContentVersion();
                            
                         if(contDocLinkList!=null && !contDocLinkList.isEmpty()){
                             conDocumentId = contDocLinkList[0].ContentDocumentId;
                         } 
                         else{
                             contVers.FirstPublishLocationId = docChecklistRec.Id;
                         }
                         contVers.Title = docChecklistRec.Document_Name__c;
                         contVers.PathOnClient = docChecklistRec.Document_Name__c+'.pdf';
                         if(blobContent != null){
                             contVers.VersionData = EncodingUtil.base64Decode(blobContent.toString()); 
                         }
                         contVers.ContentDocumentId = conDocumentId;
                         insert AS SYSTEM contVers;
                         
                         docChecklistRec.eSign_Status__c = GlobalConstants.ESIGNED_ADD_TO_DMS;                                        
                         update as system docChecklistRec;
                         String delayStr = App_Constants__mdt.getInstance('DelayInEsignDMSCall').Value__c;
                         Integer delayInt = delayStr != null ? Integer.valueOf(delayStr) : 0;
                         System.enqueueJob(new GenerateDocumentQueueable(integChecklistRec.Loan__c, GlobalConstants.ACTION_INITIATE_ESIGN, docChecklistRec), delayInt);
                     }
                 }
             }
             else{
                 throw new GenericException('ER0009', true);
             }
         } 
         else{
             throw new GenericException('ER0011', true);
         }
     }
     else{
         throw new GenericException('ER0009', true);
     }                                        
     return integChecklistRec;     
 }
}