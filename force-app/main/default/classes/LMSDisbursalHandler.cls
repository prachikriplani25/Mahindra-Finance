/**
 * @description       : This is the class for Dibursal API
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 07-11-2024
 * @last modified by  : Krishna Chandra Talluri
 **/
public with sharing class LMSDisbursalHandler extends IntegrationHandler {
    Id loanApplicationId; // Stores the loan application Id
    String uuidValue; // Stores the reference number 
    Opportunity opp; // Stores the Opportunity instance
    Loan_Asset__c loanAsset;
    public final String TA_ADJUSTMENT ='TA adjustment';
    public final String DEALER ='Dealer';
    String bpType;
    String bpName;
    Applicant__c disbursingApplicant;
    Applicant__c primaryApplicant;
    Repayment_Detail__c rd; // Stores the Repayment Detail Instance 
    list<Disbursement_Banking_Detail__c> disbursementBankingDetailsList =new list<Disbursement_Banking_Detail__c>();
    List<Parent_Child_Contract_Detail__c> allParentAndChildContracts = new List<Parent_Child_Contract_Detail__c>();
    // Added as part of MT-14462 story
    List<Add_On_Product__c> bodyFundingHoldAddOns;
    Map<Id, Disbursement_Banking_Detail__c> addOnBodyFundingDisbursementBankingDetails;
    Boolean hasBodyFundingDisbursal = false;
    LMSService lmsServiceClass;
    Date doDate = Date.today();
    String disbursalDate = DateTime.newInstanceGMT(doDate.year(), doDate.month(), doDate.day()).format('dd/MM/yyyy');
    //This is added to Related the callout with Related Loan Application
    Id relatedLoanApplicationId;
    List<Related_Loan_Application__c> relatedLoanApplicationList;
    Decimal totalDeductibleChargeAmount;
    Boolean isDealerSubventionExists = false;

    
    /**
     * @description Constructor of class
     * @author Rohit Goel | 25-10-2023 
     * @param loanApplication 
     **/
    public LMSDisbursalHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
        this.lmsServiceClass = new LMSService(loanApplicationId);
    }

    /**
     * @description Constructor of class for Related loan applications
     * @author Deepesh Bansal | 15-01-2026 
     * @param loanApplication 
     **/
    public LMSDisbursalHandler(Id loanApplication, Id relatedLoanApplicationId) {
        this.loanApplicationId = loanApplication;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
        if(relatedLoanApplicationId != null){
            String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
            relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
            this.lmsServiceClass = new LMSService(loanApplicationId, relatedLoanApplicationList);
        } else{
            this.lmsServiceClass = new LMSService(loanApplicationId);
        }
    }

    /**
     * @description Get Metadata value for given instance
     * @author Rohit Goel | 25-10-2023 
     * @param instanceName 
     * @return String 
     **/
    private String getMetadataValue(String instanceName) {
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        String instance = instanceName.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
    /**
     * @description Method to generate the data
     * @author Rohit Goel | 25-10-2023 
     * @param ; 
     * @return LMSDisbursalWrapper 
     **/
    private String dataGenerator() {

        populateRequiredData();

        isDealerSubventionExists = getOpportunityInfo().Dealer_Subvention__c != null && getOpportunityInfo().Dealer_Subvention__c > 0 ;

        LMSDisbursalWrapper lmsWrapper = new LMSDisbursalWrapper();
        lmsWrapper.productProcessor = getMetadataValue('Product_Processor'); // 
        lmsWrapper.requestReferenceNumber = uuidValue; // 
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            lmsWrapper.applicationId = relatedLoanApplicationList[0]?.Loan_Account_Number__c;
        } else{
            lmsWrapper.applicationId = getOpportunityInfo()?.Application_Number__c;
        }

        // Added as part of MT-14462 story
        hasBodyFundingDisbursal = lmsServiceClass.hasBodyFundingDisbursal();
        bodyFundingHoldAddOns = hasBodyFundingDisbursal ? lmsServiceClass.getBodyFundingHoldAddOnProducts() : new List<Add_On_Product__c>();

        String operationType = hasBodyFundingDisbursal && bodyFundingHoldAddOns[0].Hold_Disbursement__c == GlobalConstants.YES 
                                ? getMetadataValue('Operation_Type_C') : getMetadataValue('Operation_Type');
        lmsWrapper.operationType = operationType;

        lmsWrapper.allowDeletionOfExistingEntry = lmsServiceClass.isInternalBTApplicationFlow ? false : true;
        lmsWrapper.disbursalOperation = getDisbursalOperation();

        List<LMSDisbursalWrapper.DisbursalEntry> disbursalEntryList = new List <LMSDisbursalWrapper.DisbursalEntry>();
        
        // First entry: Customer disbursement
        disbursalEntryList.addAll(getDisbursalEntry());

        // If the flow is BCV Body Funding Add-On Flow, then add the Body Funding Add-On Disbursal entries - Added as part of MT-14462 story
        if(hasBodyFundingDisbursal){
            disbursalEntryList.addAll(getBodyFundingAddOnDisbursalEntries());
        }
        
        // If the flow is Internal BT Application Flow, then add the AUTOFIN and Finnone entries
         if(lmsServiceClass.isInternalBTApplicationFlow){

            allParentAndChildContracts = lmsServiceClass.getRelatedParentChildContracts();

            // Second entry: AUTOFIN BT entry (multiple entries based on AUTOFIN contracts)
            disbursalEntryList.addAll(getAutofinBTDisbursalEntry());

             //Finnone BT Disbursal entry (multiple entries based on Finnone contracts)
            disbursalEntryList.addAll(getFinnoneContractClosureDisbursalEntry());
        }

        lmsWrapper.disbursalEntry = disbursalEntryList;
        lmswrapper.chargeReceiptMapping = getChargeReceiptMapping();
        lmsWrapper.receiptDetails = getreceiptDetails();
        // To skip sending the Receipt details in Disbursal API incase of Internal BT
        /*if(getOpportunityInfo()?.Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
            lmsWrapper.receiptDetails = getreceiptDetails();
        }*/
        return JSON.serialize(lmsWrapper);
    }
    /**
    * @description This method is to add charge receipt mapping for all the collectible charges that are added.
    * @author Rohit Goel | 23-01-2024 
    * @return List<LMSDisbursalWrapper.ChargeReceiptMapping> 
    **/
    private List < LMSDisbursalWrapper.ChargeReceiptMapping > getChargeReceiptMapping() {
        List < LMSDisbursalWrapper.ChargeReceiptMapping > chargeList = new List < LMSDisbursalWrapper.ChargeReceiptMapping > ();
        List < String > collectibleChargeId = new List < String > ();
        // Integer entryNoForAdjustment = lmsServiceClass.isInternalBTApplicationFlow ? 1 :null;
        for (Loan_Charge_Payment__c lc: [SELECT Id, Amount__c,IHM_Receipt__r.Receipt_Id__c, Loan_Charge__r.Charge_Amount__c,Loan_Charge__c, Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c, IHM_Receipt__r.Receipt_Number__c from Loan_Charge_Payment__c 
                                         where Loan_Charge__r.Charge_Amount__c > 0 AND 
                                         IHM_Receipt__r.Loan__c =: loanApplicationId AND IHM_Receipt__r.Related_Loan_Application__c =: relatedLoanApplicationId
                                         and IHM_Receipt__r.Type__c =:GlobalConstants.CREDIT WITH SYSTEM_MODE]) {
            LMSDisbursalWrapper.ChargeReceiptMapping charge = new LMSDisbursalWrapper.ChargeReceiptMapping();
            charge.chargeId = (lc.Loan_Charge__r?.Loan_Charge_Master__r?.Charge_Id__c); //Q 
            charge.isAdjustable = false;
            //charge.receiptReferenceNumber = lc.IHM_Receipt__r.Receipt_Number__c; // disable this
            charge.receiptId = lc.IHM_Receipt__r?.Receipt_Id__c; 
            charge.receivingAmount = lc.Amount__c;
            charge.bpType = '';
            charge.entryNoForAdjustment = null;                             
            collectibleChargeId.add(lc.Loan_Charge__c);
            chargeList.add(charge);
        }
        // Deductible Charges
        for (Loan_Charge__c lc: [SELECT Id, Charge_Amount__c, Loan_Charge_Master__r.Charge_Id__c, Loan_Charge_Master__r.Module_Type__c from Loan_Charge__c where Loan__c =: loanApplicationId AND Related_Loan_Application__c =: relatedLoanApplicationId and Is_Active__c = true and Id NOT IN: collectibleChargeId and Charge_Amount__c > 0 and Loan_Charge_Master__r.Charge_Id__c !=: getMetadataValue('Margin_Amount_Charge_ID') WITH SYSTEM_MODE]) {
            If(lc.Loan_Charge_Master__r.Charge_Id__c != getMetadataValue('TotalPayoutCharge')){
                LMSDisbursalWrapper.ChargeReceiptMapping charge = new LMSDisbursalWrapper.ChargeReceiptMapping();
                charge.chargeId = (lc.Loan_Charge_Master__r?.Charge_Id__c);
                charge.isAdjustable = true;
                // For OEM the charge should be adjusted against dealer only - MT-10327
                charge.bpType = getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OEM && isDealerSubventionExists ? getMetadataValue('BP_Type_Dealer') :
                                getMetadataValue('Disbursal_To_'+getOpportunityInfo()?.Disbursement_To__c); // To get BPType value different than actual Bptype value
                charge.entryNoForAdjustment = null;        
                chargeList.add(charge);
            }  
        }
        // UDBTEY-9271 Adding add on insurance products as deductible charges.
        for(Add_On_Product__c addOn : [SELECT Id,Name,Premium__c,Charge_Id__c from Add_On_Product__c where name In('Mahindra Loan Suraksha','Mahindra Arogya Suraksha') and Add_to_Loan__c  = 'Yes' and Is_Active__c= TRUE   AND Loan__c=:loanApplicationId  WITH SYSTEM_MODE]){
            // UDBTEY - 9755 : We have added the change for different charge Id to be used for different verticals for MAS
            String value =addOn.Charge_Id__c != null ? addOn.Charge_Id__c : getMetadataValue(getOpportunityInfo()?.Sector__c+'_'+addOn.Name);
             if(value !=null){
                LMSDisbursalWrapper.ChargeReceiptMapping charge = new LMSDisbursalWrapper.ChargeReceiptMapping();
                charge.chargeId =(value);
                charge.isAdjustable = true;
                // For OEM the charge should be adjusted against dealer only - MT-10327
                charge.bpType = getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OEM && isDealerSubventionExists  ? 
                                getMetadataValue('BP_Type_Dealer') : getMetadataValue('Disbursal_To_'+getOpportunityInfo()?.Disbursement_To__c);// To get BPType value different than actual Bptype value
                charge.entryNoForAdjustment = null;
                chargeList.add(charge);
             }else{
                 throw new GenericException('Charge code not configured.',true);
             }
         }
         Repayment_Detail__c rd = getRepaymentDetailInfo();
         // Added to send fpId incase of Interest Charge Type is Charge separately
         if(rd!=null && rd.Interest_Charge_Type__c == GlobalConstants.INTRST_CHARG_SEPARATELY){
            LMSDisbursalWrapper.ChargeReceiptMapping charge = new LMSDisbursalWrapper.ChargeReceiptMapping();
            charge.fpId = getMetadataValue('FP_Deductible_Charge_Id');
            charge.isAdjustable = true;
            // For OEM the charge should be adjusted against dealer only - MT-10327
            charge.bpType = getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OEM  && isDealerSubventionExists ? 
                                getMetadataValue('BP_Type_Dealer') : getMetadataValue('Disbursal_To_'+getOpportunityInfo()?.Disbursement_To__c);// To get BPType value different than actual Bptype value
            charge.entryNoForAdjustment = null;
            chargeList.add(charge);
         }

        return chargeList;
    }

    /**
     * @description Returns total deductible charge amount (charges NOT tied to loan charge payment).
     * Excludes collectible charges (those with Loan_Charge_Payment__c) and includes remaining charges.
     * @author Abdul Hussain
     * @return Decimal Total deductible charge amount
     **/
    private Decimal getTotalDeductibleChargeAmount() {

        List<Id> collectibleChargeIds = new List<Id>();
        for (Loan_Charge_Payment__c lcp : [SELECT Loan_Charge__c FROM Loan_Charge_Payment__c
                WHERE Loan_Charge__r.Charge_Amount__c > 0
                AND IHM_Receipt__r.Loan__c = :loanApplicationId
                AND IHM_Receipt__r.Related_Loan_Application__c = :relatedLoanApplicationId
                AND IHM_Receipt__r.Type__c = :GlobalConstants.CREDIT WITH SYSTEM_MODE]) {
            collectibleChargeIds.add(lcp.Loan_Charge__c);
        }

        Decimal totalDeductibleAmount = 0;
        String marginChargeId = getMetadataValue('Margin_Amount_Charge_ID');
        String totalPayoutCharge = getMetadataValue('TotalPayoutCharge');

        List<Loan_Charge__c> deductibleCharges;
            deductibleCharges = [SELECT Id, Charge_Amount__c, Loan_Charge_Master__r.Charge_Id__c FROM Loan_Charge__c
                    WHERE Loan__c = :loanApplicationId AND Related_Loan_Application__c = :relatedLoanApplicationId
                    AND Is_Active__c = true AND Id NOT IN :collectibleChargeIds AND Charge_Amount__c > 0
                    AND Loan_Charge_Master__r.Charge_Id__c != :marginChargeId WITH SYSTEM_MODE];

        for (Loan_Charge__c lc : deductibleCharges) {
            if (lc.Loan_Charge_Master__r?.Charge_Id__c != totalPayoutCharge) {
                totalDeductibleAmount += (lc.Charge_Amount__c != null ? lc.Charge_Amount__c : 0);
            }
        }

    
        for (Add_On_Product__c addOn : [SELECT Premium__c FROM Add_On_Product__c
                WHERE Name IN ('Mahindra Loan Suraksha', 'Mahindra Arogya Suraksha')
                AND Add_to_Loan__c = 'Yes' AND Is_Active__c = TRUE AND Loan__c = :loanApplicationId WITH SYSTEM_MODE]) {
            totalDeductibleAmount += (addOn.Premium__c != null ? addOn.Premium__c : 0);
        }

        totalDeductibleChargeAmount = totalDeductibleAmount;
        return totalDeductibleChargeAmount;
    }

    /**
     * @description Method to generate disbursal operation
     * @author Rohit Goel | 25-10-2023 
     * @return LMSDisbursalWrapper.DisbursalOperation 
     **/
    public LMSDisbursalWrapper.DisbursalOperation getDisbursalOperation() {
        LMSDisbursalWrapper.DisbursalOperation disbursalOperation = new LMSDisbursalWrapper.DisbursalOperation();
        // disbursalOperation.principalRecoveryFlag  = null;
        // disbursalOperation.startprincipalRecoveryOn = null;
        disbursalOperation.disbursalRemarks = getOpportunityInfo()?.BE_Disbursement_Remarks__c;
        // Added as part of MT-14462 story
        if (hasBodyFundingDisbursal) {
            String principalRecoveryFlag = getMetadataValue('PrincipalRecoveryStartImmediately');
            disbursalOperation.principalRecoveryFlag = String.isNotBlank(principalRecoveryFlag) ? Integer.valueOf(principalRecoveryFlag) : null;

            // Date firstEMIDate = getRepaymentDetailInfo()?.First_EMI_Date__c;
            // disbursalOperation.startPrincipalRecoveryOn = firstEMIDate != null ? Datetime.newInstance(firstEMIDate.year(), firstEMIDate.month(), firstEMIDate.day()).format('dd/MM/yyyy') : null;

            disbursalOperation.startPrincipalRecoveryOn = disbursalDate;

            disbursalOperation.principalRecoveryAccountType = getMetadataValue('PrincipalRecoveryDisbursedAmountAccType');
        }
        return disbursalOperation;
    }
    
    /**
     * @description Method to generate payee details
     * @author Rohit Goel | 25-10-2023 
     * @return List<LMSDisbursalWrapper.PayeeDetails> 
     **/
    public List < LMSDisbursalWrapper.PayeeDetails > getPayeeDetails() {
        Double amount =0.0;
        Decimal payeeAmount;
        Decimal netDisbursalAmount;
        for(add_on_product__c addOn : [SELECT Id,Name,Product__c,Product_Id__c,add_on_asset_cost__c,add_on_funding_amount__c,Premium__c from add_on_product__c where Add_to_Loan__c  = 'Yes' and Is_Active__c= TRUE AND Loan__c=:loanApplicationId AND Product__c !=null  WITH SYSTEM_MODE ]){
            amount+=addOn.add_on_funding_amount__c;
        }
        List<LMSDisbursalWrapper.PayeeDetails> lstPayee = new List<LMSDisbursalWrapper.PayeeDetails>();
        LMSDisbursalWrapper.PayeeDetails payee = new LMSDisbursalWrapper.PayeeDetails();
        payee.bpType = getBpType(); // 'Dealer_Supplier';// getOpportunityInfo()?.Disbursement_To__c; // TODO issue this needs to be Dealer_Supplier
        payee.bpName = getBpName(); // Q  Should come to  // '7645'; 
        if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.CO_APPLICANT){
            if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                payee.customerId = relatedLoanApplicationList[0]?.Co_Applicant_LMS_Customer_Number__c;
            } else{
                payee.customerId = disbursingApplicant?.LMS_Customer_Number__c;
            }
        }
        if(getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.SELLER ||getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.BROKER ||getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.OTHERS||getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.FINANCIER){
            payee.otherCustomerType =(getOpportunityInfo().Disbursement_To__c ==GlobalConstants.OTHERS ||getOpportunityInfo().Disbursement_To__c ==GlobalConstants.FINANCIER) ?getMetadataValue('BP_Type_Others') :getOpportunityInfo()?.Disbursement_To__c.toUpperCase();
            payee.otherPayeeName = getDisbursementBankingDetails()[0].Account_Holder_Name__c;
        }
        Boolean isHoldPayment = lmsServiceClass.getDisbursementHoldStatus(getOpportunityInfo());
        //payeeAmount = getOpportunityInfo()?.Sanctioned_Loan_Amount__c - amount;// Removed the logic of deducting the addon asset from the sanction amount MT-4692.
       	payeeAmount = getOpportunityInfo()?.Sanctioned_Loan_Amount__c;
        netDisbursalAmount = getOpportunityInfo()?.Net_Disbursement_Amount__c;
        // To deduct the parent closure amount from the actual disbursal amount
        if(lmsServiceClass.isInternalBTApplicationFlow){
            payeeAmount =  payeeAmount - getOpportunityInfo()?.Parent_Contract_Total_Closure_Value__c;
            netDisbursalAmount = netDisbursalAmount - getOpportunityInfo()?.Parent_Contract_Total_Closure_Value__c;
        }

        // If the flow is BCV Body Funding Add-On Flow, then deduct the Add-On Funding Amount from the disbursal amount - Added as part of MT-14462 story
         if(hasBodyFundingDisbursal){
            payeeAmount =  payeeAmount - bodyFundingHoldAddOns[0]?.Add_On_Funding_Amount__c;
            netDisbursalAmount = netDisbursalAmount - bodyFundingHoldAddOns[0]?.Add_On_Funding_Amount__c;
        }
        Boolean isFullDisbursementHold = getOpportunityInfo()?.Hold_Disbursement_Type__c == GlobalConstants.PERCENT_HOLD_DISB_TYPE && getOpportunityInfo()?.Hold_Disbursement_Percentage__c == 100;
        if(getOpportunityInfo()?.Hold_Disbursement__c == GlobalConstants.YES){
             // Added to handle the 100% disbursement hold
           if(isFullDisbursementHold){
             payee.paymentAmount = String.valueOf(payeeAmount);
             netDisbursalAmount =  netDisbursalAmount;
           }else{
             payee.paymentAmount = String.valueOf(payeeAmount-getOpportunityInfo()?.Hold_Disbursement_Amount__c);
             netDisbursalAmount = netDisbursalAmount - getOpportunityInfo()?.Hold_Disbursement_Amount__c;
           }
        }
        else{
            payee.paymentAmount = String.valueOf(payeeAmount); // TODO changed due to margin collectible Net_Disbursement_Amount__c
        }
        //payee.paymentAmount = String.valueOf(getOpportunityInfo()?.Sanctioned_Loan_Amount__c - amount); // TODO changed due to margin collectible Net_Disbursement_Amount__c
        //payee.paymentDetails = getPaymentDetails(Double.valueOf(payee.paymentAmount));
        payee.paymentDetails = getPaymentDetails(Double.valueOf(netDisbursalAmount));
        payee.creditDays = getOpportunityInfo()?.Credit_Days__c > 0 ? Integer.Valueof(getOpportunityInfo()?.Credit_Days__c) : 0 ; // Q Check if we can send request without this information
        payee.paymentMode = getMetadataValue('Payment_Mode');
        // updated condition to handle 100% hold disbursement
        if(isHoldPayment || isFullDisbursementHold){
            payee.paymentDetails.ignoreForPayment = getOpportunityInfo()?.Credit_Days__c > 0 ? false : true ;
        }
        if(Integer.valueOf(payee.paymentAmount)  > 0 ){
            lstPayee.add(payee);
        }
        //Removed the logic as a part of MT-4692.
        /*if(amount > 0 ){
            LMSDisbursalWrapper.PayeeDetails addOnPayee = getAddOnPayment(amount);
            addOnPayee.paymentDetails.ignoreForPayment = isHoldPayment;
            addOnPayee.otherCustomerType = payee.otherCustomerType;
            addOnPayee.otherPayeeName = payee.otherPayeeName;
            lstPayee.add(addOnPayee);
        }*/

        // updated condition to handle 100% hold disbursement to skip the hold disbursement as entire entry will be on hold
        if(getOpportunityInfo()?.Hold_Disbursement__c == GlobalConstants.YES && !isFullDisbursementHold){
            LMSDisbursalWrapper.PayeeDetails disbursalHoldDetails = getDisbursalHoldPayment(Integer.valueOf((getOpportunityInfo().Hold_Disbursement_Amount__c)));
            disbursalHoldDetails.otherCustomerType = payee.otherCustomerType;
            disbursalHoldDetails.otherPayeeName = payee.otherPayeeName;
            lstPayee.add(disbursalHoldDetails);
        }
        // return new List < LMSDisbursalWrapper.PayeeDetails > {
        //     payee
        // };
        // TO sort only if there is no hold disbursement as discussed with LMS team
        if(lstPayee.size()>1 && getOpportunityInfo()?.Hold_Disbursement__c != GlobalConstants.YES && !isHoldPayment ){
            return lmsServiceClass.sortPayeeDetails(lstPayee);
        }
        else{
            return lstPayee;
        }
    }
    /**
     * @description Method to generate OEM payee details
     * @author Krishna Chandra Talluri | 30-10-2025 
     * @return List<LMSDisbursalWrapper.PayeeDetails> 
     **/
    public List < LMSDisbursalWrapper.PayeeDetails > getOEMPayeeDetails() {
        Double amount =0.0;
        Decimal payeeAmount;
        Decimal netDisbursalAmount;
       
        List<LMSDisbursalWrapper.PayeeDetails> lstPayee = new List<LMSDisbursalWrapper.PayeeDetails>();
        LMSDisbursalWrapper.PayeeDetails payee = new LMSDisbursalWrapper.PayeeDetails();
        payee.bpType = getBpType(); // 'Dealer_Supplier';// getOpportunityInfo()?.Disbursement_To__c; // TODO issue this needs to be Dealer_Supplier
        payee.bpName = getBpName(); // Q  Should come to  // '7645';
       
        Boolean isHoldPayment = lmsServiceClass.getDisbursementHoldStatus(getOpportunityInfo());
        //payeeAmount = getOpportunityInfo()?.Sanctioned_Loan_Amount__c - amount;// Removed the logic of deducting the addon asset from the sanction amount MT-4692.
       	payeeAmount = getOpportunityInfo()?.Sanctioned_Loan_Amount__c - totalDeductibleChargeAmount ;
        // To send the payment mode based on netdisbursement amount
        netDisbursalAmount = getOpportunityInfo()?.Net_Disbursement_Amount__c;
        // To deduct the parent closure amount from the actual disbursal amount
        if(lmsServiceClass.isInternalBTApplicationFlow){
            payeeAmount =  payeeAmount - getOpportunityInfo()?.Parent_Contract_Total_Closure_Value__c;
            netDisbursalAmount = netDisbursalAmount - getOpportunityInfo()?.Parent_Contract_Total_Closure_Value__c;
        }

        // If the flow is BCV Body Funding Add-On Flow, then deduct the Add-On Funding Amount from the disbursal amount
        if(hasBodyFundingDisbursal){
            payeeAmount =  payeeAmount - bodyFundingHoldAddOns[0]?.Add_On_Funding_Amount__c;
            netDisbursalAmount = netDisbursalAmount - bodyFundingHoldAddOns[0]?.Add_On_Funding_Amount__c;
        }
        Boolean isFullDisbursementHold = getOpportunityInfo()?.Hold_Disbursement_Type__c == GlobalConstants.PERCENT_HOLD_DISB_TYPE && getOpportunityInfo()?.Hold_Disbursement_Percentage__c == 100;

        if(getOpportunityInfo()?.Hold_Disbursement__c == GlobalConstants.YES ){
            // Added to handle the 100% disbursement hold
           if(isFullDisbursementHold){
             payee.paymentAmount = String.valueOf(payeeAmount);
             netDisbursalAmount =  netDisbursalAmount;
           }else{
             payee.paymentAmount = String.valueOf(payeeAmount-getOpportunityInfo()?.Hold_Disbursement_Amount__c);
             netDisbursalAmount = netDisbursalAmount - getOpportunityInfo()?.Hold_Disbursement_Amount__c;
           }
        }
        else{
            payee.paymentAmount = String.valueOf(payeeAmount); // TODO changed due to margin collectible Net_Disbursement_Amount__c
        }
       
    
        payee.paymentDetails = getPaymentDetails(Double.valueOf(netDisbursalAmount));
        payee.creditDays = getOpportunityInfo()?.Credit_Days__c > 0 ? Integer.Valueof(getOpportunityInfo()?.Credit_Days__c) : 0 ; // Q Check if we can send request without this information
        payee.paymentMode = getMetadataValue('Payment_Mode');
        // updated condition to handle 100% hold disbursement
        if(isHoldPayment || isFullDisbursementHold){
            payee.paymentDetails.ignoreForPayment = getOpportunityInfo()?.Credit_Days__c > 0 ? false : true ;
        }
        if(Integer.valueOf(payee.paymentAmount)  > 0 ){
            lstPayee.add(payee);
        }

        // updated condition to handle 100% hold disbursement to skip the hold disbursement as entire entry will be on hold
        if(getOpportunityInfo()?.Hold_Disbursement__c == GlobalConstants.YES && !isFullDisbursementHold){
            LMSDisbursalWrapper.PayeeDetails disbursalHoldDetails = getDisbursalHoldPayment(Integer.valueOf((getOpportunityInfo().Hold_Disbursement_Amount__c)));
            disbursalHoldDetails.otherCustomerType = payee.otherCustomerType;
            disbursalHoldDetails.otherPayeeName = payee.otherPayeeName;
            lstPayee.add(disbursalHoldDetails);
        }

        // TO sort only if there is no hold disbursement as discussed with LMS team
        if(lstPayee.size()>1 && getOpportunityInfo()?.Hold_Disbursement__c != GlobalConstants.YES && !isHoldPayment ){
            return lmsServiceClass.sortPayeeDetails(lstPayee);
        }
        else{
            return lstPayee;
        }

    }
    /**
     * @description Method to generate add on payment
     * @author Rohit Goel | 25-10-2023 
     * @return List<LMSDisbursalWrapper.DisbursalEntry> 
     *
    public LMSDisbursalWrapper.PayeeDetails getAddOnPayment(Double amount){
        LMSDisbursalWrapper.PayeeDetails addOnPayee = new LMSDisbursalWrapper.PayeeDetails();
        addOnPayee.bpType = getBpType(); // 'Dealer_Supplier';// getOpportunityInfo()?.Disbursement_To__c; // TODO issue this needs to be Dealer_Supplier
        addOnPayee.bpName = getBpName(); // Q  Should come to  // '7645'; 
        addOnPayee.paymentAmount = String.valueOf(amount);
        addOnPayee.paymentDetails = getPaymentDetails(amount);
        addOnPayee.creditDays = Integer.Valueof(getOpportunityInfo()?.Credit_Days__c); // Q Check if we can send request without this information
        addOnPayee.paymentMode = getMetadataValue('Payment_Mode');
        return addOnPayee;
    }*/
    public LMSDisbursalWrapper.PayeeDetails getDisbursalHoldPayment(Integer holdAmount){
        LMSDisbursalWrapper.PayeeDetails disbursalHoldDetails = new LMSDisbursalWrapper.PayeeDetails();
        disbursalHoldDetails.bpType = getBpType();
        disbursalHoldDetails.bpName = getBpName();
        disbursalHoldDetails.paymentAmount =String.valueOf(holdAmount);
        disbursalHoldDetails.paymentDetails =getPaymentDetails(holdAmount);
        disbursalHoldDetails.paymentMode =getMetadataValue('Payment_Mode');
        if(getOpportunityInfo()?.Credit_Days__c > 0){
            disbursalHoldDetails.creditDays = (Integer) getOpportunityInfo()?.Credit_Days__c;
        }
        else{
            disbursalHoldDetails.paymentDetails.ignoreForPayment =true;
            disbursalHoldDetails.creditDays = 0;
        }
        return disbursalHoldDetails;
    }
    /**
     * @description Method to generate OEM payee details
     * @author Krishna Chandra Talluri | 04-11-2025 
     * @return LMSDisbursalWrapper.PayeeDetails 
     **/
    public LMSDisbursalWrapper.PayeeDetails getDealerPayeeEntry(){
        LMSDisbursalWrapper.PayeeDetails dealerPayeeDetails = new LMSDisbursalWrapper.PayeeDetails();
        List<Bank_Branch_Master__c> bankMaster = new List<Bank_Branch_Master__c>();
        dealerPayeeDetails.bpType = getMetadataValue('BP_Type_Dealer');
        dealerPayeeDetails.bpName = getLoanAsset()?.Dealer_Broker_Name__r?.Dealer_Code__c;
		dealerPayeeDetails.paymentAmount = String.valueof(totalDeductibleChargeAmount);
        dealerPayeeDetails.paymentMode = getMetadataValue('Payment_Mode');
        dealerPayeeDetails.creditDays = getOpportunityInfo()?.Credit_Days__c > 0 ? Integer.Valueof(getOpportunityInfo()?.Credit_Days__c) : 0 ; 
        dealerPayeeDetails.paymentDetails = new LMSDisbursalWrapper.PaymentDetails();
        if(Decimal.valueOf(dealerPayeeDetails.paymentAmount) < Decimal.valueOf(getMetadataValue('RTGS_Payment_Mode'))){
            dealerPayeeDetails.paymentDetails.subPaymentMode = getMetadataValue('Sub_Payment_NEFT');
        }
        else{
            dealerPayeeDetails.paymentDetails.subPaymentMode = getMetadataValue('Sub_Payment_RTGS');
        }
        dealerPayeeDetails.paymentDetails.ignoreForPayment = false;
		dealerPayeeDetails.paymentDetails.dealingBankAccountNumber =getDealingBankDetails(getOpportunityInfo()?.Disbursement_Type__c).Dealing_Bank_Account_Number__c;
        dealerPayeeDetails.paymentDetails.dealingBankAccountName =getDealingBankDetails(getOpportunityInfo()?.Disbursement_Type__c).Dealing_Bank_Account_Name__c;
        dealerPayeeDetails.paymentDetails.ifscCode = getLoanAsset()?.Dealer_Broker_Name__r.IFSC_Code__c;
        // Checkign if account record has ifsc code present 
        if(String.isBlank(dealerPayeeDetails.paymentDetails.ifscCode)){
                        throw new GenericException('No IFSC Code on Dealer',true);
                    }
                    bankMaster = getBankMaster(dealerPayeeDetails.paymentDetails.ifscCode);
                    if(bankMaster.size()==0){
                        throw new GenericException('No Bank record found for IFSC Code',true);
                    }
                    dealerPayeeDetails.paymentDetails.branchCode = bankMaster[0]?.Branch_Code__c; // getOpportunityInfo()?.Disbursement_To__c == DEALER ? getLoanAsset()?.Dealer_Broker_Name__r.Bank_Branch_Name__c  : manufacturer[0]?.Bank_Branch_Name__c;
                    dealerPayeeDetails.paymentDetails.bankCode =  bankMaster[0]?.Bank_Group__c;   // getOpportunityInfo()?.Disbursement_To__c == DEALER ? getLoanAsset()?.Dealer_Broker_Name__r.Bank_Name__c  : manufacturer[0]?.Bank_Name__c;
                    dealerPayeeDetails.paymentDetails.accountNumber = getLoanAsset()?.Dealer_Broker_Name__r.Account_No__c;
                    dealerPayeeDetails.paymentDetails.beneficiaryName = getLoanAsset()?.Dealer_Broker_Name__r.Name;
                    dealerPayeeDetails.paymentDetails.beneficiaryAccountType ='SavingAccount';            
        return dealerPayeeDetails;
    }
    /**
     * @description Method to generate disbursal entry 
     * @author Rohit Goel | 25-10-2023 
     * @return List<LMSDisbursalWrapper.DisbursalEntry> 
     **/
    public List < LMSDisbursalWrapper.DisbursalEntry > getDisbursalEntry() {
        LMSDisbursalWrapper.DisbursalEntry de = new LMSDisbursalWrapper.DisbursalEntry();
        Decimal disbursalAmount = getOpportunityInfo()?.Sanctioned_Loan_Amount__c;
        if(lmsServiceClass.isInternalBTApplicationFlow){
            disbursalAmount =  disbursalAmount - getOpportunityInfo()?.Parent_Contract_Total_Closure_Value__c;
        }
        // If the flow is BCV Body Funding Add-On Flow, then deduct the Add-On Funding Amount from the disbursal amount
        if(hasBodyFundingDisbursal){
            disbursalAmount = disbursalAmount - bodyFundingHoldAddOns[0]?.Add_On_Funding_Amount__c;
        }

        de.disbursalAmount = String.valueOf(disbursalAmount); // TODO 
        //de.disbursalDate = getOpportunityInfo()?.DO_Issuance_Date__c.format('dd/MM/yyyy') ;
        /*Date doDate = Date.today();
        DateTime convertedDateTime = DateTime.newInstanceGMT(doDate.year(), doDate.month(), doDate.day());
        String formattedDate = convertedDateTime.format('dd/MM/yyyy');*/
        de.disbursalDate = disbursalDate;
        //de.payeeDetails = getPayeeDetails();
        de.payeeDetails = new List<LMSDisbursalWrapper.PayeeDetails>();
        //Checking whether the type on loan application is PL or not and populating the Payee
        if(lmsServiceClass.isPersonalLoanApplication){
            de.payeeDetails = getPLPayeeDetails();
        }
        else{
        if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OEM && isDealerSubventionExists){
            totalDeductibleChargeAmount = getTotalDeductibleChargeAmount();
            de.payeeDetails.addAll(getOEMPayeeDetails());
            de.payeeDetails.add(getDealerPayeeEntry());
        }
        else{
            de.payeeDetails = getPayeeDetails();
        }
        }
        return new List < LMSDisbursalWrapper.DisbursalEntry > {
            de
        };
    }
    /**
    * @description Adding the receipt Details section
    * @author Rohit Goel | 23-01-2024 
    * @return List<LMSDisbursalWrapper.receiptDetails> 
    **/
    public List < LMSDisbursalWrapper.receiptDetails > getreceiptDetails() {
        List < LMSDisbursalWrapper.receiptDetails > recieptList = new List < LMSDisbursalWrapper.receiptDetails > ();
        String primaryApplicantName = primaryApplicant?.Applicant_Full_Name__c;
        for (IHM_Receipt__c r: [SELECT Id, Receipt_Id__c,Bank_Master__r.Branch_Code__c, Bank_Master__r.Bank_Code__c, Bank_Master__r.MICR_Code__c,Payment_Mode__c, Receipt_Number__c, Total_Receipt_Amount__c, Receipt_Date__c, UTR_number__c, TC_code__c, Drawee_Place__c, Drawee_bank__c from IHM_Receipt__c where Loan__c =: loanApplicationId AND Related_Loan_Application__c =: relatedLoanApplicationId and Type__c =:GlobalConstants.CREDIT  WITH SYSTEM_MODE]) {
            LMSDisbursalWrapper.receiptDetails singleReciept = new LMSDisbursalWrapper.receiptDetails();
            //singleReciept.receiptReferenceNumber = r.Receipt_Number__c; // disable it
            singleReciept.receiptId = r?.Receipt_Id__c;
            singleReciept.paymentMode = r.Payment_Mode__c; 
            singleReciept.recievedFrom = 0; // TODO Always setting primary applicant
            singleReciept.businessPartnerOrApplicantName = primaryApplicantName.normalizeSpace();
            singleReciept.receiptNumber = r.Receipt_Number__c; // 
            singleReciept.receiptDate = String.valueOf(r.Receipt_Date__c.format('dd/MM/yyyy'));
            singleReciept.receiptAmount = r.Total_Receipt_Amount__c;
            //singleReciept.isMicrBased = false;
            // singleReciept.micrCode= r.Bank_Master__r.MICR_Code__c ;// '999919074'; //  Update the mapping
            // singleReciept.bank =r.Bank_Master__r.Bank_Code__c; // r.Drawee_bank__c; //  Get it from Masters !! Branch_Code__c
            // singleReciept.bankBranch = r.Bank_Master__r.Branch_Code__c; // r.Drawee_Place__c; //  Get it from MAsters
            singleReciept.createReceiptFlag = false;
            singleReciept.dealingBankId = getMetadataValue('Use_dev_Id') == 'true' ? Integer.valueOf(getMetadataValue('dealingBankID_Dev')) : Integer.valueOf(getMetadataValue('dealingBankID_SIT')); // 5000000; //dev-> 5200160; //  Priya needs to give us change for this 5201509
            singleReciept.channel = getMetadataValue('channelName');
            singleReciept.instrumentId ='';
            singleReciept.remarks = getOpportunityInfo()?.BE_Disbursement_Remarks__c;
            if (r.Payment_Mode__c == getMetadataValue('Payment_Mode')) {
                // singleReciept.sourceAccountNumber = '1234567890'; //  No field for now defaulting it // As discussed its not optional only for Internal Trasnfer
                singleReciept.fundTransferRefNumber = r.TC_code__c;
                singleReciept.subPaymentModeType = getMetadataValue('Sub_Payment_NEFT'); 
            } else {
                // These fields are required only if payment mode is not Electronic fund transfer
                singleReciept.instrumentNumber = r.UTR_number__c;
                singleReciept.instrumentDate = String.valueOf(r.Receipt_Date__c.format('dd/MM/yyyy'));
                singleReciept.isMicrBased = false;
                //singleReciept.micrCode= r.Bank_Master__r.MICR_Code__c ;// '999919074'; //  Update the mapping
                singleReciept.bank =r.Bank_Master__r.Bank_Code__c; // r.Drawee_bank__c; //  Get it from Masters !! Branch_Code__c
                singleReciept.bankBranch = r.Bank_Master__r.Branch_Code__c; // r.Drawee_Place__c; //  Get it from MAsters
            }
            recieptList.add(singleReciept);
        }
        return recieptList;
    }
    /**
     * @description Method to generate payment details
     * @author Rohit Goel | 25-10-2023 
     * @return LMSDisbursalWrapper.PaymentDetails 
     **/
    public LMSDisbursalWrapper.PaymentDetails getPaymentDetails(Double amount) {
        LMSDisbursalWrapper.PaymentDetails pd = new LMSDisbursalWrapper.PaymentDetails();
        String subPaymentMode ='' ;
        // UDBTEY - 9755 : We are conditionally checking the amount then setting the sub payment mode 
        // rather then using the disbursement mode field as during split entries amount is divided into small parts and we cant use field
        if(amount < Integer.valueOf(getMetadataValue('RTGS_Payment_Mode'))){
            subPaymentMode = getMetadataValue('Sub_Payment_NEFT');
        }
        else{
            subPaymentMode = getMetadataValue('Sub_Payment_RTGS');
        }
        pd.subPaymentMode = getOpportunityInfo()?.Disbursement_Type__c == TA_ADJUSTMENT ? getMetadataValue('Sub_Payment_Internal_Transfer') : subPaymentMode;
        // to populate banking
        if(lmsServiceClass.isPersonalLoanApplication){
			pd = populatePLBankingDetails(pd);
        }
        else{
        pd = populateBankingDetails(pd);
        }
        
        
        pd.ignoreForPayment = false;
        return pd;
    }

    /**
     * @description Returns disbursement banking details keyed by add-on id.
     * @return Map<Id, Disbursement_Banking_Detail__c>
     **/
    private Map<Id, Disbursement_Banking_Detail__c> getAddOnBodyFundingDisbursementBankingDetails() {
        if (addOnBodyFundingDisbursementBankingDetails == null) {
            addOnBodyFundingDisbursementBankingDetails = new Map<Id, Disbursement_Banking_Detail__c>();
            List<Add_On_Product__c> addOns = bodyFundingHoldAddOns;
            if (!addOns.isEmpty()) {
                Set<Id> addOnIds = new Set<Id>();
                for (Add_On_Product__c addOn : addOns) {
                    addOnIds.add(addOn.Id);
                }
                for (Disbursement_Banking_Detail__c detail : [SELECT Id, Add_On_Product__c, Account_Holder_Name__c, Account_No__c,
                                                              Account_Type__c, Bank_branch_name__c, Bank_Name__c, IFSC_CODE__c
                                                              FROM Disbursement_Banking_Detail__c
                                                              WHERE Add_On_Product__c IN :addOnIds AND Is_Active__c = true
                                                              WITH SYSTEM_MODE]) {
                    addOnBodyFundingDisbursementBankingDetails.put(detail.Add_On_Product__c, detail);
                }
            }
        }
        return addOnBodyFundingDisbursementBankingDetails;
    }

    /**
     * @description Builds disbursal entries for body funding add-ons.
     * For TA adjustment, banking details use TA_Ref_No__c and dealer name.
     * When Vendor_Same_as_Dealer__c is Yes, opportunity disbursement banking details are used.
     * @return List<LMSDisbursalWrapper.DisbursalEntry>
     **/
    private List<LMSDisbursalWrapper.DisbursalEntry> getBodyFundingAddOnDisbursalEntries() { 
        List<LMSDisbursalWrapper.DisbursalEntry> entries = new List<LMSDisbursalWrapper.DisbursalEntry>();
        Map<Id, Disbursement_Banking_Detail__c> addOnBodyFundingDisbursementBankingDetailsMap = getAddOnBodyFundingDisbursementBankingDetails();
        for (Add_On_Product__c addOn : bodyFundingHoldAddOns) {
            if (addOn.Add_On_Funding_Amount__c == null || addOn.Add_On_Funding_Amount__c <= 0) {
                continue;
            }
            String resolvedDisbursementType = String.isBlank(addOn.Disbursement_Type__c) ? getOpportunityInfo()?.Disbursement_Type__c : addOn.Disbursement_Type__c;
            Disbursement_Banking_Detail__c bankingDetail = null;
            if (resolvedDisbursementType != TA_ADJUSTMENT) {
                if (addOn.Vendor_Same_as_Dealer__c == GlobalConstants.YES && addOn.Disbursement_To__c == GlobalConstants.DEALER) {
                    List<Disbursement_Banking_Detail__c> oppBankingDetails = getDisbursementBankingDetails();
                    bankingDetail = oppBankingDetails.isEmpty() ? addOnBodyFundingDisbursementBankingDetailsMap.get(addOn.Id) : oppBankingDetails[0];
                } else {
                    bankingDetail = addOnBodyFundingDisbursementBankingDetailsMap.get(addOn.Id);
                }
                if (bankingDetail == null) {
                    throw new GenericException('No Bank record found for Body Funding Add-On', true);
                }
            }
            LMSDisbursalWrapper.DisbursalEntry entry = new LMSDisbursalWrapper.DisbursalEntry();
            entry.disbursalAmount = String.valueOf(addOn.Add_On_Funding_Amount__c);
            entry.disbursalDate = disbursalDate;
            entry.payeeDetails = new List<LMSDisbursalWrapper.PayeeDetails>{
                getBodyFundingAddOnPayee(addOn, bankingDetail)
            };
            entries.add(entry);
        }
        return entries;
    }

    /**
     * @description Builds payee details for a body funding add-on disbursal.
     * @param addOn Body funding add-on record
     * @param bankingDetail Linked disbursement banking detail
     * @return LMSDisbursalWrapper.PayeeDetails
     **/
    private LMSDisbursalWrapper.PayeeDetails getBodyFundingAddOnPayee(Add_On_Product__c addOn, Disbursement_Banking_Detail__c bankingDetail) {
        LMSDisbursalWrapper.PayeeDetails payee = new LMSDisbursalWrapper.PayeeDetails();
        String disbursementTo = addOn.Disbursement_To__c;
        Boolean isSameVendorAsDealerDisbursement =  addOn.Vendor_Same_as_Dealer__c == GlobalConstants.YES  && disbursementTo == GlobalConstants.DEALER ? true : false;
        String bptypeOthers = getMetadataValue('BP_Type_Others');
        bptypeOthers = bptypeOthers.substring(0, 1).toUpperCase() + bptypeOthers.substring(1).toLowerCase();
        payee.bpType = isSameVendorAsDealerDisbursement ?  getBpType() : bptypeOthers;  
        payee.bpName = isSameVendorAsDealerDisbursement ?  getBpName() : getAddOnBpName(disbursementTo, addOn);
        if(!isSameVendorAsDealerDisbursement){
            payee.otherCustomerType = bptypeOthers.toUpperCase();
            payee.otherPayeeName = bankingDetail?.Account_Holder_Name__c;
        }
        if (String.isNotBlank(disbursementTo) && disbursementTo.equalsIgnoreCase(GlobalConstants.CO_APPLICANT)) {
            payee.customerId = addOn.Applicant__r?.LMS_Customer_Number__c; // TODO : Need to check if this is correct
        }
        payee.paymentAmount = String.valueOf(addOn.Add_On_Funding_Amount__c);
        payee.paymentDetails = getBodyFundingAddOnPaymentDetails(addOn, bankingDetail);
        //payee.creditDays = getOpportunityInfo()?.Credit_Days__c > 0 ? Integer.valueOf(getOpportunityInfo()?.Credit_Days__c) : 0;
        payee.paymentMode = getMetadataValue('Payment_Mode');
        return payee;
    }

    /**
     * @description Builds payment details for a body funding add-on disbursal.
     * For TA adjustment, uses TA_Ref_No__c and dealer name.
     * When Vendor_Same_as_Dealer__c is Yes, uses opportunity disbursement banking details.
     * @param addOn Add-on 
     * @param bankingDetail Linked disbursement banking detail (add-on or opportunity when Vendor_Same_as_Dealer__c is Yes)
     * @return LMSDisbursalWrapper.PaymentDetails
     **/
    private LMSDisbursalWrapper.PaymentDetails getBodyFundingAddOnPaymentDetails(Add_On_Product__c addOn, Disbursement_Banking_Detail__c bankingDetail) {
        LMSDisbursalWrapper.PaymentDetails pd = new LMSDisbursalWrapper.PaymentDetails();
        Decimal amount = addOn.Add_On_Funding_Amount__c;
        String resolvedDisbursementType = String.isBlank(addOn.Disbursement_Type__c) ? getOpportunityInfo()?.Disbursement_Type__c : addOn.Disbursement_Type__c;
        
        if (resolvedDisbursementType == TA_ADJUSTMENT) {
            pd.subPaymentMode = getMetadataValue('Sub_Payment_Internal_Transfer');
        } else if (amount < Decimal.valueOf(getMetadataValue('RTGS_Payment_Mode'))) {
            pd.subPaymentMode = getMetadataValue('Sub_Payment_NEFT');
        } else {
            pd.subPaymentMode = getMetadataValue('Sub_Payment_RTGS');
        }

        LMS_Dealing_Banking_Details__mdt dealingBankDetails = getDealingBankDetails(resolvedDisbursementType);
        pd.dealingBankAccountNumber = dealingBankDetails.Dealing_Bank_Account_Number__c;
        pd.dealingBankAccountName = dealingBankDetails.Dealing_Bank_Account_Name__c;

        if (resolvedDisbursementType == TA_ADJUSTMENT) {
            pd.accountNumber =  String.valueOf(addOn.TA_Ref_No__c);
            Boolean isSameVendorAsDealer =  addOn.Vendor_Same_as_Dealer__c == GlobalConstants.YES ? true : false;
            pd.beneficiaryName = isSameVendorAsDealer  ? getLoanAsset()?.Dealer_Broker_Name__r?.Dealer_Code__c
                                        : addOn.Body_Vendor__r?.Name;
            pd.beneficiaryAccountType = 'SavingAccount';
        } else {
            if (bankingDetail == null) {
                throw new GenericException('No Bank record found for Body Funding Add-On', true);
            }
            pd = lmsServiceClass.getDisbursalPaymentDetails(pd, bankingDetail);
            pd.beneficiaryAccountType = pd.beneficiaryAccountType != null ? getMetadataValue(pd.beneficiaryAccountType) != null ? getMetadataValue(pd.beneficiaryAccountType) : getMetadataValue('AccType' + pd.beneficiaryAccountType) != null ? getMetadataValue('AccType' + pd.beneficiaryAccountType) : 'SavingAccount' : 'SavingAccount';
        }
        pd.ignoreForPayment = addOn.Hold_Disbursement__c == GlobalConstants.YES ? true : false; // Credit days logic not applied here which is used for the asset dealer
        
        return pd;
    }

    /**
     * @description Resolves BP type for body funding add-on disbursal.
     * @param disbursementTo Add-on disbursement-to value
     * @return String
     **/
    private String getAddOnBpType(String disbursementTo) {

        String normalized = disbursementTo.trim();
        if (GlobalConstants.SELLER.equalsIgnoreCase(normalized) || GlobalConstants.BROKER.equalsIgnoreCase(normalized) ||
            GlobalConstants.OTHERS.equalsIgnoreCase(normalized) || GlobalConstants.FINANCIER.equalsIgnoreCase(normalized)) {
            String bpTypeOthers = getMetadataValue('BP_Type_Others');
            if (String.isNotBlank(bpTypeOthers)) {
                if (GlobalConstants.OTHERS.equalsIgnoreCase(normalized) || GlobalConstants.FINANCIER.equalsIgnoreCase(normalized)) {
                    return bpTypeOthers.substring(0, 1).toUpperCase() + bpTypeOthers.substring(1).toLowerCase();
                }
                return bpTypeOthers;
            }
        }
        String metadataKey = 'BP_Type_' + normalized;
        return getMetadataValue(metadataKey);
        
    }

    /**
     * @description Resolves BP name for body funding add-on disbursal.
     * @param disbursementTo Add-on disbursement-to value
     * @param addOn Body funding add-on record
     * @return String
     **/
    private String getAddOnBpName(String disbursementTo, Add_On_Product__c addOn) {
        String bpName = '';
        
        if (String.isNotBlank(disbursementTo) && disbursementTo.equalsIgnoreCase(GlobalConstants.DEALER)) {
            Boolean isSameVendorAsDealer =  addOn.Vendor_Same_as_Dealer__c == GlobalConstants.YES ? true : false;
           
            bpName = isSameVendorAsDealer
                ? getLoanAsset()?.Dealer_Broker_Name__r?.Dealer_Code__c
                : addOn.Body_Vendor__r?.Name;
        }
        if (String.isNotBlank(disbursementTo) && (disbursementTo.equalsIgnoreCase(GlobalConstants.APPLICANT) || disbursementTo.equalsIgnoreCase(GlobalConstants.CO_APPLICANT))) {
            Applicant__c applicant = getApplicantBankingDetailByApplicantType(loanApplicationId, disbursementTo, null);
            bpName = applicant?.Applicant_Full_Name__c;
        }
        return bpName;
    }

    /**
     * @description Method to send the request to API and handle the response
     * @author Rohit Goel | 25-10-2023 
     * @return IntegrationUtility.ResponseWrapper 
     **/
    public IntegrationUtility.ResponseWrapper sendDisbursalRequest() {
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        List < Sobject > updateRecords = new List < Sobject > ();
        String successStatus;
        String errorMessage = ''; // RG : Added a common variable to store error message.
        String message = '';
        try {
            try {
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_DISBURSAL_API, relatedLoanApplicationId)[0];
            } catch (Exception e) {
                System.debug(LoggingLevel.INFO,'$1');
                throw new GenericException('Master Record Not found', true);
            }
            if (masterRecord != null) {
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    masterRecord.Integration_Checklists__r[0] :
                    null;
                // We will pass same to unique identifier in the request
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Related_Loan_Application__c = relatedLoanApplicationId,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                LMSDisbursalWrapper.parse(reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                IntegrationUtility utilityInstance = new IntegrationUtility();
                //List<Sobject> updateRecords = new List<Sobject>();
                response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()) {
                    update as system new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                }
                Map < String, String > customerDet = new Map < String, String > ();
                Map < String, Object > result;
                if (response != null) {
                    //try 
                    //{
                    System.debug(LoggingLevel.INFO,'$4 ' + response );
                    result = (Map < String, Object > ) System.JSON.deserializeUntyped(response.response);
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response);
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response.response);
                    List < Object > createdCustomer;
                    if (response != null && response.response != null) {
                        if (response.statusCode == 200) {
                            message = (String) result.get('successMessage');
                            errorMessage = (String) result.get('errorDescription');
                            System.debug(LoggingLevel.Info, 'Success Message -- < ' + errorMessage);
                            //updateRecords.add(new Integration_Checklist__c (id = reqWrapper.checklistRecord.Id, Identifier_Number__c = resParser.applicationNumber));
                            // String disbursalID = result.get('disbursalEntryResponse')[0].get('disbursalReferenceNumber');
                            if (String.isBlank(errorMessage) && !String.isBlank(message)) {
                                List < Object > disbursalSection = (List < Object > ) result.get('disbursalEntryResponse');
                                Map < String, Object > temp = (Map < String, Object > ) disbursalSection[0];
                                System.debug(LoggingLevel.INFO,'@@@ disbursal ID' + temp.get('disbursalReferenceNumber'));
                                Integer disbursalId = (Integer)temp.get('disbursalReferenceNumber');
                                // This decides the status based on the body funding
                                successStatus = hasBodyFundingDisbursal == true ? GlobalConstants.LMS_DISBURSAL_API_INITIATED : GlobalConstants.LMS_DISBURSAL_API_SUCCESSFUL; 
                                if(relatedLoanApplicationId != null){
                                    updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = successStatus, LMS_Disbursal_ID__c = String.valueOf(disbursalId)));
                                } else{
                                    updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = successStatus,Retry_Count__c = 0, Retry_LMS_Integration__c = false, LMS_Disbursal_ID__c = String.valueOf(disbursalId)));
                                }
                            } else {
                                System.debug(LoggingLevel.INFO,'$3');
                                // errorMessage = (String) result.get('errorDescription');
                                errorMessage = 'Disbursal API has failed with status code as ' + response.statusCode + ' and error is ' + (String) result.get('errorDescription');
                                updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                                if(relatedLoanApplicationId != null){
                                    updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_DISBURSAL_API_ERROR));
                                } else{
                                    updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Disbursal API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c != null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                                }
                                throw new GenericException(errorMessage);
                            }
                        } else {
                            System.debug(LoggingLevel.INFO,'$3');
                            //errorMessage = (String) result.get('errorDescription');
                            errorMessage = 'Disbursal API has failed with status code as ' + response.statusCode + ' and error is ' + (String) result.get('message');
                            updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                            if(relatedLoanApplicationId != null){
                                updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_DISBURSAL_API_ERROR));
                            } else{
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Disbursal API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c != null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                            }
                            throw new GenericException(errorMessage);
                        }
                    } 
                }
                if (updateRecords.size() > 0) {
                    update as system updateRecords;
                    System.debug(LoggingLevel.INFO,'@@ records updated  ' + updateRecords);
                }
            }
        } catch (Exception e) {
            if(updateRecords.isEmpty()){
                if(relatedLoanApplicationId != null){
                    updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_DISBURSAL_API_ERROR));
                } else{
                    updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Disbursal API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c != null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                }
            }
            Log.error(e, Log.SeverityType.High);
        } finally {
            Log.saveLogs();
            if (updateRecords.size() > 0) {
                //System.debug('updateRecords ' + JSON.serialize(updateRecords));
                update as system updateRecords;
                System.debug(LoggingLevel.INFO,'@@@ list updated ' + updateRecords);
            }
        }
        return response;
    }
    /**
     * @description This function is part of interface being implemented not used in our scenario.
     * @author Rohit Goel | 06-12-2023 
     * @param recordList 
     * @return List<Object> 
     **/
    public List < Object > generateRequest(List < Object > recordList) {
        return new List < String > ();
    }
    /**
     * @description Method to query opportunity
     * @author Rohit Goel | 25-10-2023 
     * @return Opportunity 
     **/
    private Opportunity getOpportunityInfo() {
        if (opp == null) {
            //try {
                opp = [SELECT Id, Credit_Days__c, Retry_Count__c, Sanctioned_Loan_Amount__c,Application_Number__c, 
                        Net_Disbursement_Amount__c, DO_Issuance_Date__c, Disbursement_To__c, Disbursement_Type__c, 
                        BE_Disbursement_Remarks__c,Disbursement_Mode__c,Sector__c, Hold_Disbursement__c, Hold_Disbursement_Amount__c,
                        Repayment_Account_from__c,Contract_Type__c,Parent_Contract_Number__c, Parent_Contract_Total_Closure_Value__c,
                       	TA_Ref_No__c, Dealer_Subvention__c,Hold_Disbursement_Percentage__c,Hold_Disbursement_Type__c
                        from Opportunity where Id =: loanApplicationId WITH SYSTEM_MODE];
            //} catch (QueryException e) {
              //  throw new GenericException('ER0018', true); // throwing generic exception with error code. 
            //}
        }
        return opp;
    }
    /**
     * @description Method to query loan asset
     * @author Rohit Goel | 25-10-2023 
     * @return Loan_Asset__c 
     **/
    private Loan_Asset__c getLoanAsset() {
        if (loanAsset == null) {
            try {
                List<Loan_Asset__c> loanAssetList = new List<Loan_Asset__c>();
                loanAssetList = [SELECT Id, Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Account_No__c, Dealer_Broker_Name__r.Name, Dealer_Broker_Name__r.Credit_Days_Period__c, Dealer_Broker_Name__r.Beneficiary_Name__c, Dealer_Broker_Name__r.Bank_Name__c, Dealer_Broker_Name__r.Bank_Branch_Name__c, Dealer_Broker_Name__r.IFSC_Code__c, Variant__r.Manufacturer_Code__c, Variant__r.Manufacturer_Name__c FROM Loan_Asset__c where loan__c =: loanApplicationId WITH SYSTEM_MODE LIMIT 1];
                if(loanAssetList.size() > 0 && !loanAssetList.isEmpty()){
                    loanAsset = loanAssetList[0];
                }
            } catch (QueryException e) {
                System.debug(LoggingLevel.INFO,'##' + e.getMessage());
                throw new GenericException('ER0021', true); // throwing generic exception with error code. 
            }
        }
        return loanAsset;
    }
    /**
    * @description Method to query the bank master
    * @author Rohit Goel | 08-02-2024 
    * @param ifscCode 
    * @return List<Bank_Branch_Master__c> 
    **/
    @testVisible
    private List<Bank_Branch_Master__c> getBankMaster(String ifscCode){
         return [SELECT Id,Bank_Group__c, MICR_Code__c,Branch_Code__c, Bank_Code__c from Bank_Branch_Master__c where IFSC_Code__c =:ifscCode WITH SYSTEM_MODE LIMIT 1];
    }

    /**
     * @description Method to get BpType
     * @author Abdul Hussain
     * @return String 
     **/
    private String getBpType() {
        if (bpType == null) {
            if(getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.SELLER ||getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.BROKER ||getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.OTHERS ||getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.FINANCIER){
                //bpType =(getOpportunityInfo().Disbursement_To__c ==GlobalConstants.OTHERS ||getOpportunityInfo().Disbursement_To__c ==GlobalConstants.FINANCIER) ? getMetadataValue('BP_Type_Others').substring(0,1)+getMetadataValue('BP_Type_Others').substring(1).tolowercase() : getMetadataValue('BP_Type_Others');
                bpType = getMetadataValue('BP_Type_Others').substring(0,1)+getMetadataValue('BP_Type_Others').substring(1).tolowercase();
            }
            else{
                 bpType = getMetadataValue('BP_Type_' + getOpportunityInfo()?.Disbursement_To__c);
            }
        }
        return bpType;
    }
    /**
     * @description Method to get BpName
     * @author Abdul Hussain
     * @return String 
     **/
    private String getBpName() {
        if (bpName == null) {
            if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.DEALER){
                bpName = getLoanAsset()?.Dealer_Broker_Name__r?.Dealer_Code__c;
            }
            else if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OEM){
                bpName = getLoanAsset()?.Variant__r?.Manufacturer_Code__c;
            }
            else if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.APPLICANT){
                bpName = disbursingApplicant?.Applicant_Full_Name__c;// always pass the primary applicant name
            }
            else if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.CO_APPLICANT ){
                 bpName = disbursingApplicant?.Applicant_Full_Name__c;
            }
            else if(getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.SELLER ||getOpportunityInfo()?.Disbursement_To__c ==GlobalConstants.BROKER){
                bpName =getDisbursementBankingDetails()[0].Account_Holder_Name__c;
            }
        }
        return bpName;
    }
    /**
     * @description Method to get Disbursement Banking Details
     * @author Krishna Chandra Talluri
     * @return list<Disbursement_Banking_Detail__c> 
     **/
    private list<Disbursement_Banking_Detail__c> getDisbursementBankingDetails(){
        if(disbursementBankingDetailsList.isEmpty()){
            disbursementBankingDetailsList =[Select Id, Loan__c, Account_Holder_Name__c, Account_No__c, Account_Type__c,
                                            Bank_branch_name__c, Bank_Name__c, IFSC_CODE__c FROM Disbursement_Banking_Detail__c
                                            WHERE Loan__c =:loanApplicationId AND Is_Active__c = true and Add_On_Product__c = null];
            
        }
        return disbursementBankingDetailsList;
    }
    /**
     * @description Method to populateBankingDetails
     * @author Abdul Hussain
     * @return String 
     **/
    private LMSDisbursalWrapper.PaymentDetails populateBankingDetails(LMSDisbursalWrapper.PaymentDetails pd) {
        List<Bank_Branch_Master__c> bankMaster = new List<Bank_Branch_Master__c>();
        String manufacturerCode = getLoanAsset()?.Variant__r.Manufacturer_Code__c;
        List < Account > manufacturer = new List<Account>();
     
        /*if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OEM && getOpportunityInfo()?.Disbursement_Type__c != TA_ADJUSTMENT){
            manufacturer = new List < Account > ([SELECT Id, Name, Account_No__c, IFSC_Code__c,Bank_Name__c,Bank_Branch_Name__c,Beneficiary_Name__c from Account where Business_Partner_Code__c =: manufacturerCode WITH SYSTEM_MODE LIMIT 1]);
            if (manufacturer.size() == 0) {
                throw new GenericException('No manufacturer found', true);
            }
        }*/
        pd.dealingBankAccountNumber =getDealingBankDetails(getOpportunityInfo()?.Disbursement_Type__c).Dealing_Bank_Account_Number__c;
        pd.dealingBankAccountName =getDealingBankDetails(getOpportunityInfo()?.Disbursement_Type__c).Dealing_Bank_Account_Name__c;
        
        if(getOpportunityInfo()?.Disbursement_Type__c != TA_ADJUSTMENT){
            /*Checking whether we had a Disbursement banking detail record exists for the loan application,
			if exists we are directly picking the banking details from the disbursement banking detail record*/
            if(getDisbursementBankingDetails().size()>0){
                pd = lmsServiceClass.getDisbursalPaymentDetails(pd,getDisbursementBankingDetails()[0]);
                pd.beneficiaryAccountType = pd.beneficiaryAccountType !=null ?  getMetadataValue(pd.beneficiaryAccountType) != null ? getMetadataValue(pd.beneficiaryAccountType) : getMetadataValue('AccType'+ pd.beneficiaryAccountType) != null ? getMetadataValue('AccType'+ pd.beneficiaryAccountType): 'SavingAccount' : 'SavingAccount';
                //pd.beneficiaryAccountType = pd.beneficiaryAccountType !=null ?  getMetadataValue(pd.beneficiaryAccountType) : 'SavingAccount';
            }
            else{
                if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.APPLICANT || getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.CO_APPLICANT ){
                    Banking_Detail__c applicantBankingDetail = disbursingApplicant.Banking_Details__r !=null ?  disbursingApplicant.Banking_Details__r[0] : null;
                    if(applicantBankingDetail == null){
                        throw new GenericException('No Bank record found for Applicant',true);
                    }
                    pd.ifscCode = applicantBankingDetail.Bank_Branch_Master__r.IFSC_Code__c;
                    pd.branchCode = applicantBankingDetail.Bank_Branch_Master__r.Branch_Code__c;
                    pd.bankCode =  applicantBankingDetail.Bank_Branch_Master__r.Bank_Group__c;  
                    pd.accountNumber =  applicantBankingDetail.Account_Number__c;
                    pd.beneficiaryName =  applicantBankingDetail.Account_Holders_Name__c;
                    pd.beneficiaryAccountType = getMetadataValue(applicantBankingDetail.Account_Type__c) !=null ?  getMetadataValue(applicantBankingDetail.Account_Type__c) : 'SavingAccount';
                }
                else if(getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.SELLER || getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.BROKER || getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OEM ||getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.OTHERS||getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.FINANCIER){
                    //List<Disbursement_Banking_Detail__c>disbursementBankDetailList = getDisbursementBankingDetails();
                    if(getDisbursementBankingDetails().isEmpty()){
                        throw new GenericException('No Bank record found for Seller/Broker/OEM',true);
                    }
                }
                else{
                    //This will be only executed when Disbursement to is Dealer.
                    pd.ifscCode =  getOpportunityInfo()?.Disbursement_To__c == DEALER ? getLoanAsset()?.Dealer_Broker_Name__r.IFSC_Code__c  : manufacturer[0]?.IFSC_Code__c;
                    // Checkign if account record has ifsc code present 
                    if(String.isBlank(pd.ifscCode)){
                        throw new GenericException('No IFSC Code on Dealer',true);
                    }
                    bankMaster = getBankMaster(pd.ifscCode);
                    if(bankMaster.size()==0){
                        throw new GenericException('No Bank record found for IFSC Code',true);
                    }
                    pd.branchCode = bankMaster[0]?.Branch_Code__c; // getOpportunityInfo()?.Disbursement_To__c == DEALER ? getLoanAsset()?.Dealer_Broker_Name__r.Bank_Branch_Name__c  : manufacturer[0]?.Bank_Branch_Name__c;
                    pd.bankCode =  bankMaster[0]?.Bank_Group__c;   // getOpportunityInfo()?.Disbursement_To__c == DEALER ? getLoanAsset()?.Dealer_Broker_Name__r.Bank_Name__c  : manufacturer[0]?.Bank_Name__c;
                    pd.accountNumber = getLoanAsset()?.Dealer_Broker_Name__r.Account_No__c;
                    pd.beneficiaryName = getLoanAsset()?.Dealer_Broker_Name__r.Name;
                    pd.beneficiaryAccountType ='SavingAccount';
                }  
            }
        }else{ // Added to populate the account Number and beneficiary Name for TA Adjustment
            pd.accountNumber =  String.valueOf(getOpportunityInfo()?.TA_Ref_No__c);
            pd.beneficiaryName = getLoanAsset()?.Dealer_Broker_Name__r.Name;
            pd.beneficiaryAccountType = 'SavingAccount'; // TODO No field at the moment
        }
        return pd;
    }

    /**
        * @description This method return banking detail record for the applicantType
        * @param loanId opportunity record id
        * @param applicantType applicant type
        * @param aapplicantId ApplicantId
        * @return Applicant__c
        */
        private Applicant__c getApplicantBankingDetailByApplicantType(Id loanId, String applicantType,Id applicantId){
		
        String queryTemplate = 'SELECT Id,Name,Applicant_Full_Name__c,First_Name__c,Middle_Name__c,Last_Name__c,LMS_Customer_Number__c,'+                     
                        '(SELECT Id, IFSC_Code__c, Applicant__r.Name,Applicant__r.Applicant_Type__c, Applicant__r.LMS_Customer_Number__c, Bank_Branch_Master__r.IFSC_Code__c,'+ 
                        'UMRN_Number__c, Account_Holders_Name__c, Account_Number__c, Account_Type__c, Bank_Branch_Master__r.Bank_Code__c,'+ 
                        'Bank_Branch_Master__r.Bank_Group__c,Bank_Branch_Master__r.Branch_Code__c, Bank_Branch_Master__r.MICR_Code__c, Mode_for_ACH_Mandate__c'+
                        ' FROM Banking_Details__r LIMIT 1)'+
                        ' FROM Applicant__c'+ 
                        ' WHERE Loan__c =: loanId AND Applicant_Type__c =: applicantType AND Is_Active__c = true {0}'+
                        'WITH SYSTEM_MODE';
       
        String filterCondition = '';
        if(applicantId !=null){
            filterCondition = 'AND Id =: applicantId ';
        }
        return Database.query(String.format(queryTemplate, 
                            new List<String>{filterCondition}));
    }

    /**
    * @description This method to populateRequiredData
    */
    private void populateRequiredData(){
        primaryApplicant = [SELECT Id, Name,Applicant_Full_Name__c 
                            FROM Applicant__c where Loan__c =: loanApplicationId and Applicant_Type__c =:GlobalConstants.APPLICANT
                            LIMIT 1];

        if(getOpportunityInfo()?.Repayment_Account_from__c !=null && (getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.APPLICANT || getOpportunityInfo()?.Disbursement_To__c == GlobalConstants.CO_APPLICANT)){
            disbursingApplicant = getApplicantBankingDetailByApplicantType(getOpportunityInfo()?.Id,getOpportunityInfo()?.Disbursement_To__c, 
                                                                            getOpportunityInfo()?.Repayment_Account_from__c);
        }
    } 
    
     /**
     * @description This method is created to fetch repayment detail information
     * @return Repayment_Detail__c 
     **/
    private Repayment_Detail__c getRepaymentDetailInfo() {
        if (rd == null) {
            try {
                rd = [SELECT id, Due_Day__c, Installment_Mode__c, Installment_Type__c, Interest_Charge_Type__c,
                      Installment_Based_On__c, Rate__c, First_Installment_Month__c, Repayment_Frequency__c, Tenure_in_months__c,
                      Finance_Amount__c, Installment_End_Date__c, Cap_Amount__c, First_EMI_Date__c,Broken_Period_Adjustment__c
                      from Repayment_Detail__c
                      where Loan_Application__c =: loanApplicationId WITH SYSTEM_MODE order by lastmodifieddate desc limit 1];
            } catch (QueryException e) {
                throw new GenericException('ER0020', true); // throwing generic exception with error code. 
            }
        }
        return rd;
    }
    /**
     * @description This method is used to fetch the dealing bank details
     * @return LMS_Dealing_Banking_Details__mdt 
     **/
    private LMS_Dealing_Banking_Details__mdt getDealingBankDetails (String disbursementType){
        LMS_Dealing_Banking_Details__mdt dealingBankDetails =[SELECT Id, Disbursement_Type__c, Default__c, Dealing_Bank_Account_Number__c, Dealing_Bank_Account_Name__c FROM  LMS_Dealing_Banking_Details__mdt Where Disbursement_Type__c =:disbursementType AND Default__c=true LIMIT 1];
        return dealingBankDetails;
    }

     /**
     * @description Method to generate disbursal entry for parent contract closure
     * @author Abdul Hussain | 07-11-2024 
     * @return List<LMSDisbursalWrapper.DisbursalEntry> 
     **/
    public List<LMSDisbursalWrapper.DisbursalEntry> getFinnoneContractClosureDisbursalEntry() {
        List<LMSDisbursalWrapper.DisbursalEntry> finnoneEntryList = new List<LMSDisbursalWrapper.DisbursalEntry>();

        // Filter for Finnone contracts (where Is_Finnone_Contract__c = true)
        List<Parent_Child_Contract_Detail__c> finnoneContracts = new List<Parent_Child_Contract_Detail__c>();
        for(Parent_Child_Contract_Detail__c contract : allParentAndChildContracts) {
            if(contract.Is_Finnone_Contract__c == true && contract.Closure_Value__c > 0) {
                finnoneContracts.add(contract);
            }
        }
        
        // Create disbursal entry for each Finnone contract
        for(Parent_Child_Contract_Detail__c finnoneContract : finnoneContracts) {
            LMSDisbursalWrapper.DisbursalEntry de = new LMSDisbursalWrapper.DisbursalEntry();

           /* Date doDate = Date.today();
            DateTime convertedDateTime = DateTime.newInstanceGMT(doDate.year(), doDate.month(), doDate.day());
            String formattedDate = convertedDateTime.format('dd/MM/yyyy'); */

            de.disbursalDate = disbursalDate;
            de.bTloanAccountNumber = finnoneContract.Contract_Number__c;
            
            finnoneEntryList.add(de);
        }
        
        return finnoneEntryList;
    }

    /**
     * @description Method to generate AUTOFIN BT disbursal entry
     * @author Abdul Hussain | 06-10-2025 
     * @return List<LMSDisbursalWrapper.DisbursalEntry> 
     **/
    public List<LMSDisbursalWrapper.DisbursalEntry> getAutofinBTDisbursalEntry() {
        List<LMSDisbursalWrapper.DisbursalEntry> autofinEntryList = new List<LMSDisbursalWrapper.DisbursalEntry>();
        
        // Filter for AUTOFIN contracts (where Is_Finnone_Contract__c = false)
        List<Parent_Child_Contract_Detail__c> autofinContracts = new List<Parent_Child_Contract_Detail__c>();
        for(Parent_Child_Contract_Detail__c contract : allParentAndChildContracts) {
            if(contract.Is_Finnone_Contract__c == false && contract.Closure_Value__c > 0) {
                autofinContracts.add(contract);
            }
        }
        
        // Create disbursal entry for each AUTOFIN contract
        for(Parent_Child_Contract_Detail__c autofinContract : autofinContracts) {
            LMSDisbursalWrapper.DisbursalEntry autofinEntry = new LMSDisbursalWrapper.DisbursalEntry();
            
            /*Date doDate = Date.today();
            DateTime convertedDateTime = DateTime.newInstanceGMT(doDate.year(), doDate.month(), doDate.day());
            String formattedDate = convertedDateTime.format('dd/MM/yyyy');*/

            autofinEntry.bTloanAccountNumber = autofinContract.Contract_Number__c;
            autofinEntry.disbursalDate = disbursalDate;
            
            // Create payee details for AUTOFIN BT
            LMSDisbursalWrapper.PayeeDetails autofinPayee = new LMSDisbursalWrapper.PayeeDetails();
            String bptypeOthers = getMetadataValue('BP_Type_Others');
            bptypeOthers = bptypeOthers.substring(0, 1).toUpperCase() + bptypeOthers.substring(1).toLowerCase();
            autofinPayee.bpType =  bptypeOthers; // default for AUTOFIN
            autofinPayee.otherCustomerType = autofinPayee.bpType.toUpperCase(); // default
            autofinPayee.otherPayeeName =  getMetadataValue('Loan_Account'); // default; // default
            autofinPayee.paymentAmount = String.valueOf(autofinContract.Closure_Value__c);
            autofinPayee.creditDays = 0; // default
            autofinPayee.paymentMode = getMetadataValue('Payment_Mode'); // default
            
            // Create payment details for AUTOFIN
            LMSDisbursalWrapper.PaymentDetails autofinPaymentDetails = new LMSDisbursalWrapper.PaymentDetails();
            autofinPaymentDetails.subPaymentMode = getMetadataValue('Sub_Payment_Internal_Transfer'); // default
            autofinPaymentDetails.beneficiaryAccountType = getMetadataValue('Current_Account'); // default
            
            // Set the AUTOFIN contract number as account number
            autofinPaymentDetails.accountNumber = autofinContract.Contract_Number__c;
            autofinPaymentDetails.ignoreForPayment = false; // default
            autofinPaymentDetails.dealingBankAccountNumber = getMetadataValue('IBT'); // default
            autofinPaymentDetails.dealingBankAccountName = getMetadataValue('IBT'); // default
            autofinPayee.paymentDetails = autofinPaymentDetails;
            autofinEntry.payeeDetails = new List<LMSDisbursalWrapper.PayeeDetails>{autofinPayee};

            autofinEntryList.add(autofinEntry);
        }
        
        return autofinEntryList;
    }

	/**
     * @description Method to generate payee details
     * @author Rohit Goel | 25-10-2023 
     * @return List<LMSDisbursalWrapper.PayeeDetails> 
     **/
    public List < LMSDisbursalWrapper.PayeeDetails > getPLPayeeDetails() {
        Double amount =0.0;
        Decimal payeeAmount;
        Decimal netDisbursalAmount;
        for(add_on_product__c addOn : [SELECT Id,Name,Product__c,Product_Id__c,add_on_asset_cost__c,add_on_funding_amount__c,Premium__c from add_on_product__c where Add_to_Loan__c  = 'Yes' and Is_Active__c= TRUE AND Loan__c=:loanApplicationId AND Product__c !=null  WITH SYSTEM_MODE ]){
            amount+=addOn.add_on_funding_amount__c;
        }//need to confirm 
        List<LMSDisbursalWrapper.PayeeDetails> lstPayee = new List<LMSDisbursalWrapper.PayeeDetails>();
        LMSDisbursalWrapper.PayeeDetails payee = new LMSDisbursalWrapper.PayeeDetails();
        payee.bpType =  getMetadataValue('BP_Type_Applicant'); // 'Dealer_Supplier';// getOpportunityInfo()?.Disbursement_To__c; // TODO issue this needs to be Dealer_Supplier
        payee.bpName = primaryApplicant.Applicant_Full_Name__c; // Q  Should come to  // '7645'; 
        payeeAmount = getOpportunityInfo()?.Sanctioned_Loan_Amount__c;
        netDisbursalAmount = getOpportunityInfo()?.Net_Disbursement_Amount__c;
        payee.paymentAmount = String.valueOf(payeeAmount); // TODO changed due to margin collectible Net_Disbursement_Amount__c
        payee.paymentDetails = getPaymentDetails(Double.valueOf(netDisbursalAmount));
        payee.creditDays = getOpportunityInfo()?.Credit_Days__c > 0 ? Integer.Valueof(getOpportunityInfo()?.Credit_Days__c) : 0 ; // Q Check if we can send request without this information
        payee.paymentMode = getMetadataValue('Payment_Mode');
        // updated condition to handle 100% hold disbursement
        if(Integer.valueOf(payee.paymentAmount)  > 0 ){
            lstPayee.add(payee);
        }
            return lstPayee;
    }

	/**
     * @description Method to populateBankingDetails
     * @author Abdul Hussain
     * @return String 
     **/
    private LMSDisbursalWrapper.PaymentDetails populatePLBankingDetails(LMSDisbursalWrapper.PaymentDetails pd) {
        List<Bank_Branch_Master__c> bankMaster = new List<Bank_Branch_Master__c>();
        String manufacturerCode = getLoanAsset()?.Variant__r.Manufacturer_Code__c;
        List < Account > manufacturer = new List<Account>();
        pd.dealingBankAccountNumber =getDealingBankDetails(getOpportunityInfo()?.Disbursement_Type__c).Dealing_Bank_Account_Number__c;
        pd.dealingBankAccountName =getDealingBankDetails(getOpportunityInfo()?.Disbursement_Type__c).Dealing_Bank_Account_Name__c;
            if(getDisbursementBankingDetails().size()>0){
                pd = lmsServiceClass.getDisbursalPaymentDetails(pd,getDisbursementBankingDetails()[0]);
                pd.beneficiaryAccountType = pd.beneficiaryAccountType !=null ?  getMetadataValue(pd.beneficiaryAccountType) != null ? getMetadataValue(pd.beneficiaryAccountType) : getMetadataValue('AccType'+ pd.beneficiaryAccountType) != null ? getMetadataValue('AccType'+ pd.beneficiaryAccountType): 'SavingAccount' : 'SavingAccount';
                //pd.beneficiaryAccountType = pd.beneficiaryAccountType !=null ?  getMetadataValue(pd.beneficiaryAccountType) : 'SavingAccount';
            }
            else{
                    Banking_Detail__c applicantBankingDetail = disbursingApplicant.Banking_Details__r !=null ?  disbursingApplicant.Banking_Details__r[0] : null;
                    if(applicantBankingDetail == null){
                        throw new GenericException('No Bank record found for Applicant',true);
                    }
                    pd.ifscCode = applicantBankingDetail.Bank_Branch_Master__r.IFSC_Code__c;
                    pd.branchCode = applicantBankingDetail.Bank_Branch_Master__r.Branch_Code__c;
                    pd.bankCode =  applicantBankingDetail.Bank_Branch_Master__r.Bank_Group__c;  
                    pd.accountNumber =  applicantBankingDetail.Account_Number__c;
                    pd.beneficiaryName =  applicantBankingDetail.Account_Holders_Name__c;
                    pd.beneficiaryAccountType = getMetadataValue(applicantBankingDetail.Account_Type__c) !=null ?  getMetadataValue(applicantBankingDetail.Account_Type__c) : 'SavingAccount';
            }
        return pd;
    }

}