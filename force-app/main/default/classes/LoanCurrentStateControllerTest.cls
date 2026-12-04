/**
* @testclass LoanCurrentStateControllerTest
* @description The handler class to test LoanCurrentStateController
* @date [30/06/2025]
* @author Sayalee Kulkarni
*/
@isTest
private class LoanCurrentStateControllerTest {
    /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Loan_Account_Number__c = 'LOAN00001';
        loanApplication[0].StageName = GlobalConstants.SANCTION_STAGE;
        loanApplication[0].Sub_Stage__c = GlobalConstants.OPP_SUB_STAGE_DEVIATION;
        insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        insert loanapplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        insert bankingDetailsList;
 
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, null);
        lstChecklist[0].Applicant__c = loanapplicant[0].Id; 
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        lstChecklist[0].Loan__c = loanApplication[0].Id;
        insert lstChecklist;
        
        // Create Approval__c record
        Approval__c approval = new Approval__c(
            Loan__c = loanApplication[0].Id,
            Approval_Status__c = 'Approved',
            Type__c = 'Sanction',
            Stage__c = 'Sanction',
            Sub_Stage__c = 'Deviation',
            Approver__c = UserInfo.getUserId()
        );
        insert approval;
    }
    /********************************************************
    * Method Name: testCallbackSuccess
    * @description To test getloancurrentstate custom API when Application Id present in Sandbox
	*/
    
    @isTest
    static void testCallbackSuccess() {
        List<Opportunity> loanApplication = [SELECT Id, StageName, Sub_Stage__c, Application_Id__c,Loan_Account_Number__c FROM Opportunity ];
        List<Applicant__c> loanapplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c=: loanApplication[0].Id];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c, Applicant__c From Banking_Detail__c WHERE Applicant__c =: loanapplicant[0].Id];
        List<Integration_Checklist__c> lstIntChecklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c, Reference_ID__c FROM Integration_Checklist__c WHERE Banking_Detail__c=: bankDetailList[0].Id];
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"Success","data":{"request":{"applicationId":"AU30122024NEWTEST80","action":"getloancurrentstate"},"message":"Loan Application Current State fetched Successfully","apiResponse":{"subStage":"Deviation","stage":"Sanction","currentState":"Application is in Underwriter approval and pending with Yogesh Aidasani"}}}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getloancurrentstate';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"applicationId": "'+loanApplication[0].Application_Id__c+'"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            Test.startTest();
            LoanCurrentStateController eMandate = new LoanCurrentStateController();
            LoanCurrentStateController.execute(request, response, lstIntChecklist[0]);
            Test.stopTest();
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            System.assert(RestContext.response.responseBody.toString().contains('getloancurrentstate'));
        } catch (Exception e) {
            String message = e.getMessage();
        } 
    }
    
	/********************************************************
    * Method Name: testCallbackFailureWithBlankAppId
    * @description To test getloancurrentstate custom API when Application Id is Blank
	*/
    
    @isTest
    static void testCallbackFailureWithBlankAppId() {
       
        List<Opportunity> loanApplication = [SELECT Id, StageName, Sub_Stage__c, Application_Id__c,Loan_Account_Number__c FROM Opportunity ];
        List<Applicant__c> loanapplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c=: loanApplication[0].Id];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c, Applicant__c From Banking_Detail__c WHERE Applicant__c =: loanapplicant[0].Id];
        List<Integration_Checklist__c> lstIntChecklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c, Reference_ID__c FROM Integration_Checklist__c WHERE Banking_Detail__c=: bankDetailList[0].Id];
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"status":"Failure","data":{"request":{"applicationId":"","action":"getloancurrentstate"},"message":"Please enter Valid Loan Application Id"}}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getloancurrentstate';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"applicationId": ""}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            Test.startTest();
            LoanCurrentStateController eMandate = new LoanCurrentStateController();
            LoanCurrentStateController.execute(request, response, lstIntChecklist[0]);
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
            System.assert(RestContext.response.responseBody.toString().contains('getloancurrentstate'));
        } catch (Exception e) {
            String message = e.getMessage();
        } 
        
    }
    
	/********************************************************
    * Method Name: testCallbackWrongApplicationId
    * @description To test getloancurrentstate custom API when Application Id not present in Sandbox
	*/
    
    @isTest
    static void testCallbackWrongApplicationId() {
        List<Opportunity> loanApplication = [SELECT Id, StageName, Sub_Stage__c, Application_Id__c,Loan_Account_Number__c FROM Opportunity ];
        List<Applicant__c> loanapplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c=: loanApplication[0].Id];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c, Applicant__c From Banking_Detail__c WHERE Applicant__c =: loanapplicant[0].Id];
        List<Integration_Checklist__c> lstIntChecklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c, Reference_ID__c FROM Integration_Checklist__c WHERE Banking_Detail__c=: bankDetailList[0].Id];
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"status":"Failure","data":{"request":{"applicationId":"AU30122024NEWTEST8012","action":"getloancurrentstate"},"message":"Loan Application is not available."}}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getloancurrentstate';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"applicationId": "MF323"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            Test.startTest();
            LoanCurrentStateController eMandate = new LoanCurrentStateController();
            LoanCurrentStateController.execute(request, response, lstIntChecklist[0]);
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
            System.assert(RestContext.response.responseBody.toString().contains('getloancurrentstate'));
        } catch (Exception e) {
            String message = e.getMessage();
        } 
    }
    

}