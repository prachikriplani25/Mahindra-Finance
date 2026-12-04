/**========================================================================================
* Name: ENachCheckStatusIntegrationHandlerTest
* Description: The handler class to test ENachCheckStatusHandler
* Created Date: [05/07/2023]
* Created By: Pragya Awasthi 
===========================================================================================*/
@isTest
public class ENachStatusCheckIntegrationHandlerTest {
/*******************************************************************************************************
* @description Test Data Setup
*/
    
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today];
        Opportunity opprt = [SELECT Id From Opportunity Where createddate = today LIMIT 1];
        
		List<Banking_Detail__c> bankingDetails = TestDataFactory.createBankingDetail(1, objApplicant.Id);
        bankingDetails[0].Applicant__c = objApplicant.Id;
        bankingDetails[0].Mandate_Status__c = 'Started';
        insert bankingDetails;
        
        List<Integration_Master__c> eNachMaster = TestDataFactory.createIntegrationMastereNachforEMandateRegister(1, 'enachstatuscheck');
        insert eNachMaster;
        
        List<Integration_Master__c> lstStatusCheckIntegMasterlist = TestDataFactory.createIntegrationMaster(1);
        lstStatusCheckIntegMasterlist[0].Name = 'eNachAPIStatusCheck';
        lstStatusCheckIntegMasterlist[0].Http_Method__c = 'POST';
        insert lstStatusCheckIntegMasterlist;
        
       	List<Integration_Checklist__c> lstIntegChecklist = TestDataFactory.createIntegrationChecklist(1, eNachMaster[0].Id);
        lstIntegChecklist[0].Identifier_Number__c = 'Test_Identifier';
        lstIntegChecklist[0].Is_Latest__c = true;
        lstIntegChecklist[0].Banking_Detail__c = bankingDetails[0].Id;
        lstIntegChecklist[0].Applicant__c = objApplicant.Id;
        insert lstIntegChecklist;
        
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
    }
    
/*******************************************************************************************************
* @description To test the GenerateRequest method in the main class 
*/
    
    @IsTest
    public static void testGenerateRequest() {
        // Create test data
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Banking_Detail__r.ENach_Authentication_Mode__c, Identifier_Number__c,Reference_ID__c, CreatedDate from Integration_Checklist__c Where createddate = today LIMIT 1];

        List<Object> lsteNachRequestList = new List<Object>();
        // Add test data to a list
        List<Object> eNachRecordList = new List<Object>{objIntgChecklist};
            
        Test.startTest();
        System.runAs(new User(Id = UserInfo.getUserId())) {
            // Call the method being tested
            ENachStatusCheckIntegrationHandler eNachHandler = new ENachStatusCheckIntegrationHandler();
            lsteNachRequestList = eNachHandler.generateRequest(eNachRecordList);
        }
        Test.stopTest();
        // Verify the results
        Assert.isNotNull(lsteNachRequestList);
    }
    
    /*******************************************************************************************************
* @description To test the GeneratePlatformEvents method in the main class 
*/
    
    @isTest
    public static void testGeneratePlatformEvents() {
        // Create test data
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Identifier_Number__c,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];

        List<Object> lsteNachRequestList = new List<Object>();
        // Add test data to a list
        List<Object> eNachRecordList = new List<Object>{objIntgChecklist};
            
        Test.startTest();
        System.runAs(new User(Id = UserInfo.getUserId())) {
            // Call the method being tested
            ENachStatusCheckIntegrationHandler eNachHandler = new ENachStatusCheckIntegrationHandler();
            lsteNachRequestList = eNachHandler.generatePlatformEvents(eNachRecordList);
        }
        Test.stopTest();
        Assert.isNull(lsteNachRequestList);
    }
    
    
    /*******************************************************************************************************
	* @description To test the GetENachStatus method in the main class
	*/
    @IsTest
    public static void testGeteNachStatus() {
        // Create test data
        Integration_Checklist__c objIntgChecklist = [Select Id, Status__c, Applicant__c, Name, Identifier_Number__c,Reference_ID__c, Banking_Detail__C, CreatedDate from Integration_Checklist__c Where createddate = today LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"consumer_ref_no":"NH1000050919", "created_date":"04-Jul-2023", "trxn_no":"624d56bf-f708-4929-b3f3-4b030bc02b25", "merchantid":"883798", "subbillerid":"661409", "status":"Failed"}';
        
        // Set up mock
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = ENachStatusCheckIntegrationHandler.geteNachStatus(objIntgChecklist.Applicant__c, objIntgChecklist.Banking_Detail__c);
            
            Test.stopTest();  
            
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
        } 
    }
}