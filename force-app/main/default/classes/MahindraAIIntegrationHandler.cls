/**
** @author        Kavithanbabu
** @date          13/12/2023
** @description   This class is for Send Back Details to One App System
** Test class : MahindraAIIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Kavithanbabu          18/08/2025      Initial Version
**
*/
public  without sharing class MahindraAIIntegrationHandler extends IntegrationHandler{

    //Defaulated to Post Sanction Integration Master
    public static String integrationMasterName = GlobalConstants.MF_AI_NOTIFICATION;

    /**
    * @description default function to generate the request
    * @param recordList - list of objects
    * @return List - list of strings
    **/
    public List <Object> generateRequest(List <Object> recordList) {
        return new List <String> ();
    }
    
    /**
    * @description This method generated request body
    * @param loanApplication
    * @return String
    */
    public String dataGenerator(String loanApplication){
        
        Opportunity loanData = [SELECT Id, Application_Id__c, Is_PostSanction_Resubmitted__c, CPC1_Sendback_Count__c, CPC2_Sendback_Count__c, StageName, Sub_Stage__c,
                                            (SELECT Id, Applicant_Id__c, Applicant_Type__c, 
                                            (SELECT Id, Banking_Detail_Id__c from Banking_Details__r where Is_Active__c = true),
                                            (SELECT Id, Address_ID__c from Addresses__r where Is_Active__c  = true),
                                            (SELECT Id, Viability_Template_Id__c from Viability_Templates__r where Is_Active__c = true), 
                                            (SELECT Id, Applicant_Financial_Id__c from Applicant_Financials__r where Is_Active__c = true), 
                                            (SELECT Id, CheckList_Id__c, Deferred__c, Is_Physical_Signed__c, DMS_Identifier__c, GCP_Identifier__c, Document__c from Document_Checklists__r where Active__c = true) from Applicants__r), 
                                            (SELECT Id, Loan_Asset_Id__c, Dealer_Broker_Code__c, Dealer_Broker_Name__r.Name, Dealer_Location_Code__c, 
                                             Dealer_Location__r.Name, Dealer_Location__r.Location_Code__c, Variant__r.Asset_Master_Code__c, 
                                            (SELECT Id, Query_Verification_Id__c from Query_Verifications__r), 
                                            (SELECT Id, External_Id__c, Insurance_Company__r.Insurance_Company_Code__c, Insurance_Company__r.Insurance_Company_Name__c, 
                                                         Renewal_Insurance_Company__r.Insurance_Company_Code__c, Renewal_Insurance_Company__r.Insurance_Company_Name__c from Valuations_Insurances__r where Is_Active__c = true),
                                            (SELECT Id, External_Id__c from Asset_Dedupes__r) from Loan_Assets__r), 
                                            (SELECT Id, Deviation_Id__c from Deviations_Conditions__r where Is_Active__c = true), 
                                            (SELECT Id, CheckList_Id__c, Deferred__c, Is_Physical_Signed__c, DMS_Identifier__c, GCP_Identifier__c, Document__c from Document_Checklists__r  where Applicant__c = NULL and Active__c = true),
                                            (SELECT Id, External_Id__c, Loan_Charge_Master__r.Charge_Id__c, (SELECT Id, Loan_Charge_Payment_Code__c FROM Loan_Charge_Payments__r) from Loan_Charges__r where Is_Active__c = true), 
                                            (SELECT Id, Product_Id__c from Add_On_Products__r where Is_Active__c = true),
                                            (SELECT Id, BRE_Output_Id__c from BRE_Outputs__r where Final_BRE_Output__c = true), 
                                            (SELECT Id, Receipt_Number__c From IHM_Receipts__r), 
                                            (SELECT Id, Repayment_Detail_Id__c, (SELECT Id, Repayment_Schedule_Id__c FROM Repayment_Schedules__r WHERE Is_Active__c = true) From Repayment_Details__r),
                                            (SELECT Id, Relation_Id__c From Party_Relationships__r)
                                            from Opportunity where Id = :loanApplication LIMIT 1];
        return JSON.serialize(loanData);
    }

    /**
    * @description This function is used to send the loan data to the Mahindra AI server
    * @param applicationId  
    * @param isRetry
    * @param IntegrationMasterName
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper sendLoanDataToAI(Opportunity applicationDetail, Boolean isRetry, String integrationMaster){
        integrationMasterName = integrationMaster;
        return sendLoanDataToAI(applicationDetail, isRetry);
    }
    
    /**
    * @description This function is used to send the loan data to the Mahindra AI server
    * @param applicationId  
    * @param isRetry
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper sendLoanDataToAI(Opportunity applicationDetail, Boolean isRetry){
        //App_Constants__mdt apiKey = [SELECT Name__c,Value__c FROM App_Constants__mdt WHERE Name__c='MF_AI_API_Key' WITH SYSTEM_MODE LIMIT 1];
        IntegrationUtility.ResponseWrapper response;
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(integrationMasterName);
        if(masterList.size() > 0 && applicationDetail != NULL){
            
            Integration_Master__c masterRecord = masterList[0];
            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                masterRecord.Integration_Checklists__r[0]: 
            null;

            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                Loan__c = applicationDetail.Id,
                Integration_Master__c = masterRecord.Id,
                Is_Latest__c = true,
                Stop_Retry__c =isRetry,
                Reference_ID__c = uuId.getValue());
            IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
            //Map<String,String> headerMap = new Map<String,String>();
            //headerMap.put('apiKey',apiKey.Value__c);
            //utilityInstance.requestInstance.headersMap = headerMap;
            MahindraAIIntegrationHandler handler = new MahindraAIIntegrationHandler();
            utilityInstance.requestInstance.request = addReferenceId(handler.dataGenerator(applicationDetail.Id), newCheckListRecord.Reference_ID__c);
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            response = utilityInstance.initiateCallout();
        }
        return response;
    }
    /**
    * @description This function is used to retry the base function
    * @param checklistRecord
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public override IntegrationUtility.ResponseWrapper retry(Integration_Checklist__c checklistRecord){
        if(checklistRecord != null){
            checklistRecord.Is_Latest__c = false;
        }
        Opportunity applicationDetail = [SELECT Id, Application_Id__c, CPC1_Sendback_Count__c, CPC2_Sendback_Count__c, StageName, Sub_Stage__c
                                        from Opportunity where Id = :checklistRecord.Loan__c LIMIT 1];
        return MahindraAIIntegrationHandler.sendLoanDataToAI(applicationDetail,true);
    }
    
        /**
    * @description Invocable method
    * @author Kavithanbabu | 16-04-2024 
    * @param applicationsList 
    * @return List<String> 
    **/
    @InvocableMethod(label='Mahindra AI' description='We are making external callout to Mahindra AI API')
    public static List<String> callMahindraAIAPI(List<Opportunity> applicationsList){
        List<String> responseMessages = new List<String> ();
        List<Sobject> updateRecords = new List<Sobject> ();
        String responseMessage = '';
        IntegrationUtility.ResponseWrapper response;
        try{
            for(Opportunity applicationDetail : applicationsList){
                response = MahindraAIIntegrationHandler.sendLoanDataToAI(applicationDetail, false);
                responseMessages.add(String.valueOf(response.statusCode));
                if (response != null && response.response != null && response.statusCode == 200) {
                    if (applicationDetail.StageName == 'Post Sanction') {
                        updateRecords.add(
                            new Opportunity(
                                id = applicationDetail.Id, 
                                CPC_PS_AI_Final_Outcome__c = 'AI Call Initiated',
                                Application_Processed_By_AI__c = false
                            )
                        );
                    } else if (applicationDetail.StageName == 'Pre-DO') {
                        updateRecords.add(
                            new Opportunity(
                                id = applicationDetail.Id, 
                                CPC_PD_AI_Final_Outcome__c = 'AI Call Initiated'
                            )
                        );
                    }
                }
            }
            if (updateRecords.size()> 0) {
                update as system updateRecords;
            }
        } catch(Exception ex){
            log.error(ex, Log.SeverityType.High);
        } finally{
            log.saveLogs();
        }
        
        return responseMessages;
    }

    /**
    * @description This method is used to add reference Id to the request json
    * @author Deepesh Bansal | 28-10-2025
    * @param requestJson 
    * @param refId 
    * @return String 
    **/
    public static String addReferenceId(String requestJson, String refId){
        if(requestJson.contains('"type":"Opportunity"')){
            requestJson = requestJson.replace('"type":"Opportunity"', '"type":"Opportunity","refId":"'+refId+'"');
        } 
        return requestJson;
    }
    
}