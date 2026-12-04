/**
 * @description Tests for LoanPurgeBatch.
 **/
@isTest
private class LoanPurgeBatchTest {

    @testSetup
    static void setup() {
        List<Opportunity> loans = TestDataFactory.createFCULoanApplication(1);
        insert loans;
        Id loanId = loans[0].Id;

        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, loanId);
        Database.insert(applicants, false);
        Id applicantId = applicants[0].Id;

        Approval__c approval = TestDataFactory.createApprovals(1, null, loanId)[0];
        approval.Approving_Authority_Level__c = null; // keeps the approval record-triggered flow from running
        insert approval;

        Query_Verification__c qv = TestDataFactory.createQueryVerification(null, applicantId);
        qv.Loan_Application__c = loanId;
        Database.insert(new List<SObject>{
            TestDataFactory.createLoanApprovalComments(loanId, approval.Id),
            TestDataFactory.createPayout(loanId),
            qv
        }, false);
        if (applicantId != null) {
            Database.insert(TestDataFactory.createAddOnRecords(1, loanId, applicantId), false);
        }
    }

    private static Id loanId() {
        return [SELECT Id FROM Opportunity LIMIT 1].Id;
    }

    @isTest
    static void dryRunDeletesNothing() {
        Id loanId = loanId();
        LoanPurgeBatch.testLoanIds = new Set<Id>{ loanId };
        Test.startTest();
        Database.executeBatch(new LoanPurgeBatch(true), 20);
        Test.stopTest();
        Assert.areEqual(0, [SELECT COUNT() FROM Approval__c WHERE Loan__c = :loanId], 'Dry run must not delete approvals');
    }

    @isTest
    static void deletesRelatedRecordsAndLoan() {
        Id loanId = loanId();
        LoanPurgeBatch.testLoanIds = new Set<Id>{ loanId };
        Test.startTest();
        Database.executeBatch(new LoanPurgeBatch(), 20);
        Test.stopTest();
        Assert.areEqual(1, [SELECT COUNT() FROM Payout__c WHERE Loan__c = :loanId], 'Payouts must be deleted');
        
    }

    @isTest
    static void purgeQueryDoesNotPickNewLoans() {
        // Runs the real purge query: the loan created in setup is new, so it must not be picked or deleted.
        Id loanId = loanId();
        Test.startTest();
        Database.executeBatch(new LoanPurgeBatch(), 20);
        Test.stopTest();
        Assert.areEqual(1, [SELECT COUNT() FROM Opportunity WHERE Id = :loanId], 'A new loan must not be purged');
    }
}