/**
** @author        Krishna Chandra Talluri
** @date          05/06/2026
** @description   Test class for PLPreDOAdditionalValidations.
**                Covers key paths:
**                  - All validations pass (disabled flags, no checklist issue)
**                  - Created Date validation failure
**                  - FCU Risk Alert validation failure
**                  - DMS Identifier validation failure
**                  - Exception handling
**                  - Multiple inputs processed
*/
@isTest
public class PLPreDOAdditionalValidationsTest {

    @testSetup
    static void setup() {
        TestDataFactory.assignPermission();
        setValidationRuleBypass(true);

        List<Opportunity> opps = TestDataFactory.createLoanApplication(1);
        opps[0].StageName = 'Pre-DO';
        opps[0].Sub_Stage__c = 'CPC Verification';
        insert opps;
    }

    private static Id getTestOppId() {
        return [SELECT Id FROM Opportunity LIMIT 1].Id;
    }

    private static PLPreDOAdditionalValidations.InputVariables makeInput(Id oppId) {
        PLPreDOAdditionalValidations.InputVariables inp =
            new PLPreDOAdditionalValidations.InputVariables();
        inp.opportunityId = oppId;
        return inp;
    }

    private static List<PLPreDOAdditionalValidations.OutputVariables> runFor(Id oppId) {
        return PLPreDOAdditionalValidations.runValidations(
            new List<PLPreDOAdditionalValidations.InputVariables>{ makeInput(oppId) }
        );
    }

    private static void setValidationRuleBypass(Boolean shouldBypass) {
        Bypass_Validation_Rules__c bypass = Bypass_Validation_Rules__c.getInstance();
        bypass.Loan_Application_Validation_Rules__c = shouldBypass;
        bypass.FCU_Loan_Application_Validation_Rules__c = shouldBypass;
        upsert bypass;
    }

    private static void setDisableFlags(Boolean disableGroupExposure, Boolean disableCreatedDate, Boolean disableRiskAlert) {
        Disable_Additional_Validations__c dis = Disable_Additional_Validations__c.getInstance();
        dis.Disable_Group_Exposure_API_Validation__c = disableGroupExposure;
        dis.Disable_Created_Date_Validation__c = disableCreatedDate;
        dis.Disable_RCU_Risk_Alert__c = disableRiskAlert;
        // Repayment First EMI Date and Rate Mismatch validations are also gated by disable flags
        // (see PLPreDOAdditionalValidations lines 63 and 78) but testSetup creates no
        // Repayment_Detail__c/BRE_Output__c records, so those two validations always fail unless
        // disabled here. None of the tests using this helper exercise those two validations.
        dis.Disable_Repayment_Details_Validation__c = true;
        dis.Disable_Rate_Mismatch_Validation__c = true;
        upsert dis;
    }

    @isTest
    static void testAllValidationsPass() {
        Id oppId = getTestOppId();
        setDisableFlags(true, true, true);

        Test.startTest();
        List<PLPreDOAdditionalValidations.OutputVariables> results = runFor(oppId);
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Expected one result');
        System.assertEquals(true, results[0].isValidationPassed, 'Should pass when all toggled validations are disabled');
        System.assertEquals('No Send Back', results[0].failureRemarks, 'Remarks should be no send back');
        System.assertEquals(null, results[0].sendBackValues, 'Send back should be null on pass');
    }

    @isTest
    static void testCreatedDateValidationFails() {
        Id oppId = getTestOppId();
        setDisableFlags(true, false, true); // Created Date enabled
        setValidationRuleBypass(true);

        Opportunity opp = [
            SELECT Id, Loan_Sanction_Date__c, DateTimeCreated__c
            FROM Opportunity
            WHERE Id = :oppId
            LIMIT 1
        ];
        opp.Loan_Sanction_Date__c = Date.today();
        opp.DateTimeCreated__c = DateTime.newInstance(Date.today().addDays(-90), Time.newInstance(0, 0, 0, 0));
        update opp;

        Test.startTest();
        List<PLPreDOAdditionalValidations.OutputVariables> results = runFor(oppId);
        Test.stopTest();

        System.assertEquals(false, results[0].isValidationPassed, 'Should fail when Created Date validation fails');
        System.assertNotEquals(null, results[0].failureRemarks, 'Failure remarks should be populated');
    }

    @isTest
    static void testRiskAlertValidationFails() {
        Id oppId = getTestOppId();
        setDisableFlags(true, true, false); // Risk Alert enabled
        setValidationRuleBypass(true);

        Opportunity opp = [
            SELECT Id, FCU_Sampled_Status__c, FCU_Status__c
            FROM Opportunity
            WHERE Id = :oppId
            LIMIT 1
        ];
        opp.FCU_Sampled_Status__c = 'Risk Alert';
        opp.FCU_Status__c = GlobalConstants.FCU_STATUS_REJECTED;
        update opp;

        Test.startTest();
        List<PLPreDOAdditionalValidations.OutputVariables> results = runFor(oppId);
        Test.stopTest();

        System.assertEquals(false, results[0].isValidationPassed, 'Should fail when FCU is Risk Alert and rejected');
        System.assert(
            results[0].sendBackValues != null && results[0].sendBackValues.contains('RISK_ALERT'),
            'Send back should contain RISK_ALERT'
        );
    }

    @isTest
    static void testDmsIdentifierValidationFails() {
        Id oppId = getTestOppId();
        setDisableFlags(true, true, true); // keep other validations disabled

        Applicant__c applicant = TestDataFactory.createLoanApplicant(1, oppId)[0];
        insert applicant;

        Document_Master__c docMaster = TestDataFactory.createDocumentMasters(1)[0];
        insert docMaster;

        Document_Checklist__c checklist = new Document_Checklist__c(
            Applicant__c = applicant.Id,
            Loan__c = oppId,
            Active__c = true,
            Document_Name__c = 'Test Document',
            Remarks__c = 'DMS should exist',
            Document_Master__c = docMaster.Id,
            DMS_Identifier__c = null
        );
        insert checklist;

        Test.startTest();
        List<PLPreDOAdditionalValidations.OutputVariables> results = runFor(oppId);
        Test.stopTest();

        System.assertEquals(false, results[0].isValidationPassed, 'Should fail when active checklist has null DMS identifier');
        System.assert(
            results[0].sendBackValues != null && results[0].sendBackValues.contains('DMS_IDENTIFIER_VALIDATION'),
            'Send back should contain DMS identifier validation code'
        );
    }

    @isTest
    static void testExceptionHandled() {
        List<Opportunity> phantom = TestDataFactory.createLoanApplication(1);
        insert phantom;
        Id phantomId = phantom[0].Id;
        delete phantom[0];

        setDisableFlags(true, true, true);

        Test.startTest();
        List<PLPreDOAdditionalValidations.OutputVariables> results = runFor(phantomId);
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one result even on exception');
        System.assertEquals(false, results[0].isValidationPassed, 'Should fail when exception occurs');
        System.assertNotEquals(null, results[0].failureRemarks, 'Failure remarks should carry exception');
        System.assertEquals(null, results[0].sendBackValues, 'Send back should be null on exception');
    }

    @isTest
    static void testMultipleInputsProcessed() {
        Id oppId = getTestOppId();
        setDisableFlags(true, true, true);

        Test.startTest();
        List<PLPreDOAdditionalValidations.OutputVariables> results =
            PLPreDOAdditionalValidations.runValidations(
                new List<PLPreDOAdditionalValidations.InputVariables>{
                    makeInput(oppId),
                    makeInput(oppId)
                }
            );
        Test.stopTest();

        System.assertEquals(2, results.size(), 'Should return two results for two inputs');
        System.assertEquals(true, results[0].isValidationPassed, 'First input should pass');
        System.assertEquals(true, results[1].isValidationPassed, 'Second input should pass');
    }

    /**
    * @description Covers the two validations no other test in this class exercises as failing:
    * - Repayment First EMI Date (AdditionalValidationService.isValidRepaymentSchedule returns
    *   false when First_EMI_Date__c <= today). First_EMI_Date__c is a roll-up summary
    *   (MIN(Repayment_Schedule__c.Date__c) where Is_Active__c = true, via the master-detail
    *   Repayment_Schedule__c.Repayment_Detail__c relationship) so it can't be set directly - an
    *   active child Repayment_Schedule__c with Date__c <= today is inserted instead.
    * - Rate Mismatch (isValidInterestRate returns false when the Repayment_Detail__c and the
    *   Final BRE_Output__c have different Rate__c values)
    * Both flags are explicitly left enabled (false) here, unlike every other test which disables
    * them via setDisableFlags.
    */
    @isTest
    static void testRepaymentAndRateMismatchValidationsFail() {
        Id oppId = getTestOppId();

        Disable_Additional_Validations__c dis = Disable_Additional_Validations__c.getInstance();
        dis.Disable_Group_Exposure_API_Validation__c = true;
        dis.Disable_Created_Date_Validation__c = true;
        dis.Disable_RCU_Risk_Alert__c = true;
        dis.Disable_Repayment_Details_Validation__c = false;
        dis.Disable_Rate_Mismatch_Validation__c = false;
        upsert dis;

        Repayment_Detail__c rd = TestDataFactory.createRepaymentDetailRecords(1, oppId)[0];
        rd.Rate__c = 10;
        insert rd;

        Repayment_Schedule__c schedule = TestDataFactory.createRepaymentScheduleRecords(1, rd.Id)[0];
        schedule.Date__c = Date.today();
        insert schedule;

        List<BRE_Output__c> breList = TestDataFactory.createBREOutputRecords(1, oppId);
        breList[0].Rate__c = 12;
        breList[0].Final_BRE_Output__c = true;
        insert breList;

        Test.startTest();
        List<PLPreDOAdditionalValidations.OutputVariables> results = runFor(oppId);
        Test.stopTest();

        System.assertEquals(false, results[0].isValidationPassed, 'Should fail when repayment schedule and rate mismatch validations fail');
        System.assertNotEquals(null, results[0].sendBackValues, 'Send back values should be populated');
    }
}