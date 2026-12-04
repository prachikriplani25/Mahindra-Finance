/**
** @author        Abdul Hussain
** @date          25/05/2026
** @description   Test class for PLUtility
** Modification Log:
** Test class : PLUtilityTest
** --------------------------------------------------------------------------------------------
** Developer                 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            25/05/2026                      Initial Version
**
*/
@isTest
public class PLUtilityTest {

    /**
    * @description  To setup the test data.
    */
    @testSetup
    public static void testSetup() {

        List<Opportunity> bplApp = TestDataFactory.createLoanApplication(1);
        bplApp[0].Sector__c = GlobalConstants.BPL_SECTOR;
        insert bplApp;

        List<Opportunity> bauApp = TestDataFactory.createLoanApplication(1);
        bauApp[0].Sector__c = 'BAU';
        insert bauApp;

        // Create a System Administrator test user and assign the permission sets
        System.runAs(new User(Id = UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator', 'test' + DateTime.now().getTime() + '@plutilitytest.com');
            testUser.IsActive = true;
            insert testUser;

            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Read_Access',  testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', testUser.Id));
            insert permissionList;
        }
    }

    /**
    * @description  To check BPL application Id is identified as a Personal Loan journey.
    */
    @isTest
    static void testBLApplicationIdShouldReturnTrue() {

        User testUser = [SELECT Id FROM User WHERE username LIKE '%@plutilitytest.com' LIMIT 1];
        Opportunity bplApp = [SELECT Id FROM Opportunity WHERE Sector__c = :GlobalConstants.BPL_SECTOR LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PLUtility.isPersonalLoanApplication(bplApp.Id);
            Test.stopTest();

            System.assertEquals(true, result, 'Should return true for a BPL application Id');
        }
    }

    /**
    * @description  To check non-BPL application Id is not considered as a Personal Loan journey.
    */
    @isTest
    static void testNonBplApplicationIdShouldReturnFalse() {

        User testUser = [SELECT Id FROM User WHERE username LIKE '%@plutilitytest.com' LIMIT 1];
        Opportunity bauApp = [SELECT Id FROM Opportunity WHERE Sector__c = 'BAU' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PLUtility.isPersonalLoanApplication(bauApp.Id);
            Test.stopTest();

            System.assertEquals(false, result, 'Should return false for a non-BPL application Id');
        }
    }

    /**
    * @description  To cehck passing a BPL Opportunity record returns true.
    */
    @isTest
    static void bplOpportunityRecordShouldReturnTrue() {

        User testUser = [SELECT Id FROM User WHERE username LIKE '%@plutilitytest.com' LIMIT 1];
        Opportunity bplApp = [SELECT Id, Sector__c FROM Opportunity WHERE Sector__c = :GlobalConstants.BPL_SECTOR LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PLUtility.isPersonalLoanApplication(bplApp);
            Test.stopTest();

            System.assertEquals(true, result, 'Should return true when the Opportunity sector is BPL');
        }
    }

    /**
    * @description  To check a non-BPL Opportunity record returns false.
    */
    @isTest
    static void nonBplOpportunityRecordShouldReturnFalse() {

        User testUser = [SELECT Id FROM User WHERE username LIKE '%@plutilitytest.com' LIMIT 1];
        Opportunity bauApp = [SELECT Id, Sector__c FROM Opportunity WHERE Sector__c = 'BAU' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PLUtility.isPersonalLoanApplication(bauApp);
            Test.stopTest();

            System.assertEquals(false, result, 'Should return false when the Opportunity sector is not BPL');
        }
    }

    /**
    * @description  To check passing null returns false.
    */
    @isTest
    static void nullOpportunityRecordShouldReturnFalse() {

        User testUser = [SELECT Id FROM User WHERE username LIKE '%@plutilitytest.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PLUtility.isPersonalLoanApplication((Opportunity) null);
            Test.stopTest();

            System.assertEquals(false, result, 'Should return false when null is passed');
        }
    }

    /**
    * @description  To verify the AuraEnabled method returns true for a BPL application Id.
    */
    @isTest
    static void auraEnabledBplIdShouldReturnTrue() {

        User testUser = [SELECT Id FROM User WHERE username LIKE '%@plutilitytest.com' LIMIT 1];
        Opportunity bplApp = [SELECT Id FROM Opportunity WHERE Sector__c = :GlobalConstants.BPL_SECTOR LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PLUtility.isPersonalLoanApplication(bplApp.Id);
            Test.stopTest();

            System.assertEquals(true, result, 'AuraEnabled method should return true for a BPL application Id');
        }
    }

    /**
    * @description  To verify the AuraEnabled method returns false for a non-BPL application Id.
    */
    @isTest
    static void auraEnabledNonBplIdShouldReturnFalse() {

        User testUser = [SELECT Id FROM User WHERE username LIKE '%@plutilitytest.com' LIMIT 1];
        Opportunity bauApp = [SELECT Id FROM Opportunity WHERE Sector__c = 'BAU' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Boolean result = PLUtility.isPersonalLoanApplication(bauApp.Id);
            Test.stopTest();

            System.assertEquals(false, result, 'AuraEnabled method should return false for a non-BPL application Id');
        }
    }
}