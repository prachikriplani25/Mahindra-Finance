public with sharing class RejectReviewReopenController {

    @AuraEnabled(cacheable=true)
    public static List<String> getRejectReopenReasons() {
        List<String> options = new List<String>();
        Schema.DescribeFieldResult fieldResult = Opportunity.Reject_Reopen_Reason__c.getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for(Schema.PicklistEntry f : ple) {
            options.add(f.getLabel());
        }
        return options;
    }

    @AuraEnabled
    public static void reopenOpportunity(Id oppId, String reason) {
        try {
            Id userId = UserInfo.getUserId();
            Boolean hasPermission = FeatureManagement.checkPermission('Reopen_Rejected_Loan');
            system.debug('hasPermission'+hasPermission);
            String permissionErrorMsg = System.Label.Reject_Review_permission_error_msg;
            string recordNotFound = System.Label.No_Reject_Review_approval_record_found;
            string approverMissing = System.Label.No_Approver_mapped_on_the_approval_record;
            string substageMissing = System.Label.loan_Substage_missing;

            Opportunity opp = [SELECT Id, Sub_Stage__c, Credit_Approver__c, Reject_Reopen_Reason__c, OwnerId,
                               (SELECT Id, Approval_Status__c, Old_Approval_Status__c, Approver__c, Sub_Stage__c ,Loan_Previous_Substage__c
                                FROM Approvals__r 
                                WHERE Approval_Status__c = 'Reject Review' 
                                ORDER BY CreatedDate DESC LIMIT 1) 
                               FROM Opportunity 
                               WHERE Id = :oppId];

            if (opp.Approvals__r == null || opp.Approvals__r.isEmpty()) {
                throw new AuraHandledException(recordNotFound);
            }

            Approval__c latestApproval = opp.Approvals__r[0];
			system.debug( latestApproval.Approver__c != userId);
            if(!hasPermission){
                if(latestApproval.Approver__c != userId){
                    throw new AuraHandledException(permissionErrorMsg);
                }
            }

            // 1. Update Opportunity Fields
            opp.Reject_Reopen_Reason__c = reason;
            
            // Change substage to previous substage (from Approval record)
            if (latestApproval.Loan_Previous_Substage__c != null) {
                opp.Sub_Stage__c = latestApproval.Loan_Previous_Substage__c; 
            } else {
                // Fallback or error? User said "previous substage". 
                // If null, maybe we shouldn't proceed or default to something safe.
                // Let's assume it's populated or default to 'Deviation' as per previous context if needed, 
                // but strict requirement says "previous substage".
                // We will proceed with whatever is there, if null, it stays null or we throw error.
                // Let's throw error if we can't determine previous stage.
                 throw new AuraHandledException(substageMissing);
            }

            // 2. Update Approval Status
            if (latestApproval.Old_Approval_Status__c != null) {
                latestApproval.Approval_Status__c = latestApproval.Old_Approval_Status__c;
            } else {
                 latestApproval.Approval_Status__c = 'Submitted'; // Fallback
            }

            // 3. Update Credit Approver on Opportunity
            if (latestApproval.Approver__c != null) {
                opp.Credit_Approver__c = latestApproval.Approver__c;
                opp.Reject_Review_End_Date__c = null;
                opp.Reject_Review_Start_Date__c = null;
            } else {
                throw new AuraHandledException(approverMissing);
            }

            update as system opp;
            update as system latestApproval;

            // 4. Add Approver to Opportunity Team
            if (latestApproval.Approver__c != null) {
                List<OpportunityTeamMember> existingMembers = [SELECT Id FROM OpportunityTeamMember 
                                                               WHERE OpportunityId = :opp.Id 
                                                               AND UserId = :latestApproval.Approver__c];
                if (existingMembers.isEmpty()) {
                    OpportunityTeamMember newMember = new OpportunityTeamMember();
                    newMember.OpportunityId = opp.Id;
                    newMember.UserId = latestApproval.Approver__c;
                    newMember.TeamMemberRole = 'Credit Underwriter'; // Assumption
                    newMember.OpportunityAccessLevel = 'Edit';
                    insert newMember;
                }
            }

            // 5. Submit for Approval
            Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
            req.setComments('Reopening from Reject Review. Reason: ' + reason);
            req.setObjectId(opp.Id);
            req.setSubmitterId(UserInfo.getUserId()); 
            Approval.ProcessResult result = Approval.process(req);

        } catch (Exception ex) {
            throw ex;
        }
    }
}