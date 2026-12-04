/**
 * @description       : Invocable method to update Approval History Status based on Loan Approval Comments
 **/
public class ApprovalHistoryStatusController {

    @InvocableMethod(label='Update Approval History Status' description='Updates Opportunity Approval History Status based on latest comment from the Credit Approver')
    public static void updateApprovalHistoryStatus(List<Id> loanIds) {
        if(loanIds == null || loanIds.isEmpty()) return;

        // Query Opportunities to get Credit_Approver__c
        Map<Id, Opportunity> oppMap = new Map<Id, Opportunity>(
            [SELECT Id, Credit_Approver__c, Approval_History_Status__c FROM Opportunity WHERE Id IN :loanIds]
        );
        
        // Query Loan Approval Comments for these loans
        // We cannot filter by From_User__c in SOQL because it varies per loan.
        List<Loan_Approval_Comments__c> comments = [
            SELECT Id, Loan__c, From_User__c, Action__c, CreatedDate 
            FROM Loan_Approval_Comments__c 
            WHERE Loan__c IN :loanIds 
            AND Action__c IN ( 'Approve','Approved','Send Back','Reject','Rejected')
            ORDER BY CreatedDate DESC, Id DESC
        ];

        Map<Id, Loan_Approval_Comments__c> latestCommentByApprover = new Map<Id, Loan_Approval_Comments__c>();

        for(Loan_Approval_Comments__c comm : comments) {
            Opportunity opp = oppMap.get(comm.Loan__c);
            // Match comment's From_User__c with Opportunity's Credit_Approver__c
            if(opp != null && opp.Credit_Approver__c != null && opp.Credit_Approver__c == comm.From_User__c) {
                // Since ordered by CreatedDate DESC, the first match we see is the latest
                if(!latestCommentByApprover.containsKey(comm.Loan__c)) {
                    latestCommentByApprover.put(comm.Loan__c, comm);
                }
            }
        }
        System.debug('latestCommentByApprover: ' + latestCommentByApprover);
        List<Opportunity> oppsToUpdate = new List<Opportunity>();

        for(Id loanId : loanIds) {
            Opportunity opp = oppMap.get(loanId);
            if(opp == null) continue;

            String newStatus = 'F'; // Default if no record found for the specific approver
            
            if(latestCommentByApprover.containsKey(loanId)) {
                Loan_Approval_Comments__c comm = latestCommentByApprover.get(loanId);
                if(comm.Action__c == GlobalConstants.APPROVE || comm.Action__c == 'Approve' || comm.Action__c == 'Approved') {
                    newStatus = 'A';
                } else if (comm.Action__c == GlobalConstants.SEND_BACK_ACTION || comm.Action__c == 'Send Back') {
                    newStatus = 'Q';
                } else if(comm.Action__c == GlobalConstants.REJECT || comm.Action__c == 'Reject') {
                    newStatus = 'R';
                }
            }

            // Only update if changed
            if(opp.Approval_History_Status__c != newStatus) {
                opp.Approval_History_Status__c = newStatus;
                oppsToUpdate.add(opp);
            }
        }

        if(!oppsToUpdate.isEmpty()) {
            update as system oppsToUpdate;
        }
    }
}