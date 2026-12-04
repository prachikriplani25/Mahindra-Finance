/**
* @author Mukund Mundada
* @date 14/02/2025
* @description Test class for FCUNotificationForPV
*/
@IsTest
public class FCUNotificationForPVTest {
 
    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    /*******************************************************************************************************
    * @description Test Data Setup
    */
    
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<Integration_Checklist__c> lstIntegrationChecklist = TestDataFactory.createIntegrationChecklistforFCUPosidexAPI(1, null);
        insert lstIntegrationChecklist;
        Integration_Master__c objIntgMaster = new Integration_Master__c ( Name=GlobalConstants.FCU_NOTIFICATION_FOR_PV, Http_Method__c='POST',End_Point_URL__c='callout:APIGee_Credentials/dedupe/v1/addFraudRecord');
        insert objIntgMaster;
    }
    
    /*******************************************************************************************************
    * @description To test the sendPosidex API method in the main class
    */
    @IsTest
    public static void testsendPosidexAPI() {
        Opportunity opprt = [SELECT Id,Application_Id__c,FCU_Sampled_Status__c,FCU_Sampler_Remarks__c,FCU_Vendor_Remarks__c,FCU_Manager_Remarks__c,FCU_Action_Date_Time__c,RecordTypeId,FCU_Status__c,CPC_Post_Sanction_Task_Status__c,CPC_Dedupe_Tasks_Status__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        opprt.FCU_Status__c='FCU Approved';
        update opprt;
        // Create test data
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        update lstIntgChecklist[0];
               
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "RequestId": "17638635", "ModuleCode": "MMFSLLOS","UCIC": "60020029540","StatusInfo": {"Status": "E","StatusMessage": "Input data validation failed","ResponseCode": "422","Description": "ucic is already exist" }}';
        

        System.runAs(testUser) {
            // Set up mock
        	Test.startTest();
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            FCUNotificationForPV.InputVariables inputVariables= new FCUNotificationForPV.InputVariables();
            inputVariables.oppRecord=opprt;
            List<FCUNotificationForPV.InputVariables> inputVariablesList= new List<FCUNotificationForPV.InputVariables>();
            inputVariablesList.add(inputVariables);
            // Call the method being tested
            FCUNotificationForPV.validateFCUDetails(inputVariablesList);
            FCUNotificationForPV FCUNotification=new FCUNotificationForPV();
            FCUNotification.generateRequest(inputVariablesList);
            
            Test.stopTest();  
        } 
    }
}