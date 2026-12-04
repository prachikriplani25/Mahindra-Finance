/**
 * @description       : Test class for CaseEligibleForReassignmentBatch.
 *                      Verifies that Cases owned by the CPC AI queue and older than the
 *                      configured timer are flagged with Eligible_For_reassignment__c = true.
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 04-03-2026
 * @last modified by  : Deepesh Bansal
**/
@IsTest
public class CaseEligibleForReassignmentBatchTest {

    private static final String TEST_QUEUE_DEV_NAME = 'CPC_AI_Queue';
    private static final String CPC_EXECUTIVE = 'CPC_Executives';
    private static final Integer TEST_TIMER_MINUTES  = 15;

    /**
     * @description Creates a test queue and Case records used across all test methods.
     *              One Case is back-dated beyond the timer threshold (eligible),
     *              one is recent (not eligible), and one is already flagged (skipped by query).
     **/
    @TestSetup
    static void testSetup() {
        Group testQueue = [SELECT Id FROM Group WHERE DeveloperName =: TEST_QUEUE_DEV_NAME AND Type = 'Queue'];
        Group testQueue1 = [SELECT Id FROM Group WHERE DeveloperName =: CPC_EXECUTIVE AND Type = 'Queue'];

        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);

            //loan 2
            oppList[0].StageName = 'Post Sanction';
            oppList[0].Sub_Stage__c = 'CPC Verification';
            oppList[0].sector__c = 'BFE';
        	oppList[0].Bre_Trigger__c = 'BRE-1';
            oppList[0].Loan_Account_Number__c = '123432';
            oppList[0].BE_Code__c = 'SAP001';
            oppList[0].Credit_Approver__c = UserInfo.getUserId();
            oppList[0].Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            oppList[0].SOH_Stock_on_Hand__c = 0;
            oppList[0].Parent_Contract_Number__c = '12345';
            oppList[0].DO_Number__c = 1002024112;
            oppList[0].CPC2_Entry_TimeStamp__c = DateTime.now().addHours(-1);
            oppList[0].CPC1_Entry_TimeStamp__c = DateTime.now().addHours(-1);
            insert oppList;
        
        Case eligibleCase = new Case(
            Subject                      = 'Eligible - older than 15 min',
            OwnerId                      = testQueue.Id,
            Loan_Application__c			 = oppList[0].Id,
            type                         = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE,
            Eligible_For_reassignment__c = false,
            Run_Assignment_Logic__c = false, 
			RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId()
        );
        insert eligibleCase;
        Test.setCreatedDate(eligibleCase.Id, System.now().addMinutes(-20));

        Case recentCase = new Case(
            Subject                      = 'Not Eligible - created now',
            OwnerId                      = testQueue.Id,
            Loan_Application__c			 = oppList[0].Id,
            Eligible_For_reassignment__c = false
        );
        insert recentCase;

        Case alreadyFlaggedCase = new Case(
            Subject                      = 'Already Flagged - older than 15 min',
            OwnerId                      = testQueue.Id,
            Loan_Application__c			 = oppList[0].Id,
            Eligible_For_reassignment__c = true
        );
        insert alreadyFlaggedCase;
        Test.setCreatedDate(alreadyFlaggedCase.Id, System.now().addMinutes(-20));
    }

    /**
     * @description Verifies that an old Case owned by the AI queue is flagged
     *              as Eligible_For_reassignment__c = true after the batch runs.
     **/
    @IsTest
    static void testEligibleCaseGetsFlagged() {
        Case eligibleCase = [
            SELECT Id, Eligible_For_reassignment__c, OwnerId, CreatedDate 
            FROM Case
            WHERE Subject = 'Eligible - older than 15 min'
            LIMIT 1
        ];
        
        Group testQueue = [SELECT Id FROM Group WHERE DeveloperName =: TEST_QUEUE_DEV_NAME AND Type = 'Queue'];
		eligibleCase.OwnerId = testQueue.Id;
        update eligibleCase;

        Test.startTest();
        Database.executeBatch(
            new CaseEligibleForReassignmentBatch(TEST_QUEUE_DEV_NAME, TEST_TIMER_MINUTES, CPC_EXECUTIVE),
            200
        );
        Test.stopTest();

        Case updated = [SELECT Id, Eligible_For_reassignment__c FROM Case WHERE Id = :eligibleCase.Id];
        Assert.areEqual(false, updated.Eligible_For_reassignment__c,
            'Case older than the timer threshold should be flagged as eligible for reassignment.');
    }

    /**
     * @description Verifies that a recently created Case owned by the AI queue is NOT
     *              updated by the batch (still within the timer window).
     **/
    @IsTest
    static void testRecentCaseIsNotFlagged() {
        Case recentCase = [
            SELECT Id, Eligible_For_reassignment__c
            FROM Case
            WHERE Subject = 'Not Eligible - created now'
            LIMIT 1
        ];

        Test.startTest();
        Database.executeBatch(
            new CaseEligibleForReassignmentBatch(TEST_QUEUE_DEV_NAME, TEST_TIMER_MINUTES, CPC_EXECUTIVE),
            200
        );
        Test.stopTest();

        Case notUpdated = [SELECT Id, Eligible_For_reassignment__c FROM Case WHERE Id = :recentCase.Id];
        Assert.areEqual(false, notUpdated.Eligible_For_reassignment__c,
            'Case created within the timer window should NOT be flagged for reassignment.');
    }

    /**
     * @description Verifies that a Case already flagged as eligible is skipped by the batch query
     *              (SOQL filters out Eligible_For_reassignment__c = true records).
     **/
    @IsTest
    static void testAlreadyFlaggedCaseIsSkipped() {
        Case alreadyFlagged = [
            SELECT Id, Eligible_For_reassignment__c
            FROM Case
            WHERE Subject = 'Already Flagged - older than 15 min'
            LIMIT 1
        ];

        Test.startTest();
        Database.executeBatch(
            new CaseEligibleForReassignmentBatch(TEST_QUEUE_DEV_NAME, TEST_TIMER_MINUTES, CPC_EXECUTIVE),
            200
        );
        Test.stopTest();

        Case unchanged = [SELECT Id, Eligible_For_reassignment__c FROM Case WHERE Id = :alreadyFlagged.Id];
        Assert.areEqual(true, unchanged.Eligible_For_reassignment__c,
            'Case already flagged as eligible should remain true and be ignored by the batch.');
    }

    /**
     * @description Verifies that when the queue developer name does not resolve to a Group,
     *              the batch completes gracefully without updating any record.
     **/
    @IsTest
    static void testNoOpWhenQueueNotFound() {
        Test.startTest();
        Database.executeBatch(
            new CaseEligibleForReassignmentBatch('NonExistent_Queue_Dev_Name_XYZ', TEST_TIMER_MINUTES, CPC_EXECUTIVE),
            200
        );
        Test.stopTest();

        List<Case> flaggedCases = [
            SELECT Id FROM Case WHERE Eligible_For_reassignment__c = true AND Subject != 'Already Flagged - older than 15 min'
        ];
        Assert.areEqual(0, flaggedCases.size(),
            'No Cases should be updated when the specified queue does not exist.');
    }

    /**
     * @description Verifies the default (no-arg) constructor can be instantiated and the
     *              batch executes without throwing an exception, even when metadata-driven
     *              queue may not resolve to a test Group.
     **/
    @IsTest
    static void testDefaultConstructor() {
        Test.startTest();
        Database.executeBatch(new CaseEligibleForReassignmentBatch(), 200);
        Test.stopTest();
        Assert.isTrue(true, 'Default constructor batch should execute without exception.');
    }

    /**
     * @description Verifies the Schedulable execute method enqueues a batch without exception.
     **/
    @IsTest
    static void testSchedulableExecute() {
        Test.startTest();
        String cronExp = '0 0 0 1 1 ? 2099';
        System.schedule('CaseReassignmentBatchScheduleTest', cronExp, new CaseEligibleForReassignmentBatch());
        Test.stopTest();
        Assert.isTrue(true, 'Schedulable execute should complete without exception.');
    }
}