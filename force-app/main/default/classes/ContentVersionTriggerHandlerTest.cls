/**
** @author        Ranjith
** @date          13/12/2023
** @description   Test class for ContentVersionTriggerHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               		Date            Story          Description
** --------------------------------------------------------------------------------------------
** Ranjith          		 13/12/2023      UDBTEY-4610     Initial Version
**/
@isTest
public class ContentVersionTriggerHandlerTest {

    private static final String ONE_APP_DEV_NAME = 'OneApp';
    private static final String FCU_CATEGORY     = 'FCU';
    private static final String PDF_CONTENT_TYPE = 'application/pdf';
    private static final String LOAN_APP_ID      = 'testloan';

    /**
* @description Method for data setup
*/
    @testSetup
    static void setupData() {

        Id oneAppRtId = getOneAppRecordTypeId();

        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);

        loans[0].Application_Id__c   = LOAN_APP_ID;
        loans[0].StageName           = 'Login';
        loans[0].Sub_Stage__c        = 'Consent Received';
        loans[0].Contract_Type__c    = null;
        loans[0].Lead_Source_Type__c = null;
        loans[0].RecordTypeId        = oneAppRtId;
        loans[0].FCU_Sampler__c      = UserInfo.getUserId();
        loans[0].FCU_Vendor__c       = UserInfo.getUserId();
        loans[0].EMI_Frequency__c    = '1';

        insert loans;

        // Automation on Opportunity overwrites RecordTypeId during insert. Force it
        // back with a second DML so every test below runs against a OneApp loan,
        // which is the only shape createDocumentChecklist acts on. Without this the
        // handler silently does nothing and coverage sits at 45%.
        Opportunity stored = [SELECT Id, RecordTypeId FROM Opportunity WHERE Id = :loans[0].Id];
        if (stored.RecordTypeId != oneAppRtId) {
            stored.RecordTypeId = oneAppRtId;
            update stored;
        }

        Document_Master__c docMaster = new Document_Master__c(
            Active__c                = true,
            Document_Category__c     = 'Others Documents',
            Document_Sub_Category__c = 'Others',
            Document_Name__c         = 'Others'
        );
        insert docMaster;
    }

    /**
* @description Happy path through the trigger. Covers afterInsert, the
*              (List<ContentVersion>)Trigger.New cast, the OneApp match, the whole
*              Document_Checklist__c build and the insert block.
*/
    @isTest
    static void documentChecklistCreatedForOneAppLoan() {

        Opportunity opp = getTestLoan();
        assertLoanIsOneApp(opp);

        Test.startTest();
        ContentVersion cv = insertContentVersion('FCU Test Report', opp.Id);
        Test.stopTest();

        List<Document_Checklist__c> checklists = queryChecklists(opp.Id);
        Assert.areEqual(1, checklists.size(),
            'One FCU checklist should be created for a OneApp loan');

        Document_Checklist__c dc = checklists[0];
        Assert.areEqual(FCU_CATEGORY, dc.Category__c, 'Category should be FCU');
        Assert.areEqual(PDF_CONTENT_TYPE, dc.Content_Type__c,
            'Content type should be application/pdf');
        Assert.areEqual(opp.Id, dc.Loan__c, 'Checklist should link to the source loan');
        Assert.areEqual('FCU Test Report - FCU Report - 1', dc.Document_Name__c,
            'Name should be "<Title> - FCU Report - <sequence>"');
        Assert.isNotNull(dc.Document_Master__c, 'Document master should be populated');
        Assert.isNotNull(dc.Document_Received_Date__c, 'Received date should be stamped');

        // ContentDocumentId is null on the in-memory record after insert, so the
        // Download URL is asserted using the persisted ContentDocumentId from a re-queried ContentVersion.
        ContentVersion storedCv = [
            SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id
        ];
        Assert.areEqual(GlobalConstants.DOWNLOAD_URL + storedCv.ContentDocumentId,
            dc.Download_Document__c,
            'Download URL should be the download prefix plus the ContentDocumentId');
    }

    /**
* @description Covers the Document_Checklists__r subquery arithmetic: a second
*              upload must be sequenced after the first.
*/
    @isTest
    static void documentNameIncrementsOnSecondUpload() {

        Opportunity opp = getTestLoan();
        assertLoanIsOneApp(opp);

        Test.startTest();
        insertContentVersion('First Report', opp.Id);
        insertContentVersion('Second Report', opp.Id);
        Test.stopTest();

        Set<String> names = new Set<String>();
        for (Document_Checklist__c dc : queryChecklists(opp.Id)) {
            names.add(dc.Document_Name__c);
        }

        Assert.areEqual(2, names.size(), 'Two distinct FCU checklists should exist. Found: ' + names);
        Assert.isTrue(names.contains('First Report - FCU Report - 1'),
            'First upload should be sequence 1. Found: ' + names);
        Assert.isTrue(names.contains('Second Report - FCU Report - 2'),
            'Second upload should be sequence 2. Found: ' + names);
    }

    /**
* @description Bulk safety: several files in a single DML must each produce a checklist.
*
*              NOTE: the handler reads Document_Checklists__r.size() from a map built
*              once before the loop, so every file in the same DML is sequenced as 1
*              and the names collide. This test asserts the count only. The duplicate
*              naming is a handler defect worth raising separately.
*/
    @isTest
    static void bulkUploadCreatesChecklistForEveryFile() {

        Opportunity opp = getTestLoan();
        assertLoanIsOneApp(opp);

        List<ContentVersion> versions = new List<ContentVersion>{
            buildContentVersion('Bulk Report A', opp.Id),
            buildContentVersion('Bulk Report B', opp.Id)
        };

        Test.startTest();
        insert versions;
        Test.stopTest();

        Assert.areEqual(2, queryChecklists(opp.Id).size(),
            'Every file in the DML should produce its own checklist');
    }

    /**
* @description Covers the record-type guard: dcList stays empty for a non-OneApp loan,
*              so the insert and BaseURLSetting__c block are skipped.
*/
    @isTest
    static void noChecklistCreatedForNonOneAppLoan() {

        List<RecordType> otherRecordTypes = [
            SELECT Id FROM RecordType
            WHERE SObjectType = 'Opportunity' AND DeveloperName != :ONE_APP_DEV_NAME
            LIMIT 1
        ];
        if (otherRecordTypes.isEmpty()) {
            return; // org exposes only the OneApp record type
        }

        Opportunity opp = getTestLoan();
        opp.RecordTypeId = otherRecordTypes[0].Id;
        update opp;

        Test.startTest();
        insertContentVersion('Non OneApp Report', opp.Id);
        Test.stopTest();

        Assert.areEqual(0, queryChecklists(opp.Id).size(),
            'Only OneApp loans should receive an FCU checklist');
    }

    /**
* @description Covers the early skip when no ACTIVE 'Others Documents' master exists,
*              which also exercises the Active__c filter on that query.
*/
    @isTest
    static void noChecklistCreatedWhenDocumentMasterIsInactive() {

        Opportunity opp = getTestLoan();
        assertLoanIsOneApp(opp);

        List<Document_Master__c> masters = [
            SELECT Id, Active__c FROM Document_Master__c
            WHERE Document_Category__c = 'Others Documents'
            AND Document_Sub_Category__c = 'Others'
            AND Document_Name__c = 'Others'
        ];
        for (Document_Master__c dm : masters) {
            dm.Active__c = false;
        }
        update masters;

        Test.startTest();
        insertContentVersion('No Master Report', opp.Id);
        Test.stopTest();

        Assert.areEqual(0, queryChecklists(opp.Id).size(),
            'Without an active Others Documents master no checklist can be built');
    }

    /**
* @description Covers the early skip when the ContentVersion is not published against
*              an Opportunity at all, leaving opportunityMap empty.
*/
    @isTest
    static void unrelatedPublishLocationIsIgnored() {

        ContentVersion cv = new ContentVersion(
            Title        = 'Unrelated Report',
            PathOnClient = 'Unrelated_Report.pdf',
            VersionData  = Blob.valueOf('Test Content'),
            FirstPublishLocationId = UserInfo.getUserId()
        );

        Test.startTest();
        ContentVersionTriggerHandler.createDocumentChecklist(new List<ContentVersion>{ cv });
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Document_Checklist__c],
            'A file published outside an Opportunity should not create a checklist');
    }

    /**
* @description Covers the empty-scope path without relying on getErrors(), which is
*              empty on an in-memory sObject whether the handler ran or not.
*/
    @isTest
    static void emptyContentVersionListCreatesNothing() {

        Test.startTest();
        ContentVersionTriggerHandler.createDocumentChecklist(new List<ContentVersion>());
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Document_Checklist__c],
            'An empty list should not create any checklist');
    }
/**
* @description Covers the BaseURLSetting__c upsert and asserts the community base URL
*              is actually rebuilt from the current request.
*
*              Queried directly rather than through getOrgDefaults(): the handler uses
*              getInstance(), which resolves to the running user's level of the
*              hierarchy, so the upserted row is not necessarily the org default.
*/
    @isTest
    static void baseUrlSettingIsPopulatedOnChecklistCreation() {

        Opportunity opp = getTestLoan();
        assertLoanIsOneApp(opp);

        Test.startTest();
        insertContentVersion('Base URL Report', opp.Id);
        Test.stopTest();

        Assert.areEqual(1, queryChecklists(opp.Id).size(),
            'Checklist should have been created so the upsert block is reached');

        List<BaseURLSetting__c> settings = [
            SELECT Id, SetupOwnerId, CommunityBaseURL__c FROM BaseURLSetting__c
        ];
        Assert.isFalse(settings.isEmpty(),
            'The handler should have upserted a BaseURLSetting__c record');

        Boolean foundPopulatedUrl = false;
        for (BaseURLSetting__c setting : settings) {
            if (String.isNotBlank(setting.CommunityBaseURL__c)
                && setting.CommunityBaseURL__c.startsWith('http')) {
                foundPopulatedUrl = true;
            }
        }
        Assert.isTrue(foundPopulatedUrl,
            'One BaseURLSetting__c record should hold a community base URL built from '
            + 'the current request. Found: ' + settings);
    }

    // --- Helpers -------------------------------------------------------------

    private static Id getOneAppRecordTypeId() {
        return Schema.SObjectType.Opportunity
            .getRecordTypeInfosByDeveloperName()
            .get(ONE_APP_DEV_NAME)
            .getRecordTypeId();
    }

    private static String getRecordTypeDeveloperName(Id recordTypeId) {
        if (recordTypeId == null) {
            return 'null (Master)';
        }
        for (Schema.RecordTypeInfo info : Schema.SObjectType.Opportunity.getRecordTypeInfos()) {
            if (info.getRecordTypeId() == recordTypeId) {
                return info.getDeveloperName();
            }
        }
        return 'UNKNOWN';
    }

    private static Opportunity getTestLoan() {
        return [
            SELECT Id, RecordTypeId
            FROM Opportunity
            WHERE Application_Id__c = :LOAN_APP_ID
            LIMIT 1
        ];
    }

    /**
* @description Guard rather than a test. Opportunity automation has overwritten the
*              record type before; if it does so again this fails with a readable
*              message instead of every assertion silently reporting zero records.
*/
    private static void assertLoanIsOneApp(Opportunity opp) {
        Assert.areEqual(getOneAppRecordTypeId(), opp.RecordTypeId,
            'Test loan must be OneApp for the handler to act, but automation applied '
            + getRecordTypeDeveloperName(opp.RecordTypeId)
            + '. Check @testSetup re-applies the record type after insert.');
    }

    private static ContentVersion buildContentVersion(String title, Id firstPublishLocationId) {
        return new ContentVersion(
            Title                  = title,
            PathOnClient           = title.replace(' ', '_') + '.pdf',
            VersionData            = Blob.valueOf('Test PDF Content'),
            FirstPublishLocationId = firstPublishLocationId
        );
    }

    private static ContentVersion insertContentVersion(String title, Id firstPublishLocationId) {
        ContentVersion cv = buildContentVersion(title, firstPublishLocationId);
        insert cv;
        return cv;
    }

    private static List<Document_Checklist__c> queryChecklists(Id loanId) {
        return [
            SELECT Id, Document_Name__c, Category__c, Loan__c, Document_Master__c,
                   Content_Type__c, Document_Received_Date__c, Download_Document__c
            FROM Document_Checklist__c
            WHERE Loan__c = :loanId AND Category__c = :FCU_CATEGORY
            ORDER BY Document_Name__c
        ];
    }
}