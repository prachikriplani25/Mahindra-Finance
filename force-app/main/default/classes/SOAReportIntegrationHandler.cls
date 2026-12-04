/**
** @date          05/05/2026
** @description   This class is used to get the SOA Report for both autofin and finnone
** Test class :   TBD
*/
public with sharing class SOAReportIntegrationHandler extends IntegrationHandler{
    
    private static final String GENERATE_SOA_REPORT = 'GenerateSOAReportNew'; 
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    private static User currentUser;
    
    public static IntegrationUtility.ResponseWrapper getSOAReport(String opptyId, String contractNumber) {
        if(currentUser == null){
            currentUser = [Select Id, SAP_Id__c from User where Id =: UserInfo.getUserId()];
        }
        return callSOAReportAPI(opptyId,contractNumber, currentUser.SAP_Id__c, '');
    }
    
    /**
    * @description Calling SOA Report  API
    * @param inputVariables  List of Opportunity
    */
    private static IntegrationUtility.ResponseWrapper callSOAReportAPI(String opptyId,String contractNumber, String empCode , String appDate) {
    
       
        SOAReportIntegrationHandler requestBody = new SOAReportIntegrationHandler();
        IntegrationUtility.ResponseWrapper response;
        Map<String, Object> result;
        Object responseData;
     
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        if(contractNumber != null && String.isNotBlank(opptyId)){
           List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GENERATE_SOA_REPORT);
            App_Constants__mdt soaConsumingApp  = App_Constants__mdt.getInstance('SOA_Consuming_App');
            if(!masterList.isEmpty()){
                string UpendString = '{"ContractNo":"'+contractNumber+'","CONSUMING_APP":"'+soaConsumingApp.Value__c+'", "User":"'+empCode+'","SOA_UPTO_DAT":"'+appDate+'"}';
           		utilityInstance = new IntegrationUtility(masterList[0]);
                utilityInstance.requestInstance.request = UpendString;
            }else{
                throw new GenericException('Master record not found with name '+GENERATE_SOA_REPORT);
            }
           
            
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                         Is_Latest__c = true,
                                                                                         Loan__c = opptyId);
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
            
            response = utilityInstance.initiateCallout();
                
        }   
        if(!integrationChecklists.isEmpty()){
            upsert integrationChecklists;
        }
        performDML();
        return response;
    }

    /**
    * @description Perform DML
    **/
    public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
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

}