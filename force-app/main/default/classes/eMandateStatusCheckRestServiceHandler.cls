/**
* @description This class is used to check enach status from FOS
* @date [25/09/2023]
* @author Swati Gour 
*/
public without sharing class eMandateStatusCheckRestServiceHandler implements IIntegrationCallback {
    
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

            List<Applicant__c> applst = ApplicantService.getApplicantsbyExtIds(new Set<String>{parsedData.applicantId});
            Id applicantId;
            Id bankingDetailId;
            Applicant__c applcnt;
            Banking_Detail__c bankDetail;
           
            if(applst != NULL && !applst.isEmpty()){
                applcnt = applst[0];
                List<Banking_Detail__c> bankDetaillst = [SELECT Id, Mandate_Status__c,UMRN_Number__c, Mandate_Status_Description__c,
                                                                ENach_Authentication_Mode__c,VPAID__c,
                                                                Banking_Detail_Id__c, Applicant__r.Applicant_Id__c
                                                            FROM Banking_Detail__c
                                                            WHERE Banking_Detail_Id__c =: parsedData.bankDetailId 
                                                             WITH SYSTEM_MODE];
                if(bankDetaillst != NULL && !bankDetaillst.isEmpty()){
                    
                    bankDetail = bankDetaillst[0];
                    intchecklist.Applicant__c = applcnt.Id;
                    intchecklist.Banking_Detail__c = bankDetail.Id;
                    String status = GlobalConstants.SUCCESS;        
                    CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(parsedData.applicantId, 
                                                                                                  parsedData.BankDetailId, 
                                                                                                  'enachstatuscheck');
                    
                    response.responseBody  = Blob.valueof(new CustomAPIResponse(status, new CustomAPIResponse.Data(requestInfo, bankDetail, false)).toString());
                    
                    response.statusCode = 200;
                }
                
            } 
            if(applcnt == null || bankDetail == null){
                throw new GenericException('ER0008', true);
            }
        }
        return intchecklist;  
    }
}