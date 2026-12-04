/**
** @author        Sayalee
** @date          07/07/2023
** @description   Test class for EStampStatusRestServiceHandler 
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               		Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni           07/07/2023      UDBTEY-1533      Initial Version
**
*/
@isTest
public class PosidexTaskUpdateRestHandlerTest {
    
     /*****************************
      * @description Method to to setup data 
      */
	@testSetup
	public static void testSetup(){
        // added to create the Opportunity and applicant records
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(10);
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Credit decision';
        oppList[0].Credit_Approver__c = UserInfo.getUserId();
        insert oppList;
        
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(2,oppList[0].Id);
        loanapplicant[0].Nature_of_Employment__c = 'Manufacturing';
        loanapplicant[0].Loan__c = oppList[0].Id;
        loanapplicant[0].Posidex_Request_Id__c = 'x1112';
        loanapplicant[0].BE_Selected_UCIC__c = 'UCIC00023';
        loanapplicant[1].Posidex_Request_Id__c = 'x1113';
        Insert loanapplicant;
    
    	List<Task> taskList = new List<Task>();

        Task posidexTaskInProgress = new Task();
        posidexTaskInProgress.Type = 'Posidex Probable Match Review';
        posidexTaskInProgress.Status = 'In Progress';
        posidexTaskInProgress.WhatId = loanapplicant[0].Id;
        taskList.add(posidexTaskInProgress);
        
        Task posidexTaskCompleted = new Task();
        posidexTaskCompleted.Status = 'Completed';
        posidexTaskCompleted.Type = 'Posidex Probable Match Review';
        posidexTaskCompleted.WhatId = loanapplicant[0].Id;
        taskList.add(posidexTaskCompleted);
        
        insert taskList;
    }
    
    /*****************************
    * @description : To test the updating of Task
    */
    @isTest
    static void testPosidexTaskUpdatePositiveScenario(){
    
        Task currentTask = [SELECT Id, Status FROM Task WHERE Status = 'In Progress'];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updateposidextask';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"applicationId":"APPLOS2023","posidexRequestId":"x1112","status":"Completed"}';
        String requestBody = '{"posidexRequestId":"x1112","isNewUCIC":true,"cpcSelectedUCIC":"UCIC00023"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
      
        Test.startTest();
        System.runAs(testUser){
            PosidexTaskUpdateRestHandler posidexTaskHandler = new PosidexTaskUpdateRestHandler();
            posidexTaskHandler.execute(request, response, NULL);
            String responseString = response.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
            
            /**Validating Data from Response*/
            Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
            Map<String, Object> requestObj = (Map<String, Object>)responseDataMap.get('apiResponse');
            System.debug(LoggingLevel.INFO,'requestObj'+ JSON.serialize(requestObj));
            System.assert(requestObj.get('posidexRequestId') == 'x1112','posidexRequestId from Response should be x1112');
            
            /**Validating RequestInfo from Response*/
            Map<String, Object> responseRequestInfoMap = (Map<String, Object>)responseDataMap.get('request');
            System.assert(responseRequestInfoMap.get('action') == 'updateposidextask','action from RequestInfo should match with createposidextask');
            System.assert(responseRequestInfoMap.get('posidexRequestId') == 'x1112','posidexRequestId from RequestInfo should match with 00000447');
           // System.assert(responseRequestInfoMap.get('applicationId') == 'APPLOS2023','applicationId from RequestInfo should match with current loan application Id'); 
            
            /** Validating if Task Status is updated to "Completed"*/
            Task updatedTask = [SELECT Id, Status FROM Task WHERE Id =: currentTask.Id];
            System.assertEquals(updatedTask.Status, GlobalConstants.COMPLETED);
        }
        
        Test.stopTest();
    }
    
        /*****************************
    * @description : To test the updating of Task
    */
    @isTest
    static void testPosidexTaskUpdatePositiveScenario2(){
    
        Task currentTask = [SELECT Id, Status FROM Task WHERE Status = 'In Progress'];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updateposidextask';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"applicationId":"APPLOS2023","posidexRequestId":"x1112","status":"Completed"}';
        String requestBody = '{"posidexRequestId":"x1112","isNewUCIC":false,"cpcSelectedUCIC":"UCIC00024"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
      
        Test.startTest();
        System.runAs(testUser){
            PosidexTaskUpdateRestHandler posidexTaskHandler = new PosidexTaskUpdateRestHandler();
            posidexTaskHandler.execute(request, response, NULL);
            String responseString = response.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
            
            /**Validating Data from Response*/
            Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
            Map<String, Object> requestObj = (Map<String, Object>)responseDataMap.get('apiResponse');
            System.debug(LoggingLevel.INFO,'requestObj'+ JSON.serialize(requestObj));
            System.assert(requestObj.get('posidexRequestId') == 'x1112','posidexRequestId from Response should be x1112');
            
            /**Validating RequestInfo from Response*/
            Map<String, Object> responseRequestInfoMap = (Map<String, Object>)responseDataMap.get('request');
            System.assert(responseRequestInfoMap.get('action') == 'updateposidextask','action from RequestInfo should match with createposidextask');
            System.assert(responseRequestInfoMap.get('posidexRequestId') == 'x1112','posidexRequestId from RequestInfo should match with 00000447');
           // System.assert(responseRequestInfoMap.get('applicationId') == 'APPLOS2023','applicationId from RequestInfo should match with current loan application Id'); 
           //System.assert(responseRequestInfoMap.get('status') == GlobalConstants.COMPLETED,'applicantId from RequestInfo should match with current applicantId');
            
            /** Validating if Task Status is updated to "Completed"*/
            Task updatedTask = [SELECT Id, Status FROM Task WHERE Id =: currentTask.Id];
            System.assertEquals(updatedTask.Status, GlobalConstants.COMPLETED);
        }
        
        Test.stopTest();
    }
    
           /*****************************
    * @description : To test the updating of Task
    */
    @isTest
    static void testPosidexTaskUpdatePositiveScenario3(){
    
        Task currentTask = [SELECT Id, Status FROM Task WHERE Status = 'In Progress'];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updateposidextask';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"applicationId":"APPLOS2023","posidexRequestId":"x1112","status":"Completed"}';
        String requestBody = '{"posidexRequestId":"x1112","isNewUCIC":false,"cpcSelectedUCIC":"UCIC00023"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
      
        Test.startTest();
        System.runAs(testUser){
            PosidexTaskUpdateRestHandler posidexTaskHandler = new PosidexTaskUpdateRestHandler();
            posidexTaskHandler.execute(request, response, NULL);
            String responseString = response.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
            
            /**Validating Data from Response*/
            Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
            Map<String, Object> requestObj = (Map<String, Object>)responseDataMap.get('apiResponse');
            System.debug(LoggingLevel.INFO,'requestObj'+ JSON.serialize(requestObj));
            //System.assert(requestObj.get('Status') == 'Completed','Action from Response should be Open');
            System.assert(requestObj.get('posidexRequestId') == 'x1112','posidexRequestId from Response should be x1112');
            
            /**Validating RequestInfo from Response*/
            Map<String, Object> responseRequestInfoMap = (Map<String, Object>)responseDataMap.get('request');
            System.assert(responseRequestInfoMap.get('action') == 'updateposidextask','action from RequestInfo should match with createposidextask');
            System.assert(responseRequestInfoMap.get('posidexRequestId') == 'x1112','posidexRequestId from RequestInfo should match with 00000447');
           // System.assert(responseRequestInfoMap.get('applicationId') == 'APPLOS2023','applicationId from RequestInfo should match with current loan application Id'); 
           //System.assert(responseRequestInfoMap.get('status') == GlobalConstants.COMPLETED,'applicantId from RequestInfo should match with current applicantId');
            
            /** Validating if Task Status is updated to "Completed"*/
            Task updatedTask = [SELECT Id, Status FROM Task WHERE Id =: currentTask.Id];
            System.assertEquals(updatedTask.Status, GlobalConstants.COMPLETED);
        }
        
        Test.stopTest();
    }
    
    /*****************************
    * @description : To test the updating of Task negative scenario
    */
    @isTest
    static void testPosidexTaskUpdateNegativeScenario(){
    
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updateposidextask';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        /** Not Sending one of the required parameter in Request. Hence, Task will not get created*/
        String requestBody = '{"posidexRequestId":"x1112","isNewUCIC":true,"cpcSelectedUCIC":"UCIC00023"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Test.startTest();
        try{
            System.runAs(testUser){
                /** Not Sending one of the required parameter in Request. Hence, Task will not get updated*/
                PosidexTaskUpdateRestHandler posidexTaskHandler = new PosidexTaskUpdateRestHandler();
                posidexTaskHandler.execute(request, response, NULL);
            }
            
        }catch(Exception e){
            System.assertEquals(e.getTypeName(),'GenericException');
            System.assertEquals(e.getMessage(),'Script-thrown exception');
        }
       
        Test.stopTest();
    }
    
    /*****************************
    * @description : Testing the Negative Scenario where Posidex Task does not gets updated. 
    * 				 
    */
    @isTest
    static void testPosidexTaskUpdateNegativeScenario2(){
    	
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updateposidextask';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        /** Not Sending one of the required parameter in Request. Hence, Task will not get created*/
        String requestBody = '{"posidexRequestId":"x1113","isNewUCIC":false,"cpcSelectedUCIC":"UCIC00024"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Test.startTest();
        try{
            System.runAs(testUser){
                /** Not Sending one of the required parameter in Request. Hence, Task will not get updated*/
                PosidexTaskUpdateRestHandler posidexTaskHandler = new PosidexTaskUpdateRestHandler();
                posidexTaskHandler.execute(request, response, NULL);
            }
            
        }catch(Exception e){
            System.assertEquals(e.getTypeName(),'GenericException');
            System.assertEquals(e.getMessage(),'No records exists to process the request');
        }
       
        Test.stopTest();
    }
    
    /*****************************
    * @description : Testing the Negative Scenario where Posidex Task does not gets updated.
    * 							Because 1 of the mandatory Request parameters is missing
    */
    @isTest
    static void testPosidexTaskUpdateNegativeScenario3(){
    
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/updateposidextask';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        /** Not Sending one of the required parameter in Request. Hence, Task will not get created*/
        String requestBody = '{"posidexRequestId":"x1112","cpcSelectedUCIC":"UCIC00023"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        Test.startTest();
        try{
            System.runAs(testUser){
                /** Not Sending one of the required parameter in Request. Hence, Task will not get updated*/
                PosidexTaskUpdateRestHandler posidexTaskHandler = new PosidexTaskUpdateRestHandler();
                posidexTaskHandler.execute(request, response, NULL);
            }
            
        }catch(Exception e){
            System.assertEquals(e.getTypeName(),'GenericException');
            System.assertEquals(e.getMessage(),'Failed to update Task. Please send all mandatory parameters for task updation.');
        }
       
        Test.stopTest();
    }
}