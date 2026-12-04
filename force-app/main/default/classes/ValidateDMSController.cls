/**
** @author        Deepesh Bansal 
** @date          29/03/2026
** @description   This class is used for validating the dms present against all gcp identifiers
** Test class : ValidateDMSControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       29/03/2026       MT-15227    Initial Version
**
*/
public with sharing class ValidateDMSController {

    public ValidateDMSController() {}

    /**
     * @description Validates that every active Document Checklist record linked to the given
     *              Opportunity that has a GCP Identifier also has a DMS Identifier.
     * @param  opportunityId  Salesforce Id of the Opportunity (Loan__c)
     * @return DMSValidationResponse wrapper containing overall status and, when failing,
     *         details of each checklist missing a DMS Identifier
     */
    @AuraEnabled
    public static DMSValidationResponse validateDMS(Id opportunityId) {
        try {
            List<Document_Checklist__c> checklistsWithGCP = [
                SELECT Id, Document_Name__c, Checklist_ID__c, GCP_Identifier__c, DMS_Identifier__c,
                       Loan__r.Application_Id__c, Loan__r.Lead_Id__c, Loan__r.Primary_Applicant__r.External_Customer_Id__c 
                FROM Document_Checklist__c
                WHERE Loan__c = :opportunityId
                  AND GCP_Identifier__c != NULL
                  AND Active__c = true
                WITH SYSTEM_MODE
            ];

            List<DocumentChecklistDetail> missingDMSList = new List<DocumentChecklistDetail>();
            List<NotifyMissingDMSIntegrationHandler.DocumentDetail> notifyDocuments =
                new List<NotifyMissingDMSIntegrationHandler.DocumentDetail>();
            String loanApplicationId;
            String leadId;
            String customerId;

            for (Document_Checklist__c dc : checklistsWithGCP) {
                if (String.isBlank(dc.DMS_Identifier__c)) {
                    missingDMSList.add(new DocumentChecklistDetail(dc));
                    notifyDocuments.add(
                        new NotifyMissingDMSIntegrationHandler.DocumentDetail(
                            dc.GCP_Identifier__c, dc.Checklist_ID__c
                        )
                    );
                    if (loanApplicationId == null) {
                        loanApplicationId = dc.Loan__r.Application_Id__c;
                        leadId = dc.Loan__r.Lead_Id__c;
                        customerId = dc.Loan__r.Primary_Applicant__r.External_Customer_Id__c;
                    }
                }
            }

            DMSValidationResponse response = new DMSValidationResponse();
            response.missingDMSChecklists = missingDMSList;

            if (missingDMSList.isEmpty()) {
                response.status = 'success';
            } else {
                response.status = 'failed';
                NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest notifyRequest =
                    new NotifyMissingDMSIntegrationHandler.NotifyMissingDMSRequest(
                        loanApplicationId, leadId, customerId, notifyDocuments
                    );
                NotifyMissingDMSIntegrationHandler.sendNotification(opportunityId, notifyRequest);
            }

            return response;

        } catch (Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
            throw e;
        }
    }

    /**
     * @description Top-level response wrapper returned to the caller.
     */
    public class DMSValidationResponse {
        @AuraEnabled public String status;
        @AuraEnabled public List<DocumentChecklistDetail> missingDMSChecklists;
    }

    /**
     * @description Detail wrapper for a Document Checklist record missing a DMS Identifier.
     */
    public class DocumentChecklistDetail {
        @AuraEnabled public String documentChecklistId;
        @AuraEnabled public String documentName;
        @AuraEnabled public String checklistId;
        @AuraEnabled public String gcpIdentifier;

        public DocumentChecklistDetail(Document_Checklist__c dc) {
            this.documentChecklistId = dc.Id;
            this.documentName        = dc.Document_Name__c;
            this.checklistId         = dc.Checklist_ID__c;
            this.gcpIdentifier       = dc.GCP_Identifier__c;
        }
    }
}