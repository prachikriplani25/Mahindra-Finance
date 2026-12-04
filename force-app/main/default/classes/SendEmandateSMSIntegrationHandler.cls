/**========================================================================================
* @author : SendEmandateSMSIntegrationHandler
* @description The handler class for Emandate SMS APi
* Created Date: [01/08/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  01/08/2023                 Bhavesh                      Created Test Class
===========================================================================================*/
public inherited sharing class SendEmandateSMSIntegrationHandler {
    Banking_Detail__c bankDetail;
    Repayment_Detail__c repaymentDetail;
    private static String aadharNum; // Renamed aadhar_no to aadharNum
 
    /**
    * @description In the method implementation, this list can be typecasted to any inner class list or sObject list 
    This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @author Bhavesh | 07-21-2023 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList){
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if(objParam instanceOf Banking_Detail__c){
                    bankDetail = (Banking_Detail__c)objParam;
                }
                else if(objParam instanceOf Repayment_Detail__c){
                    repaymentDetail = (Repayment_Detail__c)objParam;
                }
            }
        }
        return new List<String>{
            //dataGenerator(bankingDetails, repaymentDetail, applicantRec,refereceNumber)
            dataGenerator()
        };
    }
 
    /**
    * @description This method generated request body
    * @return String 
    **/
    public String dataGenerator(){
        // Added safe navigation operator everywhere to avoid null pointer exception.
        JSONGenerator jsonObj = JSON.createGenerator(true);
        
        jsonObj.writeStartObject();
        jsonObj.writeStringField('requestnumber', bankDetail.Applicant__r.Loan__r.Loan_Account_Number__c);
        jsonObj.writeStringField('requestType', App_Constants__mdt.getInstance('Emandate_Request_Type')?.Value__c);
        jsonObj.writeStringField('callingSystem', App_Constants__mdt.getInstance('Emandate_Calling_System')?.Value__c);
        jsonObj.writeStringField('requestSystem', App_Constants__mdt.getInstance('Emandate_Request_System')?.Value__c);
        jsonObj.writeStringField('mobileNo', bankDetail.Applicant__r.Mobile_Number__c);
        jsonObj.writeBooleanField('enableFields', Boolean.valueof(App_Constants__mdt.getInstance('Emandate_Enable_Fields')?.Value__c));
        jsonObj.writeNumberField('validity', Integer.valueOf(App_Constants__mdt.getInstance('Emandate_Validity')?.Value__c));
        jsonObj.writeStringField('responseSystem', App_Constants__mdt.getInstance('Emandate_Response_System')?.Value__c);
        jsonObj.writeStringField('redirecturl', App_Constants__mdt.getInstance('Emandate_Redirect_URL')?.Value__c);
        jsonObj.writeBooleanField('appendOutputToRedirectURL', Boolean.valueof(App_Constants__mdt.getInstance('Emandate_Append_Output_To_Redirect_URL')?.Value__c));
        jsonObj.writeBooleanField('enablebankSelection', Boolean.valueof(App_Constants__mdt.getInstance('Emandate_Enable_Bank_Selection')?.Value__c));
        /*if(bankDetail.Mode_for_ACH_Mandate__c == GlobalConstants.EMANDATE){
            //jsonObj.writeStringField('disableAadharMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
            jsonObj.writeStringField('disableUpiMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
        }*/
        if(bankDetail.Mode_for_ACH_Mandate__c == GlobalConstants.ENACH){
            //jsonObj.writeStringField('disableUpiMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
            jsonObj.writeStringField('disableDebitMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
            jsonObj.writeStringField('disableNetBankingMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
        }
        if(bankDetail.Mode_for_ACH_Mandate__c == GlobalConstants.UPI){
            jsonObj.writeStringField('disableDebitMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
            jsonObj.writeStringField('disableNetBankingMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
            jsonObj.writeStringField('disableAadharMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
        }
        //added MT-16988
        if(repaymentDetail.Cap_Amount__c < Integer.valueOf(App_Constants__mdt.getInstance('UPIMandateMaxAmount')?.Value__c)){
            jsonObj.writeStringField('disableUpiMode', GlobalConstants.EMANDATE_PAYMENT_ENABLE);
        }else{
            jsonObj.writeStringField('disableUpiMode', GlobalConstants.EMANDATE_PAYMENT_DISABLE);
        } //MT-16988 
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    
    /**
    * @description This method performs the api call
    * @param applicantId
    * @param bankingDetailId 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper sendEmandateSMS(Id applicantId, Id bankingDetailId){
        IntegrationUtility.ResponseWrapper response;
        if(bankingDetailId != null){
            // SobjectAccessDecision bankingDetailObj = Security.StripInaccessible(AccessType.READABLE, 
            //                                                                     [SELECT Id, ENach_Authentication_Mode__c, Applicant__c,Applicant__r.Loan__c, 
            //                                                                      		Applicant__r.Mobile_Number__c ,Bank_Branch_Master__r.Bank_Code__c, Account_Number__c,
            //                                                                      		IFSC_Code__c,Banking_Detail_Id__c, Account_Holders_Name__c,
            //                                                                      		Account_Type__c,Mode_for_ACH_Mandate__c  
            //                                                                      FROM Banking_Detail__c 
            //                                                                      WHERE ID =: bankingDetailId ], TRUE);
            
            
            //List<Banking_Detail__c> bankDetailList = ((List<Banking_Detail__c>)bankingDetailObj.getRecords());
            List<Banking_Detail__c> bankDetailList = [SELECT Id, ENach_Authentication_Mode__c, Applicant__c,Applicant__r.Loan__c, 
                                                              Applicant__r.Mobile_Number__c ,Bank_Branch_Master__r.Bank_Code__c, Account_Number__c,
                                                              IFSC_Code__c,Banking_Detail_Id__c, Account_Holders_Name__c,
                                                              Account_Type__c,Mode_for_ACH_Mandate__c, Applicant__r.Loan__r.Loan_Account_Number__c
                                                      FROM Banking_Detail__c 
                                                      WHERE ID =: bankingDetailId 
                                                      WITH SYSTEM_MODE];
            if(bankDetailList == null || bankDetailList.isEmpty()){
                throw new GenericException('ER0023', true);          
            }
            else if(String.isBlank(bankDetailList[0].Applicant__r.Loan__r.Loan_Account_Number__c)){
                throw new GenericException('ER0063', true);       
            }
            
            response = sendEmandateSMS(applicantId, bankDetailList[0]);
        }
        return response;
    }  
    
    /**
    * @description This method performs the api call
    * @param applicant 
    * @param bankDetail
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper sendEmandateSMS(Id applicantId, Banking_Detail__c bankDetail){
        IntegrationUtility.ResponseWrapper response;
        String reqBody;
       
        String refereceNumber;
            List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(applicantId, null, GlobalConstants.EMANDATE_SMS_API);
            
            if(masterList.size() > 0){
                Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                                                                        masterRecord.Integration_Checklists__r[0]: 
                                                                    	null;
                // Unique Reference Id to be passed in the request
                Uuid uuId = new Uuid();    
                
                // Added reference number string so same UUID can be used in integration checklist and as a unique value in request.
                refereceNumber = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Applicant__c = bankDetail.Applicant__c,
                                                                                           Loan__c = bankDetail.Applicant__r.Loan__c,
                                                                                           Banking_Detail__c = bankDetail.Id,
                                                                                           Integration_Master__c = masterRecord.Id,
                                                                                           Is_Latest__c = true,
                                                                                           Reference_ID__c = refereceNumber);
                // Query repaymetn details MT-16988 added
                Repayment_Detail__c repaymentDetail =[SELECT Id, Loan_Application__c, Cap_Amount__c
                                                        from Repayment_Detail__c where Loan_Application__c =:bankDetail.Applicant__r.Loan__c WITH SYSTEM_MODE order by lastmodifieddate desc limit 1];
                //MT-16988 ended
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                SendEmandateSMSIntegrationHandler handler = new SendEmandateSMSIntegrationHandler();
                utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{bankDetail, repaymentDetail}).get(0); 
                utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                utilityInstance.requestInstance.externalSystem = GlobalConstants.APIGEE_EXTERNAL_SYSTEM_NAME;
                response = utilityInstance.initiateCallout();
               
                // Added CRUD check
               // if(existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()){
                if(existingCheckListRecord != null){
                    update as system new Integration_checklist__c( Id = existingCheckListRecord.Id, Is_Latest__c = false);
                }
                 
                if(response.statusCode == 200){
                  	
                    Map<String, Object> jsonObj = (Map<String, Object>)JSON.deserializeUntyped(response.response);
                	newCheckListRecord.Identifier_Number__c = (String)jsonObj.get('ref_no');
                    
                    update as system new Banking_Detail__c( Id = bankDetail.Id, 
                                                          Mode_for_ACH_Mandate__c = bankDetail.Mode_for_ACH_Mandate__c,
                                                          Mandate_Status__c = GlobalConstants.REQUESTED);
                }else{
                    update as system new Banking_Detail__c( Id = bankDetail.Id, 
                                                          Mode_for_ACH_Mandate__c = bankDetail.Mode_for_ACH_Mandate__c,
                                                           Mandate_status_description__c = 'Mandate system is down',
                                                          Mandate_Status__c = GlobalConstants.FAILED);
                }

                Opportunity loanApplication = new Opportunity(Id = bankDetail.Applicant__r.Loan__c);
                loanApplication.Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_ACH;
                update as system loanApplication;
                // Added Strip in accessible method to check CRUD and throwing custom error for missing FLS
               // SobjectAccessDecision decision1 = Security.StripInaccessible(AccessType.UPDATABLE, new List<Integration_Checklist__c>{newCheckListRecord},true);
               update as system newCheckListRecord;
                
                
               
            }
        return response;
    }
}