/**
** @author        
** @date         
** @description  :  This class is used as callback service for Esign integration
** Test class : LeeglityIntegrationCallbackTest
***/
public without sharing class LeeglityIntegrationCallback implements IIntegrationCallback {
    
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
        ESignJsonParser parsedData = ESignJsonParser.parse(requestBody);
                                                
        // if document_id and file_content is present                                        
        if(parsedData.documentId != null){
            
            response.headers.put('Content-Type', 'application/json');
            response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data('Succesfully processed eSign Request with document')).toString());
            response.statusCode = 200;  
                                            
            if(parsedData.documentStatus == 'Completed'){
                // Query integration checklist with matching document and docket id
                List<Integration_Checklist__c> intCheckList = [SELECT id, Loan__c, Applicant__c, Docket_Id__c, Document_Id__c,Document_Checklist__c
                                                                FROM Integration_Checklist__c
                                                                WHERE Document_Id__c =: ParsedData.documentId    
                                                                        WITH SYSTEM_MODE 
                                                                limit 1];
                if(intCheckList != null && !intCheckList.isEmpty()){
                    
                    integChecklistRec = intCheckList[0];
                    
                    // Query document checklist related to integration checklist
                    List<Document_Checklist__c> docChecklistRecords = Utility.getDocumentCheckListRecords(new Set<Id>{integChecklistRec.Document_Checklist__c});
                    
                    if(docChecklistRecords != null && !docChecklistRecords.isEmpty()){
                        Document_Checklist__c docChecklistRec = docChecklistRecords[0];
                        System.enqueueJob(new GenerateDocumentQueueable(integChecklistRec.Loan__c, GlobalConstants.LEEGALITY_ESIGN_DOCUMENT_API, docChecklistRec));
                        
                    }
                    else{
                        throw new GenericException('ER0009', true);
                    }
                } 
                else{
                    throw new GenericException('ER0011', true);
                }
            }
        }
        else{
            throw new GenericException('ER0009', true);
        }                                        
        return integChecklistRec;     
    
    }
}