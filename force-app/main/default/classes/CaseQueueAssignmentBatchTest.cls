/**
* @description       : Test class of CaseQueueAssignmentBatch to update case queue on force logout
* @author            : Snehil Jaiswal
* @group             : 
* @last modified on  : 30-01-2025
* @last modified by  : Snehil Jaiswal
**/
@IsTest
public class CaseQueueAssignmentBatchTest {
    @testSetup
    public static void testDataSetup(){
                List<Opportunity> loanApplicationlist = TestDataFactory.createLoanApplication(1);
        loanApplicationlist[0].Application_Id__c ='LA2023120310001';
        insert loanApplicationlist; 
        Opportunity loanApplication = loanApplicationlist[0];
        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup.Activity_Type__c = 'SPDC Checker Activity';
        braLogicalGroup.Branch__c = loanApplication.Branch__c;
        braLogicalGroup.Is_Active__c = true;
        braLogicalGroup.Sector__c = loanApplication.Sector__c;
        braLogicalGroup.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = 'All';
        braLogicalGroup1.Is_Active__c = true;
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = loanApplication.Sector__c;
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup);
        branchLogicalGroupList.add(braLogicalGroup1);
        
        Insert branchLogicalGroupList;
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
		   TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Case newCase1 = new Case();
            newCase1.Subject =loanApplication.Application_Id__c+' - TVR';
            newCase1.Status ='In Queue';
            newCase1.Loan_Application__c = loanApplication.Id;
            newCase1.Type ='TVR';
            newCase1.Run_Assignment_Logic__c = true;
            newCase1.RecordTypeId =caseRecordTypeId;
            
            caseRecordList.add(newCase1);
            
            Insert caseRecordList;
        }
    }
    /*====================================================================================
    Method Name: testProcessErrors
    Author Name: Snehil Jaiswal
    Description: To test the ProcessErrors of the main class
    ========================================================================================  */
    @isTest
    static void testProcessErrors() {
        // Create test opportunities
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = '';
        List<Database.SaveResult> srList = Database.insert(oppList, false);
        System.runAs (new User(id= UserInfo.getUserId())) {
            Test.startTest();
            List<String> forceLogoutCaseStatus = new List<String>{'Assigned'};
            List<User> cpcExecutives = new List<User>();
            CaseQueueAssignmentBatch batchInstance  = new CaseQueueAssignmentBatch(forceLogoutCaseStatus,cpcExecutives);
            batchInstance.processErrors(srList , oppList);
            Test.stopTest();
        }
        // Query for the opportunity with an empty StageName
        List<Opportunity> errorOpportunityList = [SELECT Id, StageName FROM Opportunity WHERE Id = :oppList[0].Id];
        
        // Check if there are no records in the result list
        System.assertEquals(0, errorOpportunityList.size(), 'Expected failure record not found');
        
    }
    @IsTest
    public static void testBatch(){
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
            IsActive = true,
            SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)))
        );
        insert testUser;
        Opportunity loanApplication = [SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
		List<Case> caseList = [Select OwnerId, Status, Id From Case WHERE Loan_Application__c =: loanApplication.Id WITH SYSTEM_MODE];  
            List<Case> newCaseList = new List<Case>();
            for(Case caseRec : caseList){
                caseRec.Status = 'Assigned';
                caseRec.OwnerId = testUser.Id;
            }
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
           update as System caseList; 
            // Schedule the job
            Test.startTest();
            List<String> forceLogoutCaseStatus = App_Constants__mdt.getInstance('Force_Logout_Case_Status').Value__c.split(',');
            List<User> cpcExecutives = [SELECT Id FROM User WHERE UserRole.Name =: GlobalConstants.CPC_EXECUTIVE_ROLE AND IsActive = true WITH SYSTEM_MODE];
            	Database.executeBatch(new CaseQueueAssignmentBatch(forceLogoutCaseStatus, cpcExecutives));
            Test.stopTest();
            List<Case> updatedCase = [Select OwnerId, Subject,Status, Id, Owner.Name From Case WHERE Loan_Application__c =: loanApplication.Id WITH System_Mode];
            // Assert that the job has been scheduled
            //System.assertEquals(updatedCase[0].Status, 'In Queue');
            
        }

    }
	
	@IsTest
    public static void testSchedulableExecute(){
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Test.startTest();
            List<String> forceLogoutCaseStatus = App_Constants__mdt.getInstance('Force_Logout_Case_Status').Value__c.split(',');
            List<User> cpcExecutives = [SELECT Id FROM User WHERE UserRole.Name =: GlobalConstants.CPC_EXECUTIVE_ROLE AND IsActive = true WITH SYSTEM_MODE];
            
            CaseQueueAssignmentBatch batch = new CaseQueueAssignmentBatch(forceLogoutCaseStatus, cpcExecutives);
            SchedulableContext ctx = null;
            batch.execute(ctx);
            Test.stopTest();
        }
    }
}