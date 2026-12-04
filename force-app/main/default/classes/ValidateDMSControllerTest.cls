/**
** @author        Deepesh Bansal
** @date          06/04/2026
** @description   Test class for ValidateDMSController and NotifyMissingDMSIntegrationHandler
** Test class : ValidateDMSControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       06/04/2026       MT-15227    Initial Version
**
*/
@isTest
public class ValidateDMSControllerTest {

    private static final String INT_MASTER_NAME = GlobalConstants.FOS_FAILED_DMS_NOTIFICATION_API;
    private static final String MOCK_SUCCESS_RESPONSE = '{"status":"success","message":"Notification sent"}';
    private static final String MOCK_FAILURE_RESPONSE = '{"status":"failure","message":"Could not notify"}';

    // ─── Test Setup ──────────────────────────────────────────────────────────

    @testSetup
    public static void testSetup() {
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Application_Id__c = 'APP-DMS-TEST-001';
        oppList[0].Lead_Id__c = 'LEAD-DMS-001';
        insert oppList;

        List<Applicant__c> applicantList = TestDataFactory.createLoanApplicant(1, oppList[0].Id);
        insert applicantList;

        Document_Master__c docMaster = new Document_Master__c();
        docMaster.Document_Name__c = 'PAN Card';
        docMaster.Document_Id__c   = 'DM-DMS-TEST-001';
        insert docMaster;

        Integration_Master__c intMaster = new Integration_Master__c();
        intMaster.Name            = INT_MASTER_NAME;
        intMaster.Http_Method__c  = 'POST';
        intMaster.End_Point_URL__c = 'callout:APIGee_Credentials/fos/v1/missingDmsNotification';
        intMaster.Content_Type__c = 'application/json';
        insert intMaster;
    }

    // ─── Helper ──────────────────────────────────────────────────────────────

    /**
     * Creates Document_Checklist__c records linked to the given Opportunity.
     * @param oppId         Parent Opportunity Id
     * @param applicantId   Parent Applicant Id
     * @param docMasterId   Document Master Id
     * @param withGCP       Whether to populate GCP_Identifier__c
     * @param withDMS       Whether to populate DMS_Identifier__c
     * @param count         Number of records to create
     */
    private static List<Document_Checklist__c> buildChecklistRecords(
        Id oppId, Id applicantId, Id docMasterId,
        Boolean withGCP, Boolean withDMS, Integer count
    ) {
        List<Document_Checklist__c> checklists = new List<Document_Checklist__c>();
        for (Integer i = 0; i < count; i++) {
            Document_Checklist__c dc = new Document_Checklist__c();
            dc.Loan__c             = oppId;
            dc.Applicant__c        = applicantId;
            dc.Document_Master__c  = docMasterId;
            dc.Document_Name__c    = 'Test Doc ' + i;
            dc.Active__c           = true;
            dc.Content_Type__c     = 'application/pdf';
            if (withGCP) {
                dc.GCP_Identifier__c = 'GCP-ID-' + i;
            }
            if (withDMS) {
                dc.DMS_Identifier__c = 'DMS-ID-' + i;
            }
            checklists.add(dc);
        }
        return checklists;
    }

    // ─── validateDMS – success path (all have DMS) ───────────────────────────

    @isTest
    static void testValidateDMS_AllHaveDMSIdentifier_ReturnsSuccess() {
        Opportunity opp              = [SELECT Id FROM Opportunity Where Application_id__c = 'APP-DMS-TEST-001'LIMIT 1];
        Applicant__c applicant       = [SELECT Id FROM Applicant__c where Createddate = today LIMIT 1];
        Document_Master__c docMaster = [SELECT Id FROM Document_Master__c where Createddate = today LIMIT 1];

        List<Document_Checklist__c> checklists = buildChecklistRecords(
            opp.Id, applicant.Id, docMaster.Id, true, true, 2
        );
        insert checklists;

        Test.startTest();
        ValidateDMSController.DMSValidationResponse result =
            ValidateDMSController.validateDMS(opp.Id);
        Test.stopTest();

        System.assertEquals('success', result.status,
            'Status should be success when all GCP records have a DMS Identifier');
        System.assertEquals(0, result.missingDMSChecklists.size(),
            'Missing DMS list should be empty');
    }

    // ─── validateDMS – no checklists at all ──────────────────────────────────

    @isTest
    static void testValidateDMS_NoChecklistsWithGCP_ReturnsSuccess() {
        Opportunity opp              = [SELECT Id FROM Opportunity Where Application_id__c = 'APP-DMS-TEST-001'LIMIT 1];
        Applicant__c applicant       = [SELECT Id FROM Applicant__c where Createddate = today LIMIT 1];
        Document_Master__c docMaster = [SELECT Id FROM Document_Master__c where Createddate = today LIMIT 1];

        // Insert checklists WITHOUT GCP_Identifier__c; they should be ignored
        List<Document_Checklist__c> checklists = buildChecklistRecords(
            opp.Id, applicant.Id, docMaster.Id, false, false, 2
        );
        insert checklists;

        Test.startTest();
        ValidateDMSController.DMSValidationResponse result =
            ValidateDMSController.validateDMS(opp.Id);
        Test.stopTest();

        System.assertEquals('success', result.status,
            'Status should be success when there are no GCP-linked checklists');
        System.assertEquals(0, result.missingDMSChecklists.size(),
            'Missing DMS list should be empty');
    }

    // ─── validateDMS – failed path (missing DMS) with callout ────────────────

    @isTest
    static void testValidateDMS_SomeMissingDMSIdentifier_ReturnsFailed() {
        Opportunity opp              = [SELECT Id FROM Opportunity Where Application_id__c = 'APP-DMS-TEST-001'LIMIT 1];
        Applicant__c applicant       = [SELECT Id FROM Applicant__c where Createddate = today LIMIT 1];
        Document_Master__c docMaster = [SELECT Id FROM Document_Master__c where Createddate = today LIMIT 1];

        // 1 record with GCP + DMS, 2 records with GCP but no DMS
        List<Document_Checklist__c> checklists = buildChecklistRecords(
            opp.Id, applicant.Id, docMaster.Id, true, true, 1
        );
        checklists.addAll(buildChecklistRecords(
            opp.Id, applicant.Id, docMaster.Id, true, false, 2
        ));
        insert checklists;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = MOCK_SUCCESS_RESPONSE;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        ValidateDMSController.DMSValidationResponse result =
            ValidateDMSController.validateDMS(opp.Id);
        Test.stopTest();

        System.assertEquals('failed', result.status,
            'Status should be failed when some GCP records are missing a DMS Identifier');
        System.assertEquals(2, result.missingDMSChecklists.size(),
            'Missing DMS list should contain exactly 2 records');
    }

    // ─── validateDMS – failed path (all missing DMS) ─────────────────────────

    @isTest
    static void testValidateDMS_AllMissingDMSIdentifier_ReturnsFailed() {
        Opportunity opp              = [SELECT Id FROM Opportunity Where Application_id__c = 'APP-DMS-TEST-001'LIMIT 1];
        Applicant__c applicant       = [SELECT Id FROM Applicant__c where Createddate = today LIMIT 1];
        Document_Master__c docMaster = [SELECT Id FROM Document_Master__c where Createddate = today LIMIT 1];

        List<Document_Checklist__c> checklists = buildChecklistRecords(
            opp.Id, applicant.Id, docMaster.Id, true, false, 3
        );
        insert checklists;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = MOCK_SUCCESS_RESPONSE;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        ValidateDMSController.DMSValidationResponse result =
            ValidateDMSController.validateDMS(opp.Id);
        Test.stopTest();

        System.assertEquals('failed', result.status,
            'Status should be failed when all GCP records are missing a DMS Identifier');
        System.assertEquals(3, result.missingDMSChecklists.size(),
            'Missing DMS list should contain exactly 3 records');

        ValidateDMSController.DocumentChecklistDetail detail = result.missingDMSChecklists[0];
        System.assertNotEquals(null, detail.documentChecklistId, 'documentChecklistId should not be null');
        System.assertNotEquals(null, detail.gcpIdentifier, 'gcpIdentifier should not be null');
    }

    // ─── validateDMS – inactive checklists are excluded ──────────────────────

    @isTest
    static void testValidateDMS_InactiveChecklists_AreExcluded() {
        Opportunity opp              = [SELECT Id FROM Opportunity Where Application_id__c = 'APP-DMS-TEST-001'LIMIT 1];
        Applicant__c applicant       = [SELECT Id FROM Applicant__c where Createddate = today LIMIT 1];
        Document_Master__c docMaster = [SELECT Id FROM Document_Master__c where Createddate = today LIMIT 1];

        // Inactive record with GCP but no DMS – should be ignored
        Document_Checklist__c inactive = new Document_Checklist__c(
            Loan__c            = opp.Id,
            Applicant__c       = applicant.Id,
            Document_Master__c = docMaster.Id,
            Document_Name__c   = 'Inactive Doc',
            Active__c          = false,
            Content_Type__c    = 'application/pdf',
            GCP_Identifier__c  = 'GCP-INACTIVE'
        );
        insert inactive;

        Test.startTest();
        ValidateDMSController.DMSValidationResponse result =
            ValidateDMSController.validateDMS(opp.Id);
        Test.stopTest();

        System.assertEquals('success', result.status,
            'Inactive checklists should not contribute to failure status');
    }

    // ─── NotifyMissingDMSIntegrationHandler – sendNotification success ───────

    @isTest
    static void testSendNotification_SuccessResponse() {
        Opportunity opp = [SELECT Id FROM Opportunity Where Application_id__c = 'APP-DMS-TEST-001'LIMIT 1];

        NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest request =
            new NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest(
                'APP-DMS-TEST-001',
                'LEAD-DMS-001',
                'CUST-001',
                new List<NotifyMissingDMSIntegrationHandler.DocumentDetail>{
                    new NotifyMissingDMSIntegrationHandler.DocumentDetail('GCP-001', 'CL-001')
                }
            );

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = MOCK_SUCCESS_RESPONSE;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        IntegrationUtility.ResponseWrapper result =
            NotifyMissingDMSIntegrationHandler.sendNotification(opp.Id, request);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(200, result.statusCode, 'Status code should be 200');
        System.assertEquals(true, result.isSuccess, 'isSuccess should be true for status=success response');
    }

    // ─── NotifyMissingDMSIntegrationHandler – sendNotification failure response

    @isTest
    static void testSendNotification_FailureResponse() {
        Opportunity opp = [SELECT Id FROM Opportunity Where Application_id__c = 'APP-DMS-TEST-001'LIMIT 1];
        NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest request =
            new NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest(
                'APP-DMS-TEST-001',
                'LEAD-DMS-001',
                'CUST-001',
                new List<NotifyMissingDMSIntegrationHandler.DocumentDetail>{
                    new NotifyMissingDMSIntegrationHandler.DocumentDetail('GCP-002', 'CL-002')
                }
            );

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = MOCK_FAILURE_RESPONSE;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        IntegrationUtility.ResponseWrapper result =
            NotifyMissingDMSIntegrationHandler.sendNotification(opp.Id, request);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertNotEquals(true, result.isSuccess,
            'isSuccess should NOT be true when API returns status=failure');
    }

    // ─── NotifyMissingDMSIntegrationHandler – sendNotification non-200 status

    @isTest
    static void testSendNotification_Non200StatusCode() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest request =
            new NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest(
                'APP-DMS-TEST-001', 'LEAD-DMS-001', 'CUST-001',
                new List<NotifyMissingDMSIntegrationHandler.DocumentDetail>()
            );

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response   = '{"error":"Internal Server Error"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        IntegrationUtility.ResponseWrapper result =
            NotifyMissingDMSIntegrationHandler.sendNotification(opp.Id, request);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertNotEquals(true, result.isSuccess,
            'isSuccess should not be true for a non-200 response');
    }

    // ─── NotifyMissingDMSIntegrationHandler – deferDML + performDML ──────────

    @isTest
    static void testSendNotification_DeferDML_AndPerformDML() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest request =
            new NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest(
                'APP-DMS-TEST-001', 'LEAD-DMS-001', 'CUST-001',
                new List<NotifyMissingDMSIntegrationHandler.DocumentDetail>{
                    new NotifyMissingDMSIntegrationHandler.DocumentDetail('GCP-DEFER', 'CL-DEFER')
                }
            );

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = MOCK_SUCCESS_RESPONSE;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        NotifyMissingDMSIntegrationHandler.deferDML();
        IntegrationUtility.ResponseWrapper result =
            NotifyMissingDMSIntegrationHandler.sendNotification(opp.Id, request);
        NotifyMissingDMSIntegrationHandler.performDML();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null when deferred DML is used');
    }

    // ─── NotifyMissingDMSIntegrationHandler – no Integration Master ──────────

    @isTest
    static void testSendNotification_NoIntegrationMaster_ReturnsNull() {
        // Delete the integration master so the handler finds an empty list
        Integration_Master__c intMaster = [
            SELECT Id FROM Integration_Master__c WHERE Name = :INT_MASTER_NAME LIMIT 1
        ];
        delete intMaster;

        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest request =
            new NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest(
                'APP-DMS-TEST-001', 'LEAD-DMS-001', 'CUST-001',
                new List<NotifyMissingDMSIntegrationHandler.DocumentDetail>()
            );

        Test.startTest();
        IntegrationUtility.ResponseWrapper result =
            NotifyMissingDMSIntegrationHandler.sendNotification(opp.Id, request);
        Test.stopTest();

        System.assertEquals(null, result,
            'Response should be null when no Integration Master record exists');
    }

    // ─── NotifyMissingDMSIntegrationHandler – generateRequest ────────────────

    @isTest
    static void testGenerateRequest_WithValidString_ReturnsList() {
        NotifyMissingDMSIntegrationHandler handler = new NotifyMissingDMSIntegrationHandler();
        String jsonPayload = '{"loanApplicationId":"APP-001"}';

        Test.startTest();
        List<Object> result = handler.generateRequest(new List<Object>{ jsonPayload });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Result should contain exactly one element');
        System.assertEquals(jsonPayload, (String) result.get(0),
            'Result element should match the original JSON string');
    }

    @isTest
    static void testGenerateRequest_WithNullList_ReturnsNull() {
        NotifyMissingDMSIntegrationHandler handler = new NotifyMissingDMSIntegrationHandler();

        Test.startTest();
        List<Object> result = handler.generateRequest(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Result should be null for a null input list');
    }

    @isTest
    static void testGenerateRequest_WithEmptyList_ReturnsNull() {
        NotifyMissingDMSIntegrationHandler handler = new NotifyMissingDMSIntegrationHandler();

        Test.startTest();
        List<Object> result = handler.generateRequest(new List<Object>());
        Test.stopTest();

        System.assertEquals(null, result, 'Result should be null for an empty input list');
    }

    @isTest
    static void testGenerateRequest_WithNonStringElement_ReturnsNull() {
        NotifyMissingDMSIntegrationHandler handler = new NotifyMissingDMSIntegrationHandler();

        Test.startTest();
        List<Object> result = handler.generateRequest(new List<Object>{ 12345 });
        Test.stopTest();

        System.assertEquals(null, result,
            'Result should be null when the list contains a non-String element');
    }

    // ─── Wrapper class coverage ───────────────────────────────────────────────

    @isTest
    static void testWrapperClasses() {
        // NotifyMissingDMSRequest
        List<NotifyMissingDMSIntegrationHandler.DocumentDetail> docs =
            new List<NotifyMissingDMSIntegrationHandler.DocumentDetail>{
                new NotifyMissingDMSIntegrationHandler.DocumentDetail('GCP-W1', 'CL-W1'),
                new NotifyMissingDMSIntegrationHandler.DocumentDetail('GCP-W2', 'CL-W2')
            };

        NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest req =
            new NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest(
                'APP-W001', 'LEAD-W001', 'CUST-W001', docs
            );

        System.assertEquals('APP-W001',  req.loanApplicationId, 'loanApplicationId mismatch');
        System.assertEquals('LEAD-W001', req.leadId,            'leadId mismatch');
        System.assertEquals('CUST-W001', req.customerId,        'customerId mismatch');
        System.assertEquals(2,           req.documents.size(),  'documents size mismatch');
        System.assertEquals('GCP-W1',    docs[0].gcpIdentifier, 'gcpIdentifier mismatch');
        System.assertEquals('CL-W1',     docs[0].checklistId,   'checklistId mismatch');

        // DMSValidationResponse
        ValidateDMSController.DMSValidationResponse resp = new ValidateDMSController.DMSValidationResponse();
        resp.status = 'success';
        resp.missingDMSChecklists = new List<ValidateDMSController.DocumentChecklistDetail>();
        System.assertEquals('success', resp.status, 'Status mismatch');
        System.assertNotEquals(null, resp.missingDMSChecklists, 'missingDMSChecklists should not be null');
    }
}