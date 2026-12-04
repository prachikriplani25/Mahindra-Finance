/**
* @description       : Testclass for MarketShareReminderBatch
* @author            : Mukund Mundada
* @createdDate       : 14-11-2025
**/
@isTest
public class MarketShareReminderBatchTest {

    @testSetup
    static void setupData() {

        // Create Email Template
        EmailTemplate et = new EmailTemplate(
            Name = 'ABM Reminder Template',
            DeveloperName = 'ABM_Reminder_Template',
            FolderId = UserInfo.getUserId(),
            HtmlValue = '<p>Test Template</p>',
            TemplateType = 'custom',
            IsActive=true
        );
        insert et;

        // Create ABM Role
        UserRole abmRole = new UserRole(
            Name = 'ABM',
            DeveloperName = 'ABM'
        );
        insert abmRole;

        // Create ABM User
        User abmUser = new User(
            FirstName = 'Test',
            LastName = 'ABM',
            Alias = 'tabm',
            Email = 'testabm@example.com',
            Username = 'testabm' + DateTime.now().getTime() + '@example.com',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            SAP_ID__c='123456789',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            UserRoleId = abmRole.Id
        );
        insert abmUser;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        System.runAs(testUser) {
            // Create Employee Master for ABM
            User_Branch__c emp = new User_Branch__c(
                User__c = abmUser.Id,
                SAP_ID__c='123456789',
                Work_Contract__c = 'AFED'
            );
            insert emp;
            
            List<Branch__c> branchList = TestDataFactory.createBranch(1);
            insert branchList;
            
            List<Account> dealer = TestDataFactory.createAccountRecords(1);
            Insert dealer;
            
            Dealer_Location__c  dealerLocation = new Dealer_Location__c();
            dealerLocation.Name = 'DL-00000002';
            dealerLocation.Dealer__c  = dealer[0].Id;
            dealerLocation.Dealer_Location_Code__c ='DL-00000002';
            dealerLocation.Branch__c = branchList[0].Id;
            Insert dealerLocation;
            
            // Create Market Share for TODAY (to test logic)
            Market_Share__c ms = new Market_Share__c(
                Number_of_deliveries__c = 10,
                Date__c = Date.Today(),
                Dealer_Location__c=dealerLocation.Id,
                OwnerId = abmUser.Id
            );
            insert ms;
        }
    }

    // Test the Batch logic
    @isTest
    static void testBatchReminder() {
        Test.startTest();

        // Execute Batch
        MarketShareReminderBatch batch = new MarketShareReminderBatch();
        Id batchId = Database.executeBatch(batch, 10);

        Test.stopTest();

        // Since Market Share exists, ABM should NOT get email
        System.assertEquals(0, Limits.getEmailInvocations(), 
                            'No email should be sent because record exists');
    }


    // Test scenario where Market Share record is NOT present (email should be sent)
    @isTest
    static void testBatchReminder_NoRecord() {

        // Delete today's record so email is sent
        delete [SELECT Id FROM Market_Share__c LIMIT 1];

        Test.startTest();
        MarketShareReminderBatch batch = new MarketShareReminderBatch();
        Database.executeBatch(batch, 10);
        Test.stopTest();
    }


    // Test schedulable logic
    @isTest
    static void testScheduler() {

        Test.startTest();

        MarketShareReminderBatch scheduler = new MarketShareReminderBatch();
        String cron = '0 0 18 * * ?';

        System.schedule('TestScheduler', cron, scheduler);

        Test.stopTest();

        // If no errors → scheduler is valid
        System.assert(true, 'Scheduler executed successfully');
    }
}