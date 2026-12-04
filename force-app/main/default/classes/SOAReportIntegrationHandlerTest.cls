/**
* @description Test class for SOAReportIntegrationHandler
* @date 08/05/2026
*/
@IsTest
public class SOAReportIntegrationHandlerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    private static final String TEST_CONTRACT_NUMBER = 'CON123456789';
    
    /*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Branch__c> branches = TestDataFactory.createBranch(1);
        branches[0].Branch_ID__c = '112233';
        insert branches;
        
        List<Address__c> lstAddress = TestDataFactory.createLoanApplicantAdd(1, null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id, Name, First_Name__c, Last_Name__c,
                                     (Select Id, Residence_Type__c, State__c, Address_Line_1__c,
                                      Zip_Code__r.Area_Code__c, Zip_Code__c, Address_Line_2__c, City__c,
                                      Applicant__c from Addresses__r) 
                                     from Applicant__c 
                                     WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE
                                     LIMIT 1];
        
        Applicant__c tmpApplicant2 = [SELECT Id, Loan__c FROM Applicant__c WHERE Id = :lstAddress[0].Applicant__c LIMIT 1];
        
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Id = :tmpApplicant2.Loan__c LIMIT 1];
     
        opprt.DO_Issuance_Date__c = System.today();
        opprt.Branch__c = branches[0].Id;
        update opprt;
        
        // Create Integration Master for SOA Report
        Integration_Master__c intMaster = new Integration_Master__c();
        intMaster.Name = 'GenerateSOAReportNew';
        intMaster.Http_Method__c = 'POST';
        intMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/generateSOAReport';
        intMaster.Content_Type__c = 'application/json';
        intMaster.User_Friendly_Label__c = 'Generate SOA Report';
        intMaster.Active__c = true;
        intMaster.Success_Code__c = 200;
        insert intMaster;
        
        // Create Integration Checklist
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, intMaster.Id);
        insert lstIntchecklist;
        
        // Update current user with SAP_Id
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        currentUser.SAP_Id__c = 'SAP12345';
        update currentUser;
    }
    
    /*******************************************************************************************************
    * @description Test getSOAReport method with valid data - Success scenario
    */
    @IsTest
    public static void testGetSOAReportSuccess() {
        // Get test data
        Opportunity opprt = [SELECT Id 
                             FROM Opportunity 
                             WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE 
                             LIMIT 1];
        
        User testUser = [SELECT Id, SAP_Id__c FROM User WHERE Id = :UserInfo.getUserId()];
        
        // Use string variable for contract number
        String contractNumber = TEST_CONTRACT_NUMBER;
      
        // Create mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","data":{"reportData":"JVBERi0xLjQKJaqrrK0KMSAwIG9iago8PAovQ3JlYXRvciA=","contractNumber":"' + contractNumber + '"},"message":"Report generated successfully"}';
        
        Test.startTest();
        System.runAs(testUser) {
            // Set mock for HTTP callout
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method under test
            IntegrationUtility.ResponseWrapper response = SOAReportIntegrationHandler.getSOAReport(opprt.Id, contractNumber);
            
            // Assertions
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertEquals(200, response.statusCode, 'Status code should be 200');
            System.assert(response.response.contains('success'), 'Response should contain success');
        }
        Test.stopTest();
        
        // Verify Integration Checklist was created
        List<Integration_Checklist__c> checklists = [SELECT Id, Loan__c, Is_Latest__c, Reference_ID__c 
                                                      FROM Integration_Checklist__c 
                                                      WHERE Loan__c = :opprt.Id 
                                                      AND Is_Latest__c = true];
        System.assertEquals(1, checklists.size(), 'One integration checklist should be created');
        System.assertNotEquals(null, checklists[0].Reference_ID__c, 'Reference ID should not be null');
    }
    
    /*******************************************************************************************************
    * @description Test getSOAReport method with null contract number - Negative scenario
    */
    @IsTest
    public static void testGetSOAReportNullContractNumber() {
        // Get test data
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        
        Test.startTest();
        System.runAs(testUser) {
            // Call the method with null contract number
            IntegrationUtility.ResponseWrapper response = SOAReportIntegrationHandler.getSOAReport(opprt.Id, null);
            
            // Assertions
            System.assertEquals(null, response, 'Response should be null when contract number is null');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description Test getSOAReport method with blank opportunity Id - Negative scenario
    */
    @IsTest
    public static void testGetSOAReportBlankOpportunityId() {
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        
        Test.startTest();
        System.runAs(testUser) {
            // Call the method with blank opportunity ID
            IntegrationUtility.ResponseWrapper response = SOAReportIntegrationHandler.getSOAReport('', TEST_CONTRACT_NUMBER);
            
            // Assertions
            System.assertEquals(null, response, 'Response should be null when opportunity ID is blank');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description Test getSOAReport when Integration Master is not found - Exception scenario
    */
    @IsTest
    public static void testGetSOAReportMasterNotFound() {
        // Get test data
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        
        // Delete the Integration Master to simulate not found scenario
        delete [SELECT Id FROM Integration_Master__c WHERE Name = 'GenerateSOAReportNew'];
        
        Test.startTest();
        System.runAs(testUser) {
            Boolean exceptionThrown = false;
            try {
                // Call the method - should throw exception
                SOAReportIntegrationHandler.getSOAReport(opprt.Id, TEST_CONTRACT_NUMBER);
            } catch (Exception e) {
                exceptionThrown = true;
                System.assert(e.getMessage().contains('Master record not found'), 'Exception message should mention master record not found');
            }
            System.assert(exceptionThrown, 'Exception should be thrown when master record not found');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description Test getSOAReport with API failure - Error scenario
    */
    @IsTest
    public static void testGetSOAReportAPIFailure() {
        // Get test data
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        
        // Create mock error response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response = '{"status":"error","message":"Internal server error","errorCode":"ERR500"}';
        
        Test.startTest();
        System.runAs(testUser) {
            // Set mock for HTTP callout
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method under test
            IntegrationUtility.ResponseWrapper response = SOAReportIntegrationHandler.getSOAReport(opprt.Id, TEST_CONTRACT_NUMBER);
            
            // Assertions
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertEquals(500, response.statusCode, 'Status code should be 500');
            System.assert(response.response.contains('error'), 'Response should contain error');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description Test performDML method
    */
    @IsTest
    public static void testPerformDML() {
        // Get test data
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        
        // Create mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success"}';
        
        Test.startTest();
        System.runAs(testUser) {
            // Set mock for HTTP callout
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call getSOAReport which internally uses performDML
            IntegrationUtility.ResponseWrapper response = SOAReportIntegrationHandler.getSOAReport(opprt.Id, TEST_CONTRACT_NUMBER);
            
            // Explicitly call performDML
            SOAReportIntegrationHandler.performDML();
            
            // Assertions
            System.assertNotEquals(null, response, 'Response should not be null');
        }
        Test.stopTest();
        
        // Verify data was persisted
        List<Integration_Checklist__c> checklists = [SELECT Id FROM Integration_Checklist__c WHERE Loan__c = :opprt.Id];
        System.assert(checklists.size() > 0, 'Integration checklist should be persisted');
    }
    
    /*******************************************************************************************************
    * @description Test generateRequest method - IntegrationHandler interface implementation
    */
    @IsTest
    public static void testGenerateRequest() {
        Test.startTest();
        SOAReportIntegrationHandler handler = new SOAReportIntegrationHandler();
        List<Object> result = handler.generateRequest(new List<Object>());
        Test.stopTest();
        
        // Assertions
        System.assertEquals(null, result, 'generateRequest should return null as per implementation');
    }
    
    /*******************************************************************************************************
    * @description Test getSOAReport with different user without SAP_Id
    */
    @IsTest
    public static void testGetSOAReportUserWithoutSAPId() {
        // Get test data
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        // Create a test user without SAP_Id
        User testUser = [SELECT Id, SAP_Id__c FROM User WHERE Id = :UserInfo.getUserId()];
        testUser.SAP_Id__c = null;
        update testUser;
        
        // Create mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success"}';
        
        Test.startTest();
        System.runAs(testUser) {
            // Set mock for HTTP callout
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method - should handle null SAP_Id
            IntegrationUtility.ResponseWrapper response = SOAReportIntegrationHandler.getSOAReport(opprt.Id, TEST_CONTRACT_NUMBER);
            
            // Assertions
            System.assertNotEquals(null, response, 'Response should not be null even with null SAP_Id');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description Test getSOAReport with empty application date parameter
    */
    @IsTest
    public static void testGetSOAReportWithEmptyAppDate() {
        // Get test data
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        
        // Create mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","data":{"reportData":"JVBERi0xLjQK"}}';
        
        Test.startTest();
        System.runAs(testUser) {
            // Set mock for HTTP callout
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method - appDate is passed as empty string in the public method
            IntegrationUtility.ResponseWrapper response = SOAReportIntegrationHandler.getSOAReport(opprt.Id, TEST_CONTRACT_NUMBER);
            
            // Assertions
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertEquals(200, response.statusCode, 'Status code should be 200');
        }
        Test.stopTest();
    }
}