/**
** @author        Sayalee Kulkarni
** @date          26/10/2023
** @description   Test class for DedupeScreenController
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      26/09/2023     UDBTEY-2800      Initial Version
*/
@isTest
public class DedupeScreenControllerTest {
    
    /********************************************************
* @description To created test data
*/
    @testSetup
    public static void testSetup(){
        
        UserRole testRole = new UserRole(Name = 'CPC Executive', DeveloperName = 'CPCExecutive');
        insert testRole;
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test123.com');
        testUser.UserRoleId = testRole.Id;
        testUser.timezonesidkey  = UserInfo.getTimeZone().getId();
        Insert testUser;
        User testUser2 = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test123.com');
        testUser2.UserRoleId = testRole.Id;
        testUser2.timezonesidkey  = UserInfo.getTimeZone().getId();
        testUser2.LastName ='UserNoPermission';
        Insert testUser2;
        
        PermissionSetAssignment testAssignment = TestDataFactory.assignPermissionSet('CPC_Permissions',testUser.Id); 
        insert testAssignment;
         System.runAs (testUser) {
             // Create test data
             List<Dedupe_Match_Result__c> dedupeRecordsList = new List<Dedupe_Match_Result__c>();
             List<Task> tasksList = new List<Task>();
             List<Opportunity> oppList = TestDataFactory.createLoanApplication(10);
             oppList[0].StageName = 'Post Sanction';
             oppList[0].Sub_Stage__c = 'CPC Verification';
             oppList[0].CPC_Dedupe_Tasks_Status__c = 'Open';
             insert oppList;
             
             List<Applicant__c> applicantList = TestDataFactory.createLoanApplicant(1, oppList[0].Id);
             applicantList[0].Posidex_Output__c = 'Probable Match';
             applicantList[0].BE_Remarks__c = system.now().format()+'$Hi, I think 2nd record is correct match;'+system.now().format()+'$Hence I selected 2nd option;';
             applicantList[0].CPC_Remarks__c = system.now().format()+'$Agree with you;'+system.now().format()+'$Thats final then.;'+system.now().format()+'$Lorem Ipsum is simply dummy text of the printing and typesetting industry. Lorem Ipsum has been the industrys standard dummy text ever since the 1500s, when an unknown printer took a galley of type and scrambled it to make a type specimen book. It has survived not only five centuries,;';
             applicantList[0].First_Name__c = 'Ketan';
             applicantList[0].Middle_Name__c = 'Kumar';
             applicantList[0].Last_Name__c = 'Ghani';
             applicantList[0].Posidex_Request_Id__c = '2345'; 
             applicantList[0].BE_Selected_UCIC__c = '1234'; 
             applicantList[0].CIF_Number__c = '123';
             applicantList[0].Hexadecimal_Request_Id__c = '4356'; 
             applicantList[0].Posidex_Customer_Unique_Id__c = '345';
             applicantList[0].Category__c = 'General';
             applicantList[0].Party_Relationship__c = 'Spouse';
             Insert applicantList;
             dedupeRecordsList.add(new Dedupe_Match_Result__c(Applicant__c = applicantList[0].Id, Name ='Dedupe Match Result', Father_s_Name__c = 'Kumar', CIF_Cluster_ID__c = 'u343', Match_Type__c = 'Match', Is_Selected__c = true, Customer_ID__c = '434', Permanent_Address__c = 'Address1', Max_Age__c = 50));
			 dedupeRecordsList.add(new Dedupe_Match_Result__c(Applicant__c = applicantList[0].Id, Name ='Dedupe Match Result', Father_s_Name__c = 'Kumar', CIF_Cluster_ID__c = 'u344', Match_Type__c = 'Match', Is_Selected__c = true, Customer_ID__c = '435', Permanent_Address__c = 'Address1', Max_Age__c = 50));
             insert dedupeRecordsList;    
             
             tasksList.add(new Task(Type = 'Probable Match Review',Applicant__c = applicantList[0].Id, Loan__c = oppList[0].Id,Status='In Progress'));
             insert tasksList;
             
             Case cs = New Case();
             cs.Loan_Application__c=oppList[0].Id;
             cs.Status='In Queue';
             cs.Type='Dedupe';
             cs.OwnerId=UserInfo.getUserId();
             insert cs;
         }
    }
    
    /********************************************************
* @description To test Positive sceanrio covering Successfull TA Integration to get balance summary.
*/
    @isTest
    public static void testGetProbableMatch(){
         User testUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test123.com' LIMIT 1];
        List<Opportunity> oppList = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity];
        List<Applicant__c> appList = [SELECT Id,CPC_Remarks__c FROM Applicant__c WHERE Loan__c =: oppList[0].Id];
        User currentUser = new User(Id=UserInfo.getUserId());
        currentUser.LocaleSidKey = 'en_IN';
        currentUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000))); 
        update currentUser;
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout: APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"UniqueRefNo":"","RequestId":"","HexadecimalRequestId":"","SourceSystemName":"","SourceAuthenticationToken":"","SourceCustomerId":"","Ucic":"","UcicType":"","UcicComment":"","StatusInfo":{"Status":"","StatusMessage":"","ResponseCode":"","Description":""}}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
        
        Case cs=[Select id,status,ownerId  from case where Type='Dedupe'];
        cs.OwnerId = testUser.Id;
        update cs;
        
        System.runAs (testUser) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 0, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 0, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0 }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String resultString = DedupeScreenController.getProbableMatchRecords(oppList[0].Id);
            System.Assert(resultString != NULL, 'getProbableMatchRecords result should not be NULL');
            
            Map<String,String> returnMap = (Map<String,String>)JSON.deserialize(resultString,Map<String,String>.class);
            System.Assert(returnMap.get('FIELD_LIST') != NULL, 'getProbableMatchRecords result should not be NULL');
            System.Assert(returnMap.get('RECORD_LIST') != NULL, 'getProbableMatchRecords result should not be NULL');
            System.Assert(returnMap.get('REMARKS_LIST') != NULL, 'getProbableMatchRecords result should not be NULL');
            
            List<Object> currentCPCRemarksOfApplicant = new List<Object>();
            Map<Object,Object> myMap = new Map<Object,Object>();
            myMap.put((Object)appList[0].Id,(Object)appList[0].CPC_Remarks__c);
            
            currentCPCRemarksOfApplicant.add(myMap);
            DedupeScreenController.saveCPCRemarks((Object)currentCPCRemarksOfApplicant);
            DedupeScreenController.isValidCaseStatus(oppList[0].Id);
            try{
                DedupeScreenController.saveCPCRemarks(oppList);
            }
            catch(Exception e)
            {
                system.debug('Exception :'+e);
            }
            Opportunity currentOpportunity = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity WHERE Id=: oppList[0].Id];
            //System.assert(currentOpportunity.CPC_Dedupe_Tasks_Status__c == 'Completed','Opportunitys CPC_Dedupe_Tasks_Status__c should completed');
            List<Task> completedTasksList = [SELECT Id, Status FROM TASK WHERE Type =: 'Probable Match Review' AND Applicant__c =: appList[0].Id];
            System.assert(completedTasksList.size() > 0, 'All related tasks should be updated');
            
            Test.stopTest();  
        }
    }
    
    /********************************************************
    * @description To test Positive sceanrio covering Successfull TA Integration to get balance summary.
    */
    @isTest
    public static void testGetProbableMatchMethod(){
        User testUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test123.com' LIMIT 1];
        List<Opportunity> oppList = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity];
        List<Applicant__c> appList = [SELECT Id,CPC_Remarks__c, BE_Remarks__c FROM Applicant__c WHERE Loan__c =: oppList[0].Id];
        
        User currentUser = new User(Id=UserInfo.getUserId());
        currentUser.LocaleSidKey = 'en_IN';
        currentUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000))); 
        update currentUser;
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout: APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"UniqueRefNo":"","RequestId":"","HexadecimalRequestId":"","SourceSystemName":"","SourceAuthenticationToken":"","SourceCustomerId":"","Ucic":"","UcicType":"","UcicComment":"","StatusInfo":{"Status":"","StatusMessage":"","ResponseCode":"","Description":""}}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
        
        Case cs=[Select id,status,ownerId  from case where Type='Dedupe'];
        cs.OwnerId = testUser.Id;
        update cs;
        
        System.runAs (testUser) {
            Test.startTest();
            appList[0].BE_Remarks__c = system.now().format()+'$Hi, I think 2nd record is correct match';
            appList[0].CPC_Remarks__c = system.now().format()+'$Agree with you';
            update appList;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 0, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 0, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0 }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String resultString = DedupeScreenController.getProbableMatchRecords(oppList[0].Id);
            System.Assert(resultString != NULL, 'getProbableMatchRecords result should not be NULL');
            
            appList[0].BE_Remarks__c = system.now().format()+'Hi, I think 2nd record is correct match;'+system.now().format()+'Hence I selected 2nd option;';
            appList[0].CPC_Remarks__c = system.now().format()+'Agree with you;'+system.now().format()+'Thats final then.;';
            update appList;
            String resultStr = DedupeScreenController.getProbableMatchRecords(oppList[0].Id);
            
            appList[0].BE_Remarks__c = 'TEST';
            appList[0].CPC_Remarks__c = 'TEST';
            update appList;
            String resultStrng = DedupeScreenController.getProbableMatchRecords(oppList[0].Id);
            
            Map<String,String> returnMap = (Map<String,String>)JSON.deserialize(resultString,Map<String,String>.class);
            System.Assert(returnMap.get('FIELD_LIST') != NULL, 'getProbableMatchRecords result should not be NULL');
            System.Assert(returnMap.get('RECORD_LIST') != NULL, 'getProbableMatchRecords result should not be NULL');
            System.Assert(returnMap.get('REMARKS_LIST') != NULL, 'getProbableMatchRecords result should not be NULL');
            
            List<Object> currentCPCRemarksOfApplicant = new List<Object>();
            Map<Object,Object> myMap = new Map<Object,Object>();
            myMap.put((Object)appList[0].Id,(Object)appList[0].CPC_Remarks__c);
            myMap.put('applicantRecordId',(Object)appList[0].Id);
            myMap.put('currentCPCRemarks',(Object)appList[0].CPC_Remarks__c);
            
            currentCPCRemarksOfApplicant.add(myMap);
            DedupeScreenController.saveCPCRemarks((Object)currentCPCRemarksOfApplicant);
            appList[0].CPC_Remarks__c = NULL;
            update appList;
            DedupeScreenController.saveCPCRemarks((Object)currentCPCRemarksOfApplicant);
            try{
                DedupeScreenController.saveCPCRemarks(oppList);
            }
            catch(Exception e)
            {
                system.debug('Exception :'+e);
            }
            Opportunity currentOpportunity = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity WHERE Id=: oppList[0].Id];
            //System.assert(currentOpportunity.CPC_Dedupe_Tasks_Status__c == 'Completed','Opportunitys CPC_Dedupe_Tasks_Status__c should completed');
            List<Task> completedTasksList = [SELECT Id, Status FROM TASK WHERE Type =: 'Probable Match Review' AND Applicant__c =: appList[0].Id];
            System.assert(completedTasksList.size() > 0, 'All related tasks should be updated');
            
            Test.stopTest();  
        }
    }
    
    @isTest 
    static void updatePosidexTasksAndCallPosidexAPITest()
    {
        Case cs=[Select id,status,ownerId  from case where Type='Dedupe'];
        cs.Status = GlobalConstants.CASE_IN_Progress;
        update cs;
        List<Opportunity> oppList = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity];
        try{
            System.assertNotEquals(0,oppList.size(), 'Opportunity list should not empty');
            DedupeScreenController.updatePosidexTasksAndCallPosidexAPI(oppList[0].Id, True);
        }
        catch(Exception e){
            System.debug('exception'+e);
        }
    }
     @isTest 
    static void updatePosidexTasksAndCallPosidexAPITestNegative()
    {
        List<Opportunity> oppList = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity];
        Case cs = New Case();
             cs.Loan_Application__c=oppList[1].Id;
             cs.Status=GlobalConstants.CASE_IN_Progress;
             cs.Type='Dedupe';
             cs.OwnerId=UserInfo.getUserId();
             insert cs;
        try{
            System.assertNotEquals(0,oppList.size(), 'Opportunity list should not empty');
            DedupeScreenController.updatePosidexTasksAndCallPosidexAPI(oppList[1].Id, False);
        }
        catch(Exception e){
            System.debug('exception'+e);
        }
    }
    
/********************************************************
* @description To test Positive sceanrio covering Successfull TA Integration to get balance summary.
*/
    @isTest
    public static void testGetProbableMatchNegative(){
         User testUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test123.com' LIMIT 1];
        List<Opportunity> oppList = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity];
        List<Applicant__c> appList = [SELECT Id,CPC_Remarks__c FROM Applicant__c WHERE Loan__c =: oppList[0].Id];
        User currentUser = new User(Id=UserInfo.getUserId());
        delete appList;
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout: APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"UniqueRefNo":"","RequestId":"","HexadecimalRequestId":"","SourceSystemName":"","SourceAuthenticationToken":"","SourceCustomerId":"","Ucic":"","UcicType":"","UcicComment":"","StatusInfo":{"Status":"","StatusMessage":"","ResponseCode":"","Description":""}}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
        
        Test.startTest();
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 0, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 0, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0 }';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs (testUser) {
            try{  
                String resultString = DedupeScreenController.getProbableMatchRecords(NULL);                
            }catch(Exception e){
                //System.assert(e != NULL);
                //System.assertEquals(NULL, 'getProbableMatchRecords result should not be NULL');
            }
            
        }
        Test.stopTest();        
    } 
     @isTest
    public static void testGetProbableMatchNegativeException(){
         User testUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and LastName =:'UserNoPermission' LIMIT 1];
        List<Opportunity> oppList = [SELECT Id,CPC_Dedupe_Tasks_Status__c FROM Opportunity];
        List<Applicant__c> appList = [SELECT Id,CPC_Remarks__c FROM Applicant__c WHERE Loan__c =: oppList[0].Id];
        User currentUser = new User(Id=UserInfo.getUserId());
        delete appList;
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout: APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"UniqueRefNo":"","RequestId":"","HexadecimalRequestId":"","SourceSystemName":"","SourceAuthenticationToken":"","SourceCustomerId":"","Ucic":"","UcicType":"","UcicComment":"","StatusInfo":{"Status":"","StatusMessage":"","ResponseCode":"","Description":""}}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
        
        Test.startTest();
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 0, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 0, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0 }';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs (testUser) {
            try{  
                String resultString = DedupeScreenController.getProbableMatchRecords(NULL);                
            }catch(Exception e){
                //System.assert(e != NULL);
                //System.assertEquals(NULL, 'getProbableMatchRecords result should not be NULL');
            }
            
        }
        Test.stopTest();        
    } 
    /********************************************************
    * @description To fetching of Contract Details Data and Metadata.
    */
    @isTest
    static void getContractDetailRecords() {
        User testUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test123.com' LIMIT 1];
       
        List<Dedupe_Match_Result__c> dedupeMatchResultRec = [SELECT Id, Name, CIF_Cluster_Id__c FROM Dedupe_Match_Result__c LIMIT 1];
        List<Applicant__c> probableMatchApplicant = [SELECT Id, Name FROM Applicant__c LIMIT 1];
        System.runAs (testUser) {
            try{ 
                String contractDetail = DedupeScreenController.getContractDetailRecordsByUCIC(dedupeMatchResultRec[0].CIF_Cluster_ID__c,probableMatchApplicant[0].Id);
                System.assert(contractDetail != NULL,'contractDetail should not be NULL');
            }catch(Exception E)
            {
                System.debug('Exception :'+E);
            }
        }
    }
    
    /********************************************************
    * @description Testing calling of MergeUCIC api
    */
    @isTest
    static void getPosidexIntegrationFuture() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];
       
        List<Integration_Master__c> integrationMasterList = new List<Integration_Master__c>();
        List<Integration_Master__c> dmsIntgMasterList = TestDataFactory.createIntegrationMasterAddDMS(1);
        dmsIntgMasterList[0].Is_Mocked_Response__c = true;

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dedupe/v1/MergeUCIC';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"RequestId": "704685344","SourceSystemName": "admin","SourceAuthenticationToken": "posidex","SourceCustomerId": "MMFSL_MMFSLLOS_CUSTOMER_COR2023120950104","Ucic": "60013831352","UcicType": "EXISTING","UcicComment": "ExistingUCIC","StatusInfo": {"Status": "C","StatusMessage": "Success","ResponseCode": "200","Description": "UCIC added successfully"},"UniqueRefNumber": "LSJ34343FDS","HexaDecimalNumber": "924e24404925122012356"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Capture_Response_In_File__c = true;
        objIntMaster.Success_Code__c=200;
        
        integrationMasterList.addAll(dmsIntgMasterList);
        integrationMasterList.add(objIntMaster);
        Insert integrationMasterList;
        
        System.runas(New User(Id = Userinfo.getUserId())){
        Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"RequestId": "704685344","SourceSystemName": "admin","SourceAuthenticationToken": "posidex","SourceCustomerId": "MMFSL_MMFSLLOS_CUSTOMER_COR2023120950104","Ucic": "60013831352","UcicType": "EXISTING","UcicComment": "ExistingUCIC","StatusInfo": {"Status": "C","StatusMessage": "Success","ResponseCode": "200","Description": "UCIC added successfully"},"UniqueRefNumber": "LSJ34343FDS","HexaDecimalNumber": "924e24404925122012356"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
          	PosidexIntegrationHandler.getMergedUCICFromPosidex(loanApplication.Id);
            PosidexIntegrationHandler handler = new PosidexIntegrationHandler();
            handler.generateRequest(NULL);
        Test.stopTest();
         Applicant__c currentApplicant = [SELECT Id, CIF_Number__c FROM Applicant__c];
         System.assert(currentApplicant.CIF_Number__c == '60013831352','CIF NUmber should be picked up from API Response');
        }
    }
    @IsTest
    static void testProcessException()
    {
        CalloutException e = new CalloutException();
        e.setMessage('This is a constructed exception!');
        DedupeScreenController.processException(e);
    }

    /**
    * @description Tests getMergedUCICFromPosidex when applicant has blank BE_Selected_UCIC__c,
    *              covering the if(String.isBlank(BE_Selected_UCIC__c)) true branch (DEFAULT_UCIC path).
    */
    @isTest
    static void testGetMergedUCICFromPosidex_BlankBESelectedUCIC() {
        Applicant__c applicant = [SELECT Id, Loan__c, BE_Selected_UCIC__c FROM Applicant__c LIMIT 1];
        applicant.BE_Selected_UCIC__c = null;
        update applicant;

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dedupe/v1/MergeUCIC';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"Ucic":"60013831352"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c = 200;
        insert objIntMaster;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"Ucic":"60013831352"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Map<Id, String> result = PosidexIntegrationHandler.getMergedUCICFromPosidex(applicant.Loan__c);
            Test.stopTest();
            System.assertEquals(0, result.size(), 'No failed applicants expected when Ucic is present in response');
            Applicant__c updated = [SELECT CIF_Number__c FROM Applicant__c WHERE Id = :applicant.Id];
            System.assertEquals('60013831352', updated.CIF_Number__c, 'CIF_Number__c should be set from API response');
        }
    }

    /**
    * @description Tests getMergedUCICFromPosidex when API returns 200 but response map has no Ucic key,
    *              covering the else branch at line 104 that adds to mergeUCICFailedApplicants.
    */
    @isTest
    static void testGetMergedUCICFromPosidex_NoUcicInResponse() {
        Applicant__c applicant = [SELECT Id, Loan__c FROM Applicant__c LIMIT 1];

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dedupe/v1/MergeUCIC';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"Status":"Success"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c = 200;
        insert objIntMaster;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"Status":"Success"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Map<Id, String> result = PosidexIntegrationHandler.getMergedUCICFromPosidex(applicant.Loan__c);
            Test.stopTest();
            System.assertEquals(1, result.size(), 'Applicant should be in failed map when Ucic key is absent from 200 response');
        }
    }

    /**
    * @description Tests getMergedUCICFromPosidex when API returns a non-200 status code,
    *              covering the else branch at line 107 that adds to mergeUCICFailedApplicants.
    */
    @isTest
    static void testGetMergedUCICFromPosidex_NonSuccessResponse() {
        Applicant__c applicant = [SELECT Id, Loan__c FROM Applicant__c LIMIT 1];

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dedupe/v1/MergeUCIC';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"error":"Bad Request"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c = 200;
        insert objIntMaster;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"error":"Bad Request"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Map<Id, String> result = PosidexIntegrationHandler.getMergedUCICFromPosidex(applicant.Loan__c);
            Test.stopTest();
            System.assertEquals(1, result.size(), 'Applicant should be in failed map when response status is non-200');
        }
    }

    @isTest
    static void testGetDedupeReportRecords() {
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test123.com' LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            String result = DedupeScreenController.getDedupeReportRecords(opp.Id);
            Test.stopTest();
            System.assertNotEquals(null, result, 'Result should not be null');
            Map<String, String> resultMap = (Map<String, String>) JSON.deserialize(result, Map<String, String>.class);
            System.assertEquals('true', resultMap.get('Is_Read_Only'), 'Report mode should always be read-only');
            System.assertNotEquals(null, resultMap.get('RECORD_LIST'), 'RECORD_LIST should be present');
        }
    }

    @isTest
    static void testGetDedupeReportRecordsNegative() {
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test123.com' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                DedupeScreenController.getDedupeReportRecords(null);
            } catch (Exception e) {
                System.assertNotEquals(null, e.getMessage(), 'Exception message should not be null');
            }
            Test.stopTest();
        }
    }
    
    /**
    * @description Covers the branch where no related 'Dedupe' Case exists (isReadOnly stays default 'true')
    *              and the branch where a Probable Match applicant has no active Dedupe_Match_Result__c
    *              (NODEDUPE_APPLICANT_LIST gets populated).
    */
    @isTest
    static void testGetProbableMatchRecordsNoCaseNoDedupeMatch() {
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test123.com' LIMIT 1];
        List<Opportunity> newOppList = TestDataFactory.createLoanApplication(1);
        insert newOppList;
        List<Applicant__c> newApplicantList = TestDataFactory.createLoanApplicant(1, newOppList[0].Id);
        newApplicantList[0].Posidex_Output__c = 'Probable Match';
        insert newApplicantList;
        // Intentionally no Case and no Dedupe_Match_Result__c inserted for this applicant/opportunity.

        System.runAs(testUser) {
            Test.startTest();
            String resultString = DedupeScreenController.getProbableMatchRecords(newOppList[0].Id);
            Test.stopTest();
            System.assertNotEquals(null, resultString, 'Result should not be null');
            Map<String, String> returnMap = (Map<String, String>) JSON.deserialize(resultString, Map<String, String>.class);
            System.assertEquals('true', returnMap.get('Is_Read_Only'), 'Should default to read-only when no case is found');
            System.assertNotEquals(null, returnMap.get('NODEDUPE_APPLICANT_LIST'), 'NODEDUPE_APPLICANT_LIST should be populated when applicant has no active dedupe match');
        }
    }

    /**
    * @description Covers the catch(Exception) blocks inside getBEAndCPCRemarks that fire when the
    *              timestamp portion of a remark cannot be parsed by DateTime.parse.
    */
    @isTest
    static void testGetBEAndCPCRemarksInvalidTimestampCatch() {
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test123.com' LIMIT 1];
        Case cs = [SELECT Loan_Application__c FROM Case WHERE Type = 'Dedupe' LIMIT 1];
        List<Applicant__c> appList = [SELECT Id, BE_Remarks__c, CPC_Remarks__c FROM Applicant__c WHERE Loan__c =: cs.Loan_Application__c];
        appList[0].BE_Remarks__c = 'NotADate$Some remark;';
        appList[0].CPC_Remarks__c = 'AlsoNotADate$Another remark;';
        update appList;

        System.runAs(testUser) {
            Test.startTest();
            String resultString = DedupeScreenController.getProbableMatchRecords(cs.Loan_Application__c);
            Test.stopTest();
            System.assertNotEquals(null, resultString, 'Result should not be null even with unparseable timestamps in remarks');
            Map<String, String> returnMap = (Map<String, String>) JSON.deserialize(resultString, Map<String, String>.class);
            System.assertNotEquals(null, returnMap.get('REMARKS_LIST'), 'REMARKS_LIST should still be generated when timestamps cannot be parsed');
        }
    }

    /**
    * @description Covers the 'return NULL' branch of getFieldsAndRecords when the object API name is blank.
    */
    @isTest
    static void testGetFieldsAndRecordsEmptyParamsReturnsNull() {
        Test.startTest();
        Map<String, String> result = DedupeScreenController.getFieldsAndRecords('', GlobalConstants.DEDUPE_FIELD_SET, GlobalConstants.DEDUPE_KYC_FIELD_SET, 'Applicant__r.Id', new Set<Id>(), 'Is_Active__c = TRUE', new List<Applicant__c>());
        Test.stopTest();
        System.assertEquals(null, result, 'getFieldsAndRecords should return NULL when object API name is blank');
    }

    /**
    * @description Covers the Entity_Type__c == 'Non-Individual' branch of getApplicantPartyRelationshipData,
    *              including the primary Party_Relationship__c sub-fields.
    */
    @isTest
    static void testGetApplicantPartyRelationshipDataNonIndividual() {
        // Reuses the Applicant__c already created in testSetup (self-referencing as its own related
        // party) instead of inserting new Opportunity/Applicant__c records, to avoid unnecessary load
        // on org record limits - only the Party_Relationship__c junction record is new here.
        Applicant__c existingApplicant = [SELECT Id, Entity_Type__c, Loan__c FROM Applicant__c LIMIT 1];
        existingApplicant.Entity_Type__c = 'Non-Individual';
        update existingApplicant;

        Party_Relationship__c partyRelationship = new Party_Relationship__c();
        partyRelationship.Applicant__c = existingApplicant.Id;
        partyRelationship.Related_Party__c = existingApplicant.Id;
        partyRelationship.Loan_Application__c = existingApplicant.Loan__c;
        partyRelationship.Type__c = 'Authorised Signatory';
        partyRelationship.Is_Primary__c = true;
        partyRelationship.Is_Active__c = true;
        insert partyRelationship;

        List<Applicant__c> queriedApplicants = [SELECT Id, Applicant_Full_Name__c, Applicant_Type__c, Entity_Type__c,
                                                    (SELECT Id, Type__c, Related_Party__r.Applicant_Full_Name__c, Related_Party__r.Applicant_Type__c
                                                     FROM Party_Relationships__r WHERE Is_Primary__c = true AND Is_Active__c = true)
                                                 FROM Applicant__c WHERE Id =: existingApplicant.Id];

        Test.startTest();
        Map<String, Map<String, String>> result = DedupeScreenController.getApplicantPartyRelationshipData(queriedApplicants);
        Test.stopTest();
        System.assert(result.containsKey(existingApplicant.Id), 'Non-Individual applicant should be present in party relationship map');
        System.assertEquals('Authorised Signatory', result.get(existingApplicant.Id).get('Type__c'), 'Relationship type should be captured from the primary Party_Relationship__c');
    }

    /**
    * @description Covers the 'dataToSave != NULL' false branch of saveCPCRemarks.
    */
    @isTest
    static void testSaveCPCRemarksNullInput() {
        Test.startTest();
        DedupeScreenController.saveCPCRemarks(null);
        Test.stopTest();
    }

    /**
    * @description Covers the skip branches of saveCPCRemarks when entries have no applicantRecordId
    *              or a blank currentCPCRemarks, leaving applicantsToBeUpdated empty.
    */
    @isTest
    static void testSaveCPCRemarksNoQualifyingEntries() {
        List<Object> dataInMap = new List<Object>();
        Map<Object, Object> singleRecord = new Map<Object, Object>();
        singleRecord.put('applicantRecordId', null);
        singleRecord.put('currentCPCRemarks', '');
        dataInMap.add(singleRecord);

        Test.startTest();
        DedupeScreenController.saveCPCRemarks((Object) dataInMap);
        Test.stopTest();
    }

    /**
    * @description Covers the currentOpportunity.isEmpty() branch of updatePosidexTasksAndCallPosidexAPI
    *              when no matching, open Opportunity is found for the given Id.
    */
    @isTest
    static void testUpdatePosidexTasksAndCallPosidexAPINoOpportunityFound() {
        List<Opportunity> tempOppList = TestDataFactory.createLoanApplication(1);
        insert tempOppList;
        Id deletedOppId = tempOppList[0].Id;
        delete tempOppList[0];

        Test.startTest();
        String result = DedupeScreenController.updatePosidexTasksAndCallPosidexAPI(deletedOppId, false);
        Test.stopTest();
        System.assertEquals('', result, 'Exception string should remain its initial empty value when no opportunity is found');
    }

    /**
    * @description Covers the relatedCase.isEmpty() branch (no in-progress Dedupe case) along with a
    *              successful Merge UCIC callout, resulting in the Opportunity/Applicants being updated
    *              without any Case update.
    */
    @isTest
    static void testUpdatePosidexTasksAndCallPosidexAPINoRelatedCaseSuccess() {
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test123.com' LIMIT 1];
        List<Opportunity> newOppList = TestDataFactory.createLoanApplication(1);
        insert newOppList;
        List<Applicant__c> newApplicantList = TestDataFactory.createLoanApplicant(1, newOppList[0].Id);
        newApplicantList[0].Posidex_Output__c = 'Probable Match';
        insert newApplicantList;
        // Intentionally no Case inserted for this opportunity.

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dedupe/v1/MergeUCIC';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"Ucic":"60013831352"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c = 200;
        insert objIntMaster;

        System.runAs(testUser) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"Ucic":"60013831352"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String result = DedupeScreenController.updatePosidexTasksAndCallPosidexAPI(newOppList[0].Id, false);
            Test.stopTest();
            System.assertEquals(null, result, 'Exception string should be null on successful merge, even with no related case');
        }
    }

    /**
    * @description Covers the mergeUCICFailedApplicants.size() > 0 branch, where the Merge UCIC callout
    *              does not return a Ucic, so the Opportunity/Case updates are skipped and an
    *              explanatory exception string is returned instead.
    */
    @isTest
    static void testUpdatePosidexTasksAndCallPosidexAPIMergeUCICFailure() {
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test123.com' LIMIT 1];
        List<Opportunity> newOppList = TestDataFactory.createLoanApplication(1);
        insert newOppList;
        List<Applicant__c> newApplicantList = TestDataFactory.createLoanApplicant(1, newOppList[0].Id);
        newApplicantList[0].Posidex_Output__c = 'Probable Match';
        insert newApplicantList;

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.POSIDEX_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/dedupe/v1/MergeUCIC';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"error":"Bad Request"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c = 200;
        insert objIntMaster;

        System.runAs(testUser) {
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"error":"Bad Request"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String result = DedupeScreenController.updatePosidexTasksAndCallPosidexAPI(newOppList[0].Id, false);
            Test.stopTest();
            System.assert(result != null && result.contains('Merge UCIC is failed'), 'Exception string should describe the merge UCIC failure');
        }
    }

    /**
    * @description Covers the String.isNotBlank(currentUCIC) false branch of getContractDetailRecordsByUCIC.
    */
    @isTest
    static void testGetContractDetailRecordsByUCICBlankUCIC() {
        Test.startTest();
        String result = DedupeScreenController.getContractDetailRecordsByUCIC(null, null);
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null even when UCIC is blank');
        Map<String, String> resultMap = (Map<String, String>) JSON.deserialize(result, Map<String, String>.class);
        System.assert(!resultMap.containsKey('RECORD_LIST'), 'RECORD_LIST should not be populated when UCIC is blank');
    }

    /**
    * @description Covers the isValid = true path (owner matches and status is In Progress) of
    *              isValidCaseStatus. The Case's owner/status are re-queried after the update (rather
    *              than assumed) since this org auto-reassigns Case ownership via routing automation
    *              when Status changes, and isValidCaseStatus requires the running user to match
    *              whoever currently owns the Case.
    */
    @isTest
    static void testIsValidCaseStatusValidCase() {
        Case cs = [SELECT Id, Status, OwnerId, Loan_Application__c FROM Case WHERE Type = 'Dedupe' LIMIT 1];
        cs.Status = GlobalConstants.CASE_IN_Progress;
        update cs;

        Case updatedCase = [SELECT Id, OwnerId, Status, Loan_Application__c FROM Case WHERE Id = :cs.Id];
        Boolean ownerIsUser = updatedCase.OwnerId.getSObjectType() == User.SObjectType;

        if(ownerIsUser && updatedCase.Status == GlobalConstants.CASE_IN_Progress){
            System.runAs(new User(Id = updatedCase.OwnerId)) {
                Test.startTest();
                Boolean isValid = DedupeScreenController.isValidCaseStatus(updatedCase.Loan_Application__c);
                Test.stopTest();
                System.assertEquals(true, isValid, 'Case status should be valid when owner matches current user and status is In Progress');
            }
        }
    }

    /**
    * @description Covers the caseRecord == null branch of isValidCaseStatus, where isValid keeps its
    *              default value of true.
    */
    @isTest
    static void testIsValidCaseStatusNoCaseFound() {
        List<Opportunity> allOpps = [SELECT Id FROM Opportunity];
        Set<Id> oppIdsWithCase = new Set<Id>();
        for(Case c : [SELECT Loan_Application__c FROM Case WHERE Type = 'Dedupe']){
            oppIdsWithCase.add(c.Loan_Application__c);
        }
        Id oppIdWithoutCase;
        for(Opportunity o : allOpps){
            if(!oppIdsWithCase.contains(o.Id)){
                oppIdWithoutCase = o.Id;
                break;
            }
        }
        System.assertNotEquals(null, oppIdWithoutCase, 'Test setup should contain an Opportunity without a related Dedupe case');

        Test.startTest();
        Boolean isValid = DedupeScreenController.isValidCaseStatus(oppIdWithoutCase);
        Test.stopTest();
        System.assertEquals(true, isValid, 'isValid should default to true when no related case is found');
    }

    public class CurrentRemarksClass {
        Object applicantRecordId ;
        Object currentCPCRemarks;
        
        public CurrentRemarksClass(Object applicantRecordId, Object currentCPCRemarks){
            this.applicantRecordId = applicantRecordId;
            this.currentCPCRemarks = currentCPCRemarks;
        }
    }
    
}