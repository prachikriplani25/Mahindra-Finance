/**
** @author        Snehil Jaiswal
** @date          13/11/2024
** @description   This class is used to fetch the group exposure
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Snehil Jaiswal         13/11/2024     MT-3389	    Initial Version
**
*/
public inherited sharing class GroupExposureIntegrationHandler extends IntegrationHandler{
    private static IntegrationUtility utilityInstance;
    
	/**  
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
	*/
	public List<Object> generateRequest(List<Object> recordList){
    
        String cifId = '';
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                 if (objParam instanceof String) {
                    cifId = (String) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(cifId)
        };
     }
    /**
    * @description This method generated request body
    * @param  cifid
    * @return String
    */
    public String dataGenerator(String cifId){
        
        JSONGenerator jsonObj = JSON.createGenerator(true);
        
        jsonObj.writeStartObject();
        //jsonObj.writeStringField('contract_number', '');  
        jsonObj.writeFieldName('cluster_id');
        jsonObj.writeStartArray();
        jsonObj.writeString(cifId);
        jsonObj.writeEndArray();
        jsonObj.writeEndObject();
        return jsonObj.getAsString().replaceAll('\\\\','');   
    }
    /**
    * @description This function is created to create request for E-Signature. We are also creating a integration checklist record against every new request made which will contain the 
    * response of E-Singature request. This method needs to be called from ESignServiceClass.
    * @param docChecklistRecord 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getGroupExposure(String cifNumbers, String applicationId){
        try{
        IntegrationUtility.ResponseWrapper response;
        utilityInstance = new IntegrationUtility(GlobalConstants.GROUP_EXPOSURE_API);
        utilityInstance.deferDML();     
        // Unique Reference Id to be passed in the request
        Uuid uuId = new Uuid(); 
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
        integrationChecklist.Reference_ID__c = uuId.getValue();
        integrationChecklist.Loan__c = applicationId;
        integrationChecklist.Is_Latest__c = true;
        GroupExposureIntegrationHandler handler = new GroupExposureIntegrationHandler();
        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{
            cifNumbers
                }).get(0);
        
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;
        response = utilityInstance.initiateCallout();
    
        return response;
        }catch(Exception e){
            throw new GenericException('ER0087',true);
        }
        
    }  
    
}