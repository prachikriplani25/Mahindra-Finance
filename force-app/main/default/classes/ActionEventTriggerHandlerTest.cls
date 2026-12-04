/**
** @author        Abdul
** @date          29/11/2023
** @description   This is a test class for ActionEventTriggerHandler
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain           29/11/2023     UDBTEY-4570     Initial Version
**
*/
@isTest
public class ActionEventTriggerHandlerTest {
    private static  String TEST_APPLICATION_ID = 'APP_ACTION_EVENT_TEST_001';

    /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        // Create test data  
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        Opportunity opprt;

        System.runAs(testUser){
            List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            lstAddress[0].Address_Type__c ='Permanent';
            insert lstAddress;
            Applicant__c applicantRec = [SELECT Id, Loan__c FROM Applicant__c WHERE Id = :lstAddress[0].Applicant__c LIMIT 1];
            opprt = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity WHERE Id = :applicantRec.Loan__c LIMIT 1];
            TEST_APPLICATION_ID = opprt.Application_Id__c;
            
        List<Integration_Master__c> combineMasterList = new List<Integration_Master__c>();
        List<Integration_Master__c> intgMaster = TestDataFactory.createIntegrationMasterAddDMS(1);
        intgMaster[0].Is_Mocked_Response__c = false;
        combineMasterList.addAll(intgMaster);
        intgMaster =  TestDataFactory.createIntegrationMaster(1);
        intgMaster[0].Is_Mocked_Response__c = true;
        intgMaster[0].Mock_Response__c = '{"status": "success","content": "Test content","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": ["STP001","STP002","STP003"]}';
        intgMaster[0].Success_Code__c = 200;
        combineMasterList.addAll(intgMaster);
        Insert combineMasterList;  
		
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Agreement';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
            Document_Checklist__c objDocChecklist = new Document_Checklist__c();
            objDocChecklist.Document_Name__c = 'Loan Agreement';
            objDocChecklist.Remarks__c = 'DMS';
            objDocChecklist.Document_Master__c = objDocMaster.Id;
            objDocChecklist.Loan__c = opprt.Id;
            objDocChecklist.Document_Generation_Status__c = 'Initiated';
            objDocChecklist.Content_Type__c = 'application/pdf';
            docChecklistrecords.add(objDocChecklist);
            Insert docChecklistrecords;
        }
        
        Case caseRec =new Case();
        caseRec.Loan_Application__c =opprt.Id;
        caseRec.Subject = opprt.Application_Id__c+' - TVR';
        caseRec.Status ='In Queue';
        caseRec.Type ='TVR';
        caseRec.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        Insert caseRec;
        
    }
    
         /********************************************************
    * Method Name: testGenerateDocumentAction
    * Author Name: Abdul Hussain
    * @description To test GenerateDocumentQueueable Action
    */
    @isTest
    static void testGenerateDocumentAction(){
        Opportunity application = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%' LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        mockResponse.isSuccess = true;
        
        System.runAs(testUser){
        Test.startTest();    
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
       
        List<Action_Event__e> actionEvents = new List<Action_Event__e>();
        actionEvents.add(new Action_Event__e(Action__c= GlobalConstants.ACTION_GENERATE_DOCUMENTS,
                                                            Application_Id__c =application.Id));
                        // Call method to publish events
        List<Database.SaveResult> results = EventBus.publish(actionEvents);

        Test.getEventBus().deliver();
            
        Test.stopTest();
        Document_Checklist__c docChecklist = [SELECT Id,Document_Generation_Status__c From Document_Checklist__c Where Loan__c=:application.Id LIMIT 1];
        Assert.areEqual('Completed',docChecklist.Document_Generation_Status__c,'Stage should be updated');

        }    
    }
    
    
    /**
    * @description
    * This method is used to test GetCaseReminderTimeActionEvent
    **/
    @isTest
    static void testGetCaseReminderTimeActionEvent() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity opp = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%' LIMIT 1];
            Case caseRecord =[Select Id from Case where Loan_Application__c =:opp.Id limit 1];
            Test.startTest();
            List<Action_Event__e> actionEvents = new List<Action_Event__e>();
            actionEvents.add(new Action_Event__e(Action__c= GlobalConstants.CASE_REMINDER_TIME_UPDATE_ACTION, 
                                                             Case_Id__c=caseRecord.Id,
                                                            Application_Id__c =opp.Id));
                        // Call method to publish events
             List<Database.SaveResult> results = EventBus.publish(actionEvents);
            Test.stopTest();
            caseRecord =[Select Id,Next_Unhold_Reminder_Time__c from Case where Loan_Application__c =:opp.Id limit 1];
            Assert.isTrue(caseRecord.Next_Unhold_Reminder_Time__c!=null,'timer should not be blank');
        }
        
    }
    
    /**
    * @description
    * This method is used to test GetCaseReminderTimeActionEvent Negative
    **/
    @isTest
    static void testGetCaseReminderTimeActionEventNegative() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity opp = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%' LIMIT 1];
            Test.startTest();
            List<Action_Event__e> actionEvents = new List<Action_Event__e>();
            actionEvents.add(new Action_Event__e(Action__c= GlobalConstants.CASE_REMINDER_TIME_UPDATE_ACTION, 
                                                            Application_Id__c =opp.Id));
                        // Call method to publish events
             List<Database.SaveResult> results = EventBus.publish(actionEvents);
            Test.stopTest();
            Case caseRecord =[Select Id,Next_Unhold_Reminder_Time__c from Case where Loan_Application__c =:opp.Id limit 1];
            Assert.isTrue(caseRecord.Next_Unhold_Reminder_Time__c == null,'timer should be blank');
        }
        
    }
    /**
    * @description
    * This method is used to test testCaseStatusUpdateChange funtionality
    **/
    @isTest
    static void testCaseStatusUpdateChange() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Test.startTest();
            Opportunity opp = [SELECT Id, Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%' LIMIT 1];
            Case caseRecord =[Select Id from Case where Loan_Application__c =:opp.Id limit 1];
            
            List<Action_Event__e> actionEvents = new List<Action_Event__e>();
            actionEvents.add(new Action_Event__e(Action__c=GlobalConstants.ACTION_UPDATE_CASE_STATUS, 
                                                 Application_Id__c =opp.Id,Case_Id__c =caseRecord.Id,OwnerId__c  =testUser.Id));
            // Call method to publish events
            List<Database.SaveResult> results = EventBus.publish(actionEvents);
            Test.stopTest();
            Case caseRec =[Select Id,Status from Case where Loan_Application__c =:opp.Id limit 1];
            Assert.isTrue(caseRec.Status ==GlobalConstants.ASSIGNED);
        }
    }
   
}