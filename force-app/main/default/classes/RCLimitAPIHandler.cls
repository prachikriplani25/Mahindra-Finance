/**
** @author        Sayalee Kulkarni
** @date          06/05/2024
** @description   This class is used to call RC Limit API
** Test class :   RCLimitAPIHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      06/05/2024       UT-1504      Initial Version
**
*/
public without sharing class RCLimitAPIHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Calling RC Limit API
    * @param inputVariables  List of Opportunity
    */
    public static Map<String,String> callRCLimitAPI(String dealerCode, String opptyId) {
    
        Map<String,String> RCAPIResponseWithDealerCode;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        if(String.isNotBlank(dealerCode) && String.isNotBlank(opptyId)){
            
         
            utilityInstance = new IntegrationUtility(GlobalConstants.RC_LIMIT_API);
           
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                             Is_Latest__c = true,
                                                                                             Loan__c = opptyId);
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
                
            RCLimitAPIHandler.RCAPIRequestWrapper requestBody = new RCLimitAPIHandler.RCAPIRequestWrapper();
            requestBody.entityType = GlobalConstants.DEALER;
            requestBody.entityCode = dealerCode;
            
            utilityInstance.requestInstance.request = JSON.serialize(requestBody);
                
            response = utilityInstance.initiateCallout();
                
           if(response.statusCode == 200){
                RCAPIResponseWithDealerCode = new Map<String,String>();
               // Map<String,String> RCAPIResponseMap = (Map<String,String>)JSON.deserialize(response.response,Map<String,String>.class);
             	RCAPIResponseWithDealerCode.put(dealerCode, response.response);
                integrationChecklists.add(response.checklistRecord);
                for(ContentVersion version: response.versionList){
                version.FirstPublishLocationId = response.checklistRecord.id;
                contentVersionList.add(version);
            }
           }    
            
        }   
        // if(!integrationChecklists.isEmpty()){
        //     upsert integrationChecklists;
        // }
        // if(!contentVersionList.isEmpty()){
        //     upsert contentVersionList;
        // }  
        //IntegrationUtility.createChecklist();
        
        return RCAPIResponseWithDealerCode;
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
    public class RCAPIRequestWrapper{
        /*property for holding Entity Type*/
        public String entityType;
        /*property for holding Dealer Code*/
        public String entityCode;
    }
    
    /** @description wrapper for output variable to flow */
    public class OutputVariables{
        public Decimal amount;
        @InvocableVariable public String dealer_Code;
        public String dealer_End_Date;
        public Integer rc_Updated;
    	public Integer count;
        public Integer no_Of_Busi_Done;
        public Integer aging_Days;
        public Integer max_Allowable_Lmt_Dys;
        public Integer rc_Pending;
    	public Decimal rc_Amt_Pending;
    }

}