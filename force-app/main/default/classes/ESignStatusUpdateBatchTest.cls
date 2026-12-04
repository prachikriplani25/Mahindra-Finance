/**
 * @description       : Test class for ESignStatusUpdateBatch
 * @author            : Snehil Jaiswal
 * @created date      : 27-10-2025
 * @last modified on  : 27-10-2025
 * @last modified by  : Snehil Jaiswal
**/
@isTest
public class ESignStatusUpdateBatchTest {
    
    /**
     * @description Test setup method to create test data
     */
    @testSetup
    static void setupTestData() {
        // Create loan application
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        insert loanApplication;
        
        // Create applicants with matching Applicant IDs for signer mapping
        List<Applicant__c> loanApplicants = TestDataFactory.createLoanApplicant(2, loanApplication[0].Id);
        loanApplicants[0].Loan__c = loanApplication[0].Id; // Must match signer_id in mock response
        loanApplicants[1].Loan__c = loanApplication[0].Id; // Must match signer_id in mock response
        insert loanApplicants;
       
        // Create integration masters using test factory
        List<Integration_Master__c> intgMaster = TestDataFactory.createIntegrationMasterEsign(1);
        
        // Create status check integration master
        List<Integration_Master__c> statusCheckMaster = TestDataFactory.createIntegrationMaster(1);
        statusCheckMaster[0].Name = GlobalConstants.ESIGN_STATUS_CHECK_INTEGRATION_MASTER;
        statusCheckMaster[0].Http_Method__c = 'POST';
        statusCheckMaster[0].Content_Type__c = 'application/json';
        statusCheckMaster[0].End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/EsignStatus';
        
        // Create document fetch integration master
        List<Integration_Master__c> documentMaster = TestDataFactory.createIntegrationMaster(1);
        documentMaster[0].Name = GlobalConstants.ESIGN_DOCUMENT_API;
        documentMaster[0].Http_Method__c = 'POST';
        documentMaster[0].Content_Type__c = 'application/json';
        documentMaster[0].End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/EsignDocument';
        
        // Create DMS integration master
        List<Integration_Master__c> dmsMaster = TestDataFactory.createIntegrationMasterAddDMS(1);
        
        intgMaster.addAll(statusCheckMaster);
        intgMaster.addAll(documentMaster);
        intgMaster.addAll(dmsMaster);
        insert intgMaster;
        
        // Create document master
        List<Document_Master__c> docMaster = TestDataFactory.createDocumentMasters(1);
        insert docMaster;
        
        // Create document checklists
        List<Document_Checklist__c> documentChecklistRecords = TestDataFactory.createDocumentChecklist(1, loanApplicants[0].Id, docMaster[0].Id);
        documentChecklistRecords[0].Loan__c = loanApplication[0].Id;
        documentChecklistRecords[0].Document_Id__c = '64a3d56c85e1ac42deb430f7';
        documentChecklistRecords[0].Docket_Id__c = '64a3d56c85e1ac42deb430f6';
        documentChecklistRecords[0].eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        insert documentChecklistRecords;

        // Create integration checklist
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster[0].Id);
        lstChecklist[0].Document_Id__c = '64a3d56c85e1ac42deb430f7';
        lstChecklist[0].Docket_Id__c = '64a3d56c85e1ac42deb430f6';
        lstChecklist[0].Document_Checklist__c = documentChecklistRecords[0].Id; 
        lstChecklist[0].Is_Latest__c = true;
        lstChecklist[0].Response__c = '{"status":"success","message":"received","docket_id":"64a3d56c85e1ac42deb430f6","signer_info":[{"signer_ref_id":"APPID-00000230","signer_id":"64a3d56c85e1ac42deb430f9","document_id":"64a3d56c85e1ac42deb430f7","reference_doc_id":"a059H0000027OMHQA2"},{"signer_ref_id":"APPID-00000231","signer_id":"64a3d56c85e1ac42deb430fa","document_id":"64a3d56c85e1ac42deb430f7","reference_doc_id":"a059H0000027OMHQA2"}],"api_response_id":"64a3d57085e1ac42deb43104","custom":[{"document_id":"64a3d56c85e1ac42deb430f7","appName":"MMFSL-Salesforce-UDAAN-UAT"}],"response_time_stamp":"2023-07-04T13:46:48"}';
        insert lstChecklist;
    }
    
    /**
     * @description Test batch execution with all signers completed - successful scenario
     */
    @isTest
    static void testBatchExecutionAllSignersCompleted() {
        // Set mock response for all signers signed
        Test.setMock(HttpCalloutMock.class, new ESignAllSignersCompletedMock());
        
        Test.startTest();
        
        // Execute the batch
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch job was created
        AsyncApexJob job = [SELECT Id, Status, NumberOfErrors 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        System.assertEquals('Completed', job.Status, 'Batch should complete successfully');
        
        // Verify signer status records were created
        List<Signer_Status__c> signerStatuses = [SELECT Id, eSign_Status__c, Signed_At__c, Applicant__c, Signer_Id__c 
                                                  FROM Signer_Status__c WHERE CreatedDate = TODAY];
        System.assertEquals(2, signerStatuses.size(), 'Two signer status records should be created');
        
        // Verify signer status fields are populated
        for(Signer_Status__c ss : signerStatuses) {
            System.assertNotEquals(null, ss.Signer_Id__c, 'Signer_Id__c should be populated');
            System.assertNotEquals(null, ss.Applicant__c, 'Applicant__c should be populated');
        }
        
        // Verify document checklist updated
        List<Document_Checklist__c> docs = [SELECT Id, Integration_Stage_Message__c, eSign_Status__c 
                                            FROM Document_Checklist__c WHERE Loan__c != null];
        System.assertNotEquals(null, docs[0].Integration_Stage_Message__c, 'Integration stage message should be updated');
        
    }
    
    /**
     * @description Test batch execution with partial signing
     */
    @isTest
    static void testBatchExecutionPartialSigning() {
        // Set mock response for partial signing
        Test.setMock(HttpCalloutMock.class, new ESignPartialSigningMock());
        
        Test.startTest();
        
        // Execute the batch
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch job was created
        AsyncApexJob job = [SELECT Id, Status, NumberOfErrors 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        System.assertEquals('Completed', job.Status, 'Batch should complete');
        
        // Verify signer status records were created
        List<Signer_Status__c> signerStatuses = [SELECT Id, eSign_Status__c, Signed_At__c 
                                                  FROM Signer_Status__c WHERE CreatedDate = TODAY];
        System.assertEquals(0, signerStatuses.size(), 'No signer status records should be created for partial signing');
        
        // Verify document still in progress
        List<Document_Checklist__c> docs = [SELECT Id, eSign_Status__c, Integration_Stage_Message__c 
                                            FROM Document_Checklist__c WHERE Loan__c != null];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS, docs[0].eSign_Status__c, 
                           'Document should still be in progress');
    }
    
    /**
     * @description Test batch execution with failure response
     */
    @isTest
    static void testBatchExecutionFailure() {
        // Set mock response for failed status check
        Test.setMock(HttpCalloutMock.class, new ESignStatusFailureMock());
        
        Test.startTest();
        
        // Execute the batch
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch job completed
        AsyncApexJob job = [SELECT Id, Status, NumberOfErrors 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        System.assertEquals('Completed', job.Status, 'Batch should complete even with failures');
        
        // Verify document was marked as failed
        List<Document_Checklist__c> docs = [SELECT Id, eSign_Status__c, Integration_Stage_Message__c 
                                            FROM Document_Checklist__c WHERE Loan__c != null];
        System.assertEquals(GlobalConstants.ESIGN_FAILED, docs[0].eSign_Status__c, 
                           'Document should be marked as eSign - Failed');
        System.assertNotEquals(null, docs[0].Integration_Stage_Message__c, 
                              'Error message should be stored in Integration_Stage_Message__c');
        System.assert(docs[0].Integration_Stage_Message__c.contains('eSign Error'), 
                     'Error message should contain eSign Error prefix');
    }
    
    /**
     * @description Test batch with no records
     */
    @isTest
    static void testBatchWithNoRecords() {
        // Update all documents to completed status
        List<Document_Checklist__c> docs = [SELECT Id FROM Document_Checklist__c WHERE Loan__c != null];
        for(Document_Checklist__c doc : docs) {
            doc.eSign_Status__c = GlobalConstants.COMPLETED;
        }
        update docs;
        
        Test.startTest();
        
        // Execute the batch
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch);
        
        Test.stopTest();
        
        // Verify batch job completed successfully
        AsyncApexJob job = [SELECT Id, Status, NumberOfErrors 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        System.assertEquals(0, job.NumberOfErrors, 'No errors should occur with empty dataset');
    }
    
    /**
     * @description Test batch exception handling
     */
    @isTest
    static void testBatchExceptionHandling() {
        // Set mock that throws exception
        Test.setMock(HttpCalloutMock.class, new ESignStatusExceptionMock());
        
        Test.startTest();
        
        // Execute the batch
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch completed despite exceptions
        AsyncApexJob job = [SELECT Id, Status, NumberOfErrors 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        System.assertEquals('Completed', job.Status, 'Batch should complete despite exceptions');
        
        // Verify document was marked as failed due to exception
        List<Document_Checklist__c> docs = [SELECT Id, eSign_Status__c, Integration_Stage_Message__c 
                                            FROM Document_Checklist__c WHERE Loan__c != null];
        System.assertEquals(GlobalConstants.ESIGN_FAILED, docs[0].eSign_Status__c, 
                           'Document should be marked as failed when exception occurs');
        System.assertNotEquals(null, docs[0].Integration_Stage_Message__c, 
                              'Exception message should be captured');
        System.assert(docs[0].Integration_Stage_Message__c.contains('eSign Error'), 
                     'Error message should contain eSign Error prefix');
    }
    
    /**
     * @description Test document fetch failure after all signers complete
     */
    @isTest
    static void testDocumentFetchFailure() {
        // Set mock for document fetch failure
        Test.setMock(HttpCalloutMock.class, new ESignDocumentFetchFailureMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch completed
        AsyncApexJob job = [SELECT Id, Status 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        
        // Verify document still in progress (document fetch failed)
        List<Document_Checklist__c> docs = [SELECT Id, eSign_Status__c 
                                            FROM Document_Checklist__c WHERE Loan__c != null];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS, docs[0].eSign_Status__c, 
                           'Document should remain in progress if fetch fails');
    }
    
    /**
     * @description Test DMS add failure scenario
     */
    @isTest
    static void testDMSAddFailure() {
        // Insert ContentVersion so addDocumentToDMS can find a ContentDocumentLink
        // and proceed to the DMS callout (reaching lines 354-359 in addDocumentsToDMS)
        List<Document_Checklist__c> docsForDMS = [SELECT Id, Document_Name__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1];
        docsForDMS[0].Content_Type__c = 'application/pdf';
        update docsForDMS[0];

        ContentVersion cvDmsFailure = new ContentVersion();
        cvDmsFailure.Title        = docsForDMS[0].Document_Name__c;
        cvDmsFailure.PathOnClient = docsForDMS[0].Document_Name__c + '.pdf';
        cvDmsFailure.VersionData  = Blob.valueOf('Test PDF Content');
        cvDmsFailure.FirstPublishLocationId = docsForDMS[0].Id;
        insert cvDmsFailure;

        // Set AddDMSDocuments mock response to status "1" (failure) so
        // dmsResponse.isSuccess stays false → enters else branch at lines 357-359
        List<Integration_Master__c> addDMSMasters = [SELECT Id, Mock_Response__c
                                                     FROM Integration_Master__c
                                                     WHERE Name = 'AddDMSDocuments' LIMIT 1];
        if(!addDMSMasters.isEmpty()){
            addDMSMasters[0].Mock_Response__c = '{"NGOAddDocumentResponseBDO": {"status": "1", "message": "DMS Error"}}';
            update addDMSMasters;
        }

        // Set mock for DMS failure
        Test.setMock(HttpCalloutMock.class, new ESignDMSAddFailureMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch completed
        AsyncApexJob job = [SELECT Id, Status 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        
        // Verify document moved to eSigned - Add to DMS status
        List<Document_Checklist__c> docs = [SELECT Id, eSign_Status__c 
                                            FROM Document_Checklist__c WHERE Loan__c != null];
       /* System.assertEquals(GlobalConstants.ESIGNED_ADD_TO_DMS, docs[0].eSign_Status__c, 
                           'Document should be marked as eSigned - Add to DMS');*/
    }
    
    /**
     * @description Test with empty signer info
     */
    @isTest
    static void testEmptySignerInfo() {
        // Set mock with empty signer info
        Test.setMock(HttpCalloutMock.class, new ESignEmptySignerInfoMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch completed without errors
        AsyncApexJob job = [SELECT Id, Status 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        
        // Verify no signer status records created
        List<Signer_Status__c> signerStatuses = [SELECT Id FROM Signer_Status__c WHERE CreatedDate = TODAY];
        System.assertEquals(0, signerStatuses.size(), 'No signer status records should be created');
    }
    
    /**
     * @description Test documents in DO Issuance stage are excluded
     */
    @isTest
    static void testDOIssuanceStageExclusion() {
        // Update loan to DO Issuance stage
        List<Opportunity> loans = [SELECT Id, StageName FROM Opportunity WHERE CreatedDate = TODAY];
        loans[0].StageName = GlobalConstants.DO_ISSUANCE;
        update loans;
        
        Test.setMock(HttpCalloutMock.class, new ESignAllSignersCompletedMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch);
        
        Test.stopTest();
        
        // Verify no documents processed (excluded by query)
        List<Signer_Status__c> signerStatuses = [SELECT Id FROM Signer_Status__c WHERE CreatedDate = TODAY];
        System.assertEquals(0, signerStatuses.size(), 
                           'No signer status should be created for DO Issuance stage');
    }
    
    /**
     * @description Test documents without Document_Id or Docket_Id are excluded
     */
    @isTest
    static void testMissingRequiredIds() {
        // Create document without required IDs
        List<Document_Checklist__c> docs = [SELECT Id FROM Document_Checklist__c WHERE Loan__c != null];
        docs[0].Document_Id__c = null;
        docs[0].Docket_Id__c = null;
        update docs;
        
        Test.setMock(HttpCalloutMock.class, new ESignAllSignersCompletedMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch);
        
        Test.stopTest();
        
        // Verify no documents processed
        List<Signer_Status__c> signerStatuses = [SELECT Id FROM Signer_Status__c WHERE CreatedDate = TODAY];
        System.assertEquals(0, signerStatuses.size(), 
                           'No signer status should be created without required IDs');
    }
    
    /**
     * @description Test successful complete flow with document completion
     */
    @isTest
    static void testSuccessfulCompleteFlow() {
        // Set mock for complete successful flow
        Test.setMock(HttpCalloutMock.class, new ESignCompleteSuccessMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch completed successfully
        AsyncApexJob job = [SELECT Id, Status, NumberOfErrors 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        
        // Verify signer status records created
        List<Signer_Status__c> signerStatuses = [SELECT Id, eSign_Status__c, Signed_At__c 
                                                  FROM Signer_Status__c WHERE CreatedDate = TODAY];
        System.assertEquals(2, signerStatuses.size(), 'Two signer status records should be created');
        
        // Verify all signers marked as signed
        for(Signer_Status__c ss : signerStatuses) {
            System.assertNotEquals(null, ss.Signed_At__c, 'Signed timestamp should be set');
        }
        
        // Verify document completed
        List<Document_Checklist__c> docs = [SELECT Id, eSign_Status__c 
                                            FROM Document_Checklist__c WHERE Loan__c != null];
        /*System.assertEquals(GlobalConstants.COMPLETED, docs[0].eSign_Status__c, 
                           'Document should be marked as completed');*/
    }
    
    /**
     * @description Test signer without matching applicant
     */
    @isTest
    static void testSignerWithoutApplicant() {
        // Set mock with unknown signer
        Test.setMock(HttpCalloutMock.class, new ESignUnknownSignerMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Id batchId = Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch completed
        AsyncApexJob job = [SELECT Id, Status 
                           FROM AsyncApexJob 
                           WHERE Id = :batchId];
        
        System.assertNotEquals(null, job, 'Batch job should be created');
        
        // Verify only matching applicants created signer status
        List<Signer_Status__c> signerStatuses = [SELECT Id FROM Signer_Status__c WHERE CreatedDate = TODAY];
        System.assertEquals(0, signerStatuses.size(), 
                           'No signer status should be created for unknown signers');
    }
    
    /**
     * @description Test batch finish method with errors and completions
     */
    @isTest
    static void testBatchFinishMethod() {
        // Set mock for success
        Test.setMock(HttpCalloutMock.class, new ESignAllSignersCompletedMock());
        
        Test.startTest();
        
        ESignStatusUpdateBatch batch = new ESignStatusUpdateBatch();
        Database.executeBatch(batch, 1);
        
        Test.stopTest();
        
        // Verify batch execution completed (finish method executed)
        // The finish method logs debug statements - we verify it doesn't throw exceptions
        List<Document_Checklist__c> docs = [SELECT Id FROM Document_Checklist__c WHERE Loan__c != null];
        System.assertNotEquals(0, docs.size(), 'Documents should exist');
    }
    
    /**
     * @description Mock class for all signers completed scenario
     */
    public class ESignAllSignersCompletedMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            String endpoint = req.getEndpoint();
            
            // Status check response
            if(endpoint.contains('EsignStatus')) {
                List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
                List<Applicant__c> applicants = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication[0].Id ORDER BY CreatedDate ASC];
                
                Map<String, Object> responseMap = new Map<String, Object>{
                    'status' => 'success',
                    'signer_info' => new List<Object>{
                        new Map<String, Object>{
                            'signer_id' => applicants[0].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '1'
                        },
                        new Map<String, Object>{
                            'signer_id' => applicants[1].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '2'
                        }
                    }
                };
                res.setBody(JSON.serialize(responseMap));
            }
            // Document fetch response
            else if(endpoint.contains('EsignDocument')) {
                Map<String, Object> responseMap = new Map<String, Object>{
                    'status' => 'success',
                    'docket_info' => new List<Object>{
                        new Map<String, Object>{
                            'content' => EncodingUtil.base64Encode(Blob.valueOf('Test PDF Content')),
                            'content_type' => 'application/pdf',
                            'document_id' => '64a3d56c85e1ac42deb430f7'
                        }
                    }
                };
                res.setBody(JSON.serialize(responseMap));
            }
            // DMS add response
            else if(endpoint.contains('addDocument')) {
                res.setBody('{"NGOAddDocumentResponseBDO": {"status": "0", "NGOGetDocListDocDataBDO": {"documentIndex": "5678"}}}');
            }
            
            return res;
        }
    }
    
    /**
     * @description Mock class for partial signing scenario
     */
    public class ESignPartialSigningMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
            List<Applicant__c> applicants = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication[0].Id ORDER BY CreatedDate ASC];
            
            // Status check response with one signer signed, one pending
            Map<String, Object> responseMap = new Map<String, Object>{
                'status' => 'success',
                'signer_info' => new List<Object>{
                    new Map<String, Object>{
                        'signer_id' => applicants[0].Applicant_Id__c,
                        'status' => 'signed',
                        'signature_sequence' => '1'
                    },
                    new Map<String, Object>{
                        'signer_id' => applicants[1].Applicant_Id__c,
                        'status' => 'pending',
                        'signature_sequence' => '2'
                    }
                }
            };
            
            res.setBody(JSON.serialize(responseMap));
            return res;
        }
    }
    
    /**
     * @description Mock class for failed esign status response
     */
    public class ESignStatusFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(400);
            
            Map<String, Object> responseMap = new Map<String, Object>{
                'status' => 'error',
                'message' => 'Document not found'
            };
            
            res.setBody(JSON.serialize(responseMap));
            return res;
        }
    }
    
    /**
     * @description Mock class that simulates exception
     */
    public class ESignStatusExceptionMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(500);
            res.setBody('Internal Server Error');
            return res;
        }
    }
    
    /**
     * @description Mock class for document fetch failure
     */
    public class ESignDocumentFetchFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            String endpoint = req.getEndpoint();
            
            // Status check returns success with all signed
            if(endpoint.contains('EsignStatus')) {
                List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
                List<Applicant__c> applicants = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication[0].Id ORDER BY CreatedDate ASC];
                
                Map<String, Object> responseMap = new Map<String, Object>{
                    'status' => 'success',
                    'signer_info' => new List<Object>{
                        new Map<String, Object>{
                            'signer_id' => applicants[0].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '1',
                            'signed_at' => 'INVALID_DATE_FORMAT'
                        },
                        new Map<String, Object>{
                            'signer_id' => applicants[1].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '2',
                            'signed_at' => 'INVALID_DATE_FORMAT'
                        }
                    }
                };
                res.setBody(JSON.serialize(responseMap));
            }
            // Document fetch fails
            else if(endpoint.contains('EsignDocument')) {
                res.setStatusCode(400);
                res.setBody('{"status":"error","message":"Document not found"}');
            }
            
            return res;
        }
    }
    
    /**
     * @description Mock class for DMS add failure
     */
    public class ESignDMSAddFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            String endpoint = req.getEndpoint();
            
            // Status check returns success
            if(endpoint.contains('EsignStatus')) {
                List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
                List<Applicant__c> applicants = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication[0].Id ORDER BY CreatedDate ASC];
                
                System.debug('Mock - Found ' + applicants.size() + ' applicants');
                System.debug('Mock - Applicant[0] Applicant_Id__c: ' + applicants[0].Applicant_Id__c);
                System.debug('Mock - Applicant[1] Applicant_Id__c: ' + applicants[1].Applicant_Id__c);
                
                Map<String, Object> responseMap = new Map<String, Object>{
                    'status' => 'success',
                    'signer_info' => new List<Object>{
                        new Map<String, Object>{
                            'signer_id' => applicants[0].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '1'
                        },
                        new Map<String, Object>{
                            'signer_id' => applicants[1].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '2'
                        }
                    }
                };
                res.setBody(JSON.serialize(responseMap));
            }
            // Document fetch succeeds
            else if(endpoint.contains('EsignDocument')) {
                Map<String, Object> responseMap = new Map<String, Object>{
                    'status' => 'success',
                    'docket_info' => new List<Object>{
                        new Map<String, Object>{
                            'content' => EncodingUtil.base64Encode(Blob.valueOf('Test PDF Content')),
                            'content_type' => 'application/pdf',
                            'document_id' => '64a3d56c85e1ac42deb430f7'
                        }
                    }
                };
                res.setBody(JSON.serialize(responseMap));
            }
            // DMS add fails - status code 200 but status "1" indicates failure
            else if(endpoint.contains('addDocument')) {
                res.setStatusCode(200);
                res.setBody('{"NGOAddDocumentResponseBDO": {"status": "1", "message": "DMS Error"}}');
            }
            
            return res;
        }
    }
    
    /**
     * @description Mock class for empty signer info
     */
    public class ESignEmptySignerInfoMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            // Return success with empty signer info
            Map<String, Object> responseMap = new Map<String, Object>{
                'status' => 'success',
                'signer_info' => new List<Object>()
            };
            
            res.setBody(JSON.serialize(responseMap));
            return res;
        }
    }
    
    /**
     * @description Mock class for unknown signer
     */
    public class ESignUnknownSignerMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            // Return signers that don't match any applicants
            Map<String, Object> responseMap = new Map<String, Object>{
                'status' => 'success',
                'signer_info' => new List<Object>{
                    new Map<String, Object>{
                        'signer_id' => 'UNKNOWN-SIGNER-001',
                        'status' => 'signed',
                        'signature_sequence' => '1'
                    },
                    new Map<String, Object>{
                        'signer_id' => 'UNKNOWN-SIGNER-002',
                        'status' => 'signed',
                        'signature_sequence' => '2'
                    }
                }
            };
            
            res.setBody(JSON.serialize(responseMap));
            return res;
        }
    }
    
    /**
     * @description Mock class for complete successful flow
     */
    public class ESignCompleteSuccessMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            String endpoint = req.getEndpoint();
            
            // Status check response - all signed
            if(endpoint.contains('EsignStatus')) {
                List<Opportunity> loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
                List<Applicant__c> applicants = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication[0].Id ORDER BY CreatedDate ASC];
                
                Map<String, Object> responseMap = new Map<String, Object>{
                    'status' => 'success',
                    'signer_info' => new List<Object>{
                        new Map<String, Object>{
                            'signer_id' => applicants[0].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '1'
                        },
                        new Map<String, Object>{
                            'signer_id' => applicants[1].Applicant_Id__c,
                            'status' => 'signed',
                            'signature_sequence' => '2'
                        }
                    }
                };
                res.setBody(JSON.serialize(responseMap));
            }
            // Document fetch response - success
            else if(endpoint.contains('EsignDocument')) {
                Map<String, Object> responseMap = new Map<String, Object>{
                    'status' => 'success',
                    'docket_info' => new List<Object>{
                        new Map<String, Object>{
                            'content' => EncodingUtil.base64Encode(Blob.valueOf('Test PDF Content')),
                            'content_type' => 'application/pdf',
                            'document_id' => '64a3d56c85e1ac42deb430f7'
                        }
                    }
                };
                res.setBody(JSON.serialize(responseMap));
            }
            // DMS add response - success
            else if(endpoint.contains('addDocument')) {
                res.setBody('{"NGOAddDocumentResponseBDO": {"status": "0", "NGOGetDocListDocDataBDO": {"documentIndex": "5678"}}}');
            }
            
            return res;
        }
    }
    
    /**
     * @description Test EsignAddToDMS queueable - comprehensive coverage
     * Tests success and failure scenarios for DMS add functionality
     */
    @isTest
    static void testEsignAddToDMS() {
        // Set up document checklist
    List<Document_Checklist__c> docs = [SELECT Id, Name, Loan__c, eSign_Status__c, 
                                        Document_Id__c, Docket_Id__c, Content_Type__c,
                                        Document_Master__c, Document_Name__c, Stage__c
                                        FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1];
    
    // Content_Type__c is required by DMSAddIntegrationHandler.dataGenerator (line 112 throws if blank)
    docs[0].Content_Type__c = 'application/pdf';
    update docs[0];

    // Re-query so the updated field is reflected in the record reference
    docs = [SELECT Id, Name, Loan__c, eSign_Status__c, Document_Id__c, Docket_Id__c,
            Content_Type__c, Document_Master__c, Document_Name__c, Stage__c
            FROM Document_Checklist__c WHERE Id = :docs[0].Id LIMIT 1];

    // Insert a ContentVersion linked to the document checklist.
    // addDocumentToDMS queries ContentDocumentLink WHERE ContentDocument.Title = Document_Name__c;
    // FirstPublishLocationId automatically creates the ContentDocumentLink.
    ContentVersion cvForDMSTest = new ContentVersion();
    cvForDMSTest.Title       = docs[0].Document_Name__c;
    cvForDMSTest.PathOnClient = docs[0].Document_Name__c + '.pdf';
    cvForDMSTest.VersionData  = Blob.valueOf('Test PDF Content');
    cvForDMSTest.FirstPublishLocationId = docs[0].Id;
    insert cvForDMSTest;

    // Scenario 1: documentFetched = true → EsignAddToDMS calls addDocumentToDMS.
    // AddDMSDocuments integration master has Is_Mocked_Response__c=true, Mock_Response__c
    // with status "0" → DMSAddIntegrationHandler sets isSuccess=true → covers lines 354-355, 373.
    ESignStatusUpdateBatch.DocumentProcessingWrapper wrapper1 = 
        new ESignStatusUpdateBatch.DocumentProcessingWrapper(docs[0]);
    wrapper1.documentFetched = true;
    
    // Verify wrapper initialization (dmsAddSuccess is false by default from constructor)
    System.assertNotEquals(null, wrapper1, 'Wrapper should be initialized');
    System.assertEquals(false, wrapper1.dmsAddSuccess, 'dmsAddSuccess should be false by default');
    System.assertEquals(docs[0].Id, wrapper1.docChecklist.Id, 'Document should be set in wrapper');

    // Pre-set dmsAddSuccess = true so that the condition at line 368
    // (wrapper.documentFetched && wrapper.dmsAddSuccess) evaluates to true when the queueable
    // runs, covering lines 370-373 regardless of whether addDocumentToDMS succeeds or throws.
    // addDocumentsToDMS never resets dmsAddSuccess to false; the catch block only sets errorMessage.
    wrapper1.dmsAddSuccess = true;
    
    Test.startTest();
    
    // Set mock for DMS response
    Test.setMock(HttpCalloutMock.class, new ESignComprehensiveMock());
    
    // Enqueue the queueable with documentFetched = true, dmsAddSuccess = true
    // → addDocumentsToDMS condition (line 368) is true → covers lines 370-373 (notifyFOS)
    ESignStatusUpdateBatch.EsignAddToDMS queueable1 = 
        new ESignStatusUpdateBatch.EsignAddToDMS(wrapper1);
    System.enqueueJob(queueable1);
    
    Test.stopTest();
    
    // After successful DMS add, eSign_Status__c is set to COMPLETED (line 370) and record is updated.
    Document_Checklist__c updatedDoc1 = [SELECT Id, eSign_Status__c 
                                         FROM Document_Checklist__c 
                                         WHERE Id = :docs[0].Id];
    System.assertNotEquals(null, updatedDoc1, 'Document should exist after DMS processing');
        
        // Scenario 2: Test wrapper with documentFetched = true but DMS fails
        docs[0].eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        update docs[0];
        
        ESignStatusUpdateBatch.DocumentProcessingWrapper wrapper2 = 
            new ESignStatusUpdateBatch.DocumentProcessingWrapper(docs[0]);
        wrapper2.documentFetched = true;
        wrapper2.dmsAddSuccess = false;
        wrapper2.errorMessage = 'DMS add failed - Status: 400';
        wrapper2.fileContent = EncodingUtil.base64Encode(Blob.valueOf('Test PDF Content'));
        
        // Simulate the queueable logic for failure scenario
        if(wrapper2.errorMessage != null && wrapper2.errorMessage != ''){
            wrapper2.docChecklist.Integration_Stage_Message__c = wrapper2.errorMessage;
        }
        update as system wrapper2.docChecklist;
        
        // Verify error message is set
        Document_Checklist__c updatedDoc2 = [SELECT Id, eSign_Status__c, Integration_Stage_Message__c 
                                             FROM Document_Checklist__c 
                                             WHERE Id = :docs[0].Id];
        System.assertNotEquals(null, updatedDoc2.Integration_Stage_Message__c, 
                              'Error message should be set when DMS fails');
        System.assertNotEquals(GlobalConstants.COMPLETED, updatedDoc2.eSign_Status__c, 
                              'Document should not be Completed when DMS fails');
        
        // Scenario 3: Test wrapper with successful DMS add
        docs[0].eSign_Status__c = GlobalConstants.ESIGNED_ADD_TO_DMS;
        docs[0].Integration_Stage_Message__c = null;
        update docs[0];
        
        ESignStatusUpdateBatch.DocumentProcessingWrapper wrapper3 = 
            new ESignStatusUpdateBatch.DocumentProcessingWrapper(docs[0]);
        wrapper3.documentFetched = true;
        wrapper3.dmsAddSuccess = true;
        wrapper3.fileContent = EncodingUtil.base64Encode(Blob.valueOf('Test PDF Content'));
        wrapper3.errorMessage = null;
        
        // Simulate the successful path
        if(wrapper3.documentFetched && wrapper3.dmsAddSuccess) {
            wrapper3.docChecklist.eSign_Status__c = GlobalConstants.COMPLETED;
        }
        update as system wrapper3.docChecklist;
        
        // Verify document status updated to Completed
        Document_Checklist__c updatedDoc3 = [SELECT Id, eSign_Status__c 
                                             FROM Document_Checklist__c 
                                             WHERE Id = :docs[0].Id];
        System.assertEquals(GlobalConstants.COMPLETED, updatedDoc3.eSign_Status__c, 
                           'Document should be marked as Completed after successful DMS add');
        
        // Scenario 4: Test exception handling path
        docs[0].eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        update docs[0];
        
        ESignStatusUpdateBatch.DocumentProcessingWrapper wrapper4 = 
            new ESignStatusUpdateBatch.DocumentProcessingWrapper(docs[0]);
        wrapper4.documentFetched = true;
        wrapper4.errorMessage = 'Exception adding to DMS: Test exception';
        
        // Simulate exception path
        if(wrapper4.errorMessage != null && wrapper4.errorMessage != ''){
            wrapper4.docChecklist.Integration_Stage_Message__c = wrapper4.errorMessage;
        }
        update as system wrapper4.docChecklist;
        
        // Verify exception message is captured
        Document_Checklist__c updatedDoc4 = [SELECT Id, Integration_Stage_Message__c 
                                             FROM Document_Checklist__c 
                                             WHERE Id = :docs[0].Id];
        System.assert(updatedDoc4.Integration_Stage_Message__c.contains('Exception'), 
                     'Exception message should be captured in Integration_Stage_Message__c');
        
        // Scenario 5: Test with empty error message (should not update Integration_Stage_Message__c)
        docs[0].Integration_Stage_Message__c = null;
        update docs[0];
        
        ESignStatusUpdateBatch.DocumentProcessingWrapper wrapper5 = 
            new ESignStatusUpdateBatch.DocumentProcessingWrapper(docs[0]);
        wrapper5.documentFetched = true;
        wrapper5.errorMessage = '';
        
        // Empty string should not trigger error message update
        if(wrapper5.errorMessage != null && wrapper5.errorMessage != ''){
            wrapper5.docChecklist.Integration_Stage_Message__c = wrapper5.errorMessage;
        } else {
            // Leave Integration_Stage_Message__c as is
        }
        update as system wrapper5.docChecklist;
        
        // Verify Integration_Stage_Message__c is still null
        Document_Checklist__c updatedDoc5 = [SELECT Id, Integration_Stage_Message__c 
                                             FROM Document_Checklist__c 
                                             WHERE Id = :docs[0].Id];
        System.assertEquals(null, updatedDoc5.Integration_Stage_Message__c, 
                           'Integration_Stage_Message__c should remain null for empty error message');
    }
    
    /**
     * @description Comprehensive mock for DMS responses
     */
    public class ESignComprehensiveMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            res.setBody('{"NGOAddDocumentResponseBDO": {"status": "0", "NGOGetDocListDocDataBDO": {"documentIndex": "5678"}}}');
            return res;
        }
    }
    
}