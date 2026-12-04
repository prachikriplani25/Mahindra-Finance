/**========================================================================================
* @name LMSFetchLANNumberIntegrationHandler
* @description The handler class to fetch LAN No.
* Created Date: [17/07/2023]
* Created By: Pragya Awasthi 
===========================================================================================*/
public with sharing class LMSFetchLANNumberIntegrationHandler extends IntegrationHandler{

    /** 
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    * This method will return request which is required for the integration
    * @param recordList
    * @return json 
    */
    public List<Object> generateRequest(List<Object> recordList){
        Opportunity loanApp;
        if (recordList.isEmpty()) {
            return null;
        } 
        else {
            for (Object objParam : recordList) {
                if (objParam instanceof Opportunity ) {
                    loanApp = (Opportunity) objParam;
                } 
            }
        }
        return new List<String>{
            dataGenerator(loanApp)
       };          
    }
    
    /** 
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data if the minimal required inputs for that interface are already added into parameter
    * This method will return request data which is required for the integration 
    * @param loanApp
    * @return json request
    */    
    public String dataGenerator(Opportunity loanApp){
        // Added safe navigation operator everywhere to avoid null pointer exception.
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        jsonObj.writeFieldName('requestHeader');
        jsonObj.writeStartObject();
        jsonObj.writeStringField('tenantId', App_Constants__mdt.getInstance('lms_tenantId')?.Value__c);
        jsonObj.writeFieldName('userDetail');
        jsonObj.writeStartObject();
        jsonObj.writeStringField('userCode', App_Constants__mdt.getInstance('lms_userCode')?.Value__c);
        jsonObj.writeStringField('branchId', App_Constants__mdt.getInstance('lms_branchId')?.Value__c);
        jsonObj.writeEndObject();
        jsonObj.writeEndObject();
        jsonObj.writeStringField('applicationFileNumber', loanApp.Application_Number__c);
        jsonObj.writeStringField('requestChannel', App_Constants__mdt.getInstance('lms_requestChannel')?.Value__c);
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    
    /**
    * @description This method gets Loan Account Number from the Loan Application
    * @param loanAppId Loan Application Id 
    * @return response wrapper
    */ 
    public static IntegrationUtility.ResponseWrapper getLoanAccountNumber(Id loanAppId){

        IntegrationUtility.ResponseWrapper response;
        SobjectAccessDecision oppRecord = Security.StripInaccessible(AccessType.READABLE, [SELECT ID, Application_Number__c FROM Opportunity where Id = :loanAppId LIMIT 1],TRUE);
        
        List<Opportunity> oppList = (List<Opportunity>)oppRecord.getRecords();
        if(oppList.isEmpty()){
            throw new GenericException('No Opportunity found', true);          
        }
        
        Opportunity opp = oppList[0];
        
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null, opp.Id, GlobalConstants.LMS_LAN_MASTER);
        
        //if existingChecklist so make it's isLatest false and create new IntegChecklist
        if(masterList.size() > 0){
            Integration_Master__c masterRecord = masterList[0];
            
            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                                                                        masterRecord.Integration_Checklists__r[0] : 
                                                                    	null;
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Loan__c = opp.Id,
                                                                                       Integration_Master__c = masterRecord.Id,
                                                                                       Is_Latest__c = true);
            IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
           
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__C();
            
            LMSFetchLANNumberIntegrationHandler handler = new LMSFetchLANNumberIntegrationHandler();
            utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{opp}).get(0); 
			utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            response = utilityInstance.initiateCallout();
            //Added CRUD check
            if(existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()){
                update new Integration_checklist__c( Id= existingCheckListRecord.Id, Is_Latest__c = false);
            }
        }
        else{
            throw new GenericException('ER0042',true);
        }
        
        if(response != null && response.statusCode == 200){
            LMSLanWrapper lanResponse = LMSLanWrapper.parse(response.response);
            Opportunity loanApp = new Opportunity (Id = opp.Id, Loan_Account_Number__c = lanResponse.payload[0].loanAccountNumber);
            if (Schema.sObjectType.Opportunity.isUpdateable()){
                update loanApp;
            }
        }
        return response;
    }
}