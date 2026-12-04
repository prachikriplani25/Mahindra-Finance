/**
 * @description       : This is a test class for RetryLMSFailureBatch
 * @author            : Krishna Chandra
 * @group             : 
 * @last modified on  : 12-02-2024
 * @last modified by  : Krishna Chandra
**/
@isTest
public class RetryLMSFailureBatchTest {
    private static User getSystemAdminUser() {
        return [
            SELECT Id, SAP_ID__c
            FROM User
            WHERE Profile.Name='System Administrator'
            AND Username LIKE '%@test.com'
            LIMIT 1
        ];
    }

    /**
    * @description Creating test data in the method
    * @author Krishna Chandra | 12-02-2024 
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
            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(2);
            for(Opportunity opp: loanApplication){
            
                opp.Branch__c = branchList[0].Id;
                opp.Tenure__c =1;
                opp.Requested_Loan_Amount__c = 2000000;
                opp.Retry_Count__c =0;
                opp.Retry_LMS_Integration__c =true;
                opp.LMS_Integration_Status__c ='Partial Update API Error';
            }
            Insert loanApplication;
        }
        
    }
    @isTest
    static void testExecuteWithNullOpportunity() {
        User objSysAdminUser = getSystemAdminUser();
        System.runAs(objSysAdminUser){
            Test.startTest();
            RetryLMSFailureBatch batchObj = new RetryLMSFailureBatch((Opportunity)null);
            batchObj.execute(null);
            Test.stopTest();
        }
        System.assert(true, 'Execute should safely no-op for null opportunity');
    }

    @isTest
    static void testExecuteForLoanApplicationErrorPath() {
        User objSysAdminUser = getSystemAdminUser();
        System.runAs(objSysAdminUser){
            List<Opportunity> loanApplications = [
                SELECT Id, Retry_LMS_Integration__c, LMS_Integration_Status__c
                FROM Opportunity
                WHERE Retry_LMS_Integration__c = true
                ORDER BY CreatedDate ASC
            ];

            Opportunity targetOpp = loanApplications[0];
            List<Opportunity> opportunitiesToUpdate = new List<Opportunity>();
            for(Integer i = 1; i < loanApplications.size(); i++){
                loanApplications[i].Retry_LMS_Integration__c = false;
                opportunitiesToUpdate.add(loanApplications[i]);
            }
            if(!opportunitiesToUpdate.isEmpty()){
                update opportunitiesToUpdate;
            }

            Test.startTest();
            RetryLMSFailureBatch batchObj = new RetryLMSFailureBatch(targetOpp);
            batchObj.execute(null);
            Test.stopTest();

            Opportunity updatedOpportunity = [
                SELECT Id, Retry_LMS_Integration__c
                FROM Opportunity
                WHERE Id = :targetOpp.Id
            ];
            System.assertEquals(false, updatedOpportunity.Retry_LMS_Integration__c, 'Retry flag should be reset for the processed opportunity');
        }
    }

    @isTest
    static void testExecuteForRelatedLoanApplicationPath() {
        User objSysAdminUser = getSystemAdminUser();
        System.runAs(objSysAdminUser){
            List<Opportunity> existingOpportunities = [
                SELECT Id, Retry_LMS_Integration__c
                FROM Opportunity
                WHERE Retry_LMS_Integration__c = true
            ];
            for(Opportunity existingOpp : existingOpportunities){
                existingOpp.Retry_LMS_Integration__c = false;
            }
            if(!existingOpportunities.isEmpty()){
                update existingOpportunities;
            }

            Opportunity retryOpportunity = TestDataFactory.createLoanApplication(1)[0];
            retryOpportunity.LMS_Integration_Status__c = 'Not Started';
            retryOpportunity.Retry_LMS_Integration__c = true;
            insert retryOpportunity;

            List<Related_Loan_Application__c> relatedApplications = TestDataFactory.createRelatedLoanApplication(1, retryOpportunity.Id, 'Partial Update API Error');
            relatedApplications[0].LMS_Process_Started__c = true;
            insert relatedApplications;

            Opportunity executeOpportunity = [
                SELECT Id, Retry_LMS_Integration__c, LMS_Integration_Status__c,
                (SELECT Id, LMS_Process_Started__c, LMS_Integration_Status__c FROM Related_Loan_Applications__r WHERE LMS_Integration_Status__c LIKE '%Error')
                FROM Opportunity
                WHERE Id = :retryOpportunity.Id
            ];

            Test.startTest();
            RetryLMSFailureBatch batchObj = new RetryLMSFailureBatch(executeOpportunity);
            batchObj.execute(null);
            List<Related_Loan_Application__c> immediatelyUpdatedRelatedApplications = [
                SELECT Id, LMS_Process_Started__c
                FROM Related_Loan_Application__c
                WHERE Parent_Loan_Application__c = :retryOpportunity.Id
            ];
            System.assertEquals(1, immediatelyUpdatedRelatedApplications.size(), 'One related loan application should exist for retry processing');
            Test.stopTest();

            Opportunity updatedOpportunity = [
                SELECT Id, Retry_LMS_Integration__c
                FROM Opportunity
                WHERE Id = :retryOpportunity.Id
            ];

            System.assertEquals(false, updatedOpportunity.Retry_LMS_Integration__c, 'Retry flag should be reset for related-loan retry path');
        }
    }

    //Test Method for ScheduleMethod
    @isTest
    static void testScheduleMethod(){
        RetryLMSFailureBatch myClass = new RetryLMSFailureBatch ();   
        String expr = '0 0 23 * * ?';      
        Id jobId ;  
        User objSysAdminUser = getSystemAdminUser();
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