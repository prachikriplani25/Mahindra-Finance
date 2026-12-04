/**========================================================================================
* @description The handler class to test ENachStatusRestServiceHandler
* @date [05/07/2023]
* @author Pragya Awasthi 
===========================================================================================*/
@isTest
private class ENachStatusRestServiceHandlerTest {

    /**
     * @description test data setup
     */
    @testSetup
    public static void testSetup(){
        List<Integration_Master__c> intgMasterlist = TestDataFactory.createIntegrationMastereNachforEMandateRegister(1, 'emandateregister');
        insert intgMasterlist;
        List<Integration_Master__c> intgMasterlisteNachstatusCheck = TestDataFactory.createIntegrationMastereNachforEMandateRegister(1, 'enachstatuscheck');
        intgMasterlisteNachstatusCheck[0].Name = 'eNachAPIStatusCheck';
        insert intgMasterlisteNachstatusCheck;

        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        insert oppList;
        List<Applicant__c> appList = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        insert appList;
        Bank_Branch_Master__c bankBranchMaster = new Bank_Branch_Master__c ();
        bankBranchMaster.Bank_Code__c = '1234';
        bankBranchMaster.Branch_Code__c = '1234';
        bankBranchMaster.Bank_Name__c = 'YES Bank';
        bankBranchMaster.Branch_Name__c = 'Test';
        insert bankBranchMaster;
        List<Banking_Detail__c> bankingDetails = TestDataFactory.createBankingDetail(1,appList[0].Id);
        bankingDetails[0].Mode_for_ACH_Mandate__c = 'E-NACH';
        bankingDetails[0].Bank_Branch_Master__c = bankBranchMaster.Id;
        bankingDetails[0].Mandate_Status__c = 'Started';
        insert bankingDetails;
        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, oppList[0].Id);
        insert repaymentDetails;
        Repayment_Schedule__c repaymentSchedule = TestDataFactory.createRepaymentScheduleRecords(1, repaymentDetails[0].Id)[0];
        repaymentSchedule.Date__c = System.today();
        repaymentSchedule.Repayment_Detail__c = repaymentDetails[0].Id;
        insert repaymentSchedule;
        List<Loan_Asset__c> loanAssetList = TestDataFactory.createloanAssetRecords(1);
        loanAssetList[0].Loan__c = oppList[0].Id;
        insert loanAssetList;
         List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMasterlist[0].Id);
        lstChecklist[0].Identifier_Number__c = 'Test_Identifier';
        lstChecklist[0].Applicant__C = appList[0].Id;
        lstChecklist[0].Banking_Detail__c = bankingDetails[0].Id;
        insert lstChecklist;
    }

    
        /********************************************************
    * Method Name: testEnachActionSuccessResponse
    * @description To test enach rest service for successful response 
    */
    @isTest
    static void testEnachActionSuccessResponse() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistforEMandateRegister(1, intmaster.Id, 'enachstatuscheck');
        insert lstIntChecklist;
       
         // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "SUCCESS", "subbillerid": "661409", "merchantid": "883798", "created_date": "05-Jul-2023", "consumer_ref_no": "NH1000051140"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"applicantId": "'+applicant.Applicant_Id__c+'","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            ENachStatusRestServiceHandler handler = new ENachStatusRestServiceHandler();
            Integration_Checklist__c checklist = handler.execute(request, response, new Integration_Checklist__c());
            Test.stopTest();
            System.assertEquals(200, response.statusCode,'status code should be 200');  
        }
    }
    
    /********************************************************
    * Method Name: testEnachActionFailedResponse
    * @description To test enach rest service for failed response 
    */  
    @isTest
    static void testEnachActionFailedResponse() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistforEMandateRegister(1, intmaster.Id, 'enachstatuscheck');
        insert lstIntChecklist;
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "FAILED", "subbillerid": "661409", "merchantid": "883798", "created_date": "05-Jul-2023", "consumer_ref_no": "NH1000051140"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
             ENachStatusRestServiceHandler handler = new ENachStatusRestServiceHandler();
           
            try {
                 Integration_Checklist__c checklist = handler.execute(request, response, new Integration_Checklist__c());
            } catch (GenericException e) {
               System.assertEquals('ER0007', e.errorCode,'status code should be ER0007');
            }
            Test.stopTest();
             
        }
    }
    
    /********************************************************
    * Method Name: testEnachActionFailedResponse
    * @description To test enach rest service for failed response 
    */  
    @isTest
    static void testEnachActionFailedResponse1() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistforEMandateRegister(1, intmaster.Id, 'enachstatuscheck');
        insert lstIntChecklist;
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"status": "FAILED", "subbillerid": "661409", "merchantid": "883798", "created_date": "05-Jul-2023", "consumer_ref_no": "NH1000051140"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"applicantId": "'+applicant.Applicant_Id__c+'","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            try {
                ENachStatusRestServiceHandler handler = new ENachStatusRestServiceHandler();
            	Integration_Checklist__c checklist = handler.execute(request, response, new Integration_Checklist__c());
            } catch (Exception e) {
                String message = e.getMessage();
                System.assertNotEquals(e.getMessage(), null);
            }
            Test.stopTest();
             
        }
    }
    
            /********************************************************
    * Method Name: testEnachActionSuccessResponse
    * @description To test enach rest service for successful response --Pragya
    */
    @isTest
    static void testEnachActionCallbackResponse() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        bankingDetail.Mandate_Status__c = 'Requested';
        update bankingDetail;
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c LIMIT 1];
       
         // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"umn": "15372", "trxn_no": "710d6e85-04a6-4080-8848-f18e6d9b2e2e", "status_desc": "Awaiting Response from NPCI/Bank","status": "Requested"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"applicantId": "'+applicant.Applicant_Id__c+'","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
             ENachStatusRestServiceHandler handler = new ENachStatusRestServiceHandler();
            	Integration_Checklist__c checklist = handler.execute(request, response, new Integration_Checklist__c());
            Test.stopTest();
            System.assertEquals(200, response.statusCode,'status code should be 200');  
        }
    }
    
        
            /********************************************************
    * Method Name: testEnachActionSuccessResponse
    * @description To test enach rest service for successful response --Pragya
    */
    @isTest
    static void testEnachActionCallbackResponse1() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c, Mandate_Status__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        bankingDetail.Mandate_Status__c = 'Requested';
        update bankingDetail;
        
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c LIMIT 1];
       
         // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"umn": "15372", "trxn_no": "710d6e85-04a6-4080-8848-f18e6d9b2e2e", "status_desc": "Awaiting Response from NPCI/Bank", "status": "SUCCESS"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"applicantId": "123123123","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            try {
                ENachStatusRestServiceHandler handler = new ENachStatusRestServiceHandler();
                 Integration_Checklist__c checklist = handler.execute(request, response, new Integration_Checklist__c());
            } catch (GenericException e) {
               System.assertEquals('ER0008', e.errorCode,'status code should be ER0008');
            }
            Test.stopTest();
            
        }
    }
}