/**
** @author        snehil.jaiswal
** @date          26/03/2026
** @description   Test class for RevokeEStampFlowInvocable
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** snehil.jaiswal          26/03/2026      Initial Version
**
*/
@IsTest
public class RevokeEStampFlowInvocableTest {

    private static final String STATE_CODE       = '27';
    private static final String SUCCESS_RESPONSE = '{"status":"success","message":"revoke successful"}';

    // ─────────────────────────────────────────────────────────────────────────
    // Test data
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    public static void testSetup() {
        List<Address__c> lstAddress = TestDataFactory.createLoanApplicantAdd(1, null);
        insert lstAddress;

        Applicant__c objApplicant = [SELECT Id, Loan__c FROM Applicant__c WHERE First_Name__c = 'Nikhil' AND Last_Name__c = 'Dwivedi' LIMIT 1];

        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        opprt.Stamp_Duty_State_Code__c = STATE_CODE;
        update opprt;

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Combined Document';
        objDocMaster.VF_PageName__c   = 'TestDoc';
        insert objDocMaster;

        List<Document_Checklist__c> lstDocChecklist =
            TestDataFactory.createDocumentChecklist(1, objApplicant.Id, objDocMaster.Id);
        lstDocChecklist[0].Document_Name__c = 'Combined Document';
        lstDocChecklist[0].Loan__c          = opprt.Id;
        lstDocChecklist[0].eStamp_Status__c = GlobalConstants.ESTAMP_COMPLETED;
        lstDocChecklist[0].Document_Id__c   = 'doc-flow-001';
        lstDocChecklist[0].Docket_Id__c     = 'docket-flow-001';
        lstDocChecklist[0].Retry_Count__c   = 0;
        insert lstDocChecklist;

        List<Integration_Master__c> allMasters = new List<Integration_Master__c>();

        List<Integration_Master__c> revokeEStampMasters =
            TestDataFactory.createIntegrationMasterRevokeEStamp(1);
        revokeEStampMasters[0].Is_Mocked_Response__c = true;
        revokeEStampMasters[0].Mock_Response__c       = SUCCESS_RESPONSE;
        revokeEStampMasters[0].Success_Code__c        = 200;
        allMasters.addAll(revokeEStampMasters);

        List<Integration_Master__c> revokeESignMasters =
            TestDataFactory.createIntegrationMasterRevokeESign(1);
        revokeESignMasters[0].Is_Mocked_Response__c = true;
        revokeESignMasters[0].Mock_Response__c       = SUCCESS_RESPONSE;
        revokeESignMasters[0].Success_Code__c        = 200;
        allMasters.addAll(revokeESignMasters);

        insert allMasters;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // eStamp-only path (no eSign activity)
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Full success path: non-SHCIL stamp type, Combined Document with
     *              Completed eStamp status and no eSign activity. Expects
     *              revokeDocument (eStamp) to be triggered and
     *              eStamp_Status__c updated to "eStamp Revoked".
     */
    @IsTest
    public static void testRevokeEStamp_NonShcilStamp_Success() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_REVOKED, updatedDoc.eStamp_Status__c,
            'eStamp status should be "eStamp Revoked" after a successful revoke for non-SHCIL stamp');
    }

    /**
     * @description eStamp_Status__c should remain unchanged when
     *              Stamp_Duty_State_Code__c is blank on the loan.
     *              The document is picked up by the invocable but
     *              RevokeDocumentIntegrationHandler.shouldRevokeEstamp returns false,
     *              so the API call is skipped internally.
     */
    @IsTest
    public static void testRevokeEStamp_BlankStateCode() {
        Opportunity loan = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        loan.Stamp_Duty_State_Code__c = null;
        update loan;

        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_COMPLETED, unchangedDoc.eStamp_Status__c,
            'eStamp status should remain unchanged when Stamp_Duty_State_Code__c is blank');
    }

    /**
     * @description eStamp_Status__c should remain unchanged when no State_GST__c
     *              record exists for the loan state code.
     *              RevokeDocumentIntegrationHandler.shouldRevokeEstamp returns false,
     *              so the API call is skipped internally.
     */
    @IsTest
    public static void testRevokeEStamp_NoStateGSTRecord() {
        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_COMPLETED, unchangedDoc.eStamp_Status__c,
            'eStamp status should remain unchanged when no State_GST__c record is found');
    }

    /**
     * @description eStamp_Status__c should remain unchanged when the stamp type is SHCIL.
     *              RevokeDocumentIntegrationHandler.shouldRevokeEstamp returns false for SHCIL,
     *              so the API call is skipped internally.
     */
    @IsTest
    public static void testRevokeEStamp_ShcilStamp() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = GlobalConstants.ESTAMP_TYPE_SHCIL;
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_COMPLETED, unchangedDoc.eStamp_Status__c,
            'eStamp status should remain unchanged when stamp type is SHCIL');
    }

    /**
     * @description No document should be processed when the Combined Document
     *              eStamp status is already "eStamp Revoked" (not in revocable statuses).
     *              eStamp_Status__c should remain unchanged.
     */
    @IsTest
    public static void testRevokeEStamp_NoMatchingDocument() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Document_Checklist__c docChecklist = [SELECT Id FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_REVOKED;
        update docChecklist;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_REVOKED, unchangedDoc.eStamp_Status__c,
            'eStamp status should remain unchanged when document is not in a revocable status');
    }

    /**
     * @description eStamp_Status__c = "eStamp Revoked - Failed" (retry case):
     *              the document is picked up and eStamp revoke is triggered directly
     *              (eSign was never initiated). On success, status becomes "eStamp Revoked".
     */
    @IsTest
    public static void testRevokeEStamp_EStampRevokedFailed_RetrySuccess() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Document_Checklist__c docChecklist = [SELECT Id FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_REVOKED_FAILED;
        update docChecklist;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_REVOKED, updatedDoc.eStamp_Status__c,
            'eStamp status should be "eStamp Revoked" when retrying a previously failed revoke');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // eSign-first path (eSign active → revoke eSign, then eStamp)
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description When eSign status is "eSign - In Progress", the flow triggers
     *              revokeDocument for eSign. On success, eSign_Status__c → "eSign Revoked".
     */
    @IsTest
    public static void testRevokeESign_ESignInProgress_Success() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Document_Checklist__c docChecklist = [SELECT Id FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        update docChecklist;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eSign_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_REVOKED, updatedDoc.eSign_Status__c,
            'eSign status should be "eSign Revoked" when eSign was In Progress and revoke succeeds');
    }

    /**
     * @description When eSign status is "Completed", the flow triggers
     *              revokeDocument for eSign. On success, eSign_Status__c → "eSign Revoked".
     */
    @IsTest
    public static void testRevokeESign_ESignCompleted_Success() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Document_Checklist__c docChecklist = [SELECT Id FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.COMPLETED;
        update docChecklist;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eSign_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_REVOKED, updatedDoc.eSign_Status__c,
            'eSign status should be "eSign Revoked" when eSign was Completed and revoke succeeds');
    }

    /**
     * @description When eSign status is "MMFSL Sign", the flow triggers
     *              revokeDocument for eSign. On success, eSign_Status__c → "eSign Revoked".
     */
    @IsTest
    public static void testRevokeESign_MMFSLSign_Success() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Document_Checklist__c docChecklist = [SELECT Id FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE;
        update docChecklist;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eSign_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_REVOKED, updatedDoc.eSign_Status__c,
            'eSign status should be "eSign Revoked" when eSign was MMFSL Sign and revoke succeeds');
    }

    /**
     * @description eSign_Status__c = "eSign Revoked - Failed" (retry case):
     *              the document is picked up because ESIGN_REVOKED_FAILED is in
     *              esignRevocableStatuses, and revokeDocument for eSign is triggered again.
     *              On success, eSign_Status__c → "eSign Revoked".
     */
    @IsTest
    public static void testRevokeESign_ESignRevokedFailed_RetrySuccess() {
        State_GST__c stateGST = new State_GST__c();
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;

        Document_Checklist__c docChecklist = [SELECT Id FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.ESIGN_REVOKED_FAILED;
        update docChecklist;

        Opportunity loan  = [SELECT Id FROM Opportunity WHERE Name = 'Opportunity 122' LIMIT 1];
        User testUser     = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        RevokeEStampFlowInvocable.InputVariables input = new RevokeEStampFlowInvocable.InputVariables();
        input.loanApplicationId = loan.Id;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEStampFlowInvocable.revokeEStampOnStageChange(
                new List<RevokeEStampFlowInvocable.InputVariables>{ input }
            );
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eSign_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-flow-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_REVOKED, updatedDoc.eSign_Status__c,
            'eSign status should be "eSign Revoked" when retrying a previously failed eSign revoke');
    }
}