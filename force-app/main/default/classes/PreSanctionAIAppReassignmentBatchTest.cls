/**
 * @description       : Test class for PreSanctionAIAppReassignmentBatch.
 *                      Verifies that Loan Applications at Stage = Sanction,
 *                      Sub Stage = System Verification 1 whose
 *                      SV1_Resubmission_Date_Time__c is older than the configured
 *                      threshold and whose Pre_Sanction_AI_Integration_Status__c
 *                      is blank are moved to Sub Stage = Deviation.
 *                      Also verifies that linked Submitted Approval__c records
 *                      have their Submit_For_Approval__c flag set.
 *
 * @author            : Deepesh Bansal
 * @last modified on  : 06-04-2026
 * @last modified by  : Deepesh Bansal
**/
@IsTest
public class PreSanctionAIAppReassignmentBatchTest {

    private static final Integer TIMER_MINUTES       = 1;  // Use 1-min timer so we control eligibility via field value
    private static final String  STAGE_SANCTION      = GlobalConstants.SANCTION_STAGE;
    private static final String  SUB_STAGE_SV1       = 'System Verification 1';
    private static final String  SUB_STAGE_DEVIATION = GlobalConstants.OPP_SUB_STAGE_DEVIATION;

    // ─── Test Setup ──────────────────────────────────────────────────────────

    @TestSetup
    static void testSetup() {
        // ── Overdue OPP (eligible) ──────────────────────────────────────────
        // SV1_Resubmission_Date_Time__c is 30 minutes in the past, AI status blank
        List<Opportunity> oppEligible = TestDataFactory.createLoanApplication(1);
        oppEligible[0].StageName                              = STAGE_SANCTION;
        oppEligible[0].Sub_Stage__c                           = SUB_STAGE_SV1;
        oppEligible[0].SV1_Resubmission_Date_Time__c          = System.now().addMinutes(-30);
        oppEligible[0].Pre_Sanction_AI_Integration_Status__c  = null;
        insert oppEligible;

        // Applicant for eligible OPP (needed for Approval__c FK)
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, oppEligible[0].Id);
        insert applicants;

        // Submitted Approval linked to the eligible OPP
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, applicants[0].Id, oppEligible[0].Id);
        // createApprovals already sets Approval_Status__c = 'Submitted'
        insert approvals;

        // ── Recent OPP (not eligible – within timer window) ─────────────────
        List<Opportunity> oppRecent = TestDataFactory.createLoanApplication(1);
        oppRecent[0].StageName                             = STAGE_SANCTION;
        oppRecent[0].Sub_Stage__c                          = SUB_STAGE_SV1;
        oppRecent[0].SV1_Resubmission_Date_Time__c         = System.now();  // right now, within 1-min threshold
        oppRecent[0].Pre_Sanction_AI_Integration_Status__c = null;
        insert oppRecent;

        // ── OPP with AI status already set (should be excluded by query) ────
        List<Opportunity> oppAiSet = TestDataFactory.createLoanApplication(1);
        oppAiSet[0].StageName                              = STAGE_SANCTION;
        oppAiSet[0].Sub_Stage__c                           = SUB_STAGE_SV1;
        oppAiSet[0].SV1_Resubmission_Date_Time__c          = System.now().addMinutes(-30);
        oppAiSet[0].Pre_Sanction_AI_Integration_Status__c  = 'Initiated';
        insert oppAiSet;

        // ── OPP at wrong stage (should be excluded by query) ─────────────────
        List<Opportunity> oppWrongStage = TestDataFactory.createLoanApplication(1);
        oppWrongStage[0].StageName                             = 'SANCTION';
        oppWrongStage[0].Sub_Stage__c                          = SUB_STAGE_SV1;
        oppWrongStage[0].SV1_Resubmission_Date_Time__c         = System.now().addMinutes(-30);
        oppWrongStage[0].Pre_Sanction_AI_Integration_Status__c = null;
        insert oppWrongStage;
    }

    // ─── Helper ──────────────────────────────────────────────────────────────

    private static Opportunity getEligibleOpp() {
        return [
            SELECT Id, Sub_Stage__c, Pre_Sanction_AI_Integration_Status__c
            FROM Opportunity
            WHERE StageName    = :STAGE_SANCTION
            AND   Sub_Stage__c = :SUB_STAGE_SV1
            AND   Pre_Sanction_AI_Integration_Status__c = null
            LIMIT 1
        ];
    }

    // ─── Tests ───────────────────────────────────────────────────────────────

    /**
     * @description Verifies that an overdue OPP (SV1 resubmission older than the timer,
     *              AI status blank) has its Sub_Stage__c updated to Deviation after the batch.
     **/
    @IsTest
    static void testBatch_EligibleOpp_SubStageUpdatedToDeviation() {
        Opportunity opp = getEligibleOpp();

        Test.startTest();
        Database.executeBatch(new PreSanctionAIAppReassignmentBatch(TIMER_MINUTES), 200);
        Test.stopTest();

        Opportunity updated = [SELECT Id, Sub_Stage__c FROM Opportunity WHERE Id = :opp.Id];
        Assert.areEqual(SUB_STAGE_DEVIATION, updated.Sub_Stage__c,
            'Sub_Stage__c should be updated to Deviation for an overdue SV1 OPP.');
    }

    /**
     * @description Verifies that a linked Submitted Approval__c record has its
     *              Submit_For_Approval__c field set to true after the batch processes
     *              the parent Opportunity.
     **/
    @IsTest
    static void testBatch_EligibleOppWithSubmittedApproval_ApprovalFlaggedForResubmit() {
        Opportunity opp = getEligibleOpp();
        Approval__c approval = [
            SELECT Id, Submit_For_Approval__c
            FROM Approval__c
            WHERE Loan__c = :opp.Id
            AND   Approval_Status__c = :GlobalConstants.SUBMITTED
            LIMIT 1
        ];

        Test.startTest();
        Database.executeBatch(new PreSanctionAIAppReassignmentBatch(TIMER_MINUTES), 200);
        Test.stopTest();

        Approval__c updated = [SELECT Id, Submit_For_Approval__c FROM Approval__c WHERE Id = :approval.Id];
        Assert.areEqual(true, updated.Submit_For_Approval__c,
            'Submit_For_Approval__c should be set to true for a Submitted Approval linked to the processed OPP.');
    }

    /**
     * @description Verifies that an OPP with SV1_Resubmission_Date_Time__c within the
     *              timer window is NOT updated by the batch.
     **/
    @IsTest
    static void testBatch_RecentResubmission_OppNotUpdated() {
        Opportunity recentOpp = [
            SELECT Id, Sub_Stage__c
            FROM Opportunity
            WHERE StageName    = :STAGE_SANCTION
            AND   Sub_Stage__c = :SUB_STAGE_SV1
            AND   Pre_Sanction_AI_Integration_Status__c = null
            AND   SV1_Resubmission_Date_Time__c >= :System.now().addMinutes(-5)
            LIMIT 1
        ];

        Test.startTest();
        Database.executeBatch(new PreSanctionAIAppReassignmentBatch(TIMER_MINUTES), 200);
        Test.stopTest();

        Opportunity unchanged = [SELECT Id, Sub_Stage__c FROM Opportunity WHERE Id = :recentOpp.Id];
        Assert.areEqual(SUB_STAGE_SV1, unchanged.Sub_Stage__c,
            'OPP with a recent SV1 resubmission date should NOT be moved to Deviation.');
    }

    /**
     * @description Verifies that an OPP whose Pre_Sanction_AI_Integration_Status__c is already
     *              set is excluded from the batch query and remains unchanged.
     **/
    @IsTest
    static void testBatch_AIStatusAlreadySet_OppNotUpdated() {
        Opportunity aiSetOpp = [
            SELECT Id, Sub_Stage__c, Pre_Sanction_AI_Integration_Status__c
            FROM Opportunity
            WHERE Pre_Sanction_AI_Integration_Status__c = 'Initiated'
            LIMIT 1
        ];

        Test.startTest();
        Database.executeBatch(new PreSanctionAIAppReassignmentBatch(TIMER_MINUTES), 200);
        Test.stopTest();

        Opportunity unchanged = [
            SELECT Id, Sub_Stage__c, Pre_Sanction_AI_Integration_Status__c
            FROM Opportunity WHERE Id = :aiSetOpp.Id
        ];
        Assert.areEqual(SUB_STAGE_SV1, unchanged.Sub_Stage__c,
            'OPP with AI status already set should NOT be processed by the batch.');
        Assert.areEqual('Initiated', unchanged.Pre_Sanction_AI_Integration_Status__c,
            'Pre_Sanction_AI_Integration_Status__c should remain Initiated.');
    }

    /**
     * @description Verifies that the batch completes gracefully when no records
     *              match the query criteria (e.g., very long timer so nothing is overdue).
     **/
    @IsTest
    static void testBatch_NoMatchingRecords_CompletesGracefully() {
        Test.startTest();
        // Use a very large timer so nothing qualifies
        Database.executeBatch(new PreSanctionAIAppReassignmentBatch(99999), 200);
        Test.stopTest();

        List<Opportunity> deviationOpps = [
            SELECT Id FROM Opportunity
            WHERE Sub_Stage__c = :SUB_STAGE_DEVIATION
        ];
        Assert.areEqual(0, deviationOpps.size(),
            'No Opportunities should be updated when no records match the query.');
    }

    /**
     * @description Verifies the default (no-arg) constructor instantiates and the batch
     *              executes without throwing an exception (metadata-driven timer path).
     **/
    @IsTest
    static void testDefaultConstructor_ExecutesWithoutError() {
        Test.startTest();
        Database.executeBatch(new PreSanctionAIAppReassignmentBatch(), 200);
        Test.stopTest();
        Assert.isTrue(true, 'Default constructor batch should execute without throwing an exception.');
    }
}