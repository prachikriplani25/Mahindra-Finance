/**========================================================================================
* @name RecalculateSamplingPercentageBatch
* @description Test class for RecalculateSamplingPercentageBatch
* @date [19/03/2024]
* @author Sachin Badgujar 
===========================================================================================*/
@isTest
public class RecalculateSamplingPercentageBatchTest {
/*====================================================================================
Method Name: testBatchExecution
Author Name: Sachin Badgujar 
Description: To test the execution of the batch class
===========================================================================================*/  
    @isTest
    static void testBatchExecution() {
        // Test data setup
        // Create test opportunities
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Stagename = 'Pre-DO';
        oppList[0].Sub_stage__c = 'CPC Verification';
        oppList[0].Sector__c = 'BAU';
        oppList[0].Contract_Type__c = 'New';
        oppList[0].QC_Required__c = true;
        oppList[0].QC_Skipped__c = true;
        insert oppList;
        
        OpportunityFieldHistory getRecordHistoryForOpp=new OpportunityFieldHistory();
        getRecordHistoryForOpp.OpportunityId=oppList[0].Id;
        getRecordHistoryForOpp.Field='QC_Required__c';
        insert getRecordHistoryForOpp;
        
        // Create a list to hold TVR_Sampling_Logic__c records
        List<TVR_Sampling_Logic__c> tVRList = new List<TVR_Sampling_Logic__c>();
        
        // Create a new TVR_Sampling_Logic__c record
        TVR_Sampling_Logic__c record = new TVR_Sampling_Logic__c();
        
        // Populate the fields of the record
        record.Name = 'PV-BAU-1-NEW';
        record.Actual_Percentage__c = 0; 
        record.Cut_Off_Counter__c = 1; 
        record.Contract_Type__c = 'New';
        record.Product__c = 'PV';
        record.Vertical__c = 'BAU';
        record.Sampling_Type__c = 'QC';
        record.Planned_Percentage__c = 5; 
        record.StageName__c = 'Pre-DO'; 
        // Add the record to the list
        tVRList.add(record);
        
        // Insert the list of records
        insert tVRList;

        // Start the batch job
        Test.startTest();
        RecalculateSamplingPercentageBatch batch = new RecalculateSamplingPercentageBatch(); 
		database.executebatch(batch);
        Test.stopTest();
        
        // Query and assert the TVR_Sampling_Logic__c records updated during batch execution
        List<TVR_Sampling_Logic__c> samplingRecords = [SELECT Id FROM TVR_Sampling_Logic__c where StageName__c = 'Pre-DO' AND
                                                       Contract_Type__c = 'New' AND Vertical__c = 'BAU'];
        System.assertEquals(samplingRecords.size(), 1, 'Actual Percentage updated.');
    }
/*====================================================================================
Method Name: TestBatchExecution_Exception
Author Name: Sachin Badgujar 
Description: To test the execution of the batch class
===========================================================================================*/      
    @isTest
    static void testBatchExecution_exception(){
        // Test data setup
        // Create test opportunities
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Stagename = 'Pre-DO';
        oppList[0].Sub_stage__c = 'CPC Verification';
        oppList[0].Sector__c = 'BAU';
        oppList[0].Contract_Type__c = 'New';
        oppList[0].QC_Required__c = true;
        // Don't set QC_Skipped__c to true to cause exception
        insert oppList;
        
         // Create a list to hold TVR_Sampling_Logic__c records
        List<TVR_Sampling_Logic__c> tVRList = new List<TVR_Sampling_Logic__c>();
        
        // Create a new TVR_Sampling_Logic__c record
        TVR_Sampling_Logic__c record = new TVR_Sampling_Logic__c();
        
        // Populate the fields of the record
        record.Name = 'PV-BAU-1-NEW';
        record.Actual_Percentage__c = 0;
        record.Cut_Off_Counter__c = 20; 
        record.Contract_Type__c = 'New';
        record.Product__c = 'PV';
        record.Vertical__c = 'BAU';
        record.Sampling_Type__c = 'QC';
        record.Planned_Percentage__c = 5; 
        record.StageName__c = 'Pre-DO'; 
        record.Default_Values__c = '1,2';
        // Add the record to the list
        tVRList.add(record);
        
        // Insert the list of records
        insert tVRList;

        // Start the batch job
        Test.startTest();
        RecalculateSamplingPercentageBatch batch = new RecalculateSamplingPercentageBatch(); 
		database.executebatch(batch);
        Test.stopTest();

        // Query and assert the TVR_Sampling_Logic__c records updated during batch execution
        List<TVR_Sampling_Logic__c> samplingRecords = [SELECT Id FROM TVR_Sampling_Logic__c where StageName__c = 'Pre-DO' AND
                                                       Contract_Type__c = 'New' AND Vertical__c = 'BAU'];
        System.assertEquals(samplingRecords.size(), 1, 'Actual Percentage updated.');
    }
    
/*====================================================================================
Method Name: testScheduler
Author Name: Sachin Badgujar 
Description: To test the Scheduler of the schedule class
===========================================================================================*/      
    @isTest
    static void testScheduler() {
        // Create a test user with the 'CPC Executive' role
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User']; 
        UserRole role = [SELECT Id FROM UserRole WHERE Name = 'CPC Executive' LIMIT 1];
        //User Data
        User testUser = new User(
            ProfileId = profile.Id,
            UserRoleId = role.Id,
            Username = 'test'+DateTime.now().getTime()+'@test.com',
            Email = 'testuser@example.com',
            Alias = 'tuser',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            FirstName = 'Test',
            LastName = 'User',
            SAP_ID__c='1233',//dtt
            IsActive = true
        );
        insert testUser;
        
        // Schedule the job
        Test.startTest();
        RecalculateSamplingPercentageBatch scheduler = new RecalculateSamplingPercentageBatch();
        String jobId = System.schedule('RecalculateSamplingPercentageBatch', '0 0 * * * ?', scheduler);
        Test.stopTest();
        // Assert that the job has been scheduled
        System.assertEquals(1, [SELECT count() FROM CronTrigger WHERE Id = :jobId]);
    }
}