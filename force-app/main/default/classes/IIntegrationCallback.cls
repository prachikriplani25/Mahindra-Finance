/**
* @author Salesforce.com
* @description This interface is used to create handler for callback apex rest service 
*/
public Interface IIntegrationCallback {

    /**
    * @description execute method
    * @param request RestRequest
    * @param response RestResponse
    * @param callbackChecklist instance of Integration_Checklist__c
    * @return parent integration checklist
    */
    Integration_Checklist__c execute(RestRequest request, RestResponse response,
                                     Integration_Checklist__c callbackChecklist);
    
}