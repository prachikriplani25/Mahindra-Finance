/*******************************************************************************************
* @Name         FCUSherlockService
* @author       Kavithanbabu
* @description  This service class used for the Sherlock APIs
*******************************************************************************************/
public Without Sharing class FCUSherlockService {
    
    /**
    * @description function to check the map value is list of object or just a object
    * @param input Object
    * @return Boolean - true or false
    **/
    public static Boolean isCollection(Object input)
    {
        try{
            if (input instanceof List<Object>){
                return true;
            } else{
                return false;
            }
        }
        catch(System.TypeException ex){
            Log.error(ex, Log.SeverityType.LOW);
        }
        return false;
    }
    
    /**
    * @description function to convert object to LIST
    * @param input Object
    * @return List - true or false
    **/
    public List<Object> convertObjectToList(Object input)
    {
        List<Object> objectList = new List<Object>();
        if(!isCollection(input)){
            objectList.add(input);
        }else{
            objectList = (List<Object>)input;
        }
        return objectList;
    }
    
    /**
    * @description function to process the error messages
    * @param Map<String, Object> Object
    * @return String - message
    **/
    public String processErrorMessages(Map<String, Object> result)
    {
        String message = '';
        Map<String, Object> sherlockErrorMap = (Map<String, Object>) result.get('ERROR-FILE');
        Map<String, Object> inquiryStatusMap = (Map<String, Object>) sherlockErrorMap.get('INQUIRY-STATUS');
        Map<String, Object> inquiryMap = (Map<String, Object>) inquiryStatusMap.get('INQUIRY');
        Map<String, Object> errorsMap = (Map<String, Object>) inquiryMap.get('ERRORS');
        
        Object errorObject = (Object)errorsMap.get('ERROR');
        List<Object> errorList = convertObjectToList(errorObject);
        
        List<String> descriptions = new List<String>();
        for (Object errorObj : errorList) {
            Map<String, Object> error = (Map<String, Object>)errorObj;
            String description = (String)error.get('DESCRIPTION');
            descriptions.add(description);
        }
        message = String.join(descriptions, ', ');
        return message;
    }
    
    /**
     * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
     * @author Krishna chandra Talluri | 29-04-2024
     * @param loanApplicationId
     * @return Opportunity 
     **/
	public Opportunity getOpportunityInfo(Id loanApplicationId) {
        Opportunity opp;
        try {
            opp = [SELECT Id, Retry_Count__c, Name, Branch__r.Branch_Code__c,Branch__r.Custodian_Code__c, 
                   Requested_Loan_Amount__c, Branch__r.Name, Tenure__c, EMI_Start_Date__c, Repayment_Mode__c, 
                   MMFSL_Executive_Name__c, Application_Number__c, TA_Ref_No__c, DO_Number__c, DO_Issuance_Date__c,
                   Secondary_Lead_Source_Code_Name__c,Sanctioned_Loan_Amount__c,Offer_EMI__c, BE_Code__c,Sector__c,
                   Application_Id__c, Contract_Type__c, WL_Product_Type__c, RecordType.Name 
                   ,RecordTypeId,PL_Product_Type__c,
                   (SELECT Employment_Type__c FROM Applicants__r WHERE Applicant_Type__c = :GlobalConstants.APPLICANT
                    ORDER BY CreatedDate ASC, Id ASC LIMIT 1) //SN-12726
                   from Opportunity where Id =: loanApplicationId WITH SYSTEM_MODE];
        } catch (QueryException e) {
            throw new GenericException('ER0018', true); // throwing generic exception with error code. 
        }
        return opp;
    }
    
    /**
    * @description Enqueue job 
    * @param loanAppId - Id of the loan application
    **/
    public void enqueueJob(Id loanAppId) {
        Opportunity opp = getOpportunityInfo(loanAppId);
        Sherlock_API_Constant__mdt config = Sherlock_API_Constant__mdt.getInstance('Sherlock_New_API_Enabled');
        Integer chainDepth = Integer.ValueOf(Retry_Integration_Setting__mdt.getInstance('Sherlock_API').Max_retries__c);
        decimal retryCount = opp.Retry_Count__c;
        
        Boolean newAPIEnabled = false;
        if (config != null) {
            newAPIEnabled = Boolean.valueOf(config.Value__c);
        }
        if(!newAPIEnabled){
            // PL-1849 Changes: Call centralized exclusion check
            if (FCUSherlockService.isSherlockIntegrationExcluded(opp)) {
                System.debug(LoggingLevel.INFO, '@@ Skipping Queueable: Excluded Contract or Product Type');
                return; 
            }
            //PL-1849 Changes ends
            if(retryCount < chainDepth){
                //String jobId = System.enqueueJob(new InvokeTALMSAPIQueueable(loanAppId,0), 10);
                String jobId = System.enqueueJob(new SherLockInternalAPIQueueable(loanAppId,0), 10);
                
            }
        } else {
            if (SherlockAPIHandler.isSherlockIntegrationExcluded(opp)) {
                System.debug(LoggingLevel.INFO, '@@ Skipping Queueable: Excluded Contract or Product Type');
                return; 
            } 
            if(retryCount < chainDepth){
                String jobId = System.enqueueJob(new SherLockAPIQueueable(loanAppId,0), 10);
            }
        }
        
    }


    /**
     * @description PL-1849: Checks if the Opportunity should be excluded from Sherlock Integration based on Custom Labels
     * @param opp Opportunity record containing Contract_Type__c and WL_Product_Type__c
     * @return Boolean true if excluded, false otherwise
     **/
    public static Boolean isSherlockIntegrationExcluded(Opportunity opp) {
        if (opp == null) {
            return false;
        }
        String labelContract = System.Label.Sherlock_Excluded_Contracts;
        String labelProduct = System.Label.Sherlock_Excluded_Products;
        Boolean isExcludedContract = false;
        Boolean isExcludedWLProduct = false;
        // Check Contract Type safely
        if (String.isNotBlank(labelContract) && String.isNotBlank(opp.Contract_Type__c)) {
            List<String> excludedContracts = labelContract.deleteWhitespace().split(',');
            if (excludedContracts.contains(opp.Contract_Type__c.deleteWhitespace())) {
                isExcludedContract = true;
            }
        }
        // Check WL Product Type safely
        if (String.isNotBlank(labelProduct) && String.isNotBlank(opp.WL_Product_Type__c)) {
            List<String> excludedProducts = labelProduct.deleteWhitespace().split(',');
            if (excludedProducts.contains(opp.WL_Product_Type__c.deleteWhitespace())) {
                isExcludedWLProduct = true;
            }
        }
        return (isExcludedContract || isExcludedWLProduct);
    }
}