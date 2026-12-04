/**
* @author Mukund
* @date 04/07/2024
* @description Class written to recall the Approval process
* @testClass FCURecallApprovalProcessTest
**/
public without sharing class FCURecallApprovalProcess {
    /**
* @description Used to recall the record
* @param recordId
*/
    @InvocableMethod(label='FCU Recall Approval Proccess' description='FCU Recall Approval Proccess')
    public static List<string> recallTheRecord(List<string> recordId){
        // RCU approval without ProcessInstance (Option 1) - Starts
        // The query below removes EVERY pending work item of the loan, including Sanction / Pre-DO approvals.
        // When the switch is Active (or an RCU approval already runs on the custom path), recall only RCU approvals:
        // FCU_Approval work items (in-flight, old path) and custom pending RCU approvals (no work item to remove).
        if (RCUApprovalService.isCustomPathEnabled() || hasCustomRcuApproval(recordId)) {
            return RCUApprovalService.recallRcuApprovals(recordId);
        }
        // RCU approval without ProcessInstance (Option 1) - Ends
        List<Approval.ProcessWorkitemRequest> reqList = new List<Approval.ProcessWorkitemRequest>();
        List<string> approvalStatusList=new List<string>();
        List <ProcessInstanceWorkitem> workItems = [SELECT Id, ProcessInstanceId 
                                                    FROM ProcessInstanceWorkitem 
                                                    WHERE ProcessInstance.Status = 'Pending'
                                                    AND ProcessInstance.TargetObjectId =:recordId
                                                    WITH SYSTEM_MODE ];
        if(workItems.size() > 0 || workItems != NULL){
            for (ProcessInstanceWorkitem workItem: workItems) {
                Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
                req.setWorkitemId(workItem.Id);
                req.setAction(GlobalConstants.REMOVED);
                reqList.add(req);
            }
            list<Approval.ProcessResult> processResults = Approval.process(reqList);
            for(Approval.ProcessResult processResult : processResults){
                string approvalStatus= processResult.getInstanceStatus();
                approvalStatusList.add(approvalStatus);
            }
        }
        return approvalStatusList;
    }

    /**
     * @description RCU approval without ProcessInstance (Option 1): true when any of the loans has a pending RCU
     *              approval that was started on the custom path, so it is recalled on that path even if the switch
     *              was turned off afterwards.
     * @param recordId loan ids
     * @return Boolean
     */
    private static Boolean hasCustomRcuApproval(List<string> recordId){
        Set<Id> loanIds = new Set<Id>();
        for (String loanId : recordId){
            if (String.isNotBlank(loanId)){
                loanIds.add(Id.valueOf(loanId));
            }
        }
        return !RCUApprovalService.getPendingCustomRcuApprovals(loanIds).isEmpty();
    }
}