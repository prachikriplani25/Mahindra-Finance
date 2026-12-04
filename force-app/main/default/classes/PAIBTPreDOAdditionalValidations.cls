/**
 * @author Nagarro
 * @date 19/09/2026
 * @description Invocable class for Pre DO Additional Validations applicable for PA / IBT / Non-Personal Loan applications.
 *
 * Called from Flow at Pre DO stage.
 *
 * Runs:
 * 1. Repayment First EMI Date Validation
 * 2. Group Exposure Validation
 * 3. Asset Dedupe Validation
 * 4. App To App Dedupe Validation
 * 5. RC Limit Validation
 * 6. IBT Additional Validations
 * 7. Created Date Validation
 * 8. Rate Mismatch Validation
 * 9. FCU Risk Alert Validation
 * 10. Custodian Code Validation
 * 11. Hold Disbursement Validation
 * 12. DMS Identifier Validation
 * 13. Loan Discovery Validation
 *
 * Respects Disable_Additional_Validations__c flags.
 */
public with sharing class PAIBTPreDOAdditionalValidations {

    @InvocableMethod(
        label='PA IBT Pre DO Additional Validations'
        description='Runs Pre DO Additional Validations for PA / IBT / Non-Personal Loan applications.'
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
                output.failureRemarks = ex.getMessage();
                output.sendBackValues = null;
            }
            results.add(output);
        }

        return results;
    }

    private static OutputVariables processValidations(Id opportunityId) {

        Opportunity opp = [
            SELECT Id,Name,RecordType.DeveloperName,Loan_Sanction_Date__c,DateTimeCreated__c,
                   FCU_Sampled_Status__c,FCU_Status__c,Vehicle_Type__c,Process_for_the_Application__c,
                   Sector__c,Contract_Type__c,Repayment_Account_From__c,Zero_RC_Limit_Dealer__c,
                   Hold_Disbursement__c,Hold_Disbursement_Amount__c,Cash_Flow_Collectible__c,
                   Insurance_Premium__c,Dealer_Subvention__c,Total_Cash_Flow__c,Sanctioned_Loan_Amount__c,
                   Loan_Asset__r.Asset_Registrable__c, StageName, Parent_Contract_Number__c, BE_Code__c
            FROM Opportunity
            WHERE Id = :opportunityId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        Disable_Additional_Validations__c disableFlags = Disable_Additional_Validations__c.getInstance();

        // Match the master switch used by the manual Pre-DO validation action.
        if (disableFlags != null && disableFlags.Disable_Pre_DO_Additional_Validation__c) {
            return buildOutput(new List<AdditionalValidationService.Validation>());
        }

        List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();

        // Validation 1 : Repayment First EMI Date
        // Disable Flag : Disable_Repayment_Details_Validation__c
        if (!disableFlags.Disable_Repayment_Details_Validation__c) {

            if (!AdditionalValidationService.isValidRepaymentSchedule(opp)) {

                API_Response_Mapping__mdt errorResponse =
                    API_Response_Mapping__mdt.getInstance('FIRST_EMI_INVALID_DATE');

                AdditionalValidationService.Validation validation =
                    new AdditionalValidationService.Validation();

                validation.error_code = errorResponse.Error_Message__c;
                validation.description =
                    'Loan Application - ' +
                    opp.Name +
                    ' : ' +
                    Label.CPC_First_EMI_Invalid_Date;

                validationList.add(validation);
            }
        }

        // Validation 2 : Group Exposure Validation
        // Disable Flag handled inside service
        validationList.addAll(AdditionalValidationService.groupExposureAPIValidation(opp));

        // Validation 3 : Asset Dedupe Validation
        // Disable Flag handled inside service
        validationList.addAll(AdditionalValidationService.assetDedupeAPIValidation(opp));

        // Validation 4 : App To App Dedupe Validation
        // Disable Flag : Disable_App_To_App_Dedupe_Validation__c
        if (!disableFlags.Disable_App_To_App_Dedupe_Validation__c) {
            validationList.addAll(AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(opp));
        }

        // Validation 5 : RC Limit Validation
        List<String> rcEnabledVehicleTypes =
            App_Constants__mdt.getInstance('RC_Limit_enabled_Vehicle_Types').Value__c.split(',');

        List<String> assetRegistrableVerticals = App_Constants__mdt.getInstance('RC_Limit_Asset_Registrable_Verticals').Value__c.split(',');

        Boolean shouldRunRcValidation = opp.Zero_RC_Limit_Dealer__c != true
            							&& rcEnabledVehicleTypes.contains(opp.Vehicle_Type__c)
            							&& opp.Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_NEW
            							&& opp.Process_for_the_Application__c != GlobalConstants.PROCESS_OF_APPLICATION_CAT_C
										&& (!assetRegistrableVerticals.contains(opp.Sector__c) ||
										   (assetRegistrableVerticals.contains(opp.Sector__c)
											&& opp.Loan_Asset__r.Asset_Registrable__c == GlobalConstants.YES));

        if (shouldRunRcValidation) {
            validationList.addAll(AdditionalValidationService.rcLimitCheck(opp));
        }

        // Validation 6 : IBT Additional Validations
        // Current implementation performs the IBT NOC and SOH/ECC validations.
        validationList.addAll(AdditionalValidationService.performIBTAdditonalValidations(opp));

        // Validation 7 : Created Date Validation
        // Disable Flag : Disable_Created_Date_Validation__c
        if (!disableFlags.Disable_Created_Date_Validation__c) {
            validationList.addAll(AdditionalValidationService.createdDateValidation(opp));
        }

        // Validation 8 : Rate Mismatch Validation
        // Disable Flag : Disable_Rate_Mismatch_Validation__c
        if (!disableFlags.Disable_Rate_Mismatch_Validation__c) {
            if (!AdditionalValidationService.isValidInterestRate(opp)) {
                API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('RATE_MISMATCH');
                AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();

                validation.error_code = errorResponse.Error_Message__c;
                validation.description = 'Loan Application - ' + opp.Name + ' : ' + errorResponse.Error_Message__c;
                validationList.add(validation);
            }
        }

        // Validation 9 : FCU Risk Alert Validation
        // Disable Flag : Disable_RCU_Risk_Alert__c
        if (!disableFlags.Disable_RCU_Risk_Alert__c && opp.FCU_Sampled_Status__c == 'Risk Alert' && opp.FCU_Status__c == GlobalConstants.FCU_STATUS_REJECTED) {
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('RISK_ALERT');
            AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();

            validation.error_code = errorResponse.DeveloperName;
            validation.description = 'Loan Application - ' + opp.Name + ' : ' + errorResponse.Error_Message__c;
            validationList.add(validation);
        }

        // Validation 10 : Custodian Code Validation
        // Disable Flag : Disable_Custodian_Code_Validation__c
        if (!disableFlags.Disable_Custodian_Code_Validation__c && opp.Repayment_Account_From__c != null) {

            List<Banking_Detail__c> bankingDetails = [SELECT Custodian_Code__c FROM Banking_Detail__c
														WHERE Applicant__c = :opp.Repayment_Account_From__c
														AND Applicant__r.Loan__c = :opp.Id
														WITH SYSTEM_MODE
														LIMIT 1
													 ];

            String custodianCode = bankingDetails.isEmpty() ? null : bankingDetails[0].Custodian_Code__c;
            if (String.isBlank(custodianCode)) {
                API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('Custodian_Code');
                AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();

                validation.error_code = errorResponse.DeveloperName;
                validation.description = 'Loan Application - ' + opp.Name + ' : ' + errorResponse.Error_Message__c;
                validationList.add(validation);
            }
        }

        // Validation 11 : Hold Disbursement Validation
        // Disable Flag : Disable_Hold_Disbursement_Validation__c
        if (!disableFlags.Disable_Hold_Disbursement_Validation__c
            && !AdditionalValidationService.isValidHoldDisbursementAmount(opp)) {

            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('Hold_Disbursement_Validation');
            AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();

            validation.error_code = errorResponse.DeveloperName;
            validation.description = 'Loan Application - ' + opp.Name + ' : ' + errorResponse.Error_Message__c;
            validationList.add(validation);
        }

        // Validation 12 : DMS Identifier Validation
        // Disable Flag : Disable_DMS_Id_Check__c
        if (!disableFlags.Disable_DMS_Id_Check__c) {

            List<Document_Checklist__c> checklistWithoutDms = [SELECT Id FROM Document_Checklist__c
                												WHERE Loan__c = :opp.Id
																AND DMS_Identifier__c = null
																AND Active__c = true
																WITH SYSTEM_MODE
																LIMIT 1
															  ];

            if (!checklistWithoutDms.isEmpty()) {
                AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                validation.error_code = 'DMS_IDENTIFIER_VALIDATION';
                validation.description = 'DMS Identifier for Document Checklist can not be null';
                validationList.add(validation);
            }
        }

        // Validation 13 : Loan Discovery Validation
        // Keep Last - Has DML
        // Disable Flag : Disable_Loan_Discovery_API__c
        if (!disableFlags.Disable_Loan_Discovery_API__c) {
            LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper response = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(opportunityId);
            AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();

            if(response?.status == GlobalConstants.LOAN_DISCOVERY_SUCCESS
                && (response?.decision != GlobalConstants.LOAN_DISCOVERY_DECISION_ALLOWED
                    || response?.decisionReason != GlobalConstants.NO_SEND_BACK)){
                validation.error_code = response.decision;
                validation.description = response.decisionReason;
                validationList.add(validation);
            }else if(response?.status == GlobalConstants.LOAN_DISCOVERY_FAILED){
                validation.error_code = GlobalConstants.LOAN_DISCOVERY_API_FAILED;
                validation.description = GlobalConstants.LOAN_DISCOVERY_API_FAILED;
                validationList.add(validation);
            }
        }

        return buildOutput(validationList);
    }

    private static OutputVariables buildOutput(List<AdditionalValidationService.Validation> validationList){
        OutputVariables output = new OutputVariables();

        if(validationList.isEmpty()) {
            output.isValidationPassed = true;
            output.failureRemarks = 'No Send Back';
            output.sendBackValues = null;

        }else {
            Set<String> sendBackValues = new Set<String>();
            List<String> descriptions = new List<String>();

            for (AdditionalValidationService.Validation validation : validationList) {
                sendBackValues.add(getValidPreDoSendBackValue(validation));
                descriptions.add(validation.description);
            }
            output.isValidationPassed = false;
            output.sendBackValues = AdditionalValidationService.formatMultiSelectPicklist(
                new List<String>(sendBackValues)
            );
            output.failureRemarks = 'Few Additional Validations Failed - '
                                    + AdditionalValidationService.formatMultiSelectPicklist(descriptions);
        }
        System.debug('output:: '+output);
        return output;
    }

    /**
     * sendBackValues is saved by the Flow in Opportunity.Pre_DO_Validation_Send_Back__c,
     * which is a restricted multi-select picklist. Validation services may return a
     * developer name (for example RISK_ALERT); map it to an allowed business value.
     * The detailed service response remains available in failureRemarks.
    */
    private static String getValidPreDoSendBackValue(AdditionalValidationService.Validation validation) {
        Set<String> validValues = new Set<String>();
        Schema.DescribeFieldResult sendBackField = Opportunity.Pre_DO_Validation_Send_Back__c.getDescribe();
        for (Schema.PicklistEntry entry : sendBackField.getPicklistValues()) {
            if (entry.isActive()) {
                validValues.add(entry.getValue());
            }
        }

        List<String> candidates = new List<String>{ validation.error_code, validation.description };
        if (String.isNotBlank(validation.error_code)) {
            API_Response_Mapping__mdt mapping = API_Response_Mapping__mdt.getInstance(validation.error_code);
            if (mapping != null) {
                candidates.add(mapping.Error_Message__c);
            }
        }

        for (String candidate : candidates) {
            if (String.isNotBlank(candidate) && validValues.contains(candidate)) {
                return candidate;
            }
        }
        return null;
    }

    public class InputVariables {
        @InvocableVariable(label='Opportunity Id' required=true)
        public Id opportunityId;
    }

    public class OutputVariables {
        @InvocableVariable(label='Is Validation Passed')
        public Boolean isValidationPassed;

        @InvocableVariable(label='Failure Remarks')
        public String failureRemarks;

        @InvocableVariable(label='Send Back Values')
        public String sendBackValues;
    }
}