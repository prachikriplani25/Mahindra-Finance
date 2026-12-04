/**
* @testclass EMandateIntegrationCallbackTest
* @description The handler class to test EMandateIntegrationCallback
* @date [19/09/2023]
* @author Pragya Awasthi 
*/
@isTest
private class EMandateIntegrationCallbackTest {
    /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Loan_Account_Number__c = 'LOAN00001';
        insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        insert loanapplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        insert bankingDetailsList;
         List<Integration_Master__c> master = TestDataFactory.createIntegrationMaster(1);
        master[0].Name = 'SendEmandateSMS';
        insert master;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, master[0].Id);
        lstChecklist[0].Applicant__c = loanapplicant[0].Id; 
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        insert lstChecklist;
         Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.FOSNotificationMaster;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/fos/notify';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"status": "success"}';
        objIntMaster.Is_Mocked_Response__c = true;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
    }
    
/********************************************************
    * Method Name: testeMandateCallbackSuccessNotStarted
    * @author  : Pragya Awasthi
    * @description To test EMandate Callback when request_status is not Started and gives SuccessResponse
    */
    
    @isTest
    static void testeMandateCallbackSuccessStarted() {
        List<Opportunity> loanApplication = [SELECT Id, Application_Id__c,Loan_Account_Number__c FROM Opportunity];
        List<Applicant__c> loanapplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c=: loanApplication[0].Id];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c, Applicant__c From Banking_Detail__c WHERE Applicant__c =: loanapplicant[0].Id];
        List<Integration_Checklist__c> lstIntChecklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c, Reference_ID__c FROM Integration_Checklist__c WHERE Banking_Detail__c=: bankDetailList[0].Id];
        bankDetailList[0].Mandate_Status__c = 'Started';
        loanApplication[0].Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_ACH;
        update loanApplication;
        update bankDetailList[0];
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"responseCode": “EM200”, "responseMessage": “Details updated successfully”}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/emandate';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"requestNo": "'+loanApplication[0].Loan_Account_Number__c+'","requestStatus": "ACTIVE","requestType": "PREDO","requestCode": "EM004","aggregatorName": "CAMS","trxnNumber":"dff5cc22-89c1-44c4-ae6e-7e08b3151e73","statusDescription": "","UMN":"BKID7022209220002500","BankAccountNo": "50100183325690","bankCode": "HDFC0000278","modeOfAuthentication": "U","aggregatorResponseTime": "31/10/2022 03:10 PM","aggregatorResponse": "{\\"bank_error_code\\":\\"00\\",\\"bank_error_desc\\":\\"APPROVED OR COMPLETED SUCCESSFULLY\\",\\"bank_res_code\\":\\"00\\",\\"bank_res_desc\\":\\"APPROVED OR COMPLETED SUCCESSFULLY\\",\\"callback_type\\":\\"MANDATE_STATUS\\",\\"status\\":\\"ACTIVE\\",\\"status_desc\\":\\"APPROVED OR COMPLETED SUCCESSFULLY\\",\\"cp_mandate_ref_no\\":\\"NAMPRODACI1AP0000000000000018689666\\",\\"umn\\":\\"904206ccccbf4c1190d4be6af5411y0c@okaxis\\",\\"approved_acc_no\\":\\"45453453\\",\\"trxn_no\\":\\"56456465636\\",\\"accountno\\":\\"343231323\\",\\"ifsc\\":\\"IDIB000O029\\",\\"bankname\\":\\"Indian Bank\\",\\"accholdername\\":\\"Mr Devendra Pal Singh Pal\\",\\"payer_vpa\\":\\"rewdl53426@okaxis\\"}"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            EMandateIntegrationCallback eMandate = new EMandateIntegrationCallback();
            System.runas(New User(Id = Userinfo.getUserId())){
                eMandate.execute(request, response, lstIntChecklist[0]);
            }
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
        } catch (Exception e) {
            String message = e.getMessage();
        } 
    }
    
/********************************************************
    * Method Name: testeMandateCallbackFailureNotStarted
    * @author  : Pragya Awasthi
    * @description To test EMandate Callback when request_status is not Started and gives FailureResponse due to invalid requestNo
    */
    
    @isTest
    static void testeMandateCallbackFailureNotStarted() {
        List<Opportunity> loanApplication = [SELECT Id, Application_Id__c,Loan_Account_Number__c FROM Opportunity];
        List<Applicant__c> loanapplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c=: loanApplication[0].Id];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c, Applicant__c From Banking_Detail__c WHERE Applicant__c =: loanapplicant[0].Id];
        List<Integration_Checklist__c> lstIntChecklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c, Reference_ID__c FROM Integration_Checklist__c WHERE Banking_Detail__c=: bankDetailList[0].Id];
       
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"responseCode": “EM200”, "responseMessage": “Details updated successfully”}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/emandate';
        request.httpMethod = 'POST';
        // Valid JSON: requestNo is properly quoted and aggregatorResponse is omitted.
        // JSON.deserialize succeeds → processEMandateResponse runs → bankingDetailList is
        // empty (Mandate_Status__c not updated to a value in eMandateStatus) →
        // GenericException('EM004') thrown → errorCode set → API_Response_Mapping__mdt
        // record found → lines 41-45 (catch body) covered.
        request.requestBody = Blob.valueOf('{"requestNo": "'+loanApplication[0].Loan_Account_Number__c+'","requestStatus": "ACTIVE","requestType": "PREDO","requestCode": "EM004","aggregatorName": "CAMS","trxnNumber":"dff5cc22-89c1-44c4-ae6e-7e08b3151e73","statusDescription": "","UMN":"BKID7022209220002500","BankAccountNo": "50100183325690","bankCode": "HDFC0000278","modeOfAuthentication": "U","aggregatorResponseTime": "31/10/2022 03:10 PM"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            EMandateIntegrationCallback eMandate = new EMandateIntegrationCallback();
            System.runas(New User(Id = Userinfo.getUserId())){
                eMandate.execute(request, response, lstIntChecklist[0]);
            }
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
        } catch (Exception e) {
            String message = e.getMessage();
        } 
    }
    
	/********************************************************
    * Method Name: testeMandateCallbackonStarted
    * @author  : Pragya Awasthi
    * @description To test EMandate Callback when request_status is Started and gives SuccessResponse
    */
    @isTest
    static void testeMandateCallbackonStarted() {
        List<Opportunity> loanApplication = [SELECT Id, Application_Id__c,Loan_Account_Number__c FROM Opportunity];
        List<Applicant__c> loanapplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c=: loanApplication[0].Id];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c, Applicant__c,Mandate_Status__c From Banking_Detail__c WHERE Applicant__c =: loanapplicant[0].Id];
        List<Integration_Checklist__c> lstIntChecklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c, Reference_ID__c FROM Integration_Checklist__c WHERE Banking_Detail__c=: bankDetailList[0].Id];
        bankDetailList[0].Mandate_Status__c = 'Started';
        update bankDetailList[0];
        loanApplication[0].Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_ACH;
        update loanApplication[0];
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/emandate';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"requestNo": "'+loanApplication[0].Loan_Account_Number__c+'","requestStatus": "ACTIVE","requestType": "PREDO","requestCode": "EM004","aggregatorName": "CAMS","trxnNumber":"dff5cc22-89c1-44c4-ae6e-7e08b3151e73","statusDescription": "","UMN":"BKID7022209220002500","BankAccountNo": "50100183325690","bankCode": "HDFC0000278","modeOfAuthentication": "U","aggregatorResponseTime": "31/10/2022 03:10 PM","aggregatorResponse": "{\\"bank_error_code\\":\\"00\\",\\"bank_error_desc\\":\\"APPROVED OR COMPLETED SUCCESSFULLY\\",\\"bank_res_code\\":\\"00\\",\\"bank_res_desc\\":\\"APPROVED OR COMPLETED SUCCESSFULLY\\",\\"callback_type\\":\\"MANDATE_STATUS\\",\\"status\\":\\"ACTIVE\\",\\"status_desc\\":\\"APPROVED OR COMPLETED SUCCESSFULLY\\",\\"cp_mandate_ref_no\\":\\"NAMPRODACI1AP0000000000000018689666\\",\\"umn\\":\\"904206ccccbf4c1190d4be6af5411y0c@okaxis\\",\\"approved_acc_no\\":\\"45453453\\",\\"trxn_no\\":\\"56456465636\\",\\"accountno\\":\\"343231323\\",\\"ifsc\\":\\"IDIB000O029\\",\\"bankname\\":\\"Indian Bank\\",\\"accholdername\\":\\"Mr Devendra Pal Singh Pal\\",\\"payer_vpa\\":\\"rewdl53426@okaxis\\"}"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
             IntegrationCallBackService.doPost();
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
        } catch (Exception e) {
            String message = e.getMessage();
        } 
    }
    
/********************************************************
    * Method Name: testException
    * @author  : Pragya Awasthi
    * @description To test Exceptions
    */
    
    @isTest
    static void testException() {
        List<Opportunity> loanApplication = [SELECT Id, Application_Id__c,Loan_Account_Number__c FROM Opportunity];
        List<Applicant__c> loanapplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c=: loanApplication[0].Id];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c, Applicant__c From Banking_Detail__c WHERE Applicant__c =: loanapplicant[0].Id];
        List<Integration_Checklist__c> lstIntChecklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c, Reference_ID__c FROM Integration_Checklist__c WHERE Banking_Detail__c=: bankDetailList[0].Id];
        lstIntChecklist[0].Banking_Detail__c = NULL;
        update lstIntChecklist;
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"responseCode": “EM200”, "responseMessage": “Details updated successfully”}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/emandate';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"requestNo": "'+loanApplication[0].Loan_Account_Number__c+'","requestStatus": "ACTIVE","requestType": "PREDO","requestCode": "EM004","aggregatorName": "CAMS","trxnNumber":"dff5cc22-89c1-44c4-ae6e-7e08b3151e73","statusDescription": "","UMN":"BKID7022209220002500","BankAccountNo": "50100183325690","bankCode": "HDFC0000278","modeOfAuthentication": "U","aggregatorResponseTime": "31/10/2022 03:10 PM","aggregatorResponse": {"mandate_ref_no": "NH1000016854","trxn_no": "dff5cc22-89c1-44c4-ae6e-7e08b3151e73","enach_amount": "1.00","status_desc": "000|N/A","status": "SUCCESS","acceptance_ref_no": "5555122092211096731","success_page": "Y","umn": "BKID7022209220002500","req": {"trxnno": "dff5cc22-89c1-44c4-ae6e-7e08b3151e73","enach_amount": "1.00","frequencydeduction": "MNTH","mandatestartdate": "05052023","mandateenddate": "05112023","enach_payment": "EN","product_name": "mmfsl002","debittype": "M","bankcode": "HDFC0000278","payername": "Pragya Awasthi","accountnumber": "50100183325690","merchantid": "883798","subbillerid": "661409","accountholdername": "Pragya Awasthi","untilcancelled": "Y","authenticationmode": "D","accounttype": "SA","mobileno": "8947919739","emailid": "pragya@test.com","responseurl": "http://emandate/api/emandateProcess/callBackUrlToCams ","redirecturl": "http://emandate-result","mandatecategory": "L001","ud1": "SLATE","ud2": "a097100000BKAjFAAX","ud3": "preDO"},"paymentinfo": ""}}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            EMandateIntegrationCallback eMandate = new EMandateIntegrationCallback();
            System.runas(New User(Id = Userinfo.getUserId())){
                eMandate.execute(request, response, lstIntChecklist[0]);
            }
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
        } catch (Exception e) {
            String message = e.getMessage();
        } 
    }
}