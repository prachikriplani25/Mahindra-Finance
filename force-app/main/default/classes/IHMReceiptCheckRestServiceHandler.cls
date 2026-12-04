/**
** @author        Krishna Chandra Talluri
** @date          10/11/2025
** @description   IHMReceiptCheckRestServiceHandler 
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               		Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Taluri      11/12/2025                      Initial Version
**
*/
public without sharing class IHMReceiptCheckRestServiceHandler implements IIntegrationCallback {
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
        String requestBody = request.requestBody.toString();
        IhmReceiptCheckResponse responseData  = new IhmReceiptCheckResponse();
        List<Opportunity> loanRecordsList =new List<Opportunity>();
        Map<String, Object> ihmReceiptCheckRequestMap = (Map<String, Object>)JSON.deserializeUntyped(requestBody);
        String applicationId = ihmReceiptCheckRequestMap.containsKey('applicationId') ? 
                (String) ihmReceiptCheckRequestMap.get('applicationId') : null;
        if(String.isBlank(applicationId)){
                throw new GenericException('ER0005', true);
            }
        loanRecordsList = getLoanApplicationById(applicationId);
        If(loanRecordsList.size()> 0 && loanRecordsList != null){
            responseData =validateLoanApplication(loanRecordsList[0]);
        }
        else{
            throw new GenericException('ER0006', true);
        }
        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo();
        requestInfo.applicationId = applicationId;
        requestInfo.action = 'ihmreceiptingcheck';
        CustomAPIResponse docChecklistCustomResponse = new CustomAPIResponse(GlobalConstants.SUCCESS, 
                                                                             new CustomAPIResponse.Data(responseData.message,responseData.isEligible,responseData.responseCode));
        response.responseBody  = Blob.valueof(docChecklistCustomResponse.toString()); 
        response.statusCode = 200;
        return callbackChecklist;
    }
    /*******************************************************************************************************
    * @description method to fetch the loan application record by Application_Id__c
    * @param  applicationId
    * @return List<Opportunity>
    */
    public List<Opportunity> getLoanApplicationById(String applicationId){
        List<Opportunity> loanApplicationList =new List<Opportunity>();
        loanApplicationList = [SELECT Id,Application_Id__c,CPC_Post_Sanction_Task_Status__c, Assets_to_be_Disbursed__c, 
                         CPC_Dedupe_Tasks_Status__c,CPC_Pre_DO_Verification_Task_Status__c, Total_No_of_Units__c, 
                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c,StageName, Contract_Type__c, 
                         Sub_Stage__c,Cash_Flow_Collectible__c, Sector__c , FCU_Status__c, FCU_Required__c   
                         FROM Opportunity
                         WHERE Application_Id__c =:applicationId WITH SYSTEM_MODE];
        return loanApplicationList; 
    }
    /*******************************************************************************************************
    * @description method to validate the loan applciation 
    * @param  loanRecord
    * @return IhmReceiptCheckResponse
    */
    public IhmReceiptCheckResponse validateLoanApplication(Opportunity loanRecord){
        IhmReceiptCheckResponse responseData =new IhmReceiptCheckResponse();
        List<String> eligibleVeriticalForIHMMultiAsset = App_Constants__mdt.getInstance('Eligible_Veritical_For_IHM_Multi_Asset').Value__c.split(',');
        Boolean finaValidationRslt = True;
        Boolean isFCUSuccess = loanRecord.FCU_Required__c == false || (loanRecord.FCU_Required__c == true && (loanRecord.FCU_Status__c=='FCU Approved' || loanRecord.FCU_Status__c=='FCU Screened' || loanRecord.FCU_Status__c=='FCU Positive'));
        if(loanRecord.StageName == GlobalConstants.WITHDRAWN){
            responseData.isEligible = False;
            responseData.responseCode ='IHMReceiptER0001';
            responseData.message = getMetadataValue('Withdrawn_Error');
        }
        else if(loanRecord.Cash_Flow_Collectible__c == GlobalConstants.NO){
            responseData.isEligible = False;
            responseData.responseCode ='IHMReceiptER0002';
            responseData.message = getMetadataValue('Cashflow_Error');
        }
        else if((loanRecord.CPC_Post_Sanction_Task_Status__c != GlobalConstants.COMPLETED) ||
                ((loanRecord.CPC_Dedupe_Tasks_Status__c != GlobalConstants.COMPLETED) &&
                (loanRecord.CPC_Dedupe_Tasks_Status__c != null)) || (!isFCUSuccess)){
                     responseData.isEligible = False;
                     responseData.responseCode ='IHMReceiptER0003';
                     responseData.message = getMetadataValue('Receipt_CPC1_Error');
        }
        else if((loanRecord.CPC_Pre_DO_Verification_Task_Status__c == GlobalConstants.COMPLETED)){
                     responseData.isEligible = False;
                     responseData.responseCode ='IHMReceiptER0004';
                     responseData.message = getMetadataValue('Receipt_after_CPC2_Error');
        }
        else if(loanRecord.Total_No_of_Units__c != null 
        && loanRecord.Total_No_of_Units__c > 1 
        && (loanRecord.Assets_to_be_Disbursed__c == null || loanRecord.Assets_to_be_Disbursed__c < 2) 
        && eligibleVeriticalForIHMMultiAsset.Contains(loanRecord.Sector__c) 
        && loanRecord.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW){
            responseData.isEligible = False;
            responseData.responseCode ='IHMReceiptER0007';
            responseData.message = getMetadataValue('IHM_Disbursement_Asset_Error');
        }
        else{
            responseData.isEligible = True;
            responseData.message = getMetadataValue('Receipting_allowed_message');
        }
        return responseData;
    }
    /**
    * @description Created this function to return metadata value on the basis of instance value passed.
    * @author Krishna Chandra | 20/11/2025
    * @param instanceName 
    * @return String 
    **/
    private String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
    //Wrapper Class for Response.
    public class IhmReceiptCheckResponse{
        public String message;
        public String responseCode;
        public Boolean isEligible;
    }
}