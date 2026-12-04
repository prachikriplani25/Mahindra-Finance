/**
 * @description SN-12726. Synchronous offer generation. All callouts precede checklist,
 * offer invalidation and error-log DML. Sherlock runs independently at application creation.
 */
public with sharing class SALPLOfferService {
    public static final String PRODUCT_TYPE = 'SALPL_Web';
    public static final String INCOME_ASSESSMENT_DONE = 'Income Assessment Done';
    private static final Integer MAX_CALLOUT_TIME_MILLISECONDS = 120000; // SN-12726: Combined synchronous callout budget.
    public class OfferException extends Exception {}

    /** @description Execute a fresh attempt; existing offers never bypass integration steps. */
    public static Map<String, Object> generateOffer(Id loanApplicationId) {
        Map<String, Object> result = new Map<String, Object>{'success' => false};
        Boolean generationAttempted = false;
        String failedApi;
        try {
            Opportunity loanApplication = getLoanApplication(loanApplicationId);
            validatePrerequisites(loanApplication);
            generationAttempted = true;
            failedApi = 'Group Exposure';
            Long integrationStartedAt = System.currentTimeMillis(); // SN-12726: Include Exposure in the callout budget.
            executeGroupExposure(loanApplication);
            failedApi = 'BRE';
            Integer remainingCalloutTime = MAX_CALLOUT_TIME_MILLISECONDS - (Integer) (System.currentTimeMillis() - integrationStartedAt);
            Id offerId = new BREIntegrationHandler().generateOffer(loanApplication, remainingCalloutTime);
            if (offerId == null) {
                throw new OfferException(Label.SALPL_Offer_BRE_Failure);
            }
            result.put('success', true);
            result.put('offerId', offerId);
            result.put('message', Label.SALPL_Offer_Completed);
        } catch (OfferException processingException) {
            result.put('message', processingException.getMessage());
            if (generationAttempted) {
                Log.error(processingException, Log.SeverityType.High);
            }
        } catch (GenericException processingException) {
            // SN-12726: Display the shared integration's mapped technical error.
            result.put('message', processingException.getMessage());
            Log.error(processingException, Log.SeverityType.High);
        } catch (Exception processingException) {
            result.put('message', Label.SALPL_Offer_Failure);
            Log.error(processingException, Log.SeverityType.High);
        } finally {
            if (result.get('success') != true) {
                result.put('failedApi', failedApi);
            }
            // SN-12726: No remaining callouts. Persist each attempted integration once.
            try {
                IntegrationUtility.createChecklist();
            } catch (Exception auditException) {
                result.put('success', false);
                result.put('message', Label.SALPL_Offer_Failure);
                Log.error(auditException, Log.SeverityType.High);
            }
            if (generationAttempted && result.get('success') != true) {
                try {
                    invalidatePreviousOffers(loanApplicationId);
                } catch (Exception invalidationException) {
                    result.put('message', Label.SALPL_Offer_Failure);
                    Log.error(invalidationException, Log.SeverityType.High);
                }
            }
            try {
                Log.saveLogs();
            } catch (Exception logException) {
                result.put('success', false);
                result.put('message', Label.SALPL_Offer_Failure);
            }
        }
        return result;
    }

    /** @description Read the scoped loan and primary applicant in user mode. */
    private static Opportunity getLoanApplication(Id loanApplicationId) {
        List<Opportunity> applications = [SELECT Id, RecordType.DeveloperName, PL_Product_Type__c,
            Application_Id__c, Primary_Applicant__c, StageName, Vertical__c, Contract_Type__c FROM Opportunity
            WHERE Id = :loanApplicationId WITH USER_MODE];
        if (applications.isEmpty()) {
            throw new OfferException(Label.SALPL_Offer_Access);
        }
        return applications[0];
    }

    /** @description SN-12726. Required Income Verification and Dedupe gates restored for this design. */
    private static void validatePrerequisites(Opportunity loanApplication) {
        if (loanApplication.RecordType.DeveloperName != GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME
            || loanApplication.PL_Product_Type__c != PRODUCT_TYPE) {
            throw new OfferException(Label.SALPL_Offer_Access);
        }
        if (loanApplication.Primary_Applicant__c == null) {
            throw new OfferException(Label.SALPL_Offer_Income);
        }
        // SN-12726: A historical completed assessment must not override the current active assessment.
        List<Viability_Template__c> incomeAssessments = [SELECT Income_Assessment_Status__c
            FROM Viability_Template__c WHERE Applicant__c = :loanApplication.Primary_Applicant__c
            AND Is_Active__c = true WITH USER_MODE ORDER BY CreatedDate DESC, Id DESC LIMIT 1];
        if (incomeAssessments.isEmpty()
            || incomeAssessments[0].Income_Assessment_Status__c != INCOME_ASSESSMENT_DONE) {
            throw new OfferException(Label.SALPL_Offer_Income);
        }
        List<Case> incompleteDedupeCases = [SELECT Id FROM Case
            WHERE Loan_Application__c = :loanApplication.Id AND Type = :GlobalConstants.DEDUPE_CASE_TYPE
            AND Status != :GlobalConstants.COMPLETED WITH SYSTEM_MODE LIMIT 1];
        if (!incompleteDedupeCases.isEmpty()) {
            throw new OfferException(Label.SALPL_Offer_Dedupe);
        }
    }

    /** @description SN-12726. Reuse the shared Exposure call, bypass and validation messages. */
    private static void executeGroupExposure(Opportunity loanApplication) {
        List<AdditionalValidationService.Validation> validations =
            AdditionalValidationService.groupExposureAPIValidation(loanApplication);
        if (!validations.isEmpty()) {
            List<String> messages = new List<String>();
            for (AdditionalValidationService.Validation validation : validations) {
                messages.add(validation.description);
            }
            throw new OfferException(String.join(messages, '\n'));
        }
    }

    /** @description Failed regeneration invalidates current offers while preserving audit records. */
    private static void invalidatePreviousOffers(Id loanApplicationId) {
        List<BRE_Output__c> previousOffers = [SELECT Id, Final_BRE_Output__c FROM BRE_Output__c
            WHERE Loan__c = :loanApplicationId AND Final_BRE_Output__c = true WITH SYSTEM_MODE];
        for (BRE_Output__c offer : previousOffers) {
            offer.Final_BRE_Output__c = false;
        }
        if (!previousOffers.isEmpty()) {
            update as system previousOffers;
        }
    }
}