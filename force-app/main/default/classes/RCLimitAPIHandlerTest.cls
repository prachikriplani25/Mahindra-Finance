/**
** @author        Sayalee Kulkarni
** @date          27/02/2026
** @description   Test class for RCLimitAPIHandler and AdditionalValidationService.rcLimitCheck
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      27/02/2026        MT-XXXX       Initial Version
*/
@isTest
public class RCLimitAPIHandlerTest {

    private static final String DEALER_CODE   = 'DEALER001';
    private static final Decimal AMOUNT        = 1000000;
    private static final Decimal RC_AMT_PENDING_LOW = 100000;
    private static final Integer COUNT_HIGH   = 10;
    private static final Integer RC_PENDING    = 5;
    private static final Integer AGING_HIGH    = 30;
    private static final Integer MAX_DAYS_LOW  = 20;

    // RC-available response: (amount - rc_Amt_Pending) >= SLA, count > rc_Pending, aging >= max
    private static final String RC_AVAILABLE_RESPONSE = JSON.serialize(new Map<String, Object>{
        'amount'              => AMOUNT,
        'dealer_Code'         => DEALER_CODE,
        'dealer_End_Date'     => null,
        'rc_Updated'          => 0,
        'count'               => COUNT_HIGH,
        'no_Of_Busi_Done'     => 2,
        'aging_Days'          => AGING_HIGH,
        'max_Allowable_Lmt_Dys' => MAX_DAYS_LOW,
        'rc_Pending'          => RC_PENDING,
        'rc_Amt_Pending'      => RC_AMT_PENDING_LOW
    });

    // RC-not-available response: (amount - rc_Amt_Pending) < SLA(200000) → fails first condition
    private static final String RC_NOT_AVAILABLE_RESPONSE = JSON.serialize(new Map<String, Object>{
        'amount'              => 10000,
        'dealer_Code'         => DEALER_CODE,
        'dealer_End_Date'     => '2026-06-01 00:00:00',
        'rc_Updated'          => 0,
        'count'               => 10,
        'no_Of_Busi_Done'     => 2,
        'aging_Days'          => 10,
        'max_Allowable_Lmt_Dys' => 30,
        'rc_Pending'          => 5,
        'rc_Amt_Pending'      => 9000
    });

    /**
    * @description Creates common test data:
    *   - Opportunity (via TestDataFactory) with Sanctioned_Loan_Amount__c = 200000
    *   - Dealer Account whose Dealer_Code__c drives the formula Dealer_Broker_Code__c on Loan_Asset__c
    *   - Loan_Asset__c linked to opportunity and to the Dealer Account
    *   - Integration_Master__c for RCLimitAPI
    */
    @testSetup
    public static void testSetup() {
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Sanctioned_Loan_Amount__c = 200000;
        insert oppList;

        // Create Dealer Account – Dealer_Broker_Code__c on Loan_Asset__c is a formula
        // that resolves to Dealer_Broker_Name__r.Dealer_Code__c
        List<Account> dealerAccounts = TestDataFactory.createAccountRecords(1);
        dealerAccounts[0].Dealer_Code__c = DEALER_CODE;
        insert dealerAccounts;

        // createloanAssetRecords already creates Variant/Model/Manufacturer
        List<Loan_Asset__c> loanAssets = TestDataFactory.createloanAssetRecords(1);
        loanAssets[0].Loan__c                = oppList[0].Id;
        loanAssets[0].Dealer_Broker_Name__c  = dealerAccounts[0].Id;
        insert loanAssets;

        Integration_Master__c rcLimitIntMaster = new Integration_Master__c();
        rcLimitIntMaster.Name              = GlobalConstants.RC_LIMIT_API;
        rcLimitIntMaster.Http_Method__c    = 'POST';
        rcLimitIntMaster.End_Point_URL__c  = 'callout:APIGee_Credentials/services/v1/getRcLimit';
        rcLimitIntMaster.Content_Type__c   = 'application/json';
        rcLimitIntMaster.Active__c         = true;
        rcLimitIntMaster.Success_Code__c   = 200;
        insert rcLimitIntMaster;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // AdditionalValidationService.rcLimitCheck – RC Limit AVAILABLE
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testRcLimitCheck_RCAvailable() {
        Opportunity opp = [SELECT Id, Sanctioned_Loan_Amount__c, RC_Limit_Check_Date__c FROM Opportunity LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 200;
        mockResp.response   = RC_AVAILABLE_RESPONSE;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        List<AdditionalValidationService.Validation> validations =
            AdditionalValidationService.rcLimitCheck(opp);
        Test.stopTest();

        // When RC limit is available, no validation errors should be returned
        System.assertEquals(0, validations.size(),
            'Expected no validation errors when RC limit is available');
        System.assertNotEquals(null, opp.RC_Limit_Check_Date__c,
            'RC_Limit_Check_Date__c should be set');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // AdditionalValidationService.rcLimitCheck – RC Limit NOT AVAILABLE
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testRcLimitCheck_RCNotAvailable() {
        Opportunity opp = [SELECT Id, Sanctioned_Loan_Amount__c, RC_Limit_Check_Date__c FROM Opportunity LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 200;
        mockResp.response   = RC_NOT_AVAILABLE_RESPONSE;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        List<AdditionalValidationService.Validation> validations =
            AdditionalValidationService.rcLimitCheck(opp);
        Test.stopTest();

        // When RC limit is NOT available, one validation error should be added
        System.assertEquals(1, validations.size(),
            'Expected one validation error when RC limit is not available');
        System.assertNotEquals(null, validations[0].error_code,
            'Validation error_code should be populated');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // AdditionalValidationService.rcLimitCheck – RC_Limit_Check_Date already set
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testRcLimitCheck_DateAlreadySet() {
        Opportunity opp = [SELECT Id, Sanctioned_Loan_Amount__c, RC_Limit_Check_Date__c FROM Opportunity LIMIT 1];
        opp.RC_Limit_Check_Date__c = Date.today().addDays(-1);

        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 200;
        mockResp.response   = RC_AVAILABLE_RESPONSE;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        List<AdditionalValidationService.Validation> validations =
            AdditionalValidationService.rcLimitCheck(opp);
        Test.stopTest();

        // Date should remain unchanged since it was already set
        System.assertEquals(Date.today().addDays(-1), opp.RC_Limit_Check_Date__c,
            'RC_Limit_Check_Date__c should not be overwritten when already set');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // AdditionalValidationService.rcLimitCheck – dealer_End_Date populated
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testRcLimitCheck_WithDealerEndDate() {
        Opportunity opp = [SELECT Id, Sanctioned_Loan_Amount__c,RC_Limit_Check_Date__c FROM Opportunity LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 200;
        mockResp.response   = RC_NOT_AVAILABLE_RESPONSE; // this one includes dealer_End_Date

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        AdditionalValidationService.rcLimitCheck(opp);
        Test.stopTest();

        // Verify dealer end date was parsed and set (non-null)
        System.assertNotEquals(null, opp.RC_Dealer_End_Date__c,
            'RC_Dealer_End_Date__c should be populated when dealer_End_Date is in response');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // RCLimitAPIHandler.callRCLimitAPI – 200 success response
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testCallRCLimitAPI_Success() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 200;
        mockResp.response   = RC_AVAILABLE_RESPONSE;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        Map<String, String> result = RCLimitAPIHandler.callRCLimitAPI(DEALER_CODE, opp.Id);
        Test.stopTest();

        System.assertNotEquals(null, result,
            'Response map should not be null on 200 success');
        System.assert(result.containsKey(DEALER_CODE),
            'Response map should contain the dealer code as key');
        System.assertEquals(RC_AVAILABLE_RESPONSE, result.get(DEALER_CODE),
            'Response body should match mock response');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // RCLimitAPIHandler.callRCLimitAPI – non-200 response (API failure)
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testCallRCLimitAPI_NonSuccessResponse() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 500;
        mockResp.response   = '{"error":"Internal Server Error"}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        Map<String, String> result = RCLimitAPIHandler.callRCLimitAPI(DEALER_CODE, opp.Id);
        Test.stopTest();

        System.assertEquals(null, result,
            'Response map should be null when API returns non-200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // RCLimitAPIHandler.callRCLimitAPI – blank dealer code (skips callout)
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testCallRCLimitAPI_BlankDealerCode() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 200;
        mockResp.response   = RC_AVAILABLE_RESPONSE;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        Map<String, String> result = RCLimitAPIHandler.callRCLimitAPI('', opp.Id);
        Test.stopTest();

        System.assertEquals(null, result,
            'Response map should be null when dealer code is blank');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // RCLimitAPIHandler.callRCLimitAPI – blank opportunity id (skips callout)
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testCallRCLimitAPI_BlankOpptyId() {
        IntegrationUtility.ResponseWrapper mockResp = new IntegrationUtility.ResponseWrapper();
        mockResp.statusCode = 200;
        mockResp.response   = RC_AVAILABLE_RESPONSE;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResp));

        Test.startTest();
        Map<String, String> result = RCLimitAPIHandler.callRCLimitAPI(DEALER_CODE, '');
        Test.stopTest();

        System.assertEquals(null, result,
            'Response map should be null when opportunity id is blank');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // RCLimitAPIHandler.generateRequest – covers the interface method
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testGenerateRequest() {
        Test.startTest();
        RCLimitAPIHandler handler = new RCLimitAPIHandler();
        List<Object> result = handler.generateRequest(new List<Object>());
        Test.stopTest();

        System.assertEquals(null, result,
            'generateRequest should return null as per implementation');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // RCLimitAPIHandler inner wrapper classes – coverage of data containers
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testInnerWrapperClasses() {
        Test.startTest();

        RCLimitAPIHandler.RCAPIRequestWrapper reqWrapper = new RCLimitAPIHandler.RCAPIRequestWrapper();
        reqWrapper.entityType = GlobalConstants.DEALER;
        reqWrapper.entityCode = DEALER_CODE;

        RCLimitAPIHandler.OutputVariables outVars = new RCLimitAPIHandler.OutputVariables();
        outVars.amount             = 500000;
        outVars.dealer_Code        = DEALER_CODE;
        outVars.dealer_End_Date    = '2026-12-31 00:00:00';
        outVars.rc_Updated         = 1;
        outVars.count              = 10;
        outVars.no_Of_Busi_Done    = 5;
        outVars.aging_Days         = 15;
        outVars.max_Allowable_Lmt_Dys = 30;
        outVars.rc_Pending         = 3;
        outVars.rc_Amt_Pending     = 50000;

        Test.stopTest();

        System.assertEquals(GlobalConstants.DEALER, reqWrapper.entityType);
        System.assertEquals(DEALER_CODE,            reqWrapper.entityCode);
        System.assertEquals(500000,                  outVars.amount);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // AdditionalValidationService inner wrappers – RCAPIResponse / Validation
    // ─────────────────────────────────────────────────────────────────────────
    @isTest
    static void testAdditionalValidationServiceWrappers() {
        Test.startTest();

        AdditionalValidationService.RCAPIResponse rcResp = new AdditionalValidationService.RCAPIResponse();
        rcResp.amount              = 500000;
        rcResp.dealer_Code         = DEALER_CODE;
        rcResp.dealer_End_Date     = null;
        rcResp.rc_Updated          = 0;
        rcResp.count               = 5;
        rcResp.no_Of_Busi_Done     = 2;
        rcResp.aging_Days          = 10;
        rcResp.max_Allowable_Lmt_Dys = 20;
        rcResp.rc_Pending          = 3;
        rcResp.rc_Amt_Pending      = 100000;

        AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
        validation.error_code  = 'TEST_ERROR';
        validation.description = 'Test description';

        Test.stopTest();

        System.assertEquals(500000,        rcResp.amount);
        System.assertEquals('TEST_ERROR',  validation.error_code);
        System.assertEquals('Test description', validation.description);
    }
}