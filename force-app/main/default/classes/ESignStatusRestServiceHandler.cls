/**
** @author        Abdul
** @date          28/06/2023
** @description   This class is used to check the Esign status triggered by FOS
** Modification Log:
** Test class : ESignStatusRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date             Story            Description
** --------------------------------------------------------------------------------------------
** Abdul           	      28/06/2023    UDBTEY-1530           Initial Version
**
*/

public with sharing class ESignStatusRestServiceHandler implements IIntegrationCallback {
     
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
    IntegrationUtility.ResponseWrapper eSignStatusResponse;
    if(action == GlobalConstants.ESIGN_STATUS_CHECK){
      Map<String, Object> esignstatusRequestMap = (Map<String, Object>)JSON.deserializeUntyped(requestBody);       
    
      String documentChecklistId = esignstatusRequestMap.containsKey('documentChecklistId') ? 
                                    (String) esignstatusRequestMap.get('documentChecklistId') : null;
      Integration_Checklist__c intchecklist = new Integration_Checklist__c();
      if(String.isBlank(documentChecklistId)){
        throw new GenericException('ER0027', true);
      }
      
      List<Document_Checklist__c> docChecklistRecords = DocumentService.getDocumentChecklistByExtId(documentChecklistId);
      if(docChecklistRecords != null && !docChecklistRecords.isEmpty()){
        callbackChecklist.Document_Checklist__c = docChecklistRecords[0].Id;
        eSignStatusResponse = ESignStatusIntegrationHandler.geteSignStatus(docChecklistRecords[0]);
        callbackChecklist.Parent__c = eSignStatusResponse.checklistRecord.Id;

      }else{
        throw new GenericException('ER0012', true);
      }

      Map<String, Object> esignstatusResponseMap = (Map<String, Object>)JSON.deserializeUntyped(eSignStatusResponse.response);       
      String message='';
      CustomAPIResponse.Data data;
      CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo();
      requestInfo.documentChecklistId = docChecklistRecords[0].Checklist_ID__c;
      requestInfo.action = GlobalConstants.ESIGN_STATUS_CHECK;
      
      if((String)esignstatusResponseMap.get('status') == 'success'){
          data = new CustomAPIResponse.Data(requestInfo,
                                            GlobalConstants.REQUEST_SUCCESS_MSG,
                                       		(Object)esignstatusResponseMap, true);
      }
      else{
        data = new CustomAPIResponse.Data(requestInfo,
                                          'ER0033');
        data.apiResponse = (Object)esignstatusResponseMap;
      }

      response.responseBody  = Blob.valueof(new CustomAPIResponse((String)esignstatusResponseMap.get('status'),data).toString()); 
      response.statusCode = eSignStatusResponse.statusCode;
    }
    return callbackChecklist;   
    }
   
}