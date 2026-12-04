/**
* @author Gutha Yashwanth
* @date 25/10/2024
* @description Test class for SOAAutoFinAPIHandler
*/
@IsTest
public class SOAAutoFinAPIHandlerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
	/*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE Loan__r.Application_Id__c LIKE 'ApplicationId-122%'];
        
        Applicant__c tmpApplicant = [SELECT Id, Loan__c FROM Applicant__c WHERE Id = :lstAddress[0].Applicant__c LIMIT 1];
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Id = :tmpApplicant.Loan__c LIMIT 1];
        opprt.DO_Issuance_Date__c = system.today();
        opprt.Application_Number__c = '123423432';
        update opprt;
        
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterSOAAutofin(1);
        insert lstIntMaster;
        
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
    }
    /*******************************************************************************************************
    * @description To test the callSOAReportAPI method in the main class
    */
    @IsTest
    public static void testGetSOADocument() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        Opportunity opprt = [SELECT Id,BE_Code__c,CreatedDate,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"contractNo": "7920414","fromDate": "30-Apr-2020","afcRate": "36","generatedFrom": "Mobile","status": "SOA not generated for given contract ","empcode": "9870327871","dateOfGen": "10/18/2024 11:56:37 PM","browser": "","ipAddress": "10.160.15.213","imageurl": "","signature": null,"appn_no": null}';
              
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            String contractNumber = '7920414';
            string appDate = string.valueof(opprt.CreatedDate.date());
            String appNo = opprt.Application_Number__c;
            Object result = SOAAutoFinAPIHandler.getSOAReport(contractNumber, opprt.BE_Code__c, appDate, appNo, 'HRFhBomVNSPA1UNqB', opprt.Id);
            
            //List<Object> result = SOAAutoFinAPIHandler.getSOAReport('7920414',Integer.valueOf(opprt.BE_Code__c),opprt.CreatedDate.date(),Integer.valueOf(opprt.Application_Number__c),'HRFhBomVNSPA1UNqB',opprt.Id);
        } 
        Test.stopTest(); 
    }
    
    /*******************************************************************************************************
    * @description To test the callSOAReportAPI method when Integration Master is not found (Line 43)
    */
    @IsTest
    public static void testGetSOADocumentNoMaster() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        // Delete the Integration Master to test the exception path
        List<Integration_Master__c> lstIntMaster = [SELECT Id FROM Integration_Master__c WHERE Http_Method__c = 'POST'];
        delete lstIntMaster;
        
        Opportunity opprt = [SELECT Id,BE_Code__c,CreatedDate,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
              
        Test.startTest();
        System.runAs(testUser) {
            String contractNumber = '7920414';
            string appDate = string.valueof(opprt.CreatedDate.date());
            String appNo = opprt.Application_Number__c;
            
            try {
                Object result = SOAAutoFinAPIHandler.getSOAReport(contractNumber, opprt.BE_Code__c, appDate, appNo, 'HRFhBomVNSPA1UNqB', opprt.Id);
                System.assert(false, 'Expected GenericException was not thrown');
            } catch (GenericException ex) {
                System.assert(ex.getMessage().contains('Master record not found'), 'Exception message should contain "Master record not found"');
            }
        } 
        Test.stopTest(); 
    }
    
    /*******************************************************************************************************
    * @description To test the generateRequest method (Lines 82-83)
    */
    @IsTest
    public static void testGenerateRequest() {
        Test.startTest();
        SOAAutoFinAPIHandler handler = new SOAAutoFinAPIHandler();
        List<Object> testList = new List<Object>();
        List<Object> result = handler.generateRequest(testList);
        System.assertEquals(null, result, 'generateRequest should return null');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test the performDML method and ensure line 60 coverage
    */
    @IsTest
    public static void testPerformDMLWithUtilityInstance() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        Opportunity opprt = [SELECT Id,BE_Code__c,CreatedDate,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"contractNo": "7920414","fromDate": "30-Apr-2020","afcRate": "36","generatedFrom": "Mobile","status": "SOA generated successfully","empcode": "9870327871","dateOfGen": "10/18/2024 11:56:37 PM","browser": "","ipAddress": "10.160.15.213","imageurl": "","signature": null,"appn_no": null}';
              
        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            String contractNumber = '7920414';
            string appDate = string.valueof(opprt.CreatedDate.date());
            String appNo = opprt.Application_Number__c;
            
            // Call the method which internally calls performDML
            IntegrationUtility.ResponseWrapper result = SOAAutoFinAPIHandler.callSOAReportAPI(
                contractNumber, 
                opprt.BE_Code__c, 
                appDate, 
                appNo, 
                'HRFhBomVNSPA1UNqB', 
                opprt.Id
            );
            
            // Explicitly call performDML to ensure coverage
            SOAAutoFinAPIHandler.performDML();
            
            System.assertNotEquals(null, result, 'Response should not be null');
        } 
        Test.stopTest(); 
    }
    
    /*******************************************************************************************************
    * @description To test with null contract number to cover line 60 path
    */
    @IsTest
    public static void testGetSOADocumentNullContract() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        Opportunity opprt = [SELECT Id,BE_Code__c,CreatedDate,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
              
        Test.startTest();
        System.runAs(testUser) {
            string appDate = string.valueof(opprt.CreatedDate.date());
            String appNo = opprt.Application_Number__c;
            
            // Call with null contract number to test the early return path
            IntegrationUtility.ResponseWrapper result = SOAAutoFinAPIHandler.getSOAReport(
                null, 
                opprt.BE_Code__c, 
                appDate, 
                appNo, 
                'HRFhBomVNSPA1UNqB', 
                opprt.Id
            );
            
            System.assertEquals(null, result, 'Response should be null for null contract number');
        } 
        Test.stopTest(); 
    }
}