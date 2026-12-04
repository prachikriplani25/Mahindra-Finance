/**
 * @description RCU (FCU) manager approval WITHOUT the standard approval process (ProcessInstance) - Option 1.
 *              Salesforce allows only one pending approval process per record. RCU approval used the
 *              FCU_Approval approval process on the loan (Opportunity), so it clashed with Sanction / Pre-DO
 *              approvals on the same loan. On the custom path the Approval__c record (Type = FCU) is the single
 *              source of truth and the loan is never submitted to FCU_Approval for RCU.
 *
 *              Switch : App_Constants__mdt.RCU_Approval_Without_Process_Instance (Active / Inactive).
 *                       Read only at submission. The approval is stamped with Approval__c.Is_Custom_RCU_Approval__c
 *                       and every later action follows that flag, so an approval finishes on the path it started on.
 *
 *              Field updates done here replace the FCU_Approval approval process actions:
 *                Submit  : FCU_Status__c = FCU Approval In Progress                         (FCU_Approval_In_Progress)
 *                Approve : Credit_Approval_Status__c = Approved, Approved_Date_Time__c = now,
 *                          FCU_Status__c = FCU Approved                                      (Credit_Approval_Status, Update_Approved_time, Update_FCU_Status)
 *                Reject  : Credit_Approval_Status__c = Rejected, Approved_Date_Time__c = now,
 *                          FCU_Status__c = FCU Rejected                                      (Reject_Approval_Status, Update_Approved_time, Update_FCU_Status_Rejected)
 * @testClass RCUApprovalServiceTest
 **/
public without sharing class RCUApprovalService {

    public static final String SWITCH_NAME = 'RCU_Approval_Without_Process_Instance';
    public static final String SWITCH_ACTIVE = 'active';
    public static final String LEGACY_APPROVAL_PROCESS = 'FCU_Approval';
    public static final String FCU_STATUS_IN_PROGRESS = 'FCU Approval In Progress';
    public static final String FCU_STATUS_APPROVED = 'FCU Approved';
    public static final String FCU_STATUS_REJECTED = 'FCU Rejected';
    public static final String NOTIFICATION_TYPE = 'Custom_Notification';
    public static final String NOT_ALLOWED_MESSAGE = 'User is not allowed to Approve this record.';

    /** Approval__c statuses that mean the RCU approval is no longer pending. */
    public static final Set<String> CLOSED_STATUSES = new Set<String>{
        GlobalConstants.APPROVED, GlobalConstants.REJECTED, GlobalConstants.SEND_BACK,
        GlobalConstants.RECALLED, 'Skipped', 'Reject Review'
    };

    /** Lets unit tests turn the switch on/off (custom metadata cannot be inserted in tests). */
    @TestVisible
    private static Boolean switchOverride;

    /**
     * @description True when App_Constants RCU_Approval_Without_Process_Instance = Active.
     * @return Boolean
     */
    public static Boolean isCustomPathEnabled() {
        if (switchOverride != null) {
            return switchOverride;
        }
        App_Constants__mdt switchMdt = App_Constants__mdt.getInstance(SWITCH_NAME);
        return switchMdt != null && switchMdt.Value__c != null && switchMdt.Value__c.trim().toLowerCase() == SWITCH_ACTIVE;
    }

    /**
     * @description Pending work items of the RCU approval process (FCU_Approval) only. Never returns
     *              Sanction / Pre-DO / Underwriter work items of the same loan.
     * @param loanIds
     * @return List<ProcessInstanceWorkitem>
     */
    public static List<ProcessInstanceWorkitem> getLegacyRcuWorkItems(Set<Id> loanIds) {
        return [SELECT Id, ProcessInstanceId, ProcessInstance.TargetObjectId, ActorId
                FROM ProcessInstanceWorkitem
                WHERE ProcessInstance.TargetObjectId IN :loanIds
                AND ProcessInstance.Status = :GlobalConstants.PENDING
                AND ProcessInstance.ProcessDefinition.DeveloperName = :LEGACY_APPROVAL_PROCESS
                WITH SYSTEM_MODE];
    }

    /**
     * @description Latest pending RCU approval that runs on the custom path (no ProcessInstance), or null.
     * @param loanId
     * @return Approval__c
     */
    public static Approval__c getPendingCustomRcuApproval(Id loanId) {
        Map<Id, Approval__c> pending = getPendingCustomRcuApprovals(new Set<Id>{ loanId });
        return pending.get(loanId);
    }

    /**
     * @description Latest pending custom RCU approval per loan.
     * @param loanIds
     * @return Map<Id, Approval__c> loan Id => approval
     */
    public static Map<Id, Approval__c> getPendingCustomRcuApprovals(Set<Id> loanIds) {
        Map<Id, Approval__c> result = new Map<Id, Approval__c>();
        if (loanIds == null || loanIds.isEmpty()) {
            return result;
        }
        Set<Id> seenLoans = new Set<Id>();
        for (Approval__c approval : [SELECT Id, Loan__c, Type__c, Approval_Status__c, Approver__c, Referred_To__c,
                                            Approving_Authority_Level__c, Is_Custom_RCU_Approval__c, CreatedDate,
                                            Loan__r.FCU_Approver__c, Loan__r.FCU_Manager__c, Loan__r.Name
                                     FROM Approval__c
                                     WHERE Loan__c IN :loanIds
                                     AND Type__c = :GlobalConstants.FCU
                                     WITH SYSTEM_MODE
                                     ORDER BY CreatedDate DESC]) {
            // only the latest RCU approval of each loan counts
            if (seenLoans.add(approval.Loan__c) && isOpenCustomApproval(approval)) {
                result.put(approval.Loan__c, approval);
            }
        }
        return result;
    }

    /**
     * @description True when the approval is a custom-path RCU approval that is still pending.
     * @param approval
     * @return Boolean
     */
    public static Boolean isOpenCustomApproval(Approval__c approval) {
        return approval != null
            && approval.Type__c == GlobalConstants.FCU
            && approval.Is_Custom_RCU_Approval__c == true
            && !CLOSED_STATUSES.contains(approval.Approval_Status__c);
    }

    /**
     * @description True when the user is the current RCU approver of this approval.
     * @param approval
     * @param userId
     * @return Boolean
     */
    public static Boolean isRcuApprover(Approval__c approval, Id userId) {
        return approval != null && userId != null
            && (approval.Approver__c == userId || approval.Loan__r?.FCU_Approver__c == userId);
    }

    /**
     * @description Starts the RCU approval on the custom path (replaces "Submit for Approval FCU").
     *              Returns, per approval, true when the custom path was taken and false when the caller must
     *              submit to FCU_Approval as before (switch Inactive, not an RCU approval, or entry criteria not met).
     * @param approvalIds
     * @return Map<Id, Boolean>
     */
    public static Map<Id, Boolean> startCustomApprovals(List<Id> approvalIds) {
        Map<Id, Boolean> result = new Map<Id, Boolean>();
        for (Id approvalId : approvalIds) {
            result.put(approvalId, false);
        }
        if (!isCustomPathEnabled() || approvalIds.isEmpty()) {
            return result;
        }
        List<Approval__c> approvalsToUpdate = new List<Approval__c>();
        Map<Id, Opportunity> loansToUpdate = new Map<Id, Opportunity>();
        List<Approval__c> started = new List<Approval__c>();
        for (Approval__c approval : [SELECT Id, Loan__c, Type__c, Approver__c, Loan__r.Name, Loan__r.FCU_Approver__c,
                                            Loan__r.FCU_Sampler__c, Loan__r.FCU_Vendor__c, Loan__r.FCU_Sampled_Status__c,
                                            Loan__r.RecordType.DeveloperName
                                     FROM Approval__c
                                     WHERE Id IN :approvalIds
                                     WITH SYSTEM_MODE]) {
            if (approval.Type__c != GlobalConstants.FCU || !meetsEntryCriteria(approval)) {
                continue;
            }
            approvalsToUpdate.add(new Approval__c(Id = approval.Id, Is_Custom_RCU_Approval__c = true));
            // Initial submission action of FCU_Approval (FCU_Approval_In_Progress)
            loansToUpdate.put(approval.Loan__c, new Opportunity(Id = approval.Loan__c, FCU_Status__c = FCU_STATUS_IN_PROGRESS));
            started.add(approval);
            result.put(approval.Id, true);
        }
        if (!approvalsToUpdate.isEmpty()) {
            update as system approvalsToUpdate;
            updateLoansAsApprovalProcess(loansToUpdate.values());
            for (Approval__c approval : started) {
                Id approverId = approval.Approver__c != null ? approval.Approver__c : approval.Loan__r.FCU_Approver__c;
                notifyUser(approverId, approval.Loan__c, 'RCU approval pending',
                           'RCU approval for ' + approval.Loan__r.Name + ' is pending with you.');
            }
        }
        return result;
    }

    /**
     * @description Same entry criteria as the FCU_Approval approval process, using the approver from the
     *              Approval__c record (the flow sets the loan FCU_Approver__c from it just before).
     * @param approval
     * @return Boolean
     */
    @TestVisible
    private static Boolean meetsEntryCriteria(Approval__c approval) {
        Opportunity loan = approval.Loan__r;
        if (loan == null) {
            return false;
        }
        String recordType = loan.RecordType?.DeveloperName;
        return (approval.Approver__c != null || loan.FCU_Approver__c != null)
            && loan.FCU_Sampler__c != null
            && loan.FCU_Vendor__c != null
            && (recordType == 'OneApp' || recordType == 'Vehicle_Loan')
            && String.isNotBlank(loan.FCU_Sampled_Status__c);
    }

    /**
     * @description Final approve field updates of FCU_Approval (Credit_Approval_Status, Update_Approved_time,
     *              Update_FCU_Status), saved like the approval process did.
     * @param loanId
     */
    public static void applyFinalApproval(Id loanId) {
        updateLoansAsApprovalProcess(new List<Opportunity>{ new Opportunity(
            Id = loanId,
            Credit_Approval_Status__c = GlobalConstants.APPROVED,
            Approved_Date_Time__c = System.now(),
            FCU_Status__c = FCU_STATUS_APPROVED) });
    }

    /**
     * @description Final reject field updates of FCU_Approval (Reject_Approval_Status, Update_Approved_time,
     *              Update_FCU_Status_Rejected), saved like the approval process did.
     * @param loanId
     */
    public static void applyFinalRejection(Id loanId) {
        updateLoansAsApprovalProcess(new List<Opportunity>{ new Opportunity(
            Id = loanId,
            Credit_Approval_Status__c = GlobalConstants.REJECTED,
            Approved_Date_Time__c = System.now(),
            FCU_Status__c = FCU_STATUS_REJECTED) });
    }

    /**
     * @description Saves loan field updates that the FCU_Approval approval process used to make. Approval process
     *              field updates skip validation rules (for example FCU_Status_validation_Rule blocks the FCU Manager,
     *              who submits RCU approval, from setting FCU Status). To keep that behaviour, the loan validation
     *              bypass (Bypass_Validation_Rules__c) is switched on for the running user for this update only and
     *              restored right after, also when the update fails.
     * @param loans
     */
    public static void updateLoansAsApprovalProcess(List<Opportunity> loans) {
        if (loans == null || loans.isEmpty()) {
            return;
        }
        Id userId = UserInfo.getUserId();
        List<Bypass_Validation_Rules__c> userSettings = [SELECT Id, FCU_Loan_Application_Validation_Rules__c, Loan_Application_Validation_Rules__c
                                                         FROM Bypass_Validation_Rules__c
                                                         WHERE SetupOwnerId = :userId
                                                         WITH SYSTEM_MODE LIMIT 1];
        Bypass_Validation_Rules__c setting = userSettings.isEmpty() ? new Bypass_Validation_Rules__c(SetupOwnerId = userId) : userSettings[0];
        Boolean oldFcuBypass = setting.FCU_Loan_Application_Validation_Rules__c == true;
        Boolean oldLoanBypass = setting.Loan_Application_Validation_Rules__c == true;
        Boolean alreadyBypassed = oldFcuBypass && oldLoanBypass;
        try {
            if (!alreadyBypassed) {
                setting.FCU_Loan_Application_Validation_Rules__c = true;
                setting.Loan_Application_Validation_Rules__c = true;
                upsert as system setting;
            }
            update as system loans;
        } finally {
            if (!alreadyBypassed) {
                if (userSettings.isEmpty()) {
                    delete as system setting;
                } else {
                    setting.FCU_Loan_Application_Validation_Rules__c = oldFcuBypass;
                    setting.Loan_Application_Validation_Rules__c = oldLoanBypass;
                    update as system setting;
                }
            }
        }
    }

    /**
     * @description Recall / send back for RCU. Touches only RCU approvals, never Sanction / Pre-DO work items.
     *              Returns one status per input loan: 'Removed' when an RCU approval (legacy work item or custom
     *              pending approval) was recalled, otherwise ''.
     * @param loanIds
     * @return List<String>
     */
    public static List<String> recallRcuApprovals(List<String> loanIds) {
        Set<Id> loanIdSet = new Set<Id>();
        for (String loanId : loanIds) {
            if (String.isNotBlank(loanId)) {
                loanIdSet.add(Id.valueOf(loanId));
            }
        }
        Set<Id> recalledLoans = new Set<Id>();
        List<Approval.ProcessWorkitemRequest> requests = new List<Approval.ProcessWorkitemRequest>();
        for (ProcessInstanceWorkitem workItem : getLegacyRcuWorkItems(loanIdSet)) {
            Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
            req.setWorkitemId(workItem.Id);
            req.setAction(GlobalConstants.REMOVED);
            requests.add(req);
            recalledLoans.add(workItem.ProcessInstance.TargetObjectId);
        }
        if (!requests.isEmpty()) {
            Approval.process(requests);
        }
        // Custom path: nothing to remove; the calling flow sets Approval__c to Send Back and updates the loan.
        recalledLoans.addAll(getPendingCustomRcuApprovals(loanIdSet).keySet());

        List<String> statuses = new List<String>();
        for (String loanId : loanIds) {
            Boolean recalled = String.isNotBlank(loanId) && recalledLoans.contains(Id.valueOf(loanId));
            statuses.add(recalled ? GlobalConstants.REMOVED : '');
        }
        return statuses;
    }

    /**
     * @description Pending RCU approval check used by the RCU screen flows.
     * @param loanId
     * @return CheckResult
     */
    public static CheckResult checkLoan(Id loanId) {
        CheckResult check = new CheckResult();
        check.isCustomPathEnabled = isCustomPathEnabled();
        check.hasPendingCustomRcuApproval = loanId != null && getPendingCustomRcuApproval(loanId) != null;
        check.hasPendingLegacyRcuApproval = loanId != null && !getLegacyRcuWorkItems(new Set<Id>{ loanId }).isEmpty();
        check.hasPendingRcuApproval = check.hasPendingCustomRcuApproval || check.hasPendingLegacyRcuApproval;
        return check;
    }

    /**
     * @description Loads one approval with every Approval__c field plus the loan fields the approval screen
     *              reads (same loan fields as ApprovalUtility.getApprovalData).
     * @param approvalId
     * @return Approval__c
     */
    public static Approval__c getApprovalForScreen(Id approvalId) {
        List<String> fields = new List<String>(Schema.SObjectType.Approval__c.fields.getMap().keySet());
        fields.addAll(new List<String>{
            'Loan__r.StageName', 'Loan__r.Group_Exposure__c', 'Loan__r.Total_Asset_Cost__c', 'Loan__r.Credit_Approver__c',
            'Loan__r.Sanctioned_Loan_Amount__c', 'Loan__r.RecordType.DeveloperName', 'Loan__r.Tenure__c', 'Loan__r.Asset_LTV__c',
            'Loan__r.Gross_LTV__c', 'Loan__r.Total_No_of_Units__c', 'Loan__r.Is_Final_Approval__c', 'Loan__r.Disbursement_Type__c',
            'Loan__r.Sector__c', 'Loan__r.Vehicle_Type__c', 'Loan__r.Contract_Type__c', 'Loan__r.TA_Ref_Balance__c',
            'Loan__r.TA_Ageing__c', 'Loan__r.Cash_Flow_Collectible__c', 'Loan__r.FCU_Vendor__c', 'Loan__r.FCU_Vendor_Remarks__c',
            'Loan__r.FCU_Status__c', 'Loan__r.FCU_Vendor__r.Name', 'Loan__r.FCU_Sampler__c', 'Loan__r.FCU_Sampler__r.Name',
            'Loan__r.FCU_Manager__c', 'Loan__r.FCU_Approver__c', 'Loan__r.FCU_Manager__r.Name', 'Loan__r.FCU_Manager_Remarks__c',
            'Loan__r.FCU_Sampled_Status__c', 'Loan__r.FCU_Sampled_Status_Captured_On__c', 'Loan__r.Branch__r.Name',
            'Loan__r.Branch__c', 'Loan__r.Dealer_Recommendation__c', 'Loan__r.Vertical__c'
        });
        String soql = 'SELECT ' + String.join(fields, ',') + ' FROM Approval__c WHERE Id = :approvalId';
        List<Approval__c> approvals = Database.queryWithBinds(soql, new Map<String, Object>{ 'approvalId' => approvalId }, AccessLevel.SYSTEM_MODE);
        return approvals.isEmpty() ? null : approvals[0];
    }

    /**
     * @description Bell notification (custom notification type Custom_Notification). Never throws, because
     *              the standard approval emails are replaced by this and a failure must not block the approval.
     * @param userId
     * @param targetId
     * @param title
     * @param body
     */
    public static void notifyUser(Id userId, Id targetId, String title, String body) {
        if (userId == null || targetId == null) {
            return;
        }
        try {
            List<CustomNotificationType> types = [SELECT Id FROM CustomNotificationType
                                                  WHERE DeveloperName = :NOTIFICATION_TYPE WITH SYSTEM_MODE LIMIT 1];
            if (types.isEmpty()) {
                return;
            }
            Messaging.CustomNotification notification = new Messaging.CustomNotification();
            notification.setNotificationTypeId(types[0].Id);
            notification.setTargetId(targetId);
            notification.setTitle(title);
            notification.setBody(body);
            notification.send(new Set<String>{ String.valueOf(userId) });
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.Medium);
        }
    }

    /**
     * @description Output of checkLoan, used by RCUApprovalCheckAction.
     */
    public class CheckResult {
        @InvocableVariable(label='RCU switch is Active')
        public Boolean isCustomPathEnabled = false;
        @InvocableVariable(label='Pending RCU approval exists (any path)')
        public Boolean hasPendingRcuApproval = false;
        @InvocableVariable(label='Pending RCU approval exists on custom path')
        public Boolean hasPendingCustomRcuApproval = false;
        @InvocableVariable(label='Pending RCU work item exists in FCU_Approval')
        public Boolean hasPendingLegacyRcuApproval = false;
    }
}