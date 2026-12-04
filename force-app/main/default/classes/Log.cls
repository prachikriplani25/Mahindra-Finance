/**
** @author        Mujjammil Khan
** @date          05/05/2023
** @description   Class to log debug or error
** Modification Log:
** Test class : LogTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Mujjammil Khan    	   15/03/2021    Initial Development
**
*/
public with sharing class Log {

    private static final String ORG_NAMESPACE = [SELECT NamespacePrefix FROM Organization].NamespacePrefix;
    private static final String CLASSNAME = Log.class.getName();
    private static final String NEW_LINE = '\n';
    private static final Pattern STACK_LINE = Pattern.compile('^(?:Class\\.)?([^.]+)\\.?([^\\.\\:]+)?[\\.\\:]?([^\\.\\:]*): line (\\d+), column (\\d+)$');
    public enum LogType {DEBUG, ERROR, API_LOG, API_ERROR}
    public enum SeverityType {HIGH, MEDIUM, LOW}
	private static List<Log__c> logList = new List<Log__c>();
    private static Id parentRecordId;

    // Note: Required to allow testing
    @TestVisible
    private static Log__c logInstance = null;
    private static Log_Settings__c logSetting = getLogSetting();

    // PUBLIC

    /**
     * @description Sets the parent record Id to be stamped on all Log__c records created in this transaction.
     *              Call once at the start of a transaction (e.g. at the top of a catch block or entry method).
     * @param recordId  Id of the contextual record (e.g. Loan Application Id)
     */
    public static void setParentRecordId(Id recordId) {
        parentRecordId = recordId;
    }

    /**
     * @description Method to debug the passed message
     * @param message
     */
    public static void debug(String message) {
        debug(message, null, new List<Object>(), null);
    }

    /**
     * @description Method to debug the passed message along with list of record values
     * @param message
     * @param values
     */
    public static void debug(String message, List<Object> values) {
        debug(message, null, values, null);
    }

    /**
     * @description Method to debug the passed message along with async job Id
     * @param message
     * @param asyncJobId
     */
    public static void debug(String message, Id asyncJobId) {
        debug(message, null, new List<Object>(), asyncJobId);
    }

    /**
     * @description Method to debug the exception
     * @param ex
     */
    public static void debug(Exception ex) {
        debug(ex.getMessage(), ex.getStackTraceString(), new List<Object>(), null);
    }

    /**
     * @description Method to debug the exception along with list of records
     * @param ex
     * @param values
     */
    public static void debug(Exception ex, List<Object> values) {
        debug(ex.getMessage(), ex.getStackTraceString(), values, null);
    }
    /**
     * @description To create debug logs based on paramteres
     * @param message
     * @param stackTrace
     * @param values
     * @param asyncJobId
     */
    public static void debug(String message, String stackTrace, List<Object> values, Id asyncJobId) {
        Boolean isInsertLog = logSetting != null && logSetting.Insert_Debug_Records__c;
        emit(message, stackTrace, values, asyncJobId, LogType.DEBUG, isInsertLog, null);
    }

    /**
     * @description Method to add Log record with error message
     * @param message
     * @param severity
     */
    public static void error(String message, SeverityType severity) {
        error(message, null, new List<Object>(), null, severity);
    }

    /**
     * @description Method to add Log record with error message and list of records
     * @param message
     * @param values
     * @param severity
     */
    public static void error(String message, List<Object> values, SeverityType severity) {
        error(message, null, values, null, severity);
    }

    /**
     * @description Method to add Log record with error message and Async job Id
     * @param message
     * @param asyncJobId
     * @param severity
     */
    public static void error(String message, Id asyncJobId, SeverityType severity) {
        error(message, null, new List<Object>(), asyncJobId, severity);
    }

    /**
     * @description Method to add Log record with exception error message & stack trace
     * @param ex
     * @param severity
     */
    public static void error(Exception ex, SeverityType severity) {
        error(ex.getMessage(), ex.getStackTraceString(), new List<Object>(), null, severity);
    }

    /**
     * @description Method to add Log record with exception error message & stack trace with list of records
     * @param ex
     * @param values
     * @param severity
     */
    public static void error(Exception ex, List<Object> values, SeverityType severity) {
        error(ex.getMessage(), ex.getStackTraceString(), values, null, severity);
    }
    /**
     * @description Method to create Error record
     * @param message
     * @param stackTrace
     * @param values
     * @param asyncJobId
     * @param severity
     */
    public static void error(String message, String stackTrace, List<Object> values, Id asyncJobId, SeverityType severity) {
        emit(message, stackTrace, values, asyncJobId, LogType.ERROR, true, severity);
    }


    // PRIVATE

    /**
     * @description  Method to publish Log Event record based on publishEvent parameters
     * @param message
     * @param stackTrace
     * @param values
     * @param asyncJobId
     * @param logType
     * @param isInsertLog
     * @param severity
     */
    public static void emit(
        String message,
        String stackTrace,
        List<Object> values,
        Id asyncJobId,
        LogType logType,
        Boolean isInsertLog,
        SeverityType severity
    ) {

        message = values != null ? message + ' ' + String.join(cast(values), NEW_LINE) : message;
        stackTrace = String.isNotBlank(stackTrace) ? stackTrace : '';

        if(isInsertLog) {
            logInstance = new Log__c();
            logInstance.User__c = UserInfo.getUserId();
            logInstance.Type__c = logType.name();
            logInstance.Message__c = message;
            logInstance.Stack_Trace__c = stackTrace;
            logInstance.Send_Email__c = logSetting != null && logSetting.Send_Error_Email__c;
            logInstance.Asyc_Job_Id__c = asyncJobId;
            logInstance.Severity__c = severity != null ? severity.name() : 'Low';
            logInstance.Parent_Record_Id__c = parentRecordId;
			populateLocation(logInstance);
            logList.add(logInstance);
        }
        else {
            System.debug(System.LoggingLevel.DEBUG, NEW_LINE + message + NEW_LINE + stackTrace);
        }
    }

    /**
     * @description Method to cast the List of Object to List of String
     * @param values
     * @return List<String>
     */
    public static List<String> cast(List<Object> values) {
        List<String> result = new List<String>();

        for(Object value : values) {
            result.add('' + value);
        }

        return result;
    }

    /**
     * @description Method to populate log object with Class and Method name
     * @param log
     */
    public static void populateLocation(Log__c log) {
        // Note: Idea taken from https://salesforce.stackexchange.com/questions/153835
        String stackTrace = new DmlException().getStackTraceString();
        List<String> stacktraces = stackTrace.split(NEW_LINE);
        List<String> callingClassStackTrace = new List<String>();
        Boolean isTopLevelClassFound = false;

        for(String line : stacktraces) {
            Matcher matcher = STACK_LINE.matcher(line);

            if(matcher.find() && !line.startsWith('Class.' + CLASSNAME + '.')) {
                
                Boolean hasNamespace = String.isNotBlank(matcher.group(3));

                if(hasNamespace) {
                    log.Class__c = (matcher.group(1).equals(ORG_NAMESPACE)) ? matcher.group(2) : matcher.group(1) + '.' + matcher.group(2);
                    log.Method__c = prettyMethod(matcher.group(3));
                }
                else {
                    log.Class__c = matcher.group(1);
                    log.Method__c = prettyMethod(matcher.group(2));
                }

                log.Line_Number__c = Integer.valueOf(matcher.group(4));
            }
        }

    }

    /**
     * @description prettyMethod
     * @param method
     * @return String
     */
    private static String prettyMethod(String method) {
        String result = (method == null) ? 'anonymous' : method;
        return (result.contains('init')) ? 'ctor' : result;
    }
    /**
     * @description To get the log setting
     * @return Log_Settings__c
     */
    private static Log_Settings__c getLogSetting() {
        Log_Settings__c logSetting = Log_Settings__c.getInstance(); //getOrgDefaults();
        return logSetting != null ? logSetting : null;
    }
    /**
     * @description To saveLogs
     */
    public static void saveLogs(){
            insert logList;
            logList.clear();
    }
}