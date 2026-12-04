/**
** @author        Nikhil kulkarni
** @date          11/12/2023
** @description   This class is used to update case status and approval status
** Test class : LoanApplicationStageChangeHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Nikhil kulkarni       8/8/2025         MT-9503          Initial Version
**
*/
public without sharing class LoanApplicationStageChangeHandler {

    /**
* @description invoked from Loan Application : Stage Change to Withdrawn flow.
* @param inputvariable 
*/ 
@InvocableMethod(label='Loan Application stage Change to Withdrawn' 
            description='Loan Application stage Change to Withdrawn' 
            category='Approval')
public static void StageWithdrawn(List<InputVariables> inputvariable)
{
    List<String> caseStatusList = new List<String>{'In Queue','Assigned','In Progress','On Hold'};
    List<sObject> recordsToUpdate = new List<sObject>();
    LIst<string> fcuFinalStatuses = new LIst<string>();
    App_Constants__mdt record = App_Constants__mdt.getInstance('FCU_Final_Statuses');
    if(record != null){
         fcuFinalStatuses = record.Value__c.Split(',');
    }
    try{
        // Collect all Loan Application IDs upfront
        Set<Id> loanIdSet = new Set<Id>();
        for(InputVariables inpVar : inputvariable){
            if(String.isNotBlank(inpVar.loanApplicationId)){
                loanIdSet.add(inpVar.loanApplicationId);
            }
        }

        // --- Bulkified SOQL queries (outside the loop) ---
        // 1. Pending Cases grouped by Loan Application Id
        Map<Id, List<Case>> casesByLoanId = new Map<Id, List<Case>>();
        for(Case cse : [SELECT Id, Status, Loan_Application__c 
                         FROM Case 
                         WHERE Loan_Application__c IN :loanIdSet 
                         AND Status IN :caseStatusList]){
            if(!casesByLoanId.containsKey(cse.Loan_Application__c)){
                casesByLoanId.put(cse.Loan_Application__c, new List<Case>());
            }
            casesByLoanId.get(cse.Loan_Application__c).add(cse);
        }

        //    Without this filter, calling Approval.process() on a non-pending workitem
        //    throws an exception that aborts the entire transaction — skipping all DML updates.
        Map<Id, ProcessInstanceWorkitem> workItemsByLoanId = new Map<Id, ProcessInstanceWorkitem>();
        for(ProcessInstanceWorkitem wi : [SELECT Id, ProcessInstanceId, ProcessInstance.TargetObjectId 
                                           FROM ProcessInstanceWorkitem 
                                           WHERE ProcessInstance.TargetObjectId IN :loanIdSet 
                                           AND ProcessInstance.Status = 'Pending'
                                           WITH SYSTEM_MODE]){
            if(!workItemsByLoanId.containsKey(wi.ProcessInstance.TargetObjectId)){
                workItemsByLoanId.put((Id)wi.ProcessInstance.TargetObjectId, wi);
            }
        }

        Map<Id, List<Approval__c>> approvalsByLoanId = getApprovalDataByIds(loanIdSet);

        // 2. Bulkified Loan Application (Opportunity) fetch, keyed by Id
        Map<Id, Opportunity> loanAppByLoanId = new Map<Id, Opportunity>(
            getOpportunityList(new List<Id>(loanIdSet))
        );

        // --- Process each input variable using pre-fetched maps ---
        for(InputVariables inpVar : inputvariable)
        {
            Id loanId = inpVar.loanApplicationId;

            if(workItemsByLoanId.containsKey(loanId)){
                try {
                    Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
                    req.setWorkitemId(workItemsByLoanId.get(loanId).Id);
                    req.setAction(GlobalConstants.REMOVED);
                    Approval.process(req);
                } catch(Exception approvalEx) {
                    System.debug('Approval.process failed for loanId: ' + loanId + ' | ' + approvalEx.getMessage());
                    Log.error(approvalEx, Log.SeverityType.High);
                    // Do NOT rethrow — continue to update Approval__c and Cases below
                }
            }

            // Update Approval__c status
            List<Approval__c> lstApproval = approvalsByLoanId.containsKey(loanId)
                ? approvalsByLoanId.get(loanId) 
                : new List<Approval__c>();

            if(!lstApproval.isEmpty() 
                && lstApproval[0].Approval_Status__c != GlobalConstants.REJECTED 
                && lstApproval[0].Approval_Status__c != GlobalConstants.SKIPPED 
                && lstApproval[0].Approval_Status__c != GlobalConstants.APPROVED 
                && lstApproval[0].Approval_Status__c != GlobalConstants.SEND_BACK){
                lstApproval[0].Approval_Status__c = GlobalConstants.SKIPPED;
                lstApproval[0].Referred_To__c = null;
                recordsToUpdate.add(lstApproval[0]);
            }

            // Update pending Cases
            List<Case> pendingCaseList = casesByLoanId.containsKey(loanId)
                ? casesByLoanId.get(loanId) 
                : new List<Case>();

            for(Case cse : pendingCaseList){
                cse.Status = GlobalConstants.SKIPPED;
                recordsToUpdate.add(cse);
            }

            // Update Loan Application (Opportunity) FCU_Status__c
            if(loanAppByLoanId.containsKey(loanId)){
                Opportunity opp = loanAppByLoanId.get(loanId);
                if(fcuFinalStatuses.size() > 0 && !fcuFinalStatuses.contains(opp.FCU_Status__c)){
                    opp.FCU_Status__c = 'Withdraw by BE';
                    recordsToUpdate.add(opp);
                }
                
            }
        }

        System.debug('recordsToUpdate ' + recordsToUpdate);
        System.debug('recordsToUpdate isEmpty: ' + recordsToUpdate.isEmpty());

        if(!recordsToUpdate.isEmpty()){
            update as system recordsToUpdate;
        }
    }catch(Exception ex){
        System.debug(ex.getMessage() + ex.getLineNumber());
        Log.error(ex, Log.SeverityType.High);
    }
    finally{
        Log.saveLogs();
    }
}

/**
 * @description Bulkified version of getApprovalData. Returns a Map of Loan Id -> List<Approval__c>
 *              to avoid SOQL inside loops. Uses the same fields and ordering as getApprovalData.
 * @param loanIdSet Set of Loan Application Ids to query
 * @return Map<Id, List<Approval__c>>
 */
public static Map<Id, List<Approval__c>> getApprovalDataByIds(Set<Id> loanIdSet) {
    Map<Id, List<Approval__c>> approvalsByLoanId = new Map<Id, List<Approval__c>>();
    try {
        List<Approval__c> approvalList = [
            SELECT Id, Approval_Status__c, Referred_To__c, Loan__c
            FROM Approval__c
            WHERE Loan__c IN :loanIdSet
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
        ];

        for (Approval__c appr : approvalList) {
            if (!approvalsByLoanId.containsKey(appr.Loan__c)) {
                approvalsByLoanId.put(appr.Loan__c, new List<Approval__c>());
            }
            approvalsByLoanId.get(appr.Loan__c).add(appr);
        }
    } catch (Exception ex) {
        Log.error(ex, Log.SeverityType.High);
        System.debug('getApprovalDataByIds error: ' + ex.getMessage() + ex.getLineNumber());
        throw new AuraHandledException(ex.getMessage());
    }
    return approvalsByLoanId;
}

/**
* @description : To get Opportunity record
* @param recordId
* @return List<Opportunity>
*/      
    public static List<Opportunity> getOpportunityList(List<Id> recordId){
        return [Select Id, Credit_Approver__c, FCU_Required__c, Requested_Loan_Amount__c ,Stagename,FCU_Approver__c,Total_Asset_Cost__c,Sanctioned_Loan_Amount__c,
                Credit_Approver__r.User_Level__c ,OwnerId, Group_Exposure__c, Sector__c,Branch__c,Total_Add_on_Asset_Cost__c,
                Branch__r.Branch_State__c,  Manager_of_L1__c,FCU_Vendor__c,FCU_Vendor_Remarks__c,FCU_Sampler__c,Gross_Asset_Cost__c,
                FCU_Status__c,FCU_Sampled_Status__c,FCU_Manager_Remarks__c,FCU_Sampled_Status_Captured_By__c,Amount,
                FCU_Sampled_Status_Captured_On__c,Profile_Check__c,Contract_Type__c, Owner.Name,Total_Invoice_Amount__c,Vehicle_Type__c,
                Credit_Approver__r.Name,FCU_Manager__c,FCU_Manager__r.Name,Name, Credit_Approval_Status__c,Send_Back_Reason__c, 
                Is_Final_Approval__c,BE_Code__c,Circle__c,Sanction_Approval_Sendback_Count__c,PreDO_Approval_Sendback_Count__c,
                First_Credit_UW_submission_Timestamp__c,First_Credit_UW_Finish_Timestamp__c,First_Approval_Credit_User__c,BRE_Trigger__c,Process_for_the_Application__c,
                First_Approval_Credit_User_Level__c,Vertical__c,Reject_Review_End_Date__c,Reject_Review_Start_Date__c,Sub_Stage__c,Total_No_of_Units__c,Repayment_Account_From__r.Applicant_Full_Name__c
                from Opportunity 
                where Id IN :recordId WITH SYSTEM_MODE];
    }

/**
* @description wrapper class for SchedulenotifyFOS
*/
public class InputVariables{
@InvocableVariable
public string loanApplicationId;
}

}