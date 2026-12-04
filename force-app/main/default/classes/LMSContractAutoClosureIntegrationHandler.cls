/**
** @author        Krishna Chandra Talluri
** @date          01/10/2025
** @description   LMSContractAutoClosureIntegrationHandler
** Modification Log:
** Test class : LMSContractAutoClosureIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               				Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri             01/10/2025   	MT-12249      Initial Version
**
*/
public without sharing class LMSContractAutoClosureIntegrationHandler extends IntegrationHandler {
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
    Boolean exceptionOccured = false;
    /**
    * @description This is the constructor of the class
    * @author Krishna | 01-10-2025 
    * @param loanApplication 
    **/
    public LMSContractAutoClosureIntegrationHandler(Id loanApplication) {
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
    * @description Main method where all the mapping is done
    * @author Krishna | 01-10-2025 
    * @return String 
    **/
    public String dataGenerator(){
        ContractClosureWrapper contractDetails =new ContractClosureWrapper();
        contractDetails.contractNumber = parentChildContract.Contract_Number__c;
        Date closureDate = Date.today();
        DateTime convertedDateTime = DateTime.newInstanceGMT(closureDate.year(), closureDate.month(), closureDate.day());
        String formattedDate = convertedDateTime.format('dd/MM/yyyy');  
        contractDetails.closureDate = formattedDate;
        contractDetails.settlementDate = formattedDate;
        contractDetails.closureType = Integer.valueOf(getMetadataValue('Closuretype_Refinance') != null ? getMetadataValue('Closuretype_Refinance') : '1');
        contractDetails.sourceSystem = getMetadataValue('Sourcesystem_Autofinn') != null ? getMetadataValue('Sourcesystem_Autofinn') : 'AutoFin';
        String reqStr =JSON.serialize(contractDetails);
        return reqStr;       	
    }
    /**
    * @description Method to call the Closuer API for all the contracts
    * @author Krishna | 01-10-2025  
    * @return Map<String, ClosureResponseWrapper>
    **/
    public Map<String, ClosureResponseWrapper> closeRelatedContracts(){
        Map<String, ClosureResponseWrapper> closureResponseMap = new Map<String, ClosureResponseWrapper>();
        List<String> resStringList =new List<String>();
        List<Parent_Child_Contract_Detail__c> parentChildContractsList = new List<Parent_Child_Contract_Detail__c>();
        service = new LMSService(loanApplicationId);
        parentChildContractsList = service.getRelatedParentChildContracts();
        String contractclosureStatus =  getMetadataValue('Contract_Closure_Status');
        List<String> contractClosureStatusList = String.isNotBlank(contractclosureStatus) ? contractclosureStatus.split(',') : new List<String>();
        LMSContractAutoClosureIntegrationHandler.deferDML();
        for(Parent_Child_Contract_Detail__c contract: parentChildContractsList){
            // Call Closure API only for active AutoFin contracts which are not closed yet and closure API is not successful
            if(contract.Is_Finnone_Contract__c == false &&
                contract.Closure_API_Integration_Status__c != GlobalConstants.SUCCESS &&
                !contractClosureStatusList.contains(contract.Contract_Status__c)){
                ClosureResponseWrapper crWrapper = new ClosureResponseWrapper();
                parentChildContract = contract;
                IntegrationUtility.ResponseWrapper response = closeContract();
                crWrapper = getContractClosureWrapper(response);
                if(!closureResponseMap.containsKey(contract.Contract_Number__c)){
                    closureResponseMap.put(contract.Contract_Number__c,crWrapper);
                }
            }
        }
        // Check if all AutoFin contracts are closed by examining the updateRecords
        Boolean allContractsClosed = true;
        
        // If any contract in updateRecords is marked as failed, set allContractsClosed to false
        for(SObject record : updateRecords) {
            if(record instanceof Parent_Child_Contract_Detail__c) {
                Parent_Child_Contract_Detail__c contractRecord = (Parent_Child_Contract_Detail__c)record;
                //  Check if the contract is an AutoFin contract and its closure API status is not success or not applicable
                if(contractRecord.Closure_API_Integration_Status__c != null && 
                   contractRecord.Closure_API_Integration_Status__c != GlobalConstants.SUCCESS
                    && contractRecord.Closure_API_Integration_Status__c != GlobalConstants.API_NOT_APPLICABLE) {
                    allContractsClosed = false;
                    break;
                }
            }
        }
        // Update the opportunity status based on the contract closure status
        if(allContractsClosed && !exceptionOccured){
            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_SUCCESS));
        }
        else{
            //  If any contract failed to close, set the opportunity status to Closure API Error
            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_ERROR));
        }

        // Update the Finnone contracts closure API status to Not Applicable if they are active or already closed
        for(Parent_Child_Contract_Detail__c contract: parentChildContractsList){
            //  Update Closure API status to Not Applicable for Finnone contracts or already closed contracts
            if(contract.Is_Finnone_Contract__c == true || contractClosureStatusList.contains(contract.Contract_Status__c)){
                updateRecords.add(new Parent_Child_Contract_Detail__c(id = contract.Id,   Closure_API_Integration_Status__c = GlobalConstants.API_NOT_APPLICABLE));
            }
        }

        LMSContractAutoClosureIntegrationHandler.performDML();
        return closureResponseMap;
    }
    
    /**
    * @description Method to call the Closuer API for all the contracts
    * @author Krishna | 01-10-2025  
    * @return ResponseWrapper 
    **/
    public IntegrationUtility.ResponseWrapper closeContract() {
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // Added a common variable to store error message.
        try {
            try {
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_CONTRACT_AUTOCLOSURE_API)[0];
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
                    result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);
                    String responseStatus =result.containsKey('status') ? (string)result.get('status') : '';
                    if(response.statusCode == 200 && responseStatus.equalsIgnoreCase('success')){
                        updateRecords.add(new Parent_Child_Contract_Detail__c(id = parentChildContract.Id,   Closure_API_Integration_Status__c = GlobalConstants.SUCCESS));
                    }
                    else{
                        String apiErrorMessage;
                        Map<String, Object> errorMap;
                        if(result.containsKey('error')) {
                            errorMap = (Map<String, Object>)result.get('error');
                        }
                        List<Object> messagesList = (List<Object>) errorMap.get('messages');
                        apiErrorMessage = (String) messagesList[0];
                        errorMessage ='Contract Autoclosure API failed with status code as '+response.statusCode+ ' and error is ' + apiErrorMessage;
                        Integration_Checklist__c newchecklist = response.checklistRecord;
                        newchecklist.Status__c ='Failed';
                        newchecklist.Error_Description__c =errorMessage;
                        newchecklist.Id =reqWrapper.checklistRecord.Id;
                        newchecklist.Loan__c =loanApplicationId;
                        updateRecords.add(newchecklist);
                        updateRecords.add(new Parent_Child_Contract_Detail__c(id = parentChildContract.Id,   Closure_API_Integration_Status__c = GlobalConstants.ERROR));
                        //updateRecords.add(new Opportunity(id = loanApplicationId, LMS_IBT_Integration_Status__c = 'Closure API Error'));
                        System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                    }
                }
                utilityInstanceList.add(utilityInstance);
            }
        }
        catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
            exceptionOccured = true;
            system.debug('exception'+e.getlinenumber());
        }
        finally {
            Log.saveLogs();
            if (updateRecords.size()> 0 && !skipDML) {
                update as system updateRecords;
            }
        }
        return response;
    }

    /**
     * @description Created this function to return Response By The Closure API as a wrapper.
     * @author Deepesh Bansal | 23-10-2025
     * @param response 
     * @return StrContractClosureWrappering
     **/
    private ClosureResponseWrapper getContractClosureWrapper(IntegrationUtility.ResponseWrapper response){
        ClosureResponseWrapper contractClosureWrapper = new ClosureResponseWrapper();
        Map<String, Object> result;
        if (response != null){
            result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);
            String responseStatus =result.containsKey('status') ? (string)result.get('status') : '';
            if(response.statusCode == 200 && responseStatus.equalsIgnoreCase('success')){
                contractClosureWrapper.isSuccess = true;
                contractClosureWrapper.message = result.containsKey('message') ? (string)result.get('message') : '';
                contractClosureWrapper.responseCode = String.valueOf(response.statusCode);
            }
            else{
                String apiErrorMessage;
                Map<String, Object> errorMap;
                if(result.containsKey('error')) {
                    errorMap = (Map<String, Object>)result.get('error');
                }
                List<Object> messagesList = (List<Object>) errorMap.get('messages');
                apiErrorMessage = (String) messagesList[0];
                contractClosureWrapper.isSuccess = false;
                contractClosureWrapper.message = String.isNotBlank(apiErrorMessage) ? apiErrorMessage : 'Closure API Failed to Close the Contract. Please Sendback.';
                contractClosureWrapper.responseCode = String.valueOf(response.statusCode);
            }
        } else{
            contractClosureWrapper.isSuccess = false;
            contractClosureWrapper.message = 'Response is Blank. Please contact admin.';
            contractClosureWrapper.responseCode = '';
        }
        return contractClosureWrapper;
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
        instance = instance.trim();
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
    /**
    * @description wrapper class used to Construct wrapper
    **/
    public class ContractClosureWrapper {
        public String contractNumber;
        public String closureDate;
        public String settlementDate;
        public Integer closureType;
        public String sourceSystem;
    }

    /**
    * @description wrapper class used to Construct wrapper from the Response from Closure API
    **/
    public class ClosureResponseWrapper{
        public Boolean isSuccess;
        public String responseCode;
        public String message;
    }
}