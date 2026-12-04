/**
 * @description Tests for RCU approval without ProcessInstance (Option 1):
 *              RCUApprovalService, RCUStartApprovalAction, RCUApprovalCheckAction and the custom-path changes in
 *              FCUApprovalHandler, FCURecallApprovalProcess and ShowApprovalAccordingToUserLevel.
 *              Approval__c records are inserted without Approving_Authority_Level__c so the record-triggered
 *              flow Loan_Application_Approval_Process does not run; each test drives the path explicitly.
 **/
@isTest
private class RCUApprovalServiceTest {

    @testSetup
    static void setup() {
        // The approval screen reads approval comments WITH USER_MODE, so the running user needs field access.
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Set<Id> assigned = new Set<Id>();
            for (PermissionSetAssignment psa : [SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId = :UserInfo.getUserId()]) {
                assigned.add(psa.PermissionSetId);
            }
            List<PermissionSetAssignment> toAssign = new List<PermissionSetAssignment>();
            for (PermissionSet ps : [SELECT Id FROM PermissionSet WHERE Name IN ('All_Objects_Fields_Read_Access', 'FCU_OneApp_Permission')]) {
                if (!assigned.contains(ps.Id)) {
                    toAssign.add(new PermissionSetAssignment(AssigneeId = UserInfo.getUserId(), PermissionSetId = ps.Id));
                }
            }
            Database.insert(toAssign, false);
        }
        // Sampler / Vendor are another user; the running user is FCU Manager (submitter) and RCU approver.
        // FCU_Status_validation_Rule blocks the FCU Manager from setting FCU Status, so these tests also prove that
        // the custom path saves the approval-process field updates like the approval process did (without that rule).
        User otherUser = [SELECT Id FROM User WHERE IsActive = true AND UserType = 'Standard'
                          AND Id != :UserInfo.getUserId() LIMIT 1];
        List<Opportunity> loans = TestDataFactory.createFCULoanApplication(1);
        loans[0].FCU_Vendor__c = otherUser.Id;
        loans[0].FCU_Sampler__c = otherUser.Id;
        loans[0].FCU_Manager__c = UserInfo.getUserId();
        loans[0].FCU_Approver__c = UserInfo.getUserId();
        loans[0].Credit_Approver__c = UserInfo.getUserId();
        loans[0].FCU_Status__c = 'FCU Sampled';
        loans[0].FCU_Sampled_Status__c = 'Refer to Credit';
        insert loans;
    }

    private static Opportunity getLoan() {
        return [SELECT Id, FCU_Status__c, Credit_Approval_Status__c, Approved_Date_Time__c, FCU_Approver__c
                FROM Opportunity LIMIT 1];
    }

    private static Approval__c insertRcuApproval(Id loanId, Id approverId, Boolean isCustom) {
        Approval__c approval = TestDataFactory.createApprovals(1, null, loanId)[0];
        approval.Type__c = GlobalConstants.FCU;
        approval.Approving_Authority_Level__c = null; // keeps Loan_Application_Approval_Process from running
        approval.Approval_Status__c = GlobalConstants.SUBMITTED;
        approval.Approver__c = approverId;
        approval.Referred_To__c = null;
        approval.Is_Custom_RCU_Approval__c = isCustom;
        insert approval;
        return approval;
    }

    private static FCUApprovalHandler.ApproveRecordWrapper buildWrapper(Id loanId, String action, Boolean isFinal, Id nextApprover) {
        FCUApprovalHandler.ApproveRecordWrapper wrapper = new FCUApprovalHandler.ApproveRecordWrapper();
        wrapper.strRecordId = loanId;
        wrapper.strActualApproverName = 'RCU Approver';
        wrapper.strComment = 'RCU approval comment for unit test';
        wrapper.strApprovalType = action;
        wrapper.strObjectType = 'Opportunity';
        wrapper.loanAmount = 1000;
        wrapper.boolReturnToL0 = false;
        wrapper.isUWApproval = true;
        wrapper.isFinalApproval = isFinal;
        wrapper.nextApprover = nextApprover;
        return wrapper;
    }

    private static Integer countProcessInstances(Id loanId) {
        return [SELECT COUNT() FROM ProcessInstance WHERE TargetObjectId = :loanId];
    }

    @isTest
    static void startApprovalSwitchInactiveKeepsOldPath() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), false);
        RCUApprovalService.switchOverride = false;

        Test.startTest();
        List<Boolean> results = RCUStartApprovalAction.startApproval(new List<Id>{ approval.Id });
        Test.stopTest();

        Assert.areEqual(false, results[0], 'Switch Inactive must keep the FCU_Approval submit');
        Assert.areEqual(false, [SELECT Is_Custom_RCU_Approval__c FROM Approval__c WHERE Id = :approval.Id].Is_Custom_RCU_Approval__c);
        Assert.areEqual('FCU Sampled', getLoan().FCU_Status__c, 'Loan must not change on the old path');
    }

    @isTest
    static void startApprovalSwitchActiveUsesCustomPath() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), false);
        RCUApprovalService.switchOverride = true;

        Test.startTest();
        List<Boolean> results = RCUStartApprovalAction.startApproval(new List<Id>{ approval.Id });
        Test.stopTest();

        Assert.areEqual(true, results[0], 'Switch Active must skip the FCU_Approval submit');
        Assert.areEqual(true, [SELECT Is_Custom_RCU_Approval__c FROM Approval__c WHERE Id = :approval.Id].Is_Custom_RCU_Approval__c);
        Assert.areEqual(RCUApprovalService.FCU_STATUS_IN_PROGRESS, getLoan().FCU_Status__c);
        Assert.areEqual(0, countProcessInstances(loan.Id), 'No ProcessInstance on the custom path');
    }

    // End to end through flow Loan_Application_Approval_Process (record-triggered on Approval__c create).
    private static Approval__c insertRcuApprovalThroughFlow(Id loanId) {
        Approval__c approval = TestDataFactory.createApprovals(1, null, loanId)[0];
        approval.Type__c = GlobalConstants.FCU;
        approval.Approving_Authority_Level__c = 'L1'; // flow entry condition
        approval.Approval_Status__c = GlobalConstants.SUBMITTED;
        // The flow shares the approval with the approver; it must not be the record owner (running user).
        approval.Approver__c = [SELECT Id FROM User WHERE IsActive = true AND UserType = 'Standard'
                                AND Id != :UserInfo.getUserId() LIMIT 1].Id;
        approval.Referred_To__c = null;
        approval.Credit_Underwriting__c = false;
        insert approval;
        return approval;
    }

    @isTest
    static void submitFlowSkipsApprovalProcessWhenSwitchActive() {
        Opportunity loan = getLoan();
        RCUApprovalService.switchOverride = true;

        Test.startTest();
        Approval__c approval = insertRcuApprovalThroughFlow(loan.Id);
        Test.stopTest();

        Assert.areEqual(0, countProcessInstances(loan.Id), 'RCU must not be submitted to FCU_Approval when the switch is Active');
        Assert.isTrue([SELECT Is_Custom_RCU_Approval__c FROM Approval__c WHERE Id = :approval.Id].Is_Custom_RCU_Approval__c);
        Assert.areEqual(RCUApprovalService.FCU_STATUS_IN_PROGRESS, getLoan().FCU_Status__c);
        Assert.isNotNull(RCUApprovalService.getPendingCustomRcuApproval(loan.Id), 'RCU approval is pending on the custom path');
    }

    @isTest
    static void submitFlowSubmitsToFcuApprovalWhenSwitchInactive() {
        Opportunity loan = getLoan();
        RCUApprovalService.switchOverride = false;

        Test.startTest();
        Approval__c approval = insertRcuApprovalThroughFlow(loan.Id);
        Test.stopTest();

        Assert.areEqual(1, [SELECT COUNT() FROM ProcessInstance WHERE TargetObjectId = :loan.Id
                            AND ProcessDefinition.DeveloperName = :RCUApprovalService.LEGACY_APPROVAL_PROCESS],
                        'Switch Inactive: RCU is submitted to FCU_Approval exactly as before');
        Assert.isFalse([SELECT Is_Custom_RCU_Approval__c FROM Approval__c WHERE Id = :approval.Id].Is_Custom_RCU_Approval__c);
    }

    @isTest
    static void entryCriteriaMatchFcuApprovalProcess() {
        Opportunity loan = new Opportunity(FCU_Sampler__c = UserInfo.getUserId(), FCU_Vendor__c = UserInfo.getUserId(),
                                           FCU_Approver__c = UserInfo.getUserId(), FCU_Sampled_Status__c = 'Refer to Credit');
        loan.putSObject('RecordType', new RecordType(DeveloperName = 'OneApp'));
        Approval__c approval = new Approval__c(Type__c = GlobalConstants.FCU);
        approval.putSObject('Loan__r', loan);

        Assert.isTrue(RCUApprovalService.meetsEntryCriteria(approval), 'All FCU_Approval entry criteria met');
        loan.FCU_Sampler__c = null;
        Assert.isFalse(RCUApprovalService.meetsEntryCriteria(approval), 'No sampler: keep the old path');
        loan.FCU_Sampler__c = UserInfo.getUserId();
        loan.putSObject('RecordType', new RecordType(DeveloperName = 'Other'));
        Assert.isFalse(RCUApprovalService.meetsEntryCriteria(approval), 'Other record type: keep the old path');
    }

    @isTest
    static void validationBypassIsRestoredAfterUpdate() {
        Opportunity loan = getLoan();

        RCUApprovalService.applyFinalApproval(loan.Id);

        Assert.areEqual(RCUApprovalService.FCU_STATUS_APPROVED, getLoan().FCU_Status__c);
        Assert.areEqual(0, [SELECT COUNT() FROM Bypass_Validation_Rules__c WHERE SetupOwnerId = :UserInfo.getUserId()],
                        'Temporary user-level bypass must be removed after the update');
    }

    @isTest
    static void finalApproveOnCustomPath() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), true);

        Test.startTest();
        String result = FCUApprovalHandler.approveTheRecord(buildWrapper(loan.Id, GlobalConstants.APPROVE, true, null));
        Test.stopTest();

        Assert.areEqual(GlobalConstants.APPROVE, result);
        Approval__c updated = [SELECT Approval_Status__c, Approved_Date__c FROM Approval__c WHERE Id = :approval.Id];
        Assert.areEqual(GlobalConstants.APPROVED, updated.Approval_Status__c);
        Assert.isNotNull(updated.Approved_Date__c);
        Opportunity updatedLoan = getLoan();
        Assert.areEqual(RCUApprovalService.FCU_STATUS_APPROVED, updatedLoan.FCU_Status__c);
        Assert.areEqual(GlobalConstants.APPROVED, updatedLoan.Credit_Approval_Status__c);
        Assert.isNotNull(updatedLoan.Approved_Date_Time__c);
        Assert.areEqual(0, countProcessInstances(loan.Id), 'Approval.process must not be called on the custom path');
        Assert.isTrue([SELECT COUNT() FROM Loan_Approval_Comments__c WHERE Loan__c = :loan.Id] >= 1, 'Approval comment/history is still written');
    }

    @isTest
    static void rejectOnCustomPath() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), true);

        Test.startTest();
        FCUApprovalHandler.approveTheRecord(buildWrapper(loan.Id, GlobalConstants.REJECT, false, null));
        Test.stopTest();

        Assert.areEqual(GlobalConstants.REJECTED, [SELECT Approval_Status__c FROM Approval__c WHERE Id = :approval.Id].Approval_Status__c);
        Opportunity updatedLoan = getLoan();
        Assert.areEqual(RCUApprovalService.FCU_STATUS_REJECTED, updatedLoan.FCU_Status__c);
        Assert.areEqual(GlobalConstants.REJECTED, updatedLoan.Credit_Approval_Status__c);
    }

    @isTest
    static void approveToNextApproverOnCustomPath() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), true);
        User nextApprover = [SELECT Id FROM User WHERE IsActive = true AND UserType = 'Standard'
                             AND Id != :UserInfo.getUserId() LIMIT 1];

        Test.startTest();
        FCUApprovalHandler.approveTheRecord(buildWrapper(loan.Id, GlobalConstants.APPROVE, false, nextApprover.Id));
        Test.stopTest();

        Approval__c updated = [SELECT Approval_Status__c, Approver__c FROM Approval__c WHERE Id = :approval.Id];
        Assert.areEqual(GlobalConstants.APPROVED_SALES_L1, updated.Approval_Status__c);
        Assert.areEqual(nextApprover.Id, updated.Approver__c);
        Assert.areEqual(nextApprover.Id, getLoan().FCU_Approver__c);
    }

    @isTest
    static void approveWithoutNextApproverIsRejectedOnCustomPath() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), true);

        String result = FCUApprovalHandler.approveTheRecord(buildWrapper(loan.Id, GlobalConstants.APPROVE, false, null));

        Assert.areEqual('Unable to find Approver', result);
        Assert.areEqual(GlobalConstants.SUBMITTED, [SELECT Approval_Status__c FROM Approval__c WHERE Id = :approval.Id].Approval_Status__c);
    }

    @isTest
    static void nonApproverCannotActOnCustomPath() {
        User otherUser = [SELECT Id FROM User WHERE IsActive = true AND UserType = 'Standard'
                          AND Id != :UserInfo.getUserId() LIMIT 1];
        Opportunity loan = getLoan();
        loan.FCU_Approver__c = otherUser.Id;
        update loan;
        Approval__c approval = insertRcuApproval(loan.Id, otherUser.Id, true);

        String result = FCUApprovalHandler.approveTheRecord(buildWrapper(loan.Id, GlobalConstants.APPROVE, true, null));

        Assert.areEqual(RCUApprovalService.NOT_ALLOWED_MESSAGE, result);
        Assert.areEqual(GlobalConstants.SUBMITTED, [SELECT Approval_Status__c FROM Approval__c WHERE Id = :approval.Id].Approval_Status__c);
    }

    @isTest
    static void secondActionOnClosedApprovalIsIgnored() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), true);
        FCUApprovalHandler.approveTheRecord(buildWrapper(loan.Id, GlobalConstants.APPROVE, true, null));

        Assert.isNull(RCUApprovalService.getPendingCustomRcuApproval(loan.Id), 'Approved RCU approval is no longer pending');
        Assert.isFalse(RCUApprovalService.isOpenCustomApproval([SELECT Type__c, Approval_Status__c, Is_Custom_RCU_Approval__c
                                                               FROM Approval__c WHERE Id = :approval.Id]));
    }

    @isTest
    static void recallCustomApprovalReturnsRemoved() {
        Opportunity loan = getLoan();
        insertRcuApproval(loan.Id, UserInfo.getUserId(), true);
        RCUApprovalService.switchOverride = false; // still recalled on the custom path: it started there

        Test.startTest();
        List<String> statuses = FCURecallApprovalProcess.recallTheRecord(new List<String>{ loan.Id });
        Test.stopTest();

        Assert.areEqual(1, statuses.size());
        Assert.areEqual(GlobalConstants.REMOVED, statuses[0]);
    }

    @isTest
    static void recallWithNothingPendingReturnsBlank() {
        Opportunity loan = getLoan();
        RCUApprovalService.switchOverride = true;

        List<String> statuses = FCURecallApprovalProcess.recallTheRecord(new List<String>{ loan.Id });

        Assert.areEqual(1, statuses.size(), 'One status per input loan');
        Assert.areEqual('', statuses[0]);
    }

    @isTest
    static void recallLegacyRcuWorkItemOnly() {
        Opportunity loan = getLoan();
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setObjectId(loan.Id);
        req.setProcessDefinitionNameOrId(RCUApprovalService.LEGACY_APPROVAL_PROCESS);
        req.setSkipEntryCriteria(true);
        Approval.process(req);
        RCUApprovalService.switchOverride = true;

        Test.startTest();
        RCUApprovalService.CheckResult check = RCUApprovalCheckAction.checkPendingApproval(new List<Id>{ loan.Id })[0];
        List<String> statuses = FCURecallApprovalProcess.recallTheRecord(new List<String>{ loan.Id });
        Test.stopTest();

        Assert.isTrue(check.hasPendingLegacyRcuApproval);
        Assert.isTrue(check.hasPendingRcuApproval);
        Assert.isFalse(check.hasPendingCustomRcuApproval);
        Assert.areEqual(GlobalConstants.REMOVED, statuses[0]);
        Assert.areEqual('Removed', [SELECT Status FROM ProcessInstance WHERE TargetObjectId = :loan.Id LIMIT 1].Status);
    }

    @isTest
    static void checkActionReportsCustomPending() {
        Opportunity loan = getLoan();
        insertRcuApproval(loan.Id, UserInfo.getUserId(), true);
        RCUApprovalService.switchOverride = true;

        RCUApprovalService.CheckResult check = RCUApprovalCheckAction.checkPendingApproval(new List<Id>{ loan.Id })[0];

        Assert.isTrue(check.isCustomPathEnabled);
        Assert.isTrue(check.hasPendingCustomRcuApproval);
        Assert.isTrue(check.hasPendingRcuApproval);
        Assert.isFalse(check.hasPendingLegacyRcuApproval);
    }

    @isTest
    static void approvalScreenShowsCustomRcuApproval() {
        // RCU approver with read access to approval comments (the screen reads them WITH USER_MODE)
        User approver = TestDataFactory.createTestUsers('System Administrator', 1)[0];
        approver.Username = 'rcu.approver' + System.currentTimeMillis() + '@test.mahfin.com';
        approver.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert approver;
            List<PermissionSetAssignment> toAssign = new List<PermissionSetAssignment>();
            for (PermissionSet ps : [SELECT Id FROM PermissionSet WHERE Name IN ('All_Objects_Fields_Read_Access', 'All_Objects_Fields_Write_Access')]) {
                toAssign.add(new PermissionSetAssignment(AssigneeId = approver.Id, PermissionSetId = ps.Id));
            }
            insert toAssign;
        }
        Opportunity loan = getLoan();
        loan.FCU_Approver__c = approver.Id;
        update loan;
        Approval__c approval = insertRcuApproval(loan.Id, approver.Id, true);

        String json;
        Test.startTest();
        System.runAs(approver) {
            json = ShowApprovalAccordingToUserLevel.getTheApprovalRecordsAccordingToUserLevel('L1', loan.Id);
        }
        Test.stopTest();

        Assert.isTrue(json.contains('"recIdForObject":"' + loan.Id + '"'), 'Pending RCU approval must be shown to the RCU approver');
        Assert.isTrue(json.contains(approval.Id), 'The RCU approval is the approval shown on the screen');
    }

    @isTest
    static void approvalForScreenLoadsLoanFields() {
        Opportunity loan = getLoan();
        Approval__c approval = insertRcuApproval(loan.Id, UserInfo.getUserId(), true);

        Approval__c loaded = RCUApprovalService.getApprovalForScreen(approval.Id);

        Assert.areEqual(approval.Id, loaded.Id);
        Assert.areEqual(GlobalConstants.FCU, loaded.Type__c);
        Assert.areEqual(UserInfo.getUserId(), loaded.Loan__r.FCU_Approver__c);
    }
}