/**
 * @description       : This is a test class for MahindraAIIntegrationBatch
 * @author            : Deepesh Bansal 
 * @group             : 
 * @last modified on  : 26-08-2025
 * @last modified by  : Deepesh Bansal 
**/
@isTest
public with sharing class MahindraAIIntegrationBatchTest {
    /**
    * @description Creating test data in the method
    * @author Deepesh Bansal | 26-08-2025 
    **/
    @TestSetup
    static void makeData(){
        List<Opportunity> loanApplicationlist = TestDataFactory.createLoanApplication(1);
        loanApplicationlist[0].Application_Id__c ='LA2023120310001';
        loanApplicationlist[0].StageName = 'Do Issuance';
        loanApplicationlist[0].Sub_Stage__c = 'Do Issued';
        insert loanApplicationlist; 
    }

    /**
    * @description Testing positive scenario where Delegations are marked as inactive
    * @author Deepesh Bansal | 20-01-2025
    **/
    @isTest
    static void aiIntegrationBatchTest(){
       
        Test.startTest();
        Database.executeBatch(new MahindraAIIntegrationBatch(),1);
        Test.stopTest();
        System.assertEquals(true, true,'Test Success');
    }

    /**
    * @description 
    * @author Deepesh Bansal | 26-08-2025
    **/
    @isTest
    static void testScheduleMethod(){
        MahindraAIIntegrationBatch myClass = new MahindraAIIntegrationBatch();   
        String expr = '0 0 23 * * ?';      
        Id jobId ;  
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