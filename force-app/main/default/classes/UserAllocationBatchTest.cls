/**
 * @description       : This is a test class for User Allocation Batch
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 16-12-2023
 * @last modified by  : Rohit Goel
**/
@isTest
public with sharing class UserAllocationBatchTest {
    /**
    * @description Creating test data in the method
    * @author Rohit Goel | 06-12-2023 
    **/
    @TestSetup
    static void makeData(){
        Group testGroup = new Group(Name='Test Class Queue', Type='Queue');
        insert testGroup;
        //Creating QUEUE
        System.runAs(new User(Id=UserInfo.getUserId()))
        {
            //Associating queue with group AND to the Case object
            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
        }
        String devName = [select id,developerName from group where type ='Queue' and name ='Test Class Queue' LIMIT 1]?.DeveloperName;
            System.runAs (new User(id= UserInfo.getUserId())) {
                User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
                Insert testUser;
                List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
                permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
                permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
                insert permissionList;
                }
    }
    /**
    * @description Testing positive scenario where user is added in to the queue
    * @author Rohit Goel | 06-12-2023 
    **/
    @isTest
    static void addMemberTest(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        String devName = [select id,developerName from group where type ='Queue' and name ='Test Class Queue' LIMIT 1]?.DeveloperName;
        String queueId = [select id,developerName from group where type ='Queue' and developerName =: devName LIMIT 1]?.Id;
    System.runAs(objSysAdminUser){
            List<User_Allocation_Mapping__c> ua = TestDataFactory.createUserAllocation(1);
            ua[0].Queue_Name__c = devName;
            ua[0].User__c = UserInfo.getUserId();
            ua[0].Start_Date__c = System.today()-1;
            ua[0].End_Date__c = System.today()+4;
        	ua[0].Status__c ='Active';
            insert ua;
        Test.startTest();
        Database.executeBatch(new UserAllocationBatch(),200);
        Test.stopTest();
    }
        Integer member = [SELECT ID from GROUPMEMBER where UserorGroupId =: objSysAdminUser.Id and GroupId =: queueId].size();
        Assert.areEqual(1,member,'One member is added');
    }
    /**
    * @description Testing positive scenario of removing memeber from the queue
    * @author Rohit Goel | 06-12-2023 
    **/
    @isTest
    static void removeMemberTest(){
        List<User_Allocation_Mapping__c> ua = TestDataFactory.createUserAllocation(1);
        String devName = [select id,developerName from group where type ='Queue' and name ='Test Class Queue' LIMIT 1]?.DeveloperName;
        String queueId = [select id,developerName from group where type ='Queue' and developerName =: devName LIMIT 1]?.Id;
            ua[0].Queue_Name__c = devName;
            ua[0].User__c = UserInfo.getUserId();
            ua[0].Start_Date__c = System.today()-3;
            ua[0].End_Date__c = System.today()+4;
            ua[0].Status__c ='In-Active';
            insert ua;
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser){
       Test.startTest();
        Database.executeBatch(new UserAllocationBatch(),200);
       Test.stopTest();
        }
        Integer member = [SELECT ID from GROUPMEMBER where UserorGroupId =: UserInfo.getUserId() and GroupId =: queueId].size();
       Assert.areEqual(0,member,'One member is removed');
    }
    /**
    * @description 
    * @author Rohit Goel | 06-12-2023 
    **/
    @isTest
    static void testScheduleMethod(){
        UserAllocationBatch myClass = new UserAllocationBatch ();   
         String expr = '0 0 23 * * ?';      
         Id jobId ;  
         User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
         System.runAs(objSysAdminUser){
         Test.startTest();
        jobId = system.schedule('Test Sched', expr, myClass);
         Test.stopTest();
         }
         CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, 
         NextFireTime
         FROM CronTrigger WHERE id = :jobId];
         Assert.areEqual(expr, 
         ct.CronExpression,'Cron Expression is same');
    }
}