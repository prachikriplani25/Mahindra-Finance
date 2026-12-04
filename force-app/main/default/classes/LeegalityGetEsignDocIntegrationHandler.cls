/**
** @author        Snehil
** @date          05/06/2024
** @description   This class is used to fetch the signed document from Leegality
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** 
**
*/
public inherited sharing class LeegalityGetEsignDocIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    *  @description To defer the DML operation
    */
    public static void deferDML(){
        skipDML = true;
    }

    /**  
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
	*/
	public List<Object> generateRequest(List<Object> recordList){
    
        return NULL;
     }
    
    /**
    * @description This function is created to create request for E-Signature. We are also creating a integration checklist record against every new request made which will contain the 
    * response of E-Singature request. This method needs to be called from ESignServiceClass.
    * @param docChecklistRecord 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getEsignedDocument(Document_Checklist__c docChecklistRecord){
        IntegrationUtility.ResponseWrapper response;
        Integration_Checklist__c existingIntegrationCheckRecord;

        List<Integration_Checklist__c> existingIntegrationList = [SELECT Id, Status__c,Document_Checklist__c,Loan__c,Document_Id__c,
                                                                        Docket_Id__c,Response__c  
                                                                     FROM Integration_Checklist__c
                                                                     WHERE Document_Checklist__c = :docChecklistRecord.Id And 
                                                                           Is_Latest__c = true And 
                                                                           Integration_Master__r.Name =: GlobalConstants.ESIGN_LEEGALITY_INTEGRATION_MASTER
                                                                     WITH SYSTEM_MODE];
        if(existingIntegrationList.size() > 0){
            existingIntegrationCheckRecord = existingIntegrationList[0];
   
            utilityInstance = new IntegrationUtility(GlobalConstants.LEEGALITY_ESIGN_DOCUMENT_API);
            if(skipDML){
            	utilityInstance.deferDML();
            }
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            utilityInstance.requestInstance.endpointURL += docChecklistRecord.Id;
            utilityInstance.requestInstance.method = 'GET';
            utilityInstance.requestInstance.checklistRecord = existingIntegrationCheckRecord;
            response = utilityInstance.initiateCallout();
            if(response.statusCode == 200){
                Map<String,Object> responseStringMap = (Map<String,Object>)JSON.deserializeUntyped(response.response);
                Blob blobContent;
                Map<String,Object> dataMap = new Map<String,Object>();
                if(responseStringMap.keySet().contains('data')){
                    dataMap = (Map<String,Object>)responseStringMap.get('data');
                } 
                if(dataMap.keySet().contains('files')){
                    List<Object> encodedFileList = (List<Object>)dataMap.get('files');
                    blobContent = encodedFileList != null && encodedFileList.size() > 0 ?Blob.valueOf(String.valueOf(encodedFileList[0])) : null;
                } 
                // Query document checklist related to integration checklist
                List<Document_Checklist__c> docChecklistRecords = Utility.getDocumentCheckListRecords(new Set<Id>{existingIntegrationCheckRecord.Document_Checklist__c});
                if(docChecklistRecords != null && !docChecklistRecords.isEmpty()){
                        
                    Document_Checklist__c docChecklistRec = docChecklistRecords[0];
                        
                    // If esign status is not already completed
                    if(docCheckListRec.eSign_Status__c != GlobalConstants.COMPLETED){                   
                        // Get the latest integration checklist for esign master
                        Integration_Checklist__c  latestIntegrationChecklist = IntegrationService.getLatestIntegrationChecklist(docChecklistRec.id, GlobalConstants.ESIGN_LEEGALITY_INTEGRATION_MASTER);
                        
                        // If got response for the latest then only update the status
                        if(latestIntegrationChecklist.Id == existingIntegrationCheckRecord.Id){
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
                        }
                    }
                } 
                else{
                    throw new GenericException('ER0011', true);
                }
            }
            System.debug(LoggingLevel.DEBUG,'response'+ response);     
        }
        return response;
    }  
}