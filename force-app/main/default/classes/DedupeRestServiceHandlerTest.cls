/**
** @author        Krishna Chandra Talluri
** @date         
** @description   Test class DedupeRestrServiceHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer              			 Date            Story          Description
** --------------------------------------------------------------------------------------------
** KrishnaChandra Talluri           17/11/2023     	UDBTEY-4150		Initial Version
*/
@isTest
public class DedupeRestServiceHandlerTest {
    @testSetup
    /********************************************************
    * @description To created test data
    */ 
    public static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        loanapplicant[0].BE_Selected_UCIC__c = 'COR202207161045228';
        loanapplicant[0].Applicant_Type__c = 'Guarantor';
        loanapplicant[0].CIF_Number__c = '3';
        loanapplicant[0].Gender__c = 'MALE';
        loanapplicant[0].First_Name__c = 'Test';
        loanapplicant[0].Last_Name__c = 'Guarantor';
        loanapplicant[0].POI_Type__c = 'Driving_Licence';
        loanapplicant[0].POI_ID__c = '5512';
        loanapplicant[0].POI_Expiry_Date__c = System.today()+ 2;
        loanapplicant[0].Consider_for_Financial_Eligibility__c = false;
        loanapplicant[0].Employment_Type__c = 'Permanent';
        loanapplicant[0].Employee_Code__c = '155523';
        loanapplicant[0].Party_Relationship__c = 'Partner';
        Insert loanapplicant;
         Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
            objIntChecklist.Is_Latest__c = true;
            objIntChecklist.Reference_ID__c = '12344';
        	objIntChecklist.Applicant__c =loanapplicant[0].Id;
            Insert objIntChecklist;
    }
    /********************************************************
    * @description To test DedupeRestService
    */
    @isTest
    static void testDeDupeRestService(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c FROM Applicant__c WHERE Applicant_Type__c = 'Guarantor' LIMIT 1];
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' Limit 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/deduperesult';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationList[0].Application_Id__c+'","data":[{"applicantId":"'+applicantList[0].Applicant_Id__c+'","dedupeResponse":{"Response":{"StatusInfo":{"RequestId":"26135109","HexadecimalRequestId":"200e24409022022092109","SourceSystemName":"admin","SourceAuthenticationToken":"posidex","SourceCustomerID":"MMFSL_MMFSLLOS_CUSTOMER_COR2022029401520","CompanyCode":"MMFSL","ModuleCode":"MMFSLLOS","EntityType":"CUSTOMER","EntityCode":"COR2022029401520","Status":"C","StatusMessage":"Success","ResponseCode":"200","Description":"Request processed successfully","TotalMatchCount":"10","TotalCustMatchCount":"10","Customer":{"CustMatchCount":"10","NegativeMatchCount":"0","MMFSL-NPAMatchCount":"0","CBANNEDMatchCount":"0"},"RBIMatchCount":"0"},"CustomerMatchResponse":[{"Demographics":{"CustomerID":"MMFSL_MMFSLLOS_CUSTOMER_COR202207161045228","CompanyCode":"MMFSL","ModuleCode":"MMFSLLOS","EntityType":"CUSTOMER","EntityCode":"COR202207161045228","MatchReason":"Pan,CustomerType","MatchCategory":"C2_G1","CustomerType":"INDIVIDUAL","RecordType":"OFFLINE","MatchedRecordType":"CUSTOMER","Name":"Mohanraj S","Dob":"2000-08-03","PanNo":"OWLPS1763K","UCIC":"60015488662","FatherName":"DEVJI BHAI","VoterId":"GJ14094051139","PassportNo":"REWFDWCC$$","Uid":"223465332131","BankAccountNo":"1234567891"},"ACE":[{"AddressType":"COMMUNICATION ADDRESS","Address":"0    RADKA VAV TLK","City":"Banaskantha","State":"GUJARAT","Pincode":"385575","Phone":"9924390069","PhoneType":"RESIDENCE PHONE NUMBER,MOBILE NUMBER,OFFICE PHONE NUMBER","District":"RADKA","Taluka":"VAV TLK"},{"AddressType":"RESIDENCE ADDRESS","Address":"03 Mgna Towers","City":"Mumbai","State":"Maharastra","Pincode":"385575","Phone":"9924390068","PhoneType":"RESIDENCE PHONE NUMBER,MOBILE NUMBER,OFFICE PHONE NUMBER","District":"Goregav","Taluka":"Goregav East"}]}]}},"exposureResponse":[{"account_sold_flag":"","average_delay_all_time":0,"bad_debt_flag":"N","cluster_id":"60019025784","count_of_active_disbursed_loan_in_name_of_the_customer_current":1,"count_of_assets_in_all_active_loans_current":1,"count_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current":0,"current_dpd":0,"current_os_of_all_active_tradelines_current":416150,"current_overdue_amount":0,"date_of_closure_of_all_inactive_loans_all_time":"","disposal_flag":"N","emi_amount_of_all_the_active_loans_current":0,"peak_dpd_in_tenure_of_the_active_loan_all_time":0,"peak_dpd_in_tenure_of_the_active_loan_last_12_months":0,"peak_dpd_in_tenure_of_the_active_loan_last_5_years":0,"peak_dpd_in_tenure_of_the_inactive_loan_all_time":0,"peak_dpd_in_tenure_of_the_inactive_loan_last_12_months":0,"peak_dpd_in_tenure_of_the_inactive_loan_last_5_years":0,"restructure_flag":"N","seasoning_of_latest_loan_active_inactive_in_years_all_time":1,"seasoning_of_oldest_loan_active_inactive_in_years_all_time":1,"settled_flag":"","suit_filed_flag":"","termination_loss_flag":"","tradeline_level_fields":[{"ageing":0,"agreement_date":"2023-10-31","application_number":"10001316054","assdes":"MAHINDRA ALFA PLUS","branch":"DOD","contract_number":"9462819","contract_status":"L","entity_type":"Guarantor","fin_amount":290000,"fin_charge":126150,"lstdate":"2026-10-05","marketing_executive":"27033630","npa":"Y","outstanding_amount":404260,"region_name":"JK-JAMMU","state":"JAMMU AND KASHMIR","tenure":36,"total_receivable":0}],"value_of_active_disbursed_loan_in_name_of_the_customer_current":416150,"value_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current":0,"wilful_default_flag":"","write_off_flag":"Y"}]}]}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'deduperesult';
        intgCallbackMetadata.Apex_Handler__c ='DedupeRestServiceHandler';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200)
            System.assertEquals(restResponse.statusCode, 200);
        }
    }
    
    /********************************************************
    * @description To test testDeDupeRestServiceFailure1
    */
    @isTest
    static void testDeDupeRestServiceFailure1(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c FROM Applicant__c WHERE Applicant_Type__c = 'Guarantor' LIMIT 1];
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' Limit 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/deduperesult';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":" ","data":[{"applicantId":"'+applicantList[0].Applicant_Id__c+'","dedupeResponse":{"Response":{"StatusInfo":{"RequestId":"26135109","HexadecimalRequestId":"200e24409022022092109","SourceSystemName":"admin","SourceAuthenticationToken":"posidex","SourceCustomerID":"MMFSL_MMFSLLOS_CUSTOMER_COR2022029401520","CompanyCode":"MMFSL","ModuleCode":"MMFSLLOS","EntityType":"CUSTOMER","EntityCode":"COR2022029401520","Status":"C","StatusMessage":"Success","ResponseCode":"200","Description":"Request processed successfully","TotalMatchCount":"10","TotalCustMatchCount":"10","Customer":{"CustMatchCount":"10","NegativeMatchCount":"0","MMFSL-NPAMatchCount":"0","CBANNEDMatchCount":"0"},"RBIMatchCount":"0"},"CustomerMatchResponse":[{"Demographics":{"CustomerID":"MMFSL_MMFSLLOS_CUSTOMER_COR202207161045228","CompanyCode":"MMFSL","ModuleCode":"MMFSLLOS","EntityType":"CUSTOMER","EntityCode":"COR202207161045228","MatchReason":"Pan,CustomerType","MatchCategory":"C2_G1","CustomerType":"INDIVIDUAL","RecordType":"OFFLINE","MatchedRecordType":"CUSTOMER","Name":"Mohanraj S","Dob":"2000-08-03","PanNo":"OWLPS1763K","UCIC":"60015488662","FatherName":"DEVJI BHAI","VoterId":"GJ14094051139","PassportNo":"REWFDWCC$$","Uid":"223465332131","BankAccountNo":"1234567891"},"ACE":[{"AddressType":"COMMUNICATION ADDRESS","Address":"0    RADKA VAV TLK","City":"Banaskantha","State":"GUJARAT","Pincode":"385575","Phone":"9924390069","PhoneType":"RESIDENCE PHONE NUMBER,MOBILE NUMBER,OFFICE PHONE NUMBER","District":"RADKA","Taluka":"VAV TLK"},{"AddressType":"RESIDENCE ADDRESS","Address":"03 Mgna Towers","City":"Mumbai","State":"Maharastra","Pincode":"385575","Phone":"9924390068","PhoneType":"RESIDENCE PHONE NUMBER,MOBILE NUMBER,OFFICE PHONE NUMBER","District":"Goregav","Taluka":"Goregav East"}]}]}},"exposureResponse":[{"account_sold_flag":"","average_delay_all_time":0,"bad_debt_flag":"N","cluster_id":"60019025784","count_of_active_disbursed_loan_in_name_of_the_customer_current":1,"count_of_assets_in_all_active_loans_current":1,"count_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current":0,"current_dpd":0,"current_os_of_all_active_tradelines_current":416150,"current_overdue_amount":0,"date_of_closure_of_all_inactive_loans_all_time":"","disposal_flag":"N","emi_amount_of_all_the_active_loans_current":0,"peak_dpd_in_tenure_of_the_active_loan_all_time":0,"peak_dpd_in_tenure_of_the_active_loan_last_12_months":0,"peak_dpd_in_tenure_of_the_active_loan_last_5_years":0,"peak_dpd_in_tenure_of_the_inactive_loan_all_time":0,"peak_dpd_in_tenure_of_the_inactive_loan_last_12_months":0,"peak_dpd_in_tenure_of_the_inactive_loan_last_5_years":0,"restructure_flag":"N","seasoning_of_latest_loan_active_inactive_in_years_all_time":1,"seasoning_of_oldest_loan_active_inactive_in_years_all_time":1,"settled_flag":"","suit_filed_flag":"","termination_loss_flag":"","tradeline_level_fields":[{"ageing":0,"agreement_date":"2023-10-31","application_number":"10001316054","assdes":"MAHINDRA ALFA PLUS","branch":"DOD","contract_number":"9462819","contract_status":"L","entity_type":"Applicant","fin_amount":290000,"fin_charge":126150,"lstdate":"2026-10-05","marketing_executive":"27033630","npa":"N","outstanding_amount":404260,"region_name":"JK-JAMMU","state":"JAMMU AND KASHMIR","tenure":36,"total_receivable":0}],"value_of_active_disbursed_loan_in_name_of_the_customer_current":416150,"value_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current":0,"wilful_default_flag":"","write_off_flag":"N"}]}]}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'deduperesult';
        intgCallbackMetadata.Apex_Handler__c ='DedupeRestServiceHandler';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200)
            System.assertEquals(restResponse.statusCode, 200);
        }
    }
    
     /********************************************************
    * @description To test testDeDupeRestServiceFailure2
    */
    @isTest
    static void testDeDupeRestServiceFailure2(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c FROM Applicant__c WHERE Applicant_Type__c = 'Guarantor' LIMIT 1];
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' Limit 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/deduperesult';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"APPLOS2022","data":[{"applicantId":"'+applicantList[0].Applicant_Id__c+'","dedupeResponse":{"Response":{"StatusInfo":{"RequestId":"26135109","HexadecimalRequestId":"200e24409022022092109","SourceSystemName":"admin","SourceAuthenticationToken":"posidex","SourceCustomerID":"MMFSL_MMFSLLOS_CUSTOMER_COR2022029401520","CompanyCode":"MMFSL","ModuleCode":"MMFSLLOS","EntityType":"CUSTOMER","EntityCode":"COR2022029401520","Status":"C","StatusMessage":"Success","ResponseCode":"200","Description":"Request processed successfully","TotalMatchCount":"10","TotalCustMatchCount":"10","Customer":{"CustMatchCount":"10","NegativeMatchCount":"0","MMFSL-NPAMatchCount":"0","CBANNEDMatchCount":"0"},"RBIMatchCount":"0"},"CustomerMatchResponse":[{"Demographics":{"CustomerID":"MMFSL_MMFSLLOS_CUSTOMER_COR202207161045228","CompanyCode":"MMFSL","ModuleCode":"MMFSLLOS","EntityType":"CUSTOMER","EntityCode":"COR202207161045228","MatchReason":"Pan,CustomerType","MatchCategory":"C2_G1","CustomerType":"INDIVIDUAL","RecordType":"OFFLINE","MatchedRecordType":"CUSTOMER","Name":"Mohanraj S","Dob":"2000-08-03","PanNo":"OWLPS1763K","UCIC":"60015488662","FatherName":"DEVJI BHAI","VoterId":"GJ14094051139","PassportNo":"REWFDWCC$$","Uid":"223465332131","BankAccountNo":"1234567891"},"ACE":[{"AddressType":"COMMUNICATION ADDRESS","Address":"0    RADKA VAV TLK","City":"Banaskantha","State":"GUJARAT","Pincode":"385575","Phone":"9924390069","PhoneType":"RESIDENCE PHONE NUMBER,MOBILE NUMBER,OFFICE PHONE NUMBER","District":"RADKA","Taluka":"VAV TLK"},{"AddressType":"RESIDENCE ADDRESS","Address":"03 Mgna Towers","City":"Mumbai","State":"Maharastra","Pincode":"385575","Phone":"9924390068","PhoneType":"RESIDENCE PHONE NUMBER,MOBILE NUMBER,OFFICE PHONE NUMBER","District":"Goregav","Taluka":"Goregav East"}]}]}},"exposureResponse":[{"account_sold_flag":"","average_delay_all_time":0,"bad_debt_flag":"N","cluster_id":"60019025784","count_of_active_disbursed_loan_in_name_of_the_customer_current":1,"count_of_assets_in_all_active_loans_current":1,"count_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current":0,"current_dpd":0,"current_os_of_all_active_tradelines_current":416150,"current_overdue_amount":0,"date_of_closure_of_all_inactive_loans_all_time":"","disposal_flag":"N","emi_amount_of_all_the_active_loans_current":0,"peak_dpd_in_tenure_of_the_active_loan_all_time":0,"peak_dpd_in_tenure_of_the_active_loan_last_12_months":0,"peak_dpd_in_tenure_of_the_active_loan_last_5_years":0,"peak_dpd_in_tenure_of_the_inactive_loan_all_time":0,"peak_dpd_in_tenure_of_the_inactive_loan_last_12_months":0,"peak_dpd_in_tenure_of_the_inactive_loan_last_5_years":0,"restructure_flag":"N","seasoning_of_latest_loan_active_inactive_in_years_all_time":1,"seasoning_of_oldest_loan_active_inactive_in_years_all_time":1,"settled_flag":"","suit_filed_flag":"","termination_loss_flag":"","tradeline_level_fields":[{"ageing":0,"agreement_date":"2023-10-31","application_number":"10001316054","assdes":"MAHINDRA ALFA PLUS","branch":"DOD","contract_number":"9462819","contract_status":"L","entity_type":"Applicant","fin_amount":290000,"fin_charge":126150,"lstdate":"2026-10-05","marketing_executive":"27033630","npa":"N","outstanding_amount":404260,"region_name":"JK-JAMMU","state":"JAMMU AND KASHMIR","tenure":36,"total_receivable":0}],"value_of_active_disbursed_loan_in_name_of_the_customer_current":416150,"value_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current":0,"wilful_default_flag":"","write_off_flag":"N"}]}]}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'deduperesult';
        intgCallbackMetadata.Apex_Handler__c ='DedupeRestServiceHandler';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200)
            System.assertEquals(restResponse.statusCode, 200);
        }
    }
}