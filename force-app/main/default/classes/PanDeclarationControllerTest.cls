@IsTest
private class PanDeclarationControllerTest {
    /**
     * @description Test class for PanDeclarationController
     * @author Agentforce
     * @since 2025-12-11
     */

    @TestSetup
    static void setupTestData() {
        // Use existing factory methods present in TestDataFactory.cls
        // 1) Create a Loan Application and at least one Applicant linked to it
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        insert oppList;
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, oppList[0].Id);
        insert applicants;
        Applicant__c app = applicants[0];

        // 2) Create current address for that applicant using createLoanApplicantAdd
        // This factory defaults Address_Type__c to 'Current' and populates address lines
        List<Address__c> currAddressList = TestDataFactory.createLoanApplicantAdd(1, app.Id);
        insert currAddressList;

        // 3) Create an applicant with no address for negative scenario
        List<Applicant__c> noAddrApplicants = TestDataFactory.createLoanApplicant(1, oppList[0].Id);
        // Rename to identify in query later
        noAddrApplicants[0].First_Name__c = 'No';
        noAddrApplicants[0].Last_Name__c = 'AddressApplicant';
        insert noAddrApplicants;
    }

    /**
     * @description Test valid applicant ID loading
     * @author Agentforce
     * @since 2025-12-11
     */
    @IsTest
    static void testValidApplicantIdLoadsData() {
        Applicant__c app = [SELECT Id FROM Applicant__c WHERE Id IN (SELECT Applicant__c FROM Address__c) LIMIT 1];

        PageReference pg = Page.PanDeclarationPage;
        pg.getParameters().put('applicantId', app.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        PanDeclarationController ctrl = new PanDeclarationController();
        Test.stopTest();

        System.assertNotEquals(null, ctrl, 'Controller should instantiate');
        System.assertNotEquals(null, ctrl.applicant, 'Applicant should be populated');
        System.assertEquals(app.Id, ctrl.applicant.Id, 'Applicant Id should match');
        System.assertNotEquals(null, ctrl.currentAddress, 'Address must be built');
        System.assert(ctrl.currentAddress.contains('Line 1'), 'Address should contain line 1');
    }

    /**
     * @description Test invalid applicant ID handling
     * @author Agentforce
     * @since 2025-12-11
     */
    @IsTest
    static void testInvalidApplicantIdReturnsEmpty() {
        PageReference pg = Page.PanDeclarationPage;
        pg.getParameters().put('applicantId', 'invalidId');
        Test.setCurrentPage(pg);

        Test.startTest();
        PanDeclarationController ctrl = new PanDeclarationController();
        Test.stopTest();

        System.assertNotEquals(null, ctrl, 'Controller should instantiate');
        System.assertEquals(null, ctrl.applicant.Id, 'Applicant should be empty when Id invalid');
        System.assertEquals('', ctrl.currentAddress, 'Address should be blank when Id invalid');
    }

    /**
     * @description Test applicant with no address
     * @author Agentforce
     * @since 2025-12-11
     */
    @IsTest
    static void testApplicantWithNoAddressReturnsBlankAddress() {
        // Create applicant with no current active address using factory
        Applicant__c app2 = [SELECT Id FROM Applicant__c WHERE First_Name__c = 'No' AND Last_Name__c = 'AddressApplicant' LIMIT 1];

        PageReference pg = Page.PanDeclarationPage;
        pg.getParameters().put('applicantId', app2.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        PanDeclarationController ctrl = new PanDeclarationController();
        Test.stopTest();

        System.assertEquals(app2.Id, ctrl.applicant.Id, 'Applicant should be set');
        System.assertEquals('', ctrl.currentAddress, 'Address should be empty if none found');
    }
}