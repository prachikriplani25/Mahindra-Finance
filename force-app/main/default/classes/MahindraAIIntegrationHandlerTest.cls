/**
* @author Kavithanbabu Sundaramoorthy
* @description Test class for FCUAPIIntegrationHandler
*/
@IsTest
public class MahindraAIIntegrationHandlerTest {
    
    /*******************************************************************************************************
    * @description Test Data Setup
    * @author Kavithanbabu Sundaramoorthy
    * @param N/A
    * @param N/A
    */
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Integration_Master__c masterRecord = TestDataFactory.createIntegrationMasterOneAppNotification();
        insert masterRecord;
        
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Name = GlobalConstants.MF_AI_NOTIFICATION;
        insert masters;

    }
    
    /*******************************************************************************************************
    * @description  To test the Mahindra AI method in the main class  
    * @author Kavithanbabu Sundaramoorthy
    * @param N/A
    * @param N/A
    */
    
	@IsTest
    public static void testCallMahindraAIAPI() {
        List<Opportunity> loanApplicationList = [Select Id,StageName from Opportunity limit 1];
        loanApplicationList[0].StageName = 'Post Sanction';
        update loanApplicationList;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"message":"notification triggered successfully"}';
        List <Object> recordList = new List <Object>();
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            MahindraAIIntegrationHandler mfAI = new MahindraAIIntegrationHandler();
            mfAI.generateRequest(recordList);
            List<String> responses = MahindraAIIntegrationHandler.callMahindraAIAPI(loanApplicationList);
            
            System.assertEquals(1, responses.size(), 'Response size should be 1');
            System.assertEquals('200', responses[0], 'Response status code should be 200');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description  To test the Mahindra AI method in the main class  
    * @author Kavithanbabu Sundaramoorthy
    * @param N/A
    * @param N/A
    */
    
	@IsTest
    public static void testCallMahindraAIAPIPreDo() {
        List<Opportunity> loanApplicationList = [Select Id,StageName from Opportunity limit 1];
        loanApplicationList[0].StageName = 'Pre-DO';
        update loanApplicationList;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"message":"notification triggered successfully"}';
        List <Object> recordList = new List <Object>();
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            MahindraAIIntegrationHandler mfAI = new MahindraAIIntegrationHandler();
            mfAI.generateRequest(recordList);
            List<String> responses = MahindraAIIntegrationHandler.callMahindraAIAPI(loanApplicationList);
            
            System.assertEquals(1, responses.size(), 'Response size should be 1');
            System.assertEquals('200', responses[0], 'Response status code should be 200');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description  To test the Mahindra AI method in the main class  
    * @author Kavithanbabu Sundaramoorthy
    * @param N/A
    * @param N/A
    */
	@IsTest
    public static void testRetry() {
        // Test data setup
        Integration_Checklist__c checklistRecord = new Integration_Checklist__c();
        checklistRecord.Is_Latest__c = true;
        insert checklistRecord;
        
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];

        List<Opportunity> loanApplicationList = [Select Id,StageName from Opportunity limit 1];
        loanApplicationList[0].StageName = 'Pre-DO';
        update loanApplicationList;

        checklistRecord.Loan__c = loanApplicationList[0].Id;
        update checklistRecord;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"message":"notification triggered successfully"}';

        // Test the retry method
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            MahindraAIIntegrationHandler handler = new MahindraAIIntegrationHandler();
        	IntegrationUtility.ResponseWrapper response = handler.retry(checklistRecord);
            
            // Verify the response
            System.assertNotEquals(null, response, 'Response should not be null');
        	System.assertEquals(200, response.statusCode, 'Status code should be 200');
        }
        Test.stopTest();

        // Verify the checklist record update
        checklistRecord = [SELECT Is_Latest__c FROM Integration_Checklist__c WHERE Id = :checklistRecord.Id];
        System.assertEquals(true, checklistRecord.Is_Latest__c, 'Is_Latest__c should be false');
    }

}