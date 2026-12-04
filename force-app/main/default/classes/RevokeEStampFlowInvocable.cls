/**
** @author        snehil.jaiswal
** @date          26/03/2026
** @description   Invocable class called by the Revoke eStamp flow.
**                Revokes eStamp for Combined Document checklists when the
**                loan stage changes to Withdrawn or Rejected and the stamp
**                type for the loan's state is not SHCIL.
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** snehil.jaiswal          26/03/2026      Initial Version
**
*/
public without sharing class RevokeEStampFlowInvocable {

    @InvocableMethod(label='Revoke eStamp on Stage Change'
                     description='Revokes eStamp for Combined Document checklists that have Completed status when the loan is Withdrawn or Rejected and the stamp type is not SHCIL'
                     category='eStamp')
    public static void revokeEStampOnStageChange(List<InputVariables> inputVariables) {
        Id loanApplicationId = inputVariables[0].loanApplicationId;


        // Pick up Combined Documents where eSign is active (revoke eSign first, then eStamp)
        // OR where eSign was never done but eStamp is completed (revoke eStamp directly).
        List<String> esignRevocableStatuses = new List<String>{
            GlobalConstants.ESIGN_IN_PROGRESS,
            GlobalConstants.COMPLETED,
            GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE,
            GlobalConstants.ESIGN_REVOKED_FAILED
        };
        List<String> estampRevocableStatuses = new List<String>{
            GlobalConstants.ESTAMP_COMPLETED,
            GlobalConstants.ESTAMP_REVOKED_FAILED
        };

        List<Document_Checklist__c> docChecklists = [
            SELECT Id, Document_Name__c, Loan__c, Retry_Count__c,
                   eStamp_Status__c, eSign_Status__c, Document_Id__c, Docket_Id__c
            FROM Document_Checklist__c
            WHERE Loan__c = :loanApplicationId
            AND Document_Name__c = 'Combined Document'
            AND (
                eSign_Status__c IN :esignRevocableStatuses
                OR eStamp_Status__c IN :estampRevocableStatuses
            )
            WITH SYSTEM_MODE
        ];
        system.debug('Combined Document-->'+docChecklists);
        if (docChecklists.isEmpty()) {
            return;
        }

        String retryLimitStr = LMS_Mappings__mdt.getInstance('Retry_Limit').Value__c;
        Integer retryLimit   = retryLimitStr != null ? Integer.valueOf(retryLimitStr) - 1 : null;
        Set<Integer> retryErrorCodes = Utility.getRetryErrorCodes();

        for (Document_Checklist__c docChecklist : docChecklists) {
            if (esignRevocableStatuses.contains(docChecklist.eSign_Status__c)) {
                // eSign is in a revocable state — revoke eSign first;
                // the queueable will chain the eStamp revoke on success.
                RevokeDocumentIntegrationHandler.revokeDocument(
                    loanApplicationId, docChecklist, retryLimit, retryErrorCodes, GlobalConstants.REVOKEESIGN_INTEGRATION_MASTER);
            } else if (estampRevocableStatuses.contains(docChecklist.eStamp_Status__c)) {
                // eSign was never initiated — revoke eStamp directly.
                RevokeDocumentIntegrationHandler.revokeDocument(
                    loanApplicationId, docChecklist, retryLimit, retryErrorCodes, GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
            }
        }
    }

    /**
     * @description Input wrapper for the invocable method
     */
    public class InputVariables {
        @InvocableVariable(label='Loan Application Id' required=true)
        public Id loanApplicationId;
    }
}