/**
** @author        Abdul
** @date          05/07/2023
** @description   This class is used to fetch the signed document from Esign
** Test class : ESignDocumentRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            05/07/2023     UDBTEY-1530    Initial Version
**
*/
public inherited sharing class ESignDocumentIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    *  @description To defer the DML operation
    */
    public static void deferDML(){
        skipDML = true;
    }

    /**  
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
	*/
	public List<Object> generateRequest(List<Object> recordList){
    
        Integration_Checklist__c  intgChecklist;
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                 if (objParam instanceof Integration_Checklist__c) {
                    intgChecklist = (Integration_Checklist__c) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(intgChecklist)
        };
     }
    
    /**
    * @description This method generated request body
    * @param  intgChecklist
    * @return String
    */
    public String dataGenerator(Integration_Checklist__c intgChecklist){
        
        JSONGenerator jsonObj = JSON.createGenerator(true);
        
        jsonObj.writeStartObject();
        jsonObj.writeStringField('document_id',intgChecklist.Document_Id__c);
        jsonObj.writeStringField('docket_id',intgChecklist.Docket_Id__c);
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    
    /**
    * @description This function is created to create request for E-Signature. We are also creating a integration checklist record against every new request made which will contain the 
    * response of E-Singature request. This method needs to be called from ESignServiceClass.
    * @param docChecklistRecord 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getEsignedDocument(Document_Checklist__c docChecklistRecord){
        IntegrationUtility.ResponseWrapper response;
        Integration_Checklist__c existingIntegrationCheckRecord;

        List<Integration_Checklist__c> existingIntegrationList = [SELECT Id, Status__c,Loan__c,Document_Id__c,
                                                                        Docket_Id__c,Response__c  
                                                                     FROM Integration_Checklist__c
                                                                     WHERE Document_Checklist__c = :docChecklistRecord.Id And 
                                                                           Is_Latest__c = true And 
                                                                           Integration_Master__r.Name =: GlobalConstants.ESIGN_INTEGRATION_MASTER
                                                                     WITH SYSTEM_MODE];
        if(existingIntegrationList.size() > 0){
            existingIntegrationCheckRecord = existingIntegrationList[0];
   
            utilityInstance = new IntegrationUtility(GlobalConstants.ESIGN_DOCUMENT_API);
            if(skipDML){
            	utilityInstance.deferDML();
            }
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
            integrationChecklist.Parent__c = existingIntegrationCheckRecord.Id;
            integrationChecklist.Document_checklist__c = docChecklistRecord.Id;
            integrationChecklist.Loan__c = docChecklistRecord.Loan__c;
            integrationChecklist.Reference_ID__c = uuId.getValue();
            ESignDocumentIntegrationHandler handler = new ESignDocumentIntegrationHandler();
            utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{
                                                                    existingIntegrationCheckRecord  
                                                                }).get(0);
           
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            response = utilityInstance.initiateCallout();
            System.debug(LoggingLevel.DEBUG,'response'+ response);     
        }
    
        return response;
    }  
    
    /**
    *  @description To perform the DML operation
    */
     public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
    }
}