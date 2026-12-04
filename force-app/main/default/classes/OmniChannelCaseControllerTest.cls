/**
** @author        Mukund
** @date          06/03/2024
** @description   This class is used to Test Class OmniChannelCaseController
** class : OmniChannelCaseController
**
*/
@isTest
public class OmniChannelCaseControllerTest {
	/********************************************************
	* @description To created test data
	*/
    @testSetup
    public static void testSetup(){
        
        // Create test data
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(2);
        oppList[0].StageName = 'Post Sanction';
        oppList[0].Sub_Stage__c = 'QC Audit';
        oppList[0].Credit_Approver__c = UserInfo.getUserId();
        
        oppList[1].StageName = 'Pre-DO';
        oppList[1].Sub_Stage__c = 'QC Audit';
        oppList[1].Credit_Approver__c = UserInfo.getUserId();
        insert oppList;
        Profile queueProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User queueUser = new User(
            LastName='Test User',
            ProfileId = queueProfile.Id,
            Username = 'queueuser@example.com',
            Email = 'queueuser@example.com',
            Alias = 'user',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            SAP_ID__c ='adfs'
        );
        insert queueUser;
        

        ServicePresenceStatus SPS=new ServicePresenceStatus ();
        SPS.DeveloperName='Available';
        SPS.Language='en_US';
        SPS.MasterLabel='Available';
        //insert SPS;

        UserServicePresence UPS= new UserServicePresence ();
        UPS.OwnerId=queueUser.Id;
        UPS.UserId=queueUser.Id;
        UPS.ServicePresenceStatusId=SPS.Id;
        insert UPS;
		
        System.runAs(new User(Id=UserInfo.getUserId()))
        {
            Group testGroup = new Group(Name='test group', type='Queue');
            insert testGroup;
            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SobjectType = 'Case');
            insert testQueue;
            
            // Create a Case assigned to the Queue
            Case testCase = new Case(
                Subject = 'Test Case 1',
                Status='In Queue'
            );
            if(string.isBlank(testGroup.Id))
                testCase.OwnerId = testGroup.Id;
            testCase.Loan_Application__c=oppList[0].Id;
            insert testCase;
            
            Case testCase2 = new Case(
                Subject = 'Test Case 2',
                Status='In Queue'
            );
            if(string.isBlank(testGroup.Id))
                testCase2.OwnerId = testGroup.Id;
            testCase2.Loan_Application__c=oppList[1].Id;
            insert testCase2;
        }
//      Group testGroup=[select id from Group limit 1];
        
            
    }
    
    /**
	* @description To test the Proceed Post Sanction
	*/
    @isTest
    static void testUpdateQCSkippedFields() {
        // Create a Queue user
        List<Case> testCase=[SELECT Id,Status,OwnerId,Loan_Application__c FROM Case where Subject = 'Test Case 1'];
        List<Case> testCase2=[SELECT Id,Status,OwnerId,Loan_Application__c FROM Case where Subject = 'Test Case 2'];
        Test.startTest();
        // Call the updateQCSkippedFields method
        System.runAs(new User(Id=UserInfo.getUserId()))
        {
            OmniChannelCaseController.updateQCSkippedFields(testCase);
            OmniChannelCaseController.updateQCSkippedFields(testCase2);
        }
        Test.stopTest();

        // Retrieve the updated Case
        Case updatedCase = [SELECT Id,Loan_Application__c, Status FROM Case WHERE Id = :testCase[0].Id];
        System.assertEquals('Skipped', updatedCase.Status, 'Case status should be "Skipped"');

        // Retrieve the related Opportunity
        Opportunity relatedOpportunity = [SELECT Id, QC_Skipped__c, QC_Skipped_Reason__c FROM Opportunity WHERE Id = :updatedCase.Loan_Application__c];
        System.assertEquals(true, relatedOpportunity.QC_Skipped__c, 'Opportunity should be marked as skipped');
        System.assertEquals('Capacity Not Available', relatedOpportunity.QC_Skipped_Reason__c, 'Incorrect skip reason');

        // Additional assertions can be added based on your specific requirements and conditions
    }

	 
}