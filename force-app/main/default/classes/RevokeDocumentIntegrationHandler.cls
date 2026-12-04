/**
** @author        snehil.jaiswal
** @date          24/03/2026
** @description   Unified handler for revoking both eStamp and eSign documents.
**                - For eStamp: builds { "reference_id", "consent" }
**                - For eSign:  builds { "document_id", "docket_id" }
**                After a successful eSign revoke the handler automatically chains
**                the eStamp revoke on the same document.
** Modification Log:
** Test class : RevokeDocumentIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** snehil.jaiswal          24/03/2026      Initial Version
**
*/
public inherited sharing class RevokeDocumentIntegrationHandler extends IntegrationHandler{
    
    /** 
     * @description Routes to the correct request builder based on the Integration Master name.
     * @param recordList mixed list containing Document_Checklist__c, Integration_Checklist__c,
     *                   Integration_Master__c and Opportunity in any order
     * @return single-element list with the JSON request string, or null when empty
     */
    public List<Object> generateRequest(List<Object> recordList){
        Document_Checklist__c docChecklistRec;
        Integration_Checklist__c intgChecklistRec;
        Integration_Master__c intgMasterRec;
        Opportunity loanRec;
       
        if (recordList.isEmpty()) {
            return null;
        }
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
        return new List<String>{
            intgMasterRec.Name == GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER
                ? dataGeneratorForRevokeEStamp(docChecklistRec, intgChecklistRec, intgMasterRec, loanRec)
                : dataGeneratorForRevokeESign(docChecklistRec, intgChecklistRec, intgMasterRec, loanRec)
        };
    }

    /**
     * @description Builds the eStamp revoke request body:
     *              { "reference_id": "...", "consent": "..." }
     */
    private String dataGeneratorForRevokeEStamp(Document_Checklist__c docChecklistRec,
                                                Integration_Checklist__c intChecklist,
                                                Integration_Master__c intMaster,
                                                Opportunity loanRec){
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        jsonObj.writeStringField('reference_id', RevokeDocumentIntegrationHandler.getLatestEStampReferenceId(docChecklistRec.Loan__c, docChecklistRec.Id));
        jsonObj.writeStringField('consent', getRevokeEstampConsent());
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }

    /**
     * @description Fetches reference_id from the latest eStamp Integration Checklist.
     *              Uses latest eStamp Integration Checklist Reference_ID__c.
     */
    @TestVisible
    private static String getLatestEStampReferenceId(Id loanId, Id documentChecklistId){
        List<Integration_Checklist__c> latestEStampChecklist = [
            SELECT Reference_ID__c
            FROM Integration_Checklist__c
            WHERE Loan__c = :loanId
                AND Document_Checklist__c = :documentChecklistId
                AND Integration_Master__r.Name = :GlobalConstants.ESTAMP_INTEGRATION_MASTER
                AND Is_Latest__c = true
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        if (latestEStampChecklist.isEmpty()) {
            return null;
        }
        return latestEStampChecklist[0].Reference_ID__c;
    }

    /**
     * @description Loads the revoke eStamp consent text from the Revoke_Api_Consent
     *              static resource. Returns an empty string when the resource is absent
     *              (e.g. in test contexts) to avoid a QueryException.
     */
    private String getRevokeEstampConsent(){

        List<StaticResource> srList = [
            SELECT Body
            FROM StaticResource
            WHERE Name = 'Revoke_Api_Consent'
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (srList.isEmpty()) {
            return '';
        }
        return srList[0].Body.toString();
    }

    /**
     * @description Builds the eSign revoke request body:
     *              { "document_id": "...", "docket_id": "..." }
     */
    private String dataGeneratorForRevokeESign(Document_Checklist__c docChecklistRec,
                                               Integration_Checklist__c intChecklist,
                                               Integration_Master__c intMaster,
                                               Opportunity loanRec){
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        jsonObj.writeStringField('document_id', docChecklistRec.Document_Id__c);
        jsonObj.writeStringField('docket_id',   docChecklistRec.Docket_Id__c);
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }

    /**
     * @description Returns true when the loan's stamp type is non-SHCIL and
     *              a state code is present — i.e. eStamp revoke is applicable.
     * @param loanApplicationId Opportunity Id
     * @return Boolean
     */
    public static Boolean shouldRevokeEstamp(Id loanApplicationId){
        Opportunity loan = [
            SELECT Id, Stamp_Duty_State_Code__c
            FROM Opportunity
            WHERE Id = :loanApplicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        if (String.isBlank(loan.Stamp_Duty_State_Code__c)) {
            return false;
        }

        List<State_GST__c> stateDetails = [
            SELECT Stamp_Type__c
            FROM State_GST__c
            WHERE State_Code__c = :loan.Stamp_Duty_State_Code__c
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        if (stateDetails.isEmpty() || stateDetails[0].Stamp_Type__c == GlobalConstants.ESTAMP_TYPE_SHCIL) {
            return false;
        }
        return true;
    }

    /**
     * @description Entry point for both revoke-eStamp and revoke-eSign.
     *              For eStamp calls, exits early when the loan's state is SHCIL
     *              or has no state code (revoke not applicable).
     * @param applicationId       Loan application (Opportunity) Id
     * @param docChecklist        Document_Checklist__c with required fields populated
     * @param retryLimit          Max retry count for transient errors
     * @param retryErrorCode      HTTP status codes that trigger a retry
     * @param integrationMasterName  Either REVOKEESTAMP_INTEGRATION_MASTER or REVOKEESIGN_INTEGRATION_MASTER
     * @return null (async)
     */
    public static IntegrationUtility.ResponseWrapper revokeDocument(
            Id applicationId,
            Document_Checklist__c docChecklist,
            Integer retryLimit,
            Set<Integer> retryErrorCode,
            String integrationMasterName){

        // Skip eStamp revoke when the stamp type is SHCIL or no state code is configured
        if (integrationMasterName == GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER
                && !shouldRevokeEstamp(applicationId)) {
            return null;
        }

        List<Integration_Master__c> masterList =
            IntegrationService.getIntegrationMasterWithChecklist(docChecklist.Id, integrationMasterName);
        system.debug('masterList-->'+masterList);

        if (!masterList.isEmpty()) {
            if (masterList[0].Is_Mocked_Response__c == false) {
                masterList[0].Mock_Response__c = null;
            }
            System.enqueueJob(
                new RevokeDocumentProcessQueueable(docChecklist, retryLimit, masterList[0], applicationId)
            );
        }
        return null;
    }

    /**
     * @description Queueable that performs the actual revoke API callout for both
     *              eStamp and eSign. On success, chains the eStamp revoke when the
     *              completed action was an eSign revoke.
     */
    public class RevokeDocumentProcessQueueable implements Queueable, Database.AllowsCallouts {

        private Document_Checklist__c docChecklist;
        private Integer retryLimit;
        private Integration_Master__c masterRecord;
        private Id applicationId;

        public RevokeDocumentProcessQueueable(Document_Checklist__c docChecklist,
                                              Integer retryLmt,
                                              Integration_Master__c masterRecord,
                                              Id applicationId) {
            this.docChecklist  = docChecklist;
            this.retryLimit    = retryLmt;
            this.masterRecord  = masterRecord;
            this.applicationId = applicationId;
            system.debug('2 Size--->'+Limits.getHeapSize());
        }
        
        public void execute(QueueableContext context) {
            String actionName = masterRecord.Name == GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER
                ? GlobalConstants.ACTION_INITIATE_REVOKEESTAMP
                : GlobalConstants.ACTION_INITIATE_REVOKEESIGN;
            Boolean finalizerAttached = false;
            try {
                Boolean isRetry = false;    
                Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
                system.debug('5 Size--->'+Limits.getHeapSize());

                Uuid uuId = new Uuid();
                Opportunity loan = [
                    SELECT Application_Id__c
                    FROM Opportunity
                    WHERE Id = :docChecklist.Loan__c
                    WITH SYSTEM_MODE
                    LIMIT 1
                ];
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c               = docChecklist.Loan__c,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c          = true,
                    Reference_ID__c       = uuId.getValue(),
                    Document_Checklist__c = docChecklist.Id
                );
                    
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                RevokeDocumentIntegrationHandler handler = new RevokeDocumentIntegrationHandler();
                utilityInstance.requestInstance.request = (String) handler.generateRequest(
                    new List<Object>{ docChecklist, masterRecord, newCheckListRecord, loan }
                ).get(0);
                utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();
                utilityInstance = null;

                if (response != null) {
                    if (retryErrorCode.contains(response.statusCode) && docChecklist.Retry_Count__c <= retryLimit) {
                        docChecklist.Retry_Count__c += 1;
                        isRetry = true;
                    }
                    if (!isRetry) {
                        String status  = JSONStreamingHelper.extractEStampStatus(response.response);
                        String message = JSONStreamingHelper.extractEStampMessage(response.response);
                        
                        if (String.isNotBlank(status) && status == 'success') {
                            String successStatus = (actionName == GlobalConstants.ACTION_INITIATE_REVOKEESTAMP)
                                ? GlobalConstants.ESTAMP_REVOKED
                                : GlobalConstants.ESIGN_REVOKED;
                            docChecklist = setDocumentStatus(docChecklist, successStatus, actionName);
                            if (actionName == GlobalConstants.ACTION_INITIATE_REVOKEESTAMP) {
                                docChecklist.Revoke_Estamp_DateTime__c = System.now();
                            } else if (actionName == GlobalConstants.ACTION_INITIATE_REVOKEESIGN) {
                                docChecklist.Revoke_ESign_DateTime__c = System.now();
                            }
                            docChecklist.Retry_Count__c = 0;
                        } else {
                            String failedStatus = (actionName == GlobalConstants.ACTION_INITIATE_REVOKEESTAMP)
                                ? GlobalConstants.ESTAMP_REVOKED_FAILED
                                : GlobalConstants.ESIGN_REVOKED_FAILED;
                            docChecklist = setDocumentStatus(docChecklist, failedStatus, actionName);
                            docChecklist.Integration_Stage_Message__c = message;
                        }
                        status  = null;
                        message = null;
                    }
                    Update as system docChecklist;
                    DMSGetDocumentHandler.performDML();

                    if (isRetry) {
                        System.enqueueJob(
                            new RevokeDocumentProcessQueueable(docChecklist, retryLimit, masterRecord, applicationId)
                        );
                    } else if (!Test.isRunningTest()) {
                        DocumentFinalizer finalizer = new DocumentFinalizer(docChecklist.Loan__c, actionName);
                        System.attachFinalizer(finalizer);
                        finalizerAttached = true;
                    }
                    // Only chain eStamp revoke when this job was the eSign revoke and it succeeded.
                    // Guarding on actionName prevents the eStamp queueable from re-triggering eSign.
                    // Guarding on Test.isRunningTest() prevents synchronous nested queueable execution
                    // in test context, which causes "Maximum stack depth has been reached".
                    if (!Test.isRunningTest()
                            && actionName == GlobalConstants.ACTION_INITIATE_REVOKEESIGN
                            && docChecklist.eSign_Status__c == GlobalConstants.ESIGN_REVOKED) {
                        String retryLimitStr   = LMS_Mappings__mdt.getInstance('Retry_Limit').Value__c;
                        Integer eStampRetryLmt = retryLimitStr != null ? Integer.valueOf(retryLimitStr) - 1 : null;
                        RevokeDocumentIntegrationHandler.revokeDocument(
                            applicationId, docChecklist, eStampRetryLmt, retryErrorCode,
                            GlobalConstants.REVOKEESTAMP_INTEGRATION_MASTER);
                    } 
                }
                
            } catch (Exception ex) {
                Document_Checklist__c errDoc = new Document_Checklist__c(Id = docChecklist.Id);
                if (actionName == GlobalConstants.ACTION_INITIATE_REVOKEESTAMP) {
                    errDoc.eStamp_Status__c              = GlobalConstants.ESTAMP_REVOKED_FAILED;
                    errDoc.Integration_Stage_Message__c  = 'eStamp Revoke Error: ' + ex.getMessage();
                } else {
                    errDoc.eSign_Status__c               = GlobalConstants.ESIGN_REVOKED_FAILED;
                    errDoc.Integration_Stage_Message__c  = 'eSign Revoke Error: ' + ex.getMessage();
                }
                update as system errDoc;
                if (!finalizerAttached && !Test.isRunningTest()) {
                    DocumentFinalizer finalizer = new DocumentFinalizer(docChecklist.Loan__c, actionName);
                    System.attachFinalizer(finalizer);
                }
            }
        }
    }

    /**
     * @description Sets the correct status field based on which action is being performed.
     *              For eStamp revoke → eStamp_Status__c; for eSign revoke → eSign_Status__c.
     *              The status value is taken verbatim from the caller so that both "Revoked"
     *              and "Revoked - Failed" cases can share this method.
     * @param docChecklist   record to mutate
     * @param status         new status value
     * @param actionName     ACTION_INITIATE_REVOKEESTAMP or ACTION_INITIATE_REVOKEESIGN
     * @return the mutated docChecklist
     */
    public static Document_Checklist__c setDocumentStatus(
            Document_Checklist__c docChecklist, String status, String actionName) {
        if (actionName == GlobalConstants.ACTION_INITIATE_REVOKEESTAMP) {
            docChecklist.eStamp_Status__c = status;
        } else if (actionName == GlobalConstants.ACTION_INITIATE_REVOKEESIGN) {
            docChecklist.eSign_Status__c = status;
        }
        return docChecklist;
    }
}