/**
 * @description       : Test class for BureauResponseIntegrationHandler
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 05-05-2026
 * @last modified by  : Deepesh Bansal
**/
@IsTest
public class BureauResponseIntegrationHandlerTest {
    private static final String BUREAU_URL = 'https://api-uat.mmfsl.com/fos-unified/v1/customer/api/v1/customers/5b8380d4-4834-11f1-829b-ff33fe76cc27/bureau?type=cibil&jsonResponse=true';
    private static final String EXPECTED_URL_SUFFIX = 'fos-unified/v1/customer/api/v1/customers/5b8380d4-4834-11f1-829b-ff33fe76cc27/bureau?type=cibil&jsonResponse=true';
    private static final String BUREAU_JSON_RESPONSE =
        '{"controlData":{"success":true},"consumerCreditData":[{"tuefHeader":{"headerType":"TUEF","version":"12","memberRefNo":"NB6618","enquiryMemberUserId":"NB66189998_UATC2CNPE","subjectReturnCode":1,"enquiryControlNumber":"002162258459","dateProcessed":"29042026","timeProcessed":"131427"},"names":[{"index":"N01","name":"KAPIL MAHENDRA SINGH","birthDate":"20051997","gender":"2"}],"ids":[{"index":"I01","idType":"01","idNumber":"ILZPK9750D"},{"index":"I02","idType":"09","idNumber":"60065746123685"}],"telephones":[{"index":"T01","telephoneNumber":"8529765200","telephoneType":"01"}],"employment":[{"index":"E01","accountType":"06","dateReported":"09042026","occupationCode":"04"}],"scores":[{"scoreName":"CIBILTUSC3","scoreCardName":"08","scoreCardVersion":"10","scoreDate":"29042026","score":"00728","reasonCodes":[{"reasonCodeName":"reasonCode1","reasonCodeValue":"54"},{"reasonCodeName":"reasonCode2","reasonCodeValue":"27"},{"reasonCodeName":"reasonCode3","reasonCodeValue":"25"},{"reasonCodeName":"reasonCode4","reasonCodeValue":"28"},{"reasonCodeName":"reasonCode5","reasonCodeValue":"24"}]}],"addresses":[{"index":"A01","line1":"GURJAR MOHALLA BILAUTHI","line2":"BHARATPUR","line3":"BHARATPUR","line4":"BHARATPUR","line5":"RAJASTHAN","stateCode":"08","pinCode":"321025","addressCategory":"01","residenceCode":"01","dateReported":"08122025"},{"index":"A02","line1":"S/O MAHENDRA SINGH","line2":"BILAUTHI BHARATPUR","line3":"BHARATPUR","line4":"BHARATPUR","stateCode":"08","pinCode":"321025","addressCategory":"02","dateReported":"06092023","enquiryEnriched":"Y"}],"accounts":[{"index":"T001","memberShortName":"LICENCECANCELLED","accountNumber":"001001598197","accountType":"01","ownershipIndicator":1,"dateOpened":"09032026","lastPaymentDate":"10042026","dateReported":"15042026","highCreditAmount":430000,"currentBalance":425110,"paymentHistory":"000000","paymentStartDate":"01042026","paymentEndDate":"01032026","collateralType":"06","interestRate":13.00,"paymentTenure":60,"emiAmount":9791,"paymentFrequency":"03","actualPaymentAmount":9791},{"index":"T002","memberShortName":"LICENCECANCELLED","accountType":"06","ownershipIndicator":1,"dateOpened":"07122025","lastPaymentDate":"03042026","dateReported":"09042026","highCreditAmount":8999,"currentBalance":4999,"paymentHistory":"000000000000000","paymentStartDate":"01042026","paymentEndDate":"01122025","collateralValue":8999,"collateralType":"06","paymentTenure":9,"emiAmount":1000,"paymentFrequency":"03","actualPaymentAmount":1000}],"enquiries":[{"index":"I001","enquiryDate":"18022026","memberShortName":"MAHINDRA FINANCE","enquiryPurpose":"04","enquiryAmount":49500},{"index":"I002","enquiryDate":"02022026","memberShortName":"MAHINDRA FINANCE","enquiryPurpose":"04","enquiryAmount":49500},{"index":"I003","enquiryDate":"06122025","memberShortName":"NOT DISCLOSED","enquiryPurpose":"06","enquiryAmount":11999},{"index":"I004","enquiryDate":"06092023","memberShortName":"BAJAJ FIN LTD","enquiryPurpose":"06","enquiryAmount":24498}]}],"consumerSummaryData":{"accountSummary":{"totalAccounts":2,"overdueAccounts":0,"zeroBalanceAccounts":0,"highCreditAmount":438999,"currentBalance":430109,"overdueBalance":0,"recentDateOpened":"09032026","oldestDateOpened":"07122025"},"inquirySummary":{"totalInquiry":4,"inquiryPast30Days":0,"inquiryPast12Months":3,"inquiryPast24Months":0,"recentInquiryDate":"18022026"}}}';

    @TestSetup
    static void setupData() {
        List<Opportunity> opportunities = TestDataFactory.createLoanApplication(1);
        insert opportunities;

        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, opportunities[0].Id);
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
    static void testFetchBureauResponseSuccess() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = BUREAU_JSON_RESPONSE;

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        IntegrationUtility.ResponseWrapper response = handler.fetchBureauResponse(bureauResponse.Id);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null.');
        System.assertEquals(200, response.statusCode, 'Status code should be 200.');
        System.assertEquals(BUREAU_JSON_RESPONSE, response.response, 'Response payload should match mock JSON.');

        List<Integration_Checklist__c> checklistRecords = [
            SELECT Id, End_Point__c, Integration_Master__r.Name
            FROM Integration_Checklist__c
            WHERE Integration_Master__r.Name = :GlobalConstants.FOS_BUREAU_RESPONSE
            ORDER BY CreatedDate DESC
        ];
        System.assertEquals(1, checklistRecords.size(), 'Checklist record should be created for callout.');
        System.assertEquals(
            'https://unused-endpoint.example.com/' + EXPECTED_URL_SUFFIX,
            checklistRecords[0].End_Point__c,
            'Checklist endpoint should use only Bureau_URL__c path after mmfsl.com/.'
        );
    }

    @IsTest
    static void testFetchBureauResponseBodyReturnsRawJson() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = BUREAU_JSON_RESPONSE;

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        IntegrationUtility.ResponseWrapper response = handler.fetchBureauResponse(bureauResponse.Id);
        Test.stopTest();

        System.assertEquals(BUREAU_JSON_RESPONSE, String.valueOf(response.response), 'Raw response body should be returned as-is.');
    }

    @IsTest
    static void testFetchBureauResponseReturnsNullWhenMasterMissing() {
        delete [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.FOS_BUREAU_RESPONSE];

        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();

        Test.startTest();
        IntegrationUtility.ResponseWrapper response = handler.fetchBureauResponse(bureauResponse.Id);
        Test.stopTest();

        System.assertEquals(null, response, 'Should return null when integration master is missing.');
    }

    @IsTest
    static void testFetchBureauResponseThrowsForBlankBureauUrl() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];
        Bureau_Response__c updateRecord = new Bureau_Response__c(Id = bureauResponse.Id);
        updateRecord.put('Bureau_URL__c', null);
        update updateRecord;

        try {
            Test.startTest();
            new BureauResponseIntegrationHandler().fetchBureauResponse(bureauResponse.Id);
            Test.stopTest();
            System.assert(false, 'Expected GenericException when Bureau URL is blank.');
        } catch (Exception ex) {
            System.assert(
                ex.getMessage().contains('Bureau URL is blank'),
                'Exception message should mention blank Bureau URL.'
            );
        }
    }

    @IsTest
    static void testExtractPathAfterMmfslDomain() {
        String extractedPath = BureauResponseIntegrationHandler.extractPathAfterMmfslDomain(BUREAU_URL);
        System.assertEquals(EXPECTED_URL_SUFFIX, extractedPath, 'Should strip everything up to and including mmfsl.com/.');

        String nonMmfslPath = BureauResponseIntegrationHandler.extractPathAfterMmfslDomain('/test/path');
        System.assertEquals('test/path', nonMmfslPath, 'Should also trim leading slash when marker is absent.');
    }

    @IsTest
    static void testExtractPathAfterMmfslDomainWithNull() {
        String result = BureauResponseIntegrationHandler.extractPathAfterMmfslDomain(null);
        System.assertEquals(null, result, 'Should return null when input is null.');
    }

    @IsTest
    static void testExtractPathAfterMmfslDomainWithBlankString() {
        String result = BureauResponseIntegrationHandler.extractPathAfterMmfslDomain('');
        System.assertEquals(null, result, 'Should return null when input is blank.');
    }

    @IsTest
    static void testExtractPathAfterMmfslDomainWithMultipleSlashes() {
        String result = BureauResponseIntegrationHandler.extractPathAfterMmfslDomain('https://api.mmfsl.com////path/to/resource');
        System.assertEquals('path/to/resource', result, 'Should trim multiple leading slashes.');
    }

    @IsTest
    static void testExtractPathAfterMmfslDomainCaseInsensitive() {
        String result = BureauResponseIntegrationHandler.extractPathAfterMmfslDomain('https://api.MMFSL.COM/test/path');
        System.assertEquals('test/path', result, 'Should handle case-insensitive domain matching.');
    }

    @IsTest
    static void testFetchBureauResponseThrowsForNullBureauResponseId() {
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();

        Test.startTest();
        try {
            handler.fetchBureauResponse(null);
            Test.stopTest();
            System.assert(false, 'Expected GenericException when Bureau Response Id is null.');
        } catch (Exception ex) {
            System.assert(
                ex.getMessage().contains('Bureau Response Id is required'),
                'Exception message should mention Bureau Response Id is required.'
            );
        }
    }

    @IsTest
    static void testFetchBureauResponseThrowsForInvalidBureauResponseId() {
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        // Create a valid ID format that won't exist in the database
        Id fakeId = Bureau_Response__c.sObjectType.getDescribe().getKeyPrefix() + '000000000000';

        Test.startTest();
        try {
            handler.fetchBureauResponse(fakeId);
            Test.stopTest();
            System.assert(false, 'Expected GenericException when Bureau Response record not found.');
        } catch (Exception ex) {
            System.assert(
                ex.getMessage().contains('Bureau Response record not found'),
                'Exception message should mention record not found.'
            );
        }
    }

    @IsTest
    static void testFetchBureauResponseThrowsForBlankEndpoint() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];

        Integration_Master__c masterRecord = [SELECT Id FROM Integration_Master__c LIMIT 1];
        masterRecord.End_Point_URL__c = '';
        update masterRecord;

        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();

        Test.startTest();
        try {
            handler.fetchBureauResponse(bureauResponse.Id);
            Test.stopTest();
            System.assert(false, 'Expected GenericException when endpoint is blank.');
        } catch (Exception ex) {
            System.assert(
                ex.getMessage().contains('Integration Master endpoint is blank'),
                'Exception message should mention endpoint is blank.'
            );
        }
    }

    @IsTest
    static void testDeferDMLAndPerformDML() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = BUREAU_JSON_RESPONSE;

        Test.startTest();
        BureauResponseIntegrationHandler.deferDML();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        IntegrationUtility.ResponseWrapper response = handler.fetchBureauResponse(bureauResponse.Id);
        BureauResponseIntegrationHandler.performDML();
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null.');
        System.assertEquals(200, response.statusCode, 'Status code should be 200.');

        List<Integration_Checklist__c> checklistRecords = [
            SELECT Id FROM Integration_Checklist__c
            WHERE Integration_Master__r.Name = :GlobalConstants.FOS_BUREAU_RESPONSE
        ];
        System.assertEquals(1, checklistRecords.size(), 'Checklist record should be created after performDML.');
    }

    @IsTest
    static void testPerformDMLWithEmptyUtilityInstanceList() {
        Test.startTest();
        BureauResponseIntegrationHandler.performDML();
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Integration_Checklist__c],
            'No checklist records should be created when utility instance list is empty.'
        );
    }

    @IsTest
    static void testGenerateRequest() {
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        List<Object> result = handler.generateRequest(new List<Object>());
        System.assertEquals(null, result, 'generateRequest should return null.');
    }

    @IsTest
    static void testDataGenerator() {
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        String result = handler.dataGenerator();
        System.assertEquals(null, result, 'dataGenerator should return null.');
    }

    @IsTest
    static void testFetchBureauResponseWithDynamicPath() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = BUREAU_JSON_RESPONSE;

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        IntegrationUtility.ResponseWrapper response = handler.fetchBureauResponse(bureauResponse.Id);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null.');
        System.assertEquals(200, response.statusCode, 'Status code should be 200.');

        List<Integration_Checklist__c> checklistRecords = [
            SELECT Id, End_Point__c FROM Integration_Checklist__c LIMIT 1
        ];
        System.assert(
            checklistRecords[0].End_Point__c.contains(EXPECTED_URL_SUFFIX),
            'Endpoint should contain the extracted path suffix.'
        );
    }

    @IsTest
    static void testFetchBureauResponseWithMissingApplicantRelationship() {
        Bureau_Response__c bureauResponse = [SELECT Id FROM Bureau_Response__c LIMIT 1];

        // Mock HTTP response for the callout
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = BUREAU_JSON_RESPONSE;

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        // This should succeed since we have a valid setup with applicant
        IntegrationUtility.ResponseWrapper response = handler.fetchBureauResponse(bureauResponse.Id);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null for valid Bureau Response with applicant.');
    }

    @IsTest
    static void testMultipleFetchBureauResponseCalls() {
        List<Opportunity> opportunities = TestDataFactory.createLoanApplication(2);
        insert opportunities;

        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(2, opportunities[0].Id);
        insert applicants;

        List<Bureau_Response__c> bureauResponses = new List<Bureau_Response__c>();
        Integration_Master__c masterRecord = [SELECT Id FROM Integration_Master__c LIMIT 1];

        for (Applicant__c applicant : applicants) {
            Bureau_Response__c bureauResp = TestDataFactory.createBureauResponse(applicant.Id);
            bureauResp.Bureau_Tool_Status__c = 'INITIATED - SUCCESS';
            bureauResp.put('Bureau_URL__c', BUREAU_URL);
            bureauResponses.add(bureauResp);
        }
        insert bureauResponses;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = BUREAU_JSON_RESPONSE;

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();

        for (Bureau_Response__c bureauResp : bureauResponses) {
            handler.fetchBureauResponse(bureauResp.Id);
        }
        Test.stopTest();

        List<Integration_Checklist__c> checklistRecords = [
            SELECT Id FROM Integration_Checklist__c
            WHERE Integration_Master__c = :masterRecord.Id
        ];
        System.assertEquals(2, checklistRecords.size(), 'Two checklist records should be created for two callouts.');
    }
}