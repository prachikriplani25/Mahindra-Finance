/**
* @author Swati Gaur
* @date 06/23/2024
* @description Class written to retry failed integrations. Includes failure threshold logic to pause
*              when too many failures occur in a rolling window, then resume after configurable delay.
* @testClass RetryIntegrationBatchTest
**/
public without sharing class RetryIntegrationBatch implements Database.Batchable<sObject>,Schedulable,Database.Stateful,Database.AllowsCallouts {
    
    private static final String SETTING_PAUSED_UNTIL = 'FOS Retry Paused Until';
    Integer batchLimit           = 10;
    String  settingName          = 'FOS Notification Last Retry';
    
    // Default values for failure threshold, reschedule duration and window.
    DateTime lastRunDateTime     = null;
    Set<String> retryStatusCode  = new Set<String>();
    Boolean thresholdMet         = false;
    Integer failureThreshold     = 10;
    Integer rescheduleMinutes    = 30;
    Integer failureWindowMinutes = 5;
    
    /**
    * @description Constructor - initialises batch config and failure threshold settings.
    *              Only advances the last-run timestamp when the batch is not paused,
    *              so that resumed runs pick up from where processing actually stopped.
    */
    public RetryIntegrationBatch(){
        App_Constants__mdt batch = App_Constants__mdt.getInstance('Retry_Batch_Limit');
        if(batch != null && String.isNotBlank(batch.Value__c)){
            batchLimit = Integer.valueOf(batch.Value__c);
        }
        populateRequiredSettings();
    }

    /**
    * @description execute method of schedulable interface
    * @author Rohit Goel | 07-20-2023
    * @param sc
    **/
    public void execute(SchedulableContext sc){
        Database.executeBatch(new RetryIntegrationBatch(), 1);
    }
    
    /**
    * @description Constructor with batch limit override
    * @param batchLimit
    */
    public RetryIntegrationBatch(Integer batchLimit){
        this.batchLimit = batchLimit;
         populateRequiredSettings();
    }

    /**  
     * @description Loads failure threshold, reschedule duration and window from custom metadata.
     *              Clears the pause setting if the pause window has elapsed.
     * @param void
     * @return void 
     *              
    */
    public void populateRequiredSettings(){

        // Load the failure threshold settings.
        loadThresholdConfig();

        // Clear the pause setting if the pause window has elapsed.
        clearPauseIfResumed();
        
        Common_Setting__c commonSetting = Common_Setting__c.getInstance(settingName);
        if(commonSetting != null){
            lastRunDateTime = DateTime.parse(commonSetting.Value__c).addMinutes(-5);
            if(!isPaused()){
                commonSetting.Value__c = System.now().format();
                update commonSetting;
            }
        } else {
            commonSetting = new Common_Setting__c(Name = settingName, Value__c = System.now().format());
            insert commonSetting;
        }
        
        Retry_Integration_Setting__mdt fosRetrySetting = Retry_Integration_Setting__mdt.getInstance('FOSNotification');
        if(fosRetrySetting != null && String.isNotBlank(fosRetrySetting.Eligible_Status__c)){
            retryStatusCode.addAll(fosRetrySetting.Eligible_Status__c.split(','));
        }
    }

    /**
     * @description start method.
     *              If paused or failure threshold already breached, returns empty query
     *              so execute() is skipped but finish() still runs to reschedule.
     * @param bc batchablecontext
     * @return query locator
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        if(isPaused() || isFailureThresholdBreached()){
            thresholdMet = true;
            // return empty query to skip execute() but still run finish()
            return Database.getQueryLocator([SELECT Id FROM Integration_Checklist__c WHERE Id = null]);
        }
        String masterName = GlobalConstants.FOSNOTIFICATIONMASTER;
        String query = 'SELECT Id,Loan__c,CreatedDate FROM Integration_Checklist__c WHERE Integration_Master__r.Name =: masterName AND CreatedDate >=: lastRunDateTime AND Http_Status_Code__c IN: retryStatusCode';
        return Database.getQueryLocator(query);
    }
    
    /**
     * @description execute method
     * @param bc batchablecontext
     * @param scope list of sobject
     */
    public void execute(Database.BatchableContext bc, List<Integration_Checklist__c> scope) {
        System.debug(scope);

        // skip the logic if there are no records to process
        if(scope == null || scope.isEmpty()){   
            return;
        }
        // skip the logic if threshold is already breached
        if(thresholdMet){
            Integer scheduleMinutes = thresholdMet ? rescheduleMinutes : getNormalScheduleMinutes();
            revertLastRunTimestamp();
            setPaused();
            Datetime nextRun = Datetime.now().addMinutes(scheduleMinutes);
            String sch = nextRun.second() + ' ' + nextRun.minute() + ' ' + nextRun.hour() + ' ' + nextRun.day() + ' ' + nextRun.month() + ' ? ' + nextRun.year();
            System.schedule('Retry Integration ' + String.valueOf(Math.mod(Crypto.getRandomInteger(), 1000000)), sch, new RetryIntegrationBatch());
            System.abortJob(bc.getJobId());
        }
        if(thresholdMet){
            return;
        }

        Set<Id> oppIdSet = new Set<Id>();
        for(Integration_Checklist__c checklist : scope){
            oppIdSet.add(checklist.Loan__c);
        }
        
        Map<ID, Opportunity> oppMap = new Map<ID, Opportunity>([
            SELECT Id, (SELECT Id, End_Point__c, Http_Status_Code__c FROM integration_checklists__r
                        WHERE integration_master__r.Name =: GlobalConstants.FOSNOTIFICATIONMASTER ORDER BY CreatedDate DESC LIMIT 1)
            FROM Opportunity WHERE Id IN :oppIdSet
        ]);
        
        List<Integration_Checklist__c> intChklst = [SELECT Id, Status__c, Name, Master_Name__c, Retry_Count__c, Stop_Retry__c,
                                                        Http_Status_Code__c, End_Point__c, Request__c, Response__c, Loan__c,
                                                        Integration_Master__r.Encryption_Setting__c, Integration_Master__r.Apex_Class_Name__c,
                                                        Approval__c, Integration_Master__r.Encryption_Required__c, CreatedDate
                                                    FROM Integration_Checklist__c
                                                    WHERE Id IN :scope
                                                    WITH SYSTEM_MODE
                                                    LIMIT :batchLimit
                                                   ];

        for(Integration_Checklist__c checklist : intChklst){
            if(thresholdMet){
                break;
            }
            Opportunity opp = oppMap.get(checklist.Loan__c);
            if(opp == null || opp.integration_checklists__r.isEmpty() || opp.integration_checklists__r[0].Id != checklist.Id){
                continue;
            }
            try{
                IntegrationHandlerInterface intHandler = (IntegrationHandlerInterface)Type.forName(checklist.Integration_Master__r.Apex_Class_Name__c).newInstance();
                IntegrationUtility.ResponseWrapper response = intHandler.retry(checklist);
                if(response == null || !response.isSuccess){
                    thresholdMet = isFailureThresholdBreached();
                }
            } catch(Exception ex){
                Log.error(ex, Log.SeverityType.High);
                thresholdMet = isFailureThresholdBreached();
            } finally{
                checklist.Bulk_Retry__c = false;
            }
        }
        
        List<Database.SaveResult> resultList = Database.update(intChklst, false);
        if(resultList != null && !resultList.isEmpty()){
            for(Database.SaveResult result : resultList){
                if(!result.isSuccess()){
                    Log.error('Update of record ' + result.getId() + ' is failed because of Exception - ' + result.getErrors(), Log.SeverityType.Low);
                }
            }
        }
        Log.saveLogs();
    }
    
    /**
     * @description finish method.
     *              If threshold was met: reverts last-run timestamp so the resumed run
     *              picks up from where we stopped, then sets pause and reschedules.
     *              Otherwise: reschedules at normal frequency.
     * @param bc batchablecontext
     */
    public void finish(Database.BatchableContext bc) {
        Integer scheduleMinutes = thresholdMet ? rescheduleMinutes : getNormalScheduleMinutes();
        if(thresholdMet){
            revertLastRunTimestamp();
            setPaused();
        }
        Datetime nextRun = Datetime.now().addMinutes(scheduleMinutes);
        String sch = nextRun.second() + ' ' + nextRun.minute() + ' ' + nextRun.hour() + ' ' + nextRun.day() + ' ' + nextRun.month() + ' ? ' + nextRun.year();
        System.schedule('Retry Integration ' + String.valueOf(Math.mod(Crypto.getRandomInteger(), 1000000)), sch, new RetryIntegrationBatch());
    }
    
    // ─── Failure Threshold Methods ───────────────────────────────────────────
    
    /**
     * @description Loads failure threshold, reschedule duration and window from custom metadata.
     */
    private void loadThresholdConfig(){
        App_Constants__mdt mdt = App_Constants__mdt.getInstance('FOS_Retry_Failure_Threshold');
        if(mdt != null && String.isNotBlank(mdt.Value__c)){
            failureThreshold = Integer.valueOf(mdt.Value__c);
        }
        mdt = App_Constants__mdt.getInstance('FOS_Retry_Reschedule_Duration_Minutes');
        if(mdt != null && String.isNotBlank(mdt.Value__c)){
            rescheduleMinutes = Integer.valueOf(mdt.Value__c);
        }
        mdt = App_Constants__mdt.getInstance('FOS_Retry_Failure_Window_Minutes');
        if(mdt != null && String.isNotBlank(mdt.Value__c)){
            failureWindowMinutes = Integer.valueOf(mdt.Value__c);
        }
    }
    
    /**
     * @description Returns true if the batch is within the pause window set by a previous run.
     */
    private Boolean isPaused(){
        Common_Setting__c paused = Common_Setting__c.getInstance(SETTING_PAUSED_UNTIL);
        if(paused == null || String.isBlank(paused.Value__c)){
            return false;
        }
        try{
            return DateTime.now() < DateTime.parse(paused.Value__c);
        } catch(Exception ex){
            return false;
        }
    }
    
    /**
     * @description Called from constructor. Clears the pause setting if the pause window has elapsed.
     */
    private void clearPauseIfResumed(){
        Common_Setting__c paused = Common_Setting__c.getInstance(SETTING_PAUSED_UNTIL);
        if(paused == null || String.isBlank(paused.Value__c)){
            return;
        }
        try{
            if(DateTime.now() >= DateTime.parse(paused.Value__c)){
                paused.Value__c = null;
                update paused;
            }
        } catch(Exception ex){
            paused.Value__c = null;
            update paused;
        }
    }
    
    /**
     * @description Queries Integration_Checklist__c to count failed records for the
     *              FOSNotification master within the rolling window. Returns true if
     *              the count meets or exceeds the configured failureThreshold.
     */
    private Boolean isFailureThresholdBreached(){
        String masterName  = GlobalConstants.FOSNOTIFICATIONMASTER;
        DateTime windowCutoff = DateTime.now().addMinutes(-failureWindowMinutes);
        Integer failedCount = [
            SELECT COUNT()
            FROM Integration_Checklist__c
            WHERE Integration_Master__r.Name = :masterName
              AND Http_Status_Code__c IN :retryStatusCode
              AND CreatedDate >= :windowCutoff
            WITH SYSTEM_MODE
        ];
        return failedCount >= failureThreshold;
    }
    
    /**
     * @description Reverts the last-run timestamp so the next run picks up from the
     *              same point where processing was interrupted by the threshold breach.
     */
    private void revertLastRunTimestamp(){
        if(lastRunDateTime == null){
            return;
        }
        Common_Setting__c commonSetting = Common_Setting__c.getInstance(settingName);
        if(commonSetting != null){
            commonSetting.Value__c = lastRunDateTime.addMinutes(5).format();
            update commonSetting;
        }
    }
    
    /**
     * @description Sets the pause timestamp (now + rescheduleMinutes).
     *              Called from finish() when threshold is met.
     */
    private void setPaused(){
        DateTime resumeAt = DateTime.now().addMinutes(rescheduleMinutes);
        Common_Setting__c paused = Common_Setting__c.getInstance(SETTING_PAUSED_UNTIL);
        if(paused != null){
            paused.Value__c = resumeAt.format();
            update paused;
        } else {
            insert new Common_Setting__c(Name = SETTING_PAUSED_UNTIL, Value__c = resumeAt.format());
        }
    }
    
    private Integer getNormalScheduleMinutes(){
        App_Constants__mdt freq = App_Constants__mdt.getInstance('Retry_Batch_Schedule_Frequency');
        if(freq != null && String.isNotBlank(freq.Value__c)){
            return Integer.valueOf(freq.Value__c);
        }
        return 5;
    }
    
}