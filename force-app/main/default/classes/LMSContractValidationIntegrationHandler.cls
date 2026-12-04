/**
 * @description       : LMSContractValidationIntegrationHandler
 * @author            : Deepesh Bansal
 * @testclass         : LMSContractValidationIntgHandlerTest
 * @last modified on  : 09-03-2026
 * @last modified by  : Deepesh Bansal
**/
public inherited sharing class LMSContractValidationIntegrationHandler extends IntegrationHandler {

    private static Boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    public static List<IntegrationUtility> utilityInstanceList =new List<IntegrationUtility>();
    public static List< Sobject> updateRecords = new List < Sobject > ();
    public LMSService service;
    Id loanApplicationId; // Stores the loan application Id

    /**
    * @description Skip DML
    * @author Deepesh Bansal | 09-03-2026
    **/
    public static void deferDML() {
        skipDML = true;
    }

    /**
    * @description This is the constructor of the class
    * @author Deepesh Bansal | 09-03-2026
    * @param loanApplication 
    **/
    public LMSContractValidationIntegrationHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }

    /**
    * @description Perform DML
    * @author Deepesh Bansal | 09-03-2026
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
    }  

     /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    * @author Deepesh Bansal | 09-03-2026
    * @param recordList
    * @return List<Object>
    **/
    public List<Object> generateRequest(List<Object> recordList) {
        return null;
    }

    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data
    * @author Deepesh Bansal | 09-03-2026
    * @return String
    **/
    public String dataGenerator() {
        return null;
    }

    /**
    * @description Calls the Contract Closure Validation API and returns the parsed response wrapper
    * @author Deepesh Bansal | 09-03-2026
    * @param applicationId applicationId
    * @param contractNumber contractNumber
    * @return IntegrationUtility.ResponseWrapper
    **/
    public IntegrationUtility.ResponseWrapper validateContractClosure(Id applicationId,String contractNumber) {
        IntegrationUtility.ResponseWrapper response;
        ContractClosureValidationResponseWrapper parsedResponse = new ContractClosureValidationResponseWrapper();

        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.CONTRACT_CLOSURE_VALIDATION_MASTER);
        if (masterList.size() > 0) {
            Integration_Master__c masterRecord = masterList[0];

            Uuid uuId = new Uuid();
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                Loan__c = applicationId,
                Integration_Master__c = masterRecord.Id,
                Is_Latest__c = true,
                Reference_ID__c = uuId.getValue()
            );

            utilityInstance = new IntegrationUtility(masterRecord);
            utilityInstance.requestInstance.endpointURL += '/' + contractNumber;
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;

            if (skipDML) {
                utilityInstance.deferDML();
            }

            response = utilityInstance.initiateCallout();
            utilityInstanceList.add(utilityInstance);
        }

        return response;
    }

    /**
    * @description Method to call the Closuer Validation API for all the contracts
    * @author Deepesh Bansal | 09-03-2026
    * @return Map<String, ClosureResponseWrapper>
    **/
    public Map<String, ClosureValidationResponseWrapper> validateRelatedContracts(){
        Map<String, ClosureValidationResponseWrapper> closureValidationResponseWrapperMap = new Map<String, ClosureValidationResponseWrapper>();
        List<String> resStringList =new List<String>();
        List<Parent_Child_Contract_Detail__c> parentChildContractsList = new List<Parent_Child_Contract_Detail__c>();
        service = new LMSService(loanApplicationId);
        parentChildContractsList = service.getRelatedParentChildContracts();
        LMSContractValidationIntegrationHandler.deferDML();
        for(Parent_Child_Contract_Detail__c contract: parentChildContractsList){
            // Call Closure API only for active AutoFin contracts which are not closed yet and closure API is not successful
            if(contract.Is_Finnone_Contract__c == false &&
                contract.Closure_API_Integration_Status__c != GlobalConstants.SUCCESS &&
                contract.Contract_Status__c != GlobalConstants.CONTRACT_CLOSED_STATUS){
                ClosureValidationResponseWrapper cvrWrapper = new ClosureValidationResponseWrapper();
                IntegrationUtility.ResponseWrapper response = validateContractClosure(loanApplicationId, contract.Contract_Number__c);
                cvrWrapper = getContractClosureValidationWrapper(response);
                if(!closureValidationResponseWrapperMap.containsKey(contract.Contract_Number__c)){
                    closureValidationResponseWrapperMap.put(contract.Contract_Number__c,cvrWrapper);
                }
            }
        }

        LMSContractValidationIntegrationHandler.performDML();
        return closureValidationResponseWrapperMap;
    }

    /**
     * @description Created this function to return Response By The Closure API as a wrapper.
     * @author Deepesh Bansal | 09-03-2026
     * @param response 
     * @return ClosureValidationResponseWrapper
     **/
    private ClosureValidationResponseWrapper getContractClosureValidationWrapper(IntegrationUtility.ResponseWrapper response){
        ClosureValidationResponseWrapper contractClosureValidationWrapper = new ClosureValidationResponseWrapper();
        Map<String, Object> result;
        if (response != null){
            result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);
            String responseStatus =result.containsKey('status') ? (string)result.get('status') : '';
            if(response.statusCode == 200 && responseStatus.equalsIgnoreCase('success')){
                contractClosureValidationWrapper.isSuccess = true;
                contractClosureValidationWrapper.message = result.containsKey('message') ? (string)result.get('message') : '';
                contractClosureValidationWrapper.responseCode = String.valueOf(response.statusCode);
            }
            else{
                String apiErrorMessage;
                Map<String, Object> errorMap;
                if(result.containsKey('error')) {
                    errorMap = (Map<String, Object>)result.get('error');
                }
                List<Object> messagesList = (List<Object>) errorMap.get('messages');
                apiErrorMessage = (String) messagesList[0];
                contractClosureValidationWrapper.isSuccess = false;
                contractClosureValidationWrapper.message = String.isNotBlank(apiErrorMessage) ? apiErrorMessage : 'Closure Vaidation API Failed. Please Sendback.';
                contractClosureValidationWrapper.responseCode = String.valueOf(response.statusCode);
            }
        } else{
            contractClosureValidationWrapper.isSuccess = false;
            contractClosureValidationWrapper.message = 'Response is Blank. Please contact admin.';
            contractClosureValidationWrapper.responseCode = '';
        }
        return contractClosureValidationWrapper;
    }

    /**
    * @description wrapper class used to Construct wrapper from the Response from Closure API
    **/
    public class ClosureValidationResponseWrapper{
        public Boolean isSuccess;
        public String responseCode;
        public String message;
    }

    /**
    * @description Wrapper class to hold the API response for Contract Closure Validation
    **/
    public class ContractClosureValidationResponseWrapper {
        public String success;
        public String data;
    }
}