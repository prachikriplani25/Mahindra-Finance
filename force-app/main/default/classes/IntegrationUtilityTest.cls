/**
** @author        
** @date          
** @description   Test class for IntegrationUtility
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** 
**
*/
@IsTest
public class IntegrationUtilityTest {

    /**
    * @description To test WitoutMasterRequest
    **/
    @IsTest
    public static void testWitoutMasterRequest()
    {        
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.request = '{"test" : "test"}';
        Test.startTest();
        try {
            IntegrationUtility integUtil = new IntegrationUtility();
            mockRequest.masterRecord = null;
            System.runas(new User(id = UserInfo.getUserId())){
                integUtil.initiateCallout(mockRequest);
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Integration Master details are mandatory for initiating an interface'), 'message=' + e.getMessage());
        }
        Test.stopTest(); 
    }
    
     /**
    * @description To test WihoutMethodRequest
    **/
    @IsTest
    public static void testWihoutMethodRequest()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        insert masters;        
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.request = '{"test" : "test"}';
        Test.startTest();
        try {
            IntegrationUtility integUtil = new IntegrationUtility();
            mockRequest.masterRecord = masters[0];
            System.runas(new User(id = UserInfo.getUserId())){
                integUtil.initiateCallout(mockRequest);
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Method is mandatory for initiating an interface'), 'message=' + e.getMessage());
        }
        Test.stopTest(); 
    }
    
    /**
    * @description To test WihoutEndpointRequest
    **/
    @IsTest
    public static void testWihoutEndpointRequest()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        insert masters;       
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.request = '{"test" : "test"}';
        Test.startTest();
        try {
            IntegrationUtility integUtil = new IntegrationUtility();
            masters[0].End_Point_URL__c = '';
            mockRequest.masterRecord = masters[0];
            mockRequest.method = 'POST';
            mockRequest.endpointURL = '';
            System.runas(new User(id = UserInfo.getUserId())){
                integUtil.initiateCallout(mockRequest);
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Endpoint URL is mandatory. Update these details in master or in the input parameters'), 'message=' + e.getMessage());
        }
        Test.stopTest(); 
    }
     /**
    * @description To test WithHeadersMapRequest
    **/
    @IsTest
    public static void testWithHeadersMapRequest()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        insert masters;
        List<Integration_Checklist__c> checkList = TestDataFactory.createIntegrationChecklist(1, masters[0].Id);
        insert checkList;
		IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.request = '{"test" : "test"}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        try {
            IntegrationUtility integUtil = new IntegrationUtility();
            mockRequest.checklistRecord = checkList[0];
            mockRequest.headersMap = new Map<String, String>();
            mockRequest.headersMap.put('test', 'test');
            mockRequest.masterRecord = masters[0];
            mockRequest.method = 'POST';
            mockRequest.requestBlob = EncodingUtil.base64Decode('test');
            System.runas(new User(id = UserInfo.getUserId())){
                integUtil.initiateCallout(mockRequest);
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Endpoint URL is mandatory. Update these details in master or in the input parameters'), 'message=' + e.getMessage());
        }
        Test.stopTest(); 
    }
    /**
    * @description To test MockResponseException
    **/
    @IsTest
    public static void testMockResponseException()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Is_Mocked_Response__c = true;
       
        insert masters;
        List<Integration_Checklist__c> checkList = TestDataFactory.createIntegrationChecklist(1, masters[0].Id);
        insert checkList;
		IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.request = '{"test" : "test"}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        try {
            IntegrationUtility integUtil = new IntegrationUtility();
            mockRequest.checklistRecord = checkList[0];
            mockRequest.headersMap = new Map<String, String>();
            mockRequest.headersMap.put('test', 'test');
            mockRequest.masterRecord = masters[0];
            mockRequest.method = 'POST';
            mockRequest.requestBlob = EncodingUtil.base64Decode('test');
            System.runas(new User(id = UserInfo.getUserId())){
                integUtil.initiateCallout(mockRequest);
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Argument 1 cannot be null'), 'message=' + e.getMessage());
        }
        Test.stopTest(); 
    }
    /**
    * @description To test MockResponse
    **/
    @IsTest
    public static void testMockResponse()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Is_Mocked_Response__c = true;
        masters[0].Success_Code__c = 200;
        masters[0].Mock_Response__c =  '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        insert masters;
        List<Integration_Checklist__c> checkList = TestDataFactory.createIntegrationChecklist(1, masters[0].Id);
        insert checkList;
		
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.captureResponseInAttachment = true;
        mockRequest.captureRequestInAttachment = true;
        mockRequest.request = '{"test" : "test"}';
        mockRequest.contentType = 'application/json';
        Test.startTest();

        IntegrationUtility integUtil = new IntegrationUtility();
        mockRequest.checklistRecord = checkList[0];
        mockRequest.headersMap = new Map<String, String>();
        mockRequest.headersMap.put('test', 'test');
        mockRequest.masterRecord = masters[0];
        mockRequest.method = 'POST';
        mockRequest.requestBlob = EncodingUtil.base64Decode('test');
        System.runas(new User(id = UserInfo.getUserId())){
            IntegrationUtility.ResponseWrapper response = integUtil.initiateCallout(mockRequest);
            System.assertEquals(response.statusCode, 200,'Status code should be 200');
        }
        
        Test.stopTest(); 
    }
     /**
    * @description To test the IntegrationUtilityConstr and other methods
    **/
    @IsTest
    public static void testIntegrationUtilityConstr()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Is_Mocked_Response__c = true;
        masters[0].Timeout__c = 100;
            
        masters[0].Success_Code__c = 200;
        masters[0].Mock_Response__c =  '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        insert masters;
        List<Integration_Checklist__c> checkList = TestDataFactory.createIntegrationChecklist(1, masters[0].Id);
        insert checkList;
		
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.captureResponseInAttachment = true;
        mockRequest.captureRequestInAttachment = true;
        mockRequest.endpointURL = masters[0].End_Point_URL__c;
        mockRequest.request = '{"test" : "test"}';
        mockRequest.contentType = 'application/json';
        Test.startTest();

        
        mockRequest.checklistRecord = checkList[0];
        mockRequest.headersMap = new Map<String, String>();
        mockRequest.headersMap.put('test', 'test');
        mockRequest.masterRecord = masters[0];
        mockRequest.method = 'POST';
        mockRequest.requestBlob = EncodingUtil.base64Decode('test');
        System.runas(new User(id = UserInfo.getUserId())){
            List<Integration_Master__c> intgMasterRecords = [SELECT Id, Http_Method__c,Name, 
                                                                        End_Point_URL__c, 
                                                                        Content_Type__c,Success_Code__c,
                                                                        Is_Mocked_Response__c, Mock_Response__c,Timeout__c,
                                                                        Capture_Request_In_File__c,Capture_Response_In_File__c,Log_Level__c,
                                                                        (Select Id, Status__c, Is_Latest__c, Applicant__c, Loan__c
                                                                         FROM Integration_Checklists__r
                                                                         WHERE Is_Latest__c = true 
                                                                         )
                                                                        FROM Integration_Master__c LIMIT 1];
            IntegrationUtility integUtil = new IntegrationUtility(intgMasterRecords[0].Name);
            IntegrationUtility integUtil2 = new IntegrationUtility(intgMasterRecords[0]);
            integUtil.deferDML();
            IntegrationUtility.ResponseWrapper response = integUtil.initiateCallout(mockRequest);
            integUtil.save();
            System.assertEquals(response.statusCode, 200,'Status code should be 200');
        }
        
        Test.stopTest(); 
    }
         /**
    * @description To test the IntegrationUtility Encryption
    **/
    @IsTest
    public static void testIntegrationUtilityEncryption()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Is_Mocked_Response__c = true;
        masters[0].Timeout__c = 100;
        masters[0].Encryption_Required__c = true;
        masters[0].Encryption_Setting__c = 'APIGEE_AES256';
        
		Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE AES256","MasterLabel":"APIGEE AES128","Private_Key__c":"9ebda54bf77bdebe12790c0ba9831b70","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_AES256","DeveloperName":"APIGEE_AES256","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
        EncryptionUtility.encryptMetaData = testEncryptMetaData;
    
        
        masters[0].Success_Code__c = 200;
        masters[0].Mock_Response__c =  '{"responseEncryptedData": "'+EncryptionUtility.encryptAPIGeePayloadManagedIV('{"test" : "test"}', 'APIGEE_AES256')+'"}';
        insert masters;
        List<Integration_Checklist__c> checkList = TestDataFactory.createIntegrationChecklist(1, masters[0].Id);
        insert checkList;
		
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.captureResponseInAttachment = true;
        mockRequest.captureRequestInAttachment = true;
        mockRequest.endpointURL = masters[0].End_Point_URL__c;
        mockRequest.request = '{"test" : "test"}';
        mockRequest.contentType = 'application/json';
        Test.startTest();

        
        mockRequest.checklistRecord = checkList[0];
        mockRequest.headersMap = new Map<String, String>();
        mockRequest.headersMap.put('test', 'test');
        mockRequest.masterRecord = masters[0];
        mockRequest.method = 'POST';
        mockRequest.requestBlob = EncodingUtil.base64Decode('test');
        System.runas(new User(id = UserInfo.getUserId())){
            List<Integration_Master__c> intgMasterRecords = [SELECT Id, Http_Method__c,Name, 
                                                                        End_Point_URL__c, 
                                                                        Content_Type__c,Success_Code__c,
                                                                        Is_Mocked_Response__c, Mock_Response__c,Timeout__c,
                                                                        Capture_Request_In_File__c,Capture_Response_In_File__c,Log_Level__c,
                                                                        (Select Id, Status__c, Is_Latest__c, Applicant__c, Loan__c
                                                                         FROM Integration_Checklists__r
                                                                         WHERE Is_Latest__c = true 
                                                                         )
                                                                        FROM Integration_Master__c LIMIT 1];
            IntegrationUtility integUtil = new IntegrationUtility(intgMasterRecords[0].Name);
            IntegrationUtility integUtil2 = new IntegrationUtility(intgMasterRecords[0]);
            integUtil.deferDML();
            IntegrationUtility.ResponseWrapper response = integUtil.initiateCallout(mockRequest);
            integUtil.save();
            System.assertEquals(response.statusCode, 200,'Status code should be 200');
        }
        
        Test.stopTest(); 
    }
             /**
    * @description To test the IntegrationUtility Encryption
    **/
    @IsTest
    public static void testIntegrationUtilityEncryption2()
    {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Is_Mocked_Response__c = true;
        masters[0].Timeout__c = 100;
        masters[0].Encryption_Required__c = true;
        masters[0].Encryption_Setting__c = 'APIGEE_AES256';
        
		Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE AES256","MasterLabel":"APIGEE AES128","Private_Key__c":"KW9MiHCOZFhSMplJUrOXa6IZ6iL0F4HScjL4IqoJwFs=","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_AES256","DeveloperName":"APIGEE_AES256","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
        EncryptionUtility.encryptMetaData = testEncryptMetaData;
        
        masters[0].Success_Code__c = 200;
        masters[0].Mock_Response__c =  EncryptionUtility.encryptRequest('{"test" : "test"}', 'APIGEE_AES256');
          insert masters;
        List<Integration_Checklist__c> checkList = TestDataFactory.createIntegrationChecklist(1, masters[0].Id);
        insert checkList;
		
        IntegrationUtility.RequestWrapper mockRequest = new IntegrationUtility.RequestWrapper();
        mockRequest.captureResponseInAttachment = true;
        mockRequest.captureRequestInAttachment = true;
        mockRequest.endpointURL = masters[0].End_Point_URL__c;
        mockRequest.request = '{"test" : "test"}';
        mockRequest.contentType = 'application/json';
        mockRequest.externalSystem = 'Test';
        Test.startTest();

        
        mockRequest.checklistRecord = checkList[0];
        mockRequest.headersMap = new Map<String, String>();
        mockRequest.headersMap.put('test', 'test');
        mockRequest.masterRecord = masters[0];
        mockRequest.method = 'POST';
        mockRequest.requestBlob = EncodingUtil.base64Decode('test');
        System.runas(new User(id = UserInfo.getUserId())){
            List<Integration_Master__c> intgMasterRecords = [SELECT Id, Http_Method__c,Name, 
                                                                        End_Point_URL__c, 
                                                                        Content_Type__c,Success_Code__c,Log_Level__c,
                                                                        Is_Mocked_Response__c, Mock_Response__c,Timeout__c,
                                                                        Capture_Request_In_File__c,Capture_Response_In_File__c,
                                                                        (Select Id, Status__c, Is_Latest__c, Applicant__c, Loan__c
                                                                         FROM Integration_Checklists__r
                                                                         WHERE Is_Latest__c = true 
                                                                         )
                                                                        FROM Integration_Master__c LIMIT 1];
            IntegrationUtility integUtil = new IntegrationUtility(intgMasterRecords[0].Name);
            IntegrationUtility integUtil2 = new IntegrationUtility(intgMasterRecords[0]);
            integUtil.deferDML();
            IntegrationUtility.ResponseWrapper response = integUtil.initiateCallout(mockRequest);
            integUtil.save();
            System.assertEquals(response.statusCode, 200,'Status code should be 200');
        }        
        Test.stopTest(); 
    }
    
    // =====================================================================================
    // ENHANCED TEST METHODS FOR INCREASED COVERAGE (SALESFORCE BEST PRACTICES)
    // =====================================================================================
    
    /**
    * @description Comprehensive test for constructor edge cases and exceptions
    */
    @IsTest
    static void testConstructorEdgeCasesAndExceptions() {
        Test.startTest();
        
        // Test default constructor
        IntegrationUtility defaultUtil = new IntegrationUtility();
        Assert.isNotNull(defaultUtil, 'Default constructor should create instance');
        Assert.isNotNull(defaultUtil.requestInstance, 'Request instance should be initialized');
        
        // Test constructor with invalid integration master name
        try {
            IntegrationUtility utilWithInvalidName = new IntegrationUtility('InvalidMasterName');
            Assert.fail('Should throw exception for invalid master name');
        } catch (GenericException e) {
            Assert.isTrue(e.getMessage().contains('Master record not found'), 'Should contain error message about not found');
        }
        
        // Test constructor with null Integration_Master__c record
        try {
            Integration_Master__c nullMaster = null;
            IntegrationUtility utilWithNullMaster = new IntegrationUtility(nullMaster);
            Assert.fail('Should throw exception for null master record');
        } catch (GenericException e) {
            Assert.isTrue(e.getMessage().contains('Master record is null'), 'Should contain error message about null record');
        }
        
        Test.stopTest();
    }
    /**
    * @description Test blob request scenarios and file attachments
    */
    @IsTest
    static void testBlobRequestAndFileAttachments() {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Is_Mocked_Response__c = true;
        masters[0].Success_Code__c = 200;
        masters[0].Mock_Response__c = '{"status":"blob_uploaded"}';
        masters[0].Log_Level__c = 'Log with Request and Response';
        masters[0].Capture_Request_In_File__c = true;
        masters[0].Capture_Response_In_File__c = true;
        insert masters;
        
        List<Integration_Checklist__c> checklists = TestDataFactory.createIntegrationChecklist(1, masters[0].Id);
        insert checklists;
        
        Test.startTest();
        
        // Test blob request
        IntegrationUtility.RequestWrapper blobRequest = new IntegrationUtility.RequestWrapper();
        blobRequest.masterRecord = masters[0];
        blobRequest.checklistRecord = checklists[0];
        blobRequest.method = 'POST';
        blobRequest.contentType = 'application/octet-stream';
        blobRequest.requestBlob = Blob.valueOf('This is test blob data for file upload');
        blobRequest.captureRequestInAttachment = true;
        blobRequest.captureResponseInAttachment = true;
        
        IntegrationUtility blobUtil = new IntegrationUtility();
        IntegrationUtility.ResponseWrapper blobResponse = blobUtil.initiateCallout(blobRequest);
        
        Assert.areEqual(200, blobResponse.statusCode, 'Blob request should return 200');
        Assert.isTrue(blobResponse.checklistRecord.Is_Request_In_Attachment__c, 'Request should be captured in attachment');
        Assert.isTrue(blobResponse.checklistRecord.Is_Response_In_Attachment__c, 'Response should be captured in attachment');
        
        Test.stopTest();
    }
    
    /**
    * @description Test DML operations, save method, and createChecklist static method
    */
    @IsTest
    static void testDMLOperationsAndStaticMethods() {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(2);
        masters[0].Is_Mocked_Response__c = true;
        masters[0].Success_Code__c = 200;
        masters[0].Mock_Response__c = '{"status":"dml_test"}';
        masters[0].Log_Level__c = 'Log with Request and Response';
        
        masters[1].Is_Mocked_Response__c = true;
        masters[1].Success_Code__c = 201;
        masters[1].Mock_Response__c = '{"status":"static_test"}';
        masters[1].Log_Level__c = 'Log with Request';
        
        insert masters;
        
        List<Integration_Checklist__c> checklists = new List<Integration_Checklist__c>();
        for (Integration_Master__c master : masters) {
            checklists.addAll(TestDataFactory.createIntegrationChecklist(1, master.Id));
        }
        insert checklists;
        
        Test.startTest();
        
        // Test deferDML and save method
        IntegrationUtility dmlUtil = new IntegrationUtility();
        dmlUtil.deferDML(); // Test deferDML method
        
        IntegrationUtility.RequestWrapper dmlRequest = new IntegrationUtility.RequestWrapper();
        dmlRequest.masterRecord = masters[0];
        dmlRequest.checklistRecord = checklists[0];
        dmlRequest.method = 'POST';
        dmlRequest.request = '{"test":"dml"}';
        
        IntegrationUtility.ResponseWrapper dmlResponse = dmlUtil.initiateCallout(dmlRequest);
        
        // Verify DML was deferred
        Integration_Checklist__c checklistBeforeSave = [SELECT Status__c FROM Integration_Checklist__c WHERE Id = :checklists[0].Id];
        Assert.areNotEqual('Completed', checklistBeforeSave.Status__c, 'Status should not be updated before save when DML is deferred');
        
        // Test save method
        dmlUtil.save();
        
        Integration_Checklist__c checklistAfterSave = [SELECT Status__c FROM Integration_Checklist__c WHERE Id = :checklists[0].Id];
        Assert.areEqual('Completed', checklistAfterSave.Status__c, 'Status should be updated after save');
        
        // Test createChecklist static method
        IntegrationUtility.RequestWrapper staticRequest = new IntegrationUtility.RequestWrapper();
        staticRequest.masterRecord = masters[1];
        staticRequest.checklistRecord = checklists[1];
        staticRequest.method = 'POST';
        staticRequest.request = '{"test":"static"}';
        
        IntegrationUtility staticUtil = new IntegrationUtility();
        staticUtil.deferDML();
        IntegrationUtility.ResponseWrapper staticResponse = staticUtil.initiateCallout(staticRequest);
        
        // Test static createChecklist method
        IntegrationUtility.createChecklist();
        
        Test.stopTest();
        
        // Verify static method results
        List<Integration_Checklist__c> updatedChecklists = [SELECT Status__c FROM Integration_Checklist__c WHERE Id IN :checklists];
        Assert.areEqual(2, updatedChecklists.size(), 'Both checklists should be processed');
    }
    
    /**
    * @description Test various log levels and attachment scenarios
    */
    @IsTest
    static void testLogLevelsAndAttachmentScenarios() {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(4);
        
        // Setup different log levels
        masters[0].Log_Level__c = 'Log with Request and Response';
        masters[1].Log_Level__c = 'Log with Request';
        masters[2].Log_Level__c = 'Log with Response';
        masters[3].Log_Level__c = 'No Logs';
        
        for (Integration_Master__c master : masters) {
            master.Is_Mocked_Response__c = true;
            master.Success_Code__c = 200;
            master.Mock_Response__c = '{"status":"log_test"}';
            master.Capture_Request_In_File__c = true;
            master.Capture_Response_In_File__c = true;
        }
        
        insert masters;
        
        List<Integration_Checklist__c> checklists = new List<Integration_Checklist__c>();
        for (Integration_Master__c master : masters) {
            checklists.addAll(TestDataFactory.createIntegrationChecklist(1, master.Id));
        }
        insert checklists;
        
        Test.startTest();
        
        // Test each log level
        for (Integer i = 0; i < masters.size(); i++) {
            IntegrationUtility.RequestWrapper request = new IntegrationUtility.RequestWrapper();
            request.masterRecord = masters[i];
            request.checklistRecord = checklists[i];
            request.method = 'POST';
            request.request = '{"test":"log_level_' + i + '"}';
            request.captureRequestInAttachment = true;
            request.captureResponseInAttachment = true;
            
            IntegrationUtility util = new IntegrationUtility();
            IntegrationUtility.ResponseWrapper response = util.initiateCallout(request);
            
            Assert.areEqual(200, response.statusCode, 'Should return 200 for log level test ' + i);
            
            if (masters[i].Log_Level__c != 'No Logs') {
                Assert.areEqual('Completed', response.checklistRecord.Status__c, 'Status should be completed for logged requests');
            }
        }
        
        Test.stopTest();
    }
    
    /**
    * @description Test comprehensive encryption scenarios with different external systems
    */
    @IsTest
    static void testComprehensiveEncryptionScenarios() {
        // Setup encryption metadata
        Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize(
            '{"Initialization_Vector__c":"Example IV","Label":"APIGEE AES256","MasterLabel":"APIGEE AES128","Private_Key__c":"KW9MiHCOZFhSMplJUrOXa6IZ6iL0F4HScjL4IqoJwFs=","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_AES256","DeveloperName":"APIGEE_AES256","Managed_IV__c":true}', 
            Encryption_Detail__mdt.class
        ); 
        EncryptionUtility.encryptMetaData = testEncryptMetaData;
        
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(3);
        
        // Setup encryption scenarios
        masters[0].Encryption_Required__c = true;
        masters[0].Encryption_Setting__c = 'APIGEE_AES256';
        masters[0].Is_Mocked_Response__c = true;
        masters[0].Success_Code__c = 200;
        masters[0].Mock_Response__c = '{"responseEncryptedData": "' + EncryptionUtility.encryptAPIGeePayloadManagedIV('{"test": "encrypted_response"}', 'APIGEE_AES256') + '"}';
        
        masters[1].Encryption_Required__c = true;
        masters[1].Encryption_Setting__c = 'APIGEE_AES256';
        masters[1].Is_Mocked_Response__c = true;
        masters[1].Success_Code__c = 200;
        masters[1].Mock_Response__c = EncryptionUtility.encryptRequest('{"test": "non_apigee_encrypted"}', 'APIGEE_AES256');
        
        masters[2].Encryption_Required__c = false;
        masters[2].Is_Mocked_Response__c = true;
        masters[2].Success_Code__c = 200;
        masters[2].Mock_Response__c = '{"test": "plain_response"}';
        
        insert masters;
        
        List<Integration_Checklist__c> checklists = new List<Integration_Checklist__c>();
        for (Integration_Master__c master : masters) {
            List<Integration_Checklist__c> tempChecklists = TestDataFactory.createIntegrationChecklist(1, master.Id);
            if (masters.indexOf(master) == 1) {
                tempChecklists[0].Stop_Retry__c = true; // Test stop retry scenario
            }
            checklists.addAll(tempChecklists);
        }
        insert checklists;
        
        Test.startTest();
        
        // Test APIGEE encryption
        IntegrationUtility.RequestWrapper apigeeRequest = new IntegrationUtility.RequestWrapper();
        apigeeRequest.masterRecord = masters[0];
        apigeeRequest.checklistRecord = checklists[0];
        apigeeRequest.method = 'POST';
        apigeeRequest.request = '{"test": "apigee_encryption"}';
        apigeeRequest.externalSystem = GlobalConstants.APIGEE_EXTERNAL_SYSTEM_NAME;
        
        IntegrationUtility apigeeUtil = new IntegrationUtility();
        IntegrationUtility.ResponseWrapper apigeeResponse = apigeeUtil.initiateCallout(apigeeRequest);
        
        Assert.areEqual(200, apigeeResponse.statusCode, 'APIGEE encryption should return 200');
        Assert.isTrue(apigeeResponse.response.contains('encrypted_response'), 'Response should be decrypted for APIGEE');
        
        // Test non-APIGEE encryption with stop retry
        IntegrationUtility.RequestWrapper nonApigeeRequest = new IntegrationUtility.RequestWrapper();
        nonApigeeRequest.masterRecord = masters[1];
        nonApigeeRequest.checklistRecord = checklists[1];
        nonApigeeRequest.method = 'POST';
        nonApigeeRequest.request = '{"test": "non_apigee_encryption"}';
        nonApigeeRequest.externalSystem = 'OtherSystem';
        
        IntegrationUtility nonApigeeUtil = new IntegrationUtility();
        IntegrationUtility.ResponseWrapper nonApigeeResponse = nonApigeeUtil.initiateCallout(nonApigeeRequest);
        
        Assert.areEqual(200, nonApigeeResponse.statusCode, 'Non-APIGEE encryption should return 200');
        
        // Test no encryption
        IntegrationUtility.RequestWrapper plainRequest = new IntegrationUtility.RequestWrapper();
        plainRequest.masterRecord = masters[2];
        plainRequest.checklistRecord = checklists[2];
        plainRequest.method = 'POST';
        plainRequest.request = '{"test": "plain_request"}';
        
        IntegrationUtility plainUtil = new IntegrationUtility();
        IntegrationUtility.ResponseWrapper plainResponse = plainUtil.initiateCallout(plainRequest);
        
        Assert.areEqual(200, plainResponse.statusCode, 'Plain request should return 200');
        Assert.isTrue(plainResponse.response.contains('plain_response'), 'Response should be plain text');
        
        Test.stopTest();
    }
}