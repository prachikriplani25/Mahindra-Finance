/**
** @author        Bhavesh Sharma
** @date          11/07/2023
** @description   Test class for ApprovalCreationRestServiceHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bhavesh Sharma         11/07/2023     UDBTEY-1796      Initial Version
*/
@IsTest
public class ApprovalCreationRestServiceHandlerTest {
	
    /********************************************************
	* @description To created test data
	*/
    @testSetup
    public static void testSetup(){
        // Create test data
        // 
        List<Branch__c> lstBranch = TestDataFactory.createBranch(1);
        insert lstBranch;

        List<Opportunity> oppList = TestDataFactory.createLoanApplication(10);
        oppList[0].Application_Id__c = 'SanctionApplication';
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Credit decision';
        oppList[0].Credit_Approver__c = UserInfo.getUserId();
        oppList[0].Branch__c = lstBranch[0].Id;
        insert oppList;
        
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        //loanapplicant[0].Department_Name__c = 'Loans'; RG 1107 US1799 Commented as field removed
        //loanapplicant[0].Designation__c = 'Staff'; RG 1107 US1799 Commented as field removed
        loanapplicant[0].Nature_of_Employment__c = 'Manufacturing';
        //loanapplicant[0].Organization_Name__c = 'Salesforce'; RG 1107 US1799 Commented as field removed
        loanapplicant[0].Loan__c = oppList[0].Id;
        Insert loanapplicant;
        List<User> lstSalesUser;
        System.runas(new User(Id = Userinfo.getUserId())){
            lstSalesUser = TestDataFactory.createTestUsers('Sales', 1);
            insert lstSalesUser;
        }
        List<Approval_Matrix__c> lstApprovalMatrixAbm = TestDataFactory.createApprovalMatrix(1,lstSalesUser[0].Id,lstBranch[0].Id,'Sales Underwriting','L1','BAU',null,null);
        insert lstApprovalMatrixAbm;  
    }
    
    @IsTest
    public static void testApprovalCreation(){
        List<Opportunity> applications = [SELECT Id, Application_Id__c From Opportunity WHERE Application_Id__c = 'SanctionApplication'];        
        String jsonRequestBody = '{"Requested_Annual_Interest_Rate__c": 9,"Requested_LTV__c":80,"Requested_Processing_Charges__c":3000, "Requested_Tenure__c":60,"Offered_Annual_Interest_Rate__c": 9,"Offered_LTV__c": 7,"Offered_Processing_Charges__c":3000,"Approving_Authority_Level__c":"L1","Offered_Tenure__c":60,"Type__c":"Sanction","Stage__c": "Post Sanction","Sub_Stage__c":"Deviation","Tag__c":"Pre-Approved","Loan__r":{"Application_Id__c":"'
            					+ applications[0].Application_Id__c + '"},"Approval_Status__c":"Submitted","Type__c":"Sanction"}';
    	RestRequest request = new RestRequest();
        request.requestURI = '/action/createapproval';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = jsonRequestBody;
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Integration_Callback_Setting__mdt intgCallbackMetadata = [Select Id, MasterLabel,DeveloperName, Apex_Handler__c, Capture_Request_In_Attachment__c, Capture_Response_In_Attachment__c, Is_Active__c From Integration_Callback_Setting__mdt Where DeveloperName  = 'createapproval'];
    	System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "Approval Record Created Successfully"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assert([Select Id, Name From Approval__c WHERE Loan__c =: applications[0].Id].size() > 0);
        }
    }
    
   /* @IsTest
    public static void testApprovalCreationNegetive(){
        List<Opportunity> applications = [SELECT Id, Application_Id__c From Opportunity Limit 1];   
        
        String jsonRequestBody = '{"Requested_Annual_Interest_Rate__c": 9,"Requested_LTV__c": 80,"Requested_Processing_Charges__c":3000, "Requested_Tenure__c":60,"Offered_Annual_Interest_Rate__c": 9,"Offered_LTV__c": 7,"Offered_Processing_Charges__c":3000,"Approving_Authority_Level__c":"L1","Offered_Tenure__c":60,"Type__c":"Sanction","Stage__c": "Post Sanction","Sub_Stage__c":"Deviation","Tag__c":"Pre-Approved","Loan__r":{"Application_Id__c":"'
            					+ applications[0].Application_Id__c + '"},"Approval_Status__c":"Submitted","Type__c":"Sanction"}';
    	Approval__c approval = (Approval__c) JSON.deserialize(jsonRequestBody, Approval__c.class);
        insert approval;
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/createapproval';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = jsonRequestBody;
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Integration_Callback_Setting__mdt intgCallbackMetadata = [Select Id,MasterLabel,DeveloperName, Apex_Handler__c, Capture_Request_In_Attachment__c, Capture_Response_In_Attachment__c, Is_Active__c From Integration_Callback_Setting__mdt Where DeveloperName  = 'createapproval'];
    	System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status": "Approval Record Creation Failed"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assert(response.statusCode == 400);
        }
    }*/
    
    @IsTest
    public static void testApprovalCreationNegetive2(){
        List<Opportunity> applications = [SELECT Id, Application_Id__c From Opportunity WHERE Application_Id__c = 'SanctionApplication'];        
        String jsonRequestBody = '{"Requested_Annual_Interest_Rate__c": 9,"Requested_LTV__c": 80,"Requested_Processing_Charges__c":3000, "Requested_Tenure__c":60,"Offered_Annual_Interest_Rate__c": 9,"Offered_LTV__c": 70,"Offered_Processing_Charges__c":3000,"Approving_Authority_Level__c":"L1","Offered_Tenure__c":60,"Stage__c": "Post Sanction","Sub_Stage__c":"Deviation","Tag__c":"Pre-Approved","Loan__r":{"Application_Id__c":"'
            					+ applications[0].Application_Id__c + '"},"Approval_Status__c":"Submitted"}';
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/createapproval';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = jsonRequestBody;
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Integration_Callback_Setting__mdt intgCallbackMetadata = [Select Id,MasterLabel, DeveloperName, Apex_Handler__c, Capture_Request_In_Attachment__c, Capture_Response_In_Attachment__c, Is_Active__c From Integration_Callback_Setting__mdt Where DeveloperName  = 'createapproval'];
    	System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status": "Approval Record Creation Failed"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assert(response.statusCode == 400);
        }
    }
}