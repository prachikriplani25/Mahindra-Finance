/*******************************************************************************************
* @Name         ContentDocumentTriggerHandlerTest
* @Author       Abdul Hussain
* @Date         07/08/2026
* @Description  Test class for ContentDocumentTriggerHandler.
*               Covers: trigger block on verification docs within retention period,
*               allow deletion with no Verification_Document_Type__c, bulk partial-success
*               scenario, retention config reading, and edge case of empty input.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Abdul Hussain          07/08/2026           Initial Creation
*******************************************************************************************/
@isTest
public class ContentDocumentTriggerHandlerTest {

    /**
     * @description Helper to insert a ContentVersion and return the re-queried record
     *              with ContentDocumentId populated.
     * @param title             Title for the file
     * @param verificationDocType  Value for Verification_Document_Type__c, or null to leave blank
     * @return re-queried ContentVersion with ContentDocumentId
     */
    private static ContentVersion createContentVersion(String title, String verificationDocType) {
        ContentVersion cv = new ContentVersion(
            Title           = title,
            PathOnClient    = title + '.pdf',
            VersionData     = Blob.valueOf('Test content for ' + title)
        );
        if (String.isNotBlank(verificationDocType)) {
            cv.Verification_Document_Type__c = verificationDocType;
        }
        insert cv;
        return [SELECT Id, ContentDocumentId, Verification_Document_Type__c FROM ContentVersion WHERE Id = :cv.Id];
    }

    /*******************************************************************************************
    * @description Trigger should BLOCK deletion of a ContentDocument whose ContentVersion
    *              has Verification_Document_Type__c populated and is within the retention period.
    *******************************************************************************************/
    @isTest
    static void testTriggerBlocksVerificationDocDeletion() {
        ContentVersion cv = createContentVersion('VerificationDoc_Passport', 'Passport');
        ContentDocument cd = [SELECT Id FROM ContentDocument WHERE Id = :cv.ContentDocumentId];

        Test.startTest();
        Boolean deletionBlocked = false;
        try {
            delete cd;
        } catch (DmlException e) {
            deletionBlocked = true;
            System.assert(
                e.getMessage().contains('Verification Document Type'),
                'Error message should reference Verification Document Type. Got: ' + e.getMessage()
            );
        }
        Test.stopTest();

        System.assert(deletionBlocked, 'Deletion should have been blocked for a verification document within the retention period.');
        System.assertEquals(
            1,
            [SELECT COUNT() FROM ContentDocument WHERE Id = :cd.Id],
            'ContentDocument should still exist after blocked deletion.'
        );
    }

    /*******************************************************************************************
    * @description Trigger should ALLOW deletion of a ContentDocument whose ContentVersion
    *              has NO Verification_Document_Type__c value.
    *******************************************************************************************/
    @isTest
    static void testTriggerAllowsDeletionNoVerificationDocType() {
        ContentVersion cv = createContentVersion('RegularDoc_NoDeletion', null);
        ContentDocument cd = [SELECT Id FROM ContentDocument WHERE Id = :cv.ContentDocumentId];

        Test.startTest();
        Boolean deletionSucceeded = false;
        try {
            delete cd;
            deletionSucceeded = true;
        } catch (DmlException e) {
            deletionSucceeded = false;
        }
        Test.stopTest();

        System.assert(deletionSucceeded, 'Deletion should succeed for a document without Verification_Document_Type__c.');
        System.assertEquals(
            0,
            [SELECT COUNT() FROM ContentDocument WHERE Id = :cd.Id],
            'ContentDocument should have been deleted.'
        );
    }

    /*******************************************************************************************
    * @description Batch-style bulk deletion with allOrNone=false should skip the protected
    *              document and delete the unprotected one.
    *******************************************************************************************/
    @isTest
    static void testBulkDeletionSkipsProtectedAndDeletesUnprotected() {
        ContentVersion cvProtected   = createContentVersion('BulkProtected', 'Driving License');
        ContentVersion cvUnprotected = createContentVersion('BulkUnprotected', null);

        List<ContentDocument> docsToDelete = [
            SELECT Id FROM ContentDocument
            WHERE Id IN (:cvProtected.ContentDocumentId, :cvUnprotected.ContentDocumentId)
        ];
        System.assertEquals(2, docsToDelete.size(), 'Both ContentDocuments should exist before deletion.');

        Test.startTest();
        Database.DeleteResult[] results = Database.delete(docsToDelete, false);
        Test.stopTest();

        Integer successCount = 0;
        Integer failCount    = 0;
        for (Database.DeleteResult dr : results) {
            if (dr.isSuccess()) {
                successCount++;
            } else {
                failCount++;
                System.assert(
                    dr.getErrors()[0].getMessage().contains('Verification Document Type'),
                    'Blocked record error should reference Verification Document Type.'
                );
            }
        }

        System.assertEquals(1, successCount, 'Exactly one document (unprotected) should have been deleted.');
        System.assertEquals(1, failCount,    'Exactly one document (protected) should have been blocked.');
        System.assertEquals(1, [SELECT COUNT() FROM ContentDocument WHERE Id = :cvProtected.ContentDocumentId],
            'Protected document should still exist.');
        System.assertEquals(0, [SELECT COUNT() FROM ContentDocument WHERE Id = :cvUnprotected.ContentDocumentId],
            'Unprotected document should have been deleted.');
    }

    /*******************************************************************************************
    * @description getRetentionDays() should return the value from App_Constants__mdt
    *              when the Verification_Doc_Retention_Days record exists and has a value.
    *******************************************************************************************/
    @isTest
    static void testGetRetentionDaysReturnsConfiguredValue() {
        Test.startTest();
        Integer retentionDays = ContentDocumentTriggerHandler.getRetentionDays();
        Test.stopTest();

        System.assertNotEquals(null,  retentionDays, 'Retention days should not be null.');
        System.assert(retentionDays > 0, 'Retention days should be a positive integer. Got: ' + retentionDays);
        System.assertEquals(90, retentionDays, 'Retention days should match the configured value of 90.');
    }

    /*******************************************************************************************
    * @description preventDeletionOfVerificationDocuments() should handle an empty list
    *              gracefully without throwing any exception.
    *******************************************************************************************/
    @isTest
    static void testPreventDeletionWithEmptyListHandledGracefully() {
        Test.startTest();
        try {
            ContentDocumentTriggerHandler.preventDeletionOfVerificationDocuments(new List<ContentDocument>());
            System.assert(true, 'Empty list should be processed without any exception.');
        } catch (Exception e) {
            System.assert(false, 'Unexpected exception for empty list: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /*******************************************************************************************
    * @description Multiple verification documents in the same batch should all be blocked.
    *******************************************************************************************/
    @isTest
    static void testMultipleVerificationDocsAllBlocked() {
        ContentVersion cv1 = createContentVersion('MultiVerificationDoc1', 'Aadhaar');
        ContentVersion cv2 = createContentVersion('MultiVerificationDoc2', 'Voter ID');

        List<ContentDocument> docsToDelete = [
            SELECT Id FROM ContentDocument
            WHERE Id IN (:cv1.ContentDocumentId, :cv2.ContentDocumentId)
        ];

        Test.startTest();
        Database.DeleteResult[] results = Database.delete(docsToDelete, false);
        Test.stopTest();

        Integer blockedCount = 0;
        for (Database.DeleteResult dr : results) {
            if (!dr.isSuccess()) blockedCount++;
        }

        System.assertEquals(2, blockedCount, 'Both verification documents should have been blocked.');
        System.assertEquals(1, [SELECT COUNT() FROM ContentDocument WHERE Id = :cv1.ContentDocumentId],
            'First verification document should still exist.');
        System.assertEquals(1, [SELECT COUNT() FROM ContentDocument WHERE Id = :cv2.ContentDocumentId],
            'Second verification document should still exist.');
    }
}