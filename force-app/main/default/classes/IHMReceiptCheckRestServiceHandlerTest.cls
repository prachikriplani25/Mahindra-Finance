/**
** @author        Krishna Chandra Talluri
** @date          12/11/2025
** @description   Test class for IHMReceiptCheckRestServiceHandler 
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               		Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Taluri      11/12/2025                      Initial Version
**
*/
@isTest
public class IHMReceiptCheckRestServiceHandlerTest {
    /*****************************
    * @description Method to setup test data 
    */
    @testSetup
    public static void testSetup(){
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        loanApplication[0].CPC_Post_Sanction_Task_Status__c = GlobalConstants.COMPLETED;
        loanApplication[0].CPC_Dedupe_Tasks_Status__c = GlobalConstants.COMPLETED;
        loanApplication[0].CPC_Pre_DO_Verification_Task_Status__c = null;
        loanApplication[0].CPC_Disbursement_Task_Status__c = GlobalConstants.SEND_BACK;
        loanApplication[0].CPC_TVR_Task_Status__c =null;
        loanApplication[0].StageName = 'Post Sanction';
        loanApplication[0].Sub_Stage__c ='CPC Verification';
        loanApplication[0].Cash_Flow_Collectible__c = GlobalConstants.YES;
        Insert loanApplication;
    }
    
    /*****************************
    * @description : Testing the Positive Scenario where receipting is allowed
    */
    @isTest
    static void testIHMReceiptCheckSuccess(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        String applicationId = loanRecord.Application_Id__c; //Setting up valid Application id in Request Body
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
                System.assertEquals(GlobalConstants.SUCCESS, responseMap.get('status'), 'Status should be SUCCESS');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Positive Scenario where receipting is allowed
    */
    @isTest
    static void testIHMReceiptCheckMultiAssetFailure(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.Total_No_of_Units__c = 2;
 		update loanRecord;
        String applicationId = loanRecord.Application_Id__c; //Setting up valid Application id in Request Body
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
                System.assertEquals(GlobalConstants.SUCCESS, responseMap.get('status'), 'Status should be SUCCESS');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Negative Scenario where we are getting exception as Application Id is Blank 
    */
    @isTest
    static void testIHMReceiptCheckWithBlankApplicationId(){
        
        String applicationId = ''; //Setting Blank Application Id in Request Body
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                try{ 
                    IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                    ihmReceiptCheck.execute(request, response, NULL);
                }catch(Exception e){
                    System.assert(e.getMessage() == 'applicationId is required', 'When Application Id is Blank, Exception will be thrown');
                }
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Negative Scenario where we are getting exception as Application Id is missing from request body
    */
    @isTest
    static void testIHMReceiptCheckWithMissingApplicationId(){
        
        //Setting Up Rest Request without applicationId
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                try{ 
                    IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                    ihmReceiptCheck.execute(request, response, NULL);
                }catch(Exception e){
                    System.assert(e.getMessage() == 'applicationId is required', 'When Application Id is missing, Exception will be thrown');
                }
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Negative Scenario where we are getting exception as Loan Application Record is not found
    */
    @isTest
    static void testIHMReceiptCheckWithInvalidApplicationId(){
        
        String applicationId = 'INVALID123'; //Setting invalid Application Id in Request Body
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                try{
                    IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                    ihmReceiptCheck.execute(request, response, NULL);
                }catch(Exception e){
                    System.assert(e.getMessage() == 'application record not found for the provided applicationid','Exception will be thrown when Loan Application Record is not found');
                }
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Scenario where loan is withdrawn
    */
    @isTest
    static void testIHMReceiptCheckWithWithdrawnStage(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.StageName = GlobalConstants.WITHDRAWN; //Setting withdrawn stage
        loanRecord.Sub_Stage__c = 'Withdrawn Applications';
        loanRecord.Withdraw_Rejection_Reason__c  = 'Not satisfied with ROI';
        update loanRecord;
        
        String applicationId = loanRecord.Application_Id__c;
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Scenario where Cash_Flow_Collectible is No
    */
    @isTest
    static void testIHMReceiptCheckWithCashFlowNotCollectible(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.Cash_Flow_Collectible__c = GlobalConstants.NO; //Setting cash flow not collectible
        update loanRecord;
        
        String applicationId = loanRecord.Application_Id__c;
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Scenario where CPC Post Sanction is not completed
    */
    @isTest
    static void testIHMReceiptCheckWithPostSanctionNotCompleted(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.CPC_Post_Sanction_Task_Status__c = 'Open'; //Setting post sanction not completed
        loanRecord.CPC_Dedupe_Tasks_Status__c = null;
        update loanRecord;
        
        String applicationId = loanRecord.Application_Id__c;
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Scenario where CPC Post Sanction is not completed with null dedupe
    */
    @isTest
    static void testIHMReceiptCheckWithPostSanctionNotCompletedAndNullDedupe(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.CPC_Post_Sanction_Task_Status__c = 'Open'; //Setting post sanction not completed
        loanRecord.CPC_Dedupe_Tasks_Status__c = null; //Setting dedupe as null
        update loanRecord;
        String applicationId = loanRecord.Application_Id__c;
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Scenario where all CPC2 tasks are completed (receipting not allowed after CPC2)
    */
    @isTest
    static void testIHMReceiptCheckAfterCPC2Completed(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        loanRecord.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        loanRecord.CPC_TVR_Task_Status__c = GlobalConstants.COMPLETED;
        update loanRecord;
        
        String applicationId = loanRecord.Application_Id__c;
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Scenario where all CPC2 tasks are completed with null TVR
    */
    @isTest
    static void testIHMReceiptCheckAfterCPC2CompletedWithNullTVR(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        loanRecord.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        loanRecord.CPC_TVR_Task_Status__c = null;
        update loanRecord;
        
        String applicationId = loanRecord.Application_Id__c;
        
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/ihmreceiptingcheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"applicationId":"'+applicationId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response = response;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                IHMReceiptCheckRestServiceHandler ihmReceiptCheck = new IHMReceiptCheckRestServiceHandler();
                ihmReceiptCheck.execute(request, response, NULL);
                String responseString = response.responseBody.toString();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
                Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
                
                System.assertEquals(200, response.statusCode, 'Response status code should be 200');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Test getLoanApplicationById method
    */
    @isTest
    static void testGetLoanApplicationById(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        String applicationId = loanRecord.Application_Id__c;
        
        Test.startTest();
            IHMReceiptCheckRestServiceHandler handler = new IHMReceiptCheckRestServiceHandler();
            List<Opportunity> result = handler.getLoanApplicationById(applicationId);
            System.assertEquals(1, result.size(), 'Should return one loan application');
            System.assertEquals(applicationId, result[0].Application_Id__c, 'Application Id should match');
        Test.stopTest();
    }
    
    /*****************************
    * @description : Test validateLoanApplication method with valid data
    */
    @isTest
    static void testValidateLoanApplicationSuccess(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c, CPC_Post_Sanction_Task_Status__c, Total_No_of_Units__c,
                                  CPC_Dedupe_Tasks_Status__c, CPC_Pre_DO_Verification_Task_Status__c, Assets_to_be_Disbursed__c,
                                  CPC_Disbursement_Task_Status__c, CPC_TVR_Task_Status__c, StageName, Sector__c,
                                  Cash_Flow_Collectible__c, Contract_Type__c, FCU_Status__c, FCU_Required__c
                                  FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        
        Test.startTest();
            IHMReceiptCheckRestServiceHandler handler = new IHMReceiptCheckRestServiceHandler();
            IHMReceiptCheckRestServiceHandler.IhmReceiptCheckResponse result = handler.validateLoanApplication(loanRecord);
            System.assertEquals(true, result.isEligible, 'Validation should return true for valid loan record');
            System.assertNotEquals(null, result.message, 'Message should not be null');
        Test.stopTest();
    }
    
    /*****************************
    * @description : Test validateLoanApplication method with null dedupe status
    */
    @isTest
    static void testValidateLoanApplicationWithNullDedupe(){
        
        Opportunity loanRecord = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanRecord.CPC_Dedupe_Tasks_Status__c = null; //Setting null dedupe status
        update loanRecord;
        
        loanRecord = [SELECT Id, CPC_Post_Sanction_Task_Status__c, Total_No_of_Units__c, Assets_to_be_Disbursed__c,
                      CPC_Dedupe_Tasks_Status__c, CPC_Pre_DO_Verification_Task_Status__c, Sector__c, 
                      Contract_Type__c, Sub_Stage__c,
                      CPC_Disbursement_Task_Status__c, CPC_TVR_Task_Status__c, StageName, FCU_Status__c, FCU_Required__c, 
                      Cash_Flow_Collectible__c
                      FROM Opportunity WHERE Id = :loanRecord.Id];
        
        Test.startTest();
            IHMReceiptCheckRestServiceHandler handler = new IHMReceiptCheckRestServiceHandler();
            IHMReceiptCheckRestServiceHandler.IhmReceiptCheckResponse result = handler.validateLoanApplication(loanRecord);
            System.assertEquals(true, result.isEligible, 'Validation should return true when dedupe status is null');
            System.assertNotEquals(null, result.message, 'Message should not be null');
        Test.stopTest();
    }

}