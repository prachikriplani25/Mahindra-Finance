/**
** @author        Sayalee
** @date          06/07/2023
** @description   This class is used to check the Estamp status triggered by FOS
** Modification Log:
** Test class : EStampStatusRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date             Story            Description
** --------------------------------------------------------------------------------------------
** Sayalee           	  06/07/2023    UDBTEY-1533           Initial Version
**
*/
public class EStampStatusRestServiceHandler implements IIntegrationCallback {
    
    /*******************************************************************************************************
* @description Returns Integration_Checklist__c
* @param  request
* @param  response
* @param  callbackChecklist
* @return Integration_Checklist__c
*/
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
        
        String requestBody = request.requestBody.toString();   
        //Getting Action
        String action = Utility.getAction(request.requestURI);
        
        if(action == GlobalConstants.ESTAMP_STATUS_CHECK){
            
            /*Getting documentChecklistId(ExternalId)from Request Body.
			  If documentChecklistId is Blank or NULL, Exception will be thrown.*/
            Map<String, Object> eStampstatusRequestMap = (Map<String, Object>)JSON.deserializeUntyped(requestBody);  
            
            String documentChecklistId = eStampstatusRequestMap.containsKey('documentChecklistId') ? 
                (String) eStampstatusRequestMap.get('documentChecklistId') : null;
            
            if(String.isBlank(documentChecklistId)){
                throw new GenericException('ER0027', true);
            }
            
            /*If documentChecklistId is Blank or NULL, Fetching the relevant Document_Checklist__c record.
			  If the relevant Document_Checklist__c record is not found, Exception will be thrown*/
            List<Document_Checklist__c> docChecklistRecords = DocumentService.getDocumentChecklistByExtId(documentChecklistId);

            
            if(docChecklistRecords != null && !docChecklistRecords.isEmpty()){
                Document_Checklist__c documentChecklistRecord = docChecklistRecords[0];
                docChecklistRecords = DocumentService.getDocCheckListRecordByFieldSetName('EStampResponse',new Set<Id>{documentChecklistRecord.Id});
                //Crafting Custom API Response with Status
                CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo();
                requestInfo.documentChecklistId = documentChecklistId;
                requestInfo.action = 'estampstatuscheck';
                                                                                     
                CustomAPIResponse docChecklistCustomResponse = new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data(requestInfo,
                                                                                                                            'Processed the request Successfully !',
                                                                                                                             docChecklistRecords[0], false));
                
                response.responseBody  = Blob.valueof(docChecklistCustomResponse.toString()); 
                response.statusCode = 200;
                
            }else{
                throw new GenericException('ER0012', true);
            }
            
        }
        return callbackChecklist;
    }
}