/**
** @author        Rajat Bhatt
** @date          15/October/2024
** @description   This class is used to call PCL API
** Test class :   PCLAPIHandler
** --------------------------------------------------------------------------------------------
** Developer          Date            Story          Description
** --------------------------------------------------------------------------------------------
** Rajat Bhatt      15/Oct/2024       MT-2801      Initial Version
**
*/
public without sharing class PCLAPIHandler extends IntegrationHandler{
    

    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Calling Autofin and Finnone PCL API
    * @param loanApplication  Opportunity
    * @return ResponseWrapper
    */
    public static IntegrationUtility.ResponseWrapper callPCLAPI(Opportunity loanApplication) {
		
        try{
		
       	IntegrationUtility.ResponseWrapper response;

        //MT-18857
        Id pclLoanId = loanApplication.Id;

        // Read all PCL request fields from the saved loan application.
        loanApplication = [SELECT Id, Parent_Contract_Number__c, BE_Code__c,
                            Contract_Type__c, WL_Product_Type__c
                            FROM Opportunity
                            WHERE Id = :pclLoanId
                            WITH SYSTEM_MODE]; 
        //MT-18857

        if(String.isNotBlank(loanApplication.Parent_Contract_Number__c)){
                     
            utilityInstance = new IntegrationUtility(GlobalConstants.PCL_API);
           
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                             Is_Latest__c = true,
                                                                                             Loan__c = loanApplication.Id);
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
                
            Boolean useCustomerCode = (loanApplication.Contract_Type__c == GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE && loanApplication.WL_Product_Type__c != null && loanApplication.WL_Product_Type__c == GlobalConstants.WL_PRODUCT_TYPE_PAIBTWA); //MT-18857

            PCLAPIHandler.PCLAPIRequestWrapper requestBody = new PCLAPIHandler.PCLAPIRequestWrapper();
            requestBody.Agreement_No = loanApplication.Parent_Contract_Number__c != null ? loanApplication.Parent_Contract_Number__c : '';
            //requestBody.Emp_Code = loanApplication.BE_Code__c != null ? loanApplication.BE_Code__c : ''; //Commented for MT-18857
            requestBody.Emp_Code = useCustomerCode ? 'CUSTOMER' : (loanApplication.BE_Code__c != null ? loanApplication.BE_Code__c : ''); //MT-18857

            utilityInstance.requestInstance.request = JSON.serialize(requestBody);
                
            response = utilityInstance.initiateCallout();
        }
        
        return response;
        }catch(Exception e){
            system.debug(e.getMessage());
            system.debug(e.getStackTraceString());            
            throw new GenericException('ER0069',true);//throwing exception - Error in calling PCL API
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
    public class PCLAPIRequestWrapper{
        public String Agreement_No;
        public String Emp_Code;
    }
   
    
    public class SinglePCLResponse {
        
        public String responseMessage {get;set;}
        public String accountType {get;set;}
        public String Source {get;set;}
        public String closureAmount {get;set;}
        public String contract_number {get;set;}
        public String eligibility {get;set;}
        public String eligibility_Remarks {get;set;}
        public List<chargeTypes> chargeTypes {get;set;}
        
    }
    
    // Inner class for chargeTypes
    public class chargeTypes {
        public String chargeDescription {get;set;}
        public String chargeAmount {get;set;}
    }



}