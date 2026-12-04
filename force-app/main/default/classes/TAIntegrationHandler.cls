/**
** @author        Sayalee
** @date          29/09/2023
** @description   If Stage = Pre-DO, Substage = CPC Verification, Disbursement Type = TA adjustment, and Dissbursement Validation = Matched then making a callout to TA system to get Balance Summary.
** Test Class : TAIntegrationHandlerFlowActionTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee                23/08/2023      UDBTEY-2800      Initial Version
** 
*/
/**
 * @description TA Balance Summary integration handler.
 *              Supports up to 2 TA callouts in a single transaction:
 *              - Callout 1: Loan Asset Dealer (Opportunity / loan dealer)
 *              - Callout 2: Body Funding Add-on Vendor Dealer (only for BCV + New loans)
 *
 *              Uses a simple defer/perform DML pattern to avoid DML between callouts.
 */
public without sharing class TAIntegrationHandler extends IntegrationHandler{
    
    /**
     * @description To store the state of DML deferral.
     *              Set to true to defer DML, false to perform DML.
     */
    private static Boolean skipDML = false;

    /**
     * @description To records to be updated.
     */
    public static List<SObject> updateRecords = new List<SObject>();


    /**
     * @description Enables deferring record DML so multiple callouts can run in one transaction.
     *              Call `performDML()` once after all callouts finish.
     */
    public static void deferDML(){
        skipDML = true;
    }

    /**
     * @description List of IntegrationUtility instances to be saved.
     *              Used to store checklist/attachments for deferred DML.
     */
    public static List<IntegrationUtility> utilityInstanceList =new List<IntegrationUtility>();

    /**
     * @description Executes deferred record updates and flushes IntegrationUtility checklist/attachments.
     *              Safe to call multiple times (no-op when nothing is pending).
     */
    public static void performDML(){

        if(!utilityInstanceList.isEmpty()){
            for(IntegrationUtility utility :utilityInstanceList){
                utility.save();
            }
        }

        if(updateRecords != null && !updateRecords.isEmpty()){
            update as system updateRecords;
        }
        skipDML = false;
    }


    /**
     * @description Triggers TA Balance Summary callouts and prepares record updates.
     *              - Calls TA for the loan asset dealer when Opportunity is eligible OR when add-on needs stamping.
     *              - Calls TA for the body funding vendor dealer only when:
     *                - Loan is BCV + New (aligned with `LMSService`)
     *                - Add-on Disbursement To = Dealer
     *                - Add-on Disbursement Type = TA adjustment
     *                - Vendor Same as Dealer = No
     *
     *              If `deferDML()` is enabled, record updates are queued into `updateRecords` and must be
     *              flushed by calling `performDML()` once after processing all inputs.
     * @param currentLoanApplicationId Opportunity Id (Loan Application)
     * @return String Success/Failure message
     */
    public static String getBalanceSummaryFromTASystem(Id currentLoanApplicationId) {
        
        String resultString = GlobalConstants.TA_INTERGRATION_FOR_BALANCE_SUMMARY_FAILURE;
        
        List<Opportunity> loanApps = [
            SELECT Id, TA_Ref_Balance__c, TA_Ageing__c, TA_Ref_No__c,
                   Disbursement_To__c, Disbursement_Type__c, Vertical__c, Contract_Type__c,Sector__c
            FROM Opportunity
            WHERE Id =: currentLoanApplicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        List<Loan_Asset__c> loanAssets = [
            SELECT Id, Dealer_Broker_Code__c
            FROM Loan_Asset__c
            WHERE Loan__c =: currentLoanApplicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        LMSService lmsService = new LMSService(currentLoanApplicationId);
        /*
        List<Add_On_Product__c> bodyFundingAddOns = [
            SELECT Id, Disbursement_To__c, Disbursement_Type__c, Vendor_Same_as_Dealer__c,
                   Body_Vendor__r.Dealer_Code__c, Product__c
            FROM Add_On_Product__c
            WHERE Loan__c =: currentLoanApplicationId
            AND Is_Active__c = true
            AND Product__c = :GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING
            AND Add_On_Funding_Amount__c > 0
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        */

        List<Add_On_Product__c> bodyFundingAddOns = lmsService.getBodyFundingHoldAddOnProducts();


        Opportunity loanApp = loanApps.isEmpty() ? null : loanApps[0];
        Add_On_Product__c bodyFundingAddOn = bodyFundingAddOns.isEmpty() ? null : bodyFundingAddOns[0];

        Boolean isBodyFundingDisbursal = lmsService.hasBodyFundingDisbursal();

        Boolean isLoanAppEligible = loanApp != null &&
            isDealerTaAdjustment(loanApp.Disbursement_To__c, loanApp.Disbursement_Type__c,false);
        Boolean isAddOnEligible = isBodyFundingDisbursal && bodyFundingAddOn != null &&
            isDealerTaAdjustment(bodyFundingAddOn.Disbursement_To__c, bodyFundingAddOn.Disbursement_Type__c,true);

        // If add-on vendor is same as dealer, we must call Opportunity dealer to stamp the add-on.
        Boolean shouldStampAddOnFromLoanApp = isAddOnEligible &&
            !GlobalConstants.NO.equalsIgnoreCase(bodyFundingAddOn.Vendor_Same_as_Dealer__c);

        // Callout 1 (Opportunity dealer / loan asset dealer) when Opportunity is eligible OR add-on needs stamping.
        Boolean shouldCallLoanDealer = (isLoanAppEligible || shouldStampAddOnFromLoanApp);

        BalanceSummaryResult loanDealerSummary;
        BalanceSummaryResult vendorDealerSummary;
        Boolean loanDealerCallSuccess = false;
        Boolean vendorDealerCallSuccess = false;
        Boolean isTABalanceSummaryAPICalled = false;

        // IMPORTANT: To support 2 callouts in one transaction (like LMSProcessInstrumentCreationHandler),
        // we do ALL callouts first and only then do DML.
        if (shouldCallLoanDealer && !loanAssets.isEmpty() && String.isNotBlank(loanAssets[0].Dealer_Broker_Code__c)) {
            isTABalanceSummaryAPICalled = true;
            loanDealerSummary = fetchBalanceSummary(loanAssets[0].Dealer_Broker_Code__c, currentLoanApplicationId);
            loanDealerCallSuccess = (loanDealerSummary != null && loanDealerSummary.statusCode == 200);
        }

        // Callout 2 (Add-on vendor dealer) only when:
        // - BCV + New loan (body funding scenario, aligned with LMSService)
        // - Add-on eligible (Disbursement To = Dealer, Disbursement Type = TA adjustment)
        // - Vendor Same as Dealer = No
        if (isAddOnEligible && GlobalConstants.NO.equalsIgnoreCase(bodyFundingAddOn.Vendor_Same_as_Dealer__c)) {
            isTABalanceSummaryAPICalled = true;
            String vendorDealerCode = bodyFundingAddOn.Body_Vendor__r == null ? null : bodyFundingAddOn.Body_Vendor__r.Dealer_Code__c;
            if (String.isNotBlank(vendorDealerCode)) {
                vendorDealerSummary = fetchBalanceSummary(vendorDealerCode, currentLoanApplicationId);
                vendorDealerCallSuccess = (vendorDealerSummary != null && vendorDealerSummary.statusCode == 200);
            }
        }

        if (isLoanAppEligible && loanApp != null && loanDealerCallSuccess) {
            if (applyBalanceSummaryToRecord(loanApp, loanDealerSummary)) {
                updateRecords.add(loanApp);
            }
        }

        if (isAddOnEligible && bodyFundingAddOn != null) {
            if (GlobalConstants.NO.equalsIgnoreCase(bodyFundingAddOn.Vendor_Same_as_Dealer__c)) {
                if (vendorDealerCallSuccess && applyBalanceSummaryToRecord(bodyFundingAddOn, vendorDealerSummary)) {
                    updateRecords.add(bodyFundingAddOn);
                }
            } else {
                // Stamp add-on from Opportunity dealer response (only if Opportunity call succeeded)
                if (loanDealerCallSuccess && applyBalanceSummaryToRecord(bodyFundingAddOn, loanDealerSummary)) {
                    // Updating disbursement to avoid further failures which are dependent on disbursement to field.
                    bodyFundingAddOn.Disbursement_To__c = GlobalConstants.DEALER;
                    updateRecords.add(bodyFundingAddOn);
                }
            }
        }

        if (!skipDML) {
            update AS SYSTEM updateRecords;
        }

        if (isTABalanceSummaryAPICalled) {
            Boolean loanDealerSuccessIfRequired = !shouldCallLoanDealer || loanDealerCallSuccess;
            Boolean vendorDealerSuccessIfRequired =
                !(isAddOnEligible && GlobalConstants.NO.equalsIgnoreCase(bodyFundingAddOn?.Vendor_Same_as_Dealer__c)) ||
                vendorDealerCallSuccess;
            if (loanDealerSuccessIfRequired && vendorDealerSuccessIfRequired) {
                resultString = GlobalConstants.TA_INTERGRATION_FOR_BALANCE_SUMMARY_SUCCESS;
            } else {
                resultString = GlobalConstants.TA_INTERGRATION_FOR_BALANCE_SUMMARY_FAILURE;
            }
        }

        return resultString;
    }

    private class BalanceSummaryResult {
        private Integer statusCode;
        private Decimal ageing;
        private Decimal balance;
        private Decimal refNo;
    }

    /**
     * @description Calls TA Balance Summary API for the given dealer code.
     *              When `deferDML()` is enabled, IntegrationUtility checklist/attachments DML is deferred.
     * @param dealerCode Dealer code to be substituted in endpoint
     * @param loanApplicationId Loan application Id for Integration_Checklist__c
     * @return BalanceSummaryResult Parsed response (status + key fields)
     */
    private static BalanceSummaryResult fetchBalanceSummary(String dealerCode, Id loanApplicationId) {
        if (String.isBlank(dealerCode)) {
            return null;
        }
        
        IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.TA_BALANCE_SUMMARY_API);

        if(skipDML){
            utilityInstance.deferDML();
        }

        Uuid uuId = new Uuid();
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(
            Reference_ID__c = uuId.getValue(),
            Is_Latest__c = true,
            Loan__c = loanApplicationId
        );
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;
        utilityInstance.requestInstance.method = 'GET';

        String finalUrl = utilityInstance.requestInstance.endpointURL;
        utilityInstance.requestInstance.endpointURL = finalUrl.replace('{dealerCode}', dealerCode);
        utilityInstance.requestInstance.contentType = 'application/json';

        IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();

        BalanceSummaryResult result = new BalanceSummaryResult();
        result.statusCode = response == null ? null : response.statusCode;
        if (response != null && response.statusCode == 200 && String.isNotBlank(response.response)) {
            Map<String, Object> responseStringMap = (Map<String, Object>)JSON.deserializeUntyped(response.response);
            Map<String, Object> dataMap = responseStringMap.containsKey('data')
                ? (Map<String, Object>)responseStringMap.get('data')
                : new Map<String, Object>();
            if (dataMap.containsKey('outstandingBalanceAgeing')) {
                result.ageing = Decimal.valueOf(String.valueOf(dataMap.get('outstandingBalanceAgeing')));
            }
            if (dataMap.containsKey('currentOutstandingBalance')) {
                result.balance = Decimal.valueOf(String.valueOf(dataMap.get('currentOutstandingBalance')));
            }
            if (dataMap.containsKey('taAccountId')) {
                result.refNo = Decimal.valueOf(String.valueOf(dataMap.get('taAccountId')));
            }
        }

        utilityInstanceList.add(utilityInstance);

        return result;
    }

    /**
     * @description Applies TA balance summary values to a target record (Opportunity or Add_On_Product__c),
     *              only if the fields exist on that sObject type.
     * @param targetRecord Record to update
     * @param summary Parsed TA response
     * @return Boolean true if any field was set
     */
    private static Boolean applyBalanceSummaryToRecord(SObject targetRecord, BalanceSummaryResult summary) {
        if (targetRecord == null || summary == null) {
            return false;
        }

        Map<String, Schema.SObjectField> fieldsMap = targetRecord.getSObjectType().getDescribe().fields.getMap();
        Boolean hasUpdates = false;
        if (fieldsMap.containsKey('TA_Ageing__c') && summary.ageing != null) {
            targetRecord.put('TA_Ageing__c', summary.ageing);
            hasUpdates = true;
        }
        if (fieldsMap.containsKey('TA_Ref_Balance__c') && summary.balance != null) {
            targetRecord.put('TA_Ref_Balance__c', summary.balance);
            hasUpdates = true;
        }
        if (fieldsMap.containsKey('TA_Ref_No__c') && summary.refNo != null) {
            targetRecord.put('TA_Ref_No__c', summary.refNo);
            hasUpdates = true;
        }
        return hasUpdates;
    }

    /**
     * @description Checks if a record is eligible for TA adjustment processing.
     *              Eligibility: Disbursement To = Dealer AND Disbursement Type = TA adjustment.
     */
    private static Boolean isDealerTaAdjustment(String disbursementTo, String disbursementType,Boolean isAddon) {
        return ((String.isNotBlank(disbursementTo) &&
            disbursementTo.equalsIgnoreCase(GlobalConstants.DEALER)) || isAddon) &&
            String.isNotBlank(disbursementType) &&
            disbursementType.equalsIgnoreCase(GlobalConstants.TA_DEALER_TA_ADJUSTMENT);
    }
    /** 
        * 
        * @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
        * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
        * @param  recordList pass a list of objects
        * @return : List<sObject>
        */
        public List<Object> generateRequest(List<Object> recordList){
            return NULL;
        }
}