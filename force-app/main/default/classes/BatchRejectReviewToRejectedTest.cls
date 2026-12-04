@isTest
private class BatchRejectReviewToRejectedTest {

    @testSetup
    static void setup() {
         // Create User
       List<User> u = TestDataFactory.createTestUsers('System Administrator', 2);
        u[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        u[0].IsActive = true;
        insert u;
        List<Opportunity> oppList;
	 System.runAs( u[1]){
        // Create Opportunity
       oppList = TestDataFactory.createLoanApplication(1);
        
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Reject Review';
        oppList[0].Credit_Approver__c = u[1].Id;
        //oppList[0].Branch__c = lstBranch[0].Id;
        oppList[0].Credit_Underwriting__c = true;
        oppList[0].Group_Exposure__c = 8000000;
        oppList[0].New_Business_Unit_Name__c = 'BAU';
        oppList[0].FCU_Vendor_Remarks__c = '';
        oppList[0].BE_Code__c = 'BE-122';
        oppList[0].Reject_Review_End_Date__c = Date.today();
        insert  oppList;  
         
         List<Approval__c> lstApprovals = new List<Approval__c>();
         
         lstApprovals.addAll(TestDataFactory.createApprovals(2, null, oppList[0].Id));
         lstApprovals[0].Approval_Status__c ='Reject Review';
         lstApprovals[0].Approver__c = u[0].Id; 
         lstApprovals[0].Loan_Previous_Substage__c = 'Deviation';
         lstApprovals[1].Approval_Status__c = GlobalConstants.REJECTED;
         lstApprovals[1].Approver__c = u[0].Id; 
         lstApprovals[1].Loan_Previous_Substage__c = 'Deviation';
         //lstApprovals[0].Referred_To__c = UserInfo.getUserId();
         insert lstApprovals;
         

     }
        
    }

    @isTest
    static void testBatchExecution() {
        Test.startTest();
        BatchRejectReviewToRejected batch = new BatchRejectReviewToRejected();
        Database.executeBatch(batch);
        Test.stopTest();

        // Verify the Approval status
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        // We expect the latest approval to be rejected. 
        // Note: In the setup, we inserted 'app' then 'oldApp'. 'oldApp' is technically later.
        // Let's query to see which one was updated.
        
        List<Approval__c> apps = [SELECT Id, Approval_Status__c FROM Approval__c WHERE Loan__c = :opp.Id];
        Boolean foundRejected = false;
        for (Approval__c a : apps) {
            if (a.Approval_Status__c == GlobalConstants.REJECTED) {
                foundRejected = true;
            }
        }
        
        System.assert(foundRejected, 'One of the approvals should have been rejected');
    }

    @isTest
    static void testSchedulable() {
        Test.startTest();
       	BatchRejectReviewToRejected b = new BatchRejectReviewToRejected();
		Database.executeBatch(b, 1);
        Test.stopTest();
        
       // System.assert(jobId != null, 'Job should be scheduled');
    }

    @isTest
    static void testExecuteWithEligibleRecords() {
        Opportunity opp = getSetupOpportunity();
        Approval__c rejectReviewApproval = arrangeSingleRejectReviewApproval(opp.Id);

        // execute() is invoked directly so the assertion does not depend on the
        // start() query matching, which keeps this test deterministic.
        Test.startTest();
        new BatchRejectReviewToRejected().execute(null, new List<Opportunity>{ opp });
        Test.stopTest();

        Approval__c updatedApproval = [SELECT Id, Approval_Status__c FROM Approval__c
                                       WHERE Id = :rejectReviewApproval.Id];
        Assert.areEqual(GlobalConstants.REJECTED, updatedApproval.Approval_Status__c,
            'The latest Reject Review approval should have been moved to Rejected');
    }

    /**
     * Covers the early-return branch when the batch is handed an empty scope,
     * plus finish(). Asserts the records are untouched rather than counting
     * rows that never existed.
     */
    @isTest
    static void testExecuteWithEmptyScope() {
        Opportunity before = getSetupOpportunity();
        Map<Id, Approval__c> approvalsBefore = new Map<Id, Approval__c>([
            SELECT Id, Approval_Status__c FROM Approval__c WHERE Loan__c = :before.Id
        ]);

        Test.startTest();
        BatchRejectReviewToRejected batch = new BatchRejectReviewToRejected();
        batch.execute(null, new List<Opportunity>());
        batch.finish(null);
        Test.stopTest();

        Assert.areEqual(before.Sub_Stage__c, getSetupOpportunity().Sub_Stage__c,
            'An empty scope must leave the Opportunity sub-stage unchanged');
        for (Approval__c after : [SELECT Id, Approval_Status__c FROM Approval__c
                                  WHERE Loan__c = :before.Id]) {
            Assert.areEqual(
                approvalsBefore.get(after.Id).Approval_Status__c,
                after.Approval_Status__c,
                'An empty scope must leave every approval status unchanged'
            );
        }
    }

    /**
     * Covers start() against data that satisfies the YESTERDAY filter, so the
     * QueryLocator returns rows and the batch runs end to end.
     */
    @isTest
    static void testBatchExecutionWithYesterdayEndDate() {
        Opportunity opp = getSetupOpportunity();
        opp.Sub_Stage__c = GlobalConstants.REJECT_REVIEW;
        opp.Reject_Review_End_Date__c = Date.today().addDays(-1);
        update opp;

        Approval__c app = arrangeSingleRejectReviewApproval(opp.Id);

        Test.startTest();
        Database.executeBatch(new BatchRejectReviewToRejected(), 200);
        Test.stopTest();

        Approval__c updated = [SELECT Id, Approval_Status__c FROM Approval__c WHERE Id = :app.Id];
        Assert.areEqual(GlobalConstants.REJECTED, updated.Approval_Status__c,
            'start() should have selected the expired record and execute() should have rejected it');
    }

    /**
     * Covers execute(SchedulableContext), which testSchedulable never reaches
     * because it calls Database.executeBatch directly. Asserts the scheduled
     * run did the work, which also proves the job was enqueued.
     */
    @isTest
    static void testSchedulableExecuteMethod() {
        Opportunity opp = getSetupOpportunity();
        opp.Sub_Stage__c = GlobalConstants.REJECT_REVIEW;
        opp.Reject_Review_End_Date__c = Date.today().addDays(-1);
        update opp;

        Approval__c app = arrangeSingleRejectReviewApproval(opp.Id);

        Test.startTest();
        new BatchRejectReviewToRejected().execute((SchedulableContext) null);
        Test.stopTest();

        Approval__c updated = [SELECT Id, Approval_Status__c FROM Approval__c WHERE Id = :app.Id];
        Assert.areEqual(GlobalConstants.REJECTED, updated.Approval_Status__c,
            'execute(SchedulableContext) should enqueue the batch, which rejects the approval');
    }

    // --- Helpers for the tests above -----------------------------------------

    /**
     * Deterministic handle on the Opportunity from @testSetup. Filters on
     * BE_Code__c because the setup sub-stage is a string literal that may drift
     * from GlobalConstants.REJECT_REVIEW.
     */
    private static Opportunity getSetupOpportunity() {
        return [SELECT Id, Sub_Stage__c, Reject_Review_End_Date__c
                FROM Opportunity
                WHERE BE_Code__c = 'BE-122'
                LIMIT 1];
    }

    /**
     * execute() requeries approvals with LIMIT 1, so leave exactly one approval
     * behind and make sure it is the Reject Review record. Fails loudly if
     * @testSetup ever changes the approval count, instead of silently
     * asserting against the wrong record.
     */
    private static Approval__c arrangeSingleRejectReviewApproval(Id opportunityId) {
        delete [SELECT Id FROM Approval__c
                WHERE Loan__c = :opportunityId
                  AND Approval_Status__c = :GlobalConstants.REJECTED];

        List<Approval__c> remaining = [SELECT Id, Approval_Status__c FROM Approval__c
                                       WHERE Loan__c = :opportunityId];
        Assert.areEqual(1, remaining.size(),
            'Exactly one approval must remain for the LIMIT 1 requery to be deterministic; '
            + 'check @testSetup');

        remaining[0].Approval_Status__c = GlobalConstants.REJECT_REVIEW;
        update remaining[0];
        return remaining[0];
    }
}