/**
 * @description       : The handler class to check status of eNach API
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 06-28-2023
 * @last modified by  : Pragya Awasthi 
**/

public without sharing class ENachStatusCheckIntegrationHandler extends IntegrationHandler{
    
    Integration_Checklist__c  integChecklist; 
    
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    * This method will return request which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList){
        if (recordList.isEmpty()) {
            return null;
        } 
        else {
            for (Object objParam : recordList) {
                if (objParam instanceof Integration_Checklist__c ) {
                    integChecklist = (Integration_Checklist__c ) objParam;
                } 
            }
        }
        return new List<String>{
            dataGenerator()
        };          
    }
    
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data if the minimal required inputs for that 
    * interface are already added into parameter
    * @author Rohit Goel | 07-19-2023 
    * @return String 
    **/
    public String dataGenerator(){
        
        // Added safe navigation operator everywhere to avoid null pointer exception.
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        
        // Added the same reference number i.e. being passed in the integration checklist record.
        jsonObj.writeStringField('trxn_no', integCheckList.Reference_ID__c);
        jsonObj.writeStringField('merchantid', App_Constants__mdt.getInstance('eNach_MerchantId')?.Value__c);
        jsonObj.writeStringField('subbillerid', App_Constants__mdt.getInstance('eNach_SubbillerId')?.Value__c);
        jsonObj.writeStringField('consumer_ref_no', integCheckList.Identifier_Number__c);
        
        DateTime dt = integCheckList.CreatedDate ; 
        String setCreatedDate = dt.format('dd-MMM-yyyy');
        jsonObj.writeStringField('created_date', setCreatedDate);
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }

    /**
    * @description This method get document content from dms and create new integration checklist record everytime
    * @author Rohit Goel | 07-20-2023 
    * @param applicantId 
    * @param bankDetailId 
    * @param aadharNo 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper geteNachStatus(Id applicantId, Id bankDetailId){
     
        IntegrationUtility.ResponseWrapper response;
   
        Integration_Checklist__c existingIntegrationList = IntegrationService.getLatestIntegrationChecklist(applicantId, bankDetailId, GlobalConstants.ENACH_INTEGRATION_MASTER);
        
        if(existingIntegrationList != null){
            
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            
            Integration_Checklist__C integrationChecklist = new Integration_Checklist__c();
            integrationChecklist.Banking_Detail__c = existingIntegrationList.Banking_Detail__c;
            integrationChecklist.Parent__c = existingIntegrationList.Id;
            integrationChecklist.Reference_ID__c = uuId.getValue();
            
            ENachStatusCheckIntegrationHandler handler = new ENachStatusCheckIntegrationHandler();
            IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.ENACH_STATUS_CHECK_INTEGRATION_MASTER);
            utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{existingIntegrationList}).get(0); 
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            response = utilityInstance.initiateCallout();
        }else{
            throw new GenericException('ER0042',true);
        }
        
        Boolean isSuccess = false;
        if(response!=null && response.statusCode == 200){
            ENachResponseWrapper eNachStatusCheckResponse = ENachResponseWrapper.parse(response.response);
            Banking_Detail__c  bankingDetails = new Banking_Detail__c (Id = bankDetailId,
                                                                        Mandate_Status__c = eNachStatusCheckResponse.status);
                                                    
            UPDATE as system bankingDetails;
            isSuccess = true; 
        }
        return response;
    }
}