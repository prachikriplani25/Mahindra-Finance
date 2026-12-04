/**
** @author        Ashok Reddy
** @date          01/06/2023
** @description   This class is used as callback service for pennydrop initiation
** Modification Log:
** Test class : PennyDropRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Ashok Reddy            29/05/2023     UDBTEY-1341      Initial Version
**
*/
public inherited sharing class PennyDropRestServiceHandler implements IIntegrationCallback {
    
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
     Applicant__c applicant = new Applicant__c();  
     Banking_Detail__c bnkDetail = new Banking_Detail__c();  
     IntegrationUtility.ResponseWrapper bankDetailresponse;
                                                  
     PennyDropInitiateJsonParser parsedData = PennyDropInitiateJsonParser.parse(requestBody);  
     if(string.isBlank(parsedData.bankDetailId) || string.isBlank(parsedData.applicantId)){
        throw new GenericException('ER0007', true);
     }
     List<Applicant__c> applicants = Utility.getApplicantRecords(new Set<String>{parsedData.applicantId}); 
     if(applicants != null && !applicants.isEmpty()){
     	applicant = applicants[0];
     }
     List<Banking_Detail__c> bankDetails = Utility.getBankingDetailRecordsByBankingDetailIds(new Set<String>{parsedData.bankDetailId}); 
     if(bankDetails != null && !bankDetails.isEmpty()){
     	bnkDetail = bankDetails[0];
        if(bnkDetail.Penny_Drop_Status__c == GlobalConstants.PENNYDROP_IN_PROGRESS){
             throw new GenericException('ER0059', true);
        }
     }
     if(applicant == null || bnkDetail == null){
        throw new GenericException('ER0008', true);
      }

     callbackChecklist.Applicant__c = applicant.Id;
     
     bankDetailresponse = ValidateBankAccountIntegrationHandler.validateBankDetails(applicant.Id, bnkDetail.Id); 
     callbackChecklist.Parent__c = bankDetailresponse.checklistRecord.Id;
     CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(bankDetails[0].Applicant__r.Applicant_Id__c, bankDetails[0].Banking_Detail_Id__c, 'initiatepennydrop');  

     if(bankDetailresponse.statusCode == 200 || bankDetailresponse.statusCode == 202){
     	  response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data(requestInfo,
                                                                                                                      'Bank Verification Initiated')).toString());
         response.statusCode = 200;
     }else{
          response.statusCode =  bankDetailresponse.statusCode; 
      	  response.responseBody = Blob.valueof(new CustomAPIResponse(GlobalConstants.FAILURE, 'ER0038', new CustomAPIResponse.Data(requestInfo,
                                                                                                                                   bankDetailresponse.response, 
                                                                                                                                   true)).toString());
     }
     return callbackChecklist;
    }
}