@IsTest
public class SendEmandateSMSIntegrationHandlerTest {
	/*******************************************************************************************************
    * @description Test Data Setup
    */
    
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,Loan__c,
                                     (Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,
                                      Address_Line_2__c,City__c,Applicant__c from Addresses__r) 
                                     from Applicant__c Where Id =: lstAddress[0].Applicant__c];
        Opportunity opp = new Opportunity(Id = objApplicant.Loan__c, Loan_Account_Number__c = 'LOAN0001');
        update opp;
        List<Banking_Detail__c> bankingDetails = TestDataFactory.createBankingDetail(1,objApplicant.Id);
        bankingDetails[0].Mode_for_ACH_Mandate__c = 'E-NACH';
        insert bankingDetails;
        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, opp.Id);
        insert repaymentDetails;
        Repayment_Schedule__c repaymentSchedule = TestDataFactory.createRepaymentScheduleRecords(1, repaymentDetails[0].Id)[0];
        repaymentSchedule.Date__c = System.today();
        repaymentSchedule.Repayment_Detail__c = repaymentDetails[0].Id;
        insert repaymentSchedule;        
        List<Integration_Master__c> master = TestDataFactory.createIntegrationMaster(1);
        master[0].Name = 'SendEmandateSMS';
        master[0].Log_Level__c = 'Log with Request and Response';
        insert master;
        List<Integration_Checklist__c> checklist = TestDataFactory.createIntegrationChecklist(1, master[0].Id);
        insert checklist;
    }
    
    /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testAddDMSDocument() {
        // Create test data
		Banking_Detail__c bankingdetail = [Select Id,Applicant__c From Banking_Detail__c 
                                           Where Bank_Branch_Master__r.Bank_Code__c = '1234' Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        IntegrationUtility.ResponseWrapper actualResponse = SendEmandateSMSIntegrationHandler.sendEmandateSMS(bankingdetail.Applicant__c, bankingdetail.Id);
         
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
         } 
    }
    
    /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testAddDMSDocumentWithUPI() {
        // Create test data
		Banking_Detail__c bankingdetail = [Select Id,Applicant__c From Banking_Detail__c 
                                           Where Bank_Branch_Master__r.Bank_Code__c = '1234'
                                           Limit 1];
        bankingdetail.Mode_for_ACH_Mandate__c = 'UPI';
        update bankingdetail;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        IntegrationUtility.ResponseWrapper actualResponse = SendEmandateSMSIntegrationHandler.sendEmandateSMS(bankingdetail.Applicant__c, bankingdetail.Id);
         
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
         } 
    }
    
     /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testAddDMSDocumentWithEmandate() {
        // Create test data
		Banking_Detail__c bankingdetail = [Select Id,Applicant__c From Banking_Detail__c 
                                           Where Bank_Branch_Master__r.Bank_Code__c = '1234' Limit 1];
        bankingdetail.Mode_for_ACH_Mandate__c = 'E-Mandate';
        update bankingdetail;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        IntegrationUtility.ResponseWrapper actualResponse = SendEmandateSMSIntegrationHandler.sendEmandateSMS(bankingdetail.Applicant__c, bankingdetail.Id);
         
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
         } 
    }
    
    /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testWithoutBankingDetail() {
        // Create test data
		List<Banking_Detail__c> bankingDetailList = [Select Id,Applicant__c From Banking_Detail__c Limit 1];
        delete bankingDetailList;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            try{
                // Call the method being tested
                IntegrationUtility.ResponseWrapper actualResponse = SendEmandateSMSIntegrationHandler.sendEmandateSMS(null, bankingDetailList[0].Id);
            }
            catch(GenericException ex){
                system.assertEquals('ER0023', ex.errorCode);
            }
            Test.stopTest();  
         }
    }
}