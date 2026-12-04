/**
** @author        Sayalee 
** @date          11/12/2023
** @description   This class is used to hit QR UDO API and get Base 64 content to pass for DO Document Generation
** Test class : QRUDOIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      11/12/2023       UDBTEY-5489    Initial Version
**
*/
public without sharing class QRUDOIntegrationHandler extends IntegrationHandler{
    
    private static IntegrationUtility utilityInstance;
    /**  
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
	*/
	public List<Object> generateRequest(List<Object> recordList){
            return NULL;
     }
     /**
    * @description This method is overloaded with other method to accept Parameter for Multi Asset - Related Loan Application 
    * @param applicationId
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper generateQRCodeForDODocument(Id applicationId){
        return generateQRCodeForDODocument(applicationId, null);
    }
    
    /**
    * @description This method calls the QR Code API
    * @param applicationId
    * @param relatedLoanApplicationId
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper generateQRCodeForDODocument(Id applicationId, Id relatedLoanApplicationId){
        IntegrationUtility.ResponseWrapper response;
        // This is added as a part of MT-14284 - added to manager multi asset scenario
        List<Related_Loan_Application__c> relatedLoanApplicationList;
        // This is added to capture request body. 
        String requestBody;
        if(applicationId !=null){  
            utilityInstance = new IntegrationUtility(GlobalConstants.QR_UDO_API);
            
            utilityInstance.deferDML();
        	
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
            integrationChecklist.Loan__c = applicationId;
            integrationChecklist.Reference_ID__c = uuId.getValue(); 
            Opportunity loan = [Select Id, Application_Id__c, Application_Number__c From Opportunity Where Id =:applicationId WITH USER_MODE Limit 1];
            //This is added as a part of MT-14284 - added to manager multi asset scenario
            if(relatedLoanApplicationId != null){
                integrationChecklist.Related_Loan_Application__c = relatedLoanApplicationId;
                String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                requestBody = '{"Flag": "UDO","QRCode": "'+loan.Application_Id__c+'-'+ relatedLoanApplicationList[0].Loan_Account_Number__c+'"}';
            } else{
                requestBody = '{"Flag": "UDO","QRCode": "'+loan.Application_Id__c+'-'+loan.Application_Number__c+'"}'; // application_id__c
            }
            utilityInstance.requestInstance.headersMap.put('apikey', utilityInstance.requestInstance.masterRecord.Encryption_Key__c); // add it in master record
            utilityInstance.requestInstance.request = requestBody;
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            response = utilityInstance.initiateCallout();
            System.debug(LoggingLevel.DEBUG,'response'+ response);     
        }else{
            throw new GenericException('ER0005');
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