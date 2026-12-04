/**
** @author        Deepesh Bansal
** @date          14/10/2024
** @description   This class is for Eligibility Check integration
** Modification Log:
** Test class : EligibilityCheckIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       14/10/2024      Initial Version
**
*/
public with sharing class EligibilityCheckIntegrationHandler {
    /** 
     * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
     * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
     * @param recordList
     * @return list of object
     */
    public List<Object> generateRequest(List<Object> recordList){
        Integration_Master__c intgMasterRec;
        Opportunity loanRec;
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Integration_Master__c) {
                    intgMasterRec = (Integration_Master__c) objParam;
                } else if (objParam instanceof Opportunity) {
                    loanRec = (Opportunity) objParam;
                }
            }
        }
        return new List<String>{
             dataGenerator(loanRec, intgMasterRec)
        };
        
    }

    /**
    * @description This method generated request body
    * @param loan
    * @param intMaster
    * @return json request
    */
    private String dataGenerator(Opportunity loan, Integration_Master__c intMaster){
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();      
        jsonObj.writeStringField('Search_Type', GlobalConstants.TOPUP);
        jsonObj.writeStringField('Customer_ID', '');
        jsonObj.writeStringField('Cluster_ID', '');
        jsonObj.writeStringField('Agreement_No', loan.Parent_Contract_Number__c != null ? loan.Parent_Contract_Number__c : ''); //Contract Number 
        jsonObj.writeObjectField('Mobile_No','');
        jsonObj.writeStringField('Reg_No', '');
        jsonObj.writeStringField('Chassis_No', '');
        jsonObj.writeStringField('Eng_No', '');
        jsonObj.writeStringField('Emp_Code', loan.BE_Code__c != null ? loan.BE_Code__c : '');
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    
    /**
     * @description : This method is used to get document estamped
     * @param applicationId : Loan application record id
     * @return : returns CustomerDetailsRequestWrapper
     */  
    public static IntegrationUtility.ResponseWrapper getEligibilityCheck(Id applicationId){
        
        IntegrationUtility.ResponseWrapper response;
        
        List<Opportunity> loanList = LoanApplicationService.getLoanApplication(applicationId);
        if(loanList.size() > 0){
            Opportunity loan = new Opportunity();
            loan = loanList[0];
        	List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.FETCH_CUSTOMER_DETAILS);
            if(masterList.size() > 0){
                Integration_Master__c masterRecord = masterList[0];
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                Uuid uuId = new Uuid();    
                utilityInstance.deferDML();
                Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),  
                                                                                        Is_Latest__c = true,
                                                                                        Loan__c = applicationId);
                utilityInstance.requestInstance.checklistRecord = integrationChecklist; 
                EligibilityCheckIntegrationHandler handler = new EligibilityCheckIntegrationHandler();
                utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{ masterRecord, loan}).get(0);
                response = utilityInstance.initiateCallout();
                utilityInstance = null;
                
            }
        }
        return response;
    }
}