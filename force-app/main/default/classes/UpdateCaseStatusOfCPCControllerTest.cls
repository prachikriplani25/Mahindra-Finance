/**
** @author        Dattatray Tanpure
** @date          11/12/2023
** @description   Test class
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Dattatray Tanpure     11/12/2023     			      Initial Version
*/
@isTest
public class UpdateCaseStatusOfCPCControllerTest {
    
    @TestSetup
    public static void testSetup()
    {    
        UserRole testRole = new UserRole(Name = 'CPC Executive', DeveloperName = 'CPCExecutive');
        insert testRole;
        User U =TestDataFactory.createTestUser('CPC User','cpc_usertest@dev.com');
        U.UserRoleId = testRole.Id;
        insert U; 
        
        System.runAs(U) {
            List<Opportunity> oppList = TestDataFactory.createLoanApplication(10);
            oppList[0].StageName = 'Post Sanction';
            oppList[0].Sub_Stage__c = 'CPC Verification';
            oppList[0].CPC_Dedupe_Tasks_Status__c = 'Open';
            insert oppList;
            Case cs = New Case();
            cs.Status = 'Assigned';
            cs.Loan_Application__c=  oppList[0].Id;
            cs.Type = 'Dedupe';
            cs.OwnerId = UserInfo.getUserId();
            insert cs;
        }
    }
    @isTest
    static void testUpdateCaseStatus() {
        User testUser= [SELECT id , Profile.Name FROM user WHERE userName = 'cpc_usertest@dev.com'];
        List<Opportunity> opp = [SELECT Id FROM Opportunity WHERE StageName = 'Post Sanction'];
        
        Case cs = [ SELECT Id , Status FROM Case WHERE Loan_Application__c =: opp[0].Id AND Status = 'Assigned' AND Type = 'Dedupe' ];
        cs.OwnerId = testUser.Id; //UserInfo.getUserId();
        update cs;
        System.runAs(testUser) {
            Test.startTest();
            try{
                UpdateCaseStatusOfCPCController.updatePostSanctionAndPreDOCaseStatus(opp[0].Id);
            }catch(Exception E){
                System.debug('exception e'+E);
            }
            Test.stopTest();            
        }
    }
    @IsTest
    static void testUpdateCaseException() {
        User testUser= [SELECT id , Profile.Name FROM user WHERE userName = 'cpc_usertest@dev.com'];
        List<Opportunity> opp = [SELECT Id FROM Opportunity WHERE StageName = 'Post Sanction'];
        delete [Select Id From Case where Loan_Application__c =: opp[0].Id WITH SYSTEM_MODE];
        System.runAs(testUser) {
            try{
                Test.startTest();
                UpdateCaseStatusOfCPCController.updatePostSanctionAndPreDOCaseStatus(opp[0].Id);
                Test.stopTest();
            }catch(Exception ex){
                Assert.areEqual(ex.getMessage(), 'Custom exception for UpdateCaseStatusOfCPCController');
            }
        }
    }
    @isTest
    static void testUpdateCaseStatusDedupe() {
        User testUser= [SELECT id , Profile.Name FROM user WHERE userName = 'cpc_usertest@dev.com'];
        List<Opportunity> opp = [SELECT Id FROM Opportunity WHERE StageName = 'Post Sanction'];
        
       /* Case cs = [ SELECT Id , Status FROM Case WHERE Loan_Application__c =: opp[0].Id AND Status = 'Assigned' AND Type = 'Dedupe' ];
        cs.OwnerId = testUser.Id; //UserInfo.getUserId();
        update cs;
        */
        System.runAs(testUser) {
            Test.startTest();
            try{
                UpdateCaseStatusOfCPCController.updateDedupeCaseStatus(opp[0].Id);
            }catch(Exception E){
                System.debug('exception e'+E);
            }
            Test.stopTest();            
        }
    }
    @IsTest
    static void testUpdateCaseExceptionDedupe() {
        User testUser= [SELECT id , Profile.Name FROM user WHERE userName = 'cpc_usertest@dev.com'];
        List<Opportunity> opp = [SELECT Id FROM Opportunity WHERE StageName = 'Post Sanction'];
        delete [Select Id From Case where Loan_Application__c =: opp[0].Id WITH SYSTEM_MODE];
        System.runAs(testUser) {
            try{
                Test.startTest();
                UpdateCaseStatusOfCPCController.updateDedupeCaseStatus(opp[0].Id);
                Test.stopTest();
            }catch(Exception ex){
                Assert.areEqual(ex.getMessage(), 'Custom exception for UpdateCaseStatusOfCPCController');
            }
        }
    }
}