/**========================================================================================
* @name CPCExecutiveSessionLogoutScheduler
* @description Test class for CPCExecutiveSessionLogoutScheduler
* @date [04/12/2023]
* @author Sachin Badgujar 
===========================================================================================*/
@isTest
public class CPCExecutiveSessionLogoutSchedulerTest {
/*====================================================================================
Method Name: testScheduler
Author Name: Sachin Badgujar 
Description: To test the execution of the schedule class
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
            IsActive = true
        );
        insert testUser;
        
        // Schedule the job
        Test.startTest();
        CPCExecutiveSessionLogoutScheduler scheduler = new CPCExecutiveSessionLogoutScheduler();
        String jobId = System.schedule('CPCExecutiveSessionLogoutTest', '0 0 * * * ?', scheduler);
        Test.stopTest();
        // Assert that the job has been scheduled
        System.assertEquals(1, [SELECT count() FROM CronTrigger WHERE Id = :jobId]);
    }
}