/**========================================================================================
* @description This class is used as callback service for eNach status check
* @date [04/07/2023]
* @author Pragya Awasthi 
===========================================================================================*/
public class ENachStatusRestServiceHandler implements IIntegrationCallback {
    
    /*******************************************************************************************************
   * @description Returns Integration_Checklist__c
   * @param  request
   * @param  response
   * @param  callbackChecklist 
   * @return Integration_Checklist__c
   */
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
        Integration_Checklist__c intchecklist = new Integration_Checklist__c();
        String requestBody = request.requestBody.toString();
        ENachRestServiceParser parsedData = ENachRestServiceParser.parse(requestBody);
        
        if(parsedData.applicantId == null || parsedData.bankDetailId == null){
            throw new GenericException('ER0007', true);
        } 
        else{

            List<Integration_Master__c> intMasterList = IntegrationService.getIntegrationMaster('eNach');
            List<Applicant__c> applst = ApplicantService.getApplicantsbyExtIds(new Set<String>{parsedData.applicantId});
            Id applicantId;
            Id bankingDetailId;
            Applicant__c applcnt;
            Banking_Detail__c bankDetail;
           
            if(applst != NULL && !applst.isEmpty()){
                applcnt = applst[0];
                List<Banking_Detail__c> bankDetaillst = Utility.getBankingDetailRecordsByBankingDetailIds(new Set<String>{parsedData.bankDetailId});
                if(bankDetaillst != NULL && !bankDetaillst.isEmpty()){
                    
                    bankDetail = bankDetaillst[0];
                    intchecklist.Applicant__c = applcnt.Id;
                    intchecklist.Banking_Detail__c = bankDetail.Id;
                    intchecklist.Integration_Master__c = intMasterList[0].Id;
    
                     ENachResponseWrapper responses;
                        IntegrationUtility.ResponseWrapper res = eNachStatusCheckIntegrationHandler.geteNachStatus(applcnt.id, bankDetail.Id);
                        
                        //Link inbound and outbound checklist records
                        intchecklist.Parent__c = res.checklistRecord.Id;
                    
                        String status = GlobalConstants.FAILURE;        
                    	CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(parsedData.applicantId, 
                                                                                                       parsedData.BankDetailId, 
                                                                                                      'enachstatuscheck');
                        if(res.statusCode == 200 || res.statusCode == 202){
                            ENachResponseWrapper enachResponse = ENachResponseWrapper.parse(res.response);
                            
                            if(enachResponse.status == 'SUCCESS'){
                                //response.responseBody  = Blob.valueof(new CustomAPIResponse('Success', new List<Object>{eNachCallResponse}).toString());
                                status = GlobalConstants.SUCCESS;
                            }
                            response.responseBody  = Blob.valueof(new CustomAPIResponse(status, new CustomAPIResponse.Data(requestInfo, enachResponse, true)).toString());
                            eNachIntegrationCallback.processeNachResponse(enachResponse);
                        }
                         else{
                            CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo, res.response, true);
                    
                            response.responseBody  = Blob.valueof(new CustomAPIResponse(status, 'ER0034', data).toString());
                    
                         }
                        response.statusCode = res.statusCode;
                }
            } 
            if(applcnt == null || bankDetail == null){
                throw new GenericException('ER0008', true);
            }
        }
        return intchecklist;  
    }
}