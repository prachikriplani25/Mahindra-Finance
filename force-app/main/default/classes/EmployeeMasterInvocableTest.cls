/*
** @author        Abdul Hussain
** @date          06/03/2024
** @description   This is a test class for EmployeeMasterInvocable class
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**  Abdul Hussain         06/03/2024         Initial Version
**
*/
@isTest
public class EmployeeMasterInvocableTest {
     
    /**
    * @description test data setup
    **/
    @TestSetup
    static void testSetup(){
        Branch__c testBranch = TestDataFactory.createBranch(1)[0];

        insert testBranch;

        User_Branch__c testUserBranch = new User_Branch__c(Branch__c = testBranch.Id,
                                                SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000))));
        insert testUserBranch;

        TestDataFactory.assignPermission();
    }

    /**
    * @description To test SAP Id update
    **/
    @isTest
    static void testSAPIdUpdate(){

        User_Branch__c testUserBranch = [SELECT Id,SAP_ID__c From User_Branch__c  WHERE CreatedDate = TODAY LIMIT 1];

        System.runas(New User(Id = Userinfo.getUserId())){

            Test.startTest();
            List<User> userList = TestDataFactory.createTestUsers('System Administrator',1);
            userList[0].SAP_ID__c = testUserBranch.SAP_ID__c;
            Insert userList;
            Test.stopTest();
            testUserBranch = [SELECT Id,SAP_ID__c,User__c From User_Branch__c  WHERE CreatedDate = TODAY LIMIT 1];
            Assert.areEqual(userList[0].Id,testUserBranch.User__c,'User should be updated !');
        }
    }
    
    /**
    * @description To test negative scenario
    **/
    @isTest
    static void testNegativeCase(){

        User_Branch__c testUserBranch = [SELECT Id,SAP_ID__c From User_Branch__c  WHERE CreatedDate = TODAY LIMIT 1];

        
        System.runas(New User(Id = Userinfo.getUserId())){

            Test.startTest();
            List<User> userList = TestDataFactory.createTestUsers('System Administrator',1);
            userList[0].SAP_ID__c = testUserBranch.SAP_ID__c;
            Insert userList;
            Delete as system testUserBranch;
            Test.stopTest();
            List<User_Branch__c> userBranchList = [SELECT Id,SAP_ID__c,User__c From User_Branch__c  WHERE CreatedDate = TODAY LIMIT 1];
            Assert.areEqual(userBranchList.size(),0,'List should be null !');
        }
    }
    /**
    * @description To test negative scenario
    **/
    @isTest
    static void testNegativeCase2(){

        User_Branch__c testUserBranch = [SELECT Id,SAP_ID__c From User_Branch__c  WHERE CreatedDate = TODAY LIMIT 1];

        
        System.runas(New User(Id = Userinfo.getUserId())){

            Test.startTest();
             EmployeeMasterInvocable.updateemployeeMaster(null);    
            Test.stopTest();
        }
    }
}