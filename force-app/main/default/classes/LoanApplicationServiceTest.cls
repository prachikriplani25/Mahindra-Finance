/**
 * @description Test class for LoanApplicationService. 
 * Covers data setup, opportunity queries, and RCU continuation date checks.
 * @author Neha Nagpure
 */
@IsTest
public class LoanApplicationServiceTest {

    /**
     * @description Sets up common test data including User, Branch, and Opportunity records.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        testUser.timezonesidkey  = UserInfo.getTimeZone().getId();
        testUser.isActive = true;
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        insert permissionList;

        System.runAs (testUser) {
            Branch__c testBranch = new Branch__c();
            testBranch.Name = 'Test Branch';
            testBranch.Branch_State_Code__c = '22';        
            testBranch.Branch_Code__c = 'ABC';
            insert testBranch;
            
            List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
            oppList[0].Branch__c = testBranch.Id;
            insert oppList;
        }
    }

    /**
     * @description Tests the generateOpportunityQuery method to ensure it builds 
     * the query string correctly with required fields.
     */
    @IsTest
    static void testGenerateOpportunityQuery() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];
        System.runAs(sysAdmin) {
            Test.startTest();
            String query = LoanApplicationService.generateOpportunityQuery();
            Test.stopTest();
            
            System.assert(query.contains('Branch__r.Branch_Code__c'), 'Query should contain the Branch Code field.');
        }
    }

    /**
     * @description Tests the getLoanApplication method to ensure it fetches the 
     * Opportunity record properly using the generated query.
     */
    @IsTest
    static void testGetLoanApplication() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];
        System.runAs(sysAdmin) {
            Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
            
            Test.startTest();
            List<Opportunity> results = LoanApplicationService.getLoanApplication(testOpp.Id);
            Test.stopTest();
            
            System.assertEquals(testOpp.Id, results[0].Id, 'Returned Opportunity Id should match the queried Id.');
        }
    }

    /**
     * @description Tests the getOpportunity method to ensure it fetches the 
     * expected record safely.
     */
    @IsTest
    static void testGetOpportunity() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];
        System.runAs(sysAdmin) {
            Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
            
            Test.startTest();
            Opportunity result = LoanApplicationService.getOpportunity(testOpp.Id);
            Test.stopTest();
            
            System.assertEquals(testOpp.Id, result.Id, 'Returned Opportunity Id should match the requested Id.');
        }
    }

    /**
     * @description Tests the checkRcuContinuationEndDate method. Validates 
     * default behavior against an Opportunity in a test context without history.
     */
    @IsTest
    static void testCheckRcuContinuationEndDate() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];
        System.runAs(sysAdmin) {
            Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
            
            Test.startTest();
            List<Boolean> validIdResult = LoanApplicationService.checkRcuContinuationEndDate(new List<Id>{testOpp.Id});
            Test.stopTest();
            
            System.assertEquals(false, validIdResult[0], 'Should return false in a test context where no Field History exists.');
        }
    }

    /**
     * @description Tests the wrapper method used by the LWC for checking 
     * the RCU Continuation end date.
     */
    @IsTest
    static void testCheckRcuContinuationEndDateForLwc() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];
        System.runAs(sysAdmin) {
            Opportunity testOpp = [SELECT Id FROM Opportunity LIMIT 1];
            
            Test.startTest();
            Boolean validIdResult = LoanApplicationService.checkRcuContinuationEndDateForLwc(testOpp.Id);
            Test.stopTest();
            
            System.assertEquals(false, validIdResult, 'Should return false for valid Id in test context.');
        }
    }
}