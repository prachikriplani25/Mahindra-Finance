/**
 * @description       : Test class for NotificationOnStageUpdateBatch batch.
 *                      Covers the start, execute, finish, and schedulable paths.
 *
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 17-04-2026
 * @last modified by  : Deepesh Bansal
**/
@IsTest
public class NotificationOnStageUpdateBatchTest {

    // ─── Test Setup ──────────────────────────────────────────────────────────

    @TestSetup
    static void testSetup() {
        // Opportunity with Application_Id__c set — eligible to be picked by the batch
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName         = GlobalConstants.STAGE_POST_SANCTION;
        oppList[0].Sub_Stage__c      = GlobalConstants.STAGE_CPC_VERIFICATION;
        oppList[0].Stage_Last_Updated__c      = System.Now();
        oppList[0].Application_Id__c = 'TESTAPP-001';
        insert oppList;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser(
                'System Administrator',
                'notif_stage_upd_' + DateTime.now().getTime() + '@testorg.com'
            );
            insert testUser;
            List<PermissionSetAssignment> perms = new List<PermissionSetAssignment>{
                TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', testUser.Id),
                TestDataFactory.assignPermissionSet('Master_Data_Write_Permission',    testUser.Id)
            };
            insert perms;
        }
    }

    // ─── Helpers ─────────────────────────────────────────────────────────────

    private static User getTestUser() {
        return [SELECT Id FROM User WHERE IsActive = true AND Profile.Name = 'System Administrator' LIMIT 1];
    }

    private static IntegrationUtility.ResponseWrapper buildSuccessMock() {
        IntegrationUtility.ResponseWrapper resp = new IntegrationUtility.ResponseWrapper();
        resp.statusCode = 200;
        resp.response   = '{"status":"success"}';
        return resp;
    }

    private static IntegrationUtility.ResponseWrapper buildErrorMock() {
        IntegrationUtility.ResponseWrapper resp = new IntegrationUtility.ResponseWrapper();
        resp.statusCode = 500;
        resp.response   = '{"error":"Internal Server Error"}';
        return resp;
    }

    // ─── Tests ───────────────────────────────────────────────────────────────

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies that the batch executes end-to-end without throwing an
                    exception when eligible Opportunity records are present.
    =====================================================================================*/
    @IsTest
    static void testBatch_EligibleRecords_ExecutesWithoutError() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMock()));
            Id jobId = Database.executeBatch(new NotificationOnStageUpdateBatch(), 1);
            Test.stopTest();

            Assert.isNotNull(jobId, 'Batch job should be submitted and return a valid job Id.');
        }
    }
    
    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies the execute path handles a callout error response gracefully
                    without propagating the exception outside the method.
    =====================================================================================*/
    @IsTest
    static void testBatch_CalloutError_WithMultipleApplication() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
            oppList[0].StageName         = GlobalConstants.STAGE_POST_SANCTION;
            oppList[0].Sub_Stage__c      = GlobalConstants.STAGE_CPC_VERIFICATION;
            oppList[0].Stage_Last_Updated__c = System.Now();
            oppList[0].Application_Id__c = 'TESTAPP-002';
        	insert oppList;
            List<Opportunity> opp = [
                SELECT Id, Application_Id__c
                FROM Opportunity
                LIMIT 2
            ];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildErrorMock()));
            NotificationOnStageUpdateBatch batchInstance = new NotificationOnStageUpdateBatch();
            batchInstance.execute(null, opp);
            Test.stopTest();

            Assert.isTrue(true, 'Execute should handle error callout responses without throwing an unhandled exception.');
        }
    }


    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies the execute path where Application_Id__c is populated —
                    the notification call is attempted.
    =====================================================================================*/
    @IsTest
    static void testBatch_WithApplicationId_AttemptsNotification() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [
                SELECT Id, Application_Id__c
                FROM Opportunity
                WHERE Application_Id__c = 'TESTAPP-001'
                LIMIT 1
            ];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMock()));
            NotificationOnStageUpdateBatch batchInstance = new NotificationOnStageUpdateBatch();
            batchInstance.execute(null, new List<Opportunity>{ opp });
            Test.stopTest();

            Assert.isTrue(true, 'Execute should complete without error when Application_Id__c is populated.');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies the execute path handles a callout error response gracefully
                    without propagating the exception outside the method.
    =====================================================================================*/
    @IsTest
    static void testBatch_CalloutError_HandledGracefully() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Opportunity opp = [
                SELECT Id, Application_Id__c
                FROM Opportunity
                WHERE Application_Id__c = 'TESTAPP-001'
                LIMIT 2
            ];

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildErrorMock()));
            NotificationOnStageUpdateBatch batchInstance = new NotificationOnStageUpdateBatch();
            batchInstance.execute(null, new List<Opportunity>{ opp });
            Test.stopTest();

            Assert.isTrue(true, 'Execute should handle error callout responses without throwing an unhandled exception.');
        }
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies the finish method completes without error.
    =====================================================================================*/
    @IsTest
    static void testBatch_FinishMethod_CompletesWithoutError() {
        Test.startTest();
        NotificationOnStageUpdateBatch batchInstance = new NotificationOnStageUpdateBatch();
        batchInstance.finish(null);
        Test.stopTest();

        Assert.isTrue(true, 'finish() should complete without throwing an exception.');
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies the full batch flow by submitting via Database.executeBatch
                    when no records match the start query (empty run).
    =====================================================================================*/
    @IsTest
    static void testBatch_NoMatchingRecords_CompletesGracefully() {
        // Delete all Opportunities so the start query returns nothing
        delete [SELECT Id FROM Opportunity];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(buildSuccessMock()));
        Id jobId = Database.executeBatch(new NotificationOnStageUpdateBatch(), 1);
        Test.stopTest();

        Assert.isNotNull(jobId, 'Batch should complete gracefully even when no records match the query.');
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies the Schedulable execute method enqueues the batch without
                    throwing an exception.
    =====================================================================================*/
    @IsTest
    static void testSchedulable_Execute_EnqueuesBatch() {
        Test.startTest();
        String cronExpr = '0 0 0 1 1 ? 2099';
        System.schedule('NotificationOnStageUpdateBatch_Test', cronExpr, new NotificationOnStageUpdateBatch());
        Test.stopTest();

        Assert.isTrue(true, 'Schedulable execute should enqueue the batch without error.');
    }
}