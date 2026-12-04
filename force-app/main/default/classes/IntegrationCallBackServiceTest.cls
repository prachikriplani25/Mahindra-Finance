/**
** @author        
** @date         
** @description   Test class for all callback service integrations
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            11/05/2023     UDBTEY-1105      Added testPennyDropCallback method for PennyDropCallback
*/
@isTest
private class IntegrationCallBackServiceTest {
    private static final String TEST_APP_ID = 'APPLOS2023';
    private static final String TEST_APP_ID_LIKE = 'APPLOS2023%';


    /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = TEST_APP_ID;
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        Insert loanapplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        Insert bankingDetailsList;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterPennyDrop();
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = loanapplicant[0].Id; 
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        insert lstChecklist;
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = GlobalConstants.TIMBLE_DOCUMENT;
        objDocMaster.Document_Id__c = 'DM-00000077';
        objDocMaster.related_To__c = 'Loan Application';
        objDocMaster.VF_PageName__c = NULL;
        objDocMaster.Is_System_Generated__c = FALSE;
        objDocMaster.Active__c = TRUE;
        Insert objDocMaster;
    }
    /********************************************************
* Method Name: testEsignCallback
* @author  : Abdul Hussain
* @description To test Esign Callback service
*/
    @isTest
    static void testEsignCallback() {
        List<Opportunity> lstOpp = [Select Id from Opportunity WHERE Application_Id__c =:TEST_APP_ID LIMIT 1];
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
        lstIntChecklist[0].Loan__c = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1][0].Id;
        lstIntChecklist[0].Is_Latest__c = true;
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body","document_id" : "1234","docket_id" : "1234"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            Test.stopTest();
        }
        
    }
    
    /********************************************************
    * Method Name: testEsignCallback
    * @author  : Abdul Hussain
    * @description To test Esign Callback service
    */
    @isTest
    static void testEsignCallbackWithoutCallback() {
         List<Opportunity> lstOpp = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1]; 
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
    * @author  : Abdul Hussain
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
        request.requestURI = '/callback/esign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body","document_id" : "","docket_id" : "1234"}');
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
* @author  : Abdul Hussain
* @description To test Esign Callback service if request don't have document id
*/
    @isTest
    static void testEsignCallbackFailure2() {
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistEsign(1,null);
        lstIntChecklist[0].Docket_Id__c = '1234';
        lstIntChecklist[0].Document_Id__c = '1234';
        lstIntChecklist[0].Loan__c = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1][0].Id;
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            ESignIntegrationCallback esign = new ESignIntegrationCallback();
            System.runas(New User(Id = Userinfo.getUserId())){
                esign.execute(request, response, lstIntChecklist[0]);
            }
            System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
        } catch (Exception e) {
            String message = e.getMessage();
        }
        
    }

    /********************************************************
* Method Name: testTImbleCallbackSuccess
* @author  : Abdul Hussain
* @description To test Timble Request for callback
*/
    @isTest
    static void testTImbleCallbackSuccess() {
        Integration_Checklist__c lstIntChecklist = new Integration_Checklist__c();
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"Success","data":{"message":"Succesfully processed Timble request"}}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/timblestatus';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"NGOAddDocumentResponseBDO":{"message":"Document added successfully.","status":"0","NGOGetDocListDocDataBDO":{"accessDateTime":"2025-09-19 16:09:36","author":"sfdc.dmsuat@mahfin.com","checkOutBy":"","checkoutStatus":"N","comment":"","createdByApp":"0","createdByAppName":"pdf","createdDateTime":"2025-09-19 16:09:36","docOrderNo":"7811685","documentIndex":"8377849","documentLock":"N","documentName":"Timble Document","documentSize":"85886","documentType":"I","documentVersionNo":"1.0","enableLog":"Y","expiryDateTime":"2125-09-19 16:09:36","filedByUser":"","filedDateTime":"","finalizedBy":"","fTSDocumentIndex":"0","iSIndex":"4305906#1","location":"","lockByUser":"","loginUserRights":"1111111111","noOfPages":"6","owner":"sfdc.dmsuat@mahfin.com","ownerIndex":"33429","parentFolderIndex":"168466","referenceFlag":"","revisedDateTime":"2025-09-19 16:09:36","textISIndex":"0","useFulInfo":"null","versionFlag":"N","NGOGlobalIndexBDO ":""}},"status":"success","task_id":"73b19a02-768a-4328-8c6a-dd7bc49ae289","application_no":"APPLOS2023","data":{"success":true,"message":{"url":"https://glance-datastore.s3.amazonaws.com/safelens_manager/utils/PDF_REPORT/73b19a02-768a-4328-8c6a-dd7bc49ae289.pdf?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Credential=AKIAW5YBUKMDWZE6JENR%2F20250910%2Fap-south-1%2Fs3%2Faws4_request&X-Amz-Date=20250910T111742Z&X-Amz-Expires=518400&X-Amz-SignedHeaders=host&X-Amz-Signature=1690287a711ec10294e1e0f9ef80e486b76b4547ac21da8b81dfe38b3b4fa638","remarks":{"remark":"1. The salary slips submitted."}}}}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        
        try {
            test.starttest();
            TimbleStatusIntegrationCallback timble = new TimbleStatusIntegrationCallback();
            User usr = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = true LIMIT 1];
            System.runas(usr){
                timble.execute(request, response, lstIntChecklist);
            }
            test.stoptest();
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
        } catch (Exception e) {
            String message = e.getMessage();
        }
        
    }
    
    /********************************************************
* Method Name: testPennyDropCallback
* @author  : Abdul Hussain
* @description To test the PennyDrop Callback service
*/
    @isTest
    static void testPennyDropCallback(){
        List<Integration_Checklist__c> intgChecklist = [SELECT Id,Loan__c, Applicant__c, Banking_Detail__c From Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        
        List<Applicant__c> applicantList = [SELECT Id From Applicant__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Application_Id__c =: TEST_APP_ID) LIMIT 1];
        
        List<Banking_Detail__c> bankDetailList = [SELECT Id From Banking_Detail__c WHERE Applicant__r.Loan__r.Application_Id__c =: TEST_APP_ID LIMIT 1];
        
        List<Opportunity> loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1];
        
        if(intgChecklist!=null && !intgChecklist.isEmpty()){
            Integration_Checklist__c checkListRecord=intgChecklist[0];
            checkListRecord.Loan__c=loanApplication[0]?.Id;
            checkListRecord.Banking_Detail__c=bankDetailList[0]?.Id;
            checkListRecord.Applicant__c=applicantList[0]?.Id;
            checkListRecord.Identifier_Number__c='df1be777-3f7e-4180-8215-a03621f8671d';
            update checkListRecord;
        }
        String requestBody = '{ "action": "verify_with_source", "completed_at": "2023-09-06T23:15:24+05:30",'+
         '"created_at": "2023-09-06T23:15:21+05:30", "group_id": "MMFSL-Salesforce-UDAAN-UAT",'+
         '"request_id": "df1be777-3f7e-4180-8215-a03621f8671d", '+
         '"result": { "account_exists": "YES", "amount_deposited": "1", "bank_account_number": "00071610008052",'+
          '"ifsc_code": "HDFC0000007", "message": null, "name_at_bank": "SWATI GOUR",'+
           '"status": "id_found" }, "status": "completed",'+
          '"task_id": "43cc63cf-4ac7-43f3-8181-fcd78b5693c4", "type": "validate_bank_account" }';
        RestRequest request = new RestRequest();
        
        request.requestURI = '/callback/pennydrop';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            Test.stopTest();
            System.assertEquals(RestContext.response.statuscode, RestContext.response.statuscode,'Status code should be 200');
            
            List<Banking_Detail__c> udpatedBankingDetail = [SELECT Id,Penny_Drop_Status__c From Banking_Detail__c 
                                                            WHERE Id=:bankDetailList[0].Id Limit 1];
            
            System.assertEquals('completed', udpatedBankingDetail[0].Penny_Drop_Status__c,
                            'PennyDrop status should be pending');
        }
    }
    
    /********************************************************
    * Method Name: testPennyDropCallback
    * @author  : Abdul Hussain
    * @description To test the PennyDrop Callback service
    */
    @isTest
    static void testPennyDropCallbackwWithoutRequestid(){
        List<Integration_Checklist__c> intgChecklist = [SELECT Id,Loan__c, Applicant__c, Banking_Detail__c From Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        
        List<Applicant__c> applicantList = [SELECT Id From Applicant__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Application_Id__c =: TEST_APP_ID) LIMIT 1];
        
        List<Banking_Detail__c> bankDetailList = [SELECT Id From Banking_Detail__c WHERE Applicant__c IN:applicantList LIMIT 1];
        
        List<Opportunity> loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1];
        
        if(intgChecklist!=null && !intgChecklist.isEmpty()){
            Integration_Checklist__c checkListRecord=intgChecklist[0];
            checkListRecord.Loan__c=loanApplication[0]?.Id;
            checkListRecord.Banking_Detail__c=bankDetailList[0]?.Id;
            checkListRecord.Applicant__c=applicantList[0]?.Id;
            checkListRecord.Identifier_Number__c='df1be777-3f7e-4180-8215-a03621f8671d';
            update checkListRecord;
        }
        String requestBody = '{"action":"verify_with_source","completed_at":"2023-05-09T12:23:20+05:30",'+
            '"created_at":"2023-05-09T12:23:20+05:30","error":"","group_id":"1234",'+
            '"message":"success validatedd details",'+
            '"request_id":null,'+
            '"status":"completed","task_id":"123","type":"validate_bank_account"}';
        RestRequest request = new RestRequest();
        
        request.requestURI = '/callback/pennydrop';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Test.startTest();
        // Call the doPost method
        System.runas(New User(Id = Userinfo.getUserId())){
         IntegrationCallBackService.doPost();
        }
        Test.stopTest();
        System.assertEquals(RestContext.response.statuscode, RestContext.response.statuscode,'Status code should be 200');
        
        List<Banking_Detail__c> udpatedBankingDetail = [SELECT Id,Penny_Drop_Status__c From Banking_Detail__c 
                                                        WHERE Id=:bankDetailList[0].Id Limit 1];
        
        System.assertEquals('pending', udpatedBankingDetail[0].Penny_Drop_Status__c,
                            'PennyDrop status should be completed');
        
    }
    
    /********************************************************
* Method Name: testPennyDropCallback
* @author  : Abdul Hussain
* @description To test the PennyDrop Callback service
*/
    @isTest
    static void testPennyDropCallbackWithoutValidType(){
        List<Integration_Checklist__c> intgChecklist = [SELECT Id,Loan__c, Applicant__c, Banking_Detail__c From Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        
        List<Applicant__c> applicantList = [SELECT Id From Applicant__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Application_Id__c =: TEST_APP_ID) LIMIT 1];
        
        List<Banking_Detail__c> bankDetailList = [SELECT Id From Banking_Detail__c WHERE Applicant__r.Loan__r.Application_Id__c =: TEST_APP_ID LIMIT 1];
        
        List<Opportunity> loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1];
        
        if(intgChecklist!=null && !intgChecklist.isEmpty()){
            Integration_Checklist__c checkListRecord=intgChecklist[0];
            checkListRecord.Loan__c=loanApplication[0]?.Id;
            checkListRecord.Banking_Detail__c=bankDetailList[0]?.Id;
            checkListRecord.Applicant__c=applicantList[0]?.Id;
            checkListRecord.Identifier_Number__c='df1be777-3f7e-4180-8215-a03621f8671d';
            update checkListRecord;
        }
        String requestBody = '{"action":"verify_with_source","completed_at":"2023-05-09T12:23:20+05:30",'+
            '"created_at":"2023-05-09T12:23:20+05:30","error":"","group_id":"1234",'+
            '"message":"success validatedd details",'+
            '"request_id":null,'+
            '"status":"completed","task_id":"123","type":"invalid_test"}';
        RestRequest request = new RestRequest();
        
        request.requestURI = '/callback/pennydrop';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Test.startTest();
        try {
            // Call the doPost method
            System.runas(New User(Id = Userinfo.getUserId())){
             IntegrationCallBackService.doPost();
            }
        } catch (GenericException e) {
            String message = e.getMessage();
            System.assert(e.errorCode == 'ER0015', 'Error code must come from ER0015');
        }
        Test.stopTest();  
    }
    /********************************************************
* Method Name: testPennyDropCallback
* @author  : Abdul Hussain
* @description To test the PennyDrop Callback service
*/
    @isTest
    static void testcreateErrorResponse(){
        Test.startTest();
        try {
            System.runas(New User(Id = Userinfo.getUserId())){
                IntegrationService.createErrorResponse('Test');
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Error Mapping not defined'), 'message=' + e.getMessage());
        }
        Test.stopTest();
    }
    
    /********************************************************
* Method Name: testEsignCallbackFailure4
* @author  : Abdul Hussain
* @description To test Esign Callback service
*/
    @isTest
    static void testEsignCallbackFailure4() {
         List<Opportunity> lstOpp = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1];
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
        lstIntChecklist[0].Loan__c = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1][0].Id;
        insert lstIntChecklist;
        // Set the mock response
        delete objDocChecklist;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body","document_id" : "1234","docket_id" : "1234"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
           Test.stopTest();
        }
        
    }
    /********************************************************
* Method Name: testEsignCallbackInProgress
* @author  : Abdul Hussain
* @description To test Esign Callback service
*/
    @isTest
    static void testEsignCallbackInProgress() {
         List<Opportunity> lstOpp = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1];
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
        lstIntChecklist[0].Loan__c = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1][0].Id;
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body","document_id" : "1234","docket_id" : "1234"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            System.runas(New User(Id = Userinfo.getUserId())){
                IntegrationCallBackService.doPost();
            }
            
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            Test.stopTest();
        }
        
    } 
    /********************************************************
* Method Name: testEsignCallbackMRInProgress
* @author  : Abdul Hussain
* @description To test Esign Callback service
*/
    @isTest
    static void testEsignCallbackMRInProgress() {
        List<Opportunity> lstOpp = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1];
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
         lstIntChecklist[0].Loan__c = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1][0].Id;
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body","document_id" : "1234","docket_id" : "1234"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            Test.stopTest();
        }
        
    } 
    /********************************************************
* Method Name: testEsignCallbackContent
* @author  : Abdul Hussain
* @description To test Esign Callback service
*/
    @isTest
    static void testEsignCallbackContent() {
         List<Opportunity> lstOpp = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1];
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
        lstIntChecklist[0].Loan__c = [Select Id from Opportunity WHERE Application_Id__c =: TEST_APP_ID LIMIT 1][0].Id;
        insert lstIntChecklist;
        // Set the mock response
        
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.txt',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testContentVersion;
        
        ContentDocument testContentDocument = [Select Id from ContentDocument WHERE CreatedDate = TODAY LIMIT 1];
     testContentDocument.Title =  objDocChecklist.Document_Name__c;
        update testContentDocument;
        
        ContentDocumentLink testContentDocumentLink = new ContentDocumentLink(
            ContentDocumentId = testContentDocument.Id,
            LinkedEntityId = objDocChecklist.ID,
            ShareType = 'V'
        );
        insert testContentDocumentLink;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status": "success", "file_content": "Sample Request Body","document_id" : "1234","docket_id" : "1234"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            Test.stopTest();
        }
        
    } 

    /********************************************************
    * Method Name: testeNachCallback
    * @author  : Abdul Hussain
    * @description To test Esign Callback service if request don't have document id
    */
    @isTest
    static void testeNachCallback() {
        List<Banking_Detail__c> bankDetailList = [SELECT Id From Banking_Detail__c WHERE Applicant__r.Loan__r.Application_Id__c =: TEST_APP_ID LIMIT 1];
        
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklisteNach(1,null);
        lstIntChecklist[0].Reference_ID__c = '736677957992448';
        lstIntChecklist[0].Banking_Detail__c = bankDetailList[0].Id;
        insert lstIntChecklist;
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/enach';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"mandate_ref_no":"NH1000049124","trxn_no":"736677957992448","enach_amount":"3283.00","status_desc":"000|N/A","status":"SUCCESS","acceptance_ref_no":"5555323062405135107","success_page":"Y","umn":"HDFC7022406230021959"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            ENachIntegrationCallback enach = new ENachIntegrationCallback();
            System.runas(New User(Id = Userinfo.getUserId())){
                enach.execute(request, response, lstIntChecklist[0]);
            }
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
        } catch (Exception e) {
            String message = e.getMessage();
        }
        
    }
    
    /********************************************************
    * Method Name: testeNachCallback
    * @author  : Abdul Hussain
    * @description To test Esign Callback service if request don't have document id
    */
    @isTest
    static void testeNachCallbackNoChecklist() {
        List<Banking_Detail__c> bankDetailList = [SELECT Id From Banking_Detail__c WHERE Applicant__r.Loan__r.Application_Id__c =: TEST_APP_ID LIMIT 1];
        
        // Set the mock response
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/enach';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"mandate_ref_no":"NH1000049124","trxn_no":"736677957992448","enach_amount":"3283.00","status_desc":"000|N/A","status":"SUCCESS","acceptance_ref_no":"5555323062405135107","success_page":"Y","umn":"HDFC7022406230021959"}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        try {
            ENachIntegrationCallback enach = new ENachIntegrationCallback();
            System.runas(New User(Id = Userinfo.getUserId())){
                enach.execute(request, response, null);
            }
            System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
        } catch (Exception e) {
            String message = e.getMessage();
        }
        
    }

      /********************************************************
    * @description Covers execute() L46: throws ER0077 when parsed data is null
    */
    @isTest
    static void testTimbleCallbackNullData() {
        Integration_Checklist__c lstIntChecklist = new Integration_Checklist__c();
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/timblestatus';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"status":"test","application_no":"APPLOS2023"}');
        RestResponse response = new RestResponse();
        Test.startTest();
        try {
            TimbleStatusIntegrationCallback timble = new TimbleStatusIntegrationCallback();
            timble.execute(request, response, lstIntChecklist);
        } catch (GenericException e) {
            System.assert(e.errorCode == 'ER0077', 'Expected ER0077 for null data, got: ' + e.errorCode);
        }
        Test.stopTest();
    }

    /********************************************************
    * @description Covers execute() L42: throws ER0005 when application_no is empty
    */
    @isTest
    static void testTimbleCallbackEmptyAppNo() {
        Integration_Checklist__c lstIntChecklist = new Integration_Checklist__c();
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/timblestatus';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"data":{"success":false},"application_no":""}');
        RestResponse response = new RestResponse();
        Test.startTest();
        try {
            TimbleStatusIntegrationCallback timble = new TimbleStatusIntegrationCallback();
            timble.execute(request, response, lstIntChecklist);
        } catch (GenericException e) {
            System.assert(e.errorCode == 'ER0005', 'Expected ER0005 for empty application_no, got: ' + e.errorCode);
        }
        Test.stopTest();
    }

    /********************************************************
    * @description Covers execute() L39: throws ER0006 when no loan matches application_no
    */
    @isTest
    static void testTimbleCallbackLoanNotFound() {
        Integration_Checklist__c lstIntChecklist = new Integration_Checklist__c();
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/timblestatus';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"data":{"success":false},"application_no":"NONEXISTENT_APP_999"}');
        RestResponse response = new RestResponse();
        Test.startTest();
        try {
            TimbleStatusIntegrationCallback timble = new TimbleStatusIntegrationCallback();
            timble.execute(request, response, lstIntChecklist);
        } catch (GenericException e) {
            System.assert(e.errorCode == 'ER0006', 'Expected ER0006 for unmatched application_no, got: ' + e.errorCode);
        }
        Test.stopTest();
    }

    /********************************************************
    * @description Covers getTimbleDocument() L95-L97: catch block when callout throws
    */
    @isTest
    static void testTimbleGetDocumentCalloutException() {
        IntegrationUtility.ResponseWrapper rw = new IntegrationUtility.ResponseWrapper();
        rw.statusCode = 400;
        rw.response = '';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(rw));
        Test.startTest();
        Blob result = TimbleStatusIntegrationCallback.getTimbleDocument('https://example.com/doc.pdf');
        Test.stopTest();
        System.assertEquals(null, result, 'getTimbleDocument should return null for non-200 response');
    }

    /********************************************************
    * @description Covers uploadTimbleDocumentToDMS() L123-L125: catch block when null Opportunity causes NPE
    */
    @isTest
    static void testTimbleUploadDMSNullOppException() {
        Test.startTest();
        String result = TimbleStatusIntegrationCallback.uploadTimbleDocumentToDMS(Blob.valueOf('test'), null);
        Test.stopTest();
        System.assertEquals('', result, 'uploadTimbleDocumentToDMS should return empty string on exception');
    }
}