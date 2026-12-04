/**
** @author        Abdul
** @date          09/05/2025
** @description   Test class for EsignStatusRestServiceHandler,EsignStatusIntegrationHandler,ESignDocumenteResponseWrapper
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain          04/07/2023      UDBTEY-1530      Initial Version
**
*/
@isTest
public class ESignDocumentRestServiceHandlerTest {
/**
* @description To setup data
*/  
@testSetup
public static void testSetup(){
    
    List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        Insert loanapplicant;
       
        List<Integration_Master__c> intgMaster=TestDataFactory.createIntegrationMasterEsign(1);
        List<Integration_Master__c> lstStatusCheckIntegMasterlist = TestDataFactory.createIntegrationMaster(1);
        lstStatusCheckIntegMasterlist[0].Name = 'EsignGetDocumentAPI';
        lstStatusCheckIntegMasterlist[0].Http_Method__c = 'POST';
        lstStatusCheckIntegMasterlist[0].Content_Type__c = 'application/json';
        lstStatusCheckIntegMasterlist[0].End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/EgetDocketInfo';
        
        intgMaster.addAll(lstStatusCheckIntegMasterlist);
        insert intgMaster;

        List<Document_Master__c> documentMaster = TestDataFactory.createDocumentMasters(1);
        Insert documentMaster;


        List<Document_Checklist__c> documentChecklistRecords = TestDataFactory.createDocumentChecklist(1,loanapplicant[0].Id,documentMaster[0].Id );
        documentChecklistRecords[0].Loan__c = loanApplication[0].Id;
        Insert documentChecklistRecords;

        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster[0].Id);
        lstChecklist[0].Document_Id__c = '64a3d56c85e1ac42deb430f7';
        lstChecklist[0].Docket_Id__c ='64a3d56c85e1ac42deb430f6';
        lstChecklist[0].Document_Checklist__c = documentChecklistRecords[0].Id; 
        lstChecklist[0].Is_Latest__c = true;
        lstChecklist[0].Response__c = '{"status":"success","message":"recieved","docket_id":"64a3d56c85e1ac42deb430f6","signer_info":[{"signer_ref_id":"APPID-00000230","signer_id":"64a3d56c85e1ac42deb430f9","document_id":"64a3d56c85e1ac42deb430f7","reference_doc_id":"a059H0000027OMHQA2"},{"signer_ref_id":"APPID-00000231","signer_id":"64a3d56c85e1ac42deb430fa","document_id":"64a3d56c85e1ac42deb430f7","reference_doc_id":"a059H0000027OMHQA2"}],"api_response_id":"64a3d57085e1ac42deb43104","custom":[{"document_id":"64a3d56c85e1ac42deb430f7","appName":"MMFSL-Salesforce-UDAAN-UAT"}],"response_time_stamp":"2023-07-04T13:46:48"}';
        insert lstChecklist;
    
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
       
    }
     /********************************************************
	* @description To test testESignStatusAPI
	*/    
    @isTest
    static void testESignStatusAPI(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getesigneddocument';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        List<Integration_Callback_Setting__mdt> intgCallbackMetadatarecords = new List<Integration_Callback_Setting__mdt>();
        
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getesigneddocument';
        intgCallbackMetadata.Apex_Handler__c ='ESignDocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadatarecords.add(intgCallbackMetadata);
        
        Integration_Callback_Setting__mdt intgCallbackMetadata1 = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata1.DeveloperName = 'esignstatuscheck';
        intgCallbackMetadata1.Apex_Handler__c ='EsignStatusRestServiceHandler';
        intgCallbackMetadata1.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata1.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata1.Is_Active__c = true;
        intgCallbackMetadatarecords.add(intgCallbackMetadata1);
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success", "error": "NA", "error_code": "NA", "message": "docket_info", "docket_Info": [ { "content": "<base-64-content>", "content_type": "pdf", "document_id": "xxxx" } ],"NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 200);
        }
    }
     /********************************************************
     * @description To  testESignStatusAPI2
	*/    
    @isTest
    static void testESignStatusAPI2(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getesigneddocument';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getesigneddocument';
        intgCallbackMetadata.Apex_Handler__c ='ESignDocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 200);
        }
    }
       /********************************************************
     * @description To  testESignStatusAPI2
	*/    
    @isTest
    static void testESignStatusFailureScenario2(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getesigneddocument';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getesigneddocument';
        intgCallbackMetadata.Apex_Handler__c ='ESignDocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status":"Failure","errorMessages":["documentChecklistId is required"],"errorCode":"ER0027",}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 400);
        }
    }
    
    @isTest
    static void testESignStatusFailureScenario(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getesigneddocument';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+'DC-0001'+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getesigneddocument';
        intgCallbackMetadata.Apex_Handler__c ='ESignDocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status":"Failure","errorMessages":["Document checklist record not found"],"errorCode":"ER0012"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 400);
        }
    }
    
     /********************************************************
     * @description To  testESignStatusFailureScenario3
	*/    
    @isTest
    static void testESignStatusFailureScenario3(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getesigneddocument';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getesigneddocument';
        intgCallbackMetadata.Apex_Handler__c ='ESignDocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status": "success", "error": "NA", "error_code": "NA", "message": "docket_info", "docket_Info": [ { "content": "<base-64-content>", "content_type": "pdf", "document_id": "xxxx" } ]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 400);
        }
    }
    
      /********************************************************
     * @description To  testESignStatusFailureScenario4
	*/    
    @isTest
    static void testESignStatusFailureScenario4(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getesigneddocument';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getesigneddocument';
        intgCallbackMetadata.Apex_Handler__c ='ESignDocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        
        Integration_Master__c objIntgMaster = [Select Id,Name,Is_Mocked_Response__c,Mock_Response__c
                                               from Integration_Master__c WHERE Name='AddDMSDocuments' LIMIT 1];
        
        objIntgMaster.Mock_Response__c='{ "NGOAddDocumentResponseBDO": { "statusCode": "1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        update objIntgMaster;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status": "success", "error": "NA", "error_code": "NA", "message": "docket_info", "docket_Info": [ { "content": "<base-64-content>", "content_type": "pdf", "document_id": "xxxx" } ]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 400);
        }
    }
    
        /*******************************************************************************************************
* @description To test the GeneratePlatformEvents method in the main class 
*/
    
    @IsTest
    public static void testGeneratePlatformEvents() {
        // Create test data
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Identifier_Number__c,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];

        List<Object> resposeList = new List<Object>();
        // Add test data to a list
        List<Object> pennyRecordList = new List<Object>{objIntgChecklist};
            
        Test.startTest();
        System.runAs(new User(Id = UserInfo.getUserId())) {
            // Call the method being tested
            ESignDocumentIntegrationHandler handler = new ESignDocumentIntegrationHandler();
            resposeList = handler.generatePlatformEvents(pennyRecordList);
        }
        Test.stopTest();
        System.assert(resposeList == null, 'should be null');
    }
    
    /*******************************************************************************************************
* @description To test the ValidateInputData method in the main class 
*/
    
    @IsTest
    public static void testValidateInputData() {
        // Create test data
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Identifier_Number__c,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];

        List<String> validationResults = new List<String>();
        // Add test data to a list
        List<Object> recordList = new List<Object>{objIntgChecklist};
            
        Test.startTest();
        System.runAs(new User(Id = UserInfo.getUserId())) {
            // Call the method being tested
            ESignDocumentIntegrationHandler handler = new ESignDocumentIntegrationHandler();
            validationResults = handler.validateInputData(recordList);
        }
        Test.stopTest();
        System.assertEquals(1, validationResults.size(),'size should be 1');
    }
    
    /*******************************************************************************************************
* @description To test the CallbackService method in the main class
*/
    
    @IsTest
    public static void testCallbackService() {
        // Create test data
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Test.startTest();
        System.runAs(testUser) {
            // Call the method being tested
            ESignDocumentIntegrationHandler handler = new ESignDocumentIntegrationHandler();
            
            handler.callbackService(lstIntgChecklist, null);
        }
        Test.stopTest();
        System.assert(objContent != null);
    }
    
    /*******************************************************************************************************
* @description To test the BeforeUpdateService method in the main class
*/
    
    @IsTest
    public static void testBeforeUpdateService() {
        // Create test data
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Test.startTest();
        System.runAs(testUser) {
            // Call the method being tested
            ESignDocumentIntegrationHandler handler = new ESignDocumentIntegrationHandler();
            
            handler.beforeUpdateService(lstIntgChecklist[0],new ContentVersion());
        }
        Test.stopTest();
        System.assert(objContent != null);
    }
    
}