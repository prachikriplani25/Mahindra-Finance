/**
 * Starts the Super Web notification when CPC dedupe is completed.
 * Add this class as an Apex action in an Opportunity after-save flow that
 * detects CPC_Dedupe_Tasks_Status__c changing to Completed.
 */
public with sharing class SuperWebDedupeCompletionNotifier {
    public class Request {
        @InvocableVariable(required=true)
        public Id opportunityId;
    }

    @InvocableMethod(label='Notify Super Web on CPC Dedupe Completion'
                     description='Queues the Super Web notification for an EPL application after CPC dedupe is completed.')
    public static void notifySuperWeb(List<Request> requests) {
        System.debug('Super Web Dedupe Completion Notifier: Received requests: ' + requests);
        Set<Id> opportunityIds = new Set<Id>();
        if (requests != null) {
            for (Request request : requests) {
                if (request != null && request.opportunityId != null) {
                    opportunityIds.add(request.opportunityId);
                }
            }
        }
        System.debug('Super Web Dedupe Completion Notifier: Opportunity Ids to notify: ' + opportunityIds);
        for (Id opportunityId : opportunityIds) {
            System.enqueueJob(new SuperWebDedupeCompletionQueueable(opportunityId));
        }
    }
}