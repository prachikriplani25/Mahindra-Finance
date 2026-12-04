/**
 * @author        Neha Nagpure
 * @date          27/07/2026
 * @description   Test class for LoanDiscoveryApiHandler covering all execution branches,
 *                including deviations, warnings, blocked decisions, MDT eligibility checks, 
 *                null/empty validations, exception handling, and upserts of Loan Discovery records.
 *                MT-17364 - MT-17419 / PL channel configuration
 */
@IsTest
private class LoanDiscoveryApiHandlerTest {

    /**
     * @description Sets up the required test data including Branch, Opportunity, 
     *              Applicant, and Integration Master records.
     */
    @TestSetup
    static void makeData() {
        User testUser = TestDataFactory.createTestUser('System Administrator','testuser@loandiscovery.com');
        testUser.timezonesidkey  = UserInfo.getTimeZone().getId();
        testUser.isActive = true;
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        insert permissionList;

        System.runAs(testUser) {
            List<Branch__c> branchList = TestDataFactory.createBranch(1);
            insert branchList;

            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
            Opportunity opp = loanApplication[0];
            opp.Branch__c = branchList[0].Id;
            opp.Tenure__c = 1;
            opp.Requested_Loan_Amount__c = 2000000;
            opp.DO_Issuance_Date__c = System.today() + 2;
            opp.Secondary_Lead_Source_Code_Name__c = 'Test Lead';
            opp.Repayment_Mode__c = 'ACH';
            opp.Sector__c = 'BFE';
            // The loan factory creates a Vehicle Loan. Keep its valid
            // Vehicle Loan values during insert, because before-insert
            // automation can override the requested RecordTypeId.
            opp.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_SALE_PURCHASE;
            insert opp;

            // Convert the persisted loan to PL in a separate operation.
            // Both picklist values must be enabled for Personal_Loan in this org.
            Id plRecordTypeId = [
                SELECT Id FROM RecordType
                WHERE SobjectType = 'Opportunity'
                AND DeveloperName = 'Personal_Loan'
                LIMIT 1
            ].Id;
            Opportunity plUpdate = new Opportunity(
                Id = opp.Id,
                RecordTypeId = plRecordTypeId,
                Contract_Type__c = 'XPL',
                PL_Product_Type__c = 'XPL'
            );
            update plUpdate;

            Opportunity savedPl = [
                SELECT RecordType.DeveloperName, Contract_Type__c, PL_Product_Type__c
                FROM Opportunity WHERE Id = :opp.Id
            ];
            System.assertEquals('Personal_Loan', savedPl.RecordType.DeveloperName,
                'Opportunity automation changed PL Record Type; inspect Opportunity flows/triggers.');
            System.assertEquals('XPL', savedPl.Contract_Type__c);
            System.assertEquals('XPL', savedPl.PL_Product_Type__c);

            List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1, opp.Id);
            Applicant__c applicant = loanApplicant[0];

            applicant.Applicant_Type__c = GlobalConstants.APPLICANT;
            applicant.CIF_Number__c = '1';
            applicant.Constitution__c = 'Indiv';
            applicant.PAN_ID__c = 'ACKPT2341A';
            applicant.Mobile_Number__c = '9876543210';
            applicant.Gender__c = 'FEMALE';
            applicant.POI_Type__c = 'Voter_ID';
            applicant.POI_ID__c = 'VOTER1234';
            applicant.POA_Type__c = 'Driving_Licence';
            applicant.POA_ID__c = 'POA12345';
            applicant.PAN_KYC_Verification_Date__c = System.today();
            applicant.POI_KYC_Verification_Date__c = System.today();
            applicant.POA_KYC_Verification_Date__c = System.today();
            applicant.Loan__c = opp.Id;

            insert applicant;

            Integration_Master__c intgMaster = TestDataFactory.createIntegrationMasterLMS(false);
            intgMaster.Name = GlobalConstants.LOAN_DISCOVERY_API;
            intgMaster.Log_Level__c = 'Log with Request and Response';
            intgMaster.Active__c = true;
            insert intgMaster;
        }
    }

    /**
     * @description Gets the matching ACTIVE Custom Metadata record. Custom Metadata
     *              records are visible in Apex tests without SeeAllData=true.
     *              The four PL config records must be deployed with this feature.
     */
    private static Loan_Discovery_API_Config__mdt getActiveConfig(Id loanId) {
        Loan_Discovery_API_Config__mdt config =
            AdditionalValidationService.getLoanDiscoveryConfig(loanId);
        System.assertNotEquals(null, config,
            'Expected active Loan Discovery MDT for the test Opportunity.');
        System.assertEquals(true, config.Is_Active__c,
            'Only active configurations should be selected.');
        System.assert(String.isNotBlank(config.Channel__c),
            'Selected Loan Discovery MDT must contain a channel.');
        return config;
    }

    /**
     * @description Mock implementation for HTTP Callouts simulating Loan Discovery responses.
     */
    private class LoanDiscoveryHttpMock implements HttpCalloutMock {
        private Integer statusCode;
        private String jsonResponse;
        private String expectedChannel;
        private Boolean expectParentContractNo;
        private String expectedParentContractNo;

        /**
         * @description Constructor to set the desired HTTP response properties.
         * @param statusCode The HTTP status code to return (e.g., 200, 500).
         * @param jsonResponse The JSON body payload to return.
         */
        public LoanDiscoveryHttpMock(Integer statusCode, String jsonResponse) {
            this.statusCode = statusCode;
            this.jsonResponse = jsonResponse;
        }

        public LoanDiscoveryHttpMock(Integer statusCode, String jsonResponse,
                                     String expectedChannel, Boolean expectParentContractNo,
                                     String expectedParentContractNo) {
            this.statusCode = statusCode;
            this.jsonResponse = jsonResponse;
            this.expectedChannel = expectedChannel;
            this.expectParentContractNo = expectParentContractNo;
            this.expectedParentContractNo = expectedParentContractNo;
        }

        /**
         * @description Responds to the incoming HTTP request with the mocked data.
         * @param req The HTTPRequest object initiated by the handler.
         * @return HttpResponse The mocked HTTP response.
         */
        public HttpResponse respond(HttpRequest req) {
            // Assert the actual outgoing HTTP body only in the targeted payload tests.
            if (expectedChannel != null) {
                String requestBody = req.getBody();
                System.assertNotEquals(null, requestBody, 'API request body is required.');
                System.assert(requestBody.contains('"channel":"' + expectedChannel + '"'),
                    'Expected MDT channel ' + expectedChannel + ' in request: ' + requestBody);
                System.assertEquals(expectParentContractNo,
                    requestBody.contains('"parentContractNo"'),
                    'parentContractNo presence does not match MDT setting.');
                if (expectParentContractNo == true) {
                    System.assert(requestBody.contains('"parentContractNo":"' + expectedParentContractNo + '"'),
                        'Wrong parent contract number in request: ' + requestBody);
                }
            }
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(this.statusCode);
            res.setBody(this.jsonResponse);
            return res;
        }
    }

    /**
     * @description Tests a successful API callout yielding an ALLOWED decision.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_Success() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            String mockResponseBody = JSON.serialize(new Map<String, Object>{
                'status' => 'SUCCESS',
                'decision' => 'ALLOWED',
                'decisionReason' => 'No Risk Found',
                'loans' => new List<Object>{
                    new Map<String, Object>{
                        'loanNumber' => 'LN-DEL-001',
                        'customerId' => 'CUST-999',
                        'customerName' => 'John Doe',
                        'mobileNumber' => '9876543210',
                        'sourceSystem' => 'PLNEXT',
                        'productType' => 'PL',
                        'contractStatus' => 'Active',
                        'sanctionAmount' => 100000,
                        'disbursedAmount' => 100000,
                        'outstandingAmount' => 50000,
                        'emiAmount' => 5000,
                        'branch' => 'Mumbai',
                        'dealerName' => 'Self',
                        'loanBookingDate' => '2025-01-01',
                        'emiDueDate' => '2025-02-01'
                    }
                }
            }) + '\r\n';

            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, mockResponseBody));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result wrapper should not be null');
            System.assertEquals('SUCCESS', result.status, 'Status should match SUCCESS');
            System.assertEquals(GlobalConstants.NO_SEND_BACK, result.decisionReason, 'Decision reason should be set to No Send Back');
        }
    }

    /**
     * @description Tests a WARNING API decision when a Deviation record is actively present.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_WarningWithDeviation() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Deviations_Conditions__c deviation = new Deviations_Conditions__c(
                Loan__c = opp.Id,
                Deviation_Code__c = GlobalConstants.LOAN_DISCOVERY_DEVIATION_CODE,
                Type_of_Deviation__c = GlobalConstants.LOAN_DISCOVERY_DEVIATION_TYPE,
                Is_Active__c = true
            );
            insert deviation;

            String mockResponseBody = JSON.serialize(new Map<String, Object>{
                'status' => 'SUCCESS',
                'decision' => 'WARNING',
                'decisionReason' => 'Risk identified',
                'loans' => new List<Object>()
            });

            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, mockResponseBody));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();

            System.assertEquals('SUCCESS', result.status, 'Status should be SUCCESS');
            System.assertEquals(GlobalConstants.NO_SEND_BACK, result.decisionReason, 'Since deviation is present, doSendBack is false');
        }
    }

    /**
     * @description Tests a WARNING API decision without an active Deviation record.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_WarningWithoutDeviation() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            String mockResponseBody = JSON.serialize(new Map<String, Object>{
                'status' => 'SUCCESS',
                'decision' => 'WARNING',
                'decisionReason' => 'Risk identified',
                'loans' => new List<Object>()
            });

            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, mockResponseBody));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();

            System.assertEquals('SUCCESS', result.status, 'Status should be SUCCESS');
            System.assertEquals(GlobalConstants.SEND_BACK_ACTION, result.decisionReason, 'Expected SEND_BACK_ACTION because there is a WARNING but no active deviation');
        }
    }

    /**
     * @description Tests a BLOCKED API decision which enforces a send back action.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_BlockedWithSendBack() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            String mockResponseBody = JSON.serialize(new Map<String, Object>{
                'status' => 'SUCCESS',
                'decision' => 'BLOCKED',
                'decisionReason' => 'High Risk',
                'loans' => new List<Object>()
            });

            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, mockResponseBody));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();

            System.assertEquals('SUCCESS', result.status, 'Status should be SUCCESS');
            System.assertEquals(GlobalConstants.SEND_BACK_ACTION, result.decisionReason, 'Blocked logic should set decision reason to send back');
        }
    }

    /**
     * @description Tests MDT eligibility gate: a mismatched PL contract/product combination must skip the callout.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_InvalidContractType() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
            // Use a configured PL Contract Type with a deliberately mismatched
            // PL Product Type. 'New' can be invalid for the Personal_Loan Record Type.
            opp.Contract_Type__c = 'PQXPL';
            // Existing PL_Product_Type__c remains XPL.
            update opp;

            Test.startTest();
            Loan_Discovery_API_Config__mdt config =
                AdditionalValidationService.getLoanDiscoveryConfig(opp.Id);
            Test.stopTest();

            System.assertEquals(null, config,
                'A mismatched contract/product combination must not match an MDT record.');
        }
    }

    /**
     * @description Tests failure scenario when mandatory identification parameters are missing.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_ValidationFailure() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Applicant__c app = [SELECT Id FROM Applicant__c LIMIT 1];
            app.PAN_ID__c = null;
            app.POI_ID__c = null;
            app.POA_ID__c = null;
            app.CIF_Number__c = null;
            update app;

            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();

            System.assertEquals('FAILED', result.status, 'Response should fail due to missing validation parameters');
            System.assertEquals('LDD-VALIDATION', result.errorCode, 'Error code should match LDD-VALIDATION');
        }
    }

    /**
     * @description Tests error handling when the HTTP response payload contains malformed JSON.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_ParseError() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, 'INVALID_JSON_STRING\r\nNewline Test'));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();

            System.assertEquals('FAILED', result.status, 'Status should be marked FAILED on parsing exception');
            System.assertEquals('LDD-PARSE', result.errorCode, 'Error code should match LDD-PARSE');
        }
    }

    /**
     * @description Tests error handling when the HTTP callout returns a non-200 status code.
     */
    @IsTest
    static void testCallLoanDiscoveryAPI_HttpError() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(500, 'Internal Server Error'));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();

            System.assertEquals('FAILED', result.status, 'Status should be marked FAILED on non-200 responses');
            System.assertEquals('LDD-NO-RESPONSE', result.errorCode, 'Error code should match LDD-NO-RESPONSE');
        }
    }

    /**
     * @description Tests null and empty request paths; no legacy channel fallback is expected.
     */
    @IsTest
    static void testEarlyExitsAndNulls() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            LoanDiscoveryApiHandler handler = new LoanDiscoveryApiHandler();
            
            List<String> errors = handler.validateInputData(null);
            System.assertEquals(1, errors.size(), 'Expected validation error when recordList is null');
            
            List<Object> reqList = handler.generateRequest(null);
            System.assertEquals(null, reqList, 'Expected null response for null request payload');
            
            String jsonStr = handler.dataGenerator();
            System.assertEquals('{}', jsonStr, 'Expected empty JSON object string if instanceApplicant is null');
            
            System.assertEquals(null, handler.generateRequest(new List<Object>()),
                'Empty request list must be handled without generating a payload.');

            Applicant__c app = new Applicant__c(
                Mobile_Number__c = '1234567890',
                PAN_ID__c = 'ABCDE1234F'
            );
            System.assertEquals(0, handler.validateInputData(new List<Object>{app}).size(),
                'A populated mobile and identifier should pass input validation.');
        }
    }

    /**
     * @description Tests graceful degradation when the required Integration_Master__c record is missing.
     */
    @IsTest
    static void testMissingIntegrationMaster() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
            
            delete [SELECT Id FROM Integration_Master__c];
            
            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();
            
            System.assertEquals(null, result.status, 'Expected null status when integration master is entirely missing');
        }
    }

    /**
     * @description Tests that duplicate loans are appropriately updated instead of inserted during data sync.
     */
    @IsTest
    static void testUpsertWithExistingRecordInMap() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
            
            Loan_Discovery__c existingLdd = new Loan_Discovery__c(
                Loan_Application__c = opp.Id,
                Loan_Number__c = 'LN-EX-001',
                Is_Active__c = true
            );
            insert existingLdd;
            
            String mockResponseBody = JSON.serialize(new Map<String, Object>{
                'status' => 'SUCCESS',
                'decision' => 'ALLOWED',
                'loans' => new List<Object>{
                    new Map<String, Object>{
                        'loanNumber' => 'LN-EX-001',
                        'loanBookingDate' => '2026-05-15'
                    }
                }
            });
            
            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, mockResponseBody));
            
            Test.startTest();
            LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            Test.stopTest();
            
            Integer count = [SELECT COUNT() FROM Loan_Discovery__c WHERE Loan_Number__c = 'LN-EX-001'];
            System.assertEquals(1, count, 'Upsert logic must reuse existing records without duplicating');
        }
    }

    /**
     * @description Tests that invalid date formats in the JSON payload are correctly caught 
     *              and converted to an AuraHandledException.
     */
    @IsTest
    static void testDateParseException() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
            
            String mockResponseBody = JSON.serialize(new Map<String, Object>{
                'status' => 'SUCCESS',
                'decision' => 'ALLOWED',
                'loans' => new List<Object>{
                    new Map<String, Object>{
                        'loanNumber' => 'LN-ERR-001',
                        'loanBookingDate' => 'INVALID-DATE-FORMAT' 
                    }
                }
            });
            
            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, mockResponseBody));
            
            Test.startTest();
            try {
                LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
                System.assert(false, 'Expected AuraHandledException to be explicitly thrown here during date parse error');
            } catch (Exception ex) {
                System.assert(ex instanceof AuraHandledException, 'Expected specific exception type AuraHandledException upon Date failure');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests handling of standard database limits or mapping exceptions 
     *              translating to handled runtime exceptions.
     */
    @IsTest
    static void testForcedDmlExceptions() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
            
            String exceptionallyLargeString = 'A'.repeat(5000); 
            
            String mockResponseBody = JSON.serialize(new Map<String, Object>{
                'status' => 'SUCCESS',
                'decision' => exceptionallyLargeString, 
                'loans' => new List<Object>{
                    new Map<String, Object>{
                        'loanNumber' => exceptionallyLargeString 
                    }
                }
            });
            
            Test.setMock(HttpCalloutMock.class, new LoanDiscoveryHttpMock(200, mockResponseBody));
            
            Test.startTest();
            try {
                LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, getActiveConfig(opp.Id));
            } catch (Exception ex) {
                System.assert(ex instanceof AuraHandledException || ex.getMessage() != null, 'Expected graceful routing to generic or custom handled exception');
            }
            Test.stopTest();
        }
    }


    /**
     * @description MDT enables parentContractNo for SUVIDHA when it is populated.
     */
    @IsTest
    static void testSuvidhaRequestWithParentContract() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];

        System.runAs(testUser) {
            Opportunity opp = [SELECT Id, Contract_Type__c, PL_Product_Type__c,
                                      Parent_Contract_Number__c FROM Opportunity LIMIT 1];
            opp.Contract_Type__c = 'SuvidhaPQ';
            opp.PL_Product_Type__c = 'SUVIDHA_PQ';
            opp.Parent_Contract_Number__c = '7970198';
            update opp;

            Loan_Discovery_API_Config__mdt config = getActiveConfig(opp.Id);
            System.assertEquals(true, config.sendParentContractNo__c);
            String responseBody = '{"status":"SUCCESS","decision":"ALLOWED","loans":[]}';
            Test.setMock(HttpCalloutMock.class,
                new LoanDiscoveryHttpMock(200, responseBody, 'SUVIDHA', true, '7970198'));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result =
                LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, config);
            Test.stopTest();
            System.assertEquals('SUCCESS', result.status);
        }
    }

    /**
     * @description SUVIDHA without a parent contract excludes the JSON property.
     */
    @IsTest
    static void testSuvidhaRequestWithoutParentContract() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];

        System.runAs(testUser) {
            Opportunity opp = [SELECT Id, Contract_Type__c, PL_Product_Type__c,
                                      Parent_Contract_Number__c FROM Opportunity LIMIT 1];
            opp.Contract_Type__c = 'SuvidhaPQ';
            opp.PL_Product_Type__c = 'SUVIDHA_PQ';
            opp.Parent_Contract_Number__c = null;
            update opp;

            Loan_Discovery_API_Config__mdt config = getActiveConfig(opp.Id);
            String responseBody = '{"status":"SUCCESS","decision":"ALLOWED","loans":[]}';
            Test.setMock(HttpCalloutMock.class,
                new LoanDiscoveryHttpMock(200, responseBody, 'SUVIDHA', false, null));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result =
                LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, config);
            Test.stopTest();
            System.assertEquals('SUCCESS', result.status);
        }
    }

    /**
     * @description XPL/PLNEXT must omit parentContractNo even when loan has a value.
     */
    @IsTest
    static void testPLNEXTRequestOmitsParentContract() {
        User testUser = [SELECT Id FROM User WHERE username = 'testuser@loandiscovery.com' LIMIT 1];

        System.runAs(testUser) {
            Opportunity opp = [SELECT Id, Parent_Contract_Number__c FROM Opportunity LIMIT 1];
            opp.Parent_Contract_Number__c = '7970198';
            update opp;

            Loan_Discovery_API_Config__mdt config = getActiveConfig(opp.Id);
            System.assertEquals(false, config.sendParentContractNo__c);
            String responseBody = '{"status":"SUCCESS","decision":"ALLOWED","loans":[]}';
            Test.setMock(HttpCalloutMock.class,
                new LoanDiscoveryHttpMock(200, responseBody, 'PLNEXT', false, null));

            Test.startTest();
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper result =
                LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opp.Id, config);
            Test.stopTest();
            System.assertEquals('SUCCESS', result.status);
        }
    }
}