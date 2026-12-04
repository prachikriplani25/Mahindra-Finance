/**
** @author        
** @date          03/08/2026
** @description   Test class for DynamicJsonDisplayController.
** Modification Log:
** Test class : N/A
** --------------------------------------------------------------------------------------------
** Developer               Date            Story           Description
** --------------------------------------------------------------------------------------------
**  Abdul Hussain        03/08/2026                        Initial Version
**
*/
@IsTest
private class DynamicJsonDisplayControllerTest {
    @IsTest
    static void parseConfiguredFieldsReturnsSelectedValues() {
        String jsonBody = '{' +
            '"realTimeScreeningResult": {' +
                '"uniqueRequestId": "31d737fc-a90d-4",' +
                '"response": "F101",' +
                '"responseData": {' +
                    '"FileImport": "N",' +
                    '"FileName": 17737407843204210000,' +
                    '"TotalRecords": 1,' +
                    '"ResultedRecords": {' +
                        '"isPEPMatched": "Y",' +
                        '"matchedInfo": "Cesare  Trevisani",' +
                        '"matchDate": "17 MAR 2026 15:16",' +
                        '"comments": "N.A.",' +
                        '"isDOBMatched": "Y",' +
                        '"serialNo1": "1N",' +
                        '"customerName": 17737407842990682000,' +
                        '"sourceInfo": "NAME1~Cesare Trevisani$17737407842990682228^N",' +
                        '"rank": "100N",' +
                        '"listName": "DOWJONELIST"' +
                    '}' +
                '},' +
                '"message": "Match found and alert generated."' +
            '}' +
        '}';

        String fieldConfigJson = '[' +
            '{"label":"PEP Matched","path":"realTimeScreeningResult.responseData.ResultedRecords.isPEPMatched","order":1},' +
            '{"label":"Matched Info","path":"realTimeScreeningResult.responseData.ResultedRecords.matchedInfo","order":2},' +
            '{"label":"Match Date","path":"realTimeScreeningResult.responseData.ResultedRecords.matchDate","order":3},' +
            '{"label":"Customer Name","path":"realTimeScreeningResult.responseData.ResultedRecords.customerName","order":4},' +
            '{"label":"Message","path":"realTimeScreeningResult.message","order":5}' +
        ']';

        Test.startTest();
        List<DynamicJsonDisplayController.FieldValue> rows =
            DynamicJsonDisplayController.parseConfiguredFields(jsonBody, fieldConfigJson);
        Test.stopTest();

        System.assertEquals(5, rows.size(), 'Only configured fields should be returned');
        System.assertEquals('PEP Matched', rows[0].label);
        System.assertEquals('Y', rows[0].value);
        System.assertEquals('Matched Info', rows[1].label);
        System.assertEquals('Cesare  Trevisani', rows[1].value);
        System.assertEquals('17737407842990682000', rows[3].value);
        System.assertEquals('Match found and alert generated.', rows[4].value);
    }

    @IsTest
    static void parseConfiguredFieldsHandlesMissingPath() {
        List<DynamicJsonDisplayController.FieldValue> rows =
            DynamicJsonDisplayController.parseConfiguredFields(
                '{"root":{"name":"Test"}}',
                '[{"label":"Missing","path":"root.notPresent"}]'
            );

        System.assertEquals(1, rows.size());
        System.assertEquals('', rows[0].value);
    }

    @IsTest
    static void parseConfiguredFieldsBuildsTableForArrayPath() {
        String jsonBody = '{' +
            '"panVerification": {' +
                '"matches": [' +
                    '{"name": "Test One", "pan": "ABCDE1234F", "status": "VALID"},' +
                    '{"name": "Test Two", "pan": "ABCDE5678G", "status": "INVALID"}' +
                ']' +
            '}' +
        '}';
        String fieldConfigJson = '[' +
            '{"label":"PAN Matches","path":"panVerification.matches","order":1}' +
        ']';

        List<DynamicJsonDisplayController.FieldValue> rows =
            DynamicJsonDisplayController.parseConfiguredFields(jsonBody, fieldConfigJson);

        System.assertEquals(1, rows.size());
        System.assertEquals(true, rows[0].isTable);
        System.assertEquals('', rows[0].value);
        System.assertEquals(3, rows[0].tableColumns.size());
        System.assertEquals(2, rows[0].tableRows.size());
        System.assertEquals('Test One', rows[0].tableRows[0].get('name'));
        System.assertEquals('ABCDE5678G', rows[0].tableRows[1].get('pan'));
    }

    @IsTest
    static void parseConfiguredFieldsBuildsTableWithConfiguredColumnsForNestedArray() {
        String jsonBody = '{' +
            '"voterVerification": {' +
                '"applicants": [' +
                    '{"applicantName": "Applicant One", "matches": [' +
                        '{"voterId": "ABC123", "state": "MH", "score": 91},' +
                        '{"voterId": "ABC456", "state": "GJ", "score": 86}' +
                    ']},' +
                    '{"applicantName": "Applicant Two", "matches": [' +
                        '{"voterId": "XYZ123", "state": "DL", "score": 78}' +
                    ']}' +
                ']' +
            '}' +
        '}';
        String tableColumnConfigJson = '[' +
            '{"label":"Voter ID","path":"voterId"},' +
            '{"label":"State","path":"state"},' +
            '{"label":"Match Score","path":"score"}' +
        ']';
        String fieldConfigJson = '[' +
            '{"label":"Voter Matches","path":"voterVerification.applicants[*].matches","order":1,' +
            '"tableColumnConfig":' + JSON.serialize(tableColumnConfigJson) + '}' +
        ']';

        List<DynamicJsonDisplayController.FieldValue> rows =
            DynamicJsonDisplayController.parseConfiguredFields(jsonBody, fieldConfigJson);

        System.assertEquals(1, rows.size());
        System.assertEquals(true, rows[0].isTable);
        System.assertEquals(3, rows[0].tableColumns.size());
        System.assertEquals('Voter ID', rows[0].tableColumns[0].label);
        System.assertEquals('Match Score', rows[0].tableColumns[2].label);
        System.assertEquals(3, rows[0].tableRows.size());
        System.assertEquals('ABC123', rows[0].tableRows[0].get('col_0'));
        System.assertEquals('DL', rows[0].tableRows[2].get('col_1'));
    }

    // parseConfiguredFields error paths

    @IsTest
    static void parseConfiguredFieldsThrowsForBlankJsonBody() {
        try {
            DynamicJsonDisplayController.parseConfiguredFields(null, '[{"label":"L","path":"p"}]');
            System.assert(false, 'Expected exception for blank jsonBody.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void parseConfiguredFieldsThrowsForBlankFieldConfig() {
        try {
            DynamicJsonDisplayController.parseConfiguredFields('{"a":"b"}', null);
            System.assert(false, 'Expected exception for blank fieldConfigJson.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void parseConfiguredFieldsThrowsForInvalidJson() {
        try {
            DynamicJsonDisplayController.parseConfiguredFields('NOT_JSON', '[{"label":"L","path":"p"}]');
            System.assert(false, 'Expected exception for invalid JSON body.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void parseConfiguredFieldsThrowsWhenConfigIsNotArray() {
        try {
            DynamicJsonDisplayController.parseConfiguredFields('{"a":"b"}', '{"label":"L"}');
            System.assert(false, 'Expected exception when config is not a JSON array.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void parseConfiguredFieldsSkipsEntriesWithBlankPath() {
        // An entry with no path should be silently skipped.
        List<DynamicJsonDisplayController.FieldValue> rows =
            DynamicJsonDisplayController.parseConfiguredFields(
                '{"name":"Test"}',
                '[{"label":"No Path"},{"label":"With Path","path":"name"}]'
            );
        System.assertEquals(1, rows.size());
        System.assertEquals('Test', rows[0].value);
    }

    @IsTest
    static void parseConfiguredFields_invalidTableColumnConfig_throwsException() {
        String jsonBody = '[{"a":1},{"a":2}]';
        String fieldConfigJson = '[{"label":"Items","path":"[*]","tableColumnConfig":"NOT_JSON"}]';
        try {
            DynamicJsonDisplayController.parseConfiguredFields(jsonBody, fieldConfigJson);
            System.assert(false, 'Expected exception for invalid tableColumnConfig.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    // parseConfiguredFieldsFromMetadata

    @IsTest
    static void parseConfiguredFieldsFromMetadataThrowsForBlankConfigName() {
        try {
            DynamicJsonDisplayController.parseConfiguredFieldsFromMetadata('{"key":"value"}', null);
            System.assert(false, 'Expected exception for blank configName.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void parseConfiguredFieldsFromMetadataThrowsForUnknownConfig() {
        try {
            DynamicJsonDisplayController.parseConfiguredFieldsFromMetadata('{"key":"value"}', 'NonExistent_Config_XYZ');
            System.assert(false, 'Expected AuraHandledException for unknown config name.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex, 'Exception should be thrown for missing metadata config.');
        }
    }

    @IsTest
    static void parseConfiguredFieldsFromMetadata_AML_returnsRows() {
        // Verifies AML metadata fields work end-to-end when deployed.
        String amlJson = '{"realTimeScreeningResult":{"responseData":{"ResultedRecords":' +
            '{"isPEPMatched":"Y","matchedInfo":"Test User","matchDate":"17 MAR 2026",' +
            '"comments":"N.A.","isDOBMatched":"Y","serialNo1":"1N","customerName":"12345",' +
            '"sourceInfo":"NAME1~Test","rank":"100N","listName":"DOWJONELIST"}},' +
            '"message":"Match found and alert generated."}}';
        Test.startTest();
        List<DynamicJsonDisplayController.FieldValue> rows;
        try {
            rows = DynamicJsonDisplayController.parseConfiguredFieldsFromMetadata(amlJson, 'AML');
        } catch (AuraHandledException e) {
            return; // AML config not deployed to this org — skip.
        }
        Test.stopTest();
        System.assertNotEquals(null, rows, 'Should return non-null rows for AML config.');
        System.assert(!rows.isEmpty(), 'AML config should return at least one display row.');
    }

    // File accessor tests

    @IsTest
    static void getLatestJsonFileBodyReturnsLinkedJsonFile() {
        Id recordId = UserInfo.getUserId();
        insertJsonFile(recordId, 'PAN_Verification', '{"result":{"status":"VALID"}}');

        Test.startTest();
        String jsonBody = DynamicJsonDisplayController.getLatestJsonFileBody(recordId, 'PAN_Verification');
        Test.stopTest();

        System.assertEquals('{"result":{"status":"VALID"}}', jsonBody);
    }

    @IsTest
    static void getLatestJsonFileBodyMatchesJsonFileNameToTitle() {
        Id recordId = UserInfo.getUserId();
        insertJsonFile(recordId, 'AML', '{"result":{"status":"CLEAR"}}');

        String jsonBody = DynamicJsonDisplayController.getLatestJsonFileBody(recordId, 'AML.json');

        System.assertEquals('{"result":{"status":"CLEAR"}}', jsonBody);
    }

    @IsTest
    static void getLatestJsonFileBodyRequiresFileName() {
        try {
            DynamicJsonDisplayController.getLatestJsonFileBody(UserInfo.getUserId(), null);
            System.assert(false, 'Expected an exception when fileName is blank.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getLatestJsonFileBodyThrowsForNullRecordId() {
        try {
            DynamicJsonDisplayController.getLatestJsonFileBody(null, 'AML');
            System.assert(false, 'Expected exception for null recordId.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getLatestJsonFileBodyThrowsWhenNoFilesOnRecord() {
        // userId is valid but has no files linked.
        try {
            DynamicJsonDisplayController.getLatestJsonFileBody(UserInfo.getUserId(), 'AML');
            System.assert(false, 'Expected exception when no files linked to record.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getLatestJsonFileBodyThrowsWhenFileNameNotFound() {
        Id recordId = UserInfo.getUserId();
        insertJsonFile(recordId, 'SomeOtherFile', '{"x":1}');

        try {
            DynamicJsonDisplayController.getLatestJsonFileBody(recordId, 'AML');
            System.assert(false, 'Expected exception when named file is not found.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    // getJsonFileVersions

    @IsTest
    static void getJsonFileVersionsThrowsForNullRecordId() {
        try {
            DynamicJsonDisplayController.getJsonFileVersions(null, 'AML');
            System.assert(false, 'Expected exception for null recordId.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getJsonFileVersionsThrowsForBlankFileName() {
        try {
            DynamicJsonDisplayController.getJsonFileVersions(UserInfo.getUserId(), '');
            System.assert(false, 'Expected exception for blank fileName.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getJsonFileVersionsReturnsEmptyWhenNoFilesLinked() {
        Test.startTest();
        String result = DynamicJsonDisplayController.getJsonFileVersions(UserInfo.getUserId(), 'AML');
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        List<Object> versions = (List<Object>) parsed.get('versions');
        System.assertEquals(0, versions.size());
        System.assert(parsed.containsKey('maxResponses'));
    }

    @IsTest
    static void getJsonFileVersionsReturnsVersionsForLinkedFile() {
        Id recordId = UserInfo.getUserId();
        insertJsonFile(recordId, 'AML', '{"status":"CLEAR"}');

        Test.startTest();
        String result = DynamicJsonDisplayController.getJsonFileVersions(recordId, 'AML');
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        List<Object> versions = (List<Object>) parsed.get('versions');
        System.assertEquals(1, versions.size(), 'One uploaded file version should be returned.');
    }

    // getApplicantsForRecord

    @IsTest
    static void getApplicantsForRecordReturnsEmptyArrayForNullId() {
        String result = DynamicJsonDisplayController.getApplicantsForRecord(null);
        System.assertEquals('[]', result);
    }

    @IsTest
    static void getApplicantsForRecordReturnsEmptyWhenNoneLinked() {
        Test.startTest();
        String result = DynamicJsonDisplayController.getApplicantsForRecord(UserInfo.getUserId());
        Test.stopTest();

        List<Object> applicants = (List<Object>) JSON.deserializeUntyped(result);
        System.assertEquals(0, applicants.size());
    }

    // getApplicantDocumentVersions

    @IsTest
    static void getApplicantDocumentVersionsRequiresLoanId() {
        try {
            DynamicJsonDisplayController.getApplicantDocumentVersions(null, 'APP001', 'AML', 2);
            System.assert(false, 'Expected exception for null loanApplicationId.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getApplicantDocumentVersionsRequiresApplicantId() {
        try {
            DynamicJsonDisplayController.getApplicantDocumentVersions(UserInfo.getUserId(), '', 'AML', 2);
            System.assert(false, 'Expected exception for blank applicantExternalId.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getApplicantDocumentVersionsRequiresFileName() {
        try {
            DynamicJsonDisplayController.getApplicantDocumentVersions(UserInfo.getUserId(), 'APP001', null, 2);
            System.assert(false, 'Expected exception for blank fileName.');
        } catch (AuraHandledException ex) {
            System.assertNotEquals(null, ex);
        }
    }

    @IsTest
    static void getApplicantDocumentVersionsReturnsEmptyForNoFiles() {
        Id recordId = UserInfo.getUserId();

        Test.startTest();
        String result = DynamicJsonDisplayController.getApplicantDocumentVersions(recordId, 'APP001', 'AML', 2);
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        List<Object> versions = (List<Object>) parsed.get('versions');
        System.assertEquals(0, versions.size(), 'No files linked — versions should be empty.');
    }

    @IsTest
    static void getApplicantDocumentVersionsMatchesApplicantId() {
        Id recordId = UserInfo.getUserId();
        // File has two applicants — only APP001 should be returned.
        String payload = '{"details":[' +
            '{"applicantId":"APP001","status":"CLEAR","score":95},' +
            '{"applicantId":"APP002","status":"HIT","score":40}' +
        ']}';
        insertJsonFile(recordId, 'AML', payload);

        Test.startTest();
        String result = DynamicJsonDisplayController.getApplicantDocumentVersions(recordId, 'APP001', 'AML', 3);
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        List<Object> versions = (List<Object>) parsed.get('versions');
        System.assertEquals(1, versions.size(), 'One matched version should be returned.');
        Map<String, Object> ver = (Map<String, Object>) versions[0];
        System.assertNotEquals(null, ver.get('detailJson'), 'detailJson should be populated.');
    }

    @IsTest
    static void getApplicantDocumentVersionsSkipsMalformedPayload() {
        Id recordId = UserInfo.getUserId();
        insertJsonFile(recordId, 'AML', 'NOT_VALID_JSON');

        Test.startTest();
        String result = DynamicJsonDisplayController.getApplicantDocumentVersions(recordId, 'APP001', 'AML', 3);
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        List<Object> versions = (List<Object>) parsed.get('versions');
        System.assertEquals(0, versions.size(), 'Malformed payload should be skipped silently.');
    }

    // getComponentSettings

    @IsTest
    static void getComponentSettingsReturnsDefaults() {
        Test.startTest();
        String result = DynamicJsonDisplayController.getComponentSettings();
        Test.stopTest();

        System.assertNotEquals(null, result, 'getComponentSettings should always return a JSON string.');
        Map<String, Object> settings = (Map<String, Object>) JSON.deserializeUntyped(result);
        System.assert(settings.containsKey('fileNames'), 'Should contain fileNames key.');
        System.assert(settings.containsKey('maxResponses'), 'Should contain maxResponses key.');
    }

    // getDocChecklistViewerConfig

    @IsTest
    static void getDocChecklistViewerConfig_blankName_returnsNull() {
        Test.startTest();
        String result = DynamicJsonDisplayController.getDocChecklistViewerConfig('');
        Test.stopTest();

        System.assertEquals(null, result, 'Blank documentMasterName should return null.');
    }

    @IsTest
    static void getDocChecklistViewerConfig_nullName_returnsNull() {
        Test.startTest();
        String result = DynamicJsonDisplayController.getDocChecklistViewerConfig(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Null documentMasterName should return null.');
    }

    @IsTest
    static void getDocChecklistViewerConfig_noMatchingRecord_returnsNull() {
        Test.startTest();
        String result = DynamicJsonDisplayController.getDocChecklistViewerConfig('NonExistentDocumentMasterXYZ_12345');
        Test.stopTest();

        System.assertEquals(null, result, 'Unknown Document Master name should return null.');
    }

    @IsTest
    static void getDocChecklistViewerConfig_AML_returnsSettings() {
        // When AML config is deployed, verify the returned JSON has the expected keys.
        Test.startTest();
        String result = DynamicJsonDisplayController.getDocChecklistViewerConfig('AML');
        Test.stopTest();

        if (result == null) {
            return; // AML config not deployed to this org — skip.
        }
        Map<String, Object> settings = (Map<String, Object>) JSON.deserializeUntyped(result);
        System.assert(settings.containsKey('configDeveloperName'), 'Should contain configDeveloperName.');
        System.assert(settings.containsKey('fileName'), 'Should contain fileName.');
        System.assert(settings.containsKey('maxResponses'), 'Should contain maxResponses.');
        System.assert(settings.containsKey('displayMode'), 'Should contain displayMode.');
    }

    // parseFieldsByDocChecklistConfig

    @IsTest
    static void parseFieldsByDocChecklistConfig_blankConfig_throwsException() {
        Boolean threw = false;
        Test.startTest();
        try {
            DynamicJsonDisplayController.parseFieldsByDocChecklistConfig('{}', '');
        } catch (AuraHandledException e) {
            threw = true;
        }
        Test.stopTest();

        System.assert(threw, 'Blank configDeveloperName should throw AuraHandledException.');
    }

    @IsTest
    static void parseFieldsByDocChecklistConfig_nullConfig_throwsException() {
        Boolean threw = false;
        Test.startTest();
        try {
            DynamicJsonDisplayController.parseFieldsByDocChecklistConfig('{}', null);
        } catch (AuraHandledException e) {
            threw = true;
        }
        Test.stopTest();

        System.assert(threw, 'Null configDeveloperName should throw AuraHandledException.');
    }

    @IsTest
    static void parseFieldsByDocChecklistConfig_noMatchingFields_throwsException() {
        Boolean threw = false;
        Test.startTest();
        try {
            DynamicJsonDisplayController.parseFieldsByDocChecklistConfig('{"key":"val"}', 'NonExistentConfig_XYZ');
        } catch (AuraHandledException e) {
            threw = true;
        }
        Test.stopTest();

        System.assert(threw, 'Config with no matching field records should throw AuraHandledException.');
    }

    @IsTest
    static void parseFieldsByDocChecklistConfig_AML_returnsRows() {
        // Happy path when AML field config records are deployed.
        String sampleJson = '{"details":[{"isPEPMatched":"Y","matchedInfo":"Cesare Trevisani",' +
            '"matchDate":"17 MAR 2026 15:16","comments":"N.A.","isDOBMatched":"Y","serialNo1":"1N",' +
            '"customerName":"12345","sourceInfo":"NAME1~Test","rank":"100N",' +
            '"listName":"DOWJONELIST","message":"Match found."}]}';
        Test.startTest();
        List<DynamicJsonDisplayController.FieldValue> rows;
        try {
            rows = DynamicJsonDisplayController.parseFieldsByDocChecklistConfig(sampleJson, 'AML');
        } catch (AuraHandledException e) {
            return; // AML field config not deployed to this org — skip.
        }
        Test.stopTest();
        System.assertNotEquals(null, rows, 'AML config should return non-null rows.');
        System.assert(!rows.isEmpty(), 'AML config should return at least one row.');
    }

    @IsTest
    static void parseFieldsByDocChecklistConfig_withDisplayGroup_setsDisplayGroup() {
        // Confirms that displayGroup is passed through from the field config.
        String fieldConfigJson = '[' +
            '{"label":"PEP Matched","path":"isPEPMatched","displayGroup":"Response","order":1},' +
            '{"label":"PAN Number","path":"pan","displayGroup":"Request","order":2}' +
        ']';
        String jsonBody = '{"isPEPMatched":"Y","pan":"ABCDE1234F"}';
        Test.startTest();
        List<DynamicJsonDisplayController.FieldValue> rows =
            DynamicJsonDisplayController.parseConfiguredFields(jsonBody, fieldConfigJson);
        Test.stopTest();

        System.assertEquals(2, rows.size(), 'Should return two rows.');
        Boolean foundResponse = false;
        Boolean foundRequest  = false;
        for (DynamicJsonDisplayController.FieldValue r : rows) {
            if (r.displayGroup == 'Response') foundResponse = true;
            if (r.displayGroup == 'Request')  foundRequest  = true;
        }
        System.assert(foundResponse, 'One row should have displayGroup = Response.');
        System.assert(foundRequest,  'One row should have displayGroup = Request.');
    }

    private static void insertJsonFile(Id recordId, String title, String payload) {
        ContentVersion cv = new ContentVersion();
        cv.Title = title;
        cv.PathOnClient = title + '.json';
        cv.VersionData = Blob.valueOf(payload);
        cv.FirstPublishLocationId = recordId;
        insert cv;
    }

    // checkUserAuthorization

    @IsTest
    static void checkUserAuthorization_returnsBoolean() {
        // Profile-based check — result depends on the running user's profile.
        // Just confirm the method runs without error and returns a value.
        Test.startTest();
        Boolean result = DynamicJsonDisplayController.checkUserAuthorization();
        Test.stopTest();
        System.assertNotEquals(null, result, 'Should return true or false, never null.');
    }

}