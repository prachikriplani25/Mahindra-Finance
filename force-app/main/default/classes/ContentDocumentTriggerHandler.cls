/*******************************************************************************************
* @Name         ContentDocumentTriggerHandler
* @Author       Abdul Hussain
* @Date         06/08/2026
* @Description  Trigger handler for ContentDocument. Prevents deletion of documents
*               that have a Verification_Document_Type__c value on any ContentVersion
*               and are within the configured retention period (App_Constants__mdt:
*               Verification_Doc_Retention_Days). Documents older than the configured
*               number of days are allowed to be deleted.
* Test class   : ContentDocumentTriggerHandlerTest
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Abdul Hussain          06/08/2026           Initial Creation
*******************************************************************************************/
public without sharing class ContentDocumentTriggerHandler extends TriggerHandler {

    /**
     * @description Prevents deletion of ContentDocuments that have a Verification_Document_Type__c
     *              value and are within the configured retention period.
     */
    public override void beforeDelete() {
        preventDeletionOfVerificationDocuments((List<ContentDocument>) Trigger.old);
    }

    /**
     * @description Blocks deletion of ContentDocuments that:
     *              1. Have a ContentVersion with Verification_Document_Type__c populated, AND
     *              2. Were created within the retention period configured in App_Constants__mdt
     *                 (DeveloperName = Verification_Doc_Retention_Days).
     *              Documents older than the configured days are allowed through.
     * @param contentDocuments List of ContentDocument records being deleted
     */
    @TestVisible
    private static void preventDeletionOfVerificationDocuments(List<ContentDocument> contentDocuments) {
        Integer retentionDays = getRetentionDays();
        DateTime cutoffDate = System.now().addDays(-retentionDays);

        Set<Id> contentDocumentIds = new Set<Id>();
        Map<Id, ContentDocument> contentDocumentMap = new Map<Id, ContentDocument>();
        for (ContentDocument cd : contentDocuments) {
            contentDocumentIds.add(cd.Id);
            contentDocumentMap.put(cd.Id, cd);
        }

        Set<Id> verificationDocumentIds = new Set<Id>();
        for (ContentVersion cv : [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE ContentDocumentId IN :contentDocumentIds
              AND Verification_Document_Type__c != NULL
            WITH SYSTEM_MODE
        ]) {
            verificationDocumentIds.add(cv.ContentDocumentId);
        }

        for (ContentDocument cd : contentDocuments) {
            if (verificationDocumentIds.contains(cd.Id) && cd.CreatedDate >= cutoffDate) {
                cd.addError(
                    'This document cannot be deleted as it is associated with a Verification Document Type and is within the ' + retentionDays + '-day retention period.'
                );
            }
        }
    }

    /**
     * @description Reads the retention days from App_Constants__mdt.
     *              Defaults to 90 days if the record is missing or has no value.
     * @return Integer number of retention days
     */
    @TestVisible
    private static Integer getRetentionDays() {
        Integer defaultDays = 90;
        List<App_Constants__mdt> configs = [
            SELECT Value__c
            FROM App_Constants__mdt
            WHERE DeveloperName = 'Verification_Doc_Retention_Days'
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (!configs.isEmpty() && configs[0].Value__c != null) {
            return Integer.valueOf(configs[0].Value__c);
        }
        return defaultDays;
    }
}