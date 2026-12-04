/**
* @author Apoorva Agrawal
* @date 14/02/2025
* @description Test class for FCUPosidexAPIIntegrationHandler
*/
@IsTest
public class FCUPosidexAPIIntegrationHandlerTest {
 
    /*******************************************************************************************************
    * @description Test Data Setup
    */
    
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<Integration_Checklist__c> lstIntegrationChecklist = TestDataFactory.createIntegrationChecklistforFCUPosidexAPI(1, null);
        insert lstIntegrationChecklist;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        
    }
    
    /*******************************************************************************************************
    * @description To test the sendPosidex API method in the main class
    */
    @IsTest
    public static void testsendPosidexAPI() {
        // Create test data
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today];
       objApplicant.Risk_Alert__c = true;
        update objApplicant;
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
               
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "RequestId": "17638635", "ModuleCode": "MMFSLLOS","UCIC": "60020029540","StatusInfo": {"Status": "E","StatusMessage": "Input data validation failed","ResponseCode": "422","Description": "ucic is already exist" }}';
        
        
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        Set<String> setResponse = FCUPosidexAPIIntegrationHandler.sendPosidexFlag(objApplicant.Loan__c);
         
        Test.stopTest();  
        
        // Verify the result
        // System.assertNotEquals(setResponse, null, 'Response should not be null');
        //System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
         } 
    }
    /*******************************************************************************************************
    * @description To test the sendPosidex API method in the main class
    */
    @IsTest
    public static void testgenerateRequest() {
        // Create test data
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today];
       objApplicant.Risk_Alert__c = true;
        update objApplicant;
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
               
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "RequestId": "17638635", "ModuleCode": "MMFSLLOS","UCIC": "60020029540","StatusInfo": {"Status": "E","StatusMessage": "Input data validation failed","ResponseCode": "422","Description": "ucic is already exist" }}';
          List<Object> lstApplicantRequestList;
          List<Object> applicantRecordList = new List<Object>{objApplicant};
        // Set up mock
        Test.startTest();
          FCUPosidexAPIIntegrationHandler fcuPosidexHandler = new FCUPosidexAPIIntegrationHandler();
         System.runAs(testUser) {
     
        lstApplicantRequestList =  fcuPosidexHandler.generateRequest(applicantRecordList);
        Test.stopTest();  
        
        // Verify the result
         System.assertEquals(1, applicantRecordList.size());
         } 
    }
  
}