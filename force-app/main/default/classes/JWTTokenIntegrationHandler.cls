public without sharing class JWTTokenIntegrationHandler extends IntegrationHandler {

       /** 
* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
* @param recordList
* @return json request
*/
    public List<Object> generateRequest(List<Object> recordList){
        return null;
   }
    
    /**
* @description This method generated request body
* @return json request
*/
    public String dataGenerator(){
        
        return null;
    }
    
    /**
* @description This function is created to create request for sending notification to OneApp. We are also creating a integration checklist record against every new request made which will contain the 
* response of notification request. This method needs to be called from Apex Action.
* @param applicationId  
* @return IntegrationUtility.ResponseWrapper 
**/
    public static IntegrationUtility.ResponseWrapper getJWTToken(String documentId){
        IntegrationUtility.ResponseWrapper response;
        
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.JWT_TOKEN);
        System.debug('@@@ Master' + masterList.size());
        if(masterList.size() > 0 ){
            Integration_Master__c masterRecord = masterList[0];
            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                masterRecord.Integration_Checklists__r[0]: 
            null;
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                Document_Checklist__c  = documentId,
                Integration_Master__c = masterRecord.Id,
                Is_Latest__c = true,
                Reference_ID__c = uuId.getValue());
            IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
            system.debug('utilityInstance::::'+utilityInstance);
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            response = utilityInstance.initiateCallout();
            system.debug('response:::'+response);
        }
        return response;
    }
}