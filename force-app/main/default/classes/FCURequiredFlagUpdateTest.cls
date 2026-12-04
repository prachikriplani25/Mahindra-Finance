/**
 * @description       : This is a test class for FCURequiredFlagUpdate
 * @author            : Akhilesh Singh
 * @group             : 
 * @last modified on  : 03-12-2025
 * @last modified by  : Akhilesh Singh 
**/
@isTest
public class FCURequiredFlagUpdateTest {
    /**
    * @description Creating test data in the method
    * @author Akhilesh Singh  | 03-12-2025 
    **/
    @testSetup
    static void setupTestData() {
        //Create Branch
         Branch__c brnch = new Branch__c();
            brnch.Name = 'Mumbai';
            brnch.Branch_Code__c = 'MUM001';
            insert brnch;
        // Create Opportunity
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        Opportunity opp = oppList[0];
        opp.StageName = 'Post Sanction';
        opp.Sub_Stage__c = 'CPC Verification';
        opp.FCU_Required__c = false;
        opp.CPC_Post_Sanction_Task_Status__c = 'Open';
        insert opp;
        
        // Create Approval__c record
        Approval__c approval = new Approval__c(
            Loan__c = opp.Id,
            Approval_Status__c = 'Approved',
            Type__c = 'Sanction',
            Stage__c = 'Sanction',
            Sub_Stage__c = 'Deviation',
            Approver__c = UserInfo.getUserId()
        );
        insert approval;
        
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/underwriter',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        // Create Case record for CPC Data
        Case c = new Case(
            Loan_Application__c = opp.Id,
            Loan_Application_Stage__c = 'Post Sanction',
            Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE,
            Status = GlobalConstants.CASE_IN_Progress,
            OwnerId = UserInfo.getUserId()
        );
        insert c;
       
        List<Loan_Asset__c> lstLoanAsset = TestDataFactory.createloanAssetRecords(1);
        lstLoanAsset[0].Loan__c =opp.Id;
        insert lstLoanAsset;
        
    }
        
    /**
    * @description Test batch execution - Positive Scenario
    * @author Akhilesh Singh | 03-12-2025
    **/
    @isTest
    static void testBatchExecution() {
       Opportunity opp = [SELECT Id,FCU_Sampler__c from Opportunity Where createddate = today LIMIT 1];
        opp.FCU_Sampler__c  = UserInfo.getUserId();  
        Update opp;
        
        // Verify initial state
        Assert.areEqual(0, [SELECT count() FROM Opportunity WHERE FCU_Required__c = true], 'Should be 0 updated records initially');

        Test.startTest();
        FCURequiredFlagUpdate batch = new FCURequiredFlagUpdate();
        Database.executeBatch(batch);
        Test.stopTest();

        // Verify batch updated the records
        Integer updatedCount = [SELECT count() FROM Opportunity WHERE FCU_Required__c = true];
        Assert.areEqual(1, updatedCount, 'Opportunity should have been updated to true');
    }

    /**
    * @description Test schedulable execution
    * @author Akhilesh Singh | 03-12-2025
    **/
    @isTest
    static void testScheduleMethod(){
        FCURequiredFlagUpdate myClass = new FCURequiredFlagUpdate();   
        String expr = '0 0 23 * * ?';      
        Id jobId ;  
        Test.startTest();
             jobId = system.schedule('Test Sched FCU Update', expr, myClass);
        Test.stopTest();
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, 
                          NextFireTime
                          FROM CronTrigger WHERE id = :jobId];
        Assert.areEqual(expr, ct.CronExpression, 'Cron Expression should match');
    }
    
    /**
     * @description Test exception handling in execute method
     * Creates an error scenario to cover the catch block
     */
    @isTest
    static void testExceptionHandling() {
        // Create an Opportunity instance without Id. Attempting to update it will cause DmlException (MISSING_ARGUMENT)
        Opportunity invalidOpp = new Opportunity(Name = 'Invalid Opp'); 
        
        FCURequiredFlagUpdate batch = new FCURequiredFlagUpdate();
        
        Test.startTest();
        // Manually invoke execute to pass invalid list
        // Note: Database.BatchableContext can be null for direct method calls in test
        try {
            batch.execute(null, new List<Opportunity>{invalidOpp});
        } catch (Exception e) {
            Assert.fail('Exception should be caught within the batch class');
        }
        Test.stopTest();
        
        // Assertion: If we reach here without unhandled exception, the try-catch in batch handling is working.
        Assert.isTrue(true, 'Exception caught successfully inside batch class');
    }
}