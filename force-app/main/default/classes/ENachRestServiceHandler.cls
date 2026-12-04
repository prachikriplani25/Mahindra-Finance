/**
* @author : ENachRestServiceHandler
* @description  The handler class to initiate action callback to return Enach Response 
* Created Date: [31/05/2023]
* Created By: Pragya Awasthi 
*/
public without sharing class ENachRestServiceHandler implements IIntegrationCallback{
    
    /*******************************************************************************************************
    * @description Returns Integration_Checklist__c
    * @param  request
    * @param  response
    * @param  callbackChecklist
    * @return Integration_Checklist__c
    */
     public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
         String requestBody = request.requestBody.toString();
         ENachRestServiceParser parsedData = ENachRestServiceParser.parse(requestBody);
         Integration_Checklist__c intchecklist = new Integration_Checklist__c();
         Id applicantId;
         Id bankingDetailId;
         
         if(parsedData.applicantId == null || parsedData.bankDetailId == null || parsedData.achMode == null){
             throw new GenericException('ER0007', true);
         }
         else{
             Set<String> applicantIds = new Set<String>();
             applicantIds.add(parsedData.applicantId);
             List<Applicant__c> applst = ApplicantService.getApplicantsbyExtIds(applicantIds);
             if(applst != NULL && !applst.isEmpty()){
             	applicantId = applst[0].Id;
             }
             Set<String> bankingDetailIds = new Set<String>();
             bankingDetailIds.add(parsedData.bankDetailId);
             List<Banking_Detail__c> bankDetaillst = Utility.getBankingDetailRecordsByBankingDetailIds(bankingDetailIds);
             if(bankDetaillst != NULL && !bankDetaillst.isEmpty()){
                 App_Constants__mdt invalidMandateStatusSetting = App_Constants__mdt.getInstance('Mandate_Status_Invalid_for_Initiate');
                 List<String> invalidStatus = invalidMandateStatusSetting.Value__c.toLowerCase().split(',');
                 if(invalidStatus.contains(bankDetaillst[0].Mandate_Status__c)){
                     throw new GenericException('ER0053', true);                            
                 }
                 bankingDetailId = bankDetaillst[0].Id;
             }
             
             if(applicantId == null || bankingDetailId == null){
                 throw new GenericException('ER0008', true);
             }
             
             intchecklist.Applicant__c = applicantId;
             intchecklist.Banking_Detail__c = bankingDetailId;
             bankDetaillst[0].Mode_for_ACH_Mandate__c = parsedData.achMode;
             //IntegrationUtility.ResponseWrapper res = ENachIntegrationHandler.geteNachRequest(applicantId, bankingDetailId, parsedData.aadharNo);
             IntegrationUtility.ResponseWrapper res = SendEmandateSMSIntegrationHandler.sendEmandateSMS(applicantId, bankDetaillst[0]);
             System.debug(LoggingLevel.INFO,'--Resp:' +res);
             System.debug(LoggingLevel.INFO,'--Response:' + response);
     
             //Link inbound and outbound checklist records
             intchecklist.Parent__c = res.checklistRecord.Id;
             
             boolean isFailed = true;
             CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(parsedData.applicantId,parsedData.bankDetailId, GlobalConstants.ACTION_INITIATE_ENACH); 
             if(res.statusCode == 200 || res.statusCode == 202){
                 Map<String, Object> jsonMap = (Map<String, Object>)JSON.deserializeUntyped(res.response);
                 if((String)jsonMap.get('responseCode') == App_Constants__mdt.getInstance('Emandate_API_Success_Status_Code').Value__c){
                     response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data(requestInfo, 'eNach Initiated', res.response, true)).toString());
                     response.statusCode = res.statusCode;
                     isFailed = false;
                 }
             }
             if(isFailed){
                 response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.FAILURE, 'ER0036', new CustomAPIResponse.Data(requestInfo, res.response, true)).toString()); 
                 response.statusCode = res.statusCode;
             }  
         }
         return intchecklist;  
     }
 }