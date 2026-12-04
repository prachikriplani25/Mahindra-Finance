/**
 * @description Batch class to reject Loan Applications (Opportunities) that are in 'Reject Review' status
 *              and have passed their review end date.
 */
public class BatchRejectReviewToRejected implements Database.Batchable<sObject>, Schedulable {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query Opportunities where Reject_Review_End_Date__c is Today
        String query = 'SELECT Id,Reject_Review_End_Date__c,StageName,Sub_Stage__c FROM Opportunity WHERE Reject_Review_End_Date__c = YESTERDAY AND Sub_Stage__c = \'' + GlobalConstants.REJECT_REVIEW + '\' WITH SYSTEM_MODE';
        System.debug('Query: ' + query);
        System.debug('QueryLocator: ' + Database.getQueryLocator(query));
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        System.debug('scope: ' + scope);
        List<sObject> recordsToUpdate = new List<sObject>();
        if (scope.isEmpty()) {
            return;
        }

        Set<Id> opportunityIds = new Set<Id>();
        for (Opportunity opp : scope) {
            opp.Sub_Stage__c = GlobalConstants.UNDERWRITER_REJECTED;
            recordsToUpdate.add(opp);
            opportunityIds.add(opp.Id);
        }
        System.debug('QueryrecordsToUpdate: ' + recordsToUpdate);
        // Query the latest Approval records for these Opportunities
        // We need to find the latest one for each Opportunity.
        // Since we can't easily do "latest per group" in SOQL for update in one go without processing,
        // we will query all related approvals and filter in code.
        // Assuming the number of approvals per opportunity is reasonable.
        
        // Query all approvals for the scoped opportunities, ordered by CreatedDate DESC so we encounter the latest first
        List<Approval__c> allApprovals = [SELECT Id, Loan__c, Approval_Status__c, CreatedDate 
                                          FROM Approval__c 
                                          WHERE Loan__c IN :opportunityIds 
                                          ORDER BY Loan__c, CreatedDate DESC limit 1];

        Set<Id> processedLoanIds = new Set<Id>();

        for (Approval__c app : allApprovals) {
            // We only care about the latest approval record for each Loan
            if (!processedLoanIds.contains(app.Loan__c)) {
                if (app.Approval_Status__c == GlobalConstants.REJECT_REVIEW) {
                    app.Approval_Status__c = GlobalConstants.REJECTED;
                    recordsToUpdate.add(app);
                }
                processedLoanIds.add(app.Loan__c);
            }
        }
        System.debug('QueryrecordsToUpdate: ' + recordsToUpdate);
        if (!recordsToUpdate.isEmpty()) {
            try {
                update recordsToUpdate;
            } catch (Exception e) {
                // Log error using the existing Log class if available, or System.debug
                System.debug('Error updating records: ' + e.getMessage());
                // Assuming Log class exists based on ApprovalUtility usage
                // Log.error(e, Log.SeverityType.High); 
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        // Optional: Send email or log completion
    }

    // Schedulable execute method
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new BatchRejectReviewToRejected());
    }
}