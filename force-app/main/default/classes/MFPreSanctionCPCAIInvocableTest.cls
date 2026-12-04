/**
 * @description       : Test class for MFPreSanctionCPCAIInvocable.
 *                      Covers the three reachable branches of triggerPreSanctionCPCAI:
 *
 *                        a) Non-bypass + IM exists + API 200 (Sanction stage)
 *                             → Pre_Sanction_AI_Integration_Status__c = 'Initiated'
 *                        b) Non-bypass + IM exists + API non-200
 *                             → Pre_Sanction_AI_Integration_Status__c = 'Failed',
 *                               Sub_Stage__c = 'Deviation'
 *                        c) Non-bypass + IM does NOT exist (masterList empty)
 *                             → Pre_Sanction_AI_Integration_Status__c = 'Failed',
 *                               Sub_Stage__c = 'Deviation'
 *
 *                      SV1_Re_submission_Counter__c increment/initialise logic is verified
 *                      in the relevant paths.
 *
 *                      Note: The bypass-active path (Bypass_Pre_Sanction_CPC_AI.Value__c =
 *                      'Active') cannot be exercised in a unit test because Custom Metadata
 *                      records are read-only in test context. The real CMT record ships with
 *                      Value__c = 'Inactive', so all tests run through the non-bypass branch.
 *
 * @author            : Deepesh Bansal
 * @last modified on  : 06-04-2026
 * @last modified by  : Deepesh Bansal
**/
@IsTest
public class MFPreSanctionCPCAIInvocableTest {

    private static final String STAGE_SANCTION      = GlobalConstants.SANCTION_STAGE;
    private static final String SUB_STAGE_SV1       = 'System Verification 1';
    private static final String SUB_STAGE_DEVIATION = GlobalConstants.OPP_SUB_STAGE_DEVIATION;
    private static final String IM_NAME             = GlobalConstants.MFPreSanctionAINotification;

    private static final String MOCK_AI_SUCCESS_RESPONSE =
        '{"message":"notification triggered successfully"}';

    // ─── Test Setup ──────────────────────────────────────────────────────────

    @TestSetup
    static void testSetup() {
        // Base Opportunity: Sanction stage, SV1 sub-stage, counter null
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName    = STAGE_SANCTION;
        oppList[0].Sub_Stage__c = SUB_STAGE_SV1;
        insert oppList;
    }

    // ─── Helper ──────────────────────────────────────────────────────────────

    private static Opportunity getOpp() {
        return [
            SELECT Id, StageName, Sub_Stage__c,
                   Pre_Sanction_AI_Integration_Status__c,
                   SV1_Re_submission_Counter__c
            FROM Opportunity
            LIMIT 1
        ];
    }

    private static MFPreSanctionCPCAIInvocable.InputVariables buildInput(Id oppId) {
        MFPreSanctionCPCAIInvocable.InputVariables input =
            new MFPreSanctionCPCAIInvocable.InputVariables();
        input.opportunityId = oppId;
        return input;
    }

    private static Integration_Master__c insertIntegrationMaster() {
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Name = IM_NAME;
        insert masters;
        return masters[0];
    }

    // ─── Branch A: IM exists + API 200 → Initiated ───────────────────────────

    /**
     * @description Verifies that when the Integration Master exists and the AI API returns 200,
     *              Pre_Sanction_AI_Integration_Status__c is set to 'Initiated'.
     **/
    @IsTest
    static void testTrigger_APISuccess_StatusSetToInitiated() {
        Opportunity opp = getOpp();
        insertIntegrationMaster();

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = MOCK_AI_SUCCESS_RESPONSE;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
            new List<MFPreSanctionCPCAIInvocable.InputVariables>{ buildInput(opp.Id) }
        );
        Test.stopTest();

        Opportunity updated = getOpp();
        Assert.areEqual('Initiated', updated.Pre_Sanction_AI_Integration_Status__c,
            'Pre_Sanction_AI_Integration_Status__c should be Initiated on a successful AI 200 response.');
        Assert.areEqual(SUB_STAGE_SV1, updated.Sub_Stage__c,
            'Sub_Stage__c should remain SV1 on success.');
    }

    /**
     * @description Verifies that when the counter is null, it is initialised to 0
     *              (not incremented) on a successful API call.
     **/
    @IsTest
    static void testTrigger_APISuccess_CounterNullInitialisedToZero() {
        Opportunity opp = getOpp();
        // Ensure counter is null (default from testSetup)
        Assert.areEqual(null, opp.SV1_Re_submission_Counter__c,
            'Precondition: counter should be null');

        insertIntegrationMaster();

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = MOCK_AI_SUCCESS_RESPONSE;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
            new List<MFPreSanctionCPCAIInvocable.InputVariables>{ buildInput(opp.Id) }
        );
        Test.stopTest();

        Opportunity updated = getOpp();
        Assert.areEqual(0, (Integer) updated.SV1_Re_submission_Counter__c,
            'SV1_Re_submission_Counter__c should be initialised to 0 when it was null.');
    }

    // ─── Branch B: IM exists + API non-200 → Failed + Deviation ─────────────

    /**
     * @description Verifies that when the AI API returns a non-200 status,
     *              the Opportunity is marked Failed and moved to Deviation.
     **/
    @IsTest
    static void testTrigger_APIFailure_StatusSetToFailed() {
        Opportunity opp = getOpp();
        insertIntegrationMaster();

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response   = '{"error":"Internal Server Error"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
            new List<MFPreSanctionCPCAIInvocable.InputVariables>{ buildInput(opp.Id) }
        );
        Test.stopTest();

        Opportunity updated = getOpp();
        Assert.areEqual('Failed', updated.Pre_Sanction_AI_Integration_Status__c,
            'Pre_Sanction_AI_Integration_Status__c should be Failed when the API returns non-200.');
        Assert.areEqual(SUB_STAGE_DEVIATION, updated.Sub_Stage__c,
            'Sub_Stage__c should be Deviation when the API call fails.');
    }

    /**
     * @description Verifies that when the counter has an existing value and the API call
     *              fails, the counter is incremented by 1 and persisted.
     **/
    @IsTest
    static void testTrigger_APIFailure_CounterIncremented() {
        Opportunity opp = getOpp();
        opp.SV1_Re_submission_Counter__c = 2;
        update opp;

        insertIntegrationMaster();

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response   = '{"error":"Internal Server Error"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
            new List<MFPreSanctionCPCAIInvocable.InputVariables>{ buildInput(opp.Id) }
        );
        Test.stopTest();

        Opportunity updated = getOpp();
        Assert.areEqual(3, (Integer) updated.SV1_Re_submission_Counter__c,
            'SV1_Re_submission_Counter__c should be incremented from 2 to 3.');
    }

    // ─── Branch C: IM does NOT exist → Failed + Deviation ───────────────────

    /**
     * @description Verifies that when no Integration Master record exists for the
     *              MFPreSanctionAINotification name, the OPP is marked Failed and
     *              moved to Deviation without any callout.
     **/
    @IsTest
    static void testTrigger_NoIntegrationMaster_StatusSetToFailed() {
        Opportunity opp = getOpp();
        // Intentionally NOT inserting an Integration_Master__c

        Test.startTest();
        MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
            new List<MFPreSanctionCPCAIInvocable.InputVariables>{ buildInput(opp.Id) }
        );
        Test.stopTest();

        Opportunity updated = getOpp();
        Assert.areEqual('Failed', updated.Pre_Sanction_AI_Integration_Status__c,
            'Pre_Sanction_AI_Integration_Status__c should be Failed when no Integration Master exists.');
        Assert.areEqual(SUB_STAGE_DEVIATION, updated.Sub_Stage__c,
            'Sub_Stage__c should be Deviation when no Integration Master exists.');
    }

    /**
     * @description Verifies that when no IM exists and the counter is null,
     *              it is initialised to 0 and persisted.
     **/
    @IsTest
    static void testTrigger_NoIntegrationMaster_CounterNullInitialisedToZero() {
        Opportunity opp = getOpp();
        Assert.areEqual(null, opp.SV1_Re_submission_Counter__c,
            'Precondition: counter should be null.');

        Test.startTest();
        MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
            new List<MFPreSanctionCPCAIInvocable.InputVariables>{ buildInput(opp.Id) }
        );
        Test.stopTest();

        Opportunity updated = getOpp();
        Assert.areEqual(0, (Integer) updated.SV1_Re_submission_Counter__c,
            'SV1_Re_submission_Counter__c should be 0 when it was null and no IM exists.');
    }

    /**
     * @description Verifies that when no IM exists and the counter is non-null,
     *              it is incremented by 1 and persisted.
     **/
    @IsTest
    static void testTrigger_NoIntegrationMaster_CounterIncremented() {
        Opportunity opp = getOpp();
        opp.SV1_Re_submission_Counter__c = 5;
        update opp;

        Test.startTest();
        MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
            new List<MFPreSanctionCPCAIInvocable.InputVariables>{ buildInput(opp.Id) }
        );
        Test.stopTest();

        Opportunity updated = getOpp();
        Assert.areEqual(6, (Integer) updated.SV1_Re_submission_Counter__c,
            'SV1_Re_submission_Counter__c should be incremented from 5 to 6.');
    }

    // ─── Exception path ──────────────────────────────────────────────────────

    /**
     * @description Verifies that passing a null opportunityId triggers the catch block
     *              and the method completes without rethrowing an exception.
     **/
    @IsTest
    static void testTrigger_NullOpportunityId_ExceptionHandledGracefully() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            MFPreSanctionCPCAIInvocable.InputVariables input =
                new MFPreSanctionCPCAIInvocable.InputVariables();
            input.opportunityId = null;
            MFPreSanctionCPCAIInvocable.triggerPreSanctionCPCAI(
                new List<MFPreSanctionCPCAIInvocable.InputVariables>{ input }
            );
        } catch (Exception ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        Assert.isFalse(exceptionThrown,
            'Exception should be caught internally and not propagated to the caller.');
    }

    // ─── Wrapper class coverage ───────────────────────────────────────────────

    /**
     * @description Verifies both inner wrapper classes (InputVariables and OutputVariables)
     *              can be instantiated and their @InvocableVariable fields are accessible.
     **/
    @IsTest
    static void testWrapperClasses_FieldsAccessible() {
        Opportunity opp = getOpp();

        MFPreSanctionCPCAIInvocable.InputVariables input =
            new MFPreSanctionCPCAIInvocable.InputVariables();
        input.opportunityId = opp.Id;
        Assert.areEqual(opp.Id, input.opportunityId,
            'InputVariables.opportunityId should hold the assigned Id.');

        MFPreSanctionCPCAIInvocable.OutputVariables output =
            new MFPreSanctionCPCAIInvocable.OutputVariables();
        output.isSuccess     = true;
        output.returnMessage = 'All good';
        Assert.areEqual(true,       output.isSuccess,     'OutputVariables.isSuccess mismatch.');
        Assert.areEqual('All good', output.returnMessage, 'OutputVariables.returnMessage mismatch.');
    }
}