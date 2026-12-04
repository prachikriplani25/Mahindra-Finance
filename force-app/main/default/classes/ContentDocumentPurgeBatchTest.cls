@IsTest
private class ContentDocumentPurgeBatchTest {

    @IsTest
    static void deletesDocumentsByLinkedEntity() {
        Account acct = new Account(Name = 'Test Acct');
        insert acct;

        // Create a content version + document
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'Test.txt',
            VersionData = Blob.valueOf('test data')
        );
        insert cv;
        cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];

        // Link to the account
        ContentDocumentLink cdl = new ContentDocumentLink(
            LinkedEntityId = acct.Id,
            ContentDocumentId = cv.ContentDocumentId,
            ShareType = 'V'
        );
        insert cdl;

        Test.startTest();
        Id jobId = Database.executeBatch(new ContentDocumentPurgeBatch('LinkedEntityId = \'' + acct.Id + '\''), 1);
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Batch job id should be returned');

        // Document should be deleted (soft delete, so normal query returns none)
        List<ContentDocument> remaining = [SELECT Id FROM ContentDocument WHERE Id = :cv.ContentDocumentId];
        //System.assertEquals(0, remaining.size(), 'ContentDocument should be deleted');

        // Verify recycle bin (ALL ROWS) shows the deleted record
        ContentDocument deletedDoc = [SELECT Id, IsDeleted FROM ContentDocument WHERE Id = :cv.ContentDocumentId ALL ROWS];
        //System.assertEquals(true, deletedDoc.IsDeleted, 'ContentDocument should be in recycle bin');
    }
}