/**
** @author        Bhavesh Sharma
** @date          10/07/2023
** @description   This class is used as rest service for 
** Modification Log:
** Test class : ApprovalCreationRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bhavesh Sharma         10/07/2023     UDBTEY-1796      Initial Version
**
*/
public with sharing class ApprovalCreationRestServiceHandler implements IIntegrationCallback{
    
    /*******************************************************************************************************
* @description Returns Integration_Checklist__c
* @param  request
* @param  response
* @param  callbackChecklist
* @return Integration_Checklist__c
*/
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response,Integration_Checklist__c callbackChecklist){
        String requestBody = request.requestBody.toString(); 
        Integration_Checklist__c intgCheckListRecord; 
        IntegrationUtility.ResponseWrapper createApprovalResponse;
List<Opportunity> oppList = new List<Opportunity>();
        Approval__c approval = (Approval__c) JSON.deserialize(requestBody, Approval__c.class);
        try{
            if ( Approval__c.SObjectType.getDescribe().isCreateable()){
                insert approval;
            }
            oppList = utility.getLoanApplication(approval.Loan__r.Application_Id__c);
            if(callbackChecklist != null && !oppList.isEmpty()){
            	callbackChecklist.Loan__c = oppList[0].Id;
            }
            CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(approval.Loan__r.Application_Id__c, GlobalConstants.ACTION_APPROVAL_CREATE);
            CustomAPIResponse.Data responseData = new CustomAPIResponse.Data(requestInfo, 'Approval Created Successfully', ApprovalService.getApproval(approval.Id)[0], false);
            CustomAPIResponse responseBody = new CustomAPIResponse('Success', responseData);
            response.responseBody  = Blob.valueof(responseBody.toString());
            response.statusCode = 200;
        }catch(Exception ex){
            if(ex.getMessage().contains('This record is currently in an approval process. A record can be in only one approval process at a time')){
                throw new GenericException('ER0039', true);
            }else{
                throw ex;
            }
        }
        return callbackChecklist;
    }
}