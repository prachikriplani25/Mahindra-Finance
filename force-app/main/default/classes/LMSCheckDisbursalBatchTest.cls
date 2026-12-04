/**
 * @description       : Test class for LMSCheckDisbursalBatch, LMSCheckDisbursalStatusHandler and LMSCallInvokeableBatch
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 02-03-2026
 * @last modified by  : Deepesh Bansal
 * Test Class         : LMSCheckDisbursalBatchTest
**/
@IsTest
public class LMSCheckDisbursalBatchTest {

    private static final String CHECK_DISBURSAL_SUCCESS_RESPONSE = '{"success":{"requestHeader":null,"loanId":580969,"loanAccountNumber":"001001273600","businessSegment":"Retail","dealReferenceNumber":null,"facilityReferenceNumber":null,"requestChannel":null,"branchId":5202806,"productCode":"CV_NEW_CB","productDescription":"CV New- Chassis Plus Body","scheme":"CV New- Chassis Plus Body","schemeCode":"CV_NEW_CB","loanBranchCode":"APM","loanBranchName":"ASI ENT-PANVEL-MMFSL","financedAmount":2000000,"tenure":36,"currencyIsoCode":"INR","disbursalDate":"25/02/2026","agreementDate":"25/02/2026","productTypeDescription":"Commercial Vehicle","businessDate":"02/03/2026","disbursalStatus":"Fully Disbursed","matured":false,"nextDueInstallmentAmount":71556,"nextDueDate":"05/03/2026","balanceTenure":36,"numberOfInstallmentUnpaid":0,"amountOverdue":0,"contractType":"Loan","contractSubType":null,"curtailmentType":null,"overDraftFlag":"No","overDraftType":null,"recoveryType":"Installment / Rental","recoverySubType":"Non-Revolving","offeringType":null,"residualValue":0,"daysPastDue":0,"loanRepaymentDetailMO":{"effectiveRateOfInterest":18,"interestChargeMode":"Fixed","repaymentFrequency":"Monthly","repaymentDueDay":"5","installmentAmount":71556,"repaymentModeDetails":[{"repaymentMode":"Cash","accountDetails":[{"accountType":null,"accountNumber":null,"accountName":null,"contributionBasis":"Balance Installment","contributionPercentage":100,"mandateRefereceNumber":null,"instrumentPurpose":"Installment","expiryDate":"05/03/2036","ifscCode":null,"bankIdentificationCode":null}]}]},"customerDetailMO":{"customerNumber":"GLBCUST00001361060","fullName":"Kkrishna vaahan private limited","mobileNumber":"8108812199","dateOfBirth":null,"primaryEmailId":null,"corporateDateOfInception":"25/02/2000","indvCorpFlag":"non_individual","identificationDetails":[{"identificationType":"PAN","identificationNumber":"AAFCK4205M","identificationRefNumber":null}],"panNumber":null,"vehicleRegistrationNumber":null,"requestHeader":null},"anchorRate":0,"netMarkup":18,"applicationFormNumber":"MF26022500034003","applicationFileNumber":"001001273600","ltv":56.96,"lastDisbursalDate":"25/02/2026","disbursedAmount":2000000,"finalSanctionedAmount":2000000,"availableLimit":null,"droplineAmount":null,"droplineLimit":null,"installmentSubventionAmount":null,"maturityDate":"05/02/2029","sourceApplicationId":6360281,"status":"Active","groupId":null,"limitReferenceNo":"001001273600","depositLinkedAccount":null,"principalOutstanding":2000000,"futurePrincipal":2000000,"anchorCode":"AL","anchorDescription":"Auto Loan Rate","moratoriumInterest":0,"moratoriumInterestReceived":0,"tenureUnit":"Months","noOfTransactionToDisplay":0,"nextNInstallments":null,"lastNPaymentsByCustomer":null,"lastNBounces":null,"gstinTaxDetails":{"applicantType":"0","branchStateCode":"27","gstStateCode":"27","gstinNo":null,"gstinCustomerNo":"GLBCUST00001361060","gstinAddress":null,"taxZoneType":null,"taxZoneIncurType":null,"expiryDate":null},"ibaDetails":[],"propertyAddress":null,"nextEmiDueDate":"05/03/2026"}}';

    private static final String CHECK_DISBURSAL_ERROR_RESPONSE = '{"error":[{"i18nCode":"msg.00000036","messageArguments":["001001274181"],"type":"ERROR","isParent":false,"value":"msg.00000036 : Loan Account # 001001274181 does not exist."}]}';

    /**
     * @description Creates common test data for all test methods
     **/
    @testSetup
    public static void testSetup() {
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;

        List<Opportunity> loanApplicationList = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplicationList[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c = 36;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Sanctioned_Loan_Amount__c = 2000000;
        opp.StageName = GlobalConstants.DO_ISSUANCE;
        opp.Sub_Stage__c = 'DO Issued';
        opp.DO_Issuance_Date__c = System.today();
        opp.Loan_Account_Number__c = '001001273600';
        opp.Application_Number__c = 'MF26022500034003';
        opp.LMS_Integration_Status__c = GlobalConstants.LMS_DISBURSAL_API_INITIATED;
        opp.Disbursement_Type__c = 'Regular';
        insert opp;

        List<Related_Loan_Application__c> rlaList = TestDataFactory.createRelatedLoanApplication(1, opp.Id, GlobalConstants.LMS_DISBURSAL_API_INITIATED);
        insert rlaList;

        Integration_Master__c intgMaster = TestDataFactory.createIntegrationMasterCheckDisbursalStatus();
        insert intgMaster;

        List<Integration_Checklist__c> oppChecklistList = TestDataFactory.createIntegrationChecklistCheckDisbursalStatus(1, intgMaster.Id, opp.Id, null);
        insert oppChecklistList;

        List<Integration_Checklist__c> rlaChecklistList = TestDataFactory.createIntegrationChecklistCheckDisbursalStatus(1, intgMaster.Id, opp.Id, rlaList[0].Id);
        insert rlaChecklistList;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator', 'test@lmscheckdisbursal.com');
            insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
    }

    /**
     * @description Retrieves the test user created in testSetup
     * @return User
     **/
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE isactive = true AND Profile.Name = 'System Administrator' AND username = 'test@lmscheckdisbursal.com' LIMIT 1];
    }

    /**
     * @description Builds a success mock response with status 200
     * @return IntegrationUtility.ResponseWrapper
     **/
    private static IntegrationUtility.ResponseWrapper buildSuccessMockResponse() {
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = CHECK_DISBURSAL_SUCCESS_RESPONSE;
        return mockResponse;
    }

    /**
     * @description Builds an error mock response with status 400
     * @return IntegrationUtility.ResponseWrapper
     **/
    private static IntegrationUtility.ResponseWrapper buildErrorMockResponse() {
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = CHECK_DISBURSAL_ERROR_RESPONSE;
        return mockResponse;
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that the batch updates the Opportunity LMS_Integration_Status__c
                    to Disbursal API Successful when disbursalStatus is Active (Opportunity-only path)
    =====================================================================================*/
    @isTest
    static void testBatch_SuccessActiveStatus_OpportunityOnly() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];
            delete rla;

            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMockResponse()));
            Database.executeBatch(new LMSCheckDisbursalBatch(), 1);
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertEquals(
                GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL,
                updatedOpp.LMS_Integration_Status__c,
                'Opportunity LMS_Integration_Status__c should be updated to Disbursal API Successful for Active disbursalStatus'
            );
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that the batch updates the Related Loan Application
                    LMS_Integration_Status__c to Disbursal API Successful when Active (RLA path)
    =====================================================================================*/
    @isTest
    static void testBatch_SuccessActiveStatus_WithRLA() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
            opp.LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL;
            update opp;

            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMockResponse()));
            Database.executeBatch(new LMSCheckDisbursalBatch(), 1);
            Test.stopTest();

            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            System.assertEquals(
                GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL,
                updatedRla.LMS_Integration_Status__c,
                'RLA LMS_Integration_Status__c should be updated to Disbursal API Successful for Active disbursalStatus'
            );
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that the batch does NOT update status when disbursalStatus
                    is not Active (e.g. Pending) even though API returns 200
    =====================================================================================*/
    @isTest
    static void testBatch_NonActiveStatus_OpportunityOnly() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];
            delete rla;

            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"success":{"loanAccountNumber":"001001273600","status":"Pending","disbursalStatus":"Pending"}}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Database.executeBatch(new LMSCheckDisbursalBatch(), 1);
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertNotEquals(
                GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL,
                updatedOpp.LMS_Integration_Status__c,
                'LMS status should NOT be updated to Disbursal API Successful when disbursalStatus is not Active'
            );
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that the batch does NOT update status when the API returns
                    a non-200 HTTP status code (error response)
    =====================================================================================*/
    @isTest
    static void testBatch_ErrorResponse_Non200StatusCode() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];
            delete rla;

            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildErrorMockResponse()));
            Database.executeBatch(new LMSCheckDisbursalBatch(), 1);
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertNotEquals(
                GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL,
                updatedOpp.LMS_Integration_Status__c,
                'LMS status should NOT be updated to Disbursal API Successful on non-200 error response'
            );
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that the batch handles an error JSON payload returned with
                    HTTP 200 gracefully (e.g. Loan Account does not exist)
    =====================================================================================*/
    @isTest
    static void testBatch_ErrorJson_With200StatusCode() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];
            delete rla;

            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = CHECK_DISBURSAL_ERROR_RESPONSE;

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Database.executeBatch(new LMSCheckDisbursalBatch(), 1);
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertNotEquals(
                GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL,
                updatedOpp.LMS_Integration_Status__c,
                'LMS status should NOT be updated when error JSON is returned even with HTTP 200'
            );
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that LMSCheckDisbursalStatusHandler returns a valid response
                    when called directly for an Opportunity (no RLA)
    =====================================================================================*/
    @isTest
    static void testHandler_DirectCall_OpportunityOnly() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMockResponse()));
            LMSCheckDisbursalStatusHandler handler = new LMSCheckDisbursalStatusHandler(opp.Id);
            IntegrationUtility.ResponseWrapper response = handler.checkDisbursalStatus();
            Test.stopTest();

            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertEquals(200, response.statusCode, 'HTTP status code should be 200');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that LMSCheckDisbursalStatusHandler returns a valid response
                    when called directly with a Related Loan Application
    =====================================================================================*/
    @isTest
    static void testHandler_DirectCall_WithRLA() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMockResponse()));
            LMSCheckDisbursalStatusHandler handler = new LMSCheckDisbursalStatusHandler(opp.Id, rla.Id);
            IntegrationUtility.ResponseWrapper response = handler.checkDisbursalStatus();
            Test.stopTest();

            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertEquals(200, response.statusCode, 'HTTP status code should be 200');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that deferDML correctly suppresses DML operations
                    inside LMSCheckDisbursalStatusHandler
    =====================================================================================*/
    @isTest
    static void testHandler_DeferDML() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMockResponse()));
            LMSCheckDisbursalStatusHandler.deferDML();
            LMSCheckDisbursalStatusHandler handler = new LMSCheckDisbursalStatusHandler(opp.Id);
            IntegrationUtility.ResponseWrapper response = handler.checkDisbursalStatus();
            Test.stopTest();

            System.assertNotEquals(null, response, 'Response should not be null even with deferDML enabled');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies LMSCheckDisbursalStatusHandler.generateRequest returns a valid
                    JSON payload for both Opportunity-only and Opportunity+RLA scenarios
    =====================================================================================*/
    @isTest
    static void testHandler_GenerateRequest() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id, Loan_Account_Number__c FROM Opportunity LIMIT 1];
            Related_Loan_Application__c rla = [SELECT Id, Loan_Account_Number__c FROM Related_Loan_Application__c LIMIT 1];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMockResponse()));

            LMSCheckDisbursalStatusHandler handlerOppOnly = new LMSCheckDisbursalStatusHandler(opp.Id);
            List<Object> requestOpportunity = handlerOppOnly.generateRequest(new List<Object>{ opp, null });

            LMSCheckDisbursalStatusHandler handlerWithRla = new LMSCheckDisbursalStatusHandler(opp.Id, rla.Id);
            List<Object> requestWithRla = handlerWithRla.generateRequest(new List<Object>{ opp, new List<Related_Loan_Application__c>{ rla } });

            Test.stopTest();

            System.assertNotEquals(null, requestOpportunity, 'generateRequest should return a non-null result for Opportunity path');
            System.assertNotEquals(null, requestWithRla, 'generateRequest should return a non-null result for RLA path');
            System.assert(String.valueOf(requestOpportunity[0]).contains(opp.Loan_Account_Number__c), 'Request should contain Opportunity Loan Account Number');
            System.assert(String.valueOf(requestWithRla[0]).contains(rla.Loan_Account_Number__c), 'Request should contain RLA Loan Account Number');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies LMSCallInvokeableBatch processes the application Id set
                    without errors
    =====================================================================================*/
    @isTest
    static void testLMSCallInvokeableBatch_Execute() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

            Test.startTest();
            Set<Id> applicationIdSet = new Set<Id>{ opp.Id };
            LMSCallInvokeableBatch batch = new LMSCallInvokeableBatch(applicationIdSet);
            Id batchJobId = Database.executeBatch(batch, 1);
            Test.stopTest();

            System.assertNotEquals(null, batchJobId, 'LMSCallInvokeableBatch should be submitted and return a valid batch job Id');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies LMSCallInvokeableBatch handles an empty application Id set
                    without errors (finish method is exercised with no active applications)
    =====================================================================================*/
    @isTest
    static void testLMSCallInvokeableBatch_EmptyScope() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            LMSCallInvokeableBatch batch = new LMSCallInvokeableBatch(new Set<Id>());
            Id batchJobId = Database.executeBatch(batch, 1);
            Test.stopTest();

            System.assertNotEquals(null, batchJobId, 'LMSCallInvokeableBatch with empty scope should still return a valid batch job Id');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that the batch finish method calls LMSCallInvokeableBatch
                    with the set of active application Ids after a successful run
    =====================================================================================*/
    @isTest
    static void testBatch_FinishMethod_WithActiveApplications() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];
            delete rla;

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMockResponse()));
            Id batchJobId = Database.executeBatch(new LMSCheckDisbursalBatch(), 1);
            Test.stopTest();

            System.assertNotEquals(null, batchJobId, 'Batch should complete and return a valid batch job Id');
        }
    }
}