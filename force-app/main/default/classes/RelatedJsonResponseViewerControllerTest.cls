@IsTest
private class RelatedJsonResponseViewerControllerTest {
    private static final String JSON_BODY = '{"result":{"status":"VALID"}}';

    @IsTest
    static void getLatestJsonFileBodyReturnsLinkedJsonFile() {
        Id recordId = UserInfo.getUserId();
        insertJsonFile(recordId, 'PAN_Verification', JSON_BODY);

        Test.startTest();
        String jsonBody = RelatedJsonResponseViewerController.getLatestJsonFileBody(recordId, 'PAN_Verification');
        Test.stopTest();

        System.assertEquals(JSON_BODY, jsonBody);
    }

    @IsTest
    static void getLatestJsonFileBodyMatchesJsonFileNameToTitle() {
        Id recordId = UserInfo.getUserId();
        insertJsonFile(recordId, 'Voter_ID_Verification', JSON_BODY);

        String jsonBody = RelatedJsonResponseViewerController.getLatestJsonFileBody(recordId, 'Voter_ID_Verification.json');

        System.assertEquals(JSON_BODY, jsonBody);
    }

    @IsTest
    static void getLatestJsonFileBodyRequiresFileName() {
        try {
            RelatedJsonResponseViewerController.getLatestJsonFileBody(UserInfo.getUserId(), null);
            System.assert(false, 'Expected an exception when fileName is blank.');
        } catch (AuraHandledException ex) {
            System.assert(String.isNotBlank(ex.getMessage()));
        }
    }

    private static void insertJsonFile(Id recordId, String title, String payload) {
        ContentVersion contentVersion = new ContentVersion();
        contentVersion.Title = title;
        contentVersion.PathOnClient = title + '.json';
        contentVersion.VersionData = Blob.valueOf(payload);
        contentVersion.FirstPublishLocationId = recordId;
        insert contentVersion;
    }
}