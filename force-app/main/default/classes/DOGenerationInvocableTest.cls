/**
** @author        Abdul Hussain
** @date          25/10/2023
** @description   Test class for DOGenerationInvocable, DOIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         25/10/2023      UDBTEY-3289      Initial Version
*/
@isTest
public class DOGenerationInvocableTest {

    /**
    * @description Data setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        // Create test data
        Id addressRecordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByName().get('Address').getRecordTypeId();
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        lstAddress[0].Address_Type__c ='Current';
		lstAddress[0].recordTypeId = addressRecordTypeId;
        insert lstAddress;
       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c,Branch__c, Branch__r.Name, Branch__r.Branch_Code__c,
                                     Loan_Account_Number__c,Margin_Amount__c,Total_IHM__c,Disbursement_Type__c,Lead_Source_Type__c
                                      FROM Opportunity WHERE BE_Code__c = 'BE-122' LIMIT 1]; 
        objOpportunity.DO_Number__c = Long.valueOf('1002023102700001');
        objOpportunity.Loan_Account_Number__c ='LAN001';
        objOpportunity.Margin_Amount__c = 1000;
        objOpportunity.Disbursement_Type__c ='Regular';
        objOpportunity.Lead_Source_Type__c = '98';
        update objOpportunity;
        
        Branch__c branch = objOpportunity.Branch__r;
        branch.Branch_State_Code__c = '22';
        update branch;
        
        List<Applicant__c> applicantsList = new List<Applicant__c>();
        
        Applicant__c primaryApplicant = [Select Id From Applicant__c 
                                      Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];

        List<Applicant__c> appList =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
        appList[0].Applicant_Type__c = 'Applicant';
        appList[0].Father_Name__c = 'Mr. Ramesh Kumar';
        appList[0].Spouse_Name__c = null;
        appList[0].Consider_for_Financial_Eligibility__c = true;
        appList[0].PSL_Category__c = 'Agriculture - With Land Holding';
        appList[0].Agriculture_Category__c= 'Farmer (Own Land)'; // RG : Changed as part of UDBTEY-4111
        appList[0].Landholding__c = 'Above 5 Acre (2 ha)';
        appList[0].Id =primaryApplicant.Id;
        update appList;
        
       
        List<Account> dealer = TestDataFactory.createAccountRecords(1);
        Insert dealer;
        
        Dealer_Location__c  dealerLocation = new Dealer_Location__c();
        dealerLocation.Name = 'DL-00000002';
        dealerLocation.Dealer__c  = dealer[0].Id;
        dealerLocation.Dealer_Location_Code__c ='DL-00000002';
        dealerLocation.Branch__c = objOpportunity.Branch__c;
        Insert dealerLocation;

        List<Loan_Asset__c> loanAsstList =  TestDataFactory.createloanAssetRecords(1);
        loanAsstList[0].Loan__c = objOpportunity.Id;
        loanAsstList[0].Add_on_Asset_Requirement__c = 'Yes';
        loanAsstList[0].Dealer_Broker_Name__c = dealer[0].Id;
        loanAsstList[0].Dealer_Location__c = dealerLocation.Id;
        loanAsstList[0].Add_on_Asset_Requirement__c = 'Yes';
        insert loanAsstList;


        List<Add_On_Product__c> addonProducts = TestDataFactory.createAddOnRecords(1,objOpportunity.Id,primaryApplicant.Id);
        addonProducts[0].Add_On_Product_Type__c = 'Other';
        addonProducts[0].Loan_Asset__c  = loanAsstList[0].Id;
        addonProducts[0].Add_On_Asset_Cost__c = 1000;
        addonProducts[0].Add_on_Funding_Amount__c = 5000;
        addonProducts[0].Loan__c = objOpportunity.Id;
        addonProducts[0].Add_to_Loan__c ='Yes';
        Insert addonProducts;

        List<Integration_Master__c> integrationMasterList = new List<Integration_Master__c>();
        List<Integration_Master__c> dmsIntgMasterList = TestDataFactory.createIntegrationMasterAddDMS(1);
        dmsIntgMasterList[0].Is_Mocked_Response__c = false;

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.ESIGN_PDF_GENERATION_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/Esign/v1/generatePdfFromTemplate';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"status": "success"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c=200;
        
        Integration_Master__c dDasMaster = new Integration_Master__c();
        dDasMaster.Name = GlobalConstants.DDAS_INTEGRATION_MASTER;
        dDasMaster.Http_Method__c = 'POST';
        dDasMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/insert';
        dDasMaster.Content_Type__c = 'application/json';
        dDasMaster.Mock_Response__c = '{"message": "success"}';
        dDasMaster.Is_Mocked_Response__c = true;
        dDasMaster.Success_Code__c=200;
        integrationMasterList.add(dDasMaster);
        integrationMasterList.addAll(dmsIntgMasterList);
        integrationMasterList.add(objIntMaster);
       
        Insert integrationMasterList;
    }
    /**
    * @description To test the DO generation, happy path
    **/
    @isTest
    private static void testDOGeneration(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;

        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Active__c = true;
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
        
        Integration_Master__c objIntMasterUDOAPI = new Integration_Master__c();
        objIntMasterUDOAPI.Name = GlobalConstants.QR_UDO_API;
        objIntMasterUDOAPI.Http_Method__c = 'POST';
        objIntMasterUDOAPI.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        objIntMasterUDOAPI.Content_Type__c = 'application/json';
        objIntMasterUDOAPI.Mock_Response__c = '{"status": "success","QRBase64" : "test"}';
        objIntMasterUDOAPI.Encryption_Key__c = 'test';
        objIntMasterUDOAPI.Is_Mocked_Response__c = true;
        objIntMasterUDOAPI.Success_Code__c=200;
        insert objIntMasterUDOAPI;

        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success", "content": "dGVzdCBwZGY=", "reference_id" : "123343","NGOAddDocumentResponseBDO": { "status": "0","statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{inputVariable});
        Test.stopTest();
          loanApplication = [SELECT Id,DO_Issuance_Date__c FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
          System.assertEquals(System.today(),loanApplication.DO_Issuance_Date__c,'DO Issuance should be todays date');
        }
    }
    
        /**
    * @description To test the DO generation, happy path
    **/
    @isTest
    private static void testDOGeneration2DirectMrtngLeadSource(){
        Opportunity loanApplication = [SELECT Id,Lead_Source_Type__c FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;
        
        loanApplication.Lead_Source_Type__c ='74';
        update loanApplication;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;

        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Active__c = true;
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
        
        Integration_Master__c objIntMasterUDOAPI = new Integration_Master__c();
        objIntMasterUDOAPI.Name = GlobalConstants.QR_UDO_API;
        objIntMasterUDOAPI.Http_Method__c = 'POST';
        objIntMasterUDOAPI.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        objIntMasterUDOAPI.Content_Type__c = 'application/json';
        objIntMasterUDOAPI.Mock_Response__c = '{"status": "success","QRBase64" : "test"}';
        objIntMasterUDOAPI.Encryption_Key__c = 'test';
        objIntMasterUDOAPI.Is_Mocked_Response__c = true;
        objIntMasterUDOAPI.Success_Code__c=200;
        insert objIntMasterUDOAPI;

        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success", "content": "dGVzdCBwZGY=", "reference_id" : "123343","NGOAddDocumentResponseBDO": { "status": "0","statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{inputVariable});
        Test.stopTest();
          loanApplication = [SELECT Id,DO_Issuance_Date__c FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
          System.assertEquals(System.today(),loanApplication.DO_Issuance_Date__c,'DO Issuance should be todays date');
        }
    }
   
    /**
    * @description To test the DO generation QRFail
    **/
    @isTest
    private static void testDOGenerationQRFail(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;

        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Active__c = true;
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
        
        Integration_Master__c objIntMasterUDOAPI = new Integration_Master__c();
        objIntMasterUDOAPI.Name = GlobalConstants.QR_UDO_API;
        objIntMasterUDOAPI.Http_Method__c = 'POST';
        objIntMasterUDOAPI.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        objIntMasterUDOAPI.Content_Type__c = 'application/json';
        objIntMasterUDOAPI.Encryption_Key__c = 'test';
        objIntMasterUDOAPI.Mock_Response__c = '{"status": "success"}';
        objIntMasterUDOAPI.Is_Mocked_Response__c = true;
        objIntMasterUDOAPI.Success_Code__c=200;
        insert objIntMasterUDOAPI;

        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success", "content": "dGVzdCBwZGY=", "reference_id" : "123343","NGOAddDocumentResponseBDO": { "status": "0","statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{inputVariable});
        Test.stopTest();
          docChecklistrecords = [SELECT Id,Document_Generation_Status__c FROM Document_Checklist__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
          System.assert(docChecklistrecords[0].Document_Generation_Status__c == 'DO QR Failed');
        }
    }
    
    /**
    * @description To test the QR-UDO generation, happy path
    **/
    @isTest
    private static void testQRUDOGenerationPositiveScenario(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;

        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Active__c = true;
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
        
        Integration_Master__c objIntMasterUDOAPI = new Integration_Master__c();
        objIntMasterUDOAPI.Name = GlobalConstants.QR_UDO_API;
        objIntMasterUDOAPI.Http_Method__c = 'POST';
        objIntMasterUDOAPI.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        objIntMasterUDOAPI.Content_Type__c = 'application/json';
        objIntMasterUDOAPI.Encryption_Key__c = 'test';
        objIntMasterUDOAPI.Mock_Response__c = '{"status": "success"}';
        objIntMasterUDOAPI.Is_Mocked_Response__c = false;
        objIntMasterUDOAPI.Success_Code__c=200;
        insert objIntMasterUDOAPI;

        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            try{
                IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
                mockResponse.statusCode = 200;
                mockResponse.response = '{"QRBase64":"/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/2wBDAQkJCQwLDBgNDRgyIRwhMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjL/wAARCAClAKUDASIAAhEBAxEB/l28rZs3/7bZzv9ulHxN+GX/Cxv7L/4m/8AZ/2Dzf8Al283fv2f7a4xs9+tFFAHoFFFFAH/2Q=="}';
                Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
                IntegrationUtility.ResponseWrapper response = QRUDOIntegrationHandler.generateQRCodeForDODocument(loanApplication.Id);
                System.assert(response != NULL,'Getting response from QA-UDO API');
                System.assert(response.statusCode == 200,'Getting response from QA-UDO API with status code 200');
                QRUDOIntegrationHandler handler = new QRUDOIntegrationHandler();
                List<Object> objList = handler.generateRequest(new List<Object>{});
            }Catch(Exception ex){
                System.assert(ex == NULL, 'No Exception');
            }
        Test.stopTest();
        }
    }
    
    /**
    * @description To test the QR-UDO generation, sad path
    **/
    @isTest
    private static void testQRUDOGenerationNegativeScenario(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;

        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Active__c = true;
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
        
        Integration_Master__c objIntMasterUDOAPI = new Integration_Master__c();
        objIntMasterUDOAPI.Name = GlobalConstants.QR_UDO_API;
        objIntMasterUDOAPI.Http_Method__c = 'POST';
        objIntMasterUDOAPI.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        objIntMasterUDOAPI.Content_Type__c = 'application/json';
        objIntMasterUDOAPI.Mock_Response__c = '{"status": "success"}';
        objIntMasterUDOAPI.Is_Mocked_Response__c = false;
        objIntMasterUDOAPI.Success_Code__c=200;
        insert objIntMasterUDOAPI;

        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            try{
                IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
                mockResponse.statusCode = 200;
                mockResponse.response = '{"QRBase64":"/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/2wBDAQkJCQwLDBgNDRgyIRwhMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjL/wAARCAClAKUDASIAAhEBAxEB/l28rZs3/7bZzv9ulHxN+GX/Cxv7L/4m/8AZ/2Dzf8Al283fv2f7a4xs9+tFFAHoFFFFAH/2Q=="}';
                Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
                IntegrationUtility.ResponseWrapper response = QRUDOIntegrationHandler.generateQRCodeForDODocument(NULL);
                System.assert(response != NULL,'Getting response from QA-UDO API');
                System.assert(response.statusCode != 200,'Getting response from QA-UDO API with status code 200');
            }Catch(Exception ex){
                System.assert(ex != NULL, 'No Exception');
            }
        Test.stopTest();
        }
    }
        /**
    * @description To test the DOGeneration when DO API is failed
    **/
    @isTest
    private static void testDOGenerationFailure(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;

        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Active__c = true;
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;

        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "failed", "message": "failed to create", "reference_id" : "123343"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{inputVariable});
        Test.stopTest();
          loanApplication = [SELECT Id,DO_Issuance_Date__c FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
          System.assert(loanApplication.DO_Issuance_Date__c == null,'DO Issuance should be blank');
        }
    }
     /**
    * @description To test the DO generation when the DMS is failed
    **/
    @isTest
    private static void testDOGenerationDMSFailure(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;

        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Active__c = true;
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;

        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success", "content": "dGVzdCBwZGY=", "reference_id" : "123343","NGOAddDocumentResponseBDO": { "status": "1","statusCode": "1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{inputVariable});
        Test.stopTest();
          loanApplication = [SELECT Id,DO_Issuance_Date__c FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
          System.assert(loanApplication.DO_Issuance_Date__c == null,'DO Issuance should be blank');
        }
    }
    /**
    * @description Covers DoGenerationQueueable.execute() when action == ACTION_DO_DOCUMENT_GENERATON.
    *              Verifies the try/callout path and the finally block that sets Do_Process_Started__c = true.
    **/
    @isTest
    private static void testDoGenerationQueueableDocumentGeneration() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];

        // ── Related Loan Application ──────────────────────────────────────────
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = loanApplication.Id;
        rla.Loan_Account_Number__c     = 'RLA-DOC-001';
        rla.Do_Generation_Status__c    = GlobalConstants.DO_NOT_STARTED;
        rla.Do_Process_Started__c      = false;
        insert rla;

        // ── Document Master + Checklist linked to Related Loan Application ────
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c  = GlobalConstants.DELIVERY_ORDER;
        objDocMaster.Active__c         = true;
        insert objDocMaster;

        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c             = GlobalConstants.DELIVERY_ORDER;
        objDocChecklist.Document_Master__c           = objDocMaster.Id;
        objDocChecklist.Loan__c                      = loanApplication.Id;
        objDocChecklist.Related_Loan_Application__c  = rla.Id;
        objDocChecklist.Active__c                    = true;
        objDocChecklist.Content_Type__c              = GlobalConstants.APPLICATION_PDF;
        insert objDocChecklist;

        // ── QR-UDO API Integration Master (mocked) ────────────────────────────
        Integration_Master__c qrMaster = new Integration_Master__c();
        qrMaster.Name                  = GlobalConstants.QR_UDO_API;
        qrMaster.Http_Method__c        = 'POST';
        qrMaster.End_Point_URL__c      = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        qrMaster.Content_Type__c       = 'application/json';
        qrMaster.Mock_Response__c      = '{"status":"success","QRBase64":"test"}';
        qrMaster.Encryption_Key__c     = 'test';
        qrMaster.Is_Mocked_Response__c = true;
        qrMaster.Success_Code__c       = 200;
        insert qrMaster;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response   = '{"status":"success","content":"dGVzdCBwZGY=","reference_id":"123343",'
                + '"NGOAddDocumentResponseBDO":{"status":"0","statusCode":"0",'
                + '"NGOGetDocListDocDataBDO":{"documentIndex":"5678"}}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            // ── Enqueue with ACTION_DO_DOCUMENT_GENERATON ─────────────────────
            System.enqueueJob(
                new DoGenerationQueueable(
                    rla.Id,
                    loanApplication.Id,
                    DoGenerationQueueable.ACTION_DO_DOCUMENT_GENERATON
                )
            );
            Test.stopTest();
        }

        // ── Assert: finally block must have set Do_Process_Started__c = true ──
        Related_Loan_Application__c updated = [
            SELECT Id, Do_Process_Started__c
            FROM Related_Loan_Application__c
            WHERE Id = :rla.Id
        ];
        System.assertEquals(true, updated.Do_Process_Started__c,
            'DoGenerationQueueable finally block should set Do_Process_Started__c = true');
    }

    /**
    * @description To test the document checklist not found scenario
    **/
    @isTest
    private static void testDocumentNotFound(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
        DOGenerationInvocable.InputVariables inputVariable = new  DOGenerationInvocable.InputVariables();
        inputVariable.applicationId = loanApplication.Id;
        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success", "content": "dGVzdCBwZGY=", "reference_id" : "123343","NGOAddDocumentResponseBDO": { "status": "1","statusCode": "1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{inputVariable});
        Test.stopTest();
          loanApplication = [SELECT Id,DO_Issuance_Date__c FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
          System.assert(loanApplication.DO_Issuance_Date__c == null,'DO Issuance should be blank');
        }
    }

    /**
    * @description Covers DoGenerationQueueable.execute() when action == ACTION_DO_NUMBER_GENERATON.
    *              getDONumber() relies on platform-cache CMDTs that are absent in test context, so
    *              the catch block fires (setting Do_Generation_Status__c = DO_NUMBER_GENERATION_FAILED)
    *              and the finally block always sets Do_Process_Started__c = true.
    **/
    @isTest
    private static void testDoGenerationQueueableNumberGeneration() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];

        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = loanApplication.Id;
        rla.Loan_Account_Number__c     = 'RLA-NUM-001';
        rla.Do_Generation_Status__c    = GlobalConstants.DO_NOT_STARTED;
        rla.Do_Process_Started__c      = false;
        insert rla;

        Related_Loan_Application__c rla1 = new Related_Loan_Application__c();
        rla1.Parent_Loan_Application__c = loanApplication.Id;
        rla1.Loan_Account_Number__c     = 'RLA-NUM-002';
        rla1.Do_Generation_Status__c    = GlobalConstants.DO_NOT_STARTED;
        rla1.Do_Process_Started__c      = false;
        insert rla1;

        // Document Master for Delivery Order — needed if getDONumber succeeds and
        // validateDOChecklist is reached
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = GlobalConstants.DELIVERY_ORDER;
        objDocMaster.Document_Id__c   = 'DM-000000999';
        objDocMaster.Active__c        = true;
        insert objDocMaster;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            System.enqueueJob(
                new DoGenerationQueueable(
                    rla.Id,
                    loanApplication.Id,
                    DoGenerationQueueable.ACTION_DO_NUMBER_GENERATON
                )
            );
            Test.stopTest();
        }

        Related_Loan_Application__c updated = [
            SELECT Id, Do_Process_Started__c, Do_Generation_Status__c
            FROM Related_Loan_Application__c
            WHERE Id = :rla.Id
        ];

        System.assertEquals(
            true, updated.Do_Process_Started__c,
            'DoGenerationQueueable finally block should always set Do_Process_Started__c = true'
        );
    }

    /**
    * @description Covers the catch block of DoGenerationQueueable.execute() when
    *              action == ACTION_DO_NUMBER_GENERATON.
    *              Utility.getDONumber() depends on platform-cache CMDTs (DO_Number_Cache_Partition_Name)
    *              which are not present in test context, so an exception is thrown, the catch block sets
    *              Do_Generation_Status__c = DO_NUMBER_GENERATION_FAILED, and the finally block sets
    *              Do_Process_Started__c = true.
    **/
    @isTest
    private static void testDoGenerationQueueableNumberGeneration_Catch() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];

        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = loanApplication.Id;
        rla.Loan_Account_Number__c     = 'RLA-CATCH-001';
        rla.Do_Generation_Status__c    = GlobalConstants.DO_NOT_STARTED;
        rla.Do_Process_Started__c      = false;
        rla.Do_Number__c = Long.valueOf('1002023102700001');
        insert rla;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            System.enqueueJob(
                new DoGenerationQueueable(
                    rla.Id,
                    loanApplication.Id,
                    DoGenerationQueueable.ACTION_DO_NUMBER_GENERATON
                )
            );
            Test.stopTest();
        }

        Related_Loan_Application__c updated = [
            SELECT Id, Do_Process_Started__c, Do_Generation_Status__c
            FROM Related_Loan_Application__c
            WHERE Id = :rla.Id
        ];

        // catch block outcome: Do_Generation_Status__c must be set to DO_NUMBER_GENERATION_FAILED
        System.assertEquals(
            GlobalConstants.DO_NUMBER_GENERATION_FAILED, updated.Do_Generation_Status__c,
            'catch block should set Do_Generation_Status__c to DO_NUMBER_GENERATION_FAILED when getDONumber throws'
        );
        // finally block outcome: Do_Process_Started__c must always be true
        System.assertEquals(
            true, updated.Do_Process_Started__c,
            'finally block should always set Do_Process_Started__c = true'
        );
    }

    /**
    * @description Covers DOGenerationInvocable line 74 — updateDOIssuanceDetailsRLA is called
    *              when relatedLoanApplicationId is provided and the full chain succeeds
    *              (QR → DO PDF → DMS). Verifies that DO_Issuance_Date__c is populated on the
    *              Related_Loan_Application__c and Do_Generation_Status__c is set to Completed.
    **/
    @isTest
    private static void testDOGenerationWithRelatedLoanApplication_UpdatesDOIssuanceDateOnRLA() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];

        // Related Loan Application – the record that updateDOIssuanceDetailsRLA must update
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = loanApplication.Id;
        rla.Loan_Account_Number__c     = 'RLA-LINE74-001';
        rla.Do_Generation_Status__c    = GlobalConstants.DO_NOT_STARTED;
        rla.Do_Process_Started__c      = false;
        rla.Do_Number__c   = Long.valueOf('1002023102700001');
        insert rla;

        // Document Master and Checklist for Delivery Order, linked to BOTH Loan and RLA
        // so that DocumentService.getDODocumentCheckList finds it on the multi-asset path
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = GlobalConstants.DELIVERY_ORDER;
        objDocMaster.Document_Id__c   = 'DM-000000234';
        objDocMaster.Active__c        = true;
        insert objDocMaster;

        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c            = GlobalConstants.DELIVERY_ORDER;
        objDocChecklist.Document_Master__c          = objDocMaster.Id;
        objDocChecklist.Loan__c                     = loanApplication.Id;
        objDocChecklist.Related_Loan_Application__c = rla.Id;
        objDocChecklist.Active__c                   = true;
        objDocChecklist.Content_Type__c             = GlobalConstants.APPLICATION_PDF;
        insert objDocChecklist;

        // QR-UDO Integration Master – mocked so the QR step returns QRBase64 without a callout
        Integration_Master__c qrMaster = new Integration_Master__c();
        qrMaster.Name                  = GlobalConstants.QR_UDO_API;
        qrMaster.Http_Method__c        = 'POST';
        qrMaster.End_Point_URL__c      = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        qrMaster.Content_Type__c       = 'application/json';
        qrMaster.Mock_Response__c      = '{"status":"success","QRBase64":"dGVzdA=="}';
        qrMaster.Encryption_Key__c     = 'test';
        qrMaster.Is_Mocked_Response__c = true;
        qrMaster.Success_Code__c       = 200;
        insert qrMaster;

        // InputVariables with BOTH applicationId and relatedLoanApplicationId set
        DOGenerationInvocable.InputVariables inputVariable = new DOGenerationInvocable.InputVariables();
        inputVariable.applicationId            = loanApplication.Id;
        inputVariable.relatedLoanApplicationId = rla.Id;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            // Response satisfies both the DO PDF generation call and the DMS add-document call
            mockResponse.response =
                '{"status":"success","content":"dGVzdCBwZGY=","reference_id":"123343",'
                + '"NGOAddDocumentResponseBDO":{"status":"0","statusCode":"0",'
                + '"NGOGetDocListDocDataBDO":{"documentIndex":"5678"}}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            DOGenerationInvocable.triggerDOGeneration(
                new List<DOGenerationInvocable.InputVariables>{ inputVariable }
            );
            Test.stopTest();
        }

        // Line 74: updateDOIssuanceDetailsRLA → sets DO_Issuance_Date__c on the RLA
        Related_Loan_Application__c updatedRla = [
            SELECT Id, DO_Issuance_Date__c, Do_Generation_Status__c
            FROM Related_Loan_Application__c
            WHERE Id = :rla.Id
        ];
        System.assertEquals(System.today(), updatedRla.DO_Issuance_Date__c,
            'DO_Issuance_Date__c should be set to today via updateDOIssuanceDetailsRLA (line 74)');
        System.assertEquals(GlobalConstants.DO_COMPLETED, updatedRla.Do_Generation_Status__c,
            'Do_Generation_Status__c should be Completed when the full chain succeeds');
    }

    /**
    * @description Covers the catch block of DoGenerationQueueable.execute() when
    *              action == ACTION_DO_DOCUMENT_GENERATON and triggerDOGeneration fails.
    *              With no Document_Checklist__c for the RLA, DOGenerationInvocable throws
    *              GenericException('ER0012') — that is handled internally within triggerDOGeneration,
    *              which marks the rla status as DO_DOCUMENT_GENERATION_FAILED and completes.
    *              DoGenerationQueueable's own finally block then sets Do_Process_Started__c = true.
    **/
    @isTest
    private static void testDoGenerationQueueableDocumentGeneration_Catch() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];

        // Create the RLA but deliberately omit a Document_Checklist__c for it.
        // triggerDOGeneration will throw GenericException('ER0012') on the empty-checklist path.
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = loanApplication.Id;
        rla.Loan_Account_Number__c     = 'RLA-DOC-CATCH-001';
        rla.Do_Generation_Status__c    = GlobalConstants.DO_NOT_STARTED;
        rla.Do_Process_Started__c      = false;
        insert rla;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response   = '{"status":"success","QRBase64":"test"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            System.enqueueJob(
                new DoGenerationQueueable(
                    rla.Id,
                    loanApplication.Id,
                    DoGenerationQueueable.ACTION_DO_DOCUMENT_GENERATON
                )
            );
            Test.stopTest();
        }

        // DoGenerationQueueable's finally block always sets Do_Process_Started__c = true
        Related_Loan_Application__c updated = [
            SELECT Id, Do_Process_Started__c
            FROM Related_Loan_Application__c
            WHERE Id = :rla.Id
        ];

        System.assertEquals(
            true, updated.Do_Process_Started__c,
            'finally block should always set Do_Process_Started__c = true even when triggerDOGeneration fails'
        );
    }

}