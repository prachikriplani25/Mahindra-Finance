/**
** @author        Amit Sagar
** @date          23/11/2026
** @description   Calls the CIAR Call History API (Interface 4) through APIGee and checks whether the
**                loan application has an answered call with the minimum connected (talk) duration,
**                initiated on or after a given time (the current TVR Case creation).
**                The request carries the same filters the TVR "Call History" button posts to CIAR
**                (user SAP code, application number, branch code, module code).
** Test class :   TVRCallHistoryHandlerTest
** --------------------------------------------------------------------------------------------
** Developer          Date            Story          Description
** --------------------------------------------------------------------------------------------
** Amit Sagar         23/11/2026      MT-18911       Initial Version
*/
public without sharing class TVRCallHistoryHandler extends IntegrationHandler {

    /** @description Result of the call history check */
    public enum Outcome { QUALIFIED, NOT_QUALIFIED, UNAVAILABLE }

    @TestVisible
    private static final String MASTER_NAME = 'TVRCallHistoryAPI';

    // App_Constants__mdt settings (DeveloperName). Missing record => default; missing switch => OFF.
    public static final String CALL_VALIDATION_ENABLED = 'TVR_Call_Validation_Enabled';
    public static final String REMARKS_MANDATORY_ON_COMPLETE = 'TVR_Remarks_Mandatory_On_Complete';
    public static final String MIN_CONNECTED_CALL_SECONDS = 'TVR_Min_Connected_Call_Seconds';
    public static final String ANSWERED_CALL_STATUSES = 'TVR_Answered_Call_Statuses';
    public static final String CALL_HISTORY_TIMEZONE = 'TVR_Call_History_Timezone';

    @TestVisible
    private static Map<String, String> mapConfigOverrides = new Map<String, String>();

    private static final Map<String, Integer> MONTHS = new Map<String, Integer>{
        'jan' => 1, 'feb' => 2, 'mar' => 3, 'apr' => 4, 'may' => 5, 'jun' => 6,
        'jul' => 7, 'aug' => 8, 'sep' => 9, 'oct' => 10, 'nov' => 11, 'dec' => 12
    };

    /**
    * @description Calls CIAR call history and evaluates it. Any technical failure (master missing, timeout,
    *              non-success status, unreadable body) returns UNAVAILABLE so the caller can block completion.
    *              The Integration_Checklist__c log is saved once, after the callout, on every path.
    * @param idLoanApplication Opportunity Id (stored on the integration log)
    * @param objRequest        filters sent to CIAR - same values as the Call History button
    * @param dtSince           only calls initiated at or after this time are considered
    * @return Outcome
    */
    public static Outcome checkQualifyingCall(Id idLoanApplication, CallHistoryRequest objRequest, Datetime dtSince) {
        IntegrationUtility objUtilityInstance;
        String strPlainRequest = JSON.serialize(objRequest, true);
        String strLoggedResponse;   // reduced response: no customer phone numbers / recording URLs
        String strErrorDescription;
        try {
            objUtilityInstance = new IntegrationUtility(MASTER_NAME);
            objUtilityInstance.deferDML();
            // request/response are always kept in the checklist fields, never as files
            objUtilityInstance.requestInstance.captureRequestInAttachment  = false;
            objUtilityInstance.requestInstance.captureResponseInAttachment = false;
            objUtilityInstance.requestInstance.checklistRecord = new Integration_Checklist__c(
                Reference_ID__c = new Uuid().getValue(),
                Is_Latest__c    = true,
                Loan__c         = idLoanApplication);
            objUtilityInstance.requestInstance.request = strPlainRequest;

            IntegrationUtility.ResponseWrapper objResponse = objUtilityInstance.initiateCallout();
            if (objResponse == null || objResponse.statusCode == null) {
                strErrorDescription = 'No response from CIAR: ' + (objResponse?.calloutErrorMessage ?? 'unknown callout error');
                return Outcome.UNAVAILABLE;
            }
            CallHistoryResponse objBody = parse(objResponse.response);
            strLoggedResponse = objBody == null ? null : JSON.serialize(objBody, true);
            if (objResponse.statusCode != 200) {
                strErrorDescription = 'CIAR returned HTTP ' + objResponse.statusCode
                    + (String.isNotBlank(objBody?.message) ? ': ' + objBody.message : '');
                return Outcome.UNAVAILABLE;
            }
            if (objBody == null) {
                strErrorDescription = 'CIAR response is blank or not in the expected format';
                return Outcome.UNAVAILABLE;
            }
            if (objBody.callHistory == null || objBody.callHistory.isEmpty()) {
                return Outcome.NOT_QUALIFIED;
            }
            return evaluate(objBody.callHistory, dtSince);
        } catch (Exception objException) {
            strErrorDescription = objException.getTypeName() + ': ' + objException.getMessage() + '\n' + objException.getStackTraceString();
            Log.error(objException, Log.SeverityType.valueOf('High'));
            return Outcome.UNAVAILABLE;
        } finally {
            if (objUtilityInstance != null && objUtilityInstance.requestInstance?.checklistRecord != null) {
                Integration_Checklist__c objChecklist = objUtilityInstance.requestInstance.checklistRecord;
                objChecklist.Request__c  = strPlainRequest;    // plain instead of the encrypted payload
                objChecklist.Response__c = strLoggedResponse;  // reduced instead of the encrypted payload
                objChecklist.Is_Request_In_Attachment__c  = false;
                objChecklist.Is_Response_In_Attachment__c = false;
                if (strErrorDescription != null) {
                    objChecklist.Status__c = 'Failed';
                    objChecklist.Error_Description__c = strErrorDescription.left(32768);
                }
                objUtilityInstance.save();
            }
        }
    }

    /**
    * @description Parses the (decrypted) CIAR body. Only fields declared on the wrappers are kept, so customer
    *              numbers and recording URLs are dropped. The call list is read from "CallHistory" (API sample)
    *              or "callHistoryDetails" (API field table). Blank or unreadable body => null
    * @param strBody response text
    * @return CallHistoryResponse
    */
    private static CallHistoryResponse parse(String strBody) {
        if (String.isBlank(strBody)) {
            return null;
        }
        try {
            CallHistoryResponse objParsed = (CallHistoryResponse) JSON.deserialize(strBody, CallHistoryResponse.class);
            if (objParsed != null) {
                if (objParsed.callHistory == null || objParsed.callHistory.isEmpty()) {
                    objParsed.callHistory = objParsed.callHistoryDetails;
                }
                objParsed.callHistoryDetails = null;   // keep a single list in the logged response
            }
            return objParsed;
        } catch (Exception objException) {
            return null;
        }
    }

    /**
    * @description Returns QUALIFIED if any call is answered, meets the minimum talk time and was initiated at/after dtSince
    * @param lstCalls call history records from CIAR
    * @param dtSince  earliest allowed initiation time
    * @return Outcome
    */
    @TestVisible
    private static Outcome evaluate(List<CallRecord> lstCalls, Datetime dtSince) {
        Integer intMinSeconds = Integer.valueOf(getSetting(MIN_CONNECTED_CALL_SECONDS, '90'));
        Set<String> setAnsweredStatuses = new Set<String>();
        for (String strStatus : getSetting(ANSWERED_CALL_STATUSES, 'answered').split(',')) {
            setAnsweredStatuses.add(normalise(strStatus));
        }
        TimeZone objCiarTimeZone = TimeZone.getTimeZone(getSetting(CALL_HISTORY_TIMEZONE, 'Asia/Kolkata'));

        for (CallRecord objCall : lstCalls) {
            if (!setAnsweredStatuses.contains(normalise(objCall.call_Status))) {
                continue;
            }
            if (toSeconds(objCall.call_Duration) < intMinSeconds) {
                continue;
            }
            Datetime dtInitiatedAt = parseCiarDate(objCall.call_Initiation_Time, objCiarTimeZone);
            if (dtInitiatedAt == null || (dtSince != null && dtInitiatedAt < dtSince)) {
                continue;
            }
            return Outcome.QUALIFIED;
        }
        return Outcome.NOT_QUALIFIED;
    }

    /**
    * @description Converts CIAR duration to seconds. Supports "HH:MM:SS", "MM:SS" and plain seconds. Invalid => 0
    * @param strValue duration text
    * @return Integer
    */
    @TestVisible
    private static Integer toSeconds(String strValue) {
        if (String.isBlank(strValue)) {
            return 0;
        }
        try {
            Integer intTotal = 0;
            for (String strPart : strValue.trim().split(':')) {
                intTotal = intTotal * 60 + Integer.valueOf(strPart.trim());
            }
            return intTotal;
        } catch (Exception objException) {
            return 0;
        }
    }

    /**
    * @description Parses CIAR date "dd-MMM-yyyy HH:mm:ss" expressed in the given timezone. Invalid => null
    * @param strValue    date text
    * @param objTimeZone timezone of the CIAR value
    * @return Datetime (absolute instant)
    */
    @TestVisible
    private static Datetime parseCiarDate(String strValue, TimeZone objTimeZone) {
        if (String.isBlank(strValue)) {
            return null;
        }
        try {
            List<String> lstParts = strValue.trim().split('[- :]+');
            Datetime dtWallClockAsGmt = Datetime.newInstanceGmt(
                Integer.valueOf(lstParts[2]), MONTHS.get(lstParts[1].toLowerCase()), Integer.valueOf(lstParts[0]),
                Integer.valueOf(lstParts[3]), Integer.valueOf(lstParts[4]), Integer.valueOf(lstParts[5]));
            return dtWallClockAsGmt.addSeconds(-objTimeZone.getOffset(dtWallClockAsGmt) / 1000);
        } catch (Exception objException) {
            return null;
        }
    }

    /**
    * @description Returns App_Constants__mdt.Value__c for the given record, or the default when missing/blank
    * @param strName         DeveloperName of the App_Constants__mdt record
    * @param strDefaultValue value returned when the record is missing or blank
    * @return String
    */
    public static String getSetting(String strName, String strDefaultValue) {
        if (mapConfigOverrides.containsKey(strName)) {
            return mapConfigOverrides.get(strName);
        }
        App_Constants__mdt objAppConstant = App_Constants__mdt.getInstance(strName);
        return (objAppConstant == null || String.isBlank(objAppConstant.Value__c)) ? strDefaultValue : objAppConstant.Value__c.trim();
    }

    /**
    * @description True only when the setting is 'true' (case-insensitive). Missing record => false (feature OFF)
    * @param strName DeveloperName of the App_Constants__mdt record
    * @return Boolean
    */
    public static Boolean isEnabled(String strName) {
        return 'true'.equalsIgnoreCase(getSetting(strName, 'false'));
    }

    private static String normalise(String strValue) {
        return strValue == null ? '' : strValue.toLowerCase().replaceAll('[^a-z]', '');
    }

    /**
    * @description Not used - request is built by checkQualifyingCall
    * @param lstRecords records
    * @return List<Object>
    */
    public List<Object> generateRequest(List<Object> lstRecords) {
        return null;
    }

    /** @description CIAR call history request - same filters the Call History button sends */
    public class CallHistoryRequest {
        public String user_id;
        public String branch_code;
        public String reference_number;
        public String module_code;

        /**
        * @description Builds the request from TVRQuestionairController.getCallHistoryDetails output
        * @param mapCallHistoryDetails map with SAPCode, BranchCode, ApplicationNo, ModuleCode
        */
        public CallHistoryRequest(Map<String, String> mapCallHistoryDetails) {
            user_id          = mapCallHistoryDetails.get('SAPCode');
            branch_code      = mapCallHistoryDetails.get('BranchCode');
            reference_number = mapCallHistoryDetails.get('ApplicationNo');
            module_code      = mapCallHistoryDetails.get('ModuleCode');
        }
    }

    /**
    * @description CIAR call history response. The API document names the list "CallHistory" in the sample and
    *              "callHistoryDetails" in the field table; both are accepted (keys map case-insensitively)
    */
    public class CallHistoryResponse {
        public String status;
        public String message;
        public List<CallRecord> callHistory;
        public List<CallRecord> callHistoryDetails;
    }

    /**
    * @description One CIAR call record. Only these fields are read and logged - do NOT add customer number or
    *              recording URL fields here, as this wrapper is also what is stored in Integration_Checklist__c.Response__c
    */
    public class CallRecord {
        public String unique_Call_Id;
        public String call_Status;
        public String call_Initiation_Time;
        public String call_Start_Time;
        public String call_End_Time;
        public String call_Duration;
    }
}