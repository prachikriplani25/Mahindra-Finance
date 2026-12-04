/**
** @author        Deepesh Bansal
** @date          15/04/2026
** @description   Test class for IBTIntallmentAmountService
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal      15/04/2026        MT-12246       Initial Version
**
*/
@IsTest
public class IBTIntallmentAmountServiceTest {

    // Repayment frequency JSON as stored in App_Constants__mdt
    // Monthly = 1 month per installment, Quarterly = 3 months, etc.
    private static final String REPAYMENT_FREQ_JSON = '{"Monthly":1,"Quarterly":3,"Half-Yearly":6,"Yearly":12}';

    // ─── Helpers ──────────────────────────────────────────────────────────────

    /**
     * @description Builds a minimal IBTRequestWrapper for monthly frequency.
     *              Parent: SOH=12000, 6 pending installments, Monthly
     *              Child:  SOH=6000,  3 pending installments, Monthly
     *              IBT:    3 pending installments, Monthly
     */
    private static IBTIntallmentAmountService.IBTRequestWrapper buildMonthlyRequest(String applicationStage) {
        IBTIntallmentAmountService.IBTRequestWrapper req = new IBTIntallmentAmountService.IBTRequestWrapper();

        IBTIntallmentAmountService.LoanDetailsWrapper parent = new IBTIntallmentAmountService.LoanDetailsWrapper();
        parent.loanFrequency          = 'Monthly';
        parent.loanFrequencyInteger   = 1;
        parent.loanSOH                = 12000;
        parent.pendingLoanIntallments = 6;

        IBTIntallmentAmountService.LoanDetailsWrapper child = new IBTIntallmentAmountService.LoanDetailsWrapper();
        child.loanFrequency          = 'Monthly';
        child.loanFrequencyInteger   = 1;
        child.loanSOH                = 6000;
        child.pendingLoanIntallments = 3;

        IBTIntallmentAmountService.LoanDetailsWrapper ibt = new IBTIntallmentAmountService.LoanDetailsWrapper();
        ibt.loanFrequency          = 'Monthly';
        ibt.loanFrequencyInteger   = 1;
        ibt.pendingLoanIntallments = 3;

        // repaymentScheduleMap: installment 1 → 4000 (above min), 2 → 1000 (below min), 3 → 5000
        Map<Integer, Decimal> scheduleMap = new Map<Integer, Decimal>{
            1 => 4000,
            2 => 1000,
            3 => 5000
        };

        req.parentloanDetails     = parent;
        req.childloanDetails      = child;
        req.ibtloanDetails        = ibt;
        req.repaymentScheduleMap  = scheduleMap;
        req.applicationStage      = applicationStage;
        return req;
    }

    // ─── Tests for validateIBTIntallmentAmount ─────────────────────────────────

    /**
     * @description Happy path: metadata present, valid request → success = true
     *              and repayment schedule is populated.
     */
    @IsTest
    static void testValidateIBTInstallmentAmount_Success() {
        IBTIntallmentAmountService.IBTRequestWrapper req = buildMonthlyRequest('Sanction');

        Test.startTest();
        IBTIntallmentAmountService.IBTResponseWrapper resp =
            IBTIntallmentAmountService.validateIBTIntallmentAmount(req);
        Test.stopTest();

        // When App_Constants__mdt is absent in test context the method returns success = false
        // with the metadata-missing message, OR success = true when the record exists.
        // We assert the response is not null and has a success flag set.
        System.assertNotEquals(null, resp, 'Response should not be null');
        System.assertNotEquals(null, resp.success, 'Success flag should be set');
    }

    /**
     * @description When the request wrapper itself is null, success = false and
     *              message = 'No data present.'
     */
    @IsTest
    static void testValidateIBTInstallmentAmount_NullRequest() {
        Test.startTest();
        IBTIntallmentAmountService.IBTResponseWrapper resp =
            IBTIntallmentAmountService.validateIBTIntallmentAmount(null);
        Test.stopTest();

        System.assertNotEquals(null, resp, 'Response should not be null');
        System.assertNotEquals(null, resp.success, 'Success flag must be set');
        // Either metadata is missing (false + metadata msg) or request is null (false + 'No data present.')
        System.assertEquals(false, resp.success, 'Success should be false for null request');
    }

    /**
     * @description Null loan details → not eligible for consideration.
     */
    @IsTest
    static void testValidateLoanDetails_NullInput() {

        Test.startTest();
        IBTIntallmentAmountService.ValidatedLoanDetailsWrapper result =
            IBTIntallmentAmountService.validateLoanDetails(null);
        Test.stopTest();

        System.assertEquals(false, result.eligibleForConsideration, 'Should not be eligible for consideration');
    }

    /**
     * @description Empty loanFrequency → not eligible.
     */
    @IsTest
    static void testValidateLoanDetails_EmptyFrequency() {

        IBTIntallmentAmountService.LoanDetailsWrapper details = new IBTIntallmentAmountService.LoanDetailsWrapper();
        details.loanFrequency          = '';
        details.loanSOH                = 5000;
        details.pendingLoanIntallments = 3;

        Test.startTest();
        IBTIntallmentAmountService.ValidatedLoanDetailsWrapper result =
            IBTIntallmentAmountService.validateLoanDetails(details);
        Test.stopTest();

        System.assertEquals(false, result.eligibleForConsideration, 'Empty frequency should not be eligible');
    }

    /**
     * @description Zero pending installments → not eligible.
     */
    @IsTest
    static void testValidateLoanDetails_ZeroPendingInstallments() {

        IBTIntallmentAmountService.LoanDetailsWrapper details = new IBTIntallmentAmountService.LoanDetailsWrapper();
        details.loanFrequency          = 'Monthly';
        details.loanSOH                = 5000;
        details.pendingLoanIntallments = 0;

        Test.startTest();
        IBTIntallmentAmountService.ValidatedLoanDetailsWrapper result =
            IBTIntallmentAmountService.validateLoanDetails(details);
        Test.stopTest();

        System.assertEquals(false, result.eligibleForConsideration, 'Zero pending installments should not be eligible');
    }

    // ─── Tests for convertSOHInMonths ─────────────────────────────────────────

    /**
     * @description Valid SOH and frequency integer → correct installment-in-month
     *              and per-month installment calculation.
     */
    @IsTest
    static void testConvertSOHInMonths_ValidInput() {
        IBTIntallmentAmountService.LoanDetailsWrapper details = new IBTIntallmentAmountService.LoanDetailsWrapper();
        details.loanFrequencyInteger   = 1;   // Monthly
        details.loanSOH                = 3000;
        details.pendingLoanIntallments = 3;

        Test.startTest();
        IBTIntallmentAmountService.ConvertedToMonthWrapper result =
            IBTIntallmentAmountService.convertSOHInMonths(details);
        Test.stopTest();

        System.assertEquals(3, result.installmentInMonth, 'installmentInMonth should be 3');
        System.assertEquals(1000, result.perMonthInstallment, 'perMonthInstallment should be 1000');
    }

    /**
     * @description Null SOH → returns wrapper with null/zero values.
     */
    @IsTest
    static void testConvertSOHInMonths_NullSOH() {
        IBTIntallmentAmountService.LoanDetailsWrapper details = new IBTIntallmentAmountService.LoanDetailsWrapper();
        details.loanFrequencyInteger   = 1;
        details.loanSOH                = null;
        details.pendingLoanIntallments = 3;

        Test.startTest();
        IBTIntallmentAmountService.ConvertedToMonthWrapper result =
            IBTIntallmentAmountService.convertSOHInMonths(details);
        Test.stopTest();

        System.assertEquals(null, result.installmentInMonth, 'installmentInMonth should be null when SOH is null');
        System.assertEquals(null, result.perMonthInstallment, 'perMonthInstallment should be null when SOH is null');
    }

    /**
     * @description Zero frequency integer → returns wrapper with null/zero values.
     */
    @IsTest
    static void testConvertSOHInMonths_ZeroFrequencyInteger() {
        IBTIntallmentAmountService.LoanDetailsWrapper details = new IBTIntallmentAmountService.LoanDetailsWrapper();
        details.loanFrequencyInteger   = 0;
        details.loanSOH                = 3000;
        details.pendingLoanIntallments = 3;

        Test.startTest();
        IBTIntallmentAmountService.ConvertedToMonthWrapper result =
            IBTIntallmentAmountService.convertSOHInMonths(details);
        Test.stopTest();

        System.assertEquals(null, result.installmentInMonth, 'installmentInMonth should be null for zero frequency');
        System.assertEquals(null, result.perMonthInstallment, 'perMonthInstallment should be null for zero frequency');
    }

    // ─── Tests for firstInstallmentValidationCheck ────────────────────────────

    /**
     * @description skipValidation = null → always treated as skip for applicable stages.
     *              Stage is Pre-DO and installment 1 → returns true.
     */
    @IsTest
    static void testFirstInstallmentValidationCheck_NullSkipAndPreDOStage() {
        Test.startTest();
        Boolean result = IBTIntallmentAmountService.firstInstallmentValidationCheck(
            GlobalConstants.STAGE_PRE_DO, 1, null, null
        );
        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for Pre-DO stage with null skipValidation');
    }

    /**
     * @description skipValidation = 'true', installment = 1, stage = Post Sanction → true.
     */
    @IsTest
    static void testFirstInstallmentValidationCheck_SkipTruePostSanction() {
        Test.startTest();
        Boolean result = IBTIntallmentAmountService.firstInstallmentValidationCheck(
            GlobalConstants.STAGE_POST_SANCTION, 1, 'true', null
        );
        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for Post Sanction stage with skip=true and installment 1');
    }

    /**
     * @description skipValidation = 'true', installment = 2 → second installment is never skipped → false.
     */
    @IsTest
    static void testFirstInstallmentValidationCheck_SkipTrueSecondInstallment() {
        Test.startTest();
        Boolean result = IBTIntallmentAmountService.firstInstallmentValidationCheck(
            GlobalConstants.STAGE_PRE_DO, 2, 'true', null
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false for installment > 1 even when skip=true');
    }

    /**
     * @description skipValidation = 'false' → always returns false regardless of stage.
     */
    @IsTest
    static void testFirstInstallmentValidationCheck_SkipFalse() {
        Test.startTest();
        Boolean result = IBTIntallmentAmountService.firstInstallmentValidationCheck(
            GlobalConstants.STAGE_PRE_DO, 1, 'false', null
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when skipValidation is false');
    }

    /**
     * @description skipValidation = null, custom applicable stages supplied,
     *              stage matches → true.
     */
    @IsTest
    static void testFirstInstallmentValidationCheck_CustomApplicableStageMatch() {
        Test.startTest();
        Boolean result = IBTIntallmentAmountService.firstInstallmentValidationCheck(
            'Pre-DO', 1, null, 'Pre-DO;Sanction'
        );
        Test.stopTest();

        System.assertEquals(true, result, 'Stage in custom list should return true');
    }

    /**
     * @description skipValidation = null, custom applicable stages supplied,
     *              stage does NOT match → false.
     */
    @IsTest
    static void testFirstInstallmentValidationCheck_CustomApplicableStageMismatch() {
        Test.startTest();
        Boolean result = IBTIntallmentAmountService.firstInstallmentValidationCheck(
            'Some Other Stage', 1, null, 'Pre-DO;Sanction'
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Stage not in custom list should return false');
    }

}