/**
** @author        Krishna Chandra Talluri
** @date          01/10/2025
** @description   LMSContractNOCHoldIntegrationHandler
** Modification Log:
** Test class : LMSContractNOCHoldIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               				Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri             01/10/2025   	MT-12249      Initial Version
**
*/
public without sharing class LMSContractNOCHoldIntegrationHandler extends IntegrationHandler {
	Id loanApplicationId; // Stores the loan application Id
    public Parent_Child_Contract_Detail__c parentChildContract;// Stores the parent/child contract record
    public LMSService service;//Service instance at class level
    String uuidValue; // Stores the reference number
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    public static List< Sobject> updateRecords = new List < Sobject > ();
    public static List<IntegrationUtility> utilityInstanceList =new List<IntegrationUtility>();
    // Set to track processed checklist record IDs to prevent duplicates
    private static Set<Id> processedChecklistIds = new Set<Id>();
    Boolean exceptionOccurred = false;
    // List to collect error messages from all contract NOC hold operations
    public static List<String> errorMessagesList = new List<String>();
    // Store loan application details
    Opportunity loanApplication;
    
    /**
    * @description This is the constructor of the class
    * @author Krishna | 01-10-2025 
    * @param loanApplication 
    **/
    public LMSContractNOCHoldIntegrationHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }
    
	/**
    * @description Skip DML
    * @author Krishna Chandra Talluri | 01-10-2025
    **/
    public static void deferDML(){
        skipDML = true;
    }
    
    /**
    * @description Perform DML
    * @author Krishna Chandra Talluri | 01-10-2025
    **/
    public static void performDML(){
        if(!utilityInstanceList.isEmpty()){
            for(IntegrationUtility utility :utilityInstanceList){
                utility.save();
            }
        }
        if(updateRecords!=null && !updateRecords.isEmpty()){
            upsert as system updateRecords;
        }
        // Clear the processed checklist IDs set after DML operation
        processedChecklistIds.clear();
        // Clear error messages list after DML operation
        errorMessagesList.clear();
    }    
    
    /**
    * @description Method to generate request
    * @author Krishna | 01-10-2025 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList) {
        return new List<String> ();
    }
    
    /**
    * @description Main method where all the mapping is done for NOC Hold
    * @author Krishna | 01-10-2025 
    * @return String 
    **/
    public String dataGenerator(){
        NOCHoldWrapper nocHoldDetails = new NOCHoldWrapper();
        if (parentChildContract != null) {
            nocHoldDetails.contractNumber = parentChildContract.Contract_Number__c;
        }
        nocHoldDetails.action = getMetadataValue('Action_Restriction');
        nocHoldDetails.user = service.getCPCUserSAPId();
        nocHoldDetails.remarks = getMetadataValue('NOC_Remarks') +' '+ this.loanApplication.Loan_Account_Number__c;
        nocHoldDetails.newContract = this.loanApplication.Loan_Account_Number__c;
        nocHoldDetails.source = getMetadataValue('NOC_Restriction_Source');
        String reqStr = JSON.serialize(nocHoldDetails);
        return reqStr;       	
    }
    
    /**
    * @description Method to hold NOC for all related contracts
    * @author Krishna | 01-10-2025  
    * @return List<String> 
    **/
    public List<String> holdNOCForRelatedContracts(){
        return holdNOCForRelatedContracts(false);
    }

    // Validation mode performs callouts without queuing Record updates(DML).
    public List<String> holdNOCForRelatedContracts(Boolean validationOnly){
        List<String> resStringList = new List<String>();
        List<Parent_Child_Contract_Detail__c> parentChildContractsList = new List<Parent_Child_Contract_Detail__c>();
        service = new LMSService(loanApplicationId);

        // Fetch the loan application details
        this.loanApplication = service.getOpportunityInfo();

        // Fetch all related parent and child contracts
        parentChildContractsList = service.getRelatedParentChildContracts();
        Boolean previousSkipDML = skipDML;
        LMSContractNOCHoldIntegrationHandler.deferDML();
        try{
            for(Parent_Child_Contract_Detail__c contract: parentChildContractsList){
                // Call NOC Hold API only if NOC Hold API is not successful and contract is not a child contract
                if(contract.NOC_Hold_API_Integration_Status__c != GlobalConstants.SUCCESS 
                    && !contract.Is_Child__c){
                    parentChildContract = contract;
                    String responseMessage = '';
                    IntegrationUtility.ResponseWrapper response = holdNOCContract(validationOnly); 
                    responseMessage = response!= null ? String.valueOf(response.statusCode): null;
                    resStringList.add(responseMessage);
                }
            }
        }finally{
            if(validationOnly){
                skipDML = previousSkipDML;
            }
        }
        if(validationOnly){
            return resStringList;
        }

        // Check if all AutoFin contracts are closed by examining the updateRecords
        Boolean allContractsNOCHoldSuccess = true;
        
        // If any contract in updateRecords is marked as failed, set allContractsNOCHoldSuccess to false
        for(SObject record : updateRecords) {
            if(record instanceof Parent_Child_Contract_Detail__c) {
                Parent_Child_Contract_Detail__c contractRecord = (Parent_Child_Contract_Detail__c)record;
                // Check if the contract's NOC Hold API status is not success or not applicable
                if(contractRecord.NOC_Hold_API_Integration_Status__c != null && 
                   contractRecord.NOC_Hold_API_Integration_Status__c != GlobalConstants.SUCCESS
                   && contractRecord.NOC_Hold_API_Integration_Status__c != GlobalConstants.API_NOT_APPLICABLE) {
                    allContractsNOCHoldSuccess = false;
                    break;
                }
            }
        }

         // Update the opportunity IBT Integration status based on the NOC_Hold_API_Integration_Status__c of all related contracts
        if(allContractsNOCHoldSuccess && !exceptionOccurred){
            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_SUCCESS,LMS_IBT_Integration_Error_Message__c = null));
        }
        else{
            //  If any contract failed to hold NOC, set the opportunity status to NOC API Error
            // Consolidate all error messages and stamp on the Opportunity
            String consolidatedErrorMessage = '';
            if(!errorMessagesList.isEmpty()){
                consolidatedErrorMessage = String.join(errorMessagesList, '.\n');
            }
            updateRecords.add(new Opportunity(id = loanApplicationId, 
                                            LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_ERROR,
                                            LMS_IBT_Integration_Error_Message__c = consolidatedErrorMessage));
        }

        // Update the NOC Hold API status to Not Applicable for child contracts
        for(Parent_Child_Contract_Detail__c contract: parentChildContractsList){
            if(contract.Is_Child__c){
                updateRecords.add(new Parent_Child_Contract_Detail__c(id = contract.Id,   NOC_Hold_API_Integration_Status__c = GlobalConstants.API_NOT_APPLICABLE));
            }
        }

        LMSContractNOCHoldIntegrationHandler.performDML();
        Log.saveLogs();
        return resStringList;
    }
    
    /**
    * @description Method to hold NOC for contract
    * @author Krishna | 01-10-2025  
    * @return ResponseWrapper 
    **/
    public IntegrationUtility.ResponseWrapper holdNOCContract() {
        return holdNOCContract(false);
    }

    private IntegrationUtility.ResponseWrapper holdNOCContract(Boolean validationOnly) {
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // Added a common variable to store error message.
        try {
            try {
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_CONTRACT_NOC_HOLD_API)[0];
            } catch (Exception e) {
                throw new GenericException(getMetadataValue('Master_Error'), true);
            }
            if (masterRecord != null) {
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size()> 0 ?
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

                if(validationOnly){ //Request modification
                    Map<String,Object> mapRequest = (Map<String,Object>)JSON.deserializeUntyped(reqWrapper.request);
                    if(this.loanApplication.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_Suvidha_PQ){
                        mapRequest.put('source', getMetadataValue('NOC_Suvidha_Restriction_Source'));
                    }
                    List<Case> caseList = [SELECT OwnerId FROM Case WHERE Loan_Application__c = :loanApplicationId AND Type = 'Disbursement' AND Owner.Type = 'User' ORDER BY CreatedDate DESC LIMIT 1];
                    if(!caseList.isEmpty()){
                        User userRec = [SELECT SAP_ID__c FROM User WHERE Id = :caseList[0].OwnerId LIMIT 1];
                        mapRequest.put('user', userRec.SAP_ID__c);
                        reqWrapper.request = JSON.serialize(mapRequest);
                    }else{
                        String SAPIdDefault = App_Constants__mdt.getInstance('PL_Suvidha_Default_SAP_Id')?.Value__c;
                        mapRequest.put('user', SAPIdDefault);
                        reqWrapper.request = JSON.serialize(mapRequest);
                    }
                }

                System.debug(LoggingLevel.INFO,'#### request ' + reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                utilityInstance = new IntegrationUtility();
                if(skipDML){
                    utilityInstance.deferDML();
                }
                response = utilityInstance.initiateCallout(reqWrapper);
                if (!validationOnly && existingCheckListRecord != null) {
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
                    result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);

                    String responseStatus = result.containsKey('status') ? (string)result.get('status') : '';
                    // Capture error messages as well to check any valid scenario exists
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

                    // Check if NOC is already restricted message exists as substring in any error message
                    Boolean isNOCAlreadyRestricted = false;
                    for(String errorMsg : errormessageStrings) {
                        if(errorMsg != null && errorMsg.toLowerCase().contains(GlobalConstants.NOC_ALREADY_RESTRICTED_MESSAGE.toLowerCase())) {
                            isNOCAlreadyRestricted = true;
                            break;
                        }
                    }  
                    
                    if( (response.statusCode == 200 && responseStatus.equalsIgnoreCase('success')) || isNOCAlreadyRestricted ) {
                        if(!validationOnly){
                            updateRecords.add(new Parent_Child_Contract_Detail__c(id = parentChildContract.Id, NOC_Hold_API_Integration_Status__c  = GlobalConstants.SUCCESS));
                        }
                    }
                    else{
                        errorMessage = apiErrorMessage;
                        if(validationOnly && String.isBlank(errorMessage)){
                            errorMessage = 'NOC Hold API failed';
                        }
                        // Add error message to the list along with contract number for tracking
                        if(String.isNotBlank(errorMessage)){
                            String errorWithContract = 'ContractNumber : ' + parentChildContract.Contract_Number__c + ' - ' + errorMessage;
                            errorMessagesList.add(errorWithContract);
                        }
                        Integration_checklist__c newchecklist = reqWrapper.checklistRecord;
                        newchecklist.Id = reqWrapper.checklistRecord.Id;
                        newchecklist.Loan__c = loanApplicationId;
                        newchecklist.Status__c ='Failed';
                        newchecklist.Error_Description__c = errorMessage;
                        if(!validationOnly){
                            updateRecords.add(newchecklist);
                            updateRecords.add(new Parent_Child_Contract_Detail__c(id = parentChildContract.Id, NOC_Hold_API_Integration_Status__c  = GlobalConstants.ERROR));
                        }
                        // updateRecords.add(new Opportunity(id = loanApplicationId, LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_ERROR));
                        System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                    }
                }
                if(validationOnly && response == null){
                    throw new GenericException('NOC Hold API returned no response');
                }
                if(!validationOnly){
                    utilityInstanceList.add(utilityInstance);
                }
            }
        }
        catch (Exception e) {
            if(!validationOnly){
                Log.error(e, Log.SeverityType.High);
            }
            exceptionOccurred = true;
            // Add exception message to error list
            String exceptionMessage = e.getMessage();
            if(String.isNotBlank(exceptionMessage) && parentChildContract != null){
                String errorWithContract = 'ContractNumber : ' + parentChildContract.Contract_Number__c + ' - ' + exceptionMessage;
                errorMessagesList.add(errorWithContract);
            }
            system.debug('exception'+e.getlinenumber());
        }
        finally {
            if(!skipDML){
                Log.saveLogs();
            }
            if (updateRecords.size()> 0 && !skipDML) {
                update as system updateRecords;
            }
        }
        return response;
    }
    
    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Krishna Chandra Talluri | 01-10-2025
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
    * @description wrapper class used to Construct NOC Hold wrapper
    **/
    public class NOCHoldWrapper {
        public String contractNumber;
        public String user;
        public String action;
        public String remarks;
        public String newContract;
        public String source;
    }
}