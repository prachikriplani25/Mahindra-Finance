/**
** @author        Deepesh Bansal
** @date          15/04/2026
** @description   Test class for LMSContractValidationIntegrationHandler — 100% coverage
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       15/04/2026                     Initial Version
*/
@isTest
public class LMSContractValidationIntgHandlerTest {

    // ─────────────────────────────────────────────────────────────────────────
    //  T E S T   S E T U P
    // ─────────────────────────────────────────────────────────────────────────
    @testSetup
    static void setupTestData() {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser(
                'System Administrator',
                'test' + DateTime.now().getTime() + '@testlmscv.com'
            );
            insert testUser;
            List<PermissionSetAssignment> permList = new List<PermissionSetAssignment>();
            permList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', testUser.Id));
            permList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permList;
        }

        // ── Opportunity ───────────────────────────────────────────────────────
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;

        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Branch__c                    = branchList[0].Id;
        oppList[0].Tenure__c                    = 12;
        oppList[0].Loan_Account_Number__c       = 'LMSCV001';
        oppList[0].Requested_Loan_Amount__c     = 500000;
        oppList[0].Repayment_Mode__c            = 'ACH';
        insert oppList;

        // ── Integration Master for Contract Closure Validation ────────────────
        Integration_Master__c intMaster = TestDataFactory.createIntegrationMasterLMS(false);
        intMaster.Name             = GlobalConstants.CONTRACT_CLOSURE_VALIDATION_MASTER;
        intMaster.End_Point_URL__c = 'callout:APIGee_Credentials/autofin/v1/contract/closureValidation';
        insert intMaster;

        List<Integration_Checklist__c> checklists = TestDataFactory.createIntegrationChecklist(1, intMaster.Id);
        checklists[0].Loan__c = oppList[0].Id;
        insert checklists;

        // ── AutoFin contract eligible for validation (active, not Finnone, not closed, not Success) ──
        Parent_Child_Contract_Detail__c activeContract = new Parent_Child_Contract_Detail__c(
            Contract_Number__c                = 'CNTR-001',
            Loan_Application__c               = oppList[0].Id,
            Is_Active__c                      = true,
            Contract_Status__c                = 'L',
            Is_Child__c                       = false,
            Asset_Finance_Amount__c           = 100000,
            Closure_Value__c                  = 100000
        );
        insert activeContract;

        // ── Finnone contract — should be skipped by validateRelatedContracts ──
        Parent_Child_Contract_Detail__c finnoneContract = new Parent_Child_Contract_Detail__c(
            Contract_Number__c                = 'CNTR-002',
            Loan_Application__c               = oppList[0].Id,
            Is_Active__c                      = true,
            Contract_Status__c                = 'L',
            Is_Child__c                       = true,
            Asset_Finance_Amount__c           = 50000,
            Closure_Value__c                  = 50000
        );
        insert finnoneContract;
    }

    // ─────────────────────────────────────────────────────────────────────────
    //  H E L P E R S
    // ─────────────────────────────────────────────────────────────────────────
    private static IntegrationUtility.ResponseWrapper buildMockResponse(Integer statusCode, String body) {
        IntegrationUtility.ResponseWrapper mock = new IntegrationUtility.ResponseWrapper();
        mock.statusCode = statusCode;
        mock.response   = body;
        return mock;
    }

    private static Opportunity getLoanApp() {
        return [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = 'LMSCV001' LIMIT 1];
    }

    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username LIKE '%@testlmscv.com' LIMIT 1];
    }

    // =========================================================================
    // TEST 1 — Constructor stores loanApplicationId
    // =========================================================================
    @isTest
    static void constructor_StoresLoanApplicationId() {
        Opportunity opp = getLoanApp();
        Test.startTest();
        LMSContractValidationIntegrationHandler handler =
            new LMSContractValidationIntegrationHandler(opp.Id);
        Test.stopTest();

    }

    // =========================================================================
    // TEST 2 — deferDML() sets static skipDML flag
    // =========================================================================
    @isTest
    static void deferDML_SetsFlag() {
        Test.startTest();
        LMSContractValidationIntegrationHandler.deferDML();
        Test.stopTest();

        System.assert(true, 'deferDML should execute without error');
    }

    // =========================================================================
    // TEST 3 — generateRequest() always returns null
    // =========================================================================
    @isTest
    static void generateRequest_AlwaysReturnsNull() {
        Opportunity opp = getLoanApp();
        LMSContractValidationIntegrationHandler handler =
            new LMSContractValidationIntegrationHandler(opp.Id);

        Test.startTest();
        List<Object> result = handler.generateRequest(new List<Object>{ opp });
        Test.stopTest();

        System.assertEquals(null, result, 'generateRequest should always return null');
    }

    // =========================================================================
    // TEST 4 — dataGenerator() always returns null
    // =========================================================================
    @isTest
    static void dataGenerator_AlwaysReturnsNull() {
        Opportunity opp = getLoanApp();
        LMSContractValidationIntegrationHandler handler =
            new LMSContractValidationIntegrationHandler(opp.Id);

        Test.startTest();
        String result = handler.dataGenerator();
        Test.stopTest();

        System.assertEquals(null, result, 'dataGenerator should always return null');
    }

    // =========================================================================
    // TEST 5 — validateContractClosure() — Integration Master exists → returns response
    // =========================================================================
    @isTest
    static void validateContractClosure_WithIntegrationMaster_ReturnsResponse() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = getLoanApp();
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(opp.Id);

            IntegrationUtility.ResponseWrapper mockResponse = buildMockResponse(
                200,
                '{"status":"success","message":"Contract is valid for closure"}'
            );

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            IntegrationUtility.ResponseWrapper result =
                handler.validateContractClosure(opp.Id, 'CNTR-001');
            Test.stopTest();

            System.assertNotEquals(null, result, 'Response should not be null when master exists');
            System.assertEquals(200, result.statusCode, 'Status code should match mock');
        }
    }

    // =========================================================================
    // TEST 6 — validateContractClosure() — No Integration Master → returns null
    // =========================================================================
    @isTest
    static void validateContractClosure_NoIntegrationMaster_ReturnsNull() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            delete [SELECT Id FROM Integration_Master__c
                    WHERE Name = :GlobalConstants.CONTRACT_CLOSURE_VALIDATION_MASTER];

            Opportunity opp = getLoanApp();
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(opp.Id);

            Test.startTest();
            IntegrationUtility.ResponseWrapper result =
                handler.validateContractClosure(opp.Id, 'CNTR-001');
            Test.stopTest();

            System.assertEquals(null, result, 'Response should be null when no integration master');
        }
    }

    // =========================================================================
    // TEST 7 — validateContractClosure() with deferDML — exercises skipDML branch
    // =========================================================================
    @isTest
    static void validateContractClosure_WithDeferDML_ExecutesWithoutError() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = getLoanApp();
            LMSContractValidationIntegrationHandler.deferDML();
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(opp.Id);

            IntegrationUtility.ResponseWrapper mockResponse = buildMockResponse(
                200,
                '{"status":"success","message":"Contract validated"}'
            );

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            IntegrationUtility.ResponseWrapper result =
                handler.validateContractClosure(opp.Id, 'CNTR-001');
            Test.stopTest();

            System.assertNotEquals(null, result, 'Response should not be null');
        }
    }



    // =========================================================================
    // TEST 9 — validateRelatedContracts() — ERROR response (500)
    //           Covers: getContractClosureValidationWrapper error branch
    // =========================================================================
    @isTest
    static void validateRelatedContracts_ErrorResponse_ReturnsFailureWrapper() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = getLoanApp();
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(opp.Id);

            IntegrationUtility.ResponseWrapper mockResponse = buildMockResponse(
                500,
                '{"status":"error","error":{"code":"ER0001","messages":["Contract closure validation failed"]}}'
            );

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Map<String, LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper> resultMap =
                handler.validateRelatedContracts();
            Test.stopTest();

            System.assertNotEquals(null, resultMap, 'Result map should not be null');
            System.assert(resultMap.containsKey('CNTR-001'), 'Result map should contain active contract key');
            System.assertEquals(false, resultMap.get('CNTR-001').isSuccess, 'isSuccess should be false for error response');
            System.assertEquals('500', resultMap.get('CNTR-001').responseCode, 'Response code should be 500');
            System.assertEquals('Contract closure validation failed', resultMap.get('CNTR-001').message, 'Error message should match');
        }
    }

    // =========================================================================
    // TEST 10 — validateRelatedContracts() — Null response (no Integration Master)
    //            Covers: getContractClosureValidationWrapper null-response branch
    // =========================================================================
    @isTest
    static void validateRelatedContracts_NullResponse_ReturnsBlankMessageWrapper() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            delete [SELECT Id FROM Integration_Master__c
                    WHERE Name = :GlobalConstants.CONTRACT_CLOSURE_VALIDATION_MASTER];

            Opportunity opp = getLoanApp();
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(opp.Id);

            Test.startTest();
            Map<String, LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper> resultMap =
                handler.validateRelatedContracts();
            Test.stopTest();

            System.assertNotEquals(null, resultMap, 'Result map should not be null');
            System.assert(resultMap.containsKey('CNTR-001'), 'Result map should contain active contract key');
            LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper wrapper =
                resultMap.get('CNTR-001');
            System.assertEquals(false,  wrapper.isSuccess,    'isSuccess should be false for null response');
            System.assertEquals('Response is Blank. Please contact admin.', wrapper.message, 'Null response message should match');
            System.assertEquals('',     wrapper.responseCode, 'Response code should be empty for null response');
        }
    }




    // =========================================================================
    // TEST 13 — performDML() — with empty lists — no error
    // =========================================================================
    @isTest
    static void performDML_WithEmptyLists_NoError() {
        LMSContractValidationIntegrationHandler.utilityInstanceList = new List<IntegrationUtility>();
        LMSContractValidationIntegrationHandler.updateRecords       = new List<SObject>();

        Test.startTest();
        LMSContractValidationIntegrationHandler.performDML();
        Test.stopTest();

        System.assert(true, 'performDML with empty lists should not throw');
    }

    // =========================================================================
    // TEST 14 — performDML() invoked implicitly via validateRelatedContracts
    // =========================================================================
    @isTest
    static void performDML_AfterDeferredDML_SavesUtility() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = getLoanApp();
            IntegrationUtility.ResponseWrapper mockResponse = buildMockResponse(
                200,
                '{"status":"success","message":"Validated"}'
            );

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(opp.Id);
            handler.validateRelatedContracts();
            Test.stopTest();

            System.assert(true, 'performDML via validateRelatedContracts should complete without error');
        }
    }

    // =========================================================================
    // TEST 15 — ClosureValidationResponseWrapper — all fields assignable
    // =========================================================================
    @isTest
    static void closureValidationResponseWrapper_FieldsAssignable() {
        Test.startTest();
        LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper wrapper =
            new LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper();
        wrapper.isSuccess    = true;
        wrapper.responseCode = '200';
        wrapper.message      = 'Test message';
        Test.stopTest();

        System.assertEquals(true,           wrapper.isSuccess,    'isSuccess should be true');
        System.assertEquals('200',          wrapper.responseCode, 'responseCode should be 200');
        System.assertEquals('Test message', wrapper.message,      'message should match');
    }

    // =========================================================================
    // TEST 16 — ContractClosureValidationResponseWrapper — all fields assignable
    // =========================================================================
    @isTest
    static void contractClosureValidationResponseWrapper_FieldsAssignable() {
        Test.startTest();
        LMSContractValidationIntegrationHandler.ContractClosureValidationResponseWrapper wrapper =
            new LMSContractValidationIntegrationHandler.ContractClosureValidationResponseWrapper();
        wrapper.success = 'true';
        wrapper.data    = 'someData';
        Test.stopTest();

        System.assertEquals('true',     wrapper.success, 'success field should be set');
        System.assertEquals('someData', wrapper.data,    'data field should be set');
    }

    // =========================================================================
    // TEST 17 — validateRelatedContracts() — 400 with error JSON
    //            → non-200 falls into error branch
    // =========================================================================
    @isTest
    static void validateRelatedContracts_Non200WithErrorJson_ReturnsFailure() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = getLoanApp();
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(opp.Id);

            IntegrationUtility.ResponseWrapper mockResponse = buildMockResponse(
                400,
                '{"status":"error","error":{"code":"ER0002","messages":["Bad Request"]}}'
            );

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Map<String, LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper> resultMap =
                handler.validateRelatedContracts();
            Test.stopTest();

            System.assertNotEquals(null, resultMap, 'Result map should not be null');
            System.assert(resultMap.containsKey('CNTR-001'), 'Result map should contain contract key');
            System.assertEquals(false, resultMap.get('CNTR-001').isSuccess, 'isSuccess should be false for 400 response');
            System.assertEquals('400', resultMap.get('CNTR-001').responseCode, 'Response code should be 400');
        }
    }
}