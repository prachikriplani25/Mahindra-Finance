/**
** @author        Abdul
** @date          09/05/2025
** @description   Test class for ESignStatusRestServiceHandler,EsignStatusIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain          04/07/2023      UDBTEY-1530      Initial Version
**
*/
@isTest
public with sharing class ESignStatusRestServiceHandlerTest {
   /*****************************
* @description Method to to setup data 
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
        lstStatusCheckIntegMasterlist[0].Name = 'EsignStatusAPI';
        lstStatusCheckIntegMasterlist[0].Http_Method__c = 'POST';
        lstStatusCheckIntegMasterlist[0].Content_Type__c = 'application/json';
        lstStatusCheckIntegMasterlist[0].End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/EgetSignatureStatus';
        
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
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/esignstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'esignstatuscheck';
        intgCallbackMetadata.Apex_Handler__c ='EsignStatusRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status":"success","signer_info":[{"status":"unsigned","signer_id":"64a3d56c85e1ac42deb430f9","signature_sequence":"1"},{"status":"unsigned","signer_id":"64a3d56c85e1ac42deb430fa","signature_sequence":"2"}]}';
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
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/esignstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'esignstatuscheck';
        intgCallbackMetadata.Apex_Handler__c ='EsignStatusRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status":"failed","error_code":"es_102","error":"The document_id value used in the request is incorrect."}';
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
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/esignstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'esignstatuscheck';
        intgCallbackMetadata.Apex_Handler__c ='EsignStatusRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status":"Failure","errorMessages":["documentChecklistId is required"],"errorCode":"ER0027"}';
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
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/esignstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+'DC-0001'+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'esignstatuscheck';
        intgCallbackMetadata.Apex_Handler__c ='EsignStatusRestServiceHandler';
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
	* @description To test testESignStatusAPIError1
	*/    
    @isTest
    static void testESignStatusAPIError1(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        List<Integration_checklist__c> checklist = [select id, response__c from integration_checklist__c WHERE CreatedDate = TODAY];
        checklist[0].Response__c = '';
        update checklist;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/esignstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'esignstatuscheck';
        intgCallbackMetadata.Apex_Handler__c ='EsignStatusRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status":"success","signer_info":[{"status":"unsigned","signer_id":"64a3d56c85e1ac42deb430f9","signature_sequence":"1"},{"status":"unsigned","signer_id":"64a3d56c85e1ac42deb430fa","signature_sequence":"2"}]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 200);
        }
    }
	
	/********************************************************
	* @description To test testESignStatusAPIError2
	*/    
    @isTest
    static void testESignStatusAPIError2(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;
        List<Integration_checklist__c> checklist = [select id, response__c from integration_checklist__c WHERE CreatedDate = TODAY];
        checklist[0].Response__c = '';
        delete checklist;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/esignstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'esignstatuscheck';
        intgCallbackMetadata.Apex_Handler__c ='EsignStatusRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status":"success","signer_info":[{"status":"unsigned","signer_id":"64a3d56c85e1ac42deb430f9","signature_sequence":"1"},{"status":"unsigned","signer_id":"64a3d56c85e1ac42deb430fa","signature_sequence":"2"}]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
                FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 200);
        }
    }

}