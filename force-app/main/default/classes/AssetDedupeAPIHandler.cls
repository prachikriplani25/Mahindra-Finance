/**
** @author        Sayalee
** @date          16/10/2025
** @description   This class is used to call Asset Dedupe API
** Test class :   AssetDedupeAPIHandlerTest
** --------------------------------------------------------------------------------------------
** Developer          Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee         16/10/2025       MT-10287      Initial Version
**
*/
public without sharing class AssetDedupeAPIHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Calling Asset Dedupe API
    * @param loanApplication  Opportunity
    * @return ResponseWrapper
    */
    public static IntegrationUtility.ResponseWrapper callAssetDedupeAPI(Opportunity loanApplication,Loan_Asset__c relatedLoanAsset) {
        
        
        IntegrationUtility.ResponseWrapper response;
        try{
        
        utilityInstance = new IntegrationUtility(GlobalConstants.ASSET_DEDUPE_API);
        
        // Unique Reference Id to be passed in the request
        Uuid uuId = new Uuid(); 
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                     Is_Latest__c = true,
                                                                                     Loan__c = loanApplication.Id);
        utilityInstance.deferDML();
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;
        utilityInstance.requestInstance.contentType = 'application/json';
        
        AssetDedupeAPIHandler.AssetDedupeAPIRequestWrapper requestBody = new AssetDedupeAPIHandler.AssetDedupeAPIRequestWrapper();
        requestBody.contractType = getContractTypeNumber(loanApplication);
        if(String.isNotBlank(relatedLoanAsset.Engine_No__c))
        	requestBody.engineNumber = relatedLoanAsset.Engine_No__c;
        
        if(relatedLoanAsset.Asset_Registrable__c == GlobalConstants.NO){
            requestBody.chassisNumber = relatedLoanAsset.Serial_No__c;
        }  else if(String.isNotBlank(relatedLoanAsset.Chassis_No__c)){
            requestBody.chassisNumber = relatedLoanAsset.Chassis_No__c;
        }
        
        if(String.isNotBlank(relatedLoanAsset.Registration_No__c))
        	requestBody.rcNumber = relatedLoanAsset.Registration_No__c;
        
        utilityInstance.requestInstance.request = JSON.serialize(requestBody);
        utilityInstance.requestInstance.headersMap.put('accept','application/json');
        
        response = utilityInstance.initiateCallout();
     
        return response;
            
        }Catch(Exception e){
            throw new GenericException('ER0086', true);
        }
       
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
    
     /** 
    * 
    * @description : This method will provide contract type Number basis on Contract Type 
    * @param  currentOppty
    * @return : String
    */
    public Static String getContractTypeNumber(Opportunity currentOppty){
        if(currentOppty.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW){
            return GlobalConstants.NEW_CONTRACT_TYPE_NUMBER;
        }else if(currentOppty.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE){
            return GlobalConstants.EXTERNAL_REFINANCE_CONTRACT_TYPE_NUMBER;
        }else if(currentOppty.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_SALE_PURCHASE){
            return GlobalConstants.SALE_PURCHASE_CONTRACT_TYPE_NUMBER;
        }else if(currentOppty.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
            return GlobalConstants.INTERNAL_BT_REFINANCE_CONTRACT_TYPE_NUMBER;
        }
        return '';
    }
    
   
     /**
    * @description Application-to-Application Asset Dedupe Validation (MT-14675).
    *              Finds SFDC applications sharing the same asset identifiers (Reg No, Engine No,
    *              Chassis No, Serial No) and raises a validation error per CPC touchpoint:
    *              - Post Sanction (CPC1): checks pipeline stages (Post Sanction, DDE, Pre-DO, TVR,
    *                Disbursement) + same-day DO Issued.
    *              - Pre-DO (CPC2): checks same-day DO Issued applications only.
    *              No external API call — purely SOQL-based intra-application check.
    * @author Sayalee | 09/Mar/2026 | MT-14675
    * @param loanApplication  Current Opportunity (StageName required for touchpoint detection)
    * @return List<AdditionalValidationService.Validation>
    */
    public static List<AdditionalValidationService.Validation> applicationToApplicationDedupeValidation(Opportunity loanApplication) {
        List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();
        try {
            List<Loan_Asset__c> assets = Utility.getLoanAssetRecords(new Set<String>{loanApplication.Id});
            if (assets == null || assets.isEmpty()) return validationList;

            Loan_Asset__c a = assets[0];
            // Populate identifier sets with non-blank values only — prevents false matches on empty fields
            Set<String> regNos     = String.isNotBlank(a.Registration_No__c) ? new Set<String>{a.Registration_No__c} : new Set<String>();
            Set<String> engineNos  = String.isNotBlank(a.Engine_No__c)       ? new Set<String>{a.Engine_No__c}       : new Set<String>();
            Set<String> chassisNos = String.isNotBlank(a.Chassis_No__c)      ? new Set<String>{a.Chassis_No__c}      : new Set<String>();
            Set<String> serialNos  = String.isNotBlank(a.Serial_No__c)       ? new Set<String>{a.Serial_No__c}       : new Set<String>();
            if (regNos.isEmpty() && engineNos.isEmpty() && chassisNos.isEmpty() && serialNos.isEmpty()) return validationList;

            // Dynamic asset SOQL — include only populated identifier conditions to avoid blank-value collisions
            Id loanAppId = loanApplication.Id;
            List<String> conds = new List<String>();
            if (!regNos.isEmpty())     conds.add('Registration_No__c IN :regNos');
            if (!engineNos.isEmpty())  conds.add('Engine_No__c IN :engineNos');
            if (!chassisNos.isEmpty()) conds.add('Chassis_No__c IN :chassisNos');
            if (!serialNos.isEmpty())  conds.add('Serial_No__c IN :serialNos');

            List<Loan_Asset__c> matches = Database.query('SELECT Loan__c FROM Loan_Asset__c WHERE Loan__c != :loanAppId AND ('
                                          + String.join(conds, ' OR ') + ') WITH SYSTEM_MODE');
            if (matches.isEmpty()) return validationList;

            Set<Id> oppIds = new Set<Id>();
            for (Loan_Asset__c m : matches) { if (m.Loan__c != null) oppIds.add(m.Loan__c); }

            // Query conflicting Opportunity records based on CPC touchpoint (derived from current stage)
            List<Opportunity> conflicts;
            if (loanApplication.StageName == GlobalConstants.STAGE_POST_SANCTION) {
                // CPC1 — validate against all pipeline stages + same-day DO Issued
                List<String> pStages = new List<String>{GlobalConstants.STAGE_POST_SANCTION, GlobalConstants.STAGE_DDE,
                    GlobalConstants.STAGE_PRE_DO, GlobalConstants.TVR_CASE_TYPE, GlobalConstants.DISBURSEMENT};
                conflicts = [SELECT Id, Name, BE_Code__c, Sub_Stage__c, DO_Issuance_Date__c FROM Opportunity
                             WHERE Id IN :oppIds AND (StageName IN :pStages
                                OR (Sub_Stage__c = :GlobalConstants.DO_ISSUED_SUB_STAGE AND DO_Issuance_Date__c = TODAY))
                             WITH SYSTEM_MODE];
            } else {
                // CPC2 (Pre-DO) — validate against same-day DO Issued applications only
                conflicts = [SELECT Id, Name, BE_Code__c, Sub_Stage__c, DO_Issuance_Date__c FROM Opportunity
                             WHERE Id IN :oppIds AND Sub_Stage__c = :GlobalConstants.DO_ISSUED_SUB_STAGE
                             AND DO_Issuance_Date__c = TODAY WITH SYSTEM_MODE];
            }

            if (!conflicts.isEmpty()) {
                // Report the first conflict — CPC will send the application back
                Opportunity c = conflicts[0];
                Boolean isDoIssued = (c.Sub_Stage__c == GlobalConstants.DO_ISSUED_SUB_STAGE && c.DO_Issuance_Date__c == Date.today());
                AdditionalValidationService.Validation v = new AdditionalValidationService.Validation();
                v.error_code  = isDoIssued ? GlobalConstants.APP_TO_APP_DEDUPE_DO_ISSUED_ERROR_CODE   : GlobalConstants.APP_TO_APP_DEDUPE_PIPELINE_ERROR_CODE;
                v.description = String.format(isDoIssued ? GlobalConstants.APP_TO_APP_DEDUPE_DO_ISSUED_MESSAGE : GlobalConstants.APP_TO_APP_DEDUPE_PIPELINE_MESSAGE,
                                              new List<String>{c.Name, c.BE_Code__c});
                validationList.add(v);
            }
            return validationList;
        } catch (GenericException e) {
            throw e;
        } catch (Exception e) {
            throw new GenericException('ER0090', true);
        }
    }

    /**
    * @description wrapper for Request
    */
    public class AssetDedupeAPIRequestWrapper{
        public String contractType;
        public String engineNumber;
        public String chassisNumber;
        public String rcNumber;
    }
    
    
    /**
    * @description wrapper class to hold response
    */
    public class Response {
        public String status;
        public String data;
    }
}