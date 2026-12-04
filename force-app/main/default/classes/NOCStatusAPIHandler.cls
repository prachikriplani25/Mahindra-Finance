/**
** @author        Sayalee 
** @date          18/11/2025
** @description   This class is used to call NOC Status API
** --------------------------------------------------------------------------------------------
** Developer          Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee      	18/11/2025       MT-13334      Initial Version
**
*/
public class NOCStatusAPIHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Calling NOC Status API
    * @param loanApplication  Opportunity
    * @return ResponseWrapper
    */
    public static IntegrationUtility.ResponseWrapper callNOCStatusAPI(Opportunity loanApplication) {
		
       	IntegrationUtility.ResponseWrapper response;
        try{
            
        if(String.isNotBlank(loanApplication.Parent_Contract_Number__c)){
                     
            utilityInstance = new IntegrationUtility(GlobalConstants.NOCStatusAPI);
           
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                             Is_Latest__c = true,
                                                                                             Loan__c = loanApplication.Id);
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
                
            NOCStatusAPIHandler.NOCStatusRequestWrapper requestBody = new NOCStatusAPIHandler.NOCStatusRequestWrapper();
            requestBody.contractNumber = loanApplication.Parent_Contract_Number__c != null ? loanApplication.Parent_Contract_Number__c : '';
            
            utilityInstance.requestInstance.request = JSON.serialize(requestBody);
                
            response = utilityInstance.initiateCallout();
        }
        
        return response;
            
        }catch(Exception e){
            throw new GenericException('ER0073',true);// throwing Exception - Error in calling NOC Status API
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
    * @description wrapper for Request
    */
    public class NOCStatusRequestWrapper{
        public String contractNumber;
    }

}