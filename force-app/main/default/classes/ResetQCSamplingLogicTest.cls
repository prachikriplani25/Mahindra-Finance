/**========================================================================================
* @name ResetQCSamplingLogicTest
* @description Test class for ResetQCSamplingLogicTest
* @date [25/03/2024]
* @author Kavithanbabu
===========================================================================================*/
@isTest
public class ResetQCSamplingLogicTest {
/*====================================================================================
Method Name: testBatchExecution
===========================================================================================*/  
    @isTest
    static void testBatchExecution() {
        // Test data setup
        
        // Create a list to hold TVR_Sampling_Logic__c records
        List<TVR_Sampling_Logic__c> TVRList = new List<TVR_Sampling_Logic__c>();
        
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
        record.Default_Values__c = '5,10';
        
        // Add the record to the list
        TVRList.add(record);
        
        // Create a new TVR_Sampling_Logic__c record
        TVR_Sampling_Logic__c record1 = new TVR_Sampling_Logic__c();
        
        // Populate the fields of the record
        record1.Name = 'QC_ALL';
        record1.Sampling_Type__c = 'QC_ALL';
        record1.Current_Counter__c = 5;
        record1.Default_Values__c = '1';
        
        // Add the record to the list
        TVRList.add(record1);
        
        // Insert the list of records
        insert TVRList;

        // Start the batch job
        Test.startTest();
        ResetQCSamplingLogic batch = new ResetQCSamplingLogic(); 
		database.executebatch(batch);
        Test.stopTest();
        
        TVR_Sampling_Logic__c updatedLogics = [SELECT Id, Cut_Off_Counter__c FROM TVR_Sampling_Logic__c WHERE CreatedDate = TODAY LIMIT 1];
        System.assertNotEquals(NULL, updatedLogics.Cut_Off_Counter__c, 'Cut_Off_Counter__c should not be null.');
    }
    
    /*====================================================================================
    Method Name: testScheduler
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
        ResetQCSamplingLogic scheduler = new ResetQCSamplingLogic();
        String jobId = System.schedule('ResetQCSamplingLogic', '0 0 * * * ?', scheduler);
        Test.stopTest();
        // Assert that the job has been scheduled
        System.assertEquals(1, [SELECT count() FROM CronTrigger WHERE Id = :jobId], 'ResetQCSamplingLogic job is available.');
    }
}