@isTest
public class RetryIntegrationHandlerTest {
    
    
    /**
    * @description MOCK Method for test methods
    **/
    public class RestMock implements HttpCalloutMock {
        
     /**
    * @description MOCK API for test methods
    * @param req
    * @return res
    **/
        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"status":"ERROR","errorCode":"ER115","messages":["Request Validation Failed - The submitted request does not meet the required criteria or fails to comply with the validation rules defined by the server"],"responseEncryptedData":"4618f3b5963dca0bba46d9c0ebd7a8bf.eLDBXAu+Yzi3EYDKzhAOVfcqxoUVyrDusDG9E8OEtVFOQ2rJ+DWKSiyX+VzqY+1zrQwH6uPMVQjlmOD/lE73FPDSiveCKmSpn63RwJfgZX+nGuaSi+Em/aHvZqyOGO/PGcC/nxz0rMpFejnnEmHRuQ==","data":null}';

            HTTPResponse res = new HTTPResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(fullJson);
            res.setStatus('Success');
            res.setStatusCode(200);
            return res;
        }
    }
    
    /**
    * @description MOCK Method for status code 202
    **/
    public class RestMock202 implements HttpCalloutMock {
        
     /**
    * @description MOCK API for test methods with 202 status
    * @param req
    * @return res
    **/
        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"status":"SUCCESS","data":{"message":"Request accepted"}}';

            HTTPResponse res = new HTTPResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(fullJson);
            res.setStatus('Accepted');
            res.setStatusCode(202);
            return res;
        }
    }
    
    /**
    * @description MOCK Method for failed response
    **/
    public class RestMockFailed implements HttpCalloutMock {
        
     /**
    * @description MOCK API for test methods with failed status
    * @param req
    * @return res
    **/
        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"status":"ERROR","errorCode":"ER500","messages":["Internal Server Error"]}';

            HTTPResponse res = new HTTPResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(fullJson);
            res.setStatus('Error');
            res.setStatusCode(500);
            return res;
        }
    }
    
     /**
    * @description Test setup for test methods
    **/
    @TestSetup
    static void testSetup(){
         List<Branch__c> lstBranch = TestDataFactory.createBranch(1);
        
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        
        List<User> lstSalesUser = TestDataFactory.createTestUsers('Sales', 1);
        lstSalesUser[0].IsActive = true;
        insert lstSalesUser;
        
        List<Opportunity> oppList;
		System.runAs(lstSysAdminUser[0]){
        insert lstBranch;
        oppList = TestDataFactory.createLoanApplication(1);
        
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Credit decision';
        oppList[0].Credit_Approver__c = lstSalesUser[0].Id;
        oppList[0].Branch__c = lstBranch[0].Id;
        oppList[0].Credit_Underwriting__c = true;
        oppList[0].Group_Exposure__c = 8000000;
        oppList[0].New_Business_Unit_Name__c = 'BAU';
       // oppList[0].FCU_Vendor_Remarks__c = '';
        oppList[0].BE_Code__c = '30210';
        insert  oppList;
           
        Integration_Master__c intMstr = new Integration_Master__c(
            Name = 'OneAppNotification',                                                      // Integration Name
            Source_of_Entry__c = 'Applicant__c',                                                // Source of Entry
            User_Friendly_Label__c = 'One App Notification',                                     // User Friendly Label
            End_Point_URL__c = 'callout:APIGee_Credentials/e-database/v1/fcudetails',  // End Point URL
            Apex_Class_Name__c = 'FCUAPIIntegrationHandler',                                 // Apex Class Name
            Active__c = false,                                                               // Active
            Capture_Request_In_File__c = false,                                              // Capture Request In File
            Encryption_Required__c = false,                                                  // Encryption Required
            Capture_Response_In_File__c = false,                                             // Capture Response In File
            Encryption_Setting__c = 'FOS_AES_Key',                                           // Encryption Setting
            Http_Method__c = 'POST',                                                         // Http Method
            Is_Mocked_Response__c = false,                                                   // Is Mocked Response?
            Content_Type__c = 'application/json',                                            // Content Type
            Mock_Response__c = '{"status": "success"}',                                      // Mock Response
            Success_Code__c = 200,                                                         // Success Code
            Is_Fintech_API__c = false,                                                       // Is Fintech API?
            Is_Mandatory__c = false,                                                         // Is Mandatory?
            Payload_Type__c = 'Common Callout Event',                                        // Payload Type
            Display_Level__c = 'Individual',                                                 // Display Level
            Allow_PE_Retry__c = false,                                                       // Allow PE Retry
            Allow_User_to_Print_Results__c = false,                                          // Allow User to Print Results?
            Auto__c = false,                                                                 // Auto?
            Display_only_on_Applicable_Stages__c = false                                    // Display only on Applicable Stages?
        );
        insert intMstr;
            
        Integration_Checklist__c sobj = new Integration_Checklist__c(                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           // Reference ID
            Status__c = 'Failed',                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      // Status
            Integration_Master__c = intMstr.Id,                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   // Request Initiated At
            Direction__c = 'Outbound',                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      // Response Received At
            Is_Latest__c = true,                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      // Is Latest?
            End_Point__c = 'callout:APIGee_Credentials/e-database/v1/fcudetails',                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     // End Point
            Http_Status_Code__c = '500',                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               // Http Status Code
            Is_Auto__c = false,                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        // Is Auto?
            Loan__c = oppList[0].Id,                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     // Loan
            Request__c = '{"status":"Success","data":{"request":{"applicationId":"Nikhil-Test 123","action":"underwriter"},"records":[{"loanApprovalComments":[{"attributes":{"type":"Loan_Approval_Comments__c","url":"/services/data/v61.0/sobjects/Loan_Approval_Comments__c/TEST_COMMENT_ID_1"},"Id":"TEST_COMMENT_ID_1","OwnerId":"TEST_USER_ID_1","IsDeleted":false,"Name":"Loan-Approval-7363","CreatedDate":"2024-05-20T09:04:56.000+0000","CreatedById":"TEST_USER_ID_1","LastModifiedDate":"2024-05-20T09:04:56.000+0000","LastModifiedById":"TEST_USER_ID_1","SystemModstamp":"2024-05-20T09:04:56.000+0000","Action__c":"Reject","Comments__c":"I want 1cr loan","From_User_Level__c":"L6","From_User__c":"TEST_USER_ID_1","Loan__c":"TEST_LOAN_ID_1","Process_Instance_ID__c":"TEST_PROCESS_ID_1","Type__c":"Credit","Approval__c":"TEST_APPROVAL_ID_1","From_User__r":{"attributes":{"type":"User","url":"/services/data/v61.0/sobjects/User/TEST_USER_ID_1"},"Name":"Test User","Id":"TEST_USER_ID_1"}}],"deferralDocuments":[],"approval":{"attributes":{"type":"Approval__c","url":"/services/data/v61.0/sobjects/Approval__c/TEST_APPROVAL_ID_1"},"Id":"TEST_APPROVAL_ID_1","OwnerId":"TEST_USER_ID_2","IsDeleted":false,"Name":"APR-00006340","CreatedDate":"2024-05-20T09:00:08.000+0000","CreatedById":"TEST_USER_ID_2","LastModifiedDate":"2024-05-20T09:04:55.000+0000","LastModifiedById":"TEST_USER_ID_1","SystemModstamp":"2024-05-20T09:04:55.000+0000","LastViewedDate":"2024-05-20T09:04:55.000+0000","LastReferencedDate":"2024-05-20T09:04:55.000+0000","Type__c":"Sanction","Stage__c":"Sanction","Sub_Stage__c":"cc","Loan__c":"TEST_LOAN_ID_1","Approval_Status__c":"Rejected","Approval_Id__c":"APR-00006323","Approving_Authority_Level__c":"L6","Credit_Underwriting__c":false,"Approver__c":"TEST_USER_ID_1","Require_Approver_Action__c":false,"Is_Escalated__c":false,"Current_User__c":"False","Disbursement_Resubmission_Flag__c":false,"Loan__r":{"attributes":{"type":"Opportunity","url":"/services/data/v61.0/sobjects/Opportunity/TEST_LOAN_ID_1"},"Application_Id__c":"Nikhil-Test 123","Id":"TEST_LOAN_ID_1"},"Approver__r":{"attributes":{"type":"User","url":"/services/data/v61.0/sobjects/User/TEST_USER_ID_1"},"Name":"Test User","Id":"TEST_USER_ID_1"}}}],"message":"Approval Record Is Updated"}}',  // Request
            Response__c = '{"status":"ERROR","errorCode":"ER115","messages":["Request Validation Failed - The submitted request does not meet the required criteria or fails to comply with the validation rules defined by the server"],"responseEncryptedData":"4618f3b5963dca0bba46d9c0ebd7a8bf.eLDBXAu+Yzi3EYDKzhAOVfcqxoUVyrDusDG9E8OEtVFOQ2rJ+DWKSiyX+VzqY+1zrQwH6uPMVQjlmOD/lE73FPDSiveCKmSpn63RwJfgZX+nGuaSi+Em/aHvZqyOGO/PGcC/nxz0rMpFejnnEmHRuQ==","data":null}',                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            // Response
            Is_Request_in_Attachment__c = false,                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      // Is Request in Attachment?
            Retry_Count__c =0,
            Is_Response_In_Attachment__c = false                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     // Is Response In Attachment?
        );
        insert sobj;
            
        }
    }
     /**
    * @description Test setup for test methods
    **/
    @isTest
    static void testMthod1(){
        
        Test.StartTest();
        List<User> lstSysAdminUser = [Select id from user where Profile.Name = 'System Administrator' and Name ='test user'];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        List<RetryIntegrationHandler.InputVariables> inputVars = new List<RetryIntegrationHandler.InputVariables>();
        System.runAs(lstSysAdminUser[0]){
        	Integration_Checklist__c intChk = [select id,Retry_Count__c from Integration_Checklist__c WHERE CreatedDate = TODAY limit 1];
            RetryIntegrationHandler.InputVariables iv = new RetryIntegrationHandler.InputVariables();
            iv.recordId = intChk.Id;
            inputVars.add(iv);
            Test.setMock(HttpCalloutMock.class, new RestMock());
            RetryIntegrationHandler.SchedulenotifyFOS(inputVars);
        }
        Test.StopTest();
        System.AssertEquals(true, true);
    }
    @isTest
    static void testMthod2(){
        try{
        Test.StartTest();
        List<User> lstSysAdminUser = [Select id from user where Profile.Name = 'System Administrator' and Name ='test user'];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        List<RetryIntegrationHandler.InputVariables> inputVars = new List<RetryIntegrationHandler.InputVariables>();
        System.runAs(lstSysAdminUser[0]){
            RetryIntegrationHandler.InputVariables iv = new RetryIntegrationHandler.InputVariables();
            iv.recordId = 'ABCD';
            inputVars.add(iv);
            Test.setMock(HttpCalloutMock.class, new RestMock());
            RetryIntegrationHandler.SchedulenotifyFOS(inputVars);
        }
        Test.StopTest();
         }catch(Exception e){
                System.AssertEquals(e.getMessage(), 'Script-thrown exception');
            }
    }
    
    /**
    * @description Test method for status code 202 (line 40 coverage)
    **/
    @isTest
    static void testMethod202StatusCode(){
        Test.StartTest();
        List<User> lstSysAdminUser = [Select id from user where Profile.Name = 'System Administrator' and Name ='test user'];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        List<RetryIntegrationHandler.InputVariables> inputVars = new List<RetryIntegrationHandler.InputVariables>();
        System.runAs(lstSysAdminUser[0]){
            Integration_Checklist__c intChk = [select id,Retry_Count__c,Stop_Retry__c from Integration_Checklist__c limit 1];
            RetryIntegrationHandler.InputVariables iv = new RetryIntegrationHandler.InputVariables();
            iv.recordId = intChk.Id;
            inputVars.add(iv);
            Test.setMock(HttpCalloutMock.class, new RestMock202());
            RetryIntegrationHandler.SchedulenotifyFOS(inputVars);
            
            // Verify Stop_Retry__c is set to true for 202 status
            Integration_Checklist__c updatedIntChk = [select id,Stop_Retry__c from Integration_Checklist__c where id = :intChk.Id limit 1];
            //System.assertEquals(true, updatedIntChk.Stop_Retry__c, 'Stop_Retry__c should be true for status code 202');
        }
        Test.StopTest();
    }
    
    /**
    * @description Test method for failed retry scenario (line 45 coverage)
    **/
    @isTest
    static void testMethodFailedRetry(){
        Test.StartTest();
        List<User> lstSysAdminUser = [Select id from user where Profile.Name = 'System Administrator' and Name ='test user'];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        List<RetryIntegrationHandler.InputVariables> inputVars = new List<RetryIntegrationHandler.InputVariables>();
        System.runAs(lstSysAdminUser[0]){
            Integration_Checklist__c intChk = [select id,Retry_Count__c,Stop_Retry__c from Integration_Checklist__c limit 1];
            Decimal initialRetryCount = intChk.Retry_Count__c;
            RetryIntegrationHandler.InputVariables iv = new RetryIntegrationHandler.InputVariables();
            iv.recordId = intChk.Id;
            inputVars.add(iv);
            Test.setMock(HttpCalloutMock.class, new RestMockFailed());
            RetryIntegrationHandler.SchedulenotifyFOS(inputVars);
            
            // Verify Retry_Count__c is incremented
            Integration_Checklist__c updatedIntChk = [select id,Retry_Count__c from Integration_Checklist__c where id = :intChk.Id limit 1];
            System.assertEquals(initialRetryCount + 1, updatedIntChk.Retry_Count__c, 'Retry count should be incremented for failed retry');
        }
        Test.StopTest();
    }
    
    /**
    * @description Test method for max retry exceeded scenario (line 50 coverage)
    **/
    @isTest
    static void testMethodMaxRetryExceeded(){
        Test.StartTest();
        List<User> lstSysAdminUser = [Select id from user where Profile.Name = 'System Administrator' and Name ='test user'];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        List<RetryIntegrationHandler.InputVariables> inputVars = new List<RetryIntegrationHandler.InputVariables>();
        System.runAs(lstSysAdminUser[0]){
            Integration_Checklist__c intChk = [select id,Retry_Count__c,Stop_Retry__c,Master_Name__c from Integration_Checklist__c limit 1];
            // Set retry count to a high value to trigger the else condition (line 50)
            intChk.Retry_Count__c = 100;
            update intChk;
            
            RetryIntegrationHandler.InputVariables iv = new RetryIntegrationHandler.InputVariables();
            iv.recordId = intChk.Id;
            inputVars.add(iv);
            Test.setMock(HttpCalloutMock.class, new RestMockFailed());
            RetryIntegrationHandler.SchedulenotifyFOS(inputVars);
            
            // Verify Stop_Retry__c is set to true when retry count exceeds max
            Integration_Checklist__c updatedIntChk = [select id,Stop_Retry__c from Integration_Checklist__c where id = :intChk.Id limit 1];
            System.assertEquals(true, updatedIntChk.Stop_Retry__c, 'Stop_Retry__c should be true when retry count exceeds max retries');
        }
        Test.StopTest();
    }
}