/**
** @description   Test class for TVRCallHistoryHandler (MT-18911)
** --------------------------------------------------------------------------------------------
** Developer          Date            Story          Description
** --------------------------------------------------------------------------------------------
** Amit Sagar         23/11/2026      MT-18911       Initial Version
*/
@IsTest
private class TVRCallHistoryHandlerTest {

    private static final Datetime SINCE = Datetime.newInstanceGmt(2026, 11, 20, 4, 0, 0); // 20-Nov-2026 09:30 IST

    @TestSetup
    static void setup() {
        insert new Integration_Master__c(
            Name = TVRCallHistoryHandler.MASTER_NAME,
            User_Friendly_Label__c = TVRCallHistoryHandler.MASTER_NAME,
            Http_Method__c = 'POST',
            Content_Type__c = 'application/json',
            End_Point_URL__c = 'callout:APIGee_Credentials/ciar/v1/callHistory',
            Success_Code__c = 200,
            Log_Level__c = 'Log with Request and Response',
            // set ON deliberately: the handler must still keep request/response in fields, not files
            Capture_Request_In_File__c = true,
            Capture_Response_In_File__c = true);
    }

    private static void setConfig() {
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.MIN_CONNECTED_CALL_SECONDS, '90');
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.ANSWERED_CALL_STATUSES, 'Answered, completed');
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.CALL_HISTORY_TIMEZONE, 'Asia/Kolkata');
    }

    private static String history(String strStatus, String strDuration, String strInitiatedIst) {
        return '{"status":"Success","message":"","CallHistory":[{"unique_Call_Id":"C1","call_Status":"' + strStatus
            + '","call_Initiation_Time":"' + strInitiatedIst + '","call_Duration":"' + strDuration + '"}]}';
    }

    private static void mock(Integer intStatusCode, String strBody) {
        IntegrationUtility.ResponseWrapper objWrapper = new IntegrationUtility.ResponseWrapper();
        objWrapper.statusCode = intStatusCode;
        objWrapper.response = strBody;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(objWrapper));
    }

    private static TVRCallHistoryHandler.CallHistoryRequest request() {
        return new TVRCallHistoryHandler.CallHistoryRequest(new Map<String, String>{
            'SAPCode' => '12345', 'BranchCode' => '1001', 'ApplicationNo' => 'APP-1', 'ModuleCode' => '5' });
    }

    private static TVRCallHistoryHandler.Outcome run(Integer intStatusCode, String strBody) {
        setConfig();
        mock(intStatusCode, strBody);
        Test.startTest();
        TVRCallHistoryHandler.Outcome enumResult = TVRCallHistoryHandler.checkQualifyingCall(null, request(), SINCE);
        Test.stopTest();
        return enumResult;
    }

    /** @description mock that fails like a timeout / unreachable endpoint */
    private class TimeoutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest objReq) {
            throw new CalloutException('Read timed out');
        }
    }

    private static Integration_Checklist__c log() {
        return [SELECT Request__c, Response__c, Status__c, Error_Description__c,
                       Is_Request_In_Attachment__c, Is_Response_In_Attachment__c
                FROM Integration_Checklist__c LIMIT 1];
    }

    @IsTest
    static void qualifiesWithAnsweredCallOfMinimumDuration() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.QUALIFIED,
            run(200, history('Answered', '00:01:30', '20-Nov-2026 10:00:00')));
        Integration_Checklist__c objLog = log();
        Assert.isTrue(objLog.Request__c.contains('"user_id":"12345"'), 'user filter must be sent');
        Assert.isTrue(objLog.Request__c.contains('"reference_number":"APP-1"'), 'application number must be sent');
        Assert.isTrue(objLog.Response__c.contains('"call_Duration":"00:01:30"'), 'call details must be logged');
        Assert.isNull(objLog.Error_Description__c);
    }

    @IsTest
    static void responseLogExcludesCustomerNumberAndRecording() {
        // field names as per CIAR Interface 4 response
        String strBody = '{"status":"Success","CallHistory":[{"unique_Call_Id":"C1","branch_Code":"1001","user_Id":"12345",'
            + '"reference_No":"APP-1","user_ContactNo":"9123456780","customer_ContactNo":"9876543210",'
            + '"call_Initiation_Time":"20-Nov-2026 10:00:00","call_Status":"Answered","call_Duration":"95",'
            + '"call_Recording_URL":"https://ciar/rec/C1.wav","call_Type":"Outbound","conf_no":"9988776655"}]}';
        run(200, strBody);
        Integration_Checklist__c objLog = log();
        Assert.isFalse(objLog.Response__c.contains('9876543210'), 'customer number must not be logged');
        Assert.isFalse(objLog.Response__c.contains('9123456780'), 'user number must not be logged');
        Assert.isFalse(objLog.Response__c.contains('9988776655'), 'conference number must not be logged');
        Assert.isFalse(objLog.Response__c.contains('C1.wav'), 'recording URL must not be logged');
        Assert.isTrue(objLog.Response__c.contains('"call_Status":"Answered"'));
    }

    @IsTest
    static void acceptsCallHistoryDetailsKey() {
        String strBody = '{"status":"Success","callHistoryDetails":[{"unique_Call_Id":"C1","call_Status":"Answered",'
            + '"call_Initiation_Time":"20-Nov-2026 10:00:00","call_Duration":"00:01:35"}]}';
        Assert.areEqual(TVRCallHistoryHandler.Outcome.QUALIFIED, run(200, strBody));
        Integration_Checklist__c objLog = log();
        Assert.isTrue(objLog.Response__c.contains('"callHistory":['), 'calls logged under one list');
        Assert.isFalse(objLog.Response__c.contains('callHistoryDetails'), 'no duplicate list in the log');
    }

    @IsTest
    static void exotelCompletedCallQualifies() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.QUALIFIED,
            run(200, history('completed', '120', '20-Nov-2026 10:00:00')));
    }

    @IsTest
    static void exotelNoAnswerDoesNotQualify() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.NOT_QUALIFIED,
            run(200, history('no-answer', '120', '20-Nov-2026 10:00:00')));
    }

    @IsTest
    static void neverSavedAsAttachment() {
        // master has Capture_*_In_File__c = true (see setup)
        run(200, history('Answered', '95', '20-Nov-2026 10:00:00'));
        Integration_Checklist__c objLog = log();
        Assert.isFalse(objLog.Is_Request_In_Attachment__c);
        Assert.isFalse(objLog.Is_Response_In_Attachment__c);
        Assert.isNotNull(objLog.Request__c);
        Assert.isNotNull(objLog.Response__c);
        Assert.areEqual(0, [SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :[SELECT Id FROM Integration_Checklist__c LIMIT 1].Id]);
    }

    @IsTest
    static void calloutExceptionIsLogged() {
        setConfig();
        Test.setMock(HttpCalloutMock.class, new TimeoutMock());
        Test.startTest();
        TVRCallHistoryHandler.Outcome enumResult = TVRCallHistoryHandler.checkQualifyingCall(null, request(), SINCE);
        Test.stopTest();
        Assert.areEqual(TVRCallHistoryHandler.Outcome.UNAVAILABLE, enumResult);
        Integration_Checklist__c objLog = log();
        Assert.areEqual('Failed', objLog.Status__c);
        Assert.isTrue(objLog.Error_Description__c.contains('Read timed out'), 'callout exception must be logged');
        Assert.isTrue(objLog.Request__c.contains('"user_id":"12345"'), 'request must be logged even on failure');
    }

    @IsTest
    static void shortCallDoesNotQualify() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.NOT_QUALIFIED,
            run(200, history('Answered', '89', '20-Nov-2026 10:00:00')));
    }

    @IsTest
    static void notAnsweredCallDoesNotQualify() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.NOT_QUALIFIED,
            run(200, history('Not Answered', '00:05:00', '20-Nov-2026 10:00:00')));
    }

    @IsTest
    static void callBeforeCaseCreationDoesNotQualify() {
        // 09:29:59 IST is one second before SINCE (09:30 IST)
        Assert.areEqual(TVRCallHistoryHandler.Outcome.NOT_QUALIFIED,
            run(200, history('Answered', '00:02:00', '20-Nov-2026 09:29:59')));
    }

    @IsTest
    static void emptyHistoryDoesNotQualify() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.NOT_QUALIFIED,
            run(200, '{"status":"Failure","message":"No record found","CallHistory":[]}'));
    }

    @IsTest
    static void serverErrorIsUnavailable() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.UNAVAILABLE, run(500, '{"message":"Backend down"}'));
        Assert.areEqual(1, [SELECT COUNT() FROM Integration_Checklist__c], 'log must be kept on failure');
        Integration_Checklist__c objLog = log();
        Assert.areEqual('Failed', objLog.Status__c);
        Assert.areEqual('CIAR returned HTTP 500: Backend down', objLog.Error_Description__c);
    }

    @IsTest
    static void malformedBodyIsUnavailable() {
        Assert.areEqual(TVRCallHistoryHandler.Outcome.UNAVAILABLE, run(200, 'not json'));
        Integration_Checklist__c objLog = log();
        Assert.areEqual('Failed', objLog.Status__c);
        Assert.isTrue(objLog.Error_Description__c.contains('not in the expected format'));
        Assert.isNull(objLog.Response__c, 'unreadable body is not stored');
    }

    @IsTest
    static void missingMasterIsUnavailable() {
        delete [SELECT Id FROM Integration_Master__c];
        Test.startTest();
        TVRCallHistoryHandler.Outcome enumResult = TVRCallHistoryHandler.checkQualifyingCall(null, request(), SINCE);
        Test.stopTest();
        Assert.areEqual(TVRCallHistoryHandler.Outcome.UNAVAILABLE, enumResult);
    }

    @IsTest
    static void parsesDurationAndDate() {
        Assert.areEqual(137, TVRCallHistoryHandler.toSeconds('00:02:17'));
        Assert.areEqual(137, TVRCallHistoryHandler.toSeconds('137'));
        Assert.areEqual(90, TVRCallHistoryHandler.toSeconds('01:30'));
        Assert.areEqual(0, TVRCallHistoryHandler.toSeconds('-'));
        Assert.areEqual(0, TVRCallHistoryHandler.toSeconds(null));
        Assert.areEqual(Datetime.newInstanceGmt(2019, 2, 14, 10, 3, 7),
            TVRCallHistoryHandler.parseCiarDate('14-Feb-2019 15:33:07', TimeZone.getTimeZone('Asia/Kolkata')));
        Assert.isNull(TVRCallHistoryHandler.parseCiarDate('-', TimeZone.getTimeZone('Asia/Kolkata')));
        Assert.isNull(new TVRCallHistoryHandler().generateRequest(null));
    }

    @IsTest
    static void settingsDefaultsAndSwitches() {
        // missing record => default value, and a missing switch is OFF
        Assert.areEqual('fallback', TVRCallHistoryHandler.getSetting('TVR_Setting_Does_Not_Exist', 'fallback'));
        Assert.isFalse(TVRCallHistoryHandler.isEnabled('TVR_Setting_Does_Not_Exist'));
        // deployed record is read
        Assert.areEqual('90', TVRCallHistoryHandler.getSetting(TVRCallHistoryHandler.MIN_CONNECTED_CALL_SECONDS, 'x'));
        // switch value is case-insensitive
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.CALL_VALIDATION_ENABLED, 'TRUE');
        Assert.isTrue(TVRCallHistoryHandler.isEnabled(TVRCallHistoryHandler.CALL_VALIDATION_ENABLED));
    }
}