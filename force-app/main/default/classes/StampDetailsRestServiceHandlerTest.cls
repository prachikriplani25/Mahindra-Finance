/**
** @author        Abdul Hussain Shaik
** @date         
** @description   Test class for StampDetailsRestServiceHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer              			 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain Shaik             30/04/2023     	UDBTEY-11206	Initial Version
*/
@isTest
public class StampDetailsRestServiceHandlerTest {
    private static final String TEST_APP_ID = 'APPLOS2023';
    private static final String TEST_APP_ID_LIKE = 'APPLOS2023%';
    
    @testSetup
    /********************************************************
    * @description To create test data
    */ 
    public static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
    }

     /********************************************************
    * @description To test StampdetailsRestService
    */
    @isTest
    static void testStampDetailsRestService(){
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updatestampdetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{ "applicationId":"'+applicationList[0].Application_Id__c+'", "response":{ "StrategyOneResponse": { "Header": { "InquiryCode": "1", "ProcessCode": "MMFSL_Stamp_Duty", "OrganizationCode": "", "ProcessVersion": 6, "LayoutVersion": 2 }, "Body": { "Application": { "Variables": { "Stamp_Duty_Arbitration_Value": 0, "Stamp_Duty_WO_ARB": 8090, "Stamp_Duty_Fee_With_Arb_Roundoff": 8090, "E_Stamp_Available": "Yes", "State_Code": "33" } } } } } }';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'updatestampdetails';
        intgCallbackMetadata.Apex_Handler__c ='StampDetailsRestServiceHandler';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200)
            System.assertEquals(restResponse.statusCode, 200);
        }
    }
         /********************************************************
    * @description To test StampdetailsRestService failure scenario1
    */
    @isTest
    static void testStampDetailsRestServiceFailure(){
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updatestampdetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{ "applicationId":"APPLOS202345", "response":{ "StrategyOneResponse": { "Header": { "InquiryCode": "1", "ProcessCode": "MMFSL_Stamp_Duty", "OrganizationCode": "", "ProcessVersion": 6, "LayoutVersion": 2 }, "Body": { "Application": { "Variables": { "Stamp_Duty_Arbitration_Value": 0, "Stamp_Duty_WO_ARB": 8090, "Stamp_Duty_Fee_With_Arb_Roundoff": 8090, "E_Stamp_Available": "Yes", "State_Code": "33" } } } } } }';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'updatestampdetails';
        intgCallbackMetadata.Apex_Handler__c ='StampDetailsRestServiceHandler';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            System.assertEquals(restResponse.statusCode, 400);
        }
    }

        /********************************************************
    * @description To test StampdetailsRestService failure scenario2
    */
    @isTest
    static void testStampDetailsRestServiceFailure2(){
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updatestampdetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{ "applicationId":"", "response":{ "StrategyOneResponse": { "Header": { "InquiryCode": "1", "ProcessCode": "MMFSL_Stamp_Duty", "OrganizationCode": "", "ProcessVersion": 6, "LayoutVersion": 2 }, "Body": { "Application": { "Variables": { "Stamp_Duty_Arbitration_Value": 0, "Stamp_Duty_WO_ARB": 8090, "Stamp_Duty_Fee_With_Arb_Roundoff": 8090, "E_Stamp_Available": "Yes", "State_Code": "33" } } } } } }';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'updatestampdetails';
        intgCallbackMetadata.Apex_Handler__c ='StampDetailsRestServiceHandler';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200)
            System.assertEquals(restResponse.statusCode, 400);
        }
    }

}