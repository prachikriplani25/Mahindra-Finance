/**
 * @description Used by the RCU screen flows (FCU_Initiate_Approval_Screen_Flow, FCU_Recall_Approval_Process)
 *              to check for a pending RCU approval by RCU approval only, instead of "any pending ProcessInstance
 *              on the loan" (which also matched Sanction / Pre-DO approvals and blocked RCU).
 * @testClass RCUApprovalServiceTest
 **/
public without sharing class RCUApprovalCheckAction {

    /**
     * @description Returns the RCU switch state and pending RCU approval flags for each loan id.
     * @param loanIds Opportunity ids
     * @return List<RCUApprovalService.CheckResult>
     */
    @InvocableMethod(label='RCU - Check Pending RCU Approval'
                     description='Returns the RCU switch state and whether an RCU approval is pending (custom path or FCU_Approval).')
    public static List<RCUApprovalService.CheckResult> checkPendingApproval(List<Id> loanIds) {
        List<RCUApprovalService.CheckResult> results = new List<RCUApprovalService.CheckResult>();
        for (Id loanId : loanIds) {
            results.add(RCUApprovalService.checkLoan(loanId));
        }
        return results;
    }
}