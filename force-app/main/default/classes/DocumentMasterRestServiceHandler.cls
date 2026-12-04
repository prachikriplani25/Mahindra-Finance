/**
** @author        Bhavesh
** @date          14/06/2023
** @description   This class is used to handle document master handler for all Integrations
** Modification Log:
** Test class : covered by FOSIntegrationRestServiceTest.testGetDocumentMaster method
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bhavesh              14/06/2023     UDBTEY-1434      Initial Version
**
*/
public class DocumentMasterRestServiceHandler implements IIntegrationCallback {
	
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
    List<Document_Master__c> documentMasterRecords = new List<Document_Master__c>();
                         
    if(action == 'getdocumentmasters'){  
        documentMasterRecords = DocumentService.getDocumentMasters(); 
    }                                             
    CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo('', action);
    response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data(requestInfo, 'Document Master List', documentMasterRecords, false)).toString());
    response.statusCode = 200;
                                                             
    return callbackChecklist;
                                                 
   }
}