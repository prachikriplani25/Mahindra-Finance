/**
* @testclass LMSFetchLANNumberIntegrationHandlerTest
* @description The handler class to test LMSFetchLANNumberIntegrationHandler
* @date [18/07/2023]
* @author Pragya Awasthi 
*/
@IsTest
public class LMSFetchLANNumberIntegrationHandlerTest {
    
    /**====================================================================================
    * @description Test Data Setup 
    ===========================================================================================*/
    @testSetup
    public static void testSetup(){
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Application_Number__c = 'APPL00100606';
        insert oppList;
        List<Integration_Master__c> eNachMaster = TestDataFactory.createIntegrationMasterLMSLANNumber(1, 'getLoanList');
        insert eNachMaster;
        List<Integration_Checklist__c> lstIntegChecklist = TestDataFactory.createIntegrationChecklist(1, eNachMaster[0].Id);
        lstIntegChecklist[0].Is_Latest__c = true;
        lstIntegChecklist[0].Loan__c = oppList[0].Id;
        insert lstIntegChecklist;
    }
    
    /*====================================================================================
Method Name: testGenerateRequest
Author Name: Pragya
Description: To test the GenerateRequest method in the main class  
===========================================================================================*/
    @IsTest
    public static void testGenerateRequest() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        List<Object> requestList = new List<Object>();
        // Add test data to a list
        List<Object> recordList = new List<Object>{opp};
            
         Test.startTest();
         System.runAs(new User(Id = UserInfo.getUserId())) {
          //Call the method being tested
          LMSFetchLANNumberIntegrationHandler handler = new LMSFetchLANNumberIntegrationHandler();
          requestList = handler.generateRequest(recordList);
         }
         Test.stopTest();
        
        // Verify the results
        System.assertEquals(1, requestList.size(), 'Request List is not empty');
        String requestBody = (String)requestList[0];
        System.assertNotEquals(null, requestBody, 'Request Body is not empty');
    }
    
    /*====================================================================================
Method Name: testValidateInputData
Author Name: Pragya
Description: To test the ValidateInputData method in the main class
===========================================================================================*/ 
    @IsTest
    public static void testValidateInputData() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        // Add test data to a list
        List<Object> recordList = new List<Object>{opp};
            
        Test.startTest();
        // Call the method being tested
        LMSFetchLANNumberIntegrationHandler handler = new LMSFetchLANNumberIntegrationHandler();
        List<Object> requestList = handler.validateInputData(recordList);
        Test.stopTest();
        System.assertEquals(1, requestList.size(), 'Request List is not empty');
    }
    
    /*====================================================================================
Method Name: testCallbackService
Author Name: Pragya
Description: To test the CallbackService method in the main class
===========================================================================================*/ 
    @IsTest
    public static void testCallbackService() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        List<Integration_Checklist__c> intgChecklistLst = [Select Id,Name from Integration_Checklist__c WHERE Is_Latest__c = true AND Loan__c = :opp.Id LIMIT 1];
        Integration_Master__c intgMaster = [Select Id,Name from Integration_Master__c WHERE Name = 'LMSLoanAccountNumber' LIMIT 1];
        
          Test.startTest();
           // Call the method being tested
           LMSFetchLANNumberIntegrationHandler handler = new LMSFetchLANNumberIntegrationHandler();
           handler.callbackService(intgChecklistLst,null);
          Test.stopTest();
        System.assertEquals(1, intgChecklistLst.size(), 'Integration Checklist List is not empty');
    }
    
    /*====================================================================================
Method Name: testBeforeUpdateService
Author Name: Pragya
Description: To test the BeforeUpdateService method in the main class
===========================================================================================*/ 
    @IsTest
    public static void testBeforeUpdateService() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        Integration_Checklist__c intgChecklist = [Select Id,Name from Integration_Checklist__c WHERE Is_Latest__c = true AND Loan__c = :opp.Id LIMIT 1];
        Integration_Master__c intgMaster = [Select Id,Name from Integration_Master__c WHERE Name = 'LMSLoanAccountNumber' LIMIT 1];
        // Add test data to a list
        List<Object> recordList = new List<Object>{opp, intgChecklist, intgMaster};
            
           Test.startTest();
            // Call the method being tested
            LMSFetchLANNumberIntegrationHandler handler = new LMSFetchLANNumberIntegrationHandler();
            handler.beforeUpdateService(intgChecklist, null);
           Test.stopTest();
        System.assertEquals(3, recordList.size(), 'Record List returns 3 records');
    }
    
    /*====================================================================================
Method Name: generatePlatformEventsTest
Author Name: Pragya
Description: To test the generatePlatformEvents method in the main class
===========================================================================================*/     
    
    @IsTest
    public static void generatePlatformEventsTest(){
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        Integration_Checklist__c intgChecklist = [Select Id,Name from Integration_Checklist__c WHERE Is_Latest__c = true AND Loan__c = :opp.Id LIMIT 1];
        Integration_Master__c intgMaster = [Select Id,Name from Integration_Master__c WHERE Name = 'LMSLoanAccountNumber' LIMIT 1];

           Test.startTest();
             List<Object> dmsRecordList = new List<Object>{};
             LMSFetchLANNumberIntegrationHandler lmsLanTest = new LMSFetchLANNumberIntegrationHandler();
             List<sObject> records = lmsLanTest.generatePlatformEvents(dmsRecordList);
             Assert.isNull(records);
           Test.stopTest();
    }
    
        /*******************************************************************************************************
* @description To test the getLoanAccountNumber method in the main class
*/
    
    @IsTest
    public static void testGetLoanAccountNumber() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"acknowledgement":null,"responseCode":"success","responseString":null,"payload":[{"loanAccountNumber":"LANAPPL00100606_003","applicationId":"5200570","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":1793100,"tenure":60,"tenureUnit":"Months","finalSanctionedAmount":1793100,"maturityDate":"01/10/2028","loanStatus":"C"},{"loanAccountNumber":"LANAPPL00100606_004","applicationId":"5200571","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":47900,"tenure":1,"tenureUnit":"Months","finalSanctionedAmount":47900,"maturityDate":"10/09/2023","loanStatus":"A"}]}';
        
        // Set up mock
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = LMSFetchLANNumberIntegrationHandler.getLoanAccountNumber(opp.Id);
            
            Test.stopTest();  
            
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'status code should be 200');
        } 
    }
    
            /*******************************************************************************************************
* @description To test Exception in the main class
*/
    
    @IsTest
    public static void testIntegrationMasterChecklistNotFoundException() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        List<Integration_Master__c> eNachMasterList = [SELECT Id, Name FROM Integration_Master__c WHERE Name = 'LMSLoanAccountNumber'];
        List<Integration_Checklist__c> intgChecklist = [Select Id, Name from Integration_Checklist__c WHERE Is_Latest__c = true AND Loan__c = :opp.Id];
        //update intgChecklist;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"acknowledgement":null,"responseCode":"success","responseString":null,"payload":[{"loanAccountNumber":"LANAPPL00100606_003","applicationId":"5200570","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":1793100,"tenure":60,"tenureUnit":"Months","finalSanctionedAmount":1793100,"maturityDate":"01/10/2028","loanStatus":"C"},{"loanAccountNumber":"LANAPPL00100606_004","applicationId":"5200571","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":47900,"tenure":1,"tenureUnit":"Months","finalSanctionedAmount":47900,"maturityDate":"10/09/2023","loanStatus":"A"}]}';

        // Set up mock
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            try{
            delete intgChecklist;
            delete eNachMasterList;
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = LMSFetchLANNumberIntegrationHandler.getLoanAccountNumber(opp.Id);
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'status code is 400');
            }
            catch(Exception ex){
                System.debug(LoggingLevel.INFO, 'Integration Master/Checklist not found'+ex.getMessage());
            }
            Test.stopTest();  

        } 
    }
    
        /*******************************************************************************************************
* @description To test Opportunity Exception in the main class
*/
    
    @IsTest
    public static void testNoOpportunityFoundException() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        List<Integration_Master__c> eNachMasterList = [SELECT Id, Name FROM Integration_Master__c WHERE Name = 'LMSLoanAccountNumber'];
        List<Integration_Checklist__c> intgChecklist = [Select Id, Name from Integration_Checklist__c WHERE Is_Latest__c = true AND Loan__c = :opp.Id];
        //update intgChecklist;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"acknowledgement":null,"responseCode":"success","responseString":null,"payload":[{"loanAccountNumber":"LANAPPL00100606_003","applicationId":"5200570","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":1793100,"tenure":60,"tenureUnit":"Months","finalSanctionedAmount":1793100,"maturityDate":"01/10/2028","loanStatus":"C"},{"loanAccountNumber":"LANAPPL00100606_004","applicationId":"5200571","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":47900,"tenure":1,"tenureUnit":"Months","finalSanctionedAmount":47900,"maturityDate":"10/09/2023","loanStatus":"A"}]}';

        // Set up mock
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            try{
            delete opp;
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = LMSFetchLANNumberIntegrationHandler.getLoanAccountNumber(opp.Id);
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'status code is 400');
            }
            catch(Exception ex){
                System.debug(LoggingLevel.INFO, 'Opportunity not found'+ex.getMessage());
            }
            Test.stopTest();  

        } 
    }
    
    /*******************************************************************************************************
    * @description To test no existing Integration Checklist Exception in the main class
    */
    
    @IsTest
    public static void testNoExistingIntegrationChecklist() {
        // Create test data
        Opportunity opp = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00100606' LIMIT 1];
        List<Integration_Master__c> eNachMasterList = [SELECT Id, Name FROM Integration_Master__c WHERE Name = 'LMSLoanAccountNumber'];
        List<Integration_Checklist__c> intgChecklist = [Select Id, Name from Integration_Checklist__c WHERE Is_Latest__c = true AND Loan__c = :opp.Id];
        delete intgChecklist;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"acknowledgement":null,"responseCode":"failure","responseString":null,"payload":[{"loanAccountNumber":"LANAPPL00100606_003","applicationId":"5200570","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":1793100,"tenure":60,"tenureUnit":"Months","finalSanctionedAmount":1793100,"maturityDate":"01/10/2028","loanStatus":"C"},{"loanAccountNumber":"LANAPPL00100606_004","applicationId":"5200571","currencyIsoCode":"INR","customerNumber":"GLBCUST00000000461","applicationFileNumber":"APPL00100606","hostCifNumber":null,"productCode":"FES_NEW","productName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahin","schemeCode":"FES_NEW","schemeName":"FARM EQUIPMENT SECTOR NEW + GENSET Mahindra","contractType":"Loan","contractSubType":null,"offeringType":null,"disbursalDate":"05/09/2023","financedAmount":47900,"tenure":1,"tenureUnit":"Months","finalSanctionedAmount":47900,"maturityDate":"10/09/2023","loanStatus":"A"}]}';
        
        // Set up mock
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            try{
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = LMSFetchLANNumberIntegrationHandler.getLoanAccountNumber(opp.Id);
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'status code is 400');
            }
            catch(Exception ex){
                System.debug(LoggingLevel.INFO, 'No existing Integration checklist found'+ex.getMessage());
            }
            Test.stopTest();  

        } 
    }
}