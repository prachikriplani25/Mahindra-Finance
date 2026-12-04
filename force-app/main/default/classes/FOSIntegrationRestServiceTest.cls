/**
** @author        Abdul Hussain
** @date         
** @description   Test class for all action service integrations
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            18/05/2023     UDBTEY-1186      Initial Version
*/
@isTest
public class FOSIntegrationRestServiceTest {


    private static final String TEST_APP_ID = 'ApplicationId-122';
    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
   /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
       List<Integration_Master__c> combineMasterList = new List<Integration_Master__c>();
       List<Integration_Master__c> masterList = TestDataFactory.createIntegrationMasterGetDMS(1);
       masterList[0].Is_Mocked_Response__c = true;
       masterList[0].Mock_Response__c = '{ "NGOGetDocumentBDOResponse": { "createdByAppName": "pdf", "docContent": "dGhzIGlzIHRlc3QgY29udGVudA==", "documentName": "SFDC_POCL_DOCS", "documentSize": "744481", "documentType": "N", "message": "File downloaded successfully.", "statusCode": "0" } }';
       masterList[0].Success_Code__c = 200;
       combineMasterList.add(masterList[0]);
       masterList = TestDataFactory.createIntegrationMastereSign(1);
       masterList[0].Is_Mocked_Response__c = true;
       masterList[0].Mock_Response__c = '{ "status": "success", "message": "recieved", "docket_id": "644a0b36b08096201328af30", "signer_info": [ { "signer_ref_id": "11012023MFtest002", "signer_id": "644a0b36b08096201328af33", "document_id": "644a0b36b08096201328af31", "reference_doc_id": "0681y000000S4QEAA0" } ], "api_response_id": "644a0b38b08096201328af3c", "response_time_stamp": "2023-04-27T11:12:16" }';
       masterList[0].Success_Code__c = 200;
       combineMasterList.add(masterList[0]);
       masterList = TestDataFactory.createIntegrationMaster(1);
       masterList[0].Is_Mocked_Response__c = true;
       masterList[0].Mock_Response__c = '{"status": "success","content": "Test content","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": ["STP001","STP002","STP003"]}';
       masterList[0].Success_Code__c = 200;
       combineMasterList.add(masterList[0]);
       insert combineMasterList;
       List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
       loanApplication[0].Application_Id__c = 'APPLOS2023';
       Insert loanApplication;
       List<Document_Master__c> documentMasters = TestDataFactory.createDocumentMasters(3);
        Integer i=1;
        for(Document_Master__c docMaster :documentMasters){
            docMaster.Document_Id__c = docMaster.Document_Id__c +i;
            docMaster.Is_System_Generated__c =true;
            docMaster.Is_eStamp_Needed__c = true;
            docMaster.Is_eSign_Needed__c = true;
            docMaster.VF_PageName__c = 'TestVFPage';
            docMaster.Active__c = true;
            docMaster.Related_To__c ='Loan Application'; // Added the picklist value as part of UDBTEY 2860
            i++;
        }
        Insert documentMasters;
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Loan__c = loanApplication[0].Id;
        objDocChecklist.DMS_Identifier__c = '4630862';
        objDocChecklist.Document_Master__c = documentMasters[0].Id;
        objDocChecklist.Content_Type__c = 'application/pdf';
        insert objDocChecklist;
    }
   /********************************************************
    * @description To test DocumentRestService
    */    
  @isTest
    static void testDocumentRestService(){
        System.runas(new User(id = UserInfo.getUserId())){
            List<Opportunity> loanApplication = [SELECT Id,Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            // Adding applicant creation UDBTEY : 2860 
        	 List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(2,loanApplication[0].Id);
        Applicant__c applicant  = loanapplicant[0];
        Applicant__c coApplicant  = loanapplicant[1];
        applicant.loan__c = loanApplication[0].Id;
        coApplicant.loan__c = loanApplication[0].Id;
        applicant.use_form_60__c = true;
        applicant.Name_Address_Undertaking__c = true;
        coApplicant.use_form_60__c = true;
        coApplicant.Name_Address_Undertaking__c = true;
        insert new List<Applicant__c>{applicant,coApplicant};
        List<Document_Master__c> documentMasters = TestDataFactory.createDocumentMasters(2);
		Integer i =1;
        for(Document_Master__c docMaster :documentMasters){
            docMaster.Document_Id__c = docMaster.Document_Id__c +Integer.valueof((Math.random() * 100));
            docMaster.Is_System_Generated__c =true;
            docMaster.Is_eStamp_Needed__c = true;
            docMaster.Is_eSign_Needed__c = true;
            docMaster.VF_PageName__c = 'TestVFPage';
            docMaster.Active__c = true;
            docMaster.Related_To__c = 'Applicant';
            docMaster.Document_Name__c = Math.Mod(i, 2) == 0 ? 'FORM 60 Applicant' : 'Name & Address Undertaking Applicant';
			docMaster.Document_Id__c = Math.Mod(i, 2) == 0 ? 'FORM 60 Applicant' : 'Name & Address Undertaking Applicant';
            i++;
        }
        Insert documentMasters;
            String requestBody = '{"applicationId":"'+loanApplication[0].Application_Id__c+'"}';
            RestRequest request = new RestRequest();
            request.requestURI = '/action/generatedocuments';
            request.httpMethod = 'POST';
            request.requestBody = Blob.valueOf(requestBody);
            RestContext.request = request;
            RestResponse response = new RestResponse();
            RestContext.response  = response;
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(200, RestContext.response.statuscode,'Status code should be 200');
        }
    } 
     /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestService1(){
        List<Opportunity> loanApplication = [SELECT Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        String requestBody = '{"applicationId":"'+loanApplication[0].Id+'"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/generatedocuments1111';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertEquals(400, RestContext.response.statuscode,'Status code should be 400');
  }
 	/********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestServicewithdoclist(){
        List<Opportunity> loanApplication = [SELECT Application_Id__c,Id from Opportunity where Application_Id__c = :TEST_APP_ID  Limit 1];
        String requestBody = '{"applicationId":"'+loanApplication[0].Application_Id__c+'"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/generatedocuments';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertEquals(200, RestContext.response.statuscode,'Status code should be 200');
  }    
    /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testInvalidApplicationId(){
        List<Opportunity> loanApplication = [SELECT Application_Id__c,Id from Opportunity where Application_Id__c =: TEST_APP_ID  Limit 1];
        String requestBody = '{"applicationId":"323234"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/generatedocuments';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertNotEquals(200, RestContext.response.statuscode,'Status code should be 200');
  }  
    /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testBlankApplicationId(){
        List<Opportunity> loanApplication = [SELECT Application_Id__c,Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        String requestBody = '{"applicantId":""}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/generatedocuments';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertNotEquals(200, RestContext.response.statuscode,'Status code should be 200');
  }  
    /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testWithoutDocumentChecklist(){
        List<Opportunity> loanApplication = [SELECT Application_Id__c,Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        delete [select Id from Document_Checklist__c where createddate = today];
		delete [select Id from Document_Master__c where createddate = today];
        String requestBody = '{"documentChecklistId":"12314456"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/generatedocuments';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertNotEquals(200, RestContext.response.statuscode,'Status code should be 200');
  }  
    /********************************************************
    * @description To test DocumentRestService for Esign Initiation
    */    
    @isTest
    static void testDocumentRestServiceEsign(){
        List<Opportunity> loanApplication = [SELECT Id,Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
	    List<Document_Checklist__c> docLIst = [Select Id, eStamp_Status__c, document_generation_Status__c from Document_Checklist__c where createddate = today];
        docList[0].document_generation_Status__c = 'Completed';
        docList[0].eStamp_Status__c = 'Completed';
        update doclist;
        String requestBody = '{"applicationId":"'+loanApplication[0].Application_Id__c+'", "eSignType":"otp"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiateesign';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiateesign';
        intgCallbackMetadata.Apex_Handler__c ='DocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true;
        intgCallbackMetadata.Type__c = 'action';
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            GenerateDocumentQueueable.vendor = 'SignDesk';
            ESignService.vendor = 'SignDesk';
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertEquals(200, RestContext.response.statuscode,'Status code should be 200');
       System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS, [Select Id, eSign_Status__c from Document_Checklist__c][0].eSign_Status__c, 'eSign Status should be Initiated');
    }
  	/********************************************************
    * @description To test DocumentRestService for Estamp Initiation
    */    
    @isTest
    static void testDocumentRestServiceEstamp(){
        List<Opportunity> loanApplication = [SELECT Id,Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        loanApplication[0].Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_ACH;
        update loanApplication;
        List<Document_Checklist__c> docLIst = [Select Id, eStamp_Status__c, document_generation_Status__c from Document_Checklist__c where createddate = today];
        docList[0].document_generation_Status__c = 'Completed';
        update doclist;
        String requestBody = '{"applicationId":"'+loanApplication[0].Application_Id__c+'"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiateestamp';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiateestamp';
        intgCallbackMetadata.Apex_Handler__c ='DocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true;
        intgCallbackMetadata.Type__c = 'action';
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertEquals(200, RestContext.response.statuscode,'Status code should be 200');
        System.assertEquals('Initiated', [Select Id, eStamp_Status__c from Document_Checklist__c][0].eStamp_Status__c, 'eStamp Status should be Initiated');
    }
    
    /********************************************************
    * @description To test DocumentRestService for Estamp Initiation
    */    
    @isTest
    static void testDocumentRestServiceEstampWithApplcant(){
        List<Opportunity> loanApplication = [SELECT Id,Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        loanApplication[0].Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_ACH;
        update loanApplication;
        List<Applicant__c> app = TestDataFactory.createLoanApplicant(1, loanApplication[0].Id);
        insert app;
        List<Banking_Detail__c> bd = TestDataFactory.createBankingDetail(1, app[0].Id);
        bd[0].Mode_for_ACH_Mandate__c = GlobalConstants.SCANNED_NACH;
        insert bd;
        List<Document_Checklist__c> docLIst = [Select Id, eStamp_Status__c, document_generation_Status__c from Document_Checklist__c where createddate = today];
        docList[0].document_generation_Status__c = 'Completed';
        update doclist;
        String requestBody = '{"applicationId":"'+loanApplication[0].Application_Id__c+'"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiateestamp';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiateestamp';
        intgCallbackMetadata.Apex_Handler__c ='DocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true;
        intgCallbackMetadata.Type__c = 'action';
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
    }
    /********************************************************
    * @description To test DocumentRestService for Estamp Initiation
    */    
    @isTest
    static void testDocumentRestServiceSingleDoc(){
        List<Opportunity> loanApplication = [SELECT Id,Application_Id__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        List<Document_Checklist__c> documentCheckList = [Select checklist_id__c from document_Checklist__c where Loan__c=: loanApplication[0].id];
        String requestBody = '{"applicationId":"'+loanApplication[0].Application_Id__c+'", "documentChecklistId": "'+documentCheckList[0].checklist_id__c+'"}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiateestamp';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiateestamp';
        intgCallbackMetadata.Apex_Handler__c ='DocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true;
        intgCallbackMetadata.Type__c = 'action';
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        System.assertEquals(200, RestContext.response.statuscode,'Status code should be 200');
    }
    /********************************************************
    * @description To test DocumentRestService for Estamp Initiation
    */    
    @isTest
    static void testGetDocumentMaster(){
        String requestBody = '{}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getdocumentmasters';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getdocumentmasters';
        intgCallbackMetadata.Apex_Handler__c ='DocumentMasterRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true;
        intgCallbackMetadata.Type__c = 'action';
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(200, RestContext.response.statuscode,'Status code should be 200');
        }
    }
    /********************************************************
    * @description To cover exception block
    */    
    @isTest
    static void testExceptionBlock(){
        String requestBody = '{}';
        RestRequest request = new RestRequest();
        request.requestURI = '/action/getdocumentmasters';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'getdocumentmasters';
        intgCallbackMetadata.Apex_Handler__c ='TestRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true;
        intgCallbackMetadata.Type__c = 'action';
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();        
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statuscode,'Status code should be 400');
        }
    }
    
    /********************************************************
* Method Name: testcreateErrorResponseIntegrationService
* @author  : Rajat Bhatt
* @description To test the createErrorResponse of IntegrationService
*/
    @isTest
    static void testcreateErrorResponseIntegrationService(){
        Test.startTest();
        try {
            System.runas(New User(Id = Userinfo.getUserId())){
            String requestBody = 'requestBody';
                IntegrationService.createErrorResponse('Test',Blob.valueOf(requestBody),null);
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Attempt to de-reference a null object'), 'message=' + e.getMessage());
        }
        Test.stopTest();
    }
/********************************************************
* Method Name: testcreateErrorResponseIntegrationService
* @author  : Rajat Bhatt
* @description To test the createErrorResponse of IntegrationService
*/
    @isTest
    static void testcreateErrorResponseIntegrationService2(){
        Test.startTest();
        try {
            System.runas(New User(Id = Userinfo.getUserId())){
            String requestBody = 'requestBody';
                IntegrationService.createErrorResponse('Test',Blob.valueOf(requestBody));
            }
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Attempt to de-reference a null object'), 'message=' + e.getMessage());
        }
        Test.stopTest();
    }
    
    /********************************************************
    * Method Name: testGetIntegrationMasterWithChecklistSetParams
    * @description To test getIntegrationMasterWithChecklist method with Set parameters
    */
    @isTest
    static void testGetIntegrationMasterWithChecklistSetParams(){
        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
            // Get test data
            List<Opportunity> loanApplication = [SELECT Id FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(2, loanApplication[0].Id);
            insert applicants;
            
            // Create Integration Master
            List<Integration_Master__c> masterList = TestDataFactory.createIntegrationMaster(1);
            masterList[0].Name = 'Test_Master_Set';
            insert masterList;
            
            // Create Integration Checklist records
            List<Integration_Checklist__c> checklistRecords = new List<Integration_Checklist__c>();
            Integration_Checklist__c checklist1 = new Integration_Checklist__c(
                Integration_Master__c = masterList[0].Id,
                Applicant__c = applicants[0].Id,
                Is_Latest__c = true,
                Status__c = 'Completed'
            );
            Integration_Checklist__c checklist2 = new Integration_Checklist__c(
                Integration_Master__c = masterList[0].Id,
                Loan__c = loanApplication[0].Id,
                Is_Latest__c = true,
                Status__c = 'Completed'
            );
            checklistRecords.add(checklist1);
            checklistRecords.add(checklist2);
            insert checklistRecords;
            
            // Test with applicantIdList
            Set<String> applicantIdList = new Set<String>{applicants[0].Id, applicants[1].Id};
            List<Integration_Master__c> result1 = IntegrationService.getIntegrationMasterWithChecklist(
                applicantIdList, 
                null, 
                'Test_Master_Set'
            );
            System.assertNotEquals(null, result1, 'Result should not be null');
            
            // Test with loanIdList
            Set<String> loanIdList = new Set<String>{loanApplication[0].Id};
            List<Integration_Master__c> result2 = IntegrationService.getIntegrationMasterWithChecklist(
                null, 
                loanIdList, 
                'Test_Master_Set'
            );
            System.assertNotEquals(null, result2, 'Result should not be null');
        }
        Test.stopTest();
    }
    
    /********************************************************
    * Method Name: testGetIntegrationMasterWithChecklistSetParamsWithRelatedLoan
    * @description To test getIntegrationMasterWithChecklist method with Set parameters and relatedLoanApplicationId
    */
    @isTest
    static void testGetIntegrationMasterWithChecklistSetParamsWithRelatedLoan(){
        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
            // Get test data
            List<Opportunity> loanApplication = [SELECT Id FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            
            // Create Related Loan Application object
            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = loanApplication[0].Id;
            insert rla;
            
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(2, loanApplication[0].Id);
            insert applicants;
            
            // Create Integration Master
            List<Integration_Master__c> masterList = TestDataFactory.createIntegrationMaster(1);
            masterList[0].Name = 'Test_Master_Related';
            insert masterList;
            
            // Create Integration Checklist with Related Loan Application
            Integration_Checklist__c checklist = new Integration_Checklist__c(
                Integration_Master__c = masterList[0].Id,
                Applicant__c = applicants[0].Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Status__c = 'Completed'
            );
            insert checklist;
            
            // Test with applicantIdList and relatedLoanApplicationId
            Set<String> applicantIdList = new Set<String>{applicants[0].Id};
            List<Integration_Master__c> result1 = IntegrationService.getIntegrationMasterWithChecklist(
                applicantIdList, 
                null, 
                'Test_Master_Related',
                rla.Id
            );
            System.assertNotEquals(null, result1, 'Result should not be null');
            
            // Test with loanIdList and relatedLoanApplicationId
            Integration_Checklist__c checklist2 = new Integration_Checklist__c(
                Integration_Master__c = masterList[0].Id,
                Loan__c = loanApplication[0].Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Status__c = 'Completed'
            );
            insert checklist2;
            
            Set<String> loanIdList = new Set<String>{loanApplication[0].Id};
            List<Integration_Master__c> result2 = IntegrationService.getIntegrationMasterWithChecklist(
                null, 
                loanIdList, 
                'Test_Master_Related',
                rla.Id
            );
            System.assertNotEquals(null, result2, 'Result should not be null');
            
            // Test with relatedLoanApplicationId as null
            List<Integration_Master__c> result3 = IntegrationService.getIntegrationMasterWithChecklist(
                applicantIdList, 
                null, 
                'Test_Master_Related',
                null
            );
            System.assertNotEquals(null, result3, 'Result should not be null');
        }
        Test.stopTest();
    }
    
    /********************************************************
    * Method Name: testGetIntegrationMasterWithChecklistSingleIdParams
    * @description To test getIntegrationMasterWithChecklist method with single Id parameters and relatedLoanApplicationId
    */
    @isTest
    static void testGetIntegrationMasterWithChecklistSingleIdParams(){
        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
            // Get test data
            List<Opportunity> loanApplication = [SELECT Id FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            
            // Create Related Loan Application object
            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = loanApplication[0].Id;
            insert rla;
            
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, loanApplication[0].Id);
            insert applicants;
            
            // Create Integration Master
            List<Integration_Master__c> masterList = TestDataFactory.createIntegrationMaster(1);
            masterList[0].Name = 'Test_Master_SingleId';
            insert masterList;
            
            // Create Integration Checklist with applicantId and relatedLoanApplicationId
            Integration_Checklist__c checklist1 = new Integration_Checklist__c(
                Integration_Master__c = masterList[0].Id,
                Applicant__c = applicants[0].Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Status__c = 'Completed'
            );
            insert checklist1;
            
            // Test with applicantId and relatedLoanApplicationId
            List<Integration_Master__c> result1 = IntegrationService.getIntegrationMasterWithChecklist(
                applicants[0].Id, 
                null, 
                'Test_Master_SingleId',
                rla.Id
            );
            System.assertNotEquals(null, result1, 'Result should not be null');
            
            // Create Integration Checklist with loanId and relatedLoanApplicationId
            Integration_Checklist__c checklist2 = new Integration_Checklist__c(
                Integration_Master__c = masterList[0].Id,
                Loan__c = loanApplication[0].Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Status__c = 'Completed'
            );
            insert checklist2;
            
            // Test with loanId and relatedLoanApplicationId
            List<Integration_Master__c> result2 = IntegrationService.getIntegrationMasterWithChecklist(
                null, 
                loanApplication[0].Id, 
                'Test_Master_SingleId',
                rla.Id
            );
            System.assertNotEquals(null, result2, 'Result should not be null');
            
            // Test with relatedLoanApplicationId as null
            List<Integration_Master__c> result3 = IntegrationService.getIntegrationMasterWithChecklist(
                applicants[0].Id, 
                null, 
                'Test_Master_SingleId',
                null
            );
            System.assertNotEquals(null, result3, 'Result should not be null');
        }
        Test.stopTest();
    }
    
}