/**
** @author        Abdul
** @date           05/07/2023 
** @description   This class is used to get the Esigned document
** Modification Log:
** Test class : ESignDocumentRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date             Story            Description
** --------------------------------------------------------------------------------------------
** Abdul           	      05/07/2023    UDBTEY-1764           Initial Version
**
*/
public with sharing class ESignDocumentRestServiceHandler implements IIntegrationCallback {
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
    String action = Utility.getAction(request.requestURI);
    IntegrationUtility.ResponseWrapper eSignDocResponse;
    Boolean eSignDocFailed = false ;
    Boolean addDMSFailed = false ;
    IntegrationUtility.ResponseWrapper dmsResponse;
    if(action == GlobalConstants.GET_ESIGNED_DOCUMENT){
        Map<String, Object> esignDocRequestMap = (Map<String, Object>)JSON.deserializeUntyped(requestBody);       
    
        String documentChecklistId = esignDocRequestMap.containsKey('documentChecklistId') ? 
                                    (String) esignDocRequestMap.get('documentChecklistId') : null;
        Integration_Checklist__c intchecklist = new Integration_Checklist__c();
        if(String.isBlank(documentChecklistId)){
        throw new GenericException('ER0027', true);
        }
        Document_Checklist__c docChecklistRecord;
        ESignDocumenteResponseWrapper eSignResponseWrapper;
        DMSAddDocumentResponseWrapper dmsResponseWrapper;
        List<Document_Checklist__c> docChecklistRecords = DocumentService.getDocumentChecklistByExtId(documentChecklistId);
        if(docChecklistRecords != null && !docChecklistRecords.isEmpty()){
            docChecklistRecord = docChecklistRecords[0];
            callbackChecklist.Document_Checklist__c = docChecklistRecord.Id;

            ESignDocumentIntegrationHandler.deferDML();
            eSignDocResponse = ESignDocumentIntegrationHandler.getEsignedDocument(docChecklistRecord);

            callbackChecklist.Parent__c = eSignDocResponse.checklistRecord.Id;
            eSignResponseWrapper = ESignDocumenteResponseWrapper.parse(eSignDocResponse.response);

            if(eSignResponseWrapper.status =='success' && eSignResponseWrapper.docket_info.size() > 0 ){
                dmsResponse = DMSAddIntegrationHandler.addDMSDocument(docChecklistRecord.Loan__c, Blob.valueOf(eSignResponseWrapper.docket_info[0].content), docChecklistRecord,'add esigned document');
                if(dmsResponse==null || dmsResponse.statuscode != 200 || dmsResponse.isSuccess == false){
                    addDMSFailed = true;
                }
                dmsResponseWrapper  = DMSAddDocumentResponseWrapper.parse(dmsResponse.response);
            }else{
                eSignDocFailed = true;
            }

            ESignDocumentIntegrationHandler.performDML();         
        }else{
               throw new GenericException('ER0012', true);
        }

        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo();
        requestInfo.documentChecklistId = docChecklistRecord.Checklist_ID__c;
        requestInfo.action = GlobalConstants.GET_ESIGNED_DOCUMENT;

        if(!addDMSFailed && !eSignDocFailed){
            docChecklistRecord.eSign_Status__c = docChecklistRecord.Only_Mahindra_Rep_Signature__c == true ? GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE : GlobalConstants.COMPLETED;
            if(Document_Checklist__c.SObjectType.getDescribe().isUpdateable()){
                update docChecklistRecord;
            }
            docChecklistRecords = DocumentService.getDocCheckListRecordByFieldSetName('ESignResponse', new Set<Id>{docChecklistRecord.Id});
            CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo,GlobalConstants.REQUEST_SUCCESS_MSG,
                                                                     docChecklistRecords[0], false);  
            response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, data).toString());
        }else{
            Object resp;
            if(eSignDocFailed){
                resp = eSignResponseWrapper;
                response.statusCode = eSignDocResponse.statusCode;
            }else{
                resp = dmsResponseWrapper;
                response.statusCode = dmsResponse.statusCode;
            }
            CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo,resp,true);
            response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.FAILURE,
                                                                         'ER0037', data).toString());
        }
    }
    return callbackChecklist;   
  }
 
}