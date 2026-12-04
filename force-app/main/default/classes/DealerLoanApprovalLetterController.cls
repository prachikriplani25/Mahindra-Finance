/**
** @author        Mukund Mundada
** @date          07/07/2026
** @description   This is a controller class for DealerLoanApprovalLetter VF Page
** Test class : DealerLoanApprovalLetterControllerTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Mukund           	07/07/2026      Initial Version
** Abinash           	05/08/2026      Changes done as per Observation raised on MT-16732
**
*/
public class DealerLoanApprovalLetterController {
    /**
     * @description To store the applicationId
     */
    public String applicationId {get; set;}
    /**
     * @description  Wrapper instance to fetch data
     */
    public DealerLoanApprovalLetterWrapper ApprovalLetterWrapper {get; set;}
    /**
     * @description  Contructor
     */
    public DealerLoanApprovalLetterController(){
        applicationId = apexPages.currentPage().getParameters().get('id');
    }
    
    /********************************************************
     *  Method Name: getWrapperData
     *  Author Name: Mukund
     * @description To create Dealer Loan Approval Letter from wrapper data
     */
    public void getWrapperData(){
        ApprovalLetterWrapper = new DealerLoanApprovalLetterWrapper();

        if(applicationId!=null){
            Approval__c approval=[SELECT Id ,Approved_Date__c FROM Approval__c WHERE Loan__c=:applicationId AND Approval_Status__c='Approved' ORDER BY CreatedDate DESC LIMIT 1];
            Loan_Asset__c loanAssetDetails=[SELECT Id,Name,Loan__r.Name,Dealer_Broker_Name__r.Name,Dealer_Location__r.Name,
                                            Dealer_Broker_Name__r.Dealer_Address__c, Loan__r.Gross_Finance_Amount__c,
                                            Loan__r.Primary_Applicant__r.Name,Loan__r.Total_No_of_Units__c,Asset_Finance_Amount__c,
                                            Dealer_Broker_Name__r.GST_Number__c,Asset_Cost__c,toLabel(Loan__r.Lead_Source__c),
                                            Dealer_Broker_Code__c
                                            FROM Loan_Asset__c WHERE Loan__c=:applicationId LIMIT 1];
            
            List<Add_On_Product__c> addOnRecords = [SELECT Name, Add_On_Asset_Cost__c, Premium__c, Add_On_Product_Type__c, Disbursement_Type__c 
                                                    FROM Add_On_Product__c 
                                                    WHERE Loan__c = :applicationId 
                                                    AND Is_Active__c = true];
            
            Decimal totalUnits=loanAssetDetails.Loan__r.Total_No_of_Units__c!=null?loanAssetDetails.Loan__r.Total_No_of_Units__c:1;
            
            if (approval.Approved_Date__c != null) {
                ApprovalLetterWrapper.approvalDate = approval.Approved_Date__c.format('dd/MM/yyyy', 'Asia/Kolkata');
            } else {
                ApprovalLetterWrapper.approvalDate = '';
            }
            ApprovalLetterWrapper.applicationNo=loanAssetDetails.Loan__r.Name;
            
            ApprovalLetterWrapper.dealerNameCode=loanAssetDetails.Dealer_Broker_Name__r.Name+'-'+loanAssetDetails.Dealer_Broker_Code__c;
            ApprovalLetterWrapper.dealerAddress=formatDealerAddress(loanAssetDetails.Dealer_Broker_Name__r.Dealer_Address__c);
            ApprovalLetterWrapper.dealerGSTNo=loanAssetDetails.Dealer_Broker_Name__r.GST_Number__c;
            
            ApprovalLetterWrapper.assetName=loanAssetDetails.Name;
            ApprovalLetterWrapper.numberOfUnits=totalUnits;
            
            ApprovalLetterWrapper.perUnitInvoiceValue=calculatePerUnitAmount(loanAssetDetails.Asset_Cost__c);
            ApprovalLetterWrapper.totalInvoiceValue=calculateTotalAmount(loanAssetDetails.Asset_Cost__c,totalUnits);
            ApprovalLetterWrapper.perUnitFinanceAmountOnAsset=calculatePerUnitAmount(loanAssetDetails.Asset_Finance_Amount__c);
            ApprovalLetterWrapper.totalFinanceAmountOnAsset=calculateTotalAmount(loanAssetDetails.Asset_Finance_Amount__c,totalUnits);
            
            ApprovalLetterWrapper.leadSource=loanAssetDetails.Loan__r.Lead_Source__c;
            ApprovalLetterWrapper.applicantName=loanAssetDetails.Loan__r.Primary_Applicant__r.Name;
            
            // --- NEW APPROACH: Query First, Then Process ---                                                    
            if (!addOnRecords.isEmpty()) {
                ApprovalLetterWrapper.addOns = populateAddOns(addOnRecords, totalUnits);
            }

            ApprovalLetterWrapper.perUnitGrossApprovedAmount = loanAssetDetails.Loan__r.Gross_Finance_Amount__c != null ? loanAssetDetails.Loan__r.Gross_Finance_Amount__c : 0.00;
            ApprovalLetterWrapper.totalGrossApprovedAmount = calculateTotalAmount(ApprovalLetterWrapper.perUnitGrossApprovedAmount, totalUnits);
        }
    }
    
    /**
     * @description Helper method to query, map, and populate dynamic Add-On details
     */
    private List<AddOnWrapper> populateAddOns(List<Add_On_Product__c> addOnRecords, Decimal totalUnits) {
        List<AddOnWrapper> addOnList = new List<AddOnWrapper>();
        Map<String, Decimal> addOnCostMap = new Map<String, Decimal>();
        
        for (Add_On_Product__c record : addOnRecords) {
            Decimal cost = 0.00;
            
            if (record.Add_On_Asset_Cost__c != null) {
                cost = record.Add_On_Asset_Cost__c;
            } else if (record.Premium__c != null) {
                cost = record.Premium__c;
            }
            
            if (addOnCostMap.containsKey(record.Name)) {
                addOnCostMap.put(record.Name, addOnCostMap.get(record.Name) + cost);
            } else {
                addOnCostMap.put(record.Name, cost);
            }
        }
        
        for (String addonName : addOnCostMap.keySet()) {
            Decimal aggregatedCost = addOnCostMap.get(addonName);
            
            Decimal perUnit = calculatePerUnitAmount(aggregatedCost);
            Decimal total = calculateTotalAmount(aggregatedCost, totalUnits);
            
            addOnList.add(new AddOnWrapper(addonName, perUnit, total));
        }
        
        return addOnList;
    }
    
    /**
     * @description Formats raw multi-line colon-separated dealer address text into a clean, 
     *  single-line comma-separated string based on predefined address fields.
     */
    public static String formatDealerAddress(String addressText) {
        if (String.isBlank(addressText)) return '';
        Map<String, String> addrMap = new Map<String, String>();
        for (String line : addressText.split('\r?\n')) {
            List<String> p = line.split(':', 2);
            if (p.size() == 2 && String.isNotBlank(p[1])) {
                addrMap.put(p[0].trim().toUpperCase(), p[1].trim());
            }
        }
        List<String> finalAddress = new List<String>();
        for (String key : new String[]{'PREMISES/PLACE', 'LANDMARK', 'CITY/TOWN/VILLAGE'}) {
            if (addrMap.containsKey(key)){
                finalAddress.add(addrMap.get(key));
            }
        }
        List<String> statePin = new List<String>();
        if (addrMap.containsKey('STATE')){
            statePin.add(addrMap.get('STATE'));
        } 
        if (addrMap.containsKey('PIN CODE')){
            statePin.add(addrMap.get('PIN CODE'));
        }
        if (!statePin.isEmpty()){
            finalAddress.add(String.join(statePin, ' - '));
        }
        return String.join(finalAddress, ', ');
    }
        
    /**
     * @description Helper method to safely return a Decimal (returns 0 if null)
     */
    private Decimal calculatePerUnitAmount(Decimal amount) {
        return amount != null ? amount : 0.00;
    }
    
    /**
     * @description Helper method to calculate the total based on units
     */
    private Decimal calculateTotalAmount(Decimal amount, Decimal totalUnits) {
        Decimal safeAmount = amount != null ? amount : 0.00;
        return safeAmount * totalUnits;
    }
    
    /**
     * @description Sub-wrapper to hold dynamic Add-On details
     */
    public class AddOnWrapper {
        public String addonName {get; set;}
        public Decimal perUnitCost {get; set;}
        public Decimal totalCost {get; set;}
        
        public AddOnWrapper(String addonName, Decimal perUnitCost, Decimal totalCost) {
            this.addonName = addonName;
            this.perUnitCost = perUnitCost;
            this.totalCost = totalCost;
        }
    }
    
    /**
     * @description  Main Wrapper class
     */
    public class DealerLoanApprovalLetterWrapper{
        public String approvalDate {get;set;}
        public String applicationNo {get;set;}
        public String dealerNameCode{get;set;} 
        public String dealerAddress {get;set;}
        public String dealerGSTNo {get;set;}
        public Decimal numberOfUnits {get;set;}
        public String assetName {get;set;}
        public String applicantName {get;set;}
        public Decimal perUnitInvoiceValue {get;set;}
        public Decimal totalInvoiceValue {get;set;}
        public Decimal perUnitFinanceAmountOnAsset {get;set;}
        public Decimal totalFinanceAmountOnAsset {get;set;}
        
        // Dynamic list replacing the 8 hardcoded addon variables
        public List<AddOnWrapper> addOns {get;set;}
        
        public Decimal perUnitGrossApprovedAmount {get;set;}
        public Decimal totalGrossApprovedAmount {get;set;}
        public String leadSource {get;set;}
        public String MSSFID {get;set;}
    }
}