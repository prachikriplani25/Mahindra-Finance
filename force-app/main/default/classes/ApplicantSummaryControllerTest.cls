@IsTest
private class ApplicantSummaryControllerTest {
    @TestSetup
    static void setupData() {
        // Create minimal data required for the controller to work using TestDataFactory helpers.
        // Accounts
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        insert accList;

        // Loan Application / Opportunity records
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        insert oppList;

        // Applicants linked to the first Loan/Application (adjust method name to your factory as needed)
        List<Applicant__c> applicantList = TestDataFactory.createLoanApplicant(2, oppList[0].Id);
        applicantList[0].Is_Active__c = TRUE;
        applicantList[1].Is_Active__c = TRUE;
        insert applicantList;
       /* for (Applicant__c a : applicantList) {
            a.Is_Active__c = true;
        }
        insert applicantList;*/

        // NEW: Create Applicant Financials for each applicant using factory
        // Assumes TestDataFactory.createApplicantFinancials(Integer count, Id applicantId)
        List<SObject> objectList = new list<SObject>();
        for (Applicant__c a : applicantList) {
            List<SObject> finList = TestDataFactory.createApplicantFinancials(1, a.Id);
            if (finList != null && !finList.isEmpty()) {
                objectList.addAll(finList);
            }
        }
		Bureau_Response__c bureauResponse = TestDataFactory.createBureauResponse(applicantList[0].Id);
        insert bureauResponse;
        // NEW: Create Applicant Address for each applicant using factory
        // Assumes TestDataFactory.createLoanApplicantAdd(Integer count, Id applicantId)
        for (Applicant__c a : applicantList) {
            List<SObject> addrList = TestDataFactory.createLoanApplicantAdd(1, a.Id);
            if (addrList != null && !addrList.isEmpty()) {
                objectList.addAll(addrList);
            }
        }

        if(!objectList.isEmpty()){
            insert objectList;
        }
        // Any other prerequisite data (Users, Custom Metadata, etc.) can be set here as needed by your controller logic.
    }

    @IsTest
    static void test_getLoanApplicantsSummary_withOpportunityId() {
        // Arrange
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];

        // Act
        Test.startTest();
        // Expecting a method:
        // @AuraEnabled(cacheable=true)
        // public static List<SomeWrapper> getLoanApplicantsSummary(Id loanApplicationRecordId)
        // If your method takes an Opportunity Id instead, pass that instead of Loan Application Id.
        List<Object> result;
        try {
            result = (List<Object>) ApplicantSummaryController.getLoanApplicantsSummary(opp.Id);
        } catch (Exception e) {
            System.assert(false, 'getLoanApplicantsSummary threw an unexpected exception with Opportunity Id: ' + e.getMessage());
        }
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        // We can’t assert exact shape without wrapper type.
        // Add basic sanity checks if your wrapper has known properties via JSON serialization.
        String jsonOut = JSON.serialize(result);
        System.assert(jsonOut.contains('['), 'Serialized result should be a JSON array');
    }

    @IsTest
    static void test_getLoanApplicantsSummary_withNullId() {
        // Act
        Test.startTest();
        List<Object> result;
        Boolean threw = false;
        try {
            result = (List<Object>) ApplicantSummaryController.getLoanApplicantsSummary(null);
        } catch (Exception e) {
            threw = true;
        }
        Test.stopTest();

        // Assert
        // If your controller handles null by returning empty list, update expectation accordingly.
        // For now, simply assert that it either throws or returns a list.
        System.assert(threw || result != null, 'Method should either throw on null input or return a (possibly empty) list.');
    }

    @IsTest
    static void test_getLoanApplicantsSummary_withLoanApplicationId() {
        // If you have a Loan_Application__c object and the method expects a Loan App Id, uncomment and adapt this test.
        
        Opportunity loanApp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];

        Test.startTest();
        List<Object> result = (List<Object>) ApplicantSummaryController.getLoanApplicantsSummary(loanApp.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for a valid Loan Application Id');
        
        System.assert(true, 'Placeholder - enable when Loan Application object/API is confirmed.');
    }

    /**
    * @description To check for PL loan, the Applicant Summary should not include
    *              'Relation with Primary Applicant', 'Total Net Income', or 'Gross Total Income'.
    */
    @IsTest
    static void testGetLoanApplicantsSummaryPLLoanShouldHidePLFields() {

        // Create a BPL sector loan application
        List<Opportunity> bplOppList = TestDataFactory.createLoanApplication(1);
        bplOppList[0].Sector__c = GlobalConstants.BPL_SECTOR;
        insert bplOppList;

        // Create one active applicant linked to the BPL loan
        List<Applicant__c> bplApplicants = TestDataFactory.createLoanApplicant(1, bplOppList[0].Id);
        bplApplicants[0].Is_Active__c = true;
        insert bplApplicants;

        // Create applicant financials
        List<SObject> finList = TestDataFactory.createApplicantFinancials(1, bplApplicants[0].Id);
        insert finList;

        Test.startTest();
        List<ApplicantSummaryController.ApplicantSummaryWrapper> result =
            ApplicantSummaryController.getLoanApplicantsSummary(bplOppList[0].Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for a BPL loan');
        System.assert(!result.isEmpty(), 'Result should contain at least one applicant entry for a BPL loan');

        // Collect all row labels across all applicant wrappers
        Set<String> allLabels = new Set<String>();
        for (ApplicantSummaryController.ApplicantSummaryWrapper wrapper : result) {
            for (ApplicantSummaryController.RecordsWrapper row : wrapper.rows) {
                allLabels.add(row.label);
            }
        }

        System.assert(
            !allLabels.contains('Relation with Primary Applicant'),
            'PL loans must NOT show Relation with Primary Applicant in Applicant Summary'
        );
        System.assert(
            !allLabels.contains('Total Net Income'),
            'PL loans must NOT show Total Net Income in Applicant Summary'
        );
        System.assert(
            !allLabels.contains('Gross Total Income'),
            'PL loans must NOT show Gross Total Income in Applicant Summary'
        );
    }

    /**
    * @description To check non-PL Loan the Applicant Summary should include
    *              'Relation with Primary Applicant', 'Total Net Income', and 'Gross Total Income'.
    */
    @IsTest
    static void testGetLoanApplicantsSummaryNonPLLoanShouldShowPLFields() {

        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];

        Test.startTest();
        List<ApplicantSummaryController.ApplicantSummaryWrapper> result =
            ApplicantSummaryController.getLoanApplicantsSummary(opp.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for a non-PL loan');
        System.assert(!result.isEmpty(), 'Result should contain at least one applicant entry for a non-PL loan');

        // Collect all row labels across all applicant wrappers
        Set<String> allLabels = new Set<String>();
        for (ApplicantSummaryController.ApplicantSummaryWrapper wrapper : result) {
            for (ApplicantSummaryController.RecordsWrapper row : wrapper.rows) {
                allLabels.add(row.label);
            }
        }

        System.assert(
            allLabels.contains('Relation with Primary Applicant'),
            'Non-PL loans must show Relation with Primary Applicant in Applicant Summary'
        );
        System.assert(
            allLabels.contains('Total Net Income'),
            'Non-PL loans must show Total Net Income in Applicant Summary'
        );
        System.assert(
            allLabels.contains('Gross Total Income'),
            'Non-PL loans must show Gross Total Income in Applicant Summary'
        );
    }
}