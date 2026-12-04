/**
* @testclass FetchTaskforPostSanctionNotesScreenTest
* @description The test class to test FetchTaskDataforPostSanctionNotesScreen
* @date [05/10/2023]
* @author Pragya Awasthi 
*/
@isTest
public class FetchTaskforPostSanctionNotesScreenTest {
/*******************************************************************************************************
    * Method Name testData
    * Author Name Pragya Awasthi
    * @description This method is to create test data
*/
    @testSetup
    static void testData(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        insert loanApplication; 
        Id recTypeID = Schema.SObjectType.Task.getRecordTypeInfosByName().get('Notes').getRecordTypeId();
        List<Task> tasks = new List<Task>();
        Task ts = new Task();
        ts.Loan__c = loanApplication[0].Id;
        ts.WhatId = loanApplication[0].Id;
        ts.RecordTypeId = recTypeID;
        ts.Description = 'Test';
        ts.Status = 'Open';
        tasks.add(ts);
        insert tasks;  
        System.runAs (new User(id= UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            insert permissionList;
        }
    }
/********************************************************
    * Method Name testGetTasks
    * Author Name Pragya Awasthi
    * @description Positive Scenario of getting task
*/
    @isTest
    public static void testGetTasks(){
        List<Opportunity> oppList = [SELECT Id FROM Opportunity Where createddate = today];
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        System.runas(u){
            Test.startTest();
            List<Task> tskList = FetchTaskDataforPostSanctionNotesScreen.getTasks(oppList[0].Id);
            System.assertEquals(!tskList.isEmpty(), true, 'List is not empty');
            Test.stopTest();
        }
    }
/********************************************************
    * Method Name testGetTasksException
    * Author Name Pragya Awasthi
    * @description Cover exception for getTask
*/
    // @isTest
    // public static void testGetTasksException(){
    //     List<Opportunity> oppList = [SELECT Id FROM Opportunity];
    //     List<User> cpcUsers = TestDataFactory.createTestUsers('CPC User',1);
    //     insert cpcUsers;
    //     System.runas(cpcUsers[0]){
    //         Test.startTest();
    //         List<Task> taskList = FetchTaskDataforPostSanctionNotesScreen.getTasks(oppList[0].Id);
    //         System.debug('## task list ' + taskList);
    //         //System.assert(taskList == null, 'Returned task list should be null');
    //         Test.stopTest();
    //     }
    // }
/********************************************************
    * Method Name testUpdateTasks
    * Author Name Pragya Awasthi
    * @description Positive Scenario of updating task
*/
    @isTest
    public static void testUpdateTasks(){
        List<Opportunity> oppList = [SELECT Id FROM Opportunity Where createddate = today];
        List<Task> tskList = [SELECT Id, Status, Description, Loan__c FROM Task WHERE RecordType.Name = 'Notes' AND Loan__c=: oppList[0].Id];
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        System.runas(u){
            Test.startTest();
            if(!tskList.isEmpty()){
                tskList[0].Status = 'Completed';
                update tskList;
                FetchTaskDataforPostSanctionNotesScreen.updateTask(JSON.serialize(tskList));
                Task updatedTask = [SELECT Id, Status FROM Task WHERE Id = :tskList[0].Id];
                // Check if the status was updated successfully
                System.assertEquals('Completed', updatedTask.Status, 'Task status should be completed');
            }
            Test.stopTest();
        }
    }
/********************************************************
    * Method Name testUpdateTasksException
    * Author Name Pragya Awasthi
    * @description Cover exception for updating task
*/
    @isTest
    public static void testUpdateTasksException(){
        List<Opportunity> oppList = [SELECT Id FROM Opportunity Where createddate = today];
        List<Task> tskList = [SELECT Id, Status, Description, Loan__c FROM Task WHERE RecordType.Name = 'Notes' AND Loan__c=: oppList[0].Id];
        tskList[0].Status = null;
        tskList[0].Subject =null;
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        System.runAs(u){
            Test.startTest();
            if(!tskList.isEmpty()){
                try{
                    FetchTaskDataforPostSanctionNotesScreen.updateTask(JSON.serialize(tskList));
                }
                catch(Exception e){
                    System.debug('eee' + e.getMessage());
                    System.assertEquals(true, e.getMessage().contains('REQUIRED_FIELD_MISSING'),'We removed the status and subject field hence exception');
                }
                List<Log__c> lstLog= [SELECT ID from Log__c Where createddate = today ];
                System.assertEquals(1, lstLog.size(), 'One log inserted due to exception');
            }
            Test.stopTest();
        }
    }
}