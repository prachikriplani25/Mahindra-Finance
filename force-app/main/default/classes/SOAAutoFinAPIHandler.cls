/**
** @author        Apoorva Agrawal
** @date          16/10/2024
** @description   This class is used to get the SOA Report for AutoFin Contracts
** Test class :   SOAAutoFinAPIHandler Test
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva Agrawal      16/10/2024       MT-2822      Initial Version
**
*/
public without sharing class SOAAutoFinAPIHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
     @AuraEnabled
    public static IntegrationUtility.ResponseWrapper getSOAReport(String contractNumber, String empCode, string appDate, String appNo, String signature, String opptyId) {
        return callSOAReportAPI(contractNumber, empCode, appDate, appNo, signature, opptyId);
    }
    
    /**
    * @description Calling SOA Report AutoFin API
    * @param inputVariables  List of Opportunity
    */
    public static IntegrationUtility.ResponseWrapper callSOAReportAPI(String contractNumber, String empCode , String appDate , String appNo , String signature , String opptyId) {
    
       
        SOAAutoFinAPIRequestWrapper requestBody = new SOAAutoFinAPIRequestWrapper();
        IntegrationUtility.ResponseWrapper response;
        Map<String, Object> result;
        Object responseData;
     
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        if(contractNumber != null && String.isNotBlank(opptyId)){
           List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.SOA_AUTOFIN_API);
            if(!masterList.isEmpty()){
                string UpendString = '{"ContractNo":"'+contractNumber+'","EmpCode":"'+empCode+'","fromDate":"'+appDate+'", "appn_no":"'+appNo+'"}';
                system.debug(LoggingLevel.INFO,'Nk Endpoint'+ masterList[0].End_Point_URL__c);
           		utilityInstance = new IntegrationUtility(masterList[0]);
                utilityInstance.requestInstance.request = UpendString;
            }else{
                throw new GenericException('Master record not found with name '+GlobalConstants.SOA_AUTOFIN_API);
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
    
   
     /**
    * @description wrapper for details for Object
    */
    public class SOAAutoFinAPIRequestWrapper{
        /*property for holding Dealer Code*/
        public String ContractNo;
        public String EmpCode;
        public Date  appDate;
        public String appn_no;
        public String signature;
    }
    
    /** @description wrapper for output variable to flow */
    public class SOAAutoFinAPIResponseWrapper{
        public Integer contractNo;
        public Date fromDate;
        public Integer afcRate;
        public String generatedFrom;
        public Integer empcode;
        public DateTime dateOfGen;
        public String browser;
        public String ipAddress;
        public String imageurl;
        public String signature;
        public String appn_no;
       
    }

}