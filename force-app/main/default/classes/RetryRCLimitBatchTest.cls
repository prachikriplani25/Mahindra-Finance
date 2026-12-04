/**
* @description       : This is a test class for RetryRCLimitBatch
* @author            : Krishna Chandra
* @group             : 
* @last modified on  : 20-06-2024
* @last modified by  : Krishna Chandra
**/
@isTest
public class RetryRCLimitBatchTest {
    /**
    * @description Creating test data in the method
    * @author Krishna Chandra | 20-06-2024 
    **/
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('FOS_Integration_User_Additional_Permission',testUser.Id));
        insert permissionList;
        System.runAs(testUser){
            List<Branch__c> branchList = TestDataFactory.createBranch(1);
            insert branchList;
            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
            Opportunity opp = loanApplication[0];
            opp.Branch__c = branchList[0].Id;
            opp.Tenure__c =1;
            opp.Requested_Loan_Amount__c = 2000000;
            opp.Sector__c ='BFE';
            opp.RC_Limit_Status__c ='Not Available';
            Insert opp;
        }
    }
    //Method to test the RetryRCBatch
    @isTest
    static void retryRCLimitBatchTest(){
        User uRec =[Select Id,Name From User Where Email ='test@test.com' and lastName ='user' LIMIT 1];
        System.runAs(uRec){
            Test.startTest();
            RetryRCLimitBatch ba= new RetryRCLimitBatch();
            Id jobid= Database.executeBatch(ba);
            Test.stopTest();
        }
    }
    //Test Method for ScheduleMethod
    @isTest
    static void testScheduleMethod(){
        RetryRCLimitBatch myClass = new RetryRCLimitBatch ();   
        String expr = '0 0 23 * * ?';      
        Id jobId ;  
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser){
            Test.startTest();
            jobId = system.schedule('Test Sched', expr, myClass);
            Test.stopTest();
            CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, 
                              NextFireTime
                              FROM CronTrigger WHERE id = :jobId];
            Assert.areEqual(expr, 
                            ct.CronExpression,'Cron Expression is same');
        }
    }
    
}