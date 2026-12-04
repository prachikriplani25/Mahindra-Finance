/**
** @author        Sayalee Kulkarni
** @date          04/05/2026
** @description   Invocable class for Personal Loan Post Sanction additional validations.
**                Called from a Flow at the Post Sanction stage to enforce:
**                  1. Repayment First EMI Date validation
**                  2. Rate Mismatch validation (Repayment Detail vs BRE Output)
**                  3. DMS Identifier validation on active Document Checklist records
**                Disable flags from Disable_Additional_Validations__c custom setting are checked
**                explicitly before each validation is invoked. Validation logic delegates to
**                AdditionalValidationService to keep a single source of truth.
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni     04/05/2026                      Initial Version
*/
public with sharing class PLPreDOAdditionalValidations {

    @InvocableMethod(
        label='PL Pre DO Additional Validations'
        description='Runs Group Exposure, Created Date, FCU Risk Alert, and DMS Identifier validations for Personal Loan Pre DO stage. Respects Disable_Additional_Validations__c disable flags where applicable.'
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

        // SN-12726: Reuse the application query, including fields required by shared validations.
        List<Opportunity> loanApplications = Utility.getOpportunityById(opportunityId);
        Opportunity opp = loanApplications[0];

        Disable_Additional_Validations__c disableFlags =
            Disable_Additional_Validations__c.getInstance();

        List<AdditionalValidationService.Validation> validationList =
            new List<AdditionalValidationService.Validation>();

        // ── Validation 1: Repayment First EMI Date ──────────────────────────────
        // Disable flag: Disable_Repayment_Details_Validation__c
        if (!disableFlags.Disable_Repayment_Details_Validation__c) {
            if (!AdditionalValidationService.isValidRepaymentSchedule(opp)) {
                API_Response_Mapping__mdt emiError =
                    API_Response_Mapping__mdt.getInstance('FIRST_EMI_INVALID_DATE');
                AdditionalValidationService.Validation emiValidation =
                    new AdditionalValidationService.Validation();
                emiValidation.error_code  = emiError.Error_Message__c;
                emiValidation.description = 'Loan Application - ' + opp.Name
                                            + ' : ' + Label.CPC_First_EMI_Invalid_Date;
                validationList.add(emiValidation);
            }
        }

        // ── Validation 2: Rate Mismatch (Repayment Detail vs BRE Output) ───────
        // Disable flag: Disable_Rate_Mismatch_Validation__c
        if (!disableFlags.Disable_Rate_Mismatch_Validation__c) {
            if (!AdditionalValidationService.isValidInterestRate(opp)) {
                API_Response_Mapping__mdt rateMismatchError =
                    API_Response_Mapping__mdt.getInstance('RATE_MISMATCH');
                AdditionalValidationService.Validation rateMismatchValidation =
                    new AdditionalValidationService.Validation();
                rateMismatchValidation.error_code  = rateMismatchError.Error_Message__c;
                rateMismatchValidation.description = 'Loan Application - ' + opp.Name
                                                     + ' : ' + rateMismatchError.Error_Message__c;
                validationList.add(rateMismatchValidation);
            }
        }

        // ── Validation 3: Group Exposure API Validation ──────────────────────────
        // Disable flag: Disable_Group_Exposure_API_Validation__c
        if (!disableFlags.Disable_Group_Exposure_API_Validation__c) {
            validationList.addAll(AdditionalValidationService.groupExposureAPIValidation(opp));
        }

        // ── Validation 4: Created Date Validation ───────────────────────────────
        // Disable flag: Disable_Created_Date_Validation__c
        if (!disableFlags.Disable_Created_Date_Validation__c) {
            validationList.addAll(AdditionalValidationService.createdDateValidation(opp));
        }

        // ── Validation 5: FCU Sampled Status should not be Risk Alert ───────────
        // Disable flag: Disable_RCU_Risk_Alert__c
        if (!disableFlags.Disable_RCU_Risk_Alert__c
            && opp.FCU_Sampled_Status__c == 'Risk Alert'
            && opp.FCU_Status__c == GlobalConstants.FCU_STATUS_REJECTED) {
            API_Response_Mapping__mdt riskAlertError =
                API_Response_Mapping__mdt.getInstance('RISK_ALERT');
            AdditionalValidationService.Validation riskAlertValidation =
                new AdditionalValidationService.Validation();
            riskAlertValidation.error_code  = riskAlertError.DeveloperName;
            riskAlertValidation.description = 'Loan Application - ' + opp.Name
                                             + ' : ' + riskAlertError.Error_Message__c;
            validationList.add(riskAlertValidation);
        }

        // ── Validation 6: Active Document Checklist should have DMS Identifier ──
        List<Document_Checklist__c> checklistWithoutDms = [
            SELECT Id
            FROM   Document_Checklist__c
            WHERE  Loan__c = :opp.Id
            AND    DMS_Identifier__c = null
            AND    Active__c = true
            WITH   SYSTEM_MODE
            LIMIT  1
        ];

        if (!checklistWithoutDms.isEmpty()) {
            AdditionalValidationService.Validation dmsValidation =
                new AdditionalValidationService.Validation();
            dmsValidation.error_code  = 'DMS_IDENTIFIER_VALIDATION';
            dmsValidation.description = 'DMS Identifier for Document Checklist can not be null';
            validationList.add(dmsValidation);
        }

        // Call NOC Hold before Loan Discovery, which performs DML.
        String includedNocContracts = System.Label.NOC_API_Included_Contracts;
        if (!disableFlags.Disable_NOC_Status_API__c
            && String.isNotBlank(includedNocContracts)
            && String.isNotBlank(opp.Contract_Type__c)) {
            List<String> includedContracts = includedNocContracts.deleteWhitespace().split(',');
            if (includedContracts.contains(opp.Contract_Type__c.deleteWhitespace())) {
                validationList.addAll(AdditionalValidationService.checkNOCHold(opp));
            }
        }

        // ── Validation : Loan Discover Api status ────────────────────────────── //keet it last -it has DML
        //MT-17364 - MT-17419 starts -------- //Neha
        Disable_Additional_Validations__c disableAdditionalValidations = Disable_Additional_Validations__c.getInstance();
        if(!disableAdditionalValidations.Disable_Loan_Discovery_API__c){
            Loan_Discovery_API_Config__mdt lddConfig = AdditionalValidationService.getLoanDiscoveryConfig(opportunityId);

            if (lddConfig != null) {
                LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper lddResponse = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opportunityId, lddConfig);
                AdditionalValidationService.Validation loanDeviationValidation = new AdditionalValidationService.Validation();
                if(lddResponse?.status == GlobalConstants.LOAN_DISCOVERY_SUCCESS && (lddResponse?.decision != GlobalConstants.LOAN_DISCOVERY_DECISION_ALLOWED || lddResponse?.decisionReason != GlobalConstants.NO_SEND_BACK)){
                    loanDeviationValidation.error_code = lddResponse.decision;
                    loanDeviationValidation.description = lddResponse.decisionReason;
                    validationList.add(loanDeviationValidation);
                }else if(lddResponse?.status == GlobalConstants.LOAN_DISCOVERY_FAILED){
                    loanDeviationValidation.error_code = GlobalConstants.LOAN_DISCOVERY_API_FAILED;
                    loanDeviationValidation.description = GlobalConstants.LOAN_DISCOVERY_API_FAILED;
                    validationList.add(loanDeviationValidation);
                }
            }
        }
        //MT-17364 - MT-17419 ends -------- 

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