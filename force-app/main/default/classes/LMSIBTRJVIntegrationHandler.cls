/**
** @author        Abdul
** @date          23/10/2025
** @description   LMSIBTRJVIntegrationHandler Class used to call the RJV API
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer                 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            23/10/2025       MT-12811              Initial Version
**
*/
public without sharing class LMSIBTRJVIntegrationHandler extends IntegrationHandler {
    Id loanApplicationId; // Stores the loan application Id
    public Parent_Child_Contract_Detail__c parentChildContract;// Stores the parent/child contract record
    public Opportunity loanApplication; // Stores the loan application/opportunity record
    public LMSService service; //Service instance at class level
    String uuidValue; // Stores the reference number
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    public static List<Sobject> updateRecords = new List<Sobject>();
    public static List<IntegrationUtility> utilityInstanceList = new List<IntegrationUtility>();
    // Set to track processed checklist record IDs to prevent duplicates
    private static Set<Id> processedChecklistIds = new Set<Id>();
    Boolean exceptionOccured = false;
    
    /**
    * @description This is the constructor of the class
    * @author Abdul Hussain | 23-10-2025 
    * @param loanApplication 
    **/
    public LMSIBTRJVIntegrationHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }
    
    /**
    * @description Skip DML
    * @author Abdul Hussain | 23-10-2025
    **/
    public static void deferDML(){
        skipDML = true;
    }
    
    /**
    * @description Perform DML
    * @author Abdul Hussain | 23-10-2025
    **/
    public static void performDML(){
        if(!utilityInstanceList.isEmpty()){
            for(IntegrationUtility utility : utilityInstanceList){
                utility.save();
            }
        }
        if(updateRecords != null && !updateRecords.isEmpty()){
            upsert as system updateRecords;
        }
        // Clear the processed checklist IDs set after DML operation
        processedChecklistIds.clear();
    }
    
    /**
    * @description Method to generate request
    * @author Abdul Hussain | 23-10-2025 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList) {
        return new List<String>();
    }
    
    /**
    * @description Main method where all the mapping is done
    * @author Abdul Hussain | 23-10-2025 
    * @return String 
    **/
    public String dataGenerator(){
        RJVRequestWrapper rjvRequest = new RJVRequestWrapper();
        rjvRequest.contractNumberNew = loanApplication.Loan_Account_Number__c;
        rjvRequest.contractNumberOld = parentChildContract.Contract_Number__c;
        rjvRequest.amount = String.valueOf(parentChildContract.Closure_Value__c);
        // Format date as dd-MM-yyyy using DateTime format method
        Date currentDate = Date.today();
        DateTime convertedDateTime = DateTime.newInstanceGMT(currentDate.year(), currentDate.month(), currentDate.day());
        String formattedDate = convertedDateTime.format('dd-MM-yyyy');
        rjvRequest.docDate = formattedDate;
        String reqStr = JSON.serialize(rjvRequest);
        return reqStr;
    }
    
    /**
    * @description Method to call the RJV API for all the related contracts
    * @author Abdul Hussain | 23-10-2025  
    * @return List<String> 
    **/
    public List<String> processRelatedContracts(){
        List<String> resStringList = new List<String>();
        List<Parent_Child_Contract_Detail__c> parentChildContractsList = new List<Parent_Child_Contract_Detail__c>();
        service = new LMSService(loanApplicationId);
        // Query the Opportunity info
        loanApplication = [SELECT Id, Loan_Account_Number__c FROM Opportunity WHERE Id = :loanApplicationId WITH SYSTEM_MODE LIMIT 1];
        parentChildContractsList = service.getRelatedParentChildContracts();
        LMSIBTRJVIntegrationHandler.deferDML();       
        
        for(Parent_Child_Contract_Detail__c contract: parentChildContractsList){
            // Call RJV API only for AutoFin contracts with closure value greater than 0
            if(!contract.Is_Finnone_Contract__c && contract.Closure_Value__c > 0 
               && contract.RJV_API_Integration_Status__c != GlobalConstants.SUCCESS
               && contract.RJV_API_Integration_Status__c != GlobalConstants.API_NOT_APPLICABLE){
                parentChildContract = contract;
                String responseMessage = '';
                IntegrationUtility.ResponseWrapper response = callRJVAPI();
                responseMessage = response != null ? String.valueOf(response.statusCode) : null;
                resStringList.add(responseMessage);
            }
        }
        
        // Check if all contracts are processed successfully by examining the updateRecords
        Boolean allContractsProcessed = true;
        
        // If any contract in updateRecords is marked as failed, set allContractsProcessed to false
        for(SObject record : updateRecords) {
            if(record instanceof Parent_Child_Contract_Detail__c) {
                Parent_Child_Contract_Detail__c contractRecord = (Parent_Child_Contract_Detail__c)record;
                // Check if the contract's RJV API status is not success or not applicable
                if(contractRecord.RJV_API_Integration_Status__c != GlobalConstants.SUCCESS
                    && contractRecord.RJV_API_Integration_Status__c != GlobalConstants.API_NOT_APPLICABLE) {
                    allContractsProcessed = false;
                    break;
                }
            }
        }
        
        // Update the opportunity status based on the contract processing status
        if(allContractsProcessed && !exceptionOccured){
            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_IBT_Integration_Status__c = GlobalConstants.RJV_API_SUCCESS));
        }
        else{
            // If any contract failed to process, set the opportunity status to RJV API Error
            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_IBT_Integration_Status__c = GlobalConstants.RJV_API_ERROR));
        }

        // Update  RJV API status to Not Applicable if the closure value is not greater than 0
        for(Parent_Child_Contract_Detail__c contract: parentChildContractsList){
            // Update RJV API status to Not Applicable for Finnone contracts or contracts with closure value not greater than 0
            if(contract.Is_Finnone_Contract__c || !(contract.Closure_Value__c > 0)){
                updateRecords.add(new Parent_Child_Contract_Detail__c(id = contract.Id, RJV_API_Integration_Status__c = GlobalConstants.API_NOT_APPLICABLE));
            }
        }
        
        LMSIBTRJVIntegrationHandler.performDML();
        return resStringList;
    }
    
    /**
    * @description Method to call the RJV API
    * @author Abdul Hussain | 23-10-2025  
    * @return ResponseWrapper 
    **/
    public IntegrationUtility.ResponseWrapper callRJVAPI() {
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // Added a common variable to store error message.
        try {
            try {
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_CONTRACT_IBT_RJV_API)[0];
            } catch (Exception e) {
                throw new GenericException(getMetadataValue('Master_Error'), true);
            }
            if (masterRecord != null) {
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    masterRecord.Integration_Checklists__r[0] : null;
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = masterRecord.Capture_Request_In_File__c;
                reqWrapper.captureResponseInAttachment = masterRecord.Capture_Response_In_File__c;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                System.debug(LoggingLevel.INFO,'#### request ' + reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                utilityInstance = new IntegrationUtility();
                if(skipDML){
                    utilityInstance.deferDML();
                }
                response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null) {
                    Integration_checklist__c existingCkRec = new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                    if(!skipDML){
                        update as System existingCkRec;
                    }
                    else{
                        // Only add to updateRecords if not already processed to avoid duplicates
                        if(!processedChecklistIds.contains(existingCheckListRecord.Id)){
                            updateRecords.add(existingCkRec);
                            processedChecklistIds.add(existingCheckListRecord.Id);
                        }
                    }
                }
                Map<String, Object> result;
                if (response != null){
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response.response);
                    System.debug(LoggingLevel.INFO,'Status Code ' + response.statusCode);
                    result = (Map<String, Object>) System.JSON.deserializeUntyped(response.response);
                    String responseStatus = result.containsKey('status') ? (string)result.get('status') : '';
                    Boolean isValidError = false;
                    Map<String, Object> errorMap = result.containsKey('error') ?  (Map<String, Object>) result.get('error') : new Map<String, Object>();
                    List<String> errormessageStrings = new List<String>();
                    String apiErrorMessage;
                    if (errorMap.containsKey('messages') && errorMap.get('messages') != null) {
                        List<Object> messages = (List<Object>) errorMap.get('messages');
                        if (!messages.isEmpty()) {
                            for (Object msg : messages) {
                                if (msg != null) errormessageStrings.add((String) msg);
                            }
                            apiErrorMessage = String.join(errormessageStrings, ', ');
                        }
                    }
                    // Check if the error message is in the valid error list
                    List<String> validErrorList = getMetadataValue('RJV_API_Valid_Error_Messages')?.toLowerCase()?.split(',');
                    if(validErrorList != null){
                        for(String errMsg : errormessageStrings){
                            if(errMsg != null && validErrorList.contains(errMsg.toLowerCase())){
                                isValidError =true;
                                break;
                            }
                       }
                    }
                    
                    if((response.statusCode == 200 && responseStatus.equalsIgnoreCase('success')) || isValidError){
                        updateRecords.add(new Parent_Child_Contract_Detail__c(id = parentChildContract.Id, RJV_API_Integration_Status__c = GlobalConstants.SUCCESS));
                    }
                    else{
                        //String apiErrorMessage;
                        /*Map<String, Object> errorMap;
                        if(result.containsKey('error')) {
                            errorMap = (Map<String, Object>)result.get('error');
                        }
                        if(errorMap != null && errorMap.containsKey('messages')){
                            List<Object> messagesList = (List<Object>) errorMap.get('messages');
                            if(messagesList != null && !messagesList.isEmpty()){
                                apiErrorMessage = (String) messagesList[0];
                            }
                        }*/
                        errorMessage = 'RJV API failed with status code as ' + response.statusCode + (apiErrorMessage != null ? ' and error is ' + apiErrorMessage : '');
                        Integration_Checklist__c newchecklist = response.checklistRecord;
                        newchecklist.Status__c = 'Failed';
                        newchecklist.Error_Description__c = errorMessage;
                        newchecklist.Id = reqWrapper.checklistRecord.Id;
                        newchecklist.Loan__c = loanApplicationId;
                        updateRecords.add(newchecklist);
                        updateRecords.add(new Parent_Child_Contract_Detail__c(id = parentChildContract.Id, RJV_API_Integration_Status__c = GlobalConstants.ERROR));
                        System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                    }
                }
                utilityInstanceList.add(utilityInstance);
            }
        }
        catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
            exceptionOccured = true;
            system.debug('exception' + e.getlinenumber());
        }
        finally {
            Log.saveLogs();
            if (updateRecords.size() > 0 && !skipDML) {
                update as system updateRecords;
            }
        }
        return response;
    }
    
    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Abdul Hussain | 23-10-2025
     * @param instanceName 
     * @return String
     **/
    private String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
    
    /**
    * @description wrapper class used to Construct RJV request
    **/
    public class RJVRequestWrapper {
        public String contractNumberNew;
        public String contractNumberOld;
        public String amount;
        public String docDate;
    }
}