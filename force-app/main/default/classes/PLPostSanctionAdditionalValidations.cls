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
public with sharing class PLPostSanctionAdditionalValidations {

    @InvocableMethod(
        label='PL Post Sanction Additional Validations'
        description='Runs Repayment First EMI Date and Rate Mismatch validations for Personal Loan Post Sanction stage. Respects Disable_Additional_Validations__c disable flags.'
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

        Opportunity opp = [
            SELECT Id, Name
            FROM   Opportunity
            WHERE  Id = :opportunityId
            WITH   SYSTEM_MODE
            LIMIT  1
        ];

        Disable_Additional_Validations__c disableFlags =
            Disable_Additional_Validations__c.getInstance();

        List<AdditionalValidationService.Validation> validationList =
            new List<AdditionalValidationService.Validation>();

        // ── Validation 1: Repayment First EMI Date ──────────────────────────
        // Disable flag: Disable_Repayment_Details_Validation__c
        if (!disableFlags.Disable_Repayment_Details_Validation__c) {
            if (!AdditionalValidationService.isValidRepaymentSchedule(opp)) {
                API_Response_Mapping__mdt emiError =
                    API_Response_Mapping__mdt.getInstance('FIRST_EMI_INVALID_DATE');
                AdditionalValidationService.Validation emiValidation =
                    new AdditionalValidationService.Validation();
                emiValidation.error_code  = emiError.DeveloperName;
                emiValidation.description = 'Loan Application - ' + opp.Name
                                            + ' : ' + Label.CPC_First_EMI_Invalid_Date;
                validationList.add(emiValidation);
            }
        }

        // ── Validation 2: Rate Mismatch (Repayment Detail vs BRE Output) ────
        // Disable flag: Disable_Rate_Mismatch_Validation__c
        if (!disableFlags.Disable_Rate_Mismatch_Validation__c) {
            if (!AdditionalValidationService.isValidInterestRate(opp)) {
                API_Response_Mapping__mdt rateMismatchError =
                    API_Response_Mapping__mdt.getInstance('RATE_MISMATCH');
                AdditionalValidationService.Validation rateMismatchValidation =
                    new AdditionalValidationService.Validation();
                rateMismatchValidation.error_code  = rateMismatchError.DeveloperName;
                rateMismatchValidation.description = 'Loan Application - ' + opp.Name
                                                     + ' : ' + rateMismatchError.Error_Message__c;
                validationList.add(rateMismatchValidation);
            }
        }

        // ── Build output ─────────────────────────────────────────────────────
        return buildOutput(validationList);
    }

    private static OutputVariables buildOutput(
        List<AdditionalValidationService.Validation> validationList
    ) {
        OutputVariables output = new OutputVariables();

        if (validationList.isEmpty()) {
            output.isValidationPassed = true;
            output.failureRemarks     = 'No Send Back';
            output.sendBackValues     = null;
        } else {
            List<String> errorCodes    = new List<String>();
            List<String> descriptions  = new List<String>();
            for (AdditionalValidationService.Validation v : validationList) {
                errorCodes.add(v.error_code);
                descriptions.add(v.description);
            }
            output.isValidationPassed = false;
            output.sendBackValues     = AdditionalValidationService.formatMultiSelectPicklist(errorCodes);
            output.failureRemarks     = 'Few Additional Validations Failed - '
                                        + AdditionalValidationService.formatMultiSelectPicklist(descriptions);
        }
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