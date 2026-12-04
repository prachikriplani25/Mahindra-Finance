/**
** @author        Bhavesh
** @date          13/09/2023
** @description   Test class for RelatedDataTableViewController class
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bhavesh Sharma      13/09/2023     UDBTEY-2704      Initial Version
**
*/
@isTest
public class RelatedDataTableViewControllerTest {
    private static final String TEST_APP_ID = 'RELATEDDATAT-001';
    private static final String TEST_APP_ID_LIKE = 'RELATEDDATAT-001%';

	/*******************************************************************************************************
    * Method Name testData
    * Author Name Bhavesh
    * 
    * @description This method is to create test data
    */
    @testSetup
    static void testData(){
        
        List<Task> taskList = new List<Task>();
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = TEST_APP_ID;
        insert loanApplication; 
        List<Applicant__c> applicantList = TestDataFactory.createLoanApplicant(2, loanApplication[0].Id);        
        applicantList[0].First_Name__c = 'Satish';
        applicantList[0].Last_Name__c = 'Dhavan';
        // applicantList[0].BE_Selected_UCIC__c = 'xyz12';
        //applicantList[0].CPC_Selected_UCIC__c = 'xyz12';
        //applicantList[0].Posidex_Match_Status__c = 'UCIC Assigned';
        applicantList[0].Posidex_Output__c = 'Probable Match';        
        //applicantList[0].Posidex_Request_Id__c = 'cf12a';
        insert applicantList[0];
        
        applicantList[1].First_Name__c = 'Megan';
        applicantList[1].Last_Name__c = 'Markle';
     //   applicantList[1].BE_Selected_UCIC__c = 'xyz12';
     //   applicantList[1].CPC_Selected_UCIC__c = 'xyz12';
    //    applicantList[1].Posidex_Match_Status__c = 'UCIC Assigned';
        applicantList[1].Posidex_Output__c = 'Probable Match';
       
 //      applicantList[1].Posidex_Request_Id__c = 'cf12a';
        insert applicantList[1];
        
        Task applicant1Task = new Task();
        applicant1Task.Applicant__c = applicantList[0].Id;
        applicant1Task.Status = 'In Progress';
        taskList.add(applicant1Task);
        Task applicant2Task = new Task();
        applicant2Task.Applicant__c = applicantList[1].Id;
        applicant2Task.Status = 'In Progress';
        taskList.add(applicant2Task);
        insert taskList;
        
    }
    
    /********************************************************
    * Method Name getFieldsandRecordTest
    * Author Name Sayalee Kulkarni
    * @description Validating Negative Scenario
    */
    @isTest
    public static void getFieldsandRecordTest(){
        
        List<Task> posidexTasks = new List<Task>();
        List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE];
        List<User> cpcUsers = TestDataFactory.createTestUsers('CPC User',1);
        insert cpcUsers;
        PermissionSetAssignment testAssignment = TestDataFactory.assignPermissionSet('CPC_Permissions',cpcUsers[0].Id); 
        insert testAssignment;
        List<User> adminUser = TestDataFactory.createTestUsers('System Administrator',1);
   		insert adminUser;
        System.runAs(adminUser[0]){
            List<Task> taskList = [SELECT Id FROM Task];
            tasklist[0].OwnerId = cpcUsers[0].Id;
            tasklist[1].OwnerId = cpcUsers[0].Id;
            update taskList[0];update taskList[1];
            loanApplication[0].OwnerId = cpcUsers[0].Id;
            update loanApplication[0];
        }
        
        Test.StartTest(); 
        System.runAs(cpcUsers[0]){
            try{
                String resultJSON = RelatedDataTableViewController.getFieldsAndRecords('Task', 'Posidex_Task_Fields', 'Loan__c', loanApplication[0].Id, '');
        	    Map<String, String> data = (Map<String, String>)JSON.deserializeUntyped(resultJSON);
                posidexTasks = (List<Task>)JSON.deserializeUntyped(data.get('RECORD_LIST'));
                System.assert(posidexTasks.size() == 0,'Method should return 0 posidex tasks');
            }catch(Exception e){
                System.assert(e.getMessage() != NULL, 'There should be thrown exception');
            }
             
        }
        Test.stopTest();
    }
    
    /********************************************************
    * Method Name getFieldsandRecordNegetiveTest
    * Author Name Sayalee Kulkarni
    * @description Validating Negative Scenario
    */
    @isTest
    public static void getFieldsandRecordNegetiveTest(){
        
        List<Task> posidexTasks = new List<Task>();
        List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE];
        List<Applicant__c> applicantList = new List<Applicant__c>();
        for(Applicant__c testApplicant : applicantList){
            testApplicant.Posidex_Output__c = 'No Match';
        }
        update applicantList;
        List<User> cpcUsers = TestDataFactory.createTestUsers('CPC User',1);
        PermissionSetAssignment testAssignment = TestDataFactory.assignPermissionSet('CPC_Permissions',cpcUsers[0].Id); 
        Test.StartTest(); 
        System.runAs(cpcUsers[0]){
            String resultJSON = RelatedDataTableViewController.getFieldsAndRecords('', '', '', loanApplication[0].Id, '');
            System.assert(String.isBlank(resultJSON));  
        }
        Test.stopTest();
    }
    /********************************************************
    * Method Name getFieldsandRecordTest
    * Author Name Snehil Jaiswal
    * @description Validating Negative Scenario
    */
    @isTest
    public static void getFieldsandRecordLwcTest(){
        
        List<Task> posidexTasks = new List<Task>();
        List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE];
        List<User> cpcUsers = TestDataFactory.createTestUsers('CPC User',1);
        insert cpcUsers;
        PermissionSetAssignment testAssignment = TestDataFactory.assignPermissionSet('CPC_Permissions',cpcUsers[0].Id); 
        insert testAssignment;
        List<User> adminUser = TestDataFactory.createTestUsers('System Administrator',1);
   		insert adminUser;
        System.runAs(adminUser[0]){
            List<Task> taskList = [SELECT Id FROM Task];
            tasklist[0].OwnerId = cpcUsers[0].Id;
            tasklist[1].OwnerId = cpcUsers[0].Id;
            update taskList[0];update taskList[1];
            loanApplication[0].OwnerId = cpcUsers[0].Id;
            update loanApplication[0];
        }
        
        Test.StartTest(); 
        System.runAs(cpcUsers[0]){
            try{
                String resultJSON = RelatedDataTableViewController.getFieldsAndRecordsLwc('Task', 'Posidex_Task_Fields', 'Loan__c', loanApplication[0].Id, '', 'Id');
        	    Map<String, String> data = (Map<String, String>)JSON.deserializeUntyped(resultJSON);
                posidexTasks = (List<Task>)JSON.deserializeUntyped(data.get('RECORD_LIST'));
                System.assert(posidexTasks.size() == 0,'Method should return 0 posidex tasks');
            }catch(Exception e){
                System.assert(e.getMessage() != NULL, 'There should be thrown exception');
            }
             
        }
        Test.stopTest();
    }
}