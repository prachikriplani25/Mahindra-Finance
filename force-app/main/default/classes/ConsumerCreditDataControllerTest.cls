/**
 * @description       : Test class for ConsumerCreditDataController
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 28-04-2026
 * @last modified by  : Deepesh Bansal
**/
@IsTest
private class ConsumerCreditDataControllerTest {
    private static final String SAMPLE_JSON = '{"controlData":{"success":true},"consumerCreditData":[{"accounts":[{"index":"T001","memberShortName":"NOT DISCLOSED","accountType":"10","ownershipIndicator":1,"dateOpened":"11032026","lastPaymentDate":"01042026","dateReported":"15042026","currentBalance":51180,"paymentHistory":"000","paymentStartDate":"01042026","paymentEndDate":"01042026","creditLimit":50000,"cashLimit":5000}]}],"consumerSummaryData":{"accountSummary":{"totalAccounts":31}}}';
	private static final String BUREAU_URL = 'https://api-uat.mmfsl.com/fos-unified/v1/customer/api/v1/customers/5b8380d4-4834-11f1-829b-ff33fe76cc27/bureau?type=cibil&jsonResponse=true';
    private static final String BUREAU_JSON_RESPONSE =
        '{"controlData":{"success":true},"consumerCreditData":[{"tuefHeader":{"headerType":"TUEF","version":"12","memberRefNo":"NB6618","enquiryMemberUserId":"NB66189998_UATC2CNPE","subjectReturnCode":1,"enquiryControlNumber":"002162258459","dateProcessed":"29042026","timeProcessed":"131427"},"names":[{"index":"N01","name":"KAPIL MAHENDRA SINGH","birthDate":"20051997","gender":"2"}],"ids":[{"index":"I01","idType":"01","idNumber":"ILZPK9750D"},{"index":"I02","idType":"09","idNumber":"60065746123685"}],"telephones":[{"index":"T01","telephoneNumber":"8529765200","telephoneType":"01"}],"employment":[{"index":"E01","accountType":"06","dateReported":"09042026","occupationCode":"04"}],"scores":[{"scoreName":"CIBILTUSC3","scoreCardName":"08","scoreCardVersion":"10","scoreDate":"29042026","score":"00728","reasonCodes":[{"reasonCodeName":"reasonCode1","reasonCodeValue":"54"},{"reasonCodeName":"reasonCode2","reasonCodeValue":"27"},{"reasonCodeName":"reasonCode3","reasonCodeValue":"25"},{"reasonCodeName":"reasonCode4","reasonCodeValue":"28"},{"reasonCodeName":"reasonCode5","reasonCodeValue":"24"}]}],"addresses":[{"index":"A01","line1":"GURJAR MOHALLA BILAUTHI","line2":"BHARATPUR","line3":"BHARATPUR","line4":"BHARATPUR","line5":"RAJASTHAN","stateCode":"08","pinCode":"321025","addressCategory":"01","residenceCode":"01","dateReported":"08122025"},{"index":"A02","line1":"S/O MAHENDRA SINGH","line2":"BILAUTHI BHARATPUR","line3":"BHARATPUR","line4":"BHARATPUR","stateCode":"08","pinCode":"321025","addressCategory":"02","dateReported":"06092023","enquiryEnriched":"Y"}],"accounts":[{"index":"T001","memberShortName":"LICENCECANCELLED","accountNumber":"001001598197","accountType":"01","ownershipIndicator":1,"dateOpened":"09032026","lastPaymentDate":"10042026","dateReported":"15042026","highCreditAmount":430000,"currentBalance":425110,"paymentHistory":"000000","paymentStartDate":"01042026","paymentEndDate":"01032026","collateralType":"06","interestRate":13.00,"paymentTenure":60,"emiAmount":9791,"paymentFrequency":"03","actualPaymentAmount":9791},{"index":"T002","memberShortName":"LICENCECANCELLED","accountType":"06","ownershipIndicator":1,"dateOpened":"07122025","lastPaymentDate":"03042026","dateReported":"09042026","highCreditAmount":8999,"currentBalance":4999,"paymentHistory":"000000000000000","paymentStartDate":"01042026","paymentEndDate":"01122025","collateralValue":8999,"collateralType":"06","paymentTenure":9,"emiAmount":1000,"paymentFrequency":"03","actualPaymentAmount":1000}],"enquiries":[{"index":"I001","enquiryDate":"18022026","memberShortName":"MAHINDRA FINANCE","enquiryPurpose":"04","enquiryAmount":49500},{"index":"I002","enquiryDate":"02022026","memberShortName":"MAHINDRA FINANCE","enquiryPurpose":"04","enquiryAmount":49500},{"index":"I003","enquiryDate":"06122025","memberShortName":"NOT DISCLOSED","enquiryPurpose":"06","enquiryAmount":11999},{"index":"I004","enquiryDate":"06092023","memberShortName":"BAJAJ FIN LTD","enquiryPurpose":"06","enquiryAmount":24498}]}],"consumerSummaryData":{"accountSummary":{"totalAccounts":2,"overdueAccounts":0,"zeroBalanceAccounts":0,"highCreditAmount":438999,"currentBalance":430109,"overdueBalance":0,"recentDateOpened":"09032026","oldestDateOpened":"07122025"},"inquirySummary":{"totalInquiry":4,"inquiryPast30Days":0,"inquiryPast12Months":3,"inquiryPast24Months":0,"recentInquiryDate":"18022026"}}}';

    @TestSetup
    static void setupData() {
        List<Opportunity> loanApplications = TestDataFactory.createLoanApplication(1);
        insert loanApplications;
        
         List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, loanApplications[0].Id);
        insert applicants;

        Bureau_Response__c bureauResponse = TestDataFactory.createBureauResponse(applicants[0].Id);
        bureauResponse.Bureau_Tool_Status__c = 'INITIATED - SUCCESS';
        bureauResponse.put('Bureau_URL__c', BUREAU_URL);
        insert bureauResponse;
        
        Integration_Master__c masterRecord = TestDataFactory.createIntegrationMasterLMS(false);
        masterRecord.Name = GlobalConstants.FOS_BUREAU_RESPONSE;
        masterRecord.Http_Method__c = 'GET';
        masterRecord.Content_Type__c = 'application/json';
        masterRecord.End_Point_URL__c = 'https://unused-endpoint.example.com';
        insert masterRecord;
    }

    @IsTest
    static void testReturnsExistingJsonFromContentDocument() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];
        insertJsonFile(loanApplication.Id, SAMPLE_JSON);

        ConsumerCreditDataController.ConsumerCreditResponse response =
            ConsumerCreditDataController.getConsumerCreditData(loanApplication.Id);

        System.assertEquals('CONTENT_DOCUMENT', response.source, 'Should read JSON from existing content file.');
        System.assertEquals(SAMPLE_JSON, response.jsonPayload, 'Returned JSON should match existing file.');
    }

    @IsTest
    static void testFetchesFromApiAndStoresFileWhenDocumentMissing() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c WHERE CreatedDate = TODAY];
        insertIntegrationMaster();

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = BUREAU_JSON_RESPONSE;

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        ConsumerCreditDataController.ConsumerCreditResponse response =
            ConsumerCreditDataController.getConsumerCreditData(bureauResponse.Id);
        Test.stopTest();

        System.assertEquals('API', response.source, 'Should fetch from API when no file exists.');
        System.assertEquals(BUREAU_JSON_RESPONSE, response.jsonPayload, 'Returned JSON should match API response.');

        Integer linkedFileCount = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :bureauResponse.Id
            AND ContentDocument.Title = 'ConsumerCreditData'
        ];
        System.assertEquals(1, linkedFileCount, 'API JSON should be saved as a ContentDocument file.');
    }

    @IsTest
    static void testThrowsWhenRecordIdMissing() {
        try {
            ConsumerCreditDataController.getConsumerCreditData(null);
            System.assert(false, 'Expected AuraHandledException for null recordId.');
        } catch (GenericException ex) {
            System.assert(ex.getMessage().contains('recordId is required'), 'Should return validation message.');
        }
    }

    @IsTest
    static void testDeriveBureauMetricsForLivePLAndDpd() {
        Date today = Date.today();
        String openedWithin90Days = formatDdMmYyyy(today.addDays(-30));
        String openedWithin12Months = formatDdMmYyyy(today.addDays(-200));
        String openedClosed = formatDdMmYyyy(today.addDays(-10));
        String payload =
            '{"consumerCreditData":[{"accounts":[' +
            '{"accountType":"05","currentBalance":1200,"highCreditAmount":50000,"dateOpened":"' + openedWithin90Days + '","paymentHistory":"030060090000"},' +
            '{"accountType":"05","currentBalance":0,"highCreditAmount":999999,"dateOpened":"' + openedClosed + '","paymentHistory":"120000"},' +
            '{"accountType":"05","currentBalance":800,"highCreditAmount":70000,"dateOpened":"' + openedWithin12Months + '","paymentHistory":"015000"},' +
            '{"accountType":"01","currentBalance":1500,"highCreditAmount":200000,"dateOpened":"' + openedWithin12Months + '","paymentHistory":"000150"}' +
            ']}]}';

        ConsumerCreditDataController.BureauMetrics metrics =
            ConsumerCreditDataController.deriveBureauMetrics(payload, today);

        System.assertEquals(70000, metrics.maxLoanAmountInPlLiveLoan12Months, 'Max PL live loan should ignore closed loans.');
        System.assertEquals(2, metrics.plLiveLoansAvailedInLast12Months, 'Only live PL loans opened in last 12 months should be counted.');
        System.assertEquals(1, metrics.plLiveLoansAvailedInLast90Days, 'Only live PL loans opened in last 90 days should be counted.');
        System.assertEquals(150, metrics.peakDpdPast6MonthsDays, 'Peak DPD for 6 months should consider all account payment history.');
        System.assertEquals(150, metrics.peakDpdPast12MonthsDays, 'Peak DPD for 12 months should consider all account payment history.');
        System.assertEquals(150, metrics.peakDpdPast24MonthsDays, 'Peak DPD for 24 months should consider all account payment history.');
    }

    /* ------------------------------------------------------------------
     * Added coverage - nothing above this line was modified.
     * ------------------------------------------------------------------ */

    /**
     * @description getAccountTypeMappings should expose the metadata codes with
     *              the AT_ prefix stripped. Assertions stay org-agnostic
     *              because Bureau_Response_Parameter__mdt cannot be inserted.
     */
    @IsTest
    static void accountTypeMappingsShouldStripMetadataPrefix() {
        Test.startTest();
        Map<String, String> mappings = ConsumerCreditDataController.getAccountTypeMappings();
        Test.stopTest();

        Assert.isNotNull(mappings, 'Account type mappings should never be null');
        for (String code : mappings.keySet()) {
            Assert.isFalse(
                code.startsWith('AT_'),
                'Codes should be returned without the AT_ metadata prefix but found: ' + code
            );
            Assert.isNotNull(mappings.get(code), 'Mapped label should not be null for code ' + code);
        }
    }

    /**
     * @description getIntegrationMaster should return the ConsumerCreditDataAPI
     *              configuration row when one exists.
     */
    @IsTest
    static void integrationMasterShouldBeReturnedWhenConfigured() {
        insertIntegrationMaster();

        Test.startTest();
        Integration_Master__c master = ConsumerCreditDataController.getIntegrationMaster();
        Test.stopTest();

        Assert.isNotNull(master, 'The ConsumerCreditDataAPI integration master should be found');
        Assert.areEqual('ConsumerCreditDataAPI', master.Name, 'The wrong integration master was returned');
        Assert.areEqual('GET', master.Http_Method__c, 'The configured HTTP method should be returned');
    }

    /**
     * @description deriveBureauMetrics should return zeroed metrics rather than
     *              fail when the payload is blank, structurally empty, or
     *              carries an accounts entry that is not an object.
     */
    @IsTest
    static void metricsShouldReturnZeroedDefaultsForEmptyOrMalformedPayload() {
        Date today = Date.today();
        Map<String, String> payloadsByScenario = new Map<String, String>{
            'blank payload' => '',
            'missing consumerCreditData' => '{"controlData":{"success":true}}',
            'empty consumerCreditData' => '{"consumerCreditData":[]}',
            'missing accounts' => '{"consumerCreditData":[{}]}',
            'empty accounts' => '{"consumerCreditData":[{"accounts":[]}]}',
            'non object account entry' => '{"consumerCreditData":[{"accounts":["notAnAccount"]}]}'
        };

        Test.startTest();
        for (String scenario : payloadsByScenario.keySet()) {
            ConsumerCreditDataController.BureauMetrics metrics =
                ConsumerCreditDataController.deriveBureauMetrics(payloadsByScenario.get(scenario), today);

            Assert.areEqual(0, metrics.maxLoanAmountInPlLiveLoan12Months,
                'Max PL loan amount should stay zero for ' + scenario);
            Assert.areEqual(0, metrics.plLiveLoansAvailedInLast12Months,
                '12 month PL count should stay zero for ' + scenario);
            Assert.areEqual(0, metrics.plLiveLoansAvailedInLast90Days,
                '90 day PL count should stay zero for ' + scenario);
            Assert.areEqual(0, metrics.peakDpdPast24MonthsDays,
                'Peak DPD should stay zero for ' + scenario);
        }
        Test.stopTest();
    }

    /**
     * @description Amounts arrive from the bureau as strings, decimals and
     *              non-numeric values. Only the ones that resolve to a positive
     *              balance should count as a live personal loan.
     */
    @IsTest
    static void metricsShouldNormaliseNonIntegerAmounts() {
        Date today = Date.today();
        String openedWithin90Days = formatDdMmYyyy(today.addDays(-30));
        String openedWithin12Months = formatDdMmYyyy(today.addDays(-200));

        String payload =
            '{"consumerCreditData":[{"accounts":[' +
            // numeric strings - live, counted in both windows
            '{"accountType":"05","currentBalance":"1200","highCreditAmount":"45000","dateOpened":"' + openedWithin90Days + '","paymentHistory":"000"},' +
            // non-numeric string balance - resolves to zero, so not live, but DPD still scanned
            '{"accountType":"05","currentBalance":"abc","highCreditAmount":888888,"dateOpened":"' + openedWithin90Days + '","paymentHistory":"090"},' +
            // decimal balance - live, counted in the 12 month window only
            '{"accountType":"05","currentBalance":1500.75,"highCreditAmount":60000,"dateOpened":"' + openedWithin12Months + '","paymentHistory":"000"},' +
            // boolean balance - unsupported type, resolves to zero
            '{"accountType":"05","currentBalance":true,"highCreditAmount":777777,"dateOpened":"' + openedWithin90Days + '","paymentHistory":"000"},' +
            // balance absent altogether - resolves to zero
            '{"accountType":"05","highCreditAmount":666666,"dateOpened":"' + openedWithin90Days + '","paymentHistory":"000"}' +
            ']}]}';

        Test.startTest();
        ConsumerCreditDataController.BureauMetrics metrics =
            ConsumerCreditDataController.deriveBureauMetrics(payload, today);
        Test.stopTest();

        Assert.areEqual(60000, metrics.maxLoanAmountInPlLiveLoan12Months,
            'Only balances that resolve to a positive number should contribute the max loan amount');
        Assert.areEqual(2, metrics.plLiveLoansAvailedInLast12Months,
            'String and decimal balances should both count as live personal loans');
        Assert.areEqual(1, metrics.plLiveLoansAvailedInLast90Days,
            'Only the loan opened within 90 days should count in the 90 day window');
        Assert.areEqual(90, metrics.peakDpdPast6MonthsDays,
            'DPD should be scanned on every account, including ones that are not live personal loans');
        Assert.areEqual(90, metrics.peakDpdPast24MonthsDays,
            'DPD should be scanned on every account for the 24 month window too');
    }

    /**
     * @description Malformed dateOpened values and a missing payment history
     *              should be skipped quietly instead of throwing.
     */
    @IsTest
    static void metricsShouldSkipUnparsableDatesAndMissingHistory() {
        Date today = Date.today();
        String payload =
            '{"consumerCreditData":[{"accounts":[' +
            // dateOpened too short to parse
            '{"accountType":"05","currentBalance":900,"highCreditAmount":30000,"dateOpened":"1103","paymentHistory":"000"},' +
            // dateOpened right length but not numeric
            '{"accountType":"05","currentBalance":900,"highCreditAmount":40000,"dateOpened":"aabbccdd","paymentHistory":"000"},' +
            // no dateOpened and no paymentHistory at all
            '{"accountType":"05","currentBalance":900,"highCreditAmount":10000}' +
            ']}]}';

        Test.startTest();
        ConsumerCreditDataController.BureauMetrics metrics =
            ConsumerCreditDataController.deriveBureauMetrics(payload, today);
        Test.stopTest();

        Assert.areEqual(40000, metrics.maxLoanAmountInPlLiveLoan12Months,
            'A live personal loan should still set the max amount even when its open date cannot be parsed');
        Assert.areEqual(0, metrics.plLiveLoansAvailedInLast12Months,
            'Loans with an unparsable open date should not be counted in the 12 month window');
        Assert.areEqual(0, metrics.plLiveLoansAvailedInLast90Days,
            'Loans with an unparsable open date should not be counted in the 90 day window');
        Assert.areEqual(0, metrics.peakDpdPast6MonthsDays,
            'A missing payment history should yield a zero DPD rather than an error');
    }

    /**
     * @description A non-200 bureau response should surface as an exception
     *              instead of being stored as credit data.
     */
    @IsTest
    static void fetchShouldThrowWhenIntegrationReturnsError() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];
        insertIntegrationMaster();
        Test.setMock(HttpCalloutMock.class, new ConsumerCreditApiMock(500, '{"error":"service unavailable"}'));

        Exception caught;
        Test.startTest();
        try {
            ConsumerCreditDataController.fetchJsonFromApi(bureauResponse.Id);
        } catch (Exception ex) {
            caught = ex;
        }
        Test.stopTest();

        Assert.isNotNull(caught, 'A failed integration call should raise an exception');
        Assert.areEqual(0, [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :bureauResponse.Id
            AND ContentDocument.Title = 'ConsumerCreditData'
        ], 'Nothing should be stored when the integration fails');
    }

    /**
     * @description A 200 response whose body is not valid JSON should be
     *              rejected by validateJson rather than saved.
     */
    @IsTest
    static void fetchShouldRejectNonJsonResponseBody() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];
        insertIntegrationMaster();
        Test.setMock(HttpCalloutMock.class, new ConsumerCreditApiMock(200, 'this is not json'));

        Exception caught;
        Test.startTest();
        try {
            ConsumerCreditDataController.fetchJsonFromApi(bureauResponse.Id);
        } catch (Exception ex) {
            caught = ex;
        }
        Test.stopTest();

        Assert.isNotNull(caught, 'An unparsable response body should raise an exception');
    }

    /**
     * @description An empty response body should be rejected rather than stored
     *              as an empty credit data file.
     */
    @IsTest
    static void fetchShouldRejectEmptyResponseBody() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];
        insertIntegrationMaster();
        Test.setMock(HttpCalloutMock.class, new ConsumerCreditApiMock(200, ''));

        Exception caught;
        Test.startTest();
        try {
            ConsumerCreditDataController.fetchJsonFromApi(bureauResponse.Id);
        } catch (Exception ex) {
            caught = ex;
        }
        Test.stopTest();

        Assert.isNotNull(caught, 'An empty response body should raise an exception');
    }

    private static void insertJsonFile(Id recordId, String payload) {
        ContentVersion contentVersion = new ContentVersion();
        contentVersion.Title = 'ConsumerCreditData';
        contentVersion.PathOnClient = 'ConsumerCreditData.json';
        contentVersion.VersionData = Blob.valueOf(payload);
        contentVersion.FirstPublishLocationId = recordId;
        insert contentVersion;
    }

    private static void insertIntegrationMaster() {
        Integration_Master__c masterRecord = new Integration_Master__c();
        masterRecord.Name = 'ConsumerCreditDataAPI';
        masterRecord.Http_Method__c = 'GET';
        masterRecord.End_Point_URL__c = 'https://example.com/api/consumer-credit';
        masterRecord.Content_Type__c = 'application/json';
        masterRecord.Timeout__c = 30000;
        insert masterRecord;
    }

    private static String formatDdMmYyyy(Date inputDate) {
        String day = String.valueOf(inputDate.day()).leftPad(2, '0');
        String month = String.valueOf(inputDate.month()).leftPad(2, '0');
        String year = String.valueOf(inputDate.year());
        return day + month + year;
    }

    private class ConsumerCreditApiMock implements HttpCalloutMock {
        private Integer statusCode;
        private String responseBody;

        ConsumerCreditApiMock(Integer statusCode, String responseBody) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }

        public HttpResponse respond(HttpRequest req) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(statusCode);
            response.setBody(responseBody);
            return response;
        }
    }
}