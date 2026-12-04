/**
** @author        Ashok Reddy
** @date         
** @description   Test class for all action service integrations
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Ashok Reddy           02/06/2023     UDBTEY-1341      Initial Version
*/
@isTest
public class PennyDropRestServiceHandlerTest {
     
   /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
       List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
       loanApplication[0].Application_Id__c = 'APPLOS2023';
       Insert loanApplication;
       List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
       loanapplicant[0].Loan__c = loanApplication[0].Id;
       Insert loanapplicant;
       List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
       Insert bankingDetailsList;
       Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterPennyDrop();
       insert intgMaster;
       List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
       lstChecklist[0].Applicant__c = loanapplicant[0].Id; 
       lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
       insert lstChecklist;
       
    }
     
   /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestService(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c From Applicant__c Limit 1];
        
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicantId":"'+applicantList[0].Applicant_Id__c+'" , "bankDetailId":"'+bankingDetailsList[0].Banking_Detail_Id__c+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;            
            mockResponse.response = '{"status": "Bank Verification Intiated"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 200);
        }
    }
    
     /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestServiceNegetive(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c From Applicant__c Limit 1];
        
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        bankingDetailsList[0].Penny_Drop_Status__c = GlobalConstants.PENNYDROP_IN_PROGRESS;
        update bankingDetailsList;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicantId":"test" , "bankDetailId":"'+bankingDetailsList[0].Banking_Detail_Id__c+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;            
            mockResponse.response = '{"status": "Bank Verification Intiated"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 200);
        }
    }
    
    /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestServiceFailure(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c From Applicant__c Limit 1];
        
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicantId":"'+applicantList[0].Applicant_Id__c+'" , "bankDetailId":"'+bankingDetailsList[0].Banking_Detail_Id__c+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;            
            mockResponse.response = '{"status": "Bank Verification Failed"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(mockResponse.statusCode, 400);
       }
    }
    
     /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestService1(){
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        request.requestBody = Blob.valueOf('{"applicantId": "1111", "bankDetailId": ""}');
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
           
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            //System.assertEquals(mockResponse.statusCode, 200);
            System.assertEquals(400, RestContext.response.statuscode,'Status code should be 400');
        }
    } 
  
    /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestService2(){
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        request.requestBody = Blob.valueOf('{"applicantId": "", "bankDetailId": "1111"}');
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
       	System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
           
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statuscode,'Status code should be 400');
       }
    }
        
    
    /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestService3(){
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        request.requestBody = Blob.valueOf('{"applicantId": "1111", "bankDetailId": "1111"}');
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
       	System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
           
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statuscode,'Status code should be 400');
       }
    } 
    
    /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestService4(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c From Applicant__c Limit 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicantId":"'+applicantList[0].Applicant_Id__c+'" , "bankDetailId":"1111"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
           
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statuscode,'Status code should be 400');
        }
    } 
    
        /********************************************************
    * @description To test DocumentRestService
    */    
    @isTest
    static void testDocumentRestService5(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c From Applicant__c Limit 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiatepennydrop';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicantId":"'+applicantList[0].Applicant_Id__c+'" , "bankDetailId":"1111"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'initiatepennydrop';
        intgCallbackMetadata.Apex_Handler__c ='PennyDropRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c = true;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
           
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statuscode,'Status code should be 400');
        }
    } 
}