/*******************************************************************************************
* @Name         FCUSherlockBatchApex
* @author       Kavithanbabu
* @description  This class used as batch for the Sherlock Internal API
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date          Description
*-------------------------------------------------------------------------------------------
*  1.0            Kavithanbabu         19/02/2025    Initial Creation
*  1.1            Bayineni Krishna     06/11/2026    Retrigger failed records through the new
*                                                    Sherlock API (SherlockAPIHandler) when
*                                                    Sherlock_New_API_Enabled is on
*******************************************************************************************/
global class FCUSherlockBatchApex implements Database.Batchable<SObject>, Database.AllowsCallouts {

    // Status SherlockAPIHandler.sherlockAPI() writes on any failure
    @TestVisible private static final String NEW_API_ERROR_STATUS = 'Sherlock Internal API Error';

    // Lets the test class cover both branches without depending on CMDT values
    @TestVisible private static Boolean newApiEnabledOverride;

    /**
    * @description start function
    * @param bc Database.BatchableContext
    **/
    global Database.QueryLocator start(Database.BatchableContext bc) {

        // New API enabled: pick up records where the new Sherlock callout failed.
        // Case Id is not used by the new API, so the old "Sherlock_Case_Id__c = NULL" filter can't be used.
        if (isNewApiEnabled()) {
            String errorStatus = NEW_API_ERROR_STATUS;
            String applicantType = GlobalConstants.APPLICANT; // SN-12726: Use the linked Applicant for eligibility.
            // SN-12726: Apply the same contractual SALPL Web exception as creation-time Sherlock.
            String query = 'SELECT Id, RecordType.Name, WL_Product_Type__c, Contract_Type__c'
                + ' ,RecordTypeId,PL_Product_Type__c'
                + ' ,(SELECT Employment_Type__c FROM Applicants__r WHERE Applicant_Type__c = :applicantType'
                + ' ORDER BY CreatedDate ASC, Id ASC LIMIT 1)'
                + ' FROM Opportunity'
                + ' WHERE Sherlock_Integration_Status__c = :errorStatus'
                + ' AND StageName NOT IN (\'Withdrawn\', \'DO Issuance\', \'Pre-DO\')';

            // Cap the retries using the existing Retry_Integration_Setting__mdt 'Sherlock_API'
            // max retries. SherlockAPIHandler increments Retry_Count__c on every failure.
            Decimal maxRetries = getMaxRetries();
            if (maxRetries != null) {
                query += ' AND (Retry_Count__c = NULL OR Retry_Count__c < :maxRetries)';
            }

            // Only records created on/after the cut-off date
            Datetime retryFromDate = getRetryFromDate();
            if (retryFromDate != null) {
                query += ' AND CreatedDate >= :retryFromDate';
            }
            query += ' ORDER BY CreatedDate DESC';
            return Database.getQueryLocator(query);
        }

        // Old API: unchanged
        // PL-1849 Changes starts
        String labelContract = System.Label.Sherlock_Excluded_Contracts;
        String labelProduct = System.Label.Sherlock_Excluded_Products;
        List<String> excludedContracts = new List<String>();
        List<String> excludedProducts = new List<String>();
        if (String.isNotBlank(labelContract)) {
            excludedContracts = labelContract.deleteWhitespace().split(',');
        }
        if (String.isNotBlank(labelProduct)) {
            excludedProducts = labelProduct.deleteWhitespace().split(',');
        }
        return Database.getQueryLocator([SELECT Id, StageName, Sub_Stage__c, Sherlock_Case_Id__c, Sherlock_Integration_Status__c,
                                         Sherlock_Customer_ID__c from Opportunity where (RecordType.DeveloperName = 'Vehicle_Loan' OR RecordType.DeveloperName = 'Personal_Loan')
                                         AND StageName NOT IN ('Withdrawn', 'DO Issuance', 'Pre-DO')
                                         AND Contract_Type__c NOT IN :excludedContracts //PL-1849 Changes ends
                                         AND WL_Product_Type__c NOT IN :excludedProducts // Added WL Product exclusion
                                         AND Sherlock_Case_Id__c = NULL order by CreatedDate DESC]);
    }

    /**
    * @description execute function.
    *              Run with scope size 1: each handler does a callout followed by DML, and
    *              SherlockAPIHandler keeps the loan application Id in a static variable.
    * @param bc Database.BatchableContext
    * @param scope List<Opportunity>
    **/
    global void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        Boolean newApi = isNewApiEnabled(); // re-read: batch is not Stateful
        for (Opportunity application : scope) {
            if (newApi) {
                try {
                    // Same rule as SherlockAPIHandler.isSherlockIntegrationExcluded, but null-safe
                    if (isExcludedForNewApi(application)) {
                        continue;
                    }
                    SherlockAPIHandler handler = new SherlockAPIHandler(application.Id);
                    handler.sherlockAPI();
                } catch (Exception e) {
                    Log.error(e, Log.SeverityType.High);
                    Log.saveLogs();
                }
            } else {
                FCUSherlocksAPIInternalHandler fh = new FCUSherlocksAPIInternalHandler(application.Id);
                fh.sherlocksInternalAPI();
            }
        }
    }

    /**
    * @description finish function
    * @param bc Database.BatchableContext
    **/
    global void finish(Database.BatchableContext bc) {
        System.debug('Batch Processing Completed');
    }

    /**
    * @description reads the Sherlock_New_API_Enabled flag
    * @return Boolean
    **/
    private static Boolean isNewApiEnabled() {
        if (newApiEnabledOverride != null) {
            return newApiEnabledOverride;
        }
        Sherlock_API_Constant__mdt apiConfig = Sherlock_API_Constant__mdt.getInstance('Sherlock_New_API_Enabled');
        return apiConfig != null && Boolean.valueOf(apiConfig.Value__c);
    }

    /**
    * @description Null-safe version of SherlockAPIHandler.isSherlockIntegrationExcluded.
    *              Excluded when the record type = Exclude_Record_Type, or the record type =
    *              Include_Record_Type and WL_Product_Type__c is in Exclude_Product_Type.
    *              Missing Sherlock_API_Constant__mdt records are treated as "no exclusion".
    * @param opp Opportunity with RecordType.Name and WL_Product_Type__c
    * @return Boolean
    **/
    @TestVisible
    private static Boolean isExcludedForNewApi(Opportunity opp) {
        // SN-12726: Keep existing limits/date/stage filters; allow only this new PL scope.
        if (SherlockAPIHandler.isSalplWeb(opp)) {
            return SherlockAPIHandler.isSherlockIntegrationExcluded(opp);
        }
        String excludeRT = getConstantValue('Exclude_Record_Type');
        String includeRT = getConstantValue('Include_Record_Type');
        String excludePT = getConstantValue('Exclude_Product_Type');
        String recordTypeName = opp.RecordType != null ? opp.RecordType.Name : null;

        if (String.isNotBlank(excludeRT) && recordTypeName == excludeRT) {
            return true;
        }
        if (String.isNotBlank(includeRT) && recordTypeName == includeRT
            && String.isNotBlank(excludePT) && String.isNotBlank(opp.WL_Product_Type__c)
            && new Set<String>(excludePT.split(',')).contains(opp.WL_Product_Type__c)) {
            return true;
        }
        return false;
    }

    /**
    * @description reads Value__c from Sherlock_API_Constant__mdt, null if the record is missing
    * @param developerName String
    * @return String
    **/
    private static String getConstantValue(String developerName) {
        Sherlock_API_Constant__mdt cfg = Sherlock_API_Constant__mdt.getInstance(developerName);
        return cfg != null ? cfg.Value__c : null;
    }

    /**
    * @description max retries for the Sherlock API from Retry_Integration_Setting__mdt
    * @return Decimal, or null if not configured (no cap applied)
    **/
    @TestVisible
    private static Decimal getMaxRetries() {
        Retry_Integration_Setting__mdt setting = Retry_Integration_Setting__mdt.getInstance('Sherlock_API');
        return setting != null ? setting.Max_retries__c : null;
    }

    /**
    * @description CreatedDate cut-off for retriggering, stored as yyyy-MM-dd in
    *              Sherlock_API_Constant__mdt 'Sherlock_Batch_Retry_From_Date'
    * @return Datetime, or null if the record/value is missing
    **/
    @TestVisible
    private static Datetime getRetryFromDate() {
        Sherlock_API_Constant__mdt cfg = Sherlock_API_Constant__mdt.getInstance('Sherlock_Batch_Retry_From_Date');
        if (cfg == null || String.isBlank(cfg.Value__c)) {
            return null;
        }
        return Datetime.newInstance(Date.valueOf(cfg.Value__c.trim()), Time.newInstance(0, 0, 0, 0));
    }
}