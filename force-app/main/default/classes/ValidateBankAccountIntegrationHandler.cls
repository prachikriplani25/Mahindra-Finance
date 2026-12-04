/**
** @author        Abdul
** @date          08/05/2025
** @description   ValidateBankAccountIntegrationHandler
** Modification Log:
** Test class : ValidateBankAccountIntegrationHandler
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            08/05/2023     UDBTEY-467      Initial Version
**
*/
public without sharing class ValidateBankAccountIntegrationHandler extends IntegrationHandler{
 
    /* 
     * Parameters - pass a list of objects
     * @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
     * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
     * @param recordList 
     * @return list of object 
     */
    public List<Object> generateRequest(List<Object> recordList){
        Applicant__c applicantRec;
        Integration_Checklist__c intgChecklistRec;
        Integration_Master__c intgMasterRec;
        Banking_Detail__c bankDetailRecord;
       
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Applicant__c) {
                    applicantRec = (Applicant__c) objParam;
                } else if (objParam instanceof Integration_Checklist__c) {
                    intgChecklistRec = (Integration_Checklist__c) objParam;
                } else if (objParam instanceof Integration_Master__c) {
                    intgMasterRec = (Integration_Master__c) objParam;
                }else if (objParam instanceof Banking_Detail__c) {
                    bankDetailRecord = (Banking_Detail__c) objParam;
                }
             
            }
        }
        return new List<String>{
             dataGenerator(applicantRec, intgChecklistRec, intgMasterRec, bankDetailRecord)
        };
        
    }

    /**
     * This method generated request body
     */
    private String dataGenerator(Applicant__c applicant, Integration_Checklist__c intChecklist, 
                                 Integration_Master__c intMaste,Banking_Detail__c bankDetailRecord){
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
    
        jsonObj.writeStringField('task_id', intChecklist.Reference_Id__c);
        jsonObj.writeStringField('group_id', App_Constants__mdt.getInstance('PennyDrop_GroupId')?.Value__c);
    
        //Bank details node
        BankDetailWrapper bankDetails = new BankDetailWrapper();
        bankDetails.bank_account_no=bankDetailRecord.Account_Number__c;
        bankDetails.bank_ifsc_code=bankDetailRecord.IFSC_Code__c;
        jsonObj.writeObjectField('data', bankDetails);
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    
    /**====================================================================================
    * @author Abdul Hussain
    * @description To validateBankDetails
    * @param applicantId Applicant Id
    * @param bankDetailId BankingDetail  Id
    * @return response
    * ===========================================================================================
    */  
    public static IntegrationUtility.ResponseWrapper validateBankDetails(Id applicantId, Id bankDetailId){
        
        IntegrationUtility.ResponseWrapper response;
        if(applicantId == null || bankDetailId == null ){
            throw new GenericException('ER0007', true);
        }
        List<Applicant__c> applicantList = ApplicantService.getApplicants(new Set<Id>{applicantId});
        
        if(applicantList != null && !applicantList.isEmpty()){
            List<Banking_Detail__c> bankDetailRecordList =  Utility.getBankingDetailRecords(new Set<Id>{bankDetailId});
            Applicant__c applicant = applicantList[0];
        	List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(applicantId,
                                                                                                          null,
                                                                                                          GlobalConstants.PENNYDROP_INTEGRATION_MASTER) ;
         	
            if(!bankDetailRecordList.isEmpty() && !masterList.isEmpty()){
                Integration_Master__c masterRecord = masterList[0];
                Banking_Detail__c bankDetailRecord = bankDetailRecordList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    											            masterRecord.Integration_Checklists__r[0] : 
                                                                            null;
                // Unique Reference Id to be passed in the request
                Uuid uuId = new Uuid();    
        		Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Applicant__c = applicant.Id,
                                                                                           Loan__c = applicant.Loan__c,
                                                                                        Banking_Detail__c=bankDetailId,
                                                                                           Is_Latest__c = true,
                                                                                           Reference_ID__c = uuId.getValue());
                
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                     
                ValidateBankAccountIntegrationHandler handler = new ValidateBankAccountIntegrationHandler();
                utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{ masterRecord, 
                    																	newCheckListRecord, 
                    																	applicant,
                    																	bankDetailRecord}).get(0);
                utilityInstance.requestInstance.checklistRecord = newCheckListRecord;

                response = utilityInstance.initiateCallout();
                List<Integration_checklist__c> updatedIntegrationChecklist = new List<Integration_checklist__c>();
                if(existingCheckListRecord != null){
                    updatedIntegrationChecklist.add(new Integration_checklist__c(Id= existingCheckListRecord.Id,
                                                                                 Is_Latest__c = false)
                                                                                 );
                }
               // Updating the checklist record with request_id from response
                if(response != null){
                    ValidateBankDetailResponseWrapper responseWrapper = (ValidateBankDetailResponseWrapper) System.JSON.deserialize(response.response, ValidateBankDetailResponseWrapper.class);
                    if(responseWrapper != null && responseWrapper.request_id != null){
                     	updatedIntegrationChecklist.add(new Integration_checklist__c( Id = newCheckListRecord.Id, 
                                                                                      Identifier_Number__c = responseWrapper.request_id)
                                                                                   );
                        bankDetailRecord.Penny_Drop_Status__c = GlobalConstants.PENNYDROP_IN_PROGRESS;
                        update as system bankDetailRecord;
                    }
                }
                if(!updatedIntegrationChecklist.isEmpty()){
                    update as system updatedIntegrationChecklist;
                }
                }else{
                    throw new GenericException('ER0019', true);
                }
        }else{
            throw new GenericException('ER0022', true);
        }
        return response;
    }
  	
    class BankDetailWrapper{
        string bank_account_no;
        string bank_ifsc_code;
    }
    public class ValidateBankDetailResponseWrapper{
        String request_id;
    }
}