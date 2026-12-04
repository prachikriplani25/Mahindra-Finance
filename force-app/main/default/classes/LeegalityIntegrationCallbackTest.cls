/**
** @author        
** @date         
** @description   Test class for all leegality callback service integrations
** Modification Log:
*/
@isTest
private class LeegalityIntegrationCallbackTest {

    /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        Insert loanapplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        Insert bankingDetailsList;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterPennyDrop();
        insert intgMaster;
        List<Integration_Master__c> intgMasterLeegality=TestDataFactory.createIntegrationMasterGetLeegalityDoc(1);
        intgMasterLeegality.addAll(TestDataFactory.createIntegrationMasterLeegalityIntegration(1));
        insert intgMasterLeegality;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = loanapplicant[0].Id; 
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id;  
        insert lstChecklist;
    }
    /********************************************************
    * Method Name: testEsignCallback
    * @author  : Snehil Jaiswal
    * @description To test Esign Callback service
    */
    @isTest
    static void testEsignCallback() {
        List<Opportunity> lstOpp = [Select Id from Opportunity Limit 1];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        objDocChecklist.Loan__c = lstOpp[0].Id;
        Insert objDocChecklist;
        List<Integration_Master__c> integMaster = [Select Id , Name From Integration_Master__c where Name =: GlobalConstants.ESIGN_LEEGALITY_INTEGRATION_MASTER];
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistEsign(1,null);
        lstIntChecklist[0].Docket_Id__c = '1234';
        lstIntChecklist[0].Document_Id__c = '1234';
        lstIntChecklist[0].Integration_Master__c = integMaster[0].Id;
        lstIntChecklist[0].Document_Checklist__c = objDocChecklist.Id;
        lstIntChecklist[0].Loan__c = [Select Id from Opportunity limit 1][0].Id;
        lstIntChecklist[0].Is_Latest__c = true;
        insert lstIntChecklist;
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"data": {"documentId": "1234","irn": null,"folderId": null,"requests":[],"files":["JVBERi0xLjQKJfbk/N8KMSAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovVmVyc2lvbiAvMS40Ci9QYWdlcyAyIDAgUgo+PgplbmRvYmoKMyAwIG9iago8PAovQXV0aG9yIChMZWVnYWxpdHkuY29tKQovUHJvZHVjZXIgKExlZWdhbGl0eS5jb20pCi9TdGFtcCMyMFNlcmlhbCMyME51bWJlciMyMDEgKElOLURMMTIzNDU2Nzg5MCkKL0RvY3VtZW50IzIwSWQjMjAxIChIWTMwMUFBMDo"]},"status": 1}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/leegalitycallback';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success","documentStatus": "Completed","content": "Succesfully processed eSign Request with document","documentId" : "1234","docket_id" : "1234"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            LeegalityGetEsignDocIntegrationHandler.deferDML();
            LeegalityGetEsignDocIntegrationHandler leegalityObj = new LeegalityGetEsignDocIntegrationHandler();
            leegalityObj.generateRequest(null);
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            Test.stopTest();
        }
        
    }
    
    /********************************************************
    * Method Name: testEsignCallback
    * @author  : Snehil Jaiswal
    * @description To test Esign Callback service
    */
    @isTest
    static void testEsignCallbackWithoutCallback() {
         List<Opportunity> lstOpp = [Select Id from Opportunity Limit 1]; 
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
         objDocChecklist.Loan__c = lstOpp[0].Id;
        Insert objDocChecklist;
        
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistEsign(1,null);
        lstIntChecklist[0].Docket_Id__c = '1234';
        lstIntChecklist[0].Document_Id__c = '1234';
        lstIntChecklist[0].Document_Checklist__c = objDocChecklist.Id;
        lstIntChecklist[0].Is_Latest__c = true;
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/test';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body","document_id" : "1234","docket_id" : "1234"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        // Call the doPost method
        System.runas(New User(Id = Userinfo.getUserId())){
            IntegrationCallBackService.doPost();
        }
        
        System.assertEquals(400, RestContext.response.statuscode,'status code should be 200');
        
    }
    /********************************************************
    * Method Name: testEsignCallbackFailure1
    * @author  : Snehil Jaiswal
    * @description To test Esign Callback service
    */
    @isTest
    static void testEsignCallbackFailure1() {
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistEsign(1,null);
        lstIntChecklist[0].Docket_Id__c = '1234';
        lstIntChecklist[0].Document_Id__c = '1234';
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/leegalitycallback';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"documentId": "GTYEU", "mac": "","folderId": "","irn": "","documentStatus" : "Completed"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        // Call the doPost method
        System.runas(New User(Id = Userinfo.getUserId())){
         IntegrationCallBackService.doPost();
        }
        
        System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
        
    }
    
    /********************************************************
    * Method Name: testEsignCallbackFailure2
    * @author  : Snehil Jaiswal
    * @description To test Esign Callback service if request don't have document id
    */
    @isTest
    static void testEsignCallbackFailure2() {
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistEsign(1,null);
        lstIntChecklist[0].Docket_Id__c = '1234';
        lstIntChecklist[0].Document_Id__c = '1234';
        lstIntChecklist[0].Loan__c = [Select Id from Opportunity limit 1][0].Id;
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/leegalitycallback';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"mac": "","folderId": "","irn": ""}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            LeeglityIntegrationCallback esign = new LeeglityIntegrationCallback();
            System.runas(New User(Id = Userinfo.getUserId())){
                esign.execute(request, response, lstIntChecklist[0]);
            }
            System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
        } catch (Exception e) {
            String message = e.getMessage();
        }
        
    }
}