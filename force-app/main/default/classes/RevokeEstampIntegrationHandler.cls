/**
** @author        snehil.jaiswal
** @date          24/03/2026
** @description   This class is for Revoke eStamp integration
** Modification Log:
** Test class : RevokeEStampIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** snehil.jaiswal          24/03/2026      Initial Version
**
*/
public inherited sharing class RevokeEstampIntegrationHandler extends IntegrationHandler{
    
    /** 
     * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
     * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
     * @param recordList
     * @return list of object
     */
    public List<Object> generateRequest(List<Object> recordList){
        Document_Checklist__c docChecklistRec;
        Integration_Checklist__c intgChecklistRec;
        Integration_Master__c intgMasterRec;
        Opportunity loanRec;
       
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Document_Checklist__c) {
                    docChecklistRec = (Document_Checklist__c) objParam;
                } else if (objParam instanceof Integration_Checklist__c) {
                    intgChecklistRec = (Integration_Checklist__c) objParam;
                } else if (objParam instanceof Integration_Master__c) {
                    intgMasterRec = (Integration_Master__c) objParam;
                } else if (objParam instanceof Opportunity) {
                    loanRec = (Opportunity) objParam;
                }
             
            }
        }
        return new List<String>{
             dataGenerator(docChecklistRec, intgChecklistRec, intgMasterRec, loanRec)
        };
        
    }

    /**
    * @description This method generated request body
    * @param applicant
    * @param intChecklist
    * @param intMaster
    * @param fileContent
    * @return json request
    */
    private String dataGenerator(Document_Checklist__c docChecklistRec, Integration_Checklist__c intChecklist, Integration_Master__c intMaster, Opportunity loanRec){
        
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        
        jsonObj.writeStringField('reference_id', loanRec.Application_Id__c);
        
        jsonObj.writeStringField('consent',getRevokeEstampConsent());
        
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    private String getRevokeEstampConsent(){
        String resourceName = 'Revoke_Api_Consent'; 

        List<StaticResource> srList = [
            SELECT Body 
            FROM StaticResource 
            WHERE Name = :resourceName
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        if (srList.isEmpty()) {
            return '';
        }

        return srList[0].Body.toString();
    }
    /**
     * @description : This method is used to get document estamped
     * @param applicationId : Loan application record id
     * @param docChecklist : Documetn which needs estamped
     * @return : returns response wrapper
     */  
    public static IntegrationUtility.ResponseWrapper revokeEStamp(Id applicationId, Document_Checklist__c docChecklist, Integer retryLimit, Set<Integer> retryErrorCode ){
        IntegrationUtility.ResponseWrapper response;
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(docChecklist.Id, GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
        system.debug('masterList-->'+masterList);
        if(masterList.size() > 0){
            if(masterList[0].Is_Mocked_Response__c == false){
                masterList[0].Mock_Response__c = null;
            }
            RevokeEStampProcessQueueable queueable = new RevokeEStampProcessQueueable(docChecklist, retryLimit, masterList[0]);
            system.enqueueJob(queueable);
        }
        return response;
    } 
    /**
     * @description Queueable class to handle eStamp API call in separate transaction
     */
    public class RevokeEStampProcessQueueable implements Queueable, Database.AllowsCallouts {
        private Document_Checklist__c docChecklist;
        private Integer retryLimit;
        private String fileContent;
        private Integration_Master__c masterRecord;
        public RevokeEStampProcessQueueable(Document_Checklist__c docChecklist, Integer retryLmt, Integration_Master__c masterRecord) {
            this.docChecklist = docChecklist;
            this.retryLimit = retryLmt;
            this.masterRecord = masterRecord;
            system.debug('2 Size--->'+Limits.getHeapSize());
        }
        
        public void execute(QueueableContext context) {
            try {
                Boolean isRetry = false;    
                IntegrationUtility.ResponseWrapper response;
                Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
                system.debug('5 Size--->'+Limits.getHeapSize());
                    // Unique Reference Id to be passed in the request
                    Uuid uuId = new Uuid();
                    Opportunity loan = [SELECT Application_Id__c FROM Opportunity WHERE Id = :docChecklist.Loan__c WITH SYSTEM_MODE LIMIT 1];
                    Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Loan__c = docChecklist.Loan__c,
                                                                                            Integration_Master__c = masterRecord.Id,
                                                                                            Is_Latest__c = true,
                                                                                            Reference_ID__c = uuId.getValue(),
                                                                                            Document_Checklist__c =  docChecklist.Id);
                    
                    IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                    
                    RevokeEstampIntegrationHandler handler = new RevokeEstampIntegrationHandler();
                    utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{ docChecklist, 
                                                                                            masterRecord, 
                                                                                            newCheckListRecord,
                                                                                            loan
                                                                                            }).get(0);
                    utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                    response = utilityInstance.initiateCallout();
                    utilityInstance = null;
                    if(response != null){
                        if(retryErrorCode.contains(response.statusCode) && docChecklist.Retry_Count__c <= retryLimit){
                            docChecklist.Retry_Count__c += 1;
                            isRetry = true;
                        } 
                        if(!isRetry){
                            // Memory-optimized: Extract fields individually without full deserialization
                            String status = JSONStreamingHelper.extractEStampStatus(response.response);
                            String message = JSONStreamingHelper.extractEStampMessage(response.response);
                            
                            if(String.isNotBlank(status) && status == 'success' ){
                                docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_REVOKED;
                                docChecklist.Revoke_Estamp_DateTime__c = System.now();
                                docChecklist.Retry_Count__c = 0;
                            }else{
                                docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_REVOKED_FAILED;
                                docChecklist.Integration_Stage_Message__c = message;
                            }
                            
                            status = null;
                            message = null;
                        }
                        Update as system docChecklist;
                        DMSGetDocumentHandler.performDML();
                        if(isRetry){
                            RevokeEStampProcessQueueable queueable = new RevokeEStampProcessQueueable(docChecklist, retryLimit, masterRecord);
                            system.enqueueJob(queueable);
                        } else {
                            DocumentFinalizer finalizer = new DocumentFinalizer(docChecklist.Loan__c, GlobalConstants.ACTION_INITIATE_REVOKEESTAMP);
                            System.attachFinalizer(finalizer); 
                        }
                    }
                
            } catch (Exception ex) {
                Document_Checklist__c docChecklist1 = new Document_Checklist__c(
                    Id = docChecklist.Id,
                    eStamp_Status__c = GlobalConstants.ESTAMP_REVOKED_FAILED,
                    Integration_Stage_Message__c = 'eStamp Revoked Error: ' + ex.getMessage()
                );
                update as system docChecklist1;
                DocumentFinalizer finalizer = new DocumentFinalizer(docChecklist.Loan__c, GlobalConstants.ACTION_INITIATE_REVOKEESTAMP);
                System.attachFinalizer(finalizer); 
            }
        }
    }

}