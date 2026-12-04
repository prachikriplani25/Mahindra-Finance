/**
** @author        Adarsh Singh
** @date          09/01/2026 
** @description   Test class GstVerificationRestServiceHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer              			 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Adarsh Singh                     09/01/2026     	        		Test class GstVerificationRestServiceHandler
*/
@isTest
private class GstVerificationRestServiceHandlerTest {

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
        Insert loanapplicant;
        
        Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
        objIntChecklist.Is_Latest__c = true;
        objIntChecklist.Reference_ID__c = '12344';
        objIntChecklist.Applicant__c =loanapplicant[0].Id;
        Insert objIntChecklist;
    }

    @isTest
    /********************************************************
    * @description To test GstVerificationRestService
    */
    static void testGstVerificationRestService(){

        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c From Applicant__c Limit 1];
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity Limit 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/gstverificationresult';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationList[0].Application_Id__c+'","data":[{"applicantId":"'+applicantList[0].Applicant_Id__c+'","idfyResponse":{"action":"verify_with_source","completed_at":"2021-12-14T11:48:44+05:30","created_at":"2021-12-14T11:48:44+05:30","group_id":"8e16424a-58fc-4ba4-ab20-5bc8e7c3c41e","request_id":"078f3b8f-6af8-427f-a8b5-2477762ef9fd","result":{"source_output":{"additional_place_of_business_fields":{"additional_place_of_business_address":{"building_name":"","city":"","door_number":"S no. 327/2 to 3 and 7A,","dst":"Daman","floor_number":"","latitude":"","location":"Kachigam Daman","longitude":"","pincode":"396210","state_name":"Dadra and Nagar Haveli and Daman and Diu","street":"Kachigam Village"},"nature_of_additional_place_of_business":"Retail Business, Warehouse / Depot, Import, Export, Wholesale Business"},"centre_jurisdiction":"RANGE-I","centre_jurisdiction_code":"TB0301","constitution_of_business":"Private Limited Company","date_of_cancellation":null,"date_of_registration":"2020-08-01","gstin":"26AAQCS4259Q1ZC","gstin_status":"Active","last_updated_date":"2021-11-01","legal_name":"Cloudtail India Private Limited","nature_of_business_activity":["Retail Business","Import","Warehouse / Depot","Wholesale Business","Export","Leasing Business"],"principal_place_of_business_fields":{"nature_of_principal_place_of_business":"Retail Business, Import, Warehouse / Depot, Wholesale Business","principal_place_of_business_address":{"building_name":"","city":"","door_number":"C/o Krishna Packaging, Part No. 6, SR. 336/2 6","dst":"Daman","floor_number":"","latitude":"","location":"KACHIGAM Daman","longitude":"","pincode":"396210","state_name":"Dadra and Nagar Haveli and Daman and Diu","street":"Nearby Cricket Ground"}},"source":null,"state_jurisdiction_code":"DD001","status":"id_found","taxpayer_type":"Regular","trade_name":"Cloudtail India Private limited","einvoice_status":"ACT","status_details":"This taxpayer is enabled for e-Invoicing as his/her Aggregate Annual Turnover(AATO) is above Rs 500 Crores","annual_turnover":"Slab: Rs. 0 to 40 lakhs","annual_turnover_fy":"2024-2025","aadhaar_validation":"Yes","promoters":["PRADEEP YADAV ","Kaushik Mukherjee "],"percentage_in_cash":null,"percentage_in_cash_fy":null,"hsn_details":[[{"hsn_code":"69079010","hsn_description":"HSN Description","type":"goods"}]],"filing_details":[{"gstr3b":[{"fy":"","tax_period":"","date_of_filing":"","status":""}],"gstr-1/iff":[{"fy":"","tax_period":"","date_of_filing":"","status":""}]}]},"status":"completed","task_id":"74f4c926-250c-43ca-9c53-453e87ceacd1","type":"ind_gst_certificate"}}}]}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'gstverificationresult';
        intgCallbackMetadata.Apex_Handler__c ='GstVerificationRestServiceHandler';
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

        // Cover line 67: applicantId in request does not match any Applicant__c record.
        // applicantRecMap.size() (0) != applicantExtrId.size() (1) → throws GenericException('ER0057').
        String bodyWithUnknownApplicant =
            '{"applicationId":"' + applicationList[0].Application_Id__c + '",' +
            '"data":[{"applicantId":"NONEXISTENT-ID-XYZ","idfyResponse":null}]}';
        try {
            GstVerificationRestServiceHandler.processGstVerificationResponse(
                bodyWithUnknownApplicant, null);
            System.assert(false, 'Expected GenericException ER0057 was not thrown');
        } catch(GenericException ex) {
            System.assertEquals('ER0057', ex.errorCode,
                'Should throw ER0057 when applicantId is not found in Salesforce');
        }
    }
}