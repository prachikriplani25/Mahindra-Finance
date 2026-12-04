/**
** @author        Abdul
** @date          30/05/2025
** @description   This class is a handler used to check the Esign status
** Test class : ESignStatusRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            30/05/2023     UDBTEY-1530    Initial Version
**
*/
public inherited sharing class ESignStatusIntegrationHandler extends IntegrationHandler{
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    *  @description To defer the DML operation
    */
    public static void deferDML(){
        skipDML = true;
    }
   
    /** 
    * @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
    */
    public List<Object> generateRequest(List<Object> recordList){
        Integration_Checklist__c  intgChecklist;
        if (recordList.isEmpty()) {
            return null;
        } else {
            // Rohit Goel : Added all the required objects.
            for (Object objParam : recordList) {
                if (objParam instanceof Integration_Checklist__c ) {
                    intgChecklist = (Integration_Checklist__c ) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(intgChecklist)
        };
    }
        
    /** 
    * @description : This method generated request body
    * @param intgChecklist 
    * @return : String
    */  
    public String dataGenerator(Integration_Checklist__c  intgChecklist){
        // Added safe navigation operator everywhere to avoid null pointer exception.
        JSONGenerator jsonObj = JSON.createGenerator(true);
            jsonObj.writeStartObject();
            // Rohit Goel : Added the same reference number ie being passed in the integration checklist record.
            jsonObj.writeStringField('document_id', intgChecklist.Document_Id__c);
       
            jsonObj.writeEndObject();
            return jsonObj.getAsString();
    }
      
    /**
     * @description
     * @param docChecklistRecord
     * @return IntegrationUtility.ResponseWrapper
     */  
    public static IntegrationUtility.ResponseWrapper geteSignStatus(Document_Checklist__c docChecklistRecord){
        IntegrationUtility.ResponseWrapper response;
        Integration_Checklist__c existingIntegrationCheckRecord = IntegrationService.getLatestIntegrationChecklist(docChecklistRecord.Id,GlobalConstants.ESIGN_INTEGRATION_MASTER);

        if(existingIntegrationCheckRecord != null){
            utilityInstance = new IntegrationUtility(GlobalConstants.ESIGN_STATUS_CHECK_INTEGRATION_MASTER);
            if(skipDML){
            	utilityInstance.deferDML();
            }
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
            integrationChecklist.Reference_ID__c = uuId.getValue();
            integrationChecklist.Parent__c = existingIntegrationCheckRecord.Id;
            integrationChecklist.Loan__c = docChecklistRecord.Loan__c;
            integrationChecklist.Document_checklist__c = docChecklistRecord.Id;
            ESignStatusIntegrationHandler handler = new ESignStatusIntegrationHandler();
            utilityInstance.requestInstance.request = (String)handler.generateRequest(
                																new List<Object>{
                                                                                    existingIntegrationCheckRecord  
                                                                                }).get(0);
           
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            
            response = utilityInstance.initiateCallout();

            Map<String,String> signerIdApplicantIdMap = new Map<String,String>();
            Map<String, Object> jsonMap = (Map<String, Object>)JSON.deserializeUntyped(response.response);
            String status = (String) jsonMap.get('status');  
            
            if(status == 'success'){
                if(existingIntegrationCheckRecord.Response__c != null){
                    ESignResponseWrapper esginResponsewrappper = ESignResponseWrapper.parse(existingIntegrationCheckRecord.Response__c);
                    for(ESignResponseWrapper.SignerInfo signerInfo :  esginResponsewrappper.signer_info){
                        signerIdApplicantIdMap.put(signerInfo.signer_id, signerInfo.signer_ref_id);
                    }
                    EsignStatusResponseWrapper esignStatusWrapper = EsignStatusResponseWrapper.parse(response.response);
                    if(signerIdApplicantIdMap != null && signerIdApplicantIdMap.size() > 0 ){
                        for(EsignStatusResponseWrapper.SignerInfo signerInfo :  esignStatusWrapper.signer_info){
                            signerInfo.signer_id = signerIdApplicantIdMap.containsKey(signerInfo.signer_id) ? 
                                                   signerIdApplicantIdMap.get(signerInfo.signer_id) : 
                            					   signerInfo.signer_id;
                        }
                    }
                    response.response = JSON.serialize(esignStatusWrapper);
                }else{
                    throw new GenericException('ER0031',true);
                }
            }
        }else{
            throw new GenericException('ER0042',true);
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