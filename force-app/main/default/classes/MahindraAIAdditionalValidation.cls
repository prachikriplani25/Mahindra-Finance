/**
** @author        Sayalee Kulkarni
** @date          04/05/2026
** @description   Invocable class for Personal Loan Post Sanction additional validations.
**                Called from a Flow at the Post Sanction stage to enforce:
**                  1. Repayment First EMI Date validation
**                  2. Rate Mismatch validation (Repayment Detail vs BRE Output)
**                Disable flags from Disable_Additional_Validations__c custom setting are checked
**                explicitly before each validation is invoked. Validation logic delegates to
**                AdditionalValidationService to keep a single source of truth.
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni     04/05/2026                      Initial Version
*/
public with sharing class MahindraAIAdditionalValidation {

    @InvocableMethod(
        label='Post Sanction AI Additional Validations'
        description='Runs Repayment First EMI Date and Rate Mismatch validations for Post Sanction stage. Respects Disable_Additional_Validations__c disable flags.'
        category='Validations'
    )
    public static List<OutputVariables> runValidations(List<InputVariables> inputs) {
        List<OutputVariables> results = new List<OutputVariables>();
        for (InputVariables input : inputs) {
            OutputVariables output = new OutputVariables();
            try {
                output = processValidations(input.opportunityId);
            } catch (Exception ex) {
                Log.error(ex, Log.SeverityType.High);
                Log.saveLogs();
                output.isValidationPassed = false;
                output.failureRemarks     = ex.getMessage();
                output.sendBackValues     = null;
            }
            results.add(output);
        }
        return results;
    }

    // ─── Core logic ───────────────────────────────────────────────────────────

    private static OutputVariables processValidations(Id opportunityId) {
        OutputVariables output = new OutputVariables();

        Opportunity updatedOpp = AdditionalValidationService.validateLoanApplication(opportunityId);

        output.sendBackValues     = updatedOpp.Post_Sanction_Additional_Send_Back__c;
        output.failureRemarks     = updatedOpp.Post_Sanction_Validation_CPC_Remarks__c;
        output.isValidationPassed = (updatedOpp.Post_Sanction_Additional_Send_Back__c == GlobalConstants.NO_SEND_BACK);

        return output;
    }

    // ─── Inner classes ────────────────────────────────────────────────────────

    /**
    * @description Input variables received from the Flow.
    */
    public class InputVariables {
        @InvocableVariable(label='Opportunity Id' required=true)
        public Id opportunityId;
    }

    /**
    * @description Output variables returned to the Flow.
    */
    public class OutputVariables {
        /** True when all enabled validations pass; false if any validation fails. */
        @InvocableVariable(label='Is Validation Passed')
        public Boolean isValidationPassed;

        /** Human-readable remarks string — mirrors Post_Sanction_Validation_CPC_Remarks__c format. */
        @InvocableVariable(label='Failure Remarks')
        public String failureRemarks;

        /** Semicolon-separated error codes — mirrors Post_Sanction_Additional_Send_Back__c format. */
        @InvocableVariable(label='Send Back Values')
        public String sendBackValues;
    }
}