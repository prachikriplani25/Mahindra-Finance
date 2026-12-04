/**
 * @description Called by flow Loan_Application_Approval_Process just before "Submit for Approval FCU".
 *              When App_Constants RCU_Approval_Without_Process_Instance is Active, starts the RCU approval on
 *              Approval__c only (no ProcessInstance) and returns true, so the flow skips the submit.
 *              Returns false otherwise, so the flow submits to FCU_Approval exactly as before.
 *              Never throws: on any error it logs and returns false (old path).
 * @testClass RCUApprovalServiceTest
 **/
public without sharing class RCUStartApprovalAction {

    /**
     * @description Starts the custom RCU approval for each Approval__c id.
     * @param approvalIds Approval__c ids (Type = FCU)
     * @return List<Boolean> true = custom path taken, skip the approval process submit
     */
    @InvocableMethod(label='RCU - Start Approval Without Process Instance'
                     description='Returns true when the RCU approval was started without ProcessInstance (skip Submit for Approval FCU).')
    public static List<Boolean> startApproval(List<Id> approvalIds) {
        List<Boolean> results = new List<Boolean>();
        try {
            Map<Id, Boolean> started = RCUApprovalService.startCustomApprovals(approvalIds);
            for (Id approvalId : approvalIds) {
                results.add(started.get(approvalId) == true);
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
            results.clear();
            for (Id approvalId : approvalIds) {
                results.add(false);
            }
        } finally {
            Log.saveLogs();
        }
        return results;
    }
}