/**
** @author        snehil.jaiswal
** @date          09/04/2026
** @description   Test class for RevokeDocumentIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** snehil.jaiswal          09/04/2026      Initial Version
**
*/
@IsTest
public class RevokeDocumentIntegrationHandlerTest {

    private static final String STATE_CODE       = '27';
    private static final String SUCCESS_RESPONSE = '{"status":"success","message":"Revoke successful"}';
    private static final String FAILED_RESPONSE  = '{"status":"failed","message":"Unable to revoke"}';

    // ─────────────────────────────────────────────────────────────────────────
    // Test data
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    public static void testSetup() {
        List<Address__c> lstAddress = TestDataFactory.createLoanApplicantAdd(1, null);
        insert lstAddress;

        Opportunity  opprt        = [SELECT Id FROM Opportunity LIMIT 1];
        opprt.Stamp_Duty_State_Code__c = STATE_CODE;
        update opprt;

        Applicant__c objApplicant = [SELECT Id, Loan__c FROM Applicant__c WHERE Loan__c = :opprt.Id LIMIT 1];

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Combined Document';
        objDocMaster.VF_PageName__c   = 'TestDoc';
        insert objDocMaster;

        List<Document_Checklist__c> lstDocChecklist =
            TestDataFactory.createDocumentChecklist(1, objApplicant.Id, objDocMaster.Id);
        lstDocChecklist[0].Document_Name__c = 'Combined Document';
        lstDocChecklist[0].Loan__c          = opprt.Id;
        lstDocChecklist[0].eStamp_Status__c = GlobalConstants.ESTAMP_COMPLETED;
        lstDocChecklist[0].eSign_Status__c  = GlobalConstants.ESIGN_IN_PROGRESS;
        lstDocChecklist[0].Document_Id__c   = 'doc-rdih-001';
        lstDocChecklist[0].Docket_Id__c     = 'docket-rdih-001';
        lstDocChecklist[0].Retry_Count__c   = 0;
        insert lstDocChecklist;

        Integration_Master__c eStampMaster = new Integration_Master__c(
            Name           = GlobalConstants.ESTAMP_INTEGRATION_MASTER,
            Http_Method__c = 'POST',
            End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/stamp',
            Content_Type__c  = 'application/json',
            Success_Code__c  = 200,
            Active__c        = true
        );
        insert eStampMaster;

        insert new Integration_Checklist__c(
            Loan__c               = opprt.Id,
            Document_Checklist__c = lstDocChecklist[0].Id,
            Integration_Master__c = eStampMaster.Id,
            Is_Latest__c          = true,
            Reference_ID__c       = 'fallback-ref-id',
            Request__c            = '{"reference_id":"request-ref-id"}',
            Response__c           = '{"status":"success","reference_id":"latest-estamp-ref-id"}'
        );

        // RevokeEStamp Integration Master
        List<Integration_Master__c> revokeEStampMasters =
            TestDataFactory.createIntegrationMasterRevokeEStamp(1);
        revokeEStampMasters[0].Is_Mocked_Response__c = true;
        revokeEStampMasters[0].Mock_Response__c       = SUCCESS_RESPONSE;
        revokeEStampMasters[0].Success_Code__c        = 200;
        insert revokeEStampMasters;

        // RevokeESign Integration Master
        List<Integration_Master__c> revokeESignMasters =
            TestDataFactory.createIntegrationMasterRevokeESign(1);
        revokeESignMasters[0].Is_Mocked_Response__c = true;
        revokeESignMasters[0].Mock_Response__c       = SUCCESS_RESPONSE;
        revokeESignMasters[0].Success_Code__c        = 200;
        insert revokeESignMasters;

        // State_GST__c — non-SHCIL so eStamp revoke is applicable
        State_GST__c stateGST = new State_GST__c();
        stateGST.State_Code__c          = STATE_CODE;
        stateGST.eStamp_State__c        = STATE_CODE;
        stateGST.eStamp_Vendor_State__c = 'MH';
        stateGST.Stamp_Type__c          = 'preprocured_estamp';
        stateGST.Fallback_stamp_Type__c = '';
        insert stateGST;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // generateRequest tests
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description generateRequest with a RevokeEStamp master should produce a
     *              JSON body containing reference_id and consent.
     */
    @IsTest
    public static void testGenerateRequest_RevokeEStamp() {
        Opportunity           loan        = [SELECT Id, Application_Id__c FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, eStamp_Status__c,
                    Document_Id__c, Docket_Id__c, Retry_Count__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        Integration_Master__c intgMaster  =
            [SELECT Id, Name FROM Integration_Master__c
             WHERE Name = :GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        List<Object> requestList;
        Test.startTest();
        System.runAs(testUser) {
            RevokeDocumentIntegrationHandler handler = new RevokeDocumentIntegrationHandler();
            Integration_Checklist__c requestChecklist = new Integration_Checklist__c(
                Reference_ID__c = 'latest-estamp-ref-id'
            );
            requestList = handler.generateRequest(new List<Object>{
                docChecklist, requestChecklist, intgMaster, loan
            });
        }
        Test.stopTest();

        System.assertEquals(1, requestList.size(), 'Request list should have one element');
        String body = (String) requestList.get(0);
        System.assertNotEquals(null, body, 'Request body should not be null');
        System.assert(body.contains('reference_id'), 'eStamp request should contain reference_id');
        System.assert(body.contains('consent'),       'eStamp request should contain consent');
        System.assert(body.contains('latest-estamp-ref-id'),
            'eStamp request should use latest eStamp reference_id from checklist context');
    }

    /**
     * @description generateRequest with a RevokeESign master should produce a
     *              JSON body containing document_id and docket_id.
     */
    @IsTest
    public static void testGenerateRequest_RevokeESign() {
        Opportunity           loan        = [SELECT Id, Application_Id__c FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, eSign_Status__c,
                    Document_Id__c, Docket_Id__c, Retry_Count__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        Integration_Master__c intgMaster  =
            [SELECT Id, Name FROM Integration_Master__c
             WHERE Name = :GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        List<Object> requestList;
        Test.startTest();
        System.runAs(testUser) {
            RevokeDocumentIntegrationHandler handler = new RevokeDocumentIntegrationHandler();
            requestList = handler.generateRequest(new List<Object>{
                docChecklist, new Integration_Checklist__c(), intgMaster, loan
            });
        }
        Test.stopTest();

        System.assertEquals(1, requestList.size(), 'Request list should have one element');
        String body = (String) requestList.get(0);
        System.assertNotEquals(null, body, 'Request body should not be null');
        System.assert(body.contains('document_id'),    'eSign request should contain document_id');
        System.assert(body.contains('docket_id'),      'eSign request should contain docket_id');
        System.assert(body.contains('doc-rdih-001'),   'Request should contain the document_id value');
        System.assert(body.contains('docket-rdih-001'),'Request should contain the docket_id value');
    }

    /**
     * @description generateRequest returns null when passed an empty list.
     */
    @IsTest
    public static void testGenerateRequest_EmptyList() {
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        List<Object> requestList;

        Test.startTest();
        System.runAs(testUser) {
            RevokeDocumentIntegrationHandler handler = new RevokeDocumentIntegrationHandler();
            requestList = handler.generateRequest(new List<Object>());
        }
        Test.stopTest();

        System.assertEquals(null, requestList, 'Empty record list should return null');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // shouldRevokeEstamp tests
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description shouldRevokeEstamp returns true for a non-SHCIL state.
     */
    @IsTest
    public static void testShouldRevokeEstamp_NonShcil_ReturnsTrue() {
        Opportunity loan = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];

        Test.startTest();
        Boolean result = RevokeDocumentIntegrationHandler.shouldRevokeEstamp(loan.Id);
        Test.stopTest();

        System.assertEquals(true, result,
            'shouldRevokeEstamp should return true for a non-SHCIL stamp type');
    }

    /**
     * @description shouldRevokeEstamp returns false when the stamp type is SHCIL.
     */
    @IsTest
    public static void testShouldRevokeEstamp_Shcil_ReturnsFalse() {
        State_GST__c shcilState = [SELECT Id, Stamp_Type__c FROM State_GST__c WHERE State_Code__c = :STATE_CODE LIMIT 1];
        shcilState.Stamp_Type__c = GlobalConstants.ESTAMP_TYPE_SHCIL;
        update shcilState;

        Opportunity loan = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];

        Test.startTest();
        Boolean result = RevokeDocumentIntegrationHandler.shouldRevokeEstamp(loan.Id);
        Test.stopTest();

        System.assertEquals(false, result,
            'shouldRevokeEstamp should return false when stamp type is SHCIL');
    }

    /**
     * @description shouldRevokeEstamp returns false when Stamp_Duty_State_Code__c is blank.
     */
    @IsTest
    public static void testShouldRevokeEstamp_BlankStateCode_ReturnsFalse() {
        Opportunity loan = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        loan.Stamp_Duty_State_Code__c = null;
        update loan;

        Test.startTest();
        Boolean result = RevokeDocumentIntegrationHandler.shouldRevokeEstamp(loan.Id);
        Test.stopTest();

        System.assertEquals(false, result,
            'shouldRevokeEstamp should return false when Stamp_Duty_State_Code__c is blank');
    }

    /**
     * @description shouldRevokeEstamp returns false when no State_GST__c record is found.
     */
    @IsTest
    public static void testShouldRevokeEstamp_NoStateGST_ReturnsFalse() {
        delete [SELECT Id FROM State_GST__c WHERE State_Code__c = :STATE_CODE LIMIT 1];
        Opportunity loan = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];

        Test.startTest();
        Boolean result = RevokeDocumentIntegrationHandler.shouldRevokeEstamp(loan.Id);
        Test.stopTest();

        System.assertEquals(false, result,
            'shouldRevokeEstamp should return false when no State_GST__c record exists');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // revokeDocument — eStamp path
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Successful eStamp revoke: eStamp_Status__c → "eStamp Revoked".
     */
    @IsTest
    public static void testRevokeDocument_EStamp_Success() {
        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c,
                    eStamp_Status__c, eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_REVOKED, updatedDoc.eStamp_Status__c,
            'eStamp_Status__c should be "eStamp Revoked" after a successful revoke');
    }

    /**
     * @description eStamp revoke exits early (returns null) when shouldRevokeEstamp is false
     *              (i.e. SHCIL stamp type). eStamp_Status__c should remain unchanged.
     */
    @IsTest
    public static void testRevokeDocument_EStamp_SkippedForShcil() {
        State_GST__c shcilState = [SELECT Id, Stamp_Type__c FROM State_GST__c WHERE State_Code__c = :STATE_CODE LIMIT 1];
        shcilState.Stamp_Type__c = GlobalConstants.ESTAMP_TYPE_SHCIL;
        update shcilState;

        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        System.runAs(testUser) {
            IntegrationUtility.ResponseWrapper result =
                RevokeDocumentIntegrationHandler.revokeDocument(
                    loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                    GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
            System.assertEquals(null, result,
                'revokeDocument should return null when eStamp revoke is skipped');
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_COMPLETED, unchangedDoc.eStamp_Status__c,
            'eStamp_Status__c should remain unchanged when revoke is skipped');
    }

    /**
     * @description Failed API response (status != success) for eStamp sets
     *              eStamp_Status__c to "eStamp Revoked - Failed".
     */
    @IsTest
    public static void testRevokeDocument_EStamp_FailedResponse() {
        Integration_Master__c intgMaster =
            [SELECT Id FROM Integration_Master__c
             WHERE Name = :GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER LIMIT 1];
        intgMaster.Mock_Response__c = FAILED_RESPONSE;
        update intgMaster;

        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = FAILED_RESPONSE;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_REVOKED_FAILED, updatedDoc.eStamp_Status__c,
            'eStamp_Status__c should be "eStamp Revoked - Failed" on a failed API response');
    }

    /**
     * @description 5xx response for eStamp increments Retry_Count__c by 1.
     */
    @IsTest
    public static void testRevokeDocument_EStamp_5xxRetry() {
        Integration_Master__c intgMaster =
            [SELECT Id FROM Integration_Master__c
             WHERE Name = :GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER LIMIT 1];
        intgMaster.Is_Mocked_Response__c = false;
        intgMaster.Mock_Response__c      = null;
        update intgMaster;

        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 503;
        mockResponse.response   = '{"error":"Service Unavailable"}';

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, Retry_Count__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(1, (Integer) updatedDoc.Retry_Count__c,
            'Retry_Count__c should be incremented to 1 after a 5xx response');
    }

    /**
     * @description revokeDocument exits gracefully when no Integration Master exists
     *              for eStamp. eStamp_Status__c should remain unchanged.
     */
    @IsTest
    public static void testRevokeDocument_EStamp_NoIntegrationMaster() {
        delete [SELECT Id FROM Integration_Master__c
                WHERE Name = :GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER LIMIT 1];

        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        System.runAs(testUser) {
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc =
            [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_COMPLETED, unchangedDoc.eStamp_Status__c,
            'eStamp_Status__c should remain unchanged when no Integration Master is found');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // revokeDocument — eSign path
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Successful eSign revoke: eSign_Status__c → "eSign Revoked".
     */
    @IsTest
    public static void testRevokeDocument_ESign_Success() {
        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = SUCCESS_RESPONSE;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eSign_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_REVOKED, updatedDoc.eSign_Status__c,
            'eSign_Status__c should be "eSign Revoked" after a successful revoke');
    }

    /**
     * @description Failed API response for eSign sets eSign_Status__c to
     *              "eSign Revoked - Failed".
     */
    @IsTest
    public static void testRevokeDocument_ESign_FailedResponse() {
        Integration_Master__c intgMaster =
            [SELECT Id FROM Integration_Master__c
             WHERE Name = :GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER LIMIT 1];
        intgMaster.Mock_Response__c = FAILED_RESPONSE;
        update intgMaster;

        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = FAILED_RESPONSE;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, eSign_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_REVOKED_FAILED, updatedDoc.eSign_Status__c,
            'eSign_Status__c should be "eSign Revoked - Failed" on a failed API response');
    }

    /**
     * @description 5xx response for eSign increments Retry_Count__c by 1.
     */
    @IsTest
    public static void testRevokeDocument_ESign_5xxRetry() {
        Integration_Master__c intgMaster =
            [SELECT Id FROM Integration_Master__c
             WHERE Name = :GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER LIMIT 1];
        intgMaster.Is_Mocked_Response__c = false;
        intgMaster.Mock_Response__c      = null;
        update intgMaster;

        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 503;
        mockResponse.response   = '{"error":"Service Unavailable"}';

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc =
            [SELECT Id, Retry_Count__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(1, (Integer) updatedDoc.Retry_Count__c,
            'Retry_Count__c should be incremented to 1 after a 5xx response');
    }

    /**
     * @description revokeDocument exits gracefully when no Integration Master exists
     *              for eSign. eSign_Status__c should remain unchanged.
     */
    @IsTest
    public static void testRevokeDocument_ESign_NoIntegrationMaster() {
        delete [SELECT Id FROM Integration_Master__c
                WHERE Name = :GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER LIMIT 1];

        Opportunity           loan        = [SELECT Id FROM Opportunity WHERE Stamp_Duty_State_Code__c = :STATE_CODE LIMIT 1];
        Document_Checklist__c docChecklist =
            [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c, eStamp_Status__c,
                    eSign_Status__c, Document_Id__c, Docket_Id__c
             FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        System.runAs(testUser) {
            RevokeDocumentIntegrationHandler.revokeDocument(
                loan.Id, docChecklist, 4, Utility.getRetryErrorCodes(),
                GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER);
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc =
            [SELECT Id, eSign_Status__c FROM Document_Checklist__c WHERE Document_Id__c = 'doc-rdih-001' LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS, unchangedDoc.eSign_Status__c,
            'eSign_Status__c should remain unchanged when no Integration Master is found');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // setDocumentStatus
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description setDocumentStatus with ACTION_INITIATE_REVOKEESTAMP updates
     *              eStamp_Status__c and leaves eSign_Status__c untouched.
     */
    @IsTest
    public static void testSetDocumentStatus_EStamp() {
        Document_Checklist__c docChecklist = new Document_Checklist__c();
        docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_COMPLETED;
        docChecklist.eSign_Status__c  = GlobalConstants.ESIGN_IN_PROGRESS;

        Test.startTest();
        Document_Checklist__c result = RevokeDocumentIntegrationHandler.setDocumentStatus(
            docChecklist, GlobalConstants.ESTAMP_REVOKED,
            GlobalConstants.ACTION_INITIATE_REVOKEESTAMP);
        Test.stopTest();

        System.assertEquals(GlobalConstants.ESTAMP_REVOKED, result.eStamp_Status__c,
            'eStamp_Status__c should be updated');
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS, result.eSign_Status__c,
            'eSign_Status__c should be unchanged');
    }

    /**
     * @description setDocumentStatus with ACTION_INITIATE_REVOKEESIGN updates
     *              eSign_Status__c and leaves eStamp_Status__c untouched.
     */
    @IsTest
    public static void testSetDocumentStatus_ESign() {
        Document_Checklist__c docChecklist = new Document_Checklist__c();
        docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_COMPLETED;
        docChecklist.eSign_Status__c  = GlobalConstants.ESIGN_IN_PROGRESS;

        Test.startTest();
        Document_Checklist__c result = RevokeDocumentIntegrationHandler.setDocumentStatus(
            docChecklist, GlobalConstants.ESIGN_REVOKED,
            GlobalConstants.ACTION_INITIATE_REVOKEESIGN);
        Test.stopTest();

        System.assertEquals(GlobalConstants.ESIGN_REVOKED, result.eSign_Status__c,
            'eSign_Status__c should be updated');
        System.assertEquals(GlobalConstants.ESTAMP_COMPLETED, result.eStamp_Status__c,
            'eStamp_Status__c should be unchanged');
    }
}