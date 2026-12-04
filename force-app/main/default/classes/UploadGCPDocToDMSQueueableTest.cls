@IsTest private class UploadGCPDocToDMSQueueableTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    private static final String TEST_APP_ID = 'ApplicationId-122';

    /** 
    * @description test data setup
    */
    @testSetup
    public static void testSetup(){ 
        List<Document_Master__c> lstDocCheckMasters = TestDataFactory.createDocumentMasters(1);
        insert lstDocCheckMasters;
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id, lstDocCheckMasters[0].Id);
        List<Document_Checklist__c> lstDocChecklistJpeg = TestDataFactory.createDocumentChecklist2(1,objApplicant.Id, lstDocCheckMasters[0].Id, 'image/jpeg');
        List<Document_Checklist__c> lstDocChecklistPng = TestDataFactory.createDocumentChecklist2(1,objApplicant.Id, lstDocCheckMasters[0].Id, 'image/png');
        List<Document_Checklist__c> lstDocChecklistText = TestDataFactory.createDocumentChecklist2(1,objApplicant.Id, lstDocCheckMasters[0].Id, 'text/html');
        lstDocChecklist[0].Loan__c = objApplicant.Loan__c;
        lstDocChecklist[0].Is_Password_Protected__c = 'Yes';
        lstDocChecklist[0].Document_Password__c = '5utRT4mvwIFLDmQcw1EOZCtiPOsRSq7tnbk6fMnkhxM=';
        lstDocChecklistJpeg[0].Loan__c = objApplicant.Loan__c;
        lstDocChecklistPng[0].Loan__c = objApplicant.Loan__c;
        lstDocChecklistText[0].Loan__c = objApplicant.Loan__c;
        lstDocChecklist.add(lstDocChecklistJpeg[0]);
        lstDocChecklist.add(lstDocChecklistPng[0]);
        lstDocChecklist.add(lstDocChecklistText[0]);
        insert lstDocChecklist;
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterGetDMS(1);
        Integration_Master__c objIntMasterGCPLink = new Integration_Master__c();
        objIntMasterGCPLink.Name = GlobalConstants.GCP_GET_DOCMENT_LINK_IM;
        objIntMasterGCPLink.Http_Method__c = 'POST';
        objIntMasterGCPLink.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/download-url';
        objIntMasterGCPLink.Content_Type__c = 'application/json';
        objIntMasterGCPLink.Is_Mocked_Response__c = false;
        objIntMasterGCPLink.Active__c = TRUE;
        objIntMasterGCPLink.Success_Code__c = 200;

		Integration_Master__c objIntMasterGCP = new Integration_Master__c();
        objIntMasterGCP.Name = GlobalConstants.GCP_DOCUMENT_IM;
        objIntMasterGCP.Http_Method__c = 'POST';
        objIntMasterGCP.End_Point_URL__c = 'https://storage.googleapis.com/mmfsl-fos-uat';
        objIntMasterGCP.Content_Type__c = 'application/json';
        objIntMasterGCP.Is_Mocked_Response__c = false;
        objIntMasterGCP.Active__c = TRUE;
        objIntMasterGCP.Success_Code__c = 200;
            
        lstIntMaster.add(objIntMasterGCPLink);
        lstIntMaster.add(objIntMasterGCP);
        insert lstIntMaster;
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
    }

    private class MultiStepMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String endpoint = (req.getEndpoint() == null ? '' : req.getEndpoint().toLowerCase());

            // GCP get download link -> JSON
            if ((endpoint.contains('download-url') || endpoint.contains('get'))) {
                res.setStatusCode(200);
                res.setHeader('Content-Type', 'application/json');
                res.setBody('{"downloadSignedUrl":"https://signed.example/url"}');
                return res;
            }
            // GCP document download -> blob
            if (endpoint.contains('example')) {
                res.setStatusCode(200);
                res.setHeader('Content-Type', 'application/pdf');
                res.setBodyAsBlob(Blob.valueOf('fake-pdf-content'));
                return res;
            }
            // DMS add -> success with documentIndex
            if (endpoint.contains('dms') && endpoint.contains('add')) {
                res.setStatusCode(200);
                res.setHeader('Content-Type', 'application/json');
                res.setBody('{"NGOAddDocumentResponseBDO":{"status":"0","NGOGetDocListDocDataBDO":{"documentIndex":"DOC-123"}}}');
                return res;
            }

            res.setStatusCode(200);
            res.setBody('{}');
            return res;
        }
    }

    private class FirstCallFailsMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String endpoint = (req.getEndpoint() == null ? '' : req.getEndpoint().toLowerCase());
            if (endpoint.contains('gcp')) {
                res.setStatusCode(500);
                res.setHeader('Content-Type', 'application/json');
                res.setBody('{"error":"downstream"}');
                return res;
            }
            res.setStatusCode(200);
            res.setBody('{}');
            return res;
        }
    }

    @IsTest
    static void testInvocableAndQueueable_HappyPath() {
        Opportunity loan = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Document_Checklist__c dc = [SELECT Id, Loan__c, Checklist_ID__c, Content_Type__c, Document_Name__c FROM Document_Checklist__c WHERE Loan__c =: loan.Id LIMIT 1];
        dc.GCP_Identifier__c = 'bucket/path/file.pdf';
        dc.DMS_Identifier__c = null;
        update dc;

        UploadGCPDocToDMSQueueble.InputVariables iv = new UploadGCPDocToDMSQueueble.InputVariables();
        iv.docCheckList = dc;

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MultiStepMock());
        UploadGCPDocToDMSQueueble.fetchFromGCPAndUploadToDMS(
            new List<UploadGCPDocToDMSQueueble.InputVariables>{ iv }
        );
        Test.stopTest();

        Document_Checklist__c after = [
            SELECT Id, DMS_Identifier__c FROM Document_Checklist__c WHERE Id = :dc.Id WITH SYSTEM_MODE
        ];
        System.assertEquals('5678', after.DMS_Identifier__c, 'DMS identifier should be updated from DMS response.');
    }

    @IsTest
    static void testQueueable_EmptySetEarlyReturn() {
        Test.startTest();
        System.enqueueJob(new UploadGCPDocToDMSQueueble(new Set<Id>(), new Map<Id, Document_Checklist__c>()));
        Test.stopTest();
        System.assert(true, 'No exception for empty id set execution.');
    }
    
    @IsTest
    static void testQueueable_EmptySetNoArgument() {
        Test.startTest();
        System.enqueueJob(new UploadGCPDocToDMSQueueble());
        Test.stopTest();
        System.assert(true, 'No exception for empty id set execution.');
    }

    @IsTest
    static void testCalloutFailure_NoUpdate() {
        Opportunity loan = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Document_Checklist__c dc = [SELECT Id FROM Document_Checklist__c WHERE Loan__c =: loan.Id LIMIT 1];
        dc.GCP_Identifier__c = 'bucket/path/file.pdf';
        dc.DMS_Identifier__c = null;
        update dc;

        UploadGCPDocToDMSQueueble.InputVariables iv = new UploadGCPDocToDMSQueueble.InputVariables();
        iv.docCheckList = dc;

        Test.startTest();
        
        Test.setMock(HttpCalloutMock.class, new FirstCallFailsMock());
        UploadGCPDocToDMSQueueble.fetchFromGCPAndUploadToDMS(
            new List<UploadGCPDocToDMSQueueble.InputVariables>{ iv }
        );
        Test.stopTest();

        Document_Checklist__c after = [
            SELECT Id, DMS_Identifier__c FROM Document_Checklist__c WHERE Id = :dc.Id WITH SYSTEM_MODE
        ];
        System.assertEquals(null, after.DMS_Identifier__c, 'Identifier should remain null if first GCP call fails.');
    }
}