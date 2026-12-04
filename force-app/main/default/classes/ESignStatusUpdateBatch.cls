/**
 * @description       : Batch class to fetch esign status from SignDesk for documents with esign in progress
 * @author            : Snehil Jaiswal
 * @created date      : 27-10-2025
 * @last modified on  : 27-10-2025
 * @last modified by  : Snehil Jaiswal
 * Test Class        : ESignStatusUpdateBatchTest
**/
public class ESignStatusUpdateBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    private List<String> errorMessages = new List<String>();
    private List<String> completedDocuments = new List<String>();
    private List<Signer_Status__c> signerStatusesToUpsert = new List<Signer_Status__c>();
    
    /**
     * @description Start method to query documents with esign in progress
     * @param bc 
     * @return Database.QueryLocator
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query all document checklists with esign status as 'eSign - In Progress'
        String esignInProgressStatus = GlobalConstants.ESIGN_IN_PROGRESS;
        String doIssuanceStage = GlobalConstants.DO_ISSUANCE;
        String esignStatusBatchQueryFilter = App_Constants__mdt.getInstance('Esign_Status_Batch_Query_Filter').Value__c;
        String query = 'SELECT Id, Name, Checklist_ID__c, Document_Name__c,Loan__r.Application_Id__c, eSign_Status__c, ' +
                       'Docket_Id__c, Document_Id__c,Stage__c, Loan__c, Loan__r.Name, ' +
                       'eSign_Expiry_Date__c, Integration_Stage_Message__c,Content_Type__c ' +
                       'FROM Document_Checklist__c ' +
                       'WHERE eSign_Status__c = :esignInProgressStatus ' +
                       'AND Document_Id__c != null ' +
                       'AND Docket_Id__c != null ' +
                       'AND Loan__r.StageName != :doIssuanceStage  ' ;
        if(esignStatusBatchQueryFilter != null && esignStatusBatchQueryFilter != ''){
            query += esignStatusBatchQueryFilter;
        }
        query += ' ORDER BY LastModifiedDate ASC';
        
        return Database.getQueryLocator(query);
    }
    
    /**
     * @description Execute method to process documents and fetch esign status
     *              Follows proper transaction flow: All callouts first, then DML operations
     * @param bc 
     * @param scope 
     */
    public void execute(Database.BatchableContext bc, List<Document_Checklist__c> scope) {
        if(!scope.isEmpty()){
            DocumentProcessingWrapper completedDocMap;
            Document_Checklist__c docChecklist = scope[0];
            // PHASE 1: Make all status check callouts (no DML)
            String errorMsg = null;
            try {
                ESignStatusIntegrationHandler.deferDML();
                // Call the existing method to get esign status from SignDesk
                IntegrationUtility.ResponseWrapper response = ESignStatusIntegrationHandler.geteSignStatus(docChecklist);
                
                if(response != null && response.statusCode == 200) {
                    // Parse the response to check signer status
                    Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(response.response);
                    String status = (String)responseMap.get('status');
                    if(status == GlobalConstants.SUCCESS) {
                        system.debug('response.response--->'+response.response);
                        // Parse signer information
                        ESignStatusResponseWrapper statusWrapper = ESignStatusResponseWrapper.parse(response.response);
                        
                        if(statusWrapper != null && statusWrapper.signer_info != null) {
                            // Check if all signers have completed signing
                            Boolean allSignersCompleted = checkAllSignersCompleted(statusWrapper.signer_info);
                            
                            // Update document checklist with signer info
                            docChecklist.Integration_Stage_Message__c = JSON.serialize(statusWrapper.signer_info);
                            
                            // Update signer status records
                            updateSignerStatuses(docChecklist, statusWrapper.signer_info);
                            
                            if(allSignersCompleted) {
                                // Mark document for completed processing
                                completedDocMap = new DocumentProcessingWrapper(docChecklist);
                                completedDocuments.add(docChecklist.Name);
                                
                                System.debug('All signers completed for Document: ' + docChecklist.Name);
                            } else {
                                System.debug('Signing still in progress for Document: ' + docChecklist.Name);
                            }
                        }
                    } else {
                        errorMsg = 'Failed to fetch esign status for Document: ' + docChecklist.Name;
                        System.debug(errorMsg);
                    }
                } else {
                    errorMsg = 'Document: ' + docChecklist.Name + ' - Status Code: ' + 
                        (response != null ? String.valueOf(response.statusCode) : 'null');
                    errorMessages.add(errorMsg);    
                    System.debug('Failed API call for Document: ' + docChecklist.Name);
                }
                
            } catch(Exception e) {
                errorMsg = 'Document: ' + docChecklist.Name + ' - Error: ' + e.getMessage() + 
                    ' | Line: ' + e.getLineNumber();
                errorMessages.add(errorMsg);
                System.debug('Exception for Document: ' + docChecklist.Name + ' - ' + e.getMessage());
                
            }
            if(errorMsg != null){
                Document_Checklist__c docChecklist1 = new Document_Checklist__c(
                    Id = docChecklist.Id,
                    eSign_Status__c = GlobalConstants.ESIGN_FAILED,
                    Integration_Stage_Message__c = 'eSign Error: ' + errorMsg
                );
                update as system docChecklist1;
            }            
            
            // PHASE 2: Fetch signed documents for completed docs (callouts only)
            if(completedDocMap!= null) {
                fetchCompletedDocuments(completedDocMap);
            }
        }
    }
    
    /**
     * @description Check if all signers have completed signing
     * @param signerInfoList List of signer information
     * @return Boolean true if all signers completed, false otherwise
     */
    private Boolean checkAllSignersCompleted(List<ESignStatusResponseWrapper.SignerInfo> signerInfoList) {
        if(signerInfoList == null || signerInfoList.isEmpty()) {
            return false;
        }
        
        for(ESignStatusResponseWrapper.SignerInfo signerInfo : signerInfoList) {
            // Check if signer status is not 'signed'
            if(signerInfo.status == null || 
               (!signerInfo.status.equalsIgnoreCase('signed'))) {
                return false;
            }
        }
        
        return true;
    }
    
    /**
     * @description Update signer status records for all signers
     * @param docChecklist Document Checklist record
     * @param signerInfoList List of signer information from API response
     */
    private void updateSignerStatuses(Document_Checklist__c docChecklist, List<ESignStatusResponseWrapper.SignerInfo> signerInfoList) {
        try {
            if(signerInfoList == null || signerInfoList.isEmpty()) {
                return;
            }
            
            // Get signer IDs from the response
            Set<String> signerIdSet = new Set<String>();
            for(ESignStatusResponseWrapper.SignerInfo signerInfo : signerInfoList) {
                if(String.isNotBlank(signerInfo.signer_id)) {
                    signerIdSet.add(signerInfo.signer_id);
                }
            }
            
            if(signerIdSet.isEmpty()) {
                return;
            }
            
            // Step 1: Map signer IDs for applicants directly linked to the loan.
            Map<String, Id> signerIdToApplicantIdMap = new Map<String, Id>();
            Set<String> resolvedSignerIds = new Set<String>();
            List<Applicant__c> applicantList = [
                SELECT Id, Applicant_Id__c 
                FROM Applicant__c 
                WHERE Applicant_Id__c IN :signerIdSet 
                AND Loan__c = :docChecklist.Loan__c
                WITH SYSTEM_MODE
            ];
            for(Applicant__c applicant : applicantList) {
                signerIdToApplicantIdMap.put(applicant.Applicant_Id__c, applicant.Id);
                resolvedSignerIds.add(applicant.Applicant_Id__c);
            }

            // Step 2: For Non-Individual applicants, Authorised Signatories (AS) are linked
            // to the loan via Party_Relationship__c and do NOT have Loan__c set on their own
            // Applicant__c record. Look them up separately so their Signer_Status__c is updated.
            Set<String> unresolvedSignerIds = new Set<String>(signerIdSet);
            unresolvedSignerIds.removeAll(resolvedSignerIds);
            if (!unresolvedSignerIds.isEmpty()) {
                List<Party_Relationship__c> prList = [
                    SELECT Related_Party__r.Id, Related_Party__r.Applicant_Id__c
                    FROM Party_Relationship__c
                    WHERE Related_Party__r.Applicant_Id__c IN :unresolvedSignerIds
                    AND Applicant__r.Loan__c = :docChecklist.Loan__c
                    AND Type__c = :GlobalConstants.AUTHORISED_SIGNATORY
                    AND Is_Active__c = true
                    WITH SYSTEM_MODE
                ];
                for (Party_Relationship__c pr : prList) {
                    signerIdToApplicantIdMap.put(pr.Related_Party__r.Applicant_Id__c, pr.Related_Party__r.Id);
                }
            }
            String signedStatus = GlobalConstants.SIGNED;
            // Create or update Signer_Status__c records
            for(ESignStatusResponseWrapper.SignerInfo signerInfo : signerInfoList) {
                if(signerIdToApplicantIdMap.containsKey(signerInfo.signer_id)) {
                    Signer_Status__c signerStatusRec = new Signer_Status__c();
                    signerStatusRec.Applicant__c = signerIdToApplicantIdMap.get(signerInfo.signer_id);
                    signerStatusRec.Document_Checklist__c = docChecklist.Id;
                    signerStatusRec.Signer_Id__c = docChecklist.Document_Id__c + '-' + signerInfo.signer_id;
                    signerStatusRec.eSign_Status__c = signerInfo.status;
                    
                    // Set signed timestamp if status is 'signed'
                    if(signedStatus.equalsIgnoreCase(signerInfo.status)) {
                        signerStatusRec.Signed_At__c = signerInfo.signed_at != null ? 
                            (DateTime)JSON.deserialize('"' + signerInfo.signed_at + '"', DateTime.class) : 
                            Datetime.now();
                    }
                    
                    signerStatusesToUpsert.add(signerStatusRec);
                }
            }
            
        } catch(Exception e) {
            String errorMsg = 'Signer Status Update Error - Document: ' + docChecklist.Name + 
                             ' - Error: ' + e.getMessage() + ' | Line: ' + e.getLineNumber();
            errorMessages.add(errorMsg);
            System.debug('Error updating signer statuses: ' + e.getMessage());
        }
    }
    
    /**
     * @description PHASE 2: Fetch signed documents for all completed docs (callouts only, no DML)
     * @param completedDocMap Map of document processing wrappers
     */
    private void fetchCompletedDocuments(DocumentProcessingWrapper wrapper) {
		try {
            ESignDocumentIntegrationHandler.deferDML();
            // Get the eSigned document from SignDesk
            IntegrationUtility.ResponseWrapper docResponse = ESignDocumentIntegrationHandler.getEsignedDocument(wrapper.docChecklist);
            if(docResponse != null && docResponse.statusCode == 200) {
                ESignDocumenteResponseWrapper docResponseMap = ESignDocumenteResponseWrapper.parse(docResponse.response);
                if(docResponseMap.status =='success' && docResponseMap.docket_info.size() > 0 ){
                    String fileContent = docResponseMap.docket_info[0].content;
                    docResponseMap = null;
                    if(String.isNotBlank(fileContent)) {
                        wrapper.documentFetched = true;
                        wrapper.fileContent = fileContent;
                        System.debug('Successfully fetched eSigned document for: ' + wrapper.docChecklist.Name);
                    } else {
                        wrapper.errorMessage = 'No file content in response';
                        errorMessages.add('No file content for Document: ' + wrapper.docChecklist.Name);
                        System.debug('No file content in response for: ' + wrapper.docChecklist.Name);
                    }
                }
                
            } else {
                wrapper.errorMessage = 'Failed to fetch document - Status: ' + 
                    (docResponse != null ? String.valueOf(docResponse.statusCode) : 'null');
                errorMessages.add('Failed to fetch eSigned document: ' + wrapper.docChecklist.Name);
                System.debug('Failed to fetch eSigned document for: ' + wrapper.docChecklist.Name);
            }
            
        } catch(Exception e) {
            wrapper.errorMessage = 'Exception fetching document: ' + e.getMessage();
            errorMessages.add('Fetch error for ' + wrapper.docChecklist.Name + ': ' + e.getMessage());
            System.debug('Error fetching completed document: ' + wrapper.docChecklist.Name + ' - ' + e.getMessage());
        }
        ESignStatusIntegrationHandler.performDML();
        ESignDocumentIntegrationHandler.performDML();
        if(wrapper.documentFetched){
            //PHASE 3: Enqueue job to add to DMS
            System.enqueueJob(new EsignAddToDMS(wrapper)); 
        }
        //PHASE 4: Perform all DML operations at the end (after all callouts complete)
        performAllDMLOperations(wrapper);
    }
    /**
     * @description PHASE 4: Perform all DML operations after callouts complete
     * @param documentsToUpdate List of documents with updated signer info
     * @param completedDocMap Map of completed documents to update status
     */
    private void performAllDMLOperations( DocumentProcessingWrapper wrapper) {
        // Process completed documents and update their status
		if(wrapper.documentFetched && !wrapper.dmsAddSuccess) {
            // Document fetched but DMS add failed - update to intermediate status
            wrapper.docChecklist.eSign_Status__c = GlobalConstants.ESIGNED_ADD_TO_DMS;

        }
        // Perform single DML operation for all updates
        if(wrapper.docChecklist.Id != null) {
            try {
                update as system wrapper.docChecklist;
            } catch(DmlException e) {
                System.debug('Error updating document checklists: ' + e.getMessage());
                errorMessages.add('DML Error: ' + e.getMessage());
            }
        }
        
        // Upsert Signer_Status__c records
        if(!signerStatusesToUpsert.isEmpty()) {
            try {
                if(Schema.sObjectType.Signer_Status__c.isCreateable() && 
                   Schema.sObjectType.Signer_Status__c.isUpdateable()) {
                    upsert as system signerStatusesToUpsert Signer_Id__c;
                    System.debug('Successfully upserted ' + signerStatusesToUpsert.size() + ' signer status records');
                }
            } catch(DmlException e) {
                System.debug('Error upserting signer statuses: ' + e.getMessage());
                errorMessages.add('Signer Status DML Error: ' + e.getMessage());
            }
        }
    }
    
    /**
     * @description Finish method to log summary
     * @param bc 
     */
    public void finish(Database.BatchableContext bc) {
        // Log batch execution summary
        System.debug('========== ESign Status Update Batch Summary ==========');
        
        if(!completedDocuments.isEmpty()) {
            System.debug('Completed Documents: ' + String.join(completedDocuments, ', '));
        }
        
        if(!errorMessages.isEmpty()) {
            System.debug('Errors: ' + String.join(errorMessages, ' | '));
        }
        
        System.debug('======================================================');
        
        // Optionally send summary email to administrators
        // Can be implemented based on requirements
    }
    
    /**
     * @description Wrapper class to track document processing state through all phases
     */
    public class DocumentProcessingWrapper {
        public Document_Checklist__c docChecklist;
        public Boolean documentFetched;
        public Boolean dmsAddSuccess;
        public String fileContent;
        public String errorMessage;
        
        public DocumentProcessingWrapper(Document_Checklist__c doc) {
            this.docChecklist = doc;
            this.documentFetched = false;
            this.dmsAddSuccess = false;
        }
    }
    
    public class EsignAddToDMS implements Queueable, Database.AllowsCallouts {
        private DocumentProcessingWrapper wrapper;
        public EsignAddToDMS(DocumentProcessingWrapper wrapper) {
            this.wrapper = wrapper;
        }
        public void execute(QueueableContext context) {
            try {
                addDocumentsToDMS(wrapper);
            } catch (Exception e) {
                wrapper.errorMessage = 'Exception adding to DMS: ' + e.getMessage();
                System.debug('Error adding to DMS: ' + wrapper.docChecklist.Name + ' - ' + e.getMessage());
            }
        }
        /**
         * @description PHASE 3: Add documents to DMS (callouts only, no DML)
         * @param completedDocMap Map of document processing wrappers
         */
        private void addDocumentsToDMS(DocumentProcessingWrapper wrapper) {
            // Only process documents that were successfully fetched
            if(wrapper.documentFetched) {   
                try {
                    // Add to DMS using the existing pattern
                    IntegrationUtility.ResponseWrapper dmsResponse = DMSAddIntegrationHandler.addDocumentToDMS(wrapper.docChecklist);
                    
                    if(dmsResponse != null && dmsResponse.statusCode == 200 && dmsResponse.isSuccess) {
                        wrapper.dmsAddSuccess = true;
                        System.debug('Successfully added document to DMS: ' + wrapper.docChecklist.Name);
                    } else {
                        wrapper.errorMessage = 'DMS add failed - Status: ' + 
                            (dmsResponse != null ? String.valueOf(dmsResponse.statusCode) : 'null');
                        System.debug('Failed to add document to DMS: ' + wrapper.docChecklist.Name);
                    }
                    
                } catch(Exception e) {
                    wrapper.errorMessage = 'Exception adding to DMS: ' + e.getMessage();
                    System.debug('Error adding to DMS: ' + wrapper.docChecklist.Name + ' - ' + e.getMessage());
                }
            }
            if(wrapper.documentFetched && wrapper.dmsAddSuccess) {
                // Document successfully fetched and added to DMS
                wrapper.docChecklist.eSign_Status__c = GlobalConstants.COMPLETED;
                
                // Enqueue FOS notification (runs in separate transaction)
                notifyFOS(wrapper.docChecklist);
            
            } else if(wrapper.errorMessage != null && wrapper.errorMessage != ''){
                wrapper.docChecklist.Integration_Stage_Message__c = wrapper.errorMessage;
            }
            if(wrapper.docChecklist.Id != null){
                update as system wrapper.docChecklist;
            }
        }
        /**
         * @description Notify FOS about eSign completion
         * @param docChecklist Document Checklist record
         */
        
        private void notifyFOS(Document_Checklist__c docChecklist) {
            try {
                DocumentFinalizer finalizer = new DocumentFinalizer(docChecklist.Loan__c, GlobalConstants.ACTION_INITIATE_ESIGN) ;
                System.attachFinalizer(finalizer);  	
                
            } catch(Exception e) {
                System.debug('Error notifying FOS: ' + e.getMessage());
            }
        }
    
    }
}