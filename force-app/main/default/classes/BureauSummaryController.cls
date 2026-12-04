/**
 * @description       : Fetches active Bureau Response records for Opportunity.
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 29-04-2026
 * @last modified by  : Deepesh Bansal
**/
public with sharing class BureauSummaryController {
    private static final String ACTIVE_BUREAU_STATUS = 'INITIATED - SUCCESS';

    public class BureauResponseWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id applicantId;
        @AuraEnabled public String applicantName;
    }

    @AuraEnabled(cacheable=true)
    public static List<BureauResponseWrapper> getActiveBureauResponses(Id opportunityId) {
        if (opportunityId == null) {
            throw new GenericException('Opportunity Id is required.',true);
        }

        List<BureauResponseWrapper> wrappers = new List<BureauResponseWrapper>();
        for (Bureau_Response__c bureauResponse : [
            SELECT Id, Name, Applicant__c, Applicant__r.Name
            FROM Bureau_Response__c
            WHERE Applicant__r.Loan__c = :opportunityId
            AND Applicant__r.Is_Active__c = true
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
        ]) {
            BureauResponseWrapper wrapper = new BureauResponseWrapper();
            wrapper.id = bureauResponse.Id;
            wrapper.name = bureauResponse.Name;
            wrapper.applicantId = bureauResponse.Applicant__c;
            wrapper.applicantName = bureauResponse.Applicant__r.Name;
            wrappers.add(wrapper);
        }
        return wrappers;
    }
}