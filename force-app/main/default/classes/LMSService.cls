/**
 * @description       : This class is used as service class for all the LMS handlers, 
 * 						where we are maintaining all the reusable methods required for LMS API's
 * @author            : Krishna Chandra Talluri
 * @group             : 
 * @last modified on  : 11-16-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Pratik Patil         17/09/2026         MT-17434         Update downpayment on request
** Pratik Patil         05/10/2026         MT-18973         Parivatan Changes

 **/

 public without sharing class LMSService {
	Id loanApplicationId; // Stores the loan application Id
    Double marginAmount;//Stores the margin amount value
    Loan_Asset__c loanAsset;//Stores the loan asset value
    String productCode;//Stores the product code
    Opportunity opp; // Stores the Opportunity instance
    public String productTypeCode;//Store the ProductType Code
    Repayment_Detail__c rd; // Stores the Repayment Detail Instance 
    Boolean isFinalUpdate =false; // Used to identify the instance of Service class
    LMS_Mappings__mdt productCodeConfigRec; //Used to store the metadata record that contains product code, loan purpose etc.
    List<Parent_Child_Contract_Detail__c> parentChildContractsList;// Used to store the list of parent/child contracts realted to loan application.
    public Boolean isInternalBTApplicationFlow = false;
    // Added as part of MT-14462 story
    List<Add_On_Product__c> bodyFundingHoldAddOns;
    //This is added for Capturing Related Loan Application Id as an Input
    List<Related_Loan_Application__c> relatedLoanApplicationList;
    Id relatedLoanApplicationId;
    private static Boolean skipValidationCharges = false;
    public Boolean isPersonalLoanApplication = false;
    private static Boolean skipMASMLSCharges = false; //MT-19360
    @TestVisible private static Set<Integer> cpcDeferredChargeIds; // MT-19360 Charge Ids held back until CPC Post Sanction is Completed

    /**
     * @description Constructor of class , taking loan application Id and instnce of Update as inputs
     * @author Krishna Chandra Talluri | 24-03-2025
     * @param loanApplication
     * @param isFinal
     **/
    public LMSService(Id loanApplication, Boolean isFinal){
		this.loanApplicationId =loanApplication;
        this.isFinalUpdate =isFinal;
        this.isInternalBTApplicationFlow = getOpportunityInfo().Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE && getOpportunityInfo().Parent_Contract_Total_Closure_Value__c > 0;
        this.isPersonalLoanApplication = getOpportunityInfo().Sector__c == GlobalConstants.BPL_SECTOR ? True : False;
    }
    /**
     * @description Constructor of class , taking loan application Id as input
     * @author Krishna Chandra Talluri | 08-10-2024
     * @param loanApplication  
     **/
    public LMSService(Id loanApplication){
		this.loanApplicationId =loanApplication;
        this.isInternalBTApplicationFlow = getOpportunityInfo().Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE && getOpportunityInfo().Parent_Contract_Total_Closure_Value__c > 0;
        this.isPersonalLoanApplication = getOpportunityInfo().Sector__c == GlobalConstants.BPL_SECTOR ? True : False;
    }

    /**
     * @description Constructor of class , taking loan application Id and Related Loan Application List as input
     * @author Deepesh Bansal | 08-10-2024
     * @param loanApplication  
     * @param relatedLoanApplicationList 
     **/
    public LMSService(Id loanApplication, List<Related_Loan_Application__c> relatedLoanApplicationList){
		this.loanApplicationId =loanApplication;
        this.relatedLoanApplicationList = relatedLoanApplicationList;
        this.isInternalBTApplicationFlow = getOpportunityInfo().Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE && getOpportunityInfo().Parent_Contract_Total_Closure_Value__c > 0;
        this.isPersonalLoanApplication = getOpportunityInfo().Sector__c == GlobalConstants.BPL_SECTOR ? True : False;
    }

    /**
     * @description Constructor of class , taking loan application Id and Related Loan Application List as input
     * @author Deepesh Bansal | 08-10-2024
     * @param loanApplication  
     * @param relatedLoanApplicationList 
     **/
    public LMSService(Id loanApplication, Boolean isFinal, List<Related_Loan_Application__c> relatedLoanApplicationList){
		this.loanApplicationId =loanApplication;
        this.isFinalUpdate = isFinal;
        this.relatedLoanApplicationList = relatedLoanApplicationList;
        this.isInternalBTApplicationFlow = getOpportunityInfo().Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE && getOpportunityInfo().Parent_Contract_Total_Closure_Value__c > 0;
        this.isPersonalLoanApplication = getOpportunityInfo().Sector__c == GlobalConstants.BPL_SECTOR ? True : False;
    }

    /**
     * @description Constructor of class , taking loan application Id and Related Loan Application List as input
     * @author Deepesh Bansal | 08-10-2024
     * @param loanApplication  
     * @param relatedLoanApplicationList 
     **/
    public LMSService(Id loanApplication, Id relatedLoanApplicationId){
		this.loanApplicationId =loanApplication;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
        this.isInternalBTApplicationFlow = getOpportunityInfo().Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE && getOpportunityInfo().Parent_Contract_Total_Closure_Value__c > 0;
        this.isPersonalLoanApplication = getOpportunityInfo().Sector__c == GlobalConstants.BPL_SECTOR ? True : False;
    }


    /**
    * @description Call this before a validation-only Partial Update (e.g. CPC1 minimum EMI check).
    *              It skips MAS/MLS charges and any charge whose Loan Charge Master has Skip_For_Validation__c checked,
    *              so they are not synced to FinnOne at CPC1. They will be included at Doc Generation stage.
    * @author Abdul Hussain | 07-07-2026
    **/
    public static void deferValidationCharges(){
        skipValidationCharges = true;
    }

    /**
     * @description This method returns the GradeSlabParam list which is used in Partial update and Update API's
     * @author Krishna Chandra Talluri | 08-10-2024
     * @return List<LMSUpdateWrapper.GradeSlabParam>
     **/
    public List<LMSUpdateWrapper.GradeSlabParam> getGradeSlabParam(){
        List<LMSUpdateWrapper.GradeSlabParam> slabParamList =new List<LMSUpdateWrapper.GradeSlabParam>();
        list<repayment_detail__c> repaymentDetailRec = [SELECT Id, Loan_Application__c, Installment_Type__c, Graded_Based_On__c,
                                                        (Select Id, From__c,To__c, Amount__c, Percentage__c From Instalment_Payment_Structures__r Where Is_Active__c =True order by From__c asc)
                                                        from Repayment_Detail__c where Loan_Application__c =:loanApplicationId WITH SYSTEM_MODE];
        if(repaymentDetailRec.size()>0){
            for(Instalment_Payment_Structure__c paymentStructure :repaymentDetailRec[0].Instalment_Payment_Structures__r){
                LMSUpdateWrapper.GradeSlabParam slab =new LMSUpdateWrapper.GradeSlabParam();
                slab.fromInstallmentNO =string.valueof(paymentStructure.From__c);
               	slab.toInstallmentNO =string.valueof(paymentStructure.To__c);
                if(repaymentDetailRec[0].Graded_Based_On__c == GlobalConstants.INSTALLMENT_AMOUNT_BASED){
                     slab.rateRecoveryInstallmentAmount= paymentStructure.Amount__c.setScale(2,RoundingMode.HALF_UP);
                }
                 else if(repaymentDetailRec[0].Graded_Based_On__c == GlobalConstants.INSTALLMENT_PERCENTAGE_BASED || 
                         repaymentDetailRec[0].Graded_Based_On__c == GlobalConstants.PRINCIPAL_PERCENTAGE_BASED){
                     slab.rateRecoveryInstallmentAmount= paymentStructure.Percentage__c.setScale(2,RoundingMode.HALF_UP);
                }
                slabParamList.add(slab);
            }
        }
        return slabParamList;
    }
    /**
     * @description This method returns the Map of CustomerNumber and CIF Number
     * @author Krishna Chandra Talluri | 23-10-2024
     * @return Map<String,String>
     * @param customerNumberString
     * @param cifNumberString
     **/
    public Map<String, String> getCifNumberMap(String customerNumberString, String cifNumberString){
        Map<String, String> cifNumberMap =new Map<String, String>();
        List<String> customerNumberListSorted =new List<String>();
        List<String> cifNumberListSorted =new List<String>();
        customerNumberString =customerNumberString.deleteWhitespace();
        cifNumberString =cifNumberString.deleteWhitespace();
        customerNumberListSorted =sortByNumericValue(customerNumberString.split(','));
        cifNumberListSorted =sortByNumericValue(cifNumberString.split(','));
         for(Integer i =0; i<cifNumberListSorted.size(); i++){
                cifNumberMap.put(customerNumberListSorted[i],cifNumberListSorted[i]);
            }
        return cifNumberMap;
    }
    /**
     * @description This method returns the soreted list of a alphanumeric string
     * @author Abdul Hussain Shaik | 25-10-2024
     * @return List<String>
     * @param inputList 
     **/
    public static List<String> sortByNumericValue(List<String> inputList) {
        Map<Integer,String> intgStringMap = new Map<Integer,String>();
        List<Integer> intgList = new List<Integer>();
        for(String input : inputList){
            Integer intg  = extractNumericValue(input);
            intgStringMap.put(intg,input);
            intgList.add(intg);
        }
        intgList.sort();
        inputList = new List<String>();
		 for(Integer intg : intgList){
           inputList.add(intgStringMap.get(intg));
            
        }
        return inputList;
    }
     /**
     * @description This method returns the numeric part of a string
     * @author Abdul Hussain Shaik | 25-10-2024
     * @return Integer
     * @param inputList 
     **/
    private static Integer extractNumericValue(String str) {
        // Use a regex to find numeric part
        Pattern pattern = Pattern.compile('\\d+');
        Matcher matcher = pattern.matcher(str);
        if (matcher.find()) {
            return Integer.valueOf(matcher.group());
        }
        return 0; // Return 0 if no numeric part is found
    }
      /**
     * @description This method returns the IHM Receipt Records related to a Loan Application
     * @author Krishna Chandra Talluri | 15-11-2024
     * @return List<IHM_Receipt__c> 
     **/
     public List<IHM_Receipt__c> getIHMReceiptRecords(){
        // Related_Loan_Application__c this field attribute will act as a determining factor for fetching the 
        // IHM Receipt as if field is empty then it will fetch the record which are not linked with related loan application 
        // and if relatedloanapplicationid is filled with some value it will pull the corrosponding records.  
        Return [SELECT Id,Loan__c,Loan__r.Loan_Account_Number__c,  
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c, 
                                 IFSC_code__c, Value_date__c, Receipt_Number__c , Receipt_Date__c, 
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c,Payment_Mode__c, Related_Loan_Application__r.Loan_Account_Number__c FROM IHM_Receipt__c 
                                 WHERE Loan__c =:loanApplicationId AND Related_Loan_Application__c =: relatedLoanApplicationId and Receipt_Id__c = null and Type__c =:GlobalConstants.CREDIT WITH SYSTEM_MODE];
    }
      /**
     * @description This method returns the numeric part of a string
     * @author Krishna Chandra Talluri | 15-11-2024
     * @param paymentdetails
     * @param disbursementbankingDetailRec
     * @return LMSDisbursalWrapper.PaymentDetails 
     **/
    public LMSDisbursalWrapper.PaymentDetails getDisbursalPaymentDetails(LMSDisbursalWrapper.PaymentDetails paymentdetails,Disbursement_Banking_Detail__c disbursementbankingDetailRec){
            paymentdetails.ifscCode = disbursementbankingDetailRec.IFSC_CODE__c;
        	List<Bank_Branch_Master__c> bankMasterList = New List<Bank_Branch_Master__c>();
        	bankMasterList = getBankMaster(disbursementbankingDetailRec.IFSC_CODE__c);
            if(bankMasterList !=null &&  !bankMasterList.isEmpty()){
                paymentdetails.branchCode = bankMasterList[0].Branch_Code__c;
            	paymentdetails.bankCode = bankMasterList[0].Bank_Group__c;
            }
            else{
                throw new GenericException('No Bank Master record found for IFSC code',true);
            }
            paymentdetails.accountNumber =  disbursementbankingDetailRec.Account_No__c;
            paymentdetails.beneficiaryName =  disbursementbankingDetailRec.Account_Holder_Name__c;
            paymentdetails.beneficiaryAccountType =disbursementbankingDetailRec.Account_Type__c;
            return paymentDetails;
    }

      /**
     * @description This method returns the Boolean Signifying if we need to hold the payment or not
     * @author Deepesh Bansal | 18-11-2024
     * @return Boolean
     * @param loanApplication
     **/
    public Boolean getDisbursementHoldStatus(Opportunity loanApplication){
        List<String> applicableContractTypes = new List<String>{GlobalConstants.LOAN_CONTRACT_TYPE_SALE_PURCHASE,
                                                                GlobalConstants.LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE,
                                                                GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE};
        Valuation_Insurance__c valuationInsuranceRecord = getValuationInsuranceRecord(loanApplication.Id);
        Boolean resultBoolean = false;
        if(applicableContractTypes.contains(loanApplication.Contract_Type__c) && valuationInsuranceRecord != null){
            // Commented as part of MT-11698
            /*if(valuationInsuranceRecord.Insuarance_Available__c == GlobalConstants.YES && valuationInsuranceRecord.Policy_Expiring_Renewal_Option__c == GlobalConstants.POLICY_WITH_MIBL_INSURANCE){
                resultBoolean = true;
            } else */
            
            if(valuationInsuranceRecord != null && valuationInsuranceRecord.Insuarance_Available__c == GlobalConstants.NO && loanApplication.Sector__c == GlobalConstants.VERTICAL_BFE){
                resultBoolean = true;
            }
        }
        return resultBoolean;
    }

    /**
     * @description Determines if BCV body funding add-on disbursal applies.
     * @return Boolean
     **/
    public Boolean hasBodyFundingDisbursal() {
        return isBodyFundingAddOnDisbursalRequired();
    }

    /**
     * @description Returns BCV body funding add-ons with hold flag enabled.
     * @return List<Add_On_Product__c>
     **/
    public List<Add_On_Product__c> getBodyFundingHoldAddOnProducts() {
        if (bodyFundingHoldAddOns == null) {
            bodyFundingHoldAddOns = [SELECT Id, Add_On_Funding_Amount__c, Hold_Disbursement__c, Hold_Disbursement_Amount__c,
                                        Disbursement_To__c, Disbursement_Type__c, Applicant__c, Applicant__r.Applicant_Full_Name__c,
                                        Applicant__r.LMS_Customer_Number__c, Body_Vendor__c, Body_Vendor__r.Dealer_Code__c, Vendor_Same_as_Dealer__c,
                                        TA_Ref_No__c,Body_Vendor__r.Name
                                        FROM Add_On_Product__c
                                        WHERE Loan__c = :loanApplicationId
                                        AND Is_Active__c = true
                                        AND Product__c = :GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING
                                        AND Add_On_Funding_Amount__c > 0
                                        AND (Body_Vendor__c != null OR Vendor_Same_as_Dealer__c =:GlobalConstants.YES)
                                        WITH SYSTEM_MODE];
        }
        return bodyFundingHoldAddOns;
    }

    /**
     * @description Determines if BCV body funding add-on disbursal applies.
     * @return Boolean
     **/
    private Boolean isBodyFundingAddOnDisbursalRequired() {
        List<String> bodyFundingDisbursalVerticals = getMetadataValue('BodyFunding_Disbursal_Verticals')?.split(',');
        return bodyFundingDisbursalVerticals.contains(getOpportunityInfo()?.Sector__c) &&
               getOpportunityInfo()?.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW &&
               !getBodyFundingHoldAddOnProducts().isEmpty();
    }

    /**
     * @description This method returns Valuation Insurance
     * @author Deepesh Bansal | 18-11-2024
     * @return Valuation_Insurance__c
     * @param loanApplicationId
     **/
    public Valuation_Insurance__c getValuationInsuranceRecord(String loanApplicationId){
        List<Valuation_Insurance__c> valInsList = [SELECT Insuarance_Available__c, Policy_Expiring_Renewal_Option__c,
                                                   Insurance_Company__r.Insurance_Company_Name__c, Insurance_Company__r.Insurance_Company_Code__c,
                                                   Insurance_Policy_Number__c, Policy_Start_date__c, Policy_End_date__c, MMFSL_endorsement_in_Insurance__c,
                                                   Insurance_declared_value__c, Premium__c, Insurance_Company__r.Insurance_Company_HO_Code__c,
                                                   Renewal_Insurance_Company__r.Insurance_Company_Name__c, Renewal_Insurance_Company__r.Insurance_Company_Code__c
                                                   FROM Valuation_Insurance__c WHERE Loan_Asset__r.Loan__c =: loanApplicationId AND Is_Active__c = true WITH SYSTEM_MODE LIMIT 1];
        if(valInsList.size() > 0){
            return valInsList[0];
        } else{
            return null;
        }
    }

    /**
     * @description This method to validate and update the fields related to reoayment schedule
     * @author Abdul Hussain | 21-11-2024
     **/
    public Repayment_Detail__c validateAndUpdateRepaymentScheduleFields(Boolean isUpdate){

        Map<String,Integer> frequencyMonthMap = GlobalConstants.FREQUNCY_MONTH_MAP;
        Repayment_Detail__c repaymentDetail =  getRepaymentDetailInfo();
        if(repaymentDetail!=null){
            
            // Decimal differnceInMonths = getDifferenceInMonthsWithDays(System.today(),repaymentDetail.First_Installment_Month__c);
            Integer frequencyThreshold = frequencyMonthMap.containskey(repaymentDetail.Repayment_Frequency__c) ? 
                                         frequencyMonthMap.get(repaymentDetail.Repayment_Frequency__c) : null;

            // Extract the current year, month, and the day of the month
            //Commented as a part of MT-10773
            /*Date currentDate = Date.today();
            Integer year = currentDate.year();
            Integer month = currentDate.month();
            Integer day = (Integer)rd.Due_Day__c;*/

            // Create a new Date instance using the current year, month, and the due day from the repayment detail
            // Commented as a part of MT-10773
            //Date computedFirstInstallmentDate = Date.newInstance(year, month, day);

            /* Add the frequency threshold (number of months) to the computed first installment date
            This effectively shifts the computed first installment date by the number of months specified in the repayment frequency */
            Date moratoriumReferenceDate = getOpportunityInfo()?.DO_Issuance_Date__c != null ? getOpportunityInfo().DO_Issuance_Date__c : Date.today();
            Date computedFirstInstallmentDate = moratoriumReferenceDate.addMonths(frequencyThreshold);
            
            
            // Reset the repayment detail fields    
            repaymentDetail.Broken_Period_Adjustment__c = GlobalConstants.NO;
            repaymentDetail.Moratorium_Days__c = null;
            repaymentDetail.Moratorium_Handling__c = null;
            repaymentDetail.Moratorium__c = GlobalConstants.NO;
            repaymentDetail.Interest_Charge_Type__c = null;

             // updated logic as part of MT-9643 story
            if(repaymentDetail.First_Installment_Month__c > computedFirstInstallmentDate){
                
                repaymentDetail.Broken_Period_Adjustment__c = GlobalConstants.NO;
                repaymentDetail.Interest_Charge_Type__c = GlobalConstants.INTRST_ADJUST_IN_SCHEDULE;

                // Moratorium is applicable only if the first installment month is greater than the computed first installment date
                repaymentDetail.Moratorium__c = GlobalConstants.YES;
                Date previousDueDate = repaymentDetail.First_Installment_Month__c.addMonths(-frequencyThreshold);
                repaymentDetail.Moratorium_Days__c = moratoriumReferenceDate.daysBetween(previousDueDate);
                repaymentDetail.Moratorium_Handling__c = GlobalConstants.INCLUSIVE;
            }
            if(isUpdate){
                update as system repaymentDetail;
            }
        }
        return repaymentDetail;
    }
    
    /**
     * @description This method to calculate the date difference in months including days
     * @author Abdul Hussain | 21-11-2024
     **/
    /*public Decimal getDifferenceInMonthsWithDays(Date startDate,Date endDate){

        Integer monthDiff = startDate.monthsBetween(endDate);
        Integer daysEnd = Date.daysInMonth(startDate.year(), endDate.month());
        Decimal day_s = startDate.day();
        Decimal day_e = endDate.day();
        Decimal factor = 0;
        if(day_s != day_e){
            factor = (day_e - day_s)/daysEnd;
        }
        Decimal result = (monthDiff+factor)?.setScale(2);
        return result;
    }*/
     /**
     * @description This method is uesd to get the Product code based on contract type and sector
     * @author Krishna Chandra Talluri | 28-11-2024
     * @param contractType
     * @param sector
     * @return String
     **/
    public String getProductCode(String contractType, String sector) {
		String productCode;
            String opprtContractType = contractType;
            List<LMS_Mappings__mdt> lmsMappingMetadataRecords = [SELECT Contract_Type__c,Value__c FROM LMS_Mappings__mdt 
                                                                 WHERE Module__c =: sector
                                                                 AND LMS_Field__c =: GlobalConstants.PRODUCT_CODE_FIELD_NAME 
                                                                 WITH SYSTEM_MODE ];
            for(LMS_Mappings__mdt lmsmapping : lmsMappingMetadataRecords){
                    List<String> contractTypes = lmsmapping.Contract_Type__c.split(',');
                    for(String contract : contractTypes){
                            if(opprtContractType == contract){
                                productCode = lmsmapping.Value__c;
                                break;
                            }
                    }   
                    if(productCode !=null){
                        break;
                    }
            }
        return productCode;
    }
     /**
     * @description This method is uesd to sort the payeeDetails based on paymentAmount
     * @author Krishna Chandra Talluri | 02-01-2025
     * @param payeeList
     * @return list<LMSDisbursalWrapper.PayeeDetails>
     **/
    public list<LMSDisbursalWrapper.PayeeDetails> sortPayeeDetails(list<LMSDisbursalWrapper.PayeeDetails> payeeList){
        list<LMSDisbursalWrapper.PayeeDetails> sortedPayeeDetails =new list<LMSDisbursalWrapper.PayeeDetails>();
        map<Decimal, list<LMSDisbursalWrapper.PayeeDetails>>payeeDetailsMap =new map<Decimal, List<LMSDisbursalWrapper.PayeeDetails>>();
        for(LMSDisbursalWrapper.PayeeDetails  payee: payeeList){
            Decimal paymentAmountDecimal = Decimal.valueOf(payee.paymentAmount);
            list<LMSDisbursalWrapper.PayeeDetails> payeeDetailsList =new List<LMSDisbursalWrapper.PayeeDetails>();
            if(payeeDetailsMap.containskey(paymentAmountDecimal)){
                payeeDetailsMap.get(paymentAmountDecimal).add(payee);
            }
            else{
                payeeDetailsList.add(payee);
                payeeDetailsMap.put(paymentAmountDecimal,payeeDetailsList);
            }
        }
        system.debug(payeeDetailsMap.keyset());
        list<Decimal>sortedKeys =new List<Decimal>(payeeDetailsMap.keyset());
        sortedKeys.sort();
        list<Decimal>reverseSortedList =new List<Decimal>();
        for (Integer i = sortedKeys.size() - 1; i >= 0; i--) {
            reverseSortedList.add(sortedKeys[i]);
        }
        for(decimal amount : reverseSortedList){
			sortedPayeeDetails.addall(payeeDetailsMap.get(amount));  
        }
        return sortedPayeeDetails;
    }
    /**
     * @description This method is used to return ApplicationCharges JSON.
     * @author Rohit Goel | 06-08-2023 
     * @return List<LMSWrapper.ApplicationCharges> 
     **/
    public List < LMSUpdateWrapper.ApplicationCharges > getApplicationCharges(String sector) {
        //Id loanId = loanApplicationId;
        Id relatedLoanApplicationId;
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            relatedLoanApplicationId = relatedLoanApplicationList[0].Id;
        }
        // Related_Loan_Application__c this field attribute will act as a determining factor for fetching the 
        // IHM Receipt as if field is empty then it will fetch the record which are not linked with related loan application 
        // and if relatedloanapplicationid is filled with some value it will pull the corrosponding records. 
        List<Loan_Charge_Payment__c> chargePayment = [SELECT Id,IHM_Receipt__r.Loan__c,Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c from Loan_Charge_Payment__c 
                                                      where Loan_Charge__r.Charge_Amount__c > 0 and IHM_Receipt__r.Loan__c =: loanApplicationId AND IHM_Receipt__r.Related_Loan_Application__c =: relatedLoanApplicationId  
                                                        and Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c =:getMetadataValue('Margin_Amount_Charge_ID') 
                                                        and IHM_Receipt__r.Type__c =:GlobalConstants.CREDIT WITH SYSTEM_MODE];
        List < LMSUpdateWrapper.ApplicationCharges > chargeList = new List < LMSUpdateWrapper.ApplicationCharges > ();
        for (Loan_Charge__c lc: [SELECT Id, Name, Charge_Amount__c, Loan_Charge_Master__r.Charge_Id__c, Loan_Charge_Master__r.Module_Type__c, Loan_Charge_Master__r.Skip_For_Validation__c from Loan_Charge__c where Loan__c =: loanApplicationId AND Related_Loan_Application__c =: relatedLoanApplicationId and Is_Active__c = true AND Charge_Amount__c > 0 WITH SYSTEM_MODE]) {
             
            if (skipValidationCharges && (lc.Name.startsWith(GlobalConstants.MAS) || lc.Name.startsWith(GlobalConstants.MLS) || lc.Loan_Charge_Master__r.Skip_For_Validation__c == true)) {
                continue;
            }
           
            LMSUpdateWrapper.ApplicationCharges charges = new LMSUpdateWrapper.ApplicationCharges();
            // We are checking if loan charge contains margin amount then storing that charge amount. We are not using Margin Money field on Loan Application as it may contain wrong value.
            if(lc.Loan_Charge_Master__r.Charge_Id__c == getMetadataValue('Margin_Amount_Charge_ID')){
                if(chargePayment.size() >0){
                    this.marginAmount = lc.Charge_Amount__c;
                    chargeList.add(generateCharge(lc.Charge_Amount__c, Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c)));
                    // Added as part of MT-11693 story
                    Integer payableChargeId;
                    payableChargeId = getOpportunityInfo().Disbursement_To__c == GlobalConstants.OEM ? Integer.valueOf(getMetadataValue('OEM_Payable_Margin_Amount_Charge_ID')) : Integer.valueOf(getMetadataValue('Payable_Margin_Amount_Charge_ID'));
                    chargeList.add(generateCharge(lc.Charge_Amount__c, payableChargeId));
                }
            }
             else {
                chargeList.add(generateCharge(lc.Charge_Amount__c, Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c)));
            }
        }
        // UDBTEY-9271 Adding add on insurance products as deductibel charges.
        if(!skipValidationCharges){
            for(Add_On_Product__c addOn : [SELECT Id,Name,Premium__c,Charge_Id__c from Add_On_Product__c where name In('Mahindra Loan Suraksha','Mahindra Arogya Suraksha') and Add_to_Loan__c  = 'Yes' and Is_Active__c= TRUE AND Loan__c=:loanApplicationId  WITH SYSTEM_MODE]){
            // UDBTEY - 9755 : We have added the change for different charge Id to be used for different verticals for MAS
                if(addOn.Charge_Id__c != null){
                    chargeList.add(generateCharge(addOn.Premium__c, Integer.valueOf(addOn.Charge_Id__c)));                
                }
                else{
                    String value = getMetadataValue(sector+'_'+addOn.Name);
                    if(value !=null){
                        chargeList.add(generateCharge(addOn.Premium__c, Integer.valueOf(value)));
                    }
                }
            }
        }
        // return chargeList;
        // MT-19360 Hold back configured charges until CPC Post Sanction is Completed
        return removeCPCDeferredCharges(chargeList);
    }
    // MT-19360-Starts
    /**
     * @description Removes charges configured in LMS_CPC_Deferred_Charge_Ids until CPC Post Sanction Task is Completed.
     *              Final Update is never filtered, so charges always reach LMS before disbursal.
     * @param chargeList
     * @return List<LMSUpdateWrapper.ApplicationCharges>
     **/
    private List<LMSUpdateWrapper.ApplicationCharges> removeCPCDeferredCharges(List<LMSUpdateWrapper.ApplicationCharges> chargeList) {
        if (isFinalUpdate || chargeList.isEmpty() || getCPCDeferredChargeIds().isEmpty()
                || getOpportunityInfo()?.CPC_Post_Sanction_Task_Status__c == GlobalConstants.COMPLETED) {
            return chargeList;
        }
        List<LMSUpdateWrapper.ApplicationCharges> filteredChargeList = new List<LMSUpdateWrapper.ApplicationCharges>();
        for (LMSUpdateWrapper.ApplicationCharges charge : chargeList) {
            if (!getCPCDeferredChargeIds().contains(charge.chargeId)) {
                filteredChargeList.add(charge);
            }
        }
        return filteredChargeList;
    }

    /**
     * @description Returns the configured Charge Ids from App_Constants__mdt (getInstance, no SOQL), cached per transaction.
     * @return Set<Integer>
     **/
    private static Set<Integer> getCPCDeferredChargeIds() {
        if (cpcDeferredChargeIds == null) {
            cpcDeferredChargeIds = new Set<Integer>();
            App_Constants__mdt config = App_Constants__mdt.getInstance('LMS_CPC_Deferred_Charge_Ids');
            if (config != null && String.isNotBlank(config.Value__c)) {
                for (String chargeId : config.Value__c.split(',')) {
                    if (chargeId.trim().isNumeric()) {
                        cpcDeferredChargeIds.add(Integer.valueOf(chargeId.trim()));
                    }
                }
            }
        }
        return cpcDeferredChargeIds;
    }
    // MT-19360-Ends

    /**
     * @description This method is used to return Margin Charge
     * @author Rohit Goel | 06-08-2023 
     * @return List<LMSWrapper.ApplicationCharges> 
     **/
    public LMSUpdateWrapper.ApplicationCharges generateCharge(Decimal amount, Integer chargeId) {
            LMSUpdateWrapper.ApplicationCharges charges = new LMSUpdateWrapper.ApplicationCharges();
            charges.chargeId = chargeId ; // Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c); // Q
            charges.isAmountBased = Boolean.valueOf(getMetadataValue('True_Flag')); // Defaulted
            LMSUpdateWrapper.effectiveChargeAmount chargeAmount = new LMSUpdateWrapper.effectiveChargeAmount();
            chargeAmount.baseValue = amount; // Q
            chargeAmount.baseCurrencyCode = getMetadataValue('Currency_Code');
            chargeAmount.currencyCode = getMetadataValue('Currency_Code');
            chargeAmount.value = amount;
            charges.effectiveChargeAmount = chargeAmount;
            charges.chargeAdjustmentType = getMetadataValue('chargeAdjustmentType');
        return charges;
    }
    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Rohit Goel | 06-08-2023 
     * @param instanceName 
     * @return String 
     **/
    private String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
    /**
     * @description This method is used to return CollateralDetails JSON. We are sending only 1 item in the list
     * @author Krishna Chandra Talluri | 20-01-2025 
     * @return List<LMSUpdateWrapper.CollateralDetails> 
     **/
    public List < LMSUpdateWrapper.CollateralDetails > getCollateralDetails() {
        List < LMSUpdateWrapper.CollateralDetails > listCollateral = new List < LMSUpdateWrapper.CollateralDetails > (); // Because list is requried
        LMSUpdateWrapper.CollateralDetails cd = new LMSUpdateWrapper.CollateralDetails();
        cd.updateAssetDetail = getAssetDetail();
        cd.collateralType = getMetadataValue('Collateral_Type'); // defaulted
        cd.collateralRole = Integer.valueOf(getMetadataValue('Collateral_Role')); // defaulted
        productCode = productCode!=null ? productCode : getProductCode().Value__c; 
        cd.collateralSubType = getMetadataValue('Collateral_Sub_Type'); //Added as a part of MT-4667.
        cd.assetType = getMetadataValue('Asset_Type'); // defaulted
        // This is added as a part of MT-14284 for passing the details based on Related Loan Application.
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            cd.collateralNumber = relatedLoanApplicationList[0]?.LMS_Collateral_Number__c; // this is to be taken from related loan applicaton
        } else{
            cd.collateralNumber = loanAsset?.LMS_Collateral_Number__c; //getOpportunityInfo().LMS_Collateral_Number__c;
        } 
        // cd.accessoryDetails = getAccessoryDetails();
        listCollateral.add(cd);
        return listCollateral;
    }
    /**
     * @description This method is used to return CollateralDetails JSON. There will be 1 asset only.
     * @author Rohit Goel | 06-08-2023 
     * @return LMSUpdateWrapper.AssetDetail 
     **/
    public LMSUpdateWrapper.AssetDetail getAssetDetail() {
        LMSUpdateWrapper.AssetDetail ad = new LMSUpdateWrapper.AssetDetail();
        //Loan_Asset__c loanAsset;
        loanAsset = getLoanAssetInfo();
        ad.financeMode = getMetadataValue('Finance_Mode'); 
        // Rohit Goel 30.06 Changed mapping below  
        ad.assetModelCategory = getMetadataValue('AssetModelCategoryCode'); // loanAsset?.Variant__r?.Asset_Category_Code__c ; // ?.Model__r?.Category__r?.Category_Code__c; // 1 // Q Asset_Category_Code__c
        ad.make = loanAsset?.Variant__r?.Manufacturer_Code__c; // '139'; //// Model__r?.Make_Manufacturer__r?.Business_Partner_Code__c); // 1 // Q  it will be Variant__r.Manufacturer_Code__c
        ad.model = getMetadataValue('isUnified') =='Yes' ? loanAsset?.Variant__r?.Model_Code__c : loanAsset?.Variant__r?.Asset_Type_Code__c; //'2410';  Model__r?.Model_Code__c; // 1 // Q Asset_Type_Code__c
        //ad.modelName = loanAsset?.Variant__r?.Asset_Type__c ; // TODO Hardcoded 'HYUNDAI CRETA' ;
        ad.assetVarient = getMetadataValue('isUnified') =='Yes' ? loanAsset?.Variant__r?.Variant_Code__c  : loanAsset.Variant__r.Asset_Master_Code__c;
        ad.boughtFrom = getMetadataValue('Bought_From'); // Defaulted   // 1
        Integer assetCostVal = loanAsset.Loan__r.Total_Asset_Cost__c != null ? Integer.valueOf(loanAsset.Loan__r.Total_Asset_Cost__c) : 0;//Added "Total_Asset_Cost__c" By Pratik Patil for MT-17434
        LMSUpdateWrapper.AssetCost cost = new LMSUpdateWrapper.AssetCost();
        cost.currencyCode = getMetadataValue('Currency_Code');
        cost.value = assetCostVal;
        ad.assetCost = cost;
        // downPaymentAmount = assetCost - sanctionedAmount (formula: downpayment + sanctioned amt = asset cost)
        Decimal sanctAmt = getOpportunityInfo()?.Sanctioned_Loan_Amount__c != null ? getOpportunityInfo().Sanctioned_Loan_Amount__c : 0;
        LMSUpdateWrapper.AssetCost downPayment = new LMSUpdateWrapper.AssetCost();
        downPayment.currencyCode = getMetadataValue('Currency_Code');
        downPayment.value = Math.max(0, assetCostVal - Integer.valueOf(sanctAmt));
        ad.downPaymentAmount = downPayment;
        LMSUpdateWrapper.DealerDetails dealer = new LMSUpdateWrapper.DealerDetails();
        String dealerCode = loanAsset?.Dealer_Broker_Name__r?.Dealer_Code__c; // UDBTEY 9271
        dealer.dealer = loanAsset.Dealer_Broker_Name__r.Dealer_Code__c; // '26525';//loanAsset.Dealer_Broker_Name__r.Dealer_Code__c; // 1 // Q // '7645' ; // 
        // Rohit Goel 30.06 Changed mapping below  
        dealer.showroomName = loanAsset?.Dealer_Location__r?.Location_Code__c != null ? String.valueOf(loanAsset.Dealer_Location__r.Location_Code__c) : null;
        ad.dealerDetails = dealer;
        ad.updateAccessoryDetails = getAccessoryDetails(dealerCode);
        if(isFinalUpdate){
            LMSUpdateWrapper.VehicleDetails vehicleDetails = new LMSUpdateWrapper.VehicleDetails();
            vehicleDetails.chassisNumber = loanAsset?.Chassis_No__c;
            vehicleDetails.engineNumber = loanAsset?.Engine_No__c != null ? loanAsset.Engine_No__c.deleteWhitespace() : null;
            vehicleDetails.registrationNumber = loanAsset?.Registration_No__c;
            vehicleDetails.yearOfManufacturer = loanAsset?.Manufacturing_Year__c;
            ad.vehicleDetails = vehicleDetails;
        }
        return ad;
    }
     /**
     * @description To get the Loan Asset Info
     * @author Abdul Hussain | 16-05-2024 
     * @return Loan_Asset__c 
     **/
    public Loan_Asset__c getLoanAssetInfo() {
        if (loanAsset == null) {
            try {
                List<Loan_Asset__c> loanAssetList = [SELECT Id,Variant__r.Asset_Master_Code__c,Dealer_Location__r.Location_Code__c,Variant__r.Asset_Type_Code__c,
                             Variant__r.Asset_Type__c , Variant__r.Asset_Category_Code__c, Variant__r.Manufacturer_Code__c,Loan__r.Total_Asset_Cost__c,//Added By Pratik Patil for MT-17434
                             Dealer_Location__r.Name, Dealer_Location__r.Dealer_Location_Code__c, Dealer_Broker_Name__r.Dealer_Code__c,
                             Dealer_Broker_Name__r.Name, Asset_Cost__c, Variant__r.Name, Variant__r.Model__r.Name, Loan__r.Contract_Type__c,
                             Variant__r.Model__r.Model_Code__c, Variant__r.Model__r.Make_Manufacturer__r.Dealer_Code__c,Variant__r.Asset_MIS__c,
                             Variant__r.Model__r.Make_Manufacturer__r.Name, Variant__r.Model__r.Category__r.Name,Variant__r.AST_COL_VERT__c,
                             Variant__r.Model__r.Category__r.Category_Code__c, Variant__r.Model__r.Make_Manufacturer__r.Business_Partner_Code__c,
                             Variant__r.Model_Code__c,Variant__r.Variant_Code__c, Registration_No__c, Chassis_No__c, Engine_No__c, Manufacturing_Year__c,
                             LMS_Collateral_Number__c, Asset_Usage__c,Vertical__c, Dealer_Broker_Name__r.IFSC_Code__c, Dealer_Broker_Name__r.Account_No__c,
                             Dealer_Broker_Name__r.Account_Type__c, Dealer_Broker_Name__r.Favouring_Name__c, Loan__r.Loan_Account_Number__c
                             FROM Loan_Asset__c where loan__c =: loanApplicationId WITH SYSTEM_MODE LIMIT 1];
                if(!loanAssetList.isEmpty()){
                    loanAsset = loanAssetList[0];
                }
            } catch (QueryException e) {
                throw new GenericException(getMetadataValue('Loan_Asset_Error'), true); // throwing generic exception with error code. 
            }
        }
        return loanAsset;
    }
    /**
    * @description Adding accessory details UDBTEY-9271
    * @author Rohit Goel | 24-02-2024 
    * @return List<LMSUpdateWrapper.AccessoryDetails> 
    **/
    private List<LMSUpdateWrapper.UpdateAccessoryDetails> getAccessoryDetails(String dealerCode){
        List<LMSUpdateWrapper.UpdateAccessoryDetails> lst = new List<LMSUpdateWrapper.UpdateAccessoryDetails>();
        for(add_on_product__c addOn : [select id,Name,Product__c,Product_Id__c,add_on_asset_cost__c,add_on_funding_amount__c,Premium__c from add_on_product__c where Add_to_Loan__c  = 'Yes' and Is_Active__c= TRUE AND Loan__c=:loanApplicationId AND Product__c !=null  WITH SYSTEM_MODE ]){
            LMSUpdateWrapper.UpdateAccessoryDetails uad = new LMSUpdateWrapper.UpdateAccessoryDetails();
            LMSUpdateWrapper.AccessoryDetails ad = new LMSUpdateWrapper.AccessoryDetails();
            ad.accessory = addOn.Product__c;
            LMSUpdateWrapper.CostToBeFinanced cf = new LMSUpdateWrapper.CostToBeFinanced();
            cf.baseCurrencyCode = getMetadataValue('Currency_Code');
            cf.baseValue = Integer.valueOf(addOn.add_on_funding_amount__c);
            cf.currencyCode = getMetadataValue('Currency_Code');
            cf.value = Integer.valueOf(addOn.add_on_funding_amount__c);
            cf.validCurrency = Boolean.valueOf(getMetadataValue('True_Flag'));
            ad.costToBeFinanced = cf;
            String naOthers = getMetadataValue('NA_Others');
            ad.manufacturer = naOthers != null ? naOthers.toUpperCase() : null;
            ad.accessoryToBeFunded = true;
            ad.accessoryNumber = addOn.Product_Id__c;
            ad.taxPercentage = 0;
            ad.vehicleDelaer = dealerCode;
            uad.accessoryDetails = ad;
            lst.add(uad);
        }
        return lst;
    }
     /**
     * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
     * @author Rohit Goel | 06-08-2023 
     * @return Opportunity 
     **/
    public Opportunity getOpportunityInfo() {
        if (opp == null) {
            try {
                opp = [SELECT Id, Retry_Count__c, Name, Branch__r.Branch_Code__c,Branch__r.Custodian_Code__c, Lead_Code_Name__c,Parivartan_ID__c,Lead_Sub_Source__c,//Added By Pratik Patil for MT-18973
                            Requested_Loan_Amount__c, Branch__r.Name, Tenure__c, EMI_Start_Date__c, Repayment_Mode__c, 
                            MMFSL_Executive_Name__c, Application_Number__c, TA_Ref_No__c, DO_Number__c, DO_Issuance_Date__c,
                            Secondary_Lead_Source_Code_Name__c,Sanctioned_Loan_Amount__c,Offer_EMI__c, BE_Code__c,Sector__c,
                            Application_Id__c,Disbursement_To__c,Repayment_Account_from__c,Contract_Type__c,Parent_Contract_Number__c,
                       		ECC_Parent_Sanction_Amount__c,ECC_Parent_Instalment_Frequency__c,ECC_Parent_Instalment_Amount__c,
                       		Loan_Account_Number__c,Parent_Contract_Total_Closure_Value__c, Lead_Source_Type__c, Vertical__c,
                       		PL_Product_Type__c,Service_Branch__r.Branch_Code__c, WL_Product_Type__c, Pre_DO_CPC_Verification_Required__c, CPC_Post_Sanction_Task_Status__c
                       		from Opportunity where Id =: loanApplicationId WITH SYSTEM_MODE];
            } catch (QueryException e) {
                throw new GenericException('ER0018', true); // throwing generic exception with error code. 
            }
        }
        return opp;
    }
    /**
     * @description This method is used to retrun the ECM Identifier of the Photo from Document checklist.
     * @author Krishna Chandra Talluri | 04-02-2025 
     * @param applicantID 
     * @return String 
     **/
    Public String getPhotoECMId(Id applicantID){
        list<String> documentsNameList =new List<String>();
        Map<String,String> docECMMap = new Map<String,String>();
        String ecmId;
        LMS_Mappings__mdt metaDocRecord =[Select Id,Value__c, DeveloperName From LMS_Mappings__mdt Where DeveloperName='Photo_Documents'];
        documentsNameList =metaDocRecord.Value__c?.split(',');
        List<Document_Checklist__c> documents =[Select Id, Name, Document__c, Document_Name__c,ECM_Identifier__c, Applicant__c From Document_Checklist__c 
                                                Where Document__c IN :documentsNameList And Loan__c =:loanApplicationId AND Applicant__c =:applicantID  WITH SYSTEM_MODE];
        if(!documents.isempty()){
            for(Document_Checklist__c doc :documents){
                docECMMap.put(doc.Document__c,doc.ECM_Identifier__c);
            } 
        }
         for(Integer i =0;i<documentsNameList.size();i++){
            //docMasterMap.put(i+1,documentsList[i]);
             if(docECMMap.containskey(documentsNameList[i])){
                 ecmId =docECMMap.get(documentsNameList[i]);
                 break;
             }
        }
        return ecmId;
    }

    /** 
     * @description his method is used to return SourcingDetails JSON
     * @author Rohit Goel | 06-08-2023 
     * @return LMSUpdateWrapper.SourcingDetail 
     **/
    public LMSUpdateWrapper.SourcingDetail getSourcingDetails() {
        LMSUpdateWrapper.SourcingDetail sourcingDetail = new LMSUpdateWrapper.SourcingDetail();
        sourcingDetail.loanInfo = getLoanInfo();
        LMSUpdateWrapper.LoanApplication loanApp = new LMSUpdateWrapper.LoanApplication();
        loanApp.loanBranch =  getOpportunityInfo().Branch__r?.Branch_Code__c; // needs to be changed// BAN // 'MER' ;
        sourcingDetail.loanApplication = loanApp;
        sourcingDetail.applicationDetails = getApplicationDetails();
        if(isFinalUpdate){
            if(isPersonalLoanApplication){
                sourcingDetail.dynamicFormDetails = getDODetailsForPLLoanApplication();
            }else{
				sourcingDetail.dynamicFormDetails = getDODetails();            	
            } 
        }
        return sourcingDetail;
    }

    /** 
     * @description This method returns ApplicationDetails JSON.
     * @author Rohit Goel | 06-08-2023 
     * @return LMSUpdateWrapper.ApplicationDetails 
    **/
    private LMSUpdateWrapper.ApplicationDetails getApplicationDetails() {
        LMSUpdateWrapper.ApplicationDetails appDetails = new LMSUpdateWrapper.ApplicationDetails();
        appDetails.loanApplicationType = isInternalBTApplicationFlow ? getMetadataValue('Loan_Application_Type_InternalBT') : getMetadataValue('Loan_Application_Type'); // defaulted
        appDetails.officer = getMetadataValue('OFFICER'); //Q will it defaulted or use executive name on Loan Application?
        //Sending the sourcingChannel as Referral when the loan contains TotalPayoutCharge
        If(isTotalPayoutChargeExists()){
            appDetails.sourcingChannel = getMetadataValue('REFERRAL');
            appDetails.referralcode = getMetadataValue('ReferralCode');
        }
        else{
            appDetails.sourcingChannel = getMetadataValue('BRANCH'); //Q Default the sourcing channel?
        }
        appDetails.sourcingBranch = getOpportunityInfo().Service_Branch__r?.Branch_Code__c; // MT-18438: Original booking branch.
        // This is added as a part of MT-14284 for passing the details based on Related Loan Application.
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            appDetails.applicationFormNumber = getOpportunityInfo().Application_Id__c+'-'+relatedLoanApplicationList[0].Loan_Account_Number__c;
        } else{
            appDetails.applicationFormNumber = getOpportunityInfo().Application_Id__c;
        }
        return appDetails;
    }

      /**
     * @description Creating form data for DO details
     * @author Rohit Goel | 15-09-2023 
     * @param cifNumber 
     * @return List<LMSUpdateWrapper.DynamicFormDetails> 
     **/
    private List < LMSUpdateWrapper.DynamicFormDetails > getDODetails() {
        LMSUpdateWrapper.DynamicFormDetails doDetails = new LMSUpdateWrapper.DynamicFormDetails();
        String doNumber;
        // This is added as a part of MT-14284 for passing the details based on Related Loan Application.
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            doNumber = String.valueOf(relatedLoanApplicationList[0]?.DO_Number__c);
        } else{
            doNumber = String.valueOf(getOpportunityInfo()?.DO_Number__c);
        }
        Date doDate = getOpportunityInfo()?.DO_Issuance_Date__c;
        //Datetime dt = Datetime.now();
        DateTime convertedDateTime = DateTime.newInstanceGMT(doDate.year(), doDate.month(), doDate.day());
        Valuation_Insurance__c valuationInsuranceRecord = getValuationInsuranceRecord(getOpportunityInfo()?.Id);
        String formattedDate = convertedDateTime.format('dd/MM/yyyy');
        Long epochTime = convertedDateTime.getTime();
        String taCode = String.valueOf(getOpportunityInfo()?.TA_Ref_No__c);
        String dealerCode = getAssetDetail()?.dealerDetails.dealer;
        String BECode =getOpportunityInfo()?.BE_Code__c;
        List<Payout__c> payoutDetail = [SELECT Id, Payout_Amount__c, Payout_Type__c, Total_Salesman_Payout__c, Net_Payout__c, 
                                         Secondary_Lead_Source_Payout__c, Payout_Id__c, Plough_Back__c, 
                                         Salesman_1_Code__c, Salesman_1_Payout__c, Salesman_2_Code__c, Salesman_2_Payout__c, 
                                         Salesman_3_Code__c, Salesman_3_Payout__c, Salesman_4_Code__c, Salesman_4_Payout__c, 
                                         Secondary_Net_Payout__c, Secondary_Payout_Partner_Code__c, 
                                         Secondary_Payout_Plough_Back__c, Secondary_Payout_Type__c
                                         FROM Payout__c WHERE Loan__c =: loanApplicationId WITH SYSTEM_MODE LIMIT 1]; 
        doDetails.dynamicFormName = getMetadataValue('DO_DETAILS');
        // We are not throwing error in case no payout records are found. We will just add values as 0;
        // if (payoutDetail.size() == 0) {
        //     throw new GenericException(getMetadataValue('Payout_Error'), true);
        // }
        String assetUsage = getLoanAssetInfo()?.Asset_Usage__c;
        String demoVehicleFunding = getLoanAssetInfo()?.Asset_Usage__c == 'Demo Vehicle' ? 'Y' : 'N';
        //LMSService service =new LMSService(getOpportunityInfo().Id);
        String businessSector = getOpportunityInfo()?.Sector__c;
        String businessVertical = getOpportunityInfo()?.Vertical__c  == GlobalConstants.VERTICAL_BFE ? getBusinessVerticalForBFE(getOpportunityInfo()?.BE_Code__c) : getOpportunityInfo()?.Vertical__c; //MT-17214 changes
        // For Internal BT we need to pass different value based on parent contract closure value.
        String contractType =  getOpportunityInfo().Contract_Type__c  == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE ? 
                                            (getOpportunityInfo().Parent_Contract_Total_Closure_Value__c > 0 ? getMetadataValue('Internal_Balance_Transfer') : 
                                            getMetadataValue('Internal_Refinance')) : getOpportunityInfo().Contract_Type__c;
        // getOpportunityInfo().Sector__c == GlobalConstants.BLM_SECTOR ? getMetadataValue('CAR_Product_Code') : getMetadataValue('Product_Code');
        // businessVertical = businessVertical?.toLowerCase()?.capitalize();
        String constantKey ='INR~';
        String doString='';
        string eSign_Status = [SELECT Id,eSign_Status__c FROM Document_Checklist__c WHERE Loan__c=:getOpportunityInfo().Id AND Document__c='Combined Document']?.eSign_Status__c;
        String eSignStatus = eSign_Status==GlobalConstants.ESIGN_STATUS_COMPLETED  ? GlobalConstants.ESIGN_STATUS_COMPLETED_DIGITALLY :  (eSign_Status==GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE ? GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE : GlobalConstants.ESIGN_STATUS_NOT_COMPLETED);
        Map<String, Parent_Child_Contract_Detail__c> pcContractMap = getRelatedParentChildContractsMap();
        String Parent_Loan_Account_Number = pcContractMap.get(GlobalConstants.PARENT_STRING)?.Contract_Number__c;
        String child_contract_number = pcContractMap.get(GlobalConstants.CHILD_STRING)?.Contract_Number__c;
        if(payoutDetail.size()>0){
            LMSDynamicRequestParameters parameterwrapper = new LMSDynamicRequestParameters();
            parameterwrapper.constantKey = constantKey;
            parameterwrapper.payoutDetail = payoutDetail;
            parameterwrapper.businessVertical = businessVertical;
            parameterwrapper.businessSector = businessSector;
            parameterwrapper.secondaryLeadSourceName = getOpportunityInfo()?.Secondary_Lead_Source_Code_Name__c; 
            parameterwrapper.leadSubSource = getOpportunityInfo()?.Lead_Sub_Source__c;//Added By Pratik Patil for MT-18973
            parameterwrapper.parivartanId = getOpportunityInfo()?.Parivartan_ID__c;//Added By Pratik Patil for MT-18973   
            parameterwrapper.doNumber = doNumber;
            parameterwrapper.contractType = contractType;
            parameterwrapper.Parent_Loan_Account_Number = Parent_Loan_Account_Number;
            parameterwrapper.child_contract_number = child_contract_number;
            parameterwrapper.beCode = BECode;
            parameterwrapper.formattedDate = formattedDate;
            parameterwrapper.assetUsage = assetUsage;
            parameterwrapper.demoVehicleFlag = demoVehicleFunding;
            parameterwrapper.taCode = taCode;
            parameterwrapper.eSignStatus = eSignStatus;
            parameterwrapper.valuationDetails = valuationInsuranceRecord;
            parameterwrapper.dealerBrokerPayoutDetails = getPayoutDetails(dealerCode, payoutDetail[0], getOpportunityInfo());
            doString = JSON.serialize(new LMSBrokerRequestDetails(parameterwrapper));
        }
        else{
            // doString = '{\"payoutAmount\":\"' + constantKey+0 + '\",\"dealerCode\":\"'+dealerCode+'\",\"businessExecutive\":\"'+BECode+'\",\"Business_Sector\":\"'+businessSector+'\",\"Business_Vertical\":\"'+businessVertical+'\",\"payoutType\":\"' + null + '\",\"secondaryLeadSourceName\":\"' + getOpportunityInfo()?.Secondary_Lead_Source_Code_Name__c + '\",\"DO_Number\":\"' + doNumber + '\",\"netPayout\":\"' + constantKey+0 + '\",\"totalSalesmanPayout\":\"' + constantKey+0 + '\",\"secondaryLeadSourcePayout\":\"' + constantKey+0 + '\",\"payoutId\":\"' + null + '\",\"Do_Date\":\"' + formattedDate + '\",\"ploughBack\":\"' + constantKey+0 + '\",\"assetUsage\":\"'+assetUsage+'\",\"contractType\":\"' + contractType +'\",\"taCode\":\"' + taCode +'\",\"eSignStatus\":\"' + eSignStatus + '\",\"salesmanTable\":[{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' + constantKey+0 + '\"},{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' + constantKey+0 + '\"},{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' +constantKey+ 0 + '\"},{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' + constantKey+0 + '\",\"Parent_Loan_Account_Number\":\"'+ Parent_Loan_Account_Number + '\",\"child_contract_number\":\"' +child_contract_number+'\"}]}';

            // No payout scenario - use wrapper to ensure consistent formatting
            LMSDynamicRequestParameters parameterwrapper = new LMSDynamicRequestParameters();
            parameterwrapper.constantKey = constantKey;
            parameterwrapper.payoutDetail = new List<Payout__c>();
            parameterwrapper.businessVertical = businessVertical;
            parameterwrapper.businessSector = businessSector;
            parameterwrapper.secondaryLeadSourceName = getOpportunityInfo()?.Secondary_Lead_Source_Code_Name__c;
            parameterwrapper.leadSubSource = getOpportunityInfo()?.Lead_Sub_Source__c;//Added By Pratik Patil for MT-18973
            parameterwrapper.parivartanId = getOpportunityInfo()?.Parivartan_ID__c;//Added By Pratik Patil for MT-18973  
            parameterwrapper.doNumber = doNumber;
            parameterwrapper.contractType = contractType;
            parameterwrapper.Parent_Loan_Account_Number = Parent_Loan_Account_Number;
            parameterwrapper.child_contract_number = child_contract_number;
            parameterwrapper.beCode = BECode;
            parameterwrapper.formattedDate = formattedDate;
            parameterwrapper.assetUsage = assetUsage;
            parameterwrapper.demoVehicleFlag = demoVehicleFunding;
            parameterwrapper.taCode = taCode;
            parameterwrapper.eSignStatus = eSignStatus;
            parameterwrapper.valuationDetails = valuationInsuranceRecord;
            
            // Create empty payout details with proper decimal formatting
            DealerBrokerPayoutDetails emptyPayoutDetails = new DealerBrokerPayoutDetails();
            emptyPayoutDetails.payoutType = null;
            emptyPayoutDetails.dealerCode = dealerCode;
            emptyPayoutDetails.payoutAmount = 0.00;
            emptyPayoutDetails.ploughBack = 0.00;
            emptyPayoutDetails.brokerCode = null;
            emptyPayoutDetails.brokerPayout = 0.00;
            emptyPayoutDetails.netPayout = 0.00;
            parameterwrapper.dealerBrokerPayoutDetails = emptyPayoutDetails;
            
            doString = JSON.serialize(new LMSBrokerRequestDetails(parameterwrapper));
        }
        // '{\"payoutAmount\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Payout_Amount__c : 0)+ '\",\"Business_Vertical\":\"Auto\",\"payoutType\":\"' + (payoutDetail !=null ? payoutDetail[0]?.Payout_Type__c : null) + '\",\"secondaryLeadSourceName\":\"' + getOpportunityInfo()?.Secondary_Lead_Source_Code_Name__c + '\",\"DO_Number\":\"' + doNumber + '\",\"netPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Net_Payout__c : 0) + '\",\"totalSalesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Total_Salesman_Payout__c : 0) + '\",\"secondaryLeadSourcePayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Secondary_Lead_Source_Payout__c : 0) + '\",\"payoutId\":\"' + (payoutDetail !=null ? payoutDetail[0]?.Payout_Id__c : null) + '\",\"Do_Date\":\"' + formattedDate + '\",\"ploughBack\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Plough_Back__c : 0) + 
        // '\",\"taCode\":\"' + taCode + '\",\"salesmanTable\":[{\"salesmanName\":\"' +  (payoutDetail !=null ? payoutDetail[0]?.Salesman_1_Code__c : null) + '\",\"salesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_1_Payout__c : 0) + '\"},{\"salesmanName\":\"' +  (payoutDetail !=null ? payoutDetail[0]?.Salesman_2_Code__c : null) + '\",\"salesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_2_Payout__c : 0) + 
        // '\"},{\"salesmanName\":\"' +  payoutDetail !=null ? payoutDetail[0]?.Salesman_3_Code__c : null + '\",\"salesmanPayout\":\"' +constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_3_Payout__c : 0) + 
        // '\"},{\"salesmanName\":\"' +  payoutDetail !=null ? payoutDetail[0]?.Salesman_4_Code__c : null + '\",\"salesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_4_Payout__c : 0) + '\"}]}';
        System.debug(LoggingLevel.INFO,'DDD ' + doString);
        doDetails.dynamicFormData = doString;
        return new List < LMSUpdateWrapper.DynamicFormDetails > {
            doDetails
        };
    }

     /**
     * @description Creating form data for DO details for PL Loan Application
     * @author Abdul Hussain | 18-05-2026 
     * @return List<LMSUpdateWrapper.DynamicFormDetails> 
     **/
    private List < LMSUpdateWrapper.DynamicFormDetails > getDODetailsForPLLoanApplication() {
        LMSUpdateWrapper.DynamicFormDetails doDetails = new LMSUpdateWrapper.DynamicFormDetails();
        String doString='';
      
        doDetails.dynamicFormName = getMetadataValue('DO_DETAILS');  
        String businessSector = getOpportunityInfo()?.Sector__c;
        String businessVertical = getOpportunityInfo()?.Vertical__c;
        
        LMSDynamicRequestParameters parameterwrapper = new LMSDynamicRequestParameters();       
        parameterwrapper.businessVertical = businessVertical;
        parameterwrapper.businessSector = businessSector;
        
         //Start PL-2055
        //if(getOpportunityInfo()?.PL_Product_Type__c == 'SUVIDHA_PQ'){ 
        if(getOpportunityInfo()?.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_Suvidha_PQ){
        String BECode = getOpportunityInfo()?.BE_Code__c;
        Map<String, Parent_Child_Contract_Detail__c> pcContractMap = getRelatedParentChildContractsMap();
        String Parent_Loan_Account_Number = pcContractMap.get(GlobalConstants.PARENT_STRING)?.Contract_Number__c;
        String child_contract_number = pcContractMap.get(GlobalConstants.CHILD_STRING)?.Contract_Number__c;
        parameterwrapper.Parent_Loan_Account_Number = Parent_Loan_Account_Number;
        parameterwrapper.child_contract_number = child_contract_number;
        parameterwrapper.beCode = BECode;
        }
        //End PL-2055
        
        doString = JSON.serialize(new LMSPLDORequestDetails(parameterwrapper));
        doDetails.dynamicFormData = doString;
        return new List < LMSUpdateWrapper.DynamicFormDetails > {
            doDetails
        };
    }

      /**  
     * @description This method returns loanInfo JSON.
     * @author Rohit Goel | 06-08-2023 
     * @return LMSUpdateWrapper.LoanInfo 
     **/
    private LMSUpdateWrapper.LoanInfo getLoanInfo() {
        LMSUpdateWrapper.LoanInfo li = new LMSUpdateWrapper.LoanInfo();
        //LMSService service =new LMSService(getOpportunityInfo().Id);
        li.productCode = productCode!=null ? productCode : getProductCode().Value__c; // Updated as part of MT-2643
        String schemeCode = getProductCode().Scheme_Code__c;
        li.schemeCode =  String.isNotBlank(schemeCode) ? schemeCode : li.productCode;
        li.requestedRate = getRepaymentDetailInfo().Rate__c;
        li.requestedTenure = Integer.valueof(getOpportunityInfo().Tenure__c);
        li.loanPurpose = getProductCode().Loan_Purpose__c;
        
        if(isPersonalLoanApplication){
            li.loanPurposeDesc = GlobalConstants.PL_LOANPURPOSE_DESCRIPTION;
        }
        
        if(isInternalBTApplicationFlow){
            li.reason = getMetadataValue('LoanInfo_Reason');
        }
        if(getOpportunityInfo()?.Sector__c == GlobalConstants.BSO_SECTOR || getOpportunityInfo()?.Sector__c == GlobalConstants.BCV_SECTOR){
            li.fundedFor =GlobalConstants.FBV;
        }
        LMSUpdateWrapper.AmountField lar = new LMSUpdateWrapper.AmountField();
        // UDBTEY - 9287 Added the check as per the request.
        lar.currencyCode = getMetadataValue('Currency_Code');
        lar.value = Integer.valueOf(getOpportunityInfo().Requested_Loan_Amount__c > getOpportunityInfo()?.Sanctioned_Loan_Amount__c ? getOpportunityInfo().Requested_Loan_Amount__c : getOpportunityInfo()?.Sanctioned_Loan_Amount__c );
        li.loanAmountRequested = lar;
        if(isInternalBTApplicationFlow){
            LMSUpdateWrapper.AmountField topUpAmount = new LMSUpdateWrapper.AmountField();
            topUpAmount.currencyCode =getMetadataValue('Currency_Code');
            topUpAmount.value = Integer.valueOf(getOpportunityInfo()?.Sanctioned_Loan_Amount__c - getOpportunityInfo().Parent_Contract_Total_Closure_Value__c);
            li.topUpAmount =topUpAmount;
        }
        return li;
    }

     /**
     * @description This method is created to fetch repayment detail information
     * @author Rohit Goel | 06-08-2023 
     * @return Repayment_Detail__c 
     **/
    private Repayment_Detail__c getRepaymentDetailInfo() {
        if (rd == null) {
            try {
                List<Repayment_Detail__c> repaymentDetailList = [SELECT id, Due_Day__c, Installment_Mode__c, Installment_Type__c, Interest_Charge_Type__c,
                      Installment_Based_On__c, Rate__c, First_Installment_Month__c, Repayment_Frequency__c, Tenure_in_months__c,
                      Finance_Amount__c, Installment_End_Date__c, Cap_Amount__c, First_EMI_Date__c,Broken_Period_Adjustment__c, Graded_Based_On__c,
                      Moratorium__c,Moratorium_Handling__c,Moratorium_Days__c
                      from Repayment_Detail__c
                      where Loan_Application__c =: loanApplicationId WITH SYSTEM_MODE order by lastmodifieddate desc limit 1];
                if(repaymentDetailList != null && !repaymentDetailList.isEmpty()){
                    rd = repaymentDetailList[0];
                }
            } catch (QueryException e) {
                throw new GenericException('ER0020', true); // throwing generic exception with error code. 
            }
        }
        return rd;
    }

    /**
     * @description This method is created to fetch bank master detail information
     * @author Krishna Chandra Talluri | 26-02-2025 
     * @return List<Bank_Branch_Master__c>
     **/
    public List<Bank_Branch_Master__c> getBankMaster(String ifscCode){
        return [SELECT Id,Bank_Group__c, MICR_Code__c,Branch_Code__c, Bank_Code__c from Bank_Branch_Master__c where IFSC_Code__c =:ifscCode WITH SYSTEM_MODE LIMIT 1];
   }

    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class LMSBrokerRequestDetails {

        public LMSBrokerRequestDetails(LMSDynamicRequestParameters reqParameters){
            // Payout mapping based on Finnone requirements - always use constantKey for currency formatting
            // payoutAmount: Dealer payout including ploughback (0.00 if Broker only)
            this.payoutAmount = reqParameters.constantKey + 
                               (reqParameters.dealerBrokerPayoutDetails.payoutAmount != null ? 
                                reqParameters.dealerBrokerPayoutDetails.payoutAmount : 0.00);
            
            this.Business_Vertical = reqParameters.businessVertical;
            this.Business_Sector = reqParameters.businessSector;
            
            // payoutType: Dealer, Broker, or BOTH
		    this.payoutType = reqParameters.dealerBrokerPayoutDetails.payoutType;
            
		    this.secondaryLeadSourceName = reqParameters.secondaryLeadSourceName;
            this.leadSubSource = reqParameters.leadSubSource;//Added By Pratik Patil for MT-18973
            this.parivartanId = reqParameters.parivartanId;//Added By Pratik Patil for MT-18973  
            
            // brokerPayout: Broker Payout - Broker Ploughback (for MIS tracking, not used for payment in Broker scenario)
		    this.brokerPayout = reqParameters.constantKey + 
                               (reqParameters.dealerBrokerPayoutDetails.brokerPayout != null ? 
                                reqParameters.dealerBrokerPayoutDetails.brokerPayout : 0.00);
            
		    this.DO_Number = reqParameters.doNumber;
            
            // dealerCode: Dealer Code (null if Broker only)
            this.dealerCode = reqParameters.dealerBrokerPayoutDetails.dealerCode;
            
            this.contractType = reqParameters.contractType;
            this.Parent_Loan_Account_Number = reqParameters.Parent_Loan_Account_Number;
            this.eSignStatus = reqParameters.eSignStatus;
            this.child_contract_number = reqParameters.child_contract_number;
            
            // netPayout: Based on payout type (Dealer Payout - Dealer Ploughback OR Broker Payout - Broker Ploughback)
            this.netPayout = reqParameters.constantKey + 
                            (reqParameters.dealerBrokerPayoutDetails.netPayout != null ? 
                             reqParameters.dealerBrokerPayoutDetails.netPayout : 0.00);
            
            // totalSalesmanPayout: Handle both empty and populated payout lists
            this.totalSalesmanPayout = reqParameters.constantKey + 
                                      (reqParameters.payoutDetail != null && !reqParameters.payoutDetail.isEmpty() && 
                                       reqParameters.payoutDetail[0]?.Total_Salesman_Payout__c != null ? 
                                       reqParameters.payoutDetail[0].Total_Salesman_Payout__c : 0.00);
            
            // Secondary payout attributes are not in use and should always be sent as INR~0.00
            this.secondaryLeadSourcePayout = reqParameters.constantKey + 0.00;
            
            this.businessExecutive = reqParameters.BECode;
            this.payoutId = reqParameters.payoutDetail != null && !reqParameters.payoutDetail.isEmpty() ? 
                           reqParameters.payoutDetail[0]?.Payout_Id__c : null;
            this.Do_Date = reqParameters.formattedDate;
            
            // ploughBack: Always the dealer's ploughback amount (0.00 if Broker only)
            this.ploughBack = reqParameters.constantKey + 
                             (reqParameters.dealerBrokerPayoutDetails.ploughBack != null ? 
                              reqParameters.dealerBrokerPayoutDetails.ploughBack : 0.00);
            
            this.assetUsage = reqParameters.assetUsage;
            this.demoVehicleFlag = reqParameters.demoVehicleFlag;
            // brokerCode: Broker Code (null if Dealer only)
            this.brokerCode = reqParameters.dealerBrokerPayoutDetails.brokerCode;
            
            this.taCode = reqParameters.taCode;
            this.insuranceCompanyCode = reqParameters.valuationDetails != null ? 
                                        (reqParameters.valuationDetails.Renewal_Insurance_Company__c != null ? 
                                        reqParameters.valuationDetails.Renewal_Insurance_Company__r?.Insurance_Company_Code__c : 
                                        reqParameters.valuationDetails.Insurance_Company__r?.Insurance_Company_Code__c) : null;
            this.insuranceCompanyName = reqParameters.valuationDetails != null ? 
                                        (reqParameters.valuationDetails.Renewal_Insurance_Company__c != null ? 
                                        reqParameters.valuationDetails.Renewal_Insurance_Company__r?.Insurance_Company_Name__c : 
                                        reqParameters.valuationDetails.Insurance_Company__r?.Insurance_Company_Name__c) : null;
            this.salesmanTable = new List<LMSSalesmanTable>();
            
            // Build salesman table - handle both empty and populated payout lists
            if(reqParameters.payoutDetail != null && !reqParameters.payoutDetail.isEmpty() && 
               reqParameters.payoutDetail.size() > 0){
                if(reqParameters.payoutDetail[0].Salesman_1_Code__c != null || 
                   reqParameters.payoutDetail[0].Salesman_1_Payout__c != null){
                    LMSSalesmanTable salesmanTable1 = new LMSSalesmanTable();
                    salesmanTable1.salesmanName = reqParameters.payoutDetail[0]?.Salesman_1_Code__c;
                    salesmanTable1.salesmanPayout = reqParameters.constantKey + 
                                                   (reqParameters.payoutDetail[0]?.Salesman_1_Payout__c != null ? 
                                                    reqParameters.payoutDetail[0].Salesman_1_Payout__c : 0.00);
                    salesmanTable.add(salesmanTable1);   
                }
                if(reqParameters.payoutDetail[0].Salesman_2_Code__c != null || 
                   reqParameters.payoutDetail[0].Salesman_2_Payout__c != null){
                    LMSSalesmanTable salesmanTable2 = new LMSSalesmanTable();
                    salesmanTable2.salesmanName = reqParameters.payoutDetail[0]?.Salesman_2_Code__c;
                    salesmanTable2.salesmanPayout = reqParameters.constantKey + 
                                                   (reqParameters.payoutDetail[0]?.Salesman_2_Payout__c != null ? 
                                                    reqParameters.payoutDetail[0].Salesman_2_Payout__c : 0.00);
                    salesmanTable.add(salesmanTable2);
                }
                if(reqParameters.payoutDetail[0].Salesman_3_Code__c != null || 
                   reqParameters.payoutDetail[0].Salesman_3_Payout__c != null){
                    LMSSalesmanTable salesmanTable3 = new LMSSalesmanTable();
                    salesmanTable3.salesmanName = reqParameters.payoutDetail[0]?.Salesman_3_Code__c;
                    salesmanTable3.salesmanPayout = reqParameters.constantKey + 
                                                   (reqParameters.payoutDetail[0]?.Salesman_3_Payout__c != null ? 
                                                    reqParameters.payoutDetail[0].Salesman_3_Payout__c : 0.00);
                    salesmanTable.add(salesmanTable3);
                }
                if(reqParameters.payoutDetail[0].Salesman_4_Code__c != null || 
                   reqParameters.payoutDetail[0].Salesman_4_Payout__c != null){
                    LMSSalesmanTable salesmanTable4 = new LMSSalesmanTable();
                    salesmanTable4.salesmanName = reqParameters.payoutDetail[0]?.Salesman_4_Code__c;
                    salesmanTable4.salesmanPayout = reqParameters.constantKey + 
                                                   (reqParameters.payoutDetail[0]?.Salesman_4_Payout__c != null ? 
                                                    reqParameters.payoutDetail[0].Salesman_4_Payout__c : 0.00);
                    salesmanTable.add(salesmanTable4);
                }
            }
        }

		public String payoutAmount;
		public String Business_Vertical;
        public String Business_Sector;
		public String payoutType;
		public String secondaryLeadSourceName;
        public String leadSubSource;//Added By Pratik Patil for MT-18973
        public String parivartanId;//Added By Pratik Patil for MT-18973 
		public String brokerPayout;
		public String DO_Number;
        public String dealerCode;
        public String contractType;
        public String netPayout;
        public String totalSalesmanPayout;
        public String Parent_Loan_Account_Number;
        public String child_contract_number;
        public String eSignStatus;
        public String fosCustomerId;
        public String secondaryLeadSourcePayout;
        public String businessExecutive;
        public String payoutId;
        public String Do_Date;
        public String ploughBack;
        public String assetUsage;
        public String demoVehicleFlag;
        public String brokerCode;
        public String taCode;
        public String insuranceCompanyCode;
        public String insuranceCompanyName;
        public List<LMSSalesmanTable> salesmanTable;
	}

    /**
	 * @description : Inner class to construct JSON object.
	**/
	public class LMSSalesmanTable {
		public String salesmanName;
		public String salesmanPayout;
	}

    /**
	 * @description Inner class for dynamic request parameters used in LMS API calls
	**/
	public class LMSDynamicRequestParameters {
		public String constantKey;
        public String businessVertical;
        public String businessSector;
		public List<Payout__c> payoutDetail;
		public String secondaryLeadSourceName;
        public String leadSubSource;//Added By Pratik Patil for MT-18973
        public String parivartanId;//Added By Pratik Patil for MT-18973 
		public String doNumber;
        public String contractType;
        public String beCode;
        public String formattedDate;
        public String assetUsage;
        public String demoVehicleFlag;
        public String eSignStatus;
        public String taCode;
        public String Parent_Loan_Account_Number;
        public String child_contract_number;
        public Valuation_Insurance__c valuationDetails;
        public DealerBrokerPayoutDetails dealerBrokerPayoutDetails;
	}
     /**
     * @description This method is used to identify whether loan contains TotalPayoutCharge
     * @author Krishna Chandra Talluri | 07-03-2025 
     * @return Boolean
     **/
     public Boolean isTotalPayoutChargeExists(){
         Boolean isPayoutChargeExists = False;
         List<Loan_Charge__c> loanChargeList =new List<Loan_Charge__c>();
         loanChargeList =[SELECT Id, Loan__c, Loan_Charge_Master__r.Charge_Id__c FROM Loan_Charge__c WHERE
                          Loan__c =: getOpportunityInfo().Id AND Loan_Charge_Master__r.Charge_Id__c =:getMetadataValue('TotalPayoutCharge')];
         if(!loanChargeList.isEmpty() && loanChargeList[0]!=null){
             isPayoutChargeExists = True;
         }
         return isPayoutChargeExists;
	}

    /**
     * @description This method is used to compute and get the first instalment date.
     * @author Abdul Hussain | 02-04-2025 
     * @return Date
     **/
    /*public Date getFirstInstallmentDate(){
        Date firstInstalmentDate = null;
        Repayment_Detail__c repaymentDetail = getRepaymentDetailInfo();
        Map<String,Integer> frequencyMonthMap = GlobalConstants.FREQUNCY_MONTH_MAP;
        
        Integer frequencyThreshold = frequencyMonthMap.containskey(repaymentDetail.Repayment_Frequency__c) ? 
                                            frequencyMonthMap.get(repaymentDetail.Repayment_Frequency__c) : null;

        // Extract the current year, month, and the day of the month
        Date currentDate = Date.today();
        Integer year = currentDate.year();
        Integer month = currentDate.month();
        Integer day = (Integer)rd.Due_Day__c;

        // Create a new Date instance using the current year, month, and the due day from the repayment detail
        Date computedFirstInstallmentDate = Date.newInstance(year, month, day);

        /* Add the frequency threshold (number of months) to the computed first installment date
        This effectively shifts the computed first installment date by the number of months specified in the repayment frequency */
        //computedFirstInstallmentDate = computedFirstInstallmentDate.addMonths(frequencyThreshold);

        /* Compare if the first installment month from repayment details is earlier than the computed first installment date
        If it is, set the first installment date to be the first installment month from the repayment details */
        /*if( repaymentDetail.First_Installment_Month__c < computedFirstInstallmentDate){
            firstInstalmentDate = repaymentDetail.First_Installment_Month__c;
        }

        return firstInstalmentDate;
   }*/
     /**
     * @description This method is uesd to get the Product codem scheme code, Product type code & Loan Purpose
     * 				based on contract type and sector.
     * @author Krishna Chandra Talluri | 06-05-2024
     * @return LMS_Mappings__mdt
     **/
     public LMS_Mappings__mdt getProductCode() {

         if(productCodeConfigRec == null){
             List<LMS_Mappings__mdt> productCodeConfigList =new List<LMS_Mappings__mdt>();
             Opportunity oppRec = getOpportunityInfo();
             Loan_Asset__c loanAssetRec = getLoanAssetInfo();
             String queryString;
             String queryFilter;
             List<Applicant__c> primaryApplicantList;
             If(oppRec.Sector__c == GlobalConstants.VERTICAL_BRE){
                 queryFilter =' AND Module__c =\''+oppRec.Sector__c +'\' AND Asset_Vertical__c =\''+loanAssetRec.Variant__r.Asset_MIS__c +'\'';
             }
             else if(oppRec.Sector__c == GlobalConstants.BAU_SECTOR || oppRec.Sector__c == GlobalConstants.BLM_SECTOR){
                 // For BAU/BLM verticals, use asset segment from primary applicant
                 primaryApplicantList = ApplicantService.getApplicant(loanApplicationId, GlobalConstants.APPLICANT);
                 String assetSegment = !primaryApplicantList.isEmpty() ? primaryApplicantList[0].Asset_Segment__c : null;
                 
                 // If asset segment is blank, default to Passenger Vehicle (PV)
                 if(String.isBlank(assetSegment)){
                     assetSegment = GlobalConstants.PV_ASSET_SEGMENT;
                 }
                 queryFilter = ' AND Module__c =\''+oppRec.Sector__c +'\' AND Asset_Segment__c =\''+assetSegment +'\'';
             }
             else{
                 queryFilter =' AND Module__c =\''+oppRec.Sector__c +'\''; 
             }

             if(oppRec.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
                 
                 String contractType = getOpportunityInfo().Parent_Contract_Total_Closure_Value__c > 0 ? getMetadataValue('Internal_Balance_Transfer') : 
                                            getMetadataValue('Internal_Refinance');

                 queryFilter += ' AND LMS_Contract_Type__c =\''+contractType+'\''; 
                
             }
             
             if(oppRec.Sector__c == GlobalConstants.BPL_SECTOR){
                 queryFilter += ' AND LMS_Contract_Type__c =\''+oppRec.PL_Product_Type__c+'\''; 
             }
                 
             queryString ='SELECT Id,Module__c,Contract_Type__c,Product_Type_Code__c,Loan_Purpose__c,Value__c,'+
                 'Asset_Vertical__c,Asset_Segment__c,Scheme_Code__c  From LMS_Mappings__mdt Where  LMS_Field__c = \'' + 'productcode' + '\''+queryFilter;

             productCodeConfigList =database.query(queryString);

             for(LMS_Mappings__mdt metaRec : productCodeConfigList){
                 If(metaRec.Contract_Type__c == oppRec.Contract_Type__c){
                     productCodeConfigRec = metaRec;
                     break;
                 }
             }
         }
         return productCodeConfigRec;
     }
     /**
     * @description This method is uesd to get the current user record .
     * @author Krishna Chandra Talluri | 07-08-2025
     * @return User
     **/
     public User getUserRec(){
         try {
             Id currentUserId = UserInfo.getUserId();
             User currentUser = [
                 SELECT Id, Name, Email, Username, FederationIdentifier
                 FROM User
                 WHERE Id = :currentUserId
                 LIMIT 1
             ];
             return currentUser;
         } catch(QueryException e) {
             System.debug('Error retrieving user record: ' + e.getMessage());
             return null;
         }
     }
     /**
     * @description This method is uesd to get the Motor Insurance record .
     * @author Krishna Chandra Talluri | 07-08-2025
     * @return Document_Checklist__c
     **/
     public Document_Checklist__c getMotorInsuranceDoc() {
         Document_Checklist__c motorInsuranceDoc = null;
         try {
             motorInsuranceDoc = [
                 SELECT Id, Loan__c, DMS_Identifier__c, Document_Master__r.Document_Name__c 
                 FROM Document_Checklist__c 
                 WHERE Document_Master__r.Document_Name__c = 'Motor Insurance' 
                 AND Loan__c = :loanApplicationId 
                 LIMIT 1
             ];
         } catch(QueryException e) {
             throw new GenericException('Motor Insurace not found', true);
         }
         return motorInsuranceDoc;
     }

     /**
     * @description This method is used to get Payout Details for Dealer and Broker based on Finnone mapping.
     * The method checks both primary and secondary payout types to determine who is dealer and who is broker.
     * Handles all scenarios including null/empty payout types and other types like "Call Center".
     * 
     * Scenario 1 (Dealer Only): payoutAmount=Dealer Payout, ploughBack=Dealer Ploughback, netpayout=Dealer Payout - Dealer Ploughback
     * Scenario 2 (Broker Only): payoutAmount=0, ploughBack=0, brokerPayout=Broker Payout - Broker Ploughback, netpayout=Broker Payout - Broker Ploughback
     * Scenario 3 (BOTH): payoutAmount=Dealer Payout, ploughBack=Dealer Ploughback, brokerPayout=Broker Payout - Broker Ploughback, netpayout=Dealer Payout - Dealer Ploughback
     * Scenario 4 (No Payout): payoutAmount=0, ploughBack=0, brokerPayout=0, netpayout=0, payoutType=null (when both are null or other types)
     * 
     * @author Deepesh Bansal | 17-11-2025
     * @param dealerCode - Dealer code from asset
     * @param payoutRec - Payout record (can have null primary/secondary types)
     * @param loanApplication - Opportunity record
     * @return DealerBrokerPayoutDetails
     **/
     public DealerBrokerPayoutDetails getPayoutDetails(String dealerCode, Payout__c payoutRec, Opportunity loanApplication) {
        DealerBrokerPayoutDetails payoutDetails = new DealerBrokerPayoutDetails();
        
        // Handle null/empty payout types
        String primaryPayoutType = payoutRec.Payout_Type__c;
        String secondaryPayoutType = payoutRec.Secondary_Payout_Type__c;
        
        Boolean hasPrimaryDealer = primaryPayoutType == GlobalConstants.PAYOUT_TYPE_DEALER;
        Boolean hasPrimaryBroker = primaryPayoutType == GlobalConstants.PAYOUT_TYPE_BROKER;
        Boolean hasSecondaryDealer = secondaryPayoutType == GlobalConstants.PAYOUT_TYPE_DEALER;
        Boolean hasSecondaryBroker = secondaryPayoutType == GlobalConstants.PAYOUT_TYPE_BROKER;
        
        // Determine overall payout type - handle null/empty scenarios
        if((hasPrimaryDealer && hasSecondaryBroker) || (hasPrimaryBroker && hasSecondaryDealer)){
            payoutDetails.payoutType = GlobalConstants.PAYOUT_TYPE_BOTH;
        } else if(hasPrimaryDealer || hasSecondaryDealer){
            payoutDetails.payoutType = GlobalConstants.PAYOUT_TYPE_DEALER;
        } else if(hasPrimaryBroker || hasSecondaryBroker){
            payoutDetails.payoutType = GlobalConstants.PAYOUT_TYPE_BROKER;
        } else {
            // No valid dealer or broker payout type (null, empty, or other types like "Call Center")
            payoutDetails.payoutType = null;
        }
        
        // Map Dealer fields - ensure proper decimal formatting for currency
        if(hasPrimaryDealer){
            // Dealer is in primary fields
            payoutDetails.dealerCode = dealerCode;
            payoutDetails.payoutAmount = payoutRec.Payout_Amount__c != null ? payoutRec.Payout_Amount__c.setScale(2) : 0.00;
            payoutDetails.ploughBack = payoutRec.Plough_Back__c != null ? payoutRec.Plough_Back__c.setScale(2) : 0.00;
            payoutDetails.netPayout = payoutRec.Net_Payout__c != null ? payoutRec.Net_Payout__c.setScale(2) : 0.00;
        } else if(hasSecondaryDealer){
            // Dealer is in secondary fields
            payoutDetails.dealerCode = dealerCode;
            payoutDetails.payoutAmount = payoutRec.Secondary_Lead_Source_Payout__c != null ? payoutRec.Secondary_Lead_Source_Payout__c.setScale(2) : 0.00;
            payoutDetails.ploughBack = payoutRec.Secondary_Payout_Plough_Back__c != null ? payoutRec.Secondary_Payout_Plough_Back__c.setScale(2) : 0.00;
            payoutDetails.netPayout = payoutRec.Secondary_Net_Payout__c != null ? payoutRec.Secondary_Net_Payout__c.setScale(2) : 0.00;
        } else {
            // No dealer payout (Broker only or no payout scenario)
            payoutDetails.dealerCode = null; // No dealer code if no dealer payout
            payoutDetails.payoutAmount = 0.00;
            payoutDetails.ploughBack = 0.00;
            payoutDetails.netPayout = 0.00; // Initialize netPayout to 0.00 (will be overwritten if broker exists)
        }
        
        // Map Broker fields - ensure proper decimal formatting for currency
        if(hasPrimaryBroker){
            // Broker is in primary fields
            payoutDetails.brokerCode = getBrokerCode(loanApplication.Lead_Code_Name__c);
            payoutDetails.brokerPayout = payoutRec.Net_Payout__c != null ? payoutRec.Net_Payout__c.setScale(2) : 0.00;
            // If Broker only scenario, netPayout is broker's net payout
            if(!hasPrimaryDealer && !hasSecondaryDealer){
                payoutDetails.netPayout = payoutRec.Net_Payout__c != null ? payoutRec.Net_Payout__c.setScale(2) : 0.00;
            }
        } else if(hasSecondaryBroker){
            // Broker is in secondary fields
            payoutDetails.brokerCode = payoutRec.Secondary_Payout_Partner_Code__c;
            payoutDetails.brokerPayout = payoutRec.Secondary_Net_Payout__c != null ? payoutRec.Secondary_Net_Payout__c.setScale(2) : 0.00;
            // If Broker only scenario, netPayout is broker's net payout
            if(!hasPrimaryDealer && !hasSecondaryDealer){
                payoutDetails.netPayout = payoutRec.Secondary_Net_Payout__c != null ? payoutRec.Secondary_Net_Payout__c.setScale(2) : 0.00;
            }
        } else {
            // No broker payout (Dealer only or no payout scenario)
            payoutDetails.brokerCode = null;
            payoutDetails.brokerPayout = 0.00;
        }
        
        return payoutDetails;
     }

    /**
    * @description This method is used to get the Broker Code.
    * @author Deepesh Bansal | 17-11-2025
    * @return String
    */
    public String getBrokerCode(String brokerCode){
        if(brokerCode != null && brokerCode.contains('-')){
            List<String> brokercodes = brokerCode.split('-');
            Integer brokerCodesSize = brokercodes.size();
            // If there are multiple broker codes, we take the last one as per the requirement.
            brokercode = brokerCodesSize > 1 ? brokercodes[brokerCodesSize - 1].trim() : null;
        }
        else{
            brokercode = null;
        }
        if(String.isBlank(brokercode)){
            throw new GenericException('Broker_Code_Error', true);
        }
        return brokercode;
    }

     /**
     * @description This method is uesd to get the Parent / Child Contract Map .
     * @author Deepesh Bansal | 15-10-2025
     * @return List<Parent_Child_Contract_Detail__c>
     **/
     public Map<String, Parent_Child_Contract_Detail__c> getRelatedParentChildContractsMap() {
        Map<String, Parent_Child_Contract_Detail__c> pcContractMap = new Map<String, Parent_Child_Contract_Detail__c>();
        List<Parent_Child_Contract_Detail__c> pcContractList = getRelatedParentChildContracts();
        for(Parent_Child_Contract_Detail__c pcContract : pcContractList){
            if(pcContract.Is_Child__c == false){
                pcContractMap.put(GlobalConstants.PARENT_STRING, pcContract);
            } else{
                pcContractMap.put(GlobalConstants.CHILD_STRING, pcContract);
            }
        }
        return pcContractMap;

     }

     /**
     * @description This method is uesd to get the Parent / Child Contract  .
     * @author Krishna Chandra Talluri | 01-10-2025
     * @return List<Parent_Child_Contract_Detail__c>
     **/
     public List<Parent_Child_Contract_Detail__c> getRelatedParentChildContracts() {
         if(parentChildContractsList == Null){
             try {
                 parentChildContractsList = [
                     SELECT Id,Is_Finnone_Contract__c,Contract_Number__c,Loan_Application__c,Is_Child__c,
                     NOC_Hold_API_Integration_Status__c,Closure_API_Integration_Status__c,Closure_Value__c,
                     Is_Active__c,Sanctioned_Loan_Amount__c,Instalment_Amount__c,Frequency__c,Asset_Finance_Amount__c,
                     Contract_Status__c,RJV_API_Integration_Status__c
                     FROM Parent_Child_Contract_Detail__c
                     WHERE Loan_Application__c =:loanApplicationId AND Is_Active__c = TRUE
                     ORDER BY Is_Child__c DESC
                 ];
             } catch(QueryException e) {
                 throw new GenericException('Parent/Child Contract not found', true);
             }
         }
         return parentChildContractsList;
     }
     /**
     * @description This method is uesd to get the Disbursment Case CPC User SAP Id .
     * @author Krishna Chandra Talluri | 01-10-2025
     * @return String
     **/
     public String getCPCUserSAPId(){
         User userRec;
         String sapId;
         List<Case> caseList = new List<Case>();
         try{
             caseList =[SELECT Id, CaseNumber,Type,Loan_Application__c,OwnerId  FROM Case
                       WHERE Loan_Application__c =:loanApplicationId
                       AND Type ='Disbursement'
                       AND Status ='Completed'
                       AND Owner.Type = 'User'
                       ORDER BY CreatedDate DESC];
             if(!caseList.isEmpty()){
                 userRec =[SELECT Id, Name, Email, Username, FederationIdentifier, SAP_ID__c
                           FROM User
                           WHERE Id = :caseList[0].OwnerId
                           LIMIT 1];
                     If(userRec != null){
                         sapId = userRec.SAP_ID__c;
                     }
             }
         }
         catch(QueryException e){
             throw new GenericException('Query Exception' + e.getmessage(), true);
         }
         return sapId;
     }
     /**
     * @description This method returns list of Applicant records with Party_Relationship__c populated for a given loan application
     * @author Krishna Chandra Talluri | 07-01-2026
     * @param loanApplicationId 
     * @return List<Applicant__c> 
     **/
     
    public Map<Id, List<Party_Relationship__c>> getPartyRelatioships() {
         Map<Id, List<Party_Relationship__c>> relatedpartyRelatioshipMap = new Map<Id, List<Party_Relationship__c>>();
         List <Party_Relationship__c> partyrelationshipList = new List<Party_Relationship__c>();
         partyrelationshipList = [SELECT Id, Name, Applicant__c, Business_Category__c, Controlling_Ownership__c,
                                 Is_Active__c, Is_Primary__c, Related_Party__c, Relation_Start_Date__c,
                                 Relationship_with_Entity__c, Type__c, Loan_Application__c
                                 FROM Party_Relationship__c 
                                 WHERE Loan_Application__c = :loanApplicationId AND Is_Active__c = TRUE
                                 WITH SYSTEM_MODE];
         for(Party_Relationship__c partyRelationRec : partyrelationshipList){
             if(relatedpartyRelatioshipMap.containsKey(partyRelationRec.Applicant__c)){
                 relatedpartyRelatioshipMap.get(partyRelationRec.Applicant__c).add(partyRelationRec);
             } else {
                 relatedpartyRelatioshipMap.put(partyRelationRec.Applicant__c, new List<Party_Relationship__c>{partyRelationRec});
             }
         }
         return relatedpartyRelatioshipMap;
     }

     /**
     * @description This method returns list of Applicant records with Party_Relationship__c populated for a given loan application
     * @author Krishna Chandra Talluri | 07-01-2026
     * @param loanApplicationId 
     * @return List<Applicant__c> 
     **/
     
    public Map<Id, List<Party_Relationship__c>> getRelatedPartyRelatioships() {
         Map<Id, List<Party_Relationship__c>> relatedpartyRelatioshipMap = new Map<Id, List<Party_Relationship__c>>();
         List <Party_Relationship__c> partyrelationshipList = new List<Party_Relationship__c>();
         partyrelationshipList = [SELECT Id, Name, Applicant__c, Business_Category__c, Controlling_Ownership__c,
                                 Is_Active__c, Is_Primary__c, Related_Party__c, Relation_Start_Date__c,
                                 Relationship_with_Entity__c, Type__c, Loan_Application__c
                                 FROM Party_Relationship__c 
                                 WHERE Loan_Application__c = :loanApplicationId AND Is_Active__c = TRUE
                                 WITH SYSTEM_MODE];
         for(Party_Relationship__c partyRelationRec : partyrelationshipList){
             if(relatedpartyRelatioshipMap.containsKey(partyRelationRec.Related_Party__c)){
                 relatedpartyRelatioshipMap.get(partyRelationRec.Related_Party__c).add(partyRelationRec);
             } else {
                 relatedpartyRelatioshipMap.put(partyRelationRec.Related_Party__c, new List<Party_Relationship__c>{partyRelationRec});
             }
         }
         return relatedpartyRelatioshipMap;
     }

    /**
     * @description class to return the BFE vertical value to be sent to finnone as per MT-17214
     * @author Neha Nagpure | 15-07-2026  MT-17214
     * @param beCode
     * @return String
     **/
    public Static String getBusinessVerticalForBFE(String beCode){
        String result = GlobalConstants.VERTICAL_BFE;
        String workContract = [SELECT Work_Contract__c FROM User_Branch__c WHERE SAP_ID__c =: beCode Limit 1].Work_Contract__c;
        List<LMS_Mappings__mdt> lmsMappingMetadataRecords = [SELECT Value__c FROM LMS_Mappings__mdt WHERE Module__c =: GlobalConstants.VERTICAL_BFE AND LMS_Field__c = 'BFEvertical' WITH SYSTEM_MODE ];
        for(LMS_Mappings__mdt mdtRec : lmsMappingMetadataRecords){
            if(workContract.endsWith(mdtRec.Value__c.right(2))){
                result = mdtRec.Value__c; // if th work contract is EFES-FD => returns FD, if it is EFES-SD => returns SD, if any other value, thenm returs as is
                break;
            }
        }
        return result;
    }

    /**
     * @description Wrapper class to hold payout details for Dealer and Broker based on Finnone mapping
     * @author Deepesh Bansal | 17-11-2025
     **/
    public class DealerBrokerPayoutDetails {
        public String payoutType; // Payout Type: Dealer, Broker, or BOTH
        public String dealerCode; // Dealer Code (null if Broker only)
        public Decimal payoutAmount; // Dealer payout including ploughback (0 if Broker only)
        public Decimal ploughBack; // Dealer ploughback (0 if Broker only)
        public String brokerCode; // Broker Code (null if Dealer only)
        public Decimal brokerPayout; // Broker Payout - Broker Ploughback (null if Dealer only, for MIS tracking in Broker scenario)
        public Decimal netPayout; // Net payout based on payout type
    }
     
    /**
     * @description DO details wrapper for Personal Loan (PL) journey.
     **/
    public class LMSPLDORequestDetails {
        public String Business_Vertical;
        public String Business_Sector;
        public String Parent_Loan_Account_Number;//added as PL-2055
        public String child_contract_number;//added as PL-2055
        public String businessExecutive;//added as PL-2055
        public LMSPLDORequestDetails(LMSDynamicRequestParameters reqParameters) {
            this.Business_Vertical = reqParameters.businessVertical;
            this.Business_Sector   = reqParameters.businessSector;
            this.Parent_Loan_Account_Number = reqParameters.Parent_Loan_Account_Number;//added as PL-2055
            this.child_contract_number   = reqParameters.child_contract_number;//added as PL-2055
            this.businessExecutive = reqParameters.beCode;//added as PL-2055
            
        }
    }
}