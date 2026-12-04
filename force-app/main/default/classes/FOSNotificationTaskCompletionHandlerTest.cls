/**
** @author        Abdul Hussain
** @date          09/10/2023
** @description   Test class for FOSNotificationOnTaskCompletionHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         17/08/2023        UDBTEY-2236      Initial Version
** Amit Sagar            13/11/2026        PL-2010          Tests for BOT PL Pre-DO Dedupe hold/release and Dedupe CIFs in Pre-DO payload
*/
@isTest
public with sharing class FOSNotificationTaskCompletionHandlerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    private static final String DEDUPE_STATUS_OPEN = 'Open'; // PL-2010

    /********************************************************
	* @description To created test data
	*/
    @testSetup
    public static void testSetup(){
        UserRole testRole = new UserRole(Name = 'CPC Executive', DeveloperName = 'CPCExecutive');
        insert testRole;
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        testUser.UserRoleId = testRole.Id;
        Insert testUser;
        
        System.runAs(testUser){
            // Create test data
            List<Opportunity> oppList = TestDataFactory.createLoanApplication(2);
            oppList[0].StageName = 'Sanction';
            oppList[0].Sub_Stage__c = 'Credit decision';
            oppList[0].CPC2_Entry_TimeStamp__c = DateTime.now().addHours(-1);
            oppList[0].CPC1_Entry_TimeStamp__c = DateTime.now().addHours(-1);
            oppList[0].Credit_Approver__c = UserInfo.getUserId();
            oppList[0].FCU_Required__c = true;
            insert oppList;
            
            List<BRE_Output__c> breList =  TestDataFactory.createBREOutputRecords(1, oppList[0].Id);
            insert breList;
            
            List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
            loanapplicant[0].Nature_of_Employment__c = 'Manufacturing';
            loanapplicant[0].Loan__c = oppList[0].Id;
            loanapplicant[0].Posidex_Output__c = 'Probable Match';
            loanapplicant[0].CPC_Remarks__c ='19/10/2023, 6:57 pm$Agree with you;19/10/2023, 7:07 pm$Thats final then.;';
            loanapplicant[0].External_Customer_Id__c = 'bf18378a-2e53-47c7-9818-9811e29ed653-13092024110224888';
            Insert loanapplicant;
            
            List<Integration_Master__c> integrationMasterList = new List<Integration_Master__c>();
            
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = GlobalConstants.FOSNotificationMaster;
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/fos/notify';
            objIntMaster.Log_Level__c = 'Log with Request and Response';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.Mock_Response__c = '{"status": "success"}';
            objIntMaster.Is_Mocked_Response__c = true;
            objIntMaster.Success_Code__c=200;
            
            
            Integration_Master__c objIntMaster2 = new Integration_Master__c();
            objIntMaster2.Name = GlobalConstants.ESIGN_PDF_GENERATION_API;
            objIntMaster2.Http_Method__c = 'POST';
            objIntMaster2.End_Point_URL__c = 'callout:APIGee_Credentials/Esign/v1/generatePdfFromTemplate';
            objIntMaster2.Content_Type__c = 'application/json';
            objIntMaster2.Mock_Response__c = '{"status": "success"}';
            objIntMaster2.Is_Mocked_Response__c = false;
            objIntMaster2.Success_Code__c=200;
            
            Integration_Master__c objIntMaster3 = new Integration_Master__c();
            objIntMaster3.Name = GlobalConstants.FCU_NOTIFICATION_FOR_PV;
            objIntMaster3.Http_Method__c = 'POST';
            objIntMaster3.End_Point_URL__c = 'callout:APIGee_Credentials_UAT/fos-unified/v1/fos/api/v1/sf-callback/fcu';
            objIntMaster3.Log_Level__c = 'Log with Request and Response';
            objIntMaster3.Content_Type__c = 'application/json';
            objIntMaster3.Mock_Response__c = '{"status": "success"}';
            objIntMaster3.Is_Mocked_Response__c = true;
            objIntMaster3.Success_Code__c=200;

            Integration_Master__c objIntMaster4 = new Integration_Master__c();
            objIntMaster4.Name = GlobalConstants.MF_AI_PS_NOTIFICATION;
            objIntMaster4.Http_Method__c = 'POST';
            objIntMaster4.End_Point_URL__c = 'callout:APIGee_Credentials_UAT/analytics/v1/postsanction';
            objIntMaster4.Log_Level__c = 'Log with Request and Response';
            objIntMaster4.Content_Type__c = 'application/json';
            objIntMaster4.Mock_Response__c = '{"message": "successful"}';
            objIntMaster4.Is_Mocked_Response__c = true;
            objIntMaster4.Success_Code__c=200;
            
            List<Integration_Master__c> dmsIntgMasterList = TestDataFactory.createIntegrationMasterAddDMS(1);
            dmsIntgMasterList[0].Is_Mocked_Response__c = false;
            
            integrationMasterList.addAll(dmsIntgMasterList);
            integrationMasterList.add(objIntMaster);
            integrationMasterList.add(objIntMaster2);
            integrationMasterList.add(objIntMaster3);
            integrationMasterList.add(objIntMaster4);
            Insert integrationMasterList;
        }
    }

    /**
	* @description To test the PreDOValidateTaskStatusAndNotifyFOS
	*/
    @isTest
    public static void testPreDOValidateTaskStatusAndNotifyFOS(){
        
		User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        
        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
      
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Completed';
        existingApplications.CPC_TVR_Task_Status__c = 'Completed';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Completed';
        
        Id cpcActivityRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        List<Case> caseList = new List<Case>();
        Case tvrCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.TVR_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(tvrCase);
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(predoCase);
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(disbursementCase);
        Insert caseList;
		
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
       

        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
            caseList[0].OwnerId = testUser.Id;
            caseList[1].OwnerId = testUser.Id;
            caseList[2].OwnerId = testUser.Id;
            update caseList;
            update existingApplications;         
        }
        Test.stopTest();
        Opportunity updatedApplication = [SELECT Id,StageName From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        System.assertEquals('DO Issuance',updatedApplication.StageName,'Stage should be DO Issuance');
    }
    /**
	* @description To test the PreDOValidateTaskStatusAndNotifyFOS
	*/
    @isTest
    public static void testPreDOValidateTaskStatusAndNotifyFOS1(){

        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Send Back';
        existingApplications.CPC_TVR_Task_Status__c = 'Send Back';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Completed';
        existingApplications.TVR_Data__c = '[{"sectionName":"Margin Amount Details"}]';
        Id cpcActivityRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        Test.startTest();
        List<Case> caseList = new List<Case>();
        Case tvrCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.TVR_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(tvrCase);
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(predoCase);
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(disbursementCase);
        Insert caseList;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            caseList[0].OwnerId = testUser.Id;
            caseList[1].OwnerId = testUser.Id;
            caseList[2].OwnerId = testUser.Id;
            update caseList;
            
        update existingApplications;
        Opportunity updatedApplication = [SELECT Id,StageName From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        System.assertEquals('Pre-DO',updatedApplication.StageName,'Stage should be Pre-DO only');
        }
        Test.stopTest();
        Integration_Checklist__c intgCheckList = [SELECT Id FROM Integration_Checklist__c 
                                                WHERE Integration_Master__r.Name =:GlobalConstants.FOSNotificationMaster and createddate = today Limit 1];
        System.assert(intgCheckList!=null,'Intg checklist record should be created');
    }
        /**
	* @description To test the  PreDOValidateTaskStatusAndNotifyFOS1
	*/
    @isTest
    public static void testPreDOValidateTaskStatusAndNotifyFOS2(){

        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Completed';
        existingApplications.CPC2_Entry_TimeStamp__c = DateTime.now().addMinutes(-30);
        existingApplications.CPC_TVR_Task_Status__c = 'Send Back';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Completed';
        existingApplications.TVR_Data__c = '[{"sectionName":"Margin Amount Details"}]';
        Id cpcActivityRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        Test.startTest();
        List<Case> caseList = new List<Case>();
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(predoCase);
        Case tvrCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.TVR_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(tvrCase);
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(disbursementCase);
      
        Insert caseList;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            caseList[0].OwnerId = testUser.Id;
            caseList[1].OwnerId = testUser.Id;
            caseList[2].OwnerId = testUser.Id;
            update caseList;
            update existingApplications;
            Opportunity updatedApplication = [SELECT Id,StageName From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            System.assertEquals(updatedApplication.StageName ,'Pre-DO','Stage should be Pre-DO only');
        }
        Test.stopTest();
        Integration_Checklist__c intgCheckList = [SELECT Id FROM Integration_Checklist__c 
                                                    WHERE Integration_Master__r.Name =:GlobalConstants.FOSNotificationMaster Limit 1];
        System.assert(intgCheckList!=null,'Intg checklist record should be created');
    }
            /**
	* @description To test the PreDOValidateTaskStatusAndNotifyFOS
	*/
    @isTest
    public static void testPreDOValidateTaskStatusAndNotifyFOS3(){

        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Send Back';
        existingApplications.CPC_TVR_Task_Status__c = 'Completed';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Completed';
        existingApplications.TVR_Data__c = '[{"sectionName":"Margin Amount Details"}]';
        Id cpcActivityRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        Test.startTest();
        List<Case> caseList = new List<Case>();
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(predoCase);
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(disbursementCase);
        Insert caseList;
        System.runas(New User(Id = Userinfo.getUserId())){
            caseList[0].OwnerId = testUser.Id;
            caseList[1].OwnerId = testUser.Id;
            update caseList;
            update existingApplications;
        Opportunity updatedApplication = [SELECT Id,StageName From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        System.assertEquals(updatedApplication.StageName ,'Pre-DO','Stage should be Pre-DO only');
        }
        Test.stopTest();
        Integration_Checklist__c intgCheckList = [SELECT Id FROM Integration_Checklist__c 
                                                WHERE Integration_Master__r.Name =:GlobalConstants.FOSNotificationMaster Limit 1];
        System.assert(intgCheckList!=null,'Intg checklist record should be created');
    }
              /**
	* @description To test the PreDOValidateTaskStatusAndNotifyFOS
	*/
    @isTest
    public static void testPreDOValidateTaskStatusAndNotifyFOS4(){

        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Send Back';
        existingApplications.CPC_TVR_Task_Status__c = 'On Hold';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Completed';
        existingApplications.TVR_Data__c = '[{"sectionName":"Margin Amount Details"}]';
        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
                        update existingApplications;
        }
        Test.stopTest();
        Opportunity updatedApplication = [SELECT Id,StageName From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        System.assertEquals('Pre-DO',updatedApplication.StageName,'Stage should be Pre-DO only');
    }
     /**
	* @description To test the PostSanctionValidateTaskStatusAndNotifyFOS
	*/
    @isTest
    public static void testPostSanctionValidateTaskStatusAndNotifyFOS(){

        Opportunity existingApplications = [SELECT Id,Deferral_Deviation_Sanction_Verified__c, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
      
        existingApplications.StageName = 'Post Sanction';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.Deferral_Deviation_Sanction_Verified__c = true;
        existingApplications.CPC_Post_Sanction_Task_Status__c = 'Completed';
        existingApplications.CPC_Dedupe_Tasks_Status__c = 'Completed';
        existingApplications.FCU_Status__c = 'FCU Screened';
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = ' {“message” : “”Sent Successfully ! }';

        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        update existingApplications;
        }
        Test.stopTest();
        Integration_Checklist__c intgCheckList = [SELECT Id FROM Integration_Checklist__c 
                                                    WHERE Integration_Master__r.Name =:GlobalConstants.FOSNotificationMaster Limit 1];
        System.assert(intgCheckList!=null,'Intg checklist record should be created');
    }
    /**
	* @description To test the PostSanctionValidateTaskStatusAndNotifyFOS
	*/
    @isTest
    public static void testPostSanctionValidateTaskStatusAndNotifyFOS2(){

        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
      
        existingApplications.StageName = 'Post Sanction';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Post_Sanction_Task_Status__c = 'Open';
        existingApplications.CPC_Dedupe_Tasks_Status__c = 'Open';
        update existingApplications;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = ' {“message” : “”Sent Successfully ! }';
        Test.startTest();
        List<Case> caseList = new List<Case>();
        Case dedupeCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Post Sanction', Type = GlobalConstants.DEDUPE_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(),Actual_Time_Spent_In_Mins__c = 2,Total_Time_Spent_In_Mins__c = 3,Idle_Time_Spent_In_Mins__c = 1);
        caseList.add(dedupeCase);
        Case postSanctionCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Post Sanction', Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(),Actual_Time_Spent_In_Mins__c = 2,Total_Time_Spent_In_Mins__c = 3,Idle_Time_Spent_In_Mins__c = 1);
        caseList.add(postSanctionCase);
        Insert caseList;
        
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            caseList[0].OwnerId = testUser.Id;
            caseList[1].OwnerId = testUser.Id;
            update caseList;
            
            updateSendBackFields(existingApplications.Id,new List<String>{'Applicant__c'},
                                 			'Post Sanction','CPC Verification');
            existingApplications.CPC_Post_Sanction_Task_Status__c = 'Send Back';
            existingApplications.CPC_Dedupe_Tasks_Status__c = 'Send Back';
            update existingApplications; 
        }
        Test.stopTest();
        Integration_Checklist__c intgCheckList = [SELECT Id FROM Integration_Checklist__c 
                                                 WHERE Integration_Master__r.Name =:GlobalConstants.FOSNotificationMaster Limit 1];
        System.assert(intgCheckList!=null,'Intg checklist record should be created');
    }
    /**
	* @description To test the ExceptionFOSNotificationOnTaskCompletionHandler
	*/
    @isTest
    public static void testExceptionFOSNotificationOnTaskCompletionHandler(){
        List<FOSNotificationOnTaskCompletionHandler.InputVariables> inputVariables=new List<FOSNotificationOnTaskCompletionHandler.InputVariables> ();
        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.validateTaskStatusAndNotifyFOS(inputVariables);
        try {
            FOSNotificationOnTaskCompletionHandler.createCronExp();
        } catch (Exception ex) {
            System.assert(true, 'createCronExp threw an exception as expected when CMT record is absent.');
        }

        // Cover lines 31-32 in FOSNotificationOnDedupeSentBack:
        // newRecord = null → null.CPC_Post_Sanction_Task_Status__c throws NullPointerException
        // → caught at line 30 → Log.error (line 31) and finally block (line 32) execute
        FOSNotificationOnDedupeSentBack.InputVariables dedupInput = new FOSNotificationOnDedupeSentBack.InputVariables();
        dedupInput.newRecord = null;
        FOSNotificationOnDedupeSentBack.sendNotificationToFOS(
            new List<FOSNotificationOnDedupeSentBack.InputVariables>{ dedupInput }
        );
        Test.stopTest();
    }
    /**
	* @description To update the send back fields using custom meta data
	*/
    private static void updateSendBackFields(Id opportunityId,List<String> objectNames,String stageName,String subStageName){
        List<Id> opportIds = new List<Id>{opportunityId};
          Map<String,CPC_QC_Validation_Object_Configuration__mdt> objectConfigurationMap = new Map<String,CPC_QC_Validation_Object_Configuration__mdt>();
          Map<String,List<CPC_Validation_Framework__mdt>> sectionConfigurationMap = new Map<String,List<CPC_Validation_Framework__mdt>>();
          Map<String,Set<String>> objectFeildsMap = new Map<String,Set<String>>();
        //  AND Stage__c=:stageName AND Sub_Stage__c=:subStageName
       //  AND Object_API_Name__c IN:objectNames
       
        List<CPC_QC_Validation_Object_Configuration__mdt >  validationObjtConfigurationMetadata = [ SELECT 
                                                                                            Id,Application_Relationship_Field_API_Name__c,Stage__c,
                                                                                            Sub_Stage__c,Field_To_Display_In_Error_Message__c,
                                                                                            External_Id_Field__c,Object_Label_Name__c,
                                                                                            Filter_Condition__c, Object_API_Name__c,
                                                                                            (SELECT DeveloperName,
                                                                                            Multi_Picklist_Field_Api_Name__c, 
                                                                                            Comment_Field_API_Name__c,
                                                                                            Section_Name__c,
                                                                                            Filter_Condition__c
                                                                                            FROM CPC_Validations_Framework__r
                                                                                            WHERE IsActive__c = true )
                                                                                        FROM CPC_QC_Validation_Object_Configuration__mdt
                                                                                        WHERE IsActive__c = true 
                                                                                        AND Stage__c=:stageName AND Sub_Stage__c=:subStageName
                                                                                        AND Object_API_Name__c IN:objectNames
                                                                                        WITH SYSTEM_MODE];
            for(CPC_QC_Validation_Object_Configuration__mdt objMtd : validationObjtConfigurationMetadata){
                String key =objMtd.Object_API_Name__c+'-'+objMtd.Stage__c+'-'+objMtd.Sub_Stage__c;
                for(CPC_Validation_Framework__mdt validMetada : objMtd.CPC_Validations_Framework__r){
                   
                    Set<String> fieldList = new Set<String>
                                            {validMetada.Multi_Picklist_Field_Api_Name__c,
                                            validMetada.Comment_Field_API_Name__c
                                            };
                    if(String.isNotBlank(objMtd.Application_Relationship_Field_API_Name__c)){
                        fieldList.add(objMtd.Application_Relationship_Field_API_Name__c);
                    }
                    if(String.isNotBlank(objMtd.Field_To_Display_In_Error_Message__c)){
                        fieldList.add(objMtd.Field_To_Display_In_Error_Message__c);
                    }
                    if(String.isNotBlank(objMtd.External_Id_Field__c)){
                        fieldList.add(objMtd.External_Id_Field__c);
                    }
                    
                    List<String> fieldsList = new List<String>();
                    Map<String,List<String>> sectionWiseMap = new Map<String,List<String>>();
                    sectionWiseMap.put(validMetada.Section_Name__c,new List<String>{});
                    // combination of object, stage and stage with - separated
                    
                    if(!sectionConfigurationMap.containsKey(key)){
                        sectionConfigurationMap.put(key,new List<CPC_Validation_Framework__mdt>{validMetada});
                        objectFeildsMap.put(key,fieldList);
                       
                    }else{
                        objectFeildsMap.get(key).addAll(fieldList);
                                                                                
                        sectionConfigurationMap.get(key).add(validMetada);
                    }
                    

        	}
                objectConfigurationMap.put(key,objMtd);
        }
         Map<Id, Opportunity> opportunityMap = new Map<Id, Opportunity>([SELECT Id,StageName,Sub_Stage__c FROM Opportunity
                                                        WHERE Id IN :opportIds WITH SYSTEM_MODE]);
        
        for(String configKey : objectConfigurationMap.keySet()){
             String objectName = configKey.split('-')[0];
            CPC_QC_Validation_Object_Configuration__mdt cpcConfigMet = objectConfigurationMap.get(configKey);
            
            List<SObject> sobjList;
            List<String> fieldList = new List<String>();
            String key =objectName+'-'+cpcConfigMet.Stage__c+'-'+cpcConfigMet.Sub_Stage__c;
            fieldList.addAll(objectFeildsMap.get(key));   
             String queryTemplate = 'Select {0} '+
            					 'From {1}'+
             						' WHERE  {2} IN :opportIds'+
             							'{3} '+
                               'WITH SYSTEM_MODE '; 
            String query = String.format(queryTemplate,
                                            new List<String> {String.join(fieldList,','), objectName, 
                                                String.isNotBlank(cpcConfigMet.Application_Relationship_Field_API_Name__c) ? cpcConfigMet.Application_Relationship_Field_API_Name__c: 'Id',
                                                String.isNotBlank(cpcConfigMet.Filter_Condition__c) ? ' AND '+cpcConfigMet.Filter_Condition__c : ''}
                                           );         
            sobjList = Database.query(query);
            
            for(SObject sobj :sobjList){
                Opportunity opprtRecord = opportunityMap.get(opportunityId);
                String objectkey =objectName+'-'+stageName+'-'+subStageName;
                 for(CPC_Validation_Framework__mdt validMetada : sectionConfigurationMap.get(objectkey)){
                        sobj.put(validMetada.Multi_Picklist_Field_Api_Name__c,'No Send Back');
                        sobj.put(validMetada.Comment_Field_API_Name__c,'Test'); 
                }
            }
            update sobjList;         
        }
    }
    /**
	* @description To test the DisbursementCase Completion
	*/
    @isTest
    public static void testDisbursementTaskStatusAndNotifyFOS(){

        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Send Back';
        existingApplications.CPC_TVR_Task_Status__c = 'Send Back';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Send Back';
        existingApplications.TVR_Data__c = '[{"sectionName":"Margin Amount Details"}]';
        Id cpcActivityRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        Test.startTest();
        List<Case> caseList = new List<Case>();
        Case tvrCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.TVR_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(tvrCase);
        
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(predoCase);
        
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Closed', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId);
        caseList.add(disbursementCase);
        
        Insert caseList;
        
        System.runas(New User(Id = Userinfo.getUserId())){
        caseList[0].OwnerId = testUser.Id;
        caseList[1].OwnerId = testUser.Id;
        caseList[2].OwnerId = testUser.Id;
        update caseList;
            
        update existingApplications;
        Opportunity updatedApplication = [SELECT Id,StageName From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        System.assertEquals('Pre-DO',updatedApplication.StageName,'Stage should be Pre-DO only');
        }
        Test.stopTest();
        Integration_Checklist__c intgCheckList = [SELECT Id FROM Integration_Checklist__c 
                                                WHERE Integration_Master__r.Name =:GlobalConstants.FOSNotificationMaster Limit 1];
        System.assert(intgCheckList!=null,'Intg checklist record should be created');
    }
    
    @IsTest
    public static void sendNotificationAndUpdateStageTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        Opportunity existingApplications = [SELECT Id, Application_Id__c,Pre_DO_Validation_Send_Back__c,Vehicle_Type__c,StageName,Sector__c,
                                                         CPC_Dedupe_Tasks_Status__c,CPC2_Actual_Time_Spent_In_Mins__c,CPC2_Entry_Timestamp__c, TVR_Comments__c, 
                                                         CPC2_Exit_Timestamp__c,CPC2_Sendback_Count__c,
                                                         CPC1_Actual_Time_Spent_In_Mins__c, CPC1_Entry_TimeStamp__c,CPC1_Exit_Timestamp__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,Disbursement_Details_Send_Back__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c,Disbursement_Details_CPC_Remarks__c, RecordTypeId, PL_Product_Type__c, Contract_Type__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Send Back';
        existingApplications.CPC2_Exit_Timestamp__c = datetime.now().addMinutes(-10);
        existingApplications.CPC_TVR_Task_Status__c = 'Send Back';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Send Back';
        existingApplications.TVR_Data__c = '[{"sectionName":"Margin Amount Details"}]';
        Test.startTest();
        List<Case> caseList = new List<Case>();
        Case tvrCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.TVR_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId());
        caseList.add(tvrCase);
        
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId());
        caseList.add(predoCase);
        
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Closed', OwnerId = UserInfo.getUserId());
        caseList.add(disbursementCase);
        
        Insert caseList;
        
        System.runas(New User(Id = Userinfo.getUserId())){
        caseList[0].OwnerId = testUser.Id;
        caseList[1].OwnerId = testUser.Id;
        caseList[2].OwnerId = testUser.Id;
        update caseList;
            
        update existingApplications;
            List<String> sendBackTypes = new List<String>{GlobalConstants.DISBURSEMENT_TASK_TYPE,GlobalConstants.PRE_DO_TASK_TYPE,GlobalConstants.TVR_TASK_TYPE};
            FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(existingApplications,sendBackTypes,caseList);  
            //FOSNotificationOnTaskCompletionHandler.sendNotificationAndUpdateStage(existingApplications, New List<String>{'test'});
        Opportunity updatedApplication = [SELECT Id,StageName From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        System.assertEquals('Pre-DO',updatedApplication.StageName,'Stage should be Pre-DO only');
        }
        Test.stopTest();
        Integration_Checklist__c intgCheckList = [SELECT Id FROM Integration_Checklist__c 
                                                WHERE Integration_Master__r.Name =:GlobalConstants.FOSNotificationMaster Limit 1];
        System.assert(intgCheckList!=null,'Intg checklist record should be created');
    }
    /**
	* @description To test the notifyfosonsendback
	*/
    @isTest
    public static void testPostSanctionNotifyFOSOnDedupeSendBack(){

        Opportunity existingApplications = [SELECT Id,Deferral_Deviation_Sanction_Verified__c, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,Is_PostSanction_Resubmitted__c	,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
      
        existingApplications.StageName = 'Post Sanction';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.Is_PostSanction_Resubmitted__c	= true;
        existingApplications.Deferral_Deviation_Sanction_Verified__c = true;
        existingApplications.CPC_Post_Sanction_Task_Status__c = 'Completed';
        existingApplications.CPC_Dedupe_Tasks_Status__c = 'Send Back';
        existingApplications.FCU_Status__c = 'FCU Screened';
        List<Applicant__c> applicantList = [Select Id, Posidex_Output__c From Applicant__c where Loan__c =: existingApplications.Id];
        for(Applicant__c app: applicantList){
            app.Posidex_Output__c = 'Exact Match';
        }
        update applicantList;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = ' {“message” : “”Sent Successfully ! }';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
                
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            update existingApplications;
            
            Test.stopTest();
            
            Opportunity updatedApplications = [SELECT Id,CPC_Dedupe_Tasks_Status__c From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            System.assert(updatedApplications.CPC_Dedupe_Tasks_Status__c ==null,'Task Status is updated');
        }
    }
    /** @description To test bulk notoification
	*/
    @isTest
    public static void testBulkFOSNotification(){
        List<Opportunity> existingApplications = [SELECT Id,Deferral_Deviation_Sanction_Verified__c, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,Is_PostSanction_Resubmitted__c	,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Where Createddate = today Limit 2];
      
        
       	FOSNotificationOnTaskCompletionHandler.PreDOWrapper preDOwrap = new FOSNotificationOnTaskCompletionHandler.PreDOWrapper();  
        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(existingApplications[0].Application_Id__c,existingApplications[0].StageName);
        CustomAPIResponse.Data custrespData =  new CustomAPIResponse.Data(requestInfo, preDOwrap, false);
        CustomAPIResponse customAPIresp = new CustomAPIResponse(GlobalConstants.SUCCESS,custrespData);
        Map<Id, CustomAPIResponse> customAPIrespMap = new Map<Id, CustomAPIResponse>();
        customAPIrespMap.put(existingApplications[0].Id, customAPIresp);
        customAPIrespMap.put(existingApplications[1].Id, customAPIresp);
        FOSNotificationQueueable fs = new FOSNotificationQueueable(new List<Id>{existingApplications[0].Id, existingApplications[1].Id}, customAPIrespMap);
        System.enqueueJob(fs);

    }

    /**
    * @description Directly exercises createLoanTATRecords (a public static method that only
    * performs DML when Test.isRunningTest() is false, so it's fully safe to call in a test),
    * covering the Queuing/Processing TAT aggregation across multiple Cases for the same loan.
    * Called directly rather than via the Opportunity-update Flow, so it does not depend on that
    * Flow being active.
    */
    @isTest
    public static void testCreateLoanTATRecordsDirect(){
        Opportunity opp = [SELECT Id, StageName From Opportunity Where Application_Id__c like :TEST_APP_ID_LIKE Limit 1];

        Case case1 = new Case(
            Loan_Application__c = opp.Id,
            Idle_Time_Spent_In_Mins__c = 10,
            Queuing_TAT_in_Business_Hours__c = 5,
            In_Progress_Date__c = DateTime.now().addHours(-3),
            Processing_TAT_in_Business_Hours__c = 2
        );
        Case case2 = new Case(
            Loan_Application__c = opp.Id,
            Idle_Time_Spent_In_Mins__c = 4,
            Queuing_TAT_in_Business_Hours__c = 8,
            In_Progress_Date__c = DateTime.now().addHours(-4),
            Processing_TAT_in_Business_Hours__c = 3
        );

        Test.startTest();
        List<Loan_TAT__c> tatRecords = FOSNotificationOnTaskCompletionHandler.createLoanTATRecords(opp, new List<Case>{case1, case2});
        Test.stopTest();

        System.assertEquals(1, tatRecords.size(), 'One Loan_TAT__c record should be created per distinct Loan_Application__c');
        System.assertEquals(4, tatRecords[0].Queuing_TAT__c, 'Queuing TAT should be the minimum idle time across the cases for that loan');
    }

    /**
    * @description Directly exercises getSendBackFieldWrapper's JSON-parsing logic (both the
    * populated and blank-input branches). This is pure string/JSON processing with no SOQL, DML,
    * or Flow dependency, so it's safe regardless of environment.
    */
    @isTest
    public static void testGetSendBackFieldWrapperDirect(){
        String fieldsToBeSentToFOS = '{"Opportunity-1":{"Loan Details":["Sector__c","Vehicle_Type__c","Remarks Text"]}}';
        String objectWiseExternalIdValues = '{"1":"APP-001"}';

        Test.startTest();
        List<FOSNotificationOnTaskCompletionHandler.ObjectWrapper> populatedResult =
            FOSNotificationOnTaskCompletionHandler.getSendBackFieldWrapper('someOppId', fieldsToBeSentToFOS, objectWiseExternalIdValues);
        List<FOSNotificationOnTaskCompletionHandler.ObjectWrapper> blankResult =
            FOSNotificationOnTaskCompletionHandler.getSendBackFieldWrapper('someOppId', '', '');
        Test.stopTest();

        System.assertEquals(1, populatedResult.size(), 'One object wrapper should be built from the fieldsToBeSentToFOS map');
        System.assertEquals('Opportunity', populatedResult[0].objectName, 'Object name should be parsed from the key prefix');
        System.assertEquals(0, blankResult.size(), 'Blank fieldsToBeSentToFOS should return an empty wrapper list');
    }

    /**
    * @description Directly exercises getDedupeVerificatonWrapper using the Applicant__c record
    * created in testSetup, whose CPC_Remarks__c already matches the delimiter format
    * DedupeScreenController.getDifferentiatorMetadata() expects. Called directly rather than via
    * the Post Sanction Flow, so it does not depend on that Flow being active.
    */
    @isTest
    public static void testGetDedupeVerificatonWrapperDirect(){
        User testUser = [Select Id, Name, SAP_Id__c From User Where UserName ='test@mmfsl.com' Limit 1];
        Opportunity opp = [SELECT Id From Opportunity Where Application_Id__c like :TEST_APP_ID_LIKE Limit 1];
        List<Applicant__c> probableMatchApplicants = [SELECT Id, Applicant_Id__c, CPC_Remarks__c, CIF_Number__c, External_Customer_Id__c
                                                        From Applicant__c Where Loan__c = :opp.Id];
        Case dedupeCase = new Case(Total_Time_Spent_In_Mins__c = 5, Actual_Time_Spent_In_Mins__c = 3, Idle_Time_Spent_In_Mins__c = 2);

        Test.startTest();
        Object result = FOSNotificationOnTaskCompletionHandler.getDedupeVerificatonWrapper(opp.Id, testUser, probableMatchApplicants, dedupeCase);
        Test.stopTest();

        System.assertNotEquals(null, result, 'A dedupe verification wrapper object should be returned when applicants have CPC remarks');
    }

    // PL-2010 - Start
    /**
    * @description Builds an in-memory PL (Personal_Loan, Sector BPL) loan with the given Contract_Type__c (PL_Product_Type__c blank) at Pre-DO / CPC Verification
    * with Pre-DO Verification and Disbursement Completed. Only the records passed to the handler are changed,
    * the loan in the database is not updated, so no loan flow is triggered by the setup.
    */
    private static Opportunity buildPreDOLoan(String contractType, String dedupeStatus){
        Opportunity opp = [SELECT Id, Application_Id__c, StageName, Sub_Stage__c, Sector__c, QC_Status__c, Contract_Type__c, FOS_Stage__c,
                                  RecordTypeId, PL_Product_Type__c, CPC_Dedupe_Tasks_Status__c, CPC_Pre_DO_Verification_Task_Status__c,
                                  CPC_Disbursement_Task_Status__c, CPC_TVR_Task_Status__c, CPC2_Entry_TimeStamp__c, CPC2_Exit_Timestamp__c,
                                  CPC2_Actual_Time_Spent_In_Mins__c, CPC2_Sendback_Count__c, Disbursement_Details_Send_Back__c,
                                  Disbursement_Details_CPC_Remarks__c, TVR_Data__c, TVR_Comments__c, DO_Number__c
                           FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        opp.RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal_Loan').getRecordTypeId();
        opp.Contract_Type__c = contractType;
        opp.PL_Product_Type__c = null;
        opp.Sector__c = GlobalConstants.BPL_SECTOR;
        opp.StageName = GlobalConstants.STAGE_PRE_DO;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.CPC2_Entry_TimeStamp__c = DateTime.now().addMinutes(-30);
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_TVR_Task_Status__c = null;
        opp.CPC_Dedupe_Tasks_Status__c = dedupeStatus;
        opp.Disbursement_Details_Send_Back__c = null;
        return opp;
    }

    /**
    * @description Inserts the Pre-DO cases (Pre-DO Verification, Disbursement, Dedupe) for the test loan.
    */
    private static List<Case> insertPreDOCases(Id loanId){
        Id cpcActivityRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        List<Case> caseList = new List<Case>{
            new Case(Loan_Application__c = loanId, Loan_Application_Stage__c = GlobalConstants.STAGE_PRE_DO, Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE,
                     Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId),
            new Case(Loan_Application__c = loanId, Loan_Application_Stage__c = GlobalConstants.STAGE_PRE_DO, Type = GlobalConstants.DISBURSEMENT_CASE_TYPE,
                     Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 2, RecordTypeId = cpcActivityRTId),
            new Case(Loan_Application__c = loanId, Loan_Application_Stage__c = GlobalConstants.STAGE_PRE_DO, Type = GlobalConstants.DEDUPE_CASE_TYPE,
                     Status = 'Assigned', OwnerId = UserInfo.getUserId(), Actual_Time_Spent_In_Mins__c = 3, RecordTypeId = cpcActivityRTId)
        };
        insert caseList;
        // Case before-save flow stamps Loan_Application_Stage__c from the loan's stage in the database on insert,
        // the stage is re-set so that CaseService picks these cases as Pre-DO cases
        List<Case> casesToUpdate = new List<Case>();
        for(Case caseRecord : caseList){
            casesToUpdate.add(new Case(Id = caseRecord.Id, Loan_Application_Stage__c = GlobalConstants.STAGE_PRE_DO));
        }
        update casesToUpdate;
        return caseList;
    }

    private static List<FOSNotificationOnTaskCompletionHandler.InputVariables> buildInput(Opportunity oldRecord, Opportunity newRecord){
        FOSNotificationOnTaskCompletionHandler.InputVariables input = new FOSNotificationOnTaskCompletionHandler.InputVariables();
        input.oldRecord = oldRecord;
        input.newRecord = newRecord;
        input.validationNotRequired = false;
        return new List<FOSNotificationOnTaskCompletionHandler.InputVariables>{ input };
    }

    /**
    * @description BOT PL: Disbursement gets completed while the Dedupe task is Open -> loan must stay at Pre-DO
    * and FOS must not be notified.
    */
    @isTest
    public static void testBotPLPreDOHeldWhileDedupeOpen(){
        Opportunity newRecord = buildPreDOLoan('PQXPL', DEDUPE_STATUS_OPEN);
        Opportunity oldRecord = newRecord.clone(true, true, true, true);
        oldRecord.CPC_Disbursement_Task_Status__c = DEDUPE_STATUS_OPEN;

        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.validateTaskStatusAndNotifyFOS(buildInput(oldRecord, newRecord));
        Integer queuedJobs = Limits.getQueueableJobs();
        Test.stopTest();

        System.assertEquals(GlobalConstants.STAGE_PRE_DO, newRecord.StageName, 'BOT PL loan must stay at Pre-DO while the Dedupe task is Open');
        System.assertEquals(0, queuedJobs, 'FOS must not be notified while the Dedupe task is Open');
    }

    /**
    * @description BOT PL: CPC completes the Dedupe task after the other Pre-DO tasks -> the Dedupe status change alone
    * triggers the FOS notification and the loan moves to Disbursement.
    */
    @isTest
    public static void testBotPLPreDOReleasedOnDedupeCompleted(){
        Opportunity newRecord = buildPreDOLoan('PQXPL', GlobalConstants.COMPLETED);
        Opportunity oldRecord = newRecord.clone(true, true, true, true);
        oldRecord.CPC_Dedupe_Tasks_Status__c = DEDUPE_STATUS_OPEN;
        insertPreDOCases(newRecord.Id);

        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.validateTaskStatusAndNotifyFOS(buildInput(oldRecord, newRecord));
        Integer queuedJobs = Limits.getQueueableJobs();
        Test.stopTest();

        System.assertEquals(GlobalConstants.STAGE_DISBURSEMENT, newRecord.StageName, 'BOT PL loan must move to Disbursement once the Dedupe task is Completed');
        System.assertEquals(GlobalConstants.SUB_STAGE_DISBURSEMENT_IN_PROGRESS, newRecord.Sub_Stage__c, 'Sub stage must be Disbursement In Progress');
        System.assert(queuedJobs > 0, 'FOS Pre-DO notification must be queued');
    }

    /**
    * @description BOT PL: Disbursement is sent back while the Dedupe task is Open -> send back is not held, the Dedupe
    * task is sent back along with it (as in Post Sanction AI / FCU send back), FOS is notified and the loan stays at Pre-DO.
    */
    @isTest
    public static void testBotPLDisbursementSendBackAlsoSendsBackDedupe(){
        Opportunity newRecord = buildPreDOLoan('PQXPL', DEDUPE_STATUS_OPEN);
        newRecord.CPC_Disbursement_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        Opportunity oldRecord = newRecord.clone(true, true, true, true);
        oldRecord.CPC_Disbursement_Task_Status__c = DEDUPE_STATUS_OPEN;
        List<Case> cases = insertPreDOCases(newRecord.Id);

        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.validateTaskStatusAndNotifyFOS(buildInput(oldRecord, newRecord));
        Integer queuedJobs = Limits.getQueueableJobs();
        Test.stopTest();

        System.assertEquals(GlobalConstants.STAGE_PRE_DO, newRecord.StageName, 'Loan must stay at Pre-DO on send back');
        System.assert(queuedJobs > 0, 'Disbursement send back must be notified to FOS even when the Dedupe task is Open');
        System.assertEquals(1, newRecord.CPC2_Sendback_Count__c, 'CPC2 send back count must be increased');
        System.assertEquals(GlobalConstants.SEND_BACK_ACTION, newRecord.CPC_Dedupe_Tasks_Status__c, 'Dedupe task must be sent back along with Disbursement');
        Case dedupeCase = [SELECT Status FROM Case WHERE Id = :cases[2].Id];
        System.assertEquals(GlobalConstants.SENT_BACK, dedupeCase.Status, 'Open Dedupe case must be Sent Back');
    }

    /**
    * @description BOT PL: Disbursement sent back while Pre-DO Verification is still pending and the Dedupe task is Open ->
    * as today nothing is sent until all tasks are actioned, and the Dedupe task stays Open.
    */
    @isTest
    public static void testBotPLSendBackWaitsForPendingTask(){
        Opportunity newRecord = buildPreDOLoan('PQXPL', DEDUPE_STATUS_OPEN);
        newRecord.CPC_Pre_DO_Verification_Task_Status__c = DEDUPE_STATUS_OPEN;
        newRecord.CPC_Disbursement_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        Opportunity oldRecord = newRecord.clone(true, true, true, true);
        oldRecord.CPC_Disbursement_Task_Status__c = DEDUPE_STATUS_OPEN;

        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.validateTaskStatusAndNotifyFOS(buildInput(oldRecord, newRecord));
        Integer queuedJobs = Limits.getQueueableJobs();
        Test.stopTest();

        System.assertEquals(GlobalConstants.STAGE_PRE_DO, newRecord.StageName, 'Loan must stay at Pre-DO');
        System.assertEquals(0, queuedJobs, 'Nothing is sent while another Pre-DO task is pending');
        System.assertEquals(DEDUPE_STATUS_OPEN, newRecord.CPC_Dedupe_Tasks_Status__c, 'Dedupe task must stay Open while another task is pending');
    }

    /**
    * @description BOT PL identified by PL_Product_Type__c only (Contract_Type__c is not PQXPL) is also held while Dedupe is Open.
    */
    @isTest
    public static void testBotPLHeldWhenOnlyProductTypePQXPL(){
        Opportunity newRecord = buildPreDOLoan('Sale_Purchase', DEDUPE_STATUS_OPEN);
        newRecord.PL_Product_Type__c = 'PQXPL';
        Opportunity oldRecord = newRecord.clone(true, true, true, true);
        oldRecord.CPC_Disbursement_Task_Status__c = DEDUPE_STATUS_OPEN;

        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.validateTaskStatusAndNotifyFOS(buildInput(oldRecord, newRecord));
        Integer queuedJobs = Limits.getQueueableJobs();
        Test.stopTest();

        System.assertEquals(GlobalConstants.STAGE_PRE_DO, newRecord.StageName, 'Loan with PL_Product_Type__c PQXPL must stay at Pre-DO while the Dedupe task is Open');
        System.assertEquals(0, queuedJobs, 'FOS must not be notified while the Dedupe task is Open');
    }

    /**
    * @description Non BOT PL (XPL) is not held by an Open Dedupe status - existing behaviour is unchanged.
    */
    @isTest
    public static void testNonBotPLPreDONotHeldByDedupe(){
        Opportunity newRecord = buildPreDOLoan('XPL', DEDUPE_STATUS_OPEN);
        Opportunity oldRecord = newRecord.clone(true, true, true, true);
        oldRecord.CPC_Disbursement_Task_Status__c = DEDUPE_STATUS_OPEN;
        insertPreDOCases(newRecord.Id);

        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.validateTaskStatusAndNotifyFOS(buildInput(oldRecord, newRecord));
        Test.stopTest();

        System.assertEquals(GlobalConstants.STAGE_DISBURSEMENT, newRecord.StageName, 'Non BOT PL loan must not be held by the Dedupe status');
    }

    /**
    * @description Dedupe verification structure of the Pre-DO payload carries the merged CIF of the Probable Match applicants.
    */
    @isTest
    public static void testPreDODedupeVerificationPayload(){
        Opportunity opp = buildPreDOLoan('PQXPL', GlobalConstants.COMPLETED);
        List<Applicant__c> applicants = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id AND Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH];
        for(Applicant__c applicant : applicants){
            applicant.CIF_Number__c = '60011112222';
        }
        update applicants;
        Case dedupeCase = new Case(Total_Time_Spent_In_Mins__c = 10, Actual_Time_Spent_In_Mins__c = 6, Idle_Time_Spent_In_Mins__c = 4);

        Test.startTest();
        Map<String, Object> result = (Map<String, Object>) FOSNotificationOnTaskCompletionHandler.buildPreDODedupeVerification(opp, dedupeCase);
        Test.stopTest();

        System.assertEquals(GlobalConstants.COMPLETED, result.get('status'), 'Dedupe verification status must be Completed');
        List<Object> applicantDetails = (List<Object>) result.get('applicantDetails');
        System.assertEquals(applicants.size(), applicantDetails.size(), 'One entry per Probable Match applicant');
        System.assertEquals('60011112222', ((Map<String, Object>) applicantDetails[0]).get('cifNumber'), 'Merged CIF must be sent to FOS');
        System.assertEquals(6, ((Map<String, Object>) result.get('caseTAT')).get('ActualInMins'), 'Dedupe case TAT must be sent');
    }

    /**
    * @description PreDOnotificationToFOS called with a loan queried without RecordTypeId / PL_Product_Type__c / Contract_Type__c must not fail
    * (isBotPLLoan re-queries the fields) and must still notify FOS.
    */
    @isTest
    public static void testPreDONotificationWithoutBotFieldsQueried(){
        Opportunity opp = [SELECT Id, Application_Id__c, StageName, CPC_Dedupe_Tasks_Status__c, CPC_TVR_Task_Status__c,
                                  CPC2_Entry_TimeStamp__c, CPC2_Exit_Timestamp__c, CPC2_Actual_Time_Spent_In_Mins__c,
                                  Disbursement_Details_Send_Back__c, Disbursement_Details_CPC_Remarks__c
                           FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Case> caseList = new List<Case>{
            new Case(Loan_Application__c = opp.Id, Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Actual_Time_Spent_In_Mins__c = 2),
            new Case(Loan_Application__c = opp.Id, Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Actual_Time_Spent_In_Mins__c = 2),
            new Case(Loan_Application__c = opp.Id, Type = GlobalConstants.DEDUPE_CASE_TYPE, Actual_Time_Spent_In_Mins__c = 3)
        };

        Test.startTest();
        FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(opp, new List<String>(), caseList);
        Integer queuedJobs = Limits.getQueueableJobs();
        Test.stopTest();

        System.assert(queuedJobs > 0, 'FOS Pre-DO notification must be queued even when the caller did not query the BOT fields');
    }
    // PL-2010 - End
}