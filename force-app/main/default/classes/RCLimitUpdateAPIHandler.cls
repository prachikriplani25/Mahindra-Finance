/**
** @author        Gutha Yashwanth
** @date          13/08/2024
** @description   This class is used to call RC Limit Update API
** Test class :   RCLimitUpdateAPIHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Gutha Yashwanth      13/08/2024       MT-1277      Initial Version
**
*/
public without sharing class RCLimitUpdateAPIHandler extends IntegrationHandler{
    public static string RC_LIMIT_UPDATE_SUCCESSFUL ='RC Limit Update API Successful';
    public static String RC_LIMIT_UPDATE_ERROR ='RC Limit Update API Error';
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Calling RC Limit Update API
    * @param inputVariables string dealerCode
    * @param inputVariables string opptyId
    */
    public static Opportunity callRCLimitUpdateAPI(String opptyId) {
        
        Opportunity loanApplication;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        if(String.isNotBlank(opptyId)){
            
            utilityInstance = new IntegrationUtility(GlobalConstants.RC_LIMIT_Update_API);
            
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                         Is_Latest__c = true,
                                                                                         Loan__c = opptyId);
            
            loanApplication = [Select Id,Name,Application_Number__c,DO_Number__c,DO_Issuance_Date__c,
                               Sanctioned_Loan_Amount__c,LMS_Integration_Status__c,Retry_Count__c,Contract_Type__c,
                               (SELECT Id,Dealer_Broker_Code__c FROM Loan_Assets__r)
                               FROM Opportunity 
                               WHERE Id =: opptyId WITH SYSTEM_MODE];
                
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            
            RCLimitUpdateAPIHandler.RCUpdateAPIRequestWrapper requestBody = new RCLimitUpdateAPIHandler.RCUpdateAPIRequestWrapper();
            requestBody.entityType = GlobalConstants.DEALER;
            requestBody.entityCode = loanApplication.Loan_Assets__r[0].Dealer_Broker_Code__c;
            requestBody.doNumber = string.valueOf(loanApplication.DO_Number__c);
            requestBody.doDate = loanApplication.DO_Issuance_Date__c.format();
            requestBody.applicationNumber = string.valueOf(loanApplication.Application_Number__c);
            requestBody.contractNumber = string.valueOf(loanApplication.Application_Number__c);
            requestBody.financeAmount = string.valueOf(loanApplication.Sanctioned_Loan_Amount__c);
            //requestBody.userId = getUserId(opptyId);
            //requestBody.contractType =getMetadataValue('Contract_Type_'+loanApplication.Contract_Type__c);
            utilityInstance.requestInstance.request = JSON.serialize(requestBody);
            
            IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();
            if(response.statusCode == 200 && response.response !=null && response.response !=''){
                RCUpdateAPIResponseWrapper RCAPIResponse = (RCUpdateAPIResponseWrapper)JSON.deserialize(response.response,RCUpdateAPIResponseWrapper.class);
                if(RCAPIResponse.status == GlobalConstants.SUCCESS){
                    loanApplication.put('LMS_Integration_Status__c', RC_LIMIT_UPDATE_SUCCESSFUL);
                    loanApplication.put('Retry_Count__c' , 0 );
                    loanApplication.put('Retry_LMS_Integration__c', false );
                }
            }else{
            	loanApplication.put('LMS_Integration_Status__c', RC_LIMIT_UPDATE_ERROR);
                loanApplication.put('Retry_Count__c' , loanApplication.Retry_Count__c+1 );
                loanApplication.put('Retry_LMS_Integration__c', false );
            }  
            
        }   
       
        utilityInstance.save();
        
        update as system loanApplication;
        
        return loanApplication;
    }
    /**
     * @description Created this function to return Owner SAP_Id__c value.
     * @author Krishna Chandra Talluri | 29-05-2025 
     * @param applicationId 
     * @return String 
     **/
    public static String getUserId(Id applicationId){
        List<Case> caseList = new List<Case>();
        String userSAPId;
        User userRec;
        caseList = [SELECT Loan_Application__c, Type, TYPEOF Owner WHEN User THEN SAP_Id__c END FROM Case WHERE Type =:GlobalConstants.DISBURSEMENT AND Loan_Application__c =:applicationId];
        if(!caseList.isEmpty() && caseList != null){
            if(caseList[0].Owner instanceof User){
                userRec = caseList[0].Owner;
            }
        }
        userSAPId = userRec != null ? userRec.SAP_Id__c : null;
        return userSAPId;
    }
    
    public String getContractType(Id applicationId){
        return '';
    }
    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Rohit Goel | 06-08-2023 
     * @param instanceName 
     * @return String 
     **/
    public static String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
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
    public class RCUpdateAPIRequestWrapper{
        /*property for holding Dealer Code*/
        public String entityType;
        public String entityCode;
        //public String dealerCode;
        public String doNumber;
        public String doDate;
        public String contractNumber;
        public String applicationNumber;
        public String financeAmount;
       // public String contractType;
       // public String userId;
    }
    /**
    * @description wrapper for details for Object
    */
    public class RCUpdateAPIResponseWrapper{
        public String status;
        public String message;
    }
}