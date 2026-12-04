/**
** @author        Deepesh Bansal
** @date          30/09/2025
** @description   This class is used to compute the minimum installment amount for IBT
** Test class : IBTIntallmentAmountServiceTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal      30/09/2025        MT-12246       Initial Version
**
*/
public with sharing class IBTIntallmentAmountService {

    //This Variable Store repayment frequency in month
    @TestVisible
    private static Map<String, Object> repaymentFrequencyInMonth = new Map<String, Object>();
    
    /** @description To get the Validated Response for IBT Miminum Validation
     * @param ibtRequestWrapper
     * @return IBTResponseWrapper
     */
    public static IBTResponseWrapper validateIBTIntallmentAmount(IBTRequestWrapper ibtRequestWrapper){
        IBTResponseWrapper responseWrapper = new IBTResponseWrapper();
        String repaymentFrequencyJson = App_Constants__mdt.getInstance('Repayment_Frequency_Converstion_Mapping')?.Value_Long__c;
        if(repaymentFrequencyJson != null){
            repaymentFrequencyInMonth = (Map<String, Object>)JSON.deserializeUntyped(repaymentFrequencyJson);
        } else{
            responseWrapper.success = false;
            responseWrapper.message = 'Repayment_Frequency_Converstion_Mapping Metadata under App Constant is not present.';
            return responseWrapper;
        }
        if(ibtRequestWrapper != null){
            ValidatedLoanDetailsWrapper parentLoanVal = validateLoanDetails(ibtRequestWrapper?.parentloanDetails);
            ValidatedLoanDetailsWrapper childLoanVal = validateLoanDetails(ibtRequestWrapper?.childloanDetails);
			System.debug(Json.serialize(parentLoanVal));
            System.debug(Json.serialize(childLoanVal));
            responseWrapper = getMinimumInstallment(ibtRequestWrapper, parentLoanVal, childLoanVal);
            responseWrapper.success = true;
        } else{
            responseWrapper.success = false;
            responseWrapper.message = 'No data present.';
        }
        return responseWrapper;
    }

    /** @description To get minimum intallment amount for IBT
     * @param ibtRequestWrapper
     * @param parentLoanVal
     * @param childLoanVal
     * @return IBTResponseWrapper
     */
    public static IBTResponseWrapper getMinimumInstallment(IBTRequestWrapper ibtRequestWrapper, ValidatedLoanDetailsWrapper parentLoanVal, ValidatedLoanDetailsWrapper childLoanVal){
        String skipFirstInstalmentValidation = App_Constants__mdt.getInstance('SkipFirstMinimumInsValidation')?.Value__c;
        String skipFirstInstalmentStages = App_Constants__mdt.getInstance('SkipFirstMinimumInsStages')?.Value__c;
        ibtRequestWrapper.ibtloanDetails.loanFrequencyInteger = (Integer)repaymentFrequencyInMonth.get(ibtRequestWrapper.ibtloanDetails.loanFrequency);
        Integer ibtEMICount = Integer.valueOf(ibtRequestWrapper.ibtloanDetails.loanFrequencyInteger * ibtRequestWrapper.ibtloanDetails.pendingLoanIntallments);
        IBTResponseWrapper responseWrapper = new IBTResponseWrapper();
        responseWrapper.ibtRepaymentScheduleDetails = new List<IBTRepaymentScheduleDetails>();
        Integer currentInstallment = 1;
        Decimal minimumInstallment = 0;
        /*Integer maxLoanFrequency = parentLoanVal.installmentInMonth < childLoanVal.installmentInMonth ? childLoanVal.installmentInMonth < ibtEMICount ? ibtEMICount : childLoanVal.installmentInMonth : parentLoanVal.installmentInMonth < ibtEMICount ? ibtEMICount : parentLoanVal.installmentInMonth;*/

        Integer maxLoanFrequency = ibtEMICount;

        for(Integer i = 0; i < maxLoanFrequency; i++){
            Integer frequencyMod = Math.Mod(i+1, ibtRequestWrapper.ibtloanDetails.loanFrequencyInteger);
            Decimal minimumMonthlyInstallment = 0;
            if(i < parentLoanVal.duration){
                minimumMonthlyInstallment += parentLoanVal.perMonthInstallment;
            }
            if(i < childLoanVal.duration){
                minimumMonthlyInstallment += childLoanVal.perMonthInstallment;
            }
            minimumInstallment += minimumMonthlyInstallment;
            if(frequencyMod == 0){
                IBTRepaymentScheduleDetails repaymentScheduleDetails = new IBTRepaymentScheduleDetails();
                repaymentScheduleDetails.installmentNumber = currentInstallment;
                repaymentScheduleDetails.minimumInstallmentAmount = minimumInstallment;
                // This is added as a part of MT-13317 - To Skip the first installment consideration at Pre-do stage
                if(firstInstallmentValidationCheck(ibtRequestWrapper.applicationStage, currentInstallment, skipFirstInstalmentValidation, skipFirstInstalmentStages)){
                    repaymentScheduleDetails.isValidIntstallment = true;
                } else{
                    repaymentScheduleDetails.isValidIntstallment = ibtRequestWrapper.repaymentScheduleMap.get(currentInstallment) < minimumInstallment ? false : true;
                }
                repaymentScheduleDetails.remark = repaymentScheduleDetails.isValidIntstallment ? 'Minimum Installment is Less than current installment' : 'Minimum installment is more than current installment';
                minimumInstallment = 0;
                responseWrapper.ibtRepaymentScheduleDetails.add(repaymentScheduleDetails);
                currentInstallment++;
            }

        }
        return responseWrapper;
    }

    /** @description To validate the received details for the Loan 
     * @param loanDetails
     * @return ValidatedLoanDetailsWrapper
     */
    public static ValidatedLoanDetailsWrapper validateLoanDetails(LoanDetailsWrapper loanDetails){
        ValidatedLoanDetailsWrapper valloanDetails = new ValidatedLoanDetailsWrapper();
        if(loanDetails != null && loanDetails?.loanFrequency != null && loanDetails.loanFrequency != '' && loanDetails.pendingLoanIntallments > 0){
            loanDetails.loanFrequencyInteger = (Integer)repaymentFrequencyInMonth.get(loanDetails.loanFrequency);
            valloanDetails.eligibleForConsideration = true;
            ConvertedToMonthWrapper conMonthWrapper = convertSOHInMonths(loanDetails);
            valloanDetails.duration = conMonthWrapper.installmentInMonth;
            valloanDetails.perMonthInstallment = conMonthWrapper.perMonthInstallment;
        } else{
            valloanDetails.eligibleForConsideration = false;
        }
        return valloanDetails;
    }

    /** @description To compute the minimum installment for IBT 
     * @param loanDetails
     * @return ConvertedToMonthWrapper
     */
    public static ConvertedToMonthWrapper convertSOHInMonths(LoanDetailsWrapper loanDetails){
        ConvertedToMonthWrapper conMonthWrapper = new ConvertedToMonthWrapper();
        if(loanDetails?.loanSOH != null && loanDetails?.loanSOH > 0 && 
        loanDetails?.loanFrequencyInteger != null && loanDetails?.loanFrequencyInteger > 0){
            conMonthWrapper.installmentInMonth = Integer.valueOf(loanDetails?.loanFrequencyInteger * loanDetails.pendingLoanIntallments);
            conMonthWrapper.perMonthInstallment = Math.ceil(loanDetails?.loanSOH / conMonthWrapper.installmentInMonth);
        }
        return conMonthWrapper;
    }

    /** @description To method returns if the first installment needs to be skipped or not
     * @param stage
     * @param intallmentNumber
     * @param skipValidation
     * @param applicableStages
     * @return Boolean
     */
    public static Boolean firstInstallmentValidationCheck(String stage, Integer intallmentNumber, String skipValidation, String applicableStages){
        if(skipValidation == null || skipValidation.toLowerCase() == 'true' && intallmentNumber == 1){
            List<String> applicableStageList;
            if(applicableStages != null && String.isNotBlank(applicableStages)){
                applicableStageList = applicableStages.split(';');
            } else{
                applicableStageList = new List<String>{GlobalConstants.STAGE_POST_SANCTION, GlobalConstants.STAGE_PRE_DO};
            }
            if(applicableStageList.contains(stage) ){
                return true;
            } else{
                return false;
            }
        } else{
            return false;
        }
    }

    /**
    * @description wrapper for Holding Requested Loan Wrapper
    */
    public class IBTRequestWrapper {
        public Map<Integer, Decimal> repaymentScheduleMap;
        public LoanDetailsWrapper parentloanDetails; 
        public LoanDetailsWrapper childloanDetails; 
        public LoanDetailsWrapper ibtloanDetails;
        public String applicationStage;
    } 

    /**
    * @description wrapper for holding Received Loan Details
    */
    public class LoanDetailsWrapper{
        public String loanFrequency;
        public Integer loanFrequencyInteger;
        public Decimal loanSOH;
        public Decimal pendingLoanIntallments;
    } 

    /**
    * @description wrapper for Amount as per monlthly converstion
    */
    public class ConvertedToMonthWrapper{
        public Decimal perMonthInstallment;
        public Integer installmentInMonth;
    }

    /**
    * @description wrapper for holding Validated information for Loan Details Provided
    */
    public class ValidatedLoanDetailsWrapper{
        public Integer duration;
        public decimal perMonthInstallment;
        public Boolean eligibleForConsideration;
    }

    /**
    * @description wrapper for holding Overall IBT Minimum Intallment Response
    */
    public class IBTResponseWrapper {
        public Boolean success;
        public String message;
        public List<IBTRepaymentScheduleDetails> ibtRepaymentScheduleDetails;
    }

    /**
    * @description wrapper for holding IBT Repayment Schedule Details Response
    */
    public class IBTRepaymentScheduleDetails{
        public Integer installmentNumber;
        public Decimal minimumInstallmentAmount;
        public String remark;
        public Boolean isValidIntstallment;
    }
}