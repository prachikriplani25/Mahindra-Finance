/**
 * @description       : Test Class for PDF Viewer Controller
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 05-03-2023
 * @last modified by  : Rohit Goel
**/
@IsTest
public with sharing class DocumentViewerControllerTest {
    
    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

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
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY ];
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
    @IsTest
    public static void testGetDMSDocument() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where createddate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c WHERE Content_Type__c = 'application/pdf' LIMIT 1 ];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"JVBERi0xLjMKJeu3lNC+CjMgMCBvYmoKPDwvVHlwZSAvUGFnZQovUGFyZW50IDEgMCBSCi9SZXNvdXJjZXMgMiAwIFIKL01lZGlhQm94IFswIDAgNTk1LjI3OTk5OTk5OTk5OTk3MjcgODQxLjg4OTk5OTk5OTk5OTk4NjRdCi9Db250ZW50cyA0IDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovTGVuZ3RoIDQyNQo+PgpzdHJlYW0KMC41NjcwMDAwMDAwMDAwMDAxIHcKMCBHCkJUCi9GMSAxNiBUZgoxOC4zOTk5OTk5OTk5OTk5OTg2IFRMCjAgZwo1Ni42OTI5MTMzODU4MjY3Nzc1IDc4NS4xOTcwODY2MTQxNzMyNTg2IFRkCig8IURPQ1RZUEUgaHRtbD4pIFRqClQqICg8aHRtbD4pIFRqClQqICg8aGVhZD4pIFRqClQqICg8L2hlYWQ+KSBUagpUKiAoPGJvZHk+KSBUagpUKiAoPHA+VGhpcyBpcyB2ZXJ5IHNpbXBsZSB0ZW1wbGF0ZSB3aXRoIGZldyBiYXNpYyBtZXJnZSBmaWVsZHMmbmJzcDs8L3A+KSBUagpUKiAoPHA+VGhpcyB0ZW1wbGF0ZSBpcyBjcmVhdGVkIGZvciBMb2FuIGFwcGxpY2F0aW9uIFJYRzI5MDQyMDI1NiB3aGljaCBpcyBjcmVhdGVkIGZvciBwcmltYXJ5IGJvcnJvd2VyIGFzIE5pa2hpbDwvcD4pIFRqClQqICg8L2JvZHk+KSBUagpUKiAoPC9odG1sPikgVGoKRVQKZW5kc3RyZWFtCmVuZG9iagoxIDAgb2JqCjw8L1R5cGUgL1BhZ2VzCi9LaWRzIFszIDAgUiBdCi9Db3VudCAxCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9IZWx2ZXRpY2EtQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhLU9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKOCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0hlbHZldGljYS1Cb2xkT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago5IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvQ291cmllcgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMSAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMiAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZE9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTMgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Sb21hbgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxNCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL1RpbWVzLUJvbGQKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTUgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1JdGFsaWMKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Cb2xkSXRhbGljCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvWmFwZkRpbmdiYXRzCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE4IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvU3ltYm9sCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjIgMCBvYmoKPDwKL1Byb2NTZXQgWy9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUldCi9Gb250IDw8Ci9GMSA1IDAgUgovRjIgNiAwIFIKL0YzIDcgMCBSCi9GNCA4IDAgUgovRjUgOSAwIFIKL0Y2IDEwIDAgUgovRjcgMTEgMCBSCi9GOCAxMiAwIFIKL0Y5IDEzIDAgUgovRjEwIDE0IDAgUgovRjExIDE1IDAgUgovRjEyIDE2IDAgUgovRjEzIDE3IDAgUgovRjE0IDE4IDAgUgo+PgovWE9iamVjdCA8PAo+Pgo+PgplbmRvYmoKMTkgMCBvYmoKPDwKL1Byb2R1Y2VyIChqc1BERiAyLjUuMSkKL0NyZWF0aW9uRGF0ZSAoRDoyMDIzMDQyNzIxMTY0NyswNSczMCcpCj4+CmVuZG9iagoyMCAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovUGFnZXMgMSAwIFIKL09wZW5BY3Rpb24gWzMgMCBSIC9GaXRIIG51bGxdCi9QYWdlTGF5b3V0IC9PbmVDb2x1bW4KPj4KZW5kb2JqCnhyZWYKMCAyMQowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDA2MjggMDAwMDAgbiAKMDAwMDAwMjQ0NSAwMDAwMCBuIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAxNTIgMDAwMDAgbiAKMDAwMDAwMDY4NSAwMDAwMCBuIAowMDAwMDAwODEwIDAwMDAwIG4gCjAwMDAwMDA5NDAgMDAwMDAgbiAKMDAwMDAwMTA3MyAwMDAwMCBuIAowMDAwMDAxMjEwIDAwMDAwIG4gCjAwMDAwMDEzMzMgMDAwMDAgbiAKMDAwMDAwMTQ2MiAwMDAwMCBuIAowMDAwMDAxNTk0IDAwMDAwIG4gCjAwMDAwMDE3MzAgMDAwMDAgbiAKMDAwMDAwMTg1OCAwMDAwMCBuIAowMDAwMDAxOTg1IDAwMDAwIG4gCjAwMDAwMDIxMTQgMDAwMDAgbiAKMDAwMDAwMjI0NyAwMDAwMCBuIAowMDAwMDAyMzQ5IDAwMDAwIG4gCjAwMDAwMDI2OTMgMDAwMDAgbiAKMDAwMDAwMjc3OSAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9TaXplIDIxCi9Sb290IDIwIDAgUgovSW5mbyAxOSAwIFIKL0lEIFsgPEMyMkE2QkMzODY0QUY2RDUzMjIxNEFGRkI3NTRFNDk3PiA8QzIyQTZCQzM4NjRBRjZENTMyMjE0QUZGQjc1NEU0OTc+IF0KPj4Kc3RhcnR4cmVmCjI4ODMKJSVFT0Y=","documentName":"eStamped Loan Agreement.pdf","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DocumentViewerController docView = new DocumentViewerController();
            // Called remoted action method
            DocumentViewerController.ResultWrapper pdf = DocumentViewerController.doCallout(objDocChecklist.Id)    ;
            Test.stopTest();  
            // asserting that doc Content which is returned in pdf variable is not null
            System.assertNotEquals(null, pdf);
        }
    }
    
    // HttpCalloutMock that returns signed URL for first request and binary blob for second
    private class GCPFlowMock implements HttpCalloutMock {
        private final Boolean firstOk;
        private final Boolean emptySignedUrl;
    
        GCPFlowMock(Boolean firstOk, Boolean emptySignedUrl) {
            this.firstOk = firstOk;
            this.emptySignedUrl = emptySignedUrl;
        }
    
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String endpoint = req.getEndpoint();
    
            // 1) First call: getDocumentUsingGCPId -> returns signed URL JSON
            // Identify by Integration Master endpoint fragment if known, otherwise route by request method/JSON
            // We key off presence of "download" not being in endpoint to treat it as first call.
            if (endpoint == null || !endpoint.toLowerCase().contains('http')) {
                // Defensive default
            }
            // Heuristic: if method is POST and request body looks like {"objectName": "..."} treat as first call
            if (req.getMethod() == 'POST' && req.getBody() != null && req.getBody().contains('objectName')) {
                if (firstOk) {
                    String urlToReturn = emptySignedUrl ? '' : 'https://storage.googleapis.com/mmfsl-fos-uat/25/06/05/consent/191b6083-f5aa-4676-9758-08453f8b4652-DOC_REF_1.jpeg?X-Goog-Algorithm=GOOG4-RSA-SHA256&X-Goog-Credential=aadhar-api-service-account-863%40mmfsl-fos-uat.iam.gserviceaccount.com%2F20251226%2Fauto%2Fstorage%2Fgoog4_request&X-Goog-Date=20251226T100113Z&X-Goog-Expires=300&X-Goog-SignedHeaders=host&X-Goog-Signature=1a173db554ff4fac416748fcda4e68772fa873f8969329d87cd840d8ea9aa8b4c7618996415134623b4cae37a4017196b35efe59f34747a129bc6aab42a7deac3b6015ea5555ac94e74da063ca9c4ff4f6b5c54a688e82baec62d1219d0364ef8cf307c95a928803b5d80707514ae4f2b93982759c8fca0ddc1c727a1a7fc581de0a72e549766abeed56e324c65853b4bdbe0dd0c7e778ed512aaf3b6e58a6295ab27e3adc747bd17c3db762b9bcf1cd4d415c777879907b75958f1eddc06f612837cfc3c3ec5b1c0276829747bcf651152ec5753b381754f82c886d04b9311d751068806e0b9c86a8d20a46fc2da6b58cfa87c916467c098f94845162dd256c';
                    res.setStatusCode(200);
                    res.setBody('{"downloadSignedUrl":"' + urlToReturn + '"}');
                } else {
                    res.setStatusCode(500);
                    res.setBody('{"message":"Error"}');
                }
                return res;
            }
    
            // 2) Second call: getDocumentUsingGCPLink -> endpoint will be the signed URL
            // Return binary blob; Apex will read responseAsBlob
            res.setStatusCode(200);
            Blob content = Blob.valueOf('PDFBYTES');
            res.setBodyAsBlob(content);
            // Content-Type optional for this flow; controller encodes blob to base64
            res.setHeader('Content-Type', 'application/pdf');
            return res;
        }
    }
    
    private static Document_CheckList__c makeDocChecklist(Boolean setLoanAndApplicant) {
    
        Document_CheckList__c dc = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c WHERE Content_Type__c = 'application/pdf' LIMIT 1 ];
        // Ensure GCP_Identifier__c is not null, DMS_Identifier__c is null to hit GCP branch
        dc.GCP_Identifier__c = 'bucket/path/file.pdf';
        dc.DMS_Identifier__c = null;
        // Provide content type for downstream (not used in getDMSDocument branch directly)
        // If your org enforces required fields on this object, populate them here accordingly
        update dc;
        return dc;
    }
    
    @IsTest
    static void test_getDMSDocument_GCPBranch_success() {
        // Data setup
        Document_CheckList__c dc = makeDocChecklist(false);
    
        // Mock: first call returns signed URL, second returns blob
        Test.setMock(HttpCalloutMock.class, new GCPFlowMock(true, false));
    
        Test.startTest();
        DocumentViewerController.ResultWrapper result = DocumentViewerController.getDMSDocument(dc.Id);
        Test.stopTest();
    
        System.assertEquals(null, result.errorMessage, 'No error expected');
        System.assertNotEquals(null, result.base64, 'Base64 should be populated');
    
        // Decode and verify content
        Blob decoded = EncodingUtil.base64Decode(result.base64);
        System.assertEquals(Blob.valueOf('PDFBYTES'), decoded, 'Decoded content should match mock blob');
        // fileTypeMap depends on App_Constants__mdt MagicNumber in org; do not assert unless metadata is guaranteed
    }
    
    @IsTest
    static void test_getDMSDocument_GCPBranch_firstCallFailure_setsError() {
        Document_CheckList__c dc = makeDocChecklist(false);
    
        // Mock: first call HTTP 500
        Test.setMock(HttpCalloutMock.class, new GCPFlowMock(false, false));
    
        Test.startTest();
        DocumentViewerController.ResultWrapper result = DocumentViewerController.getDMSDocument(dc.Id);
        Test.stopTest();
    
        System.assertEquals('Failed to Get Document!!!', result.errorMessage, 'Should set failure message on first-call error');
        System.assertEquals(null, result.base64, 'No content on error');
    }
    
    @IsTest
    static void test_getDMSDocument_GCPBranch_emptySignedUrl_setsError() {
        Document_CheckList__c dc = makeDocChecklist(false);
    
        // Mock: first call 200 but empty URL
        Test.setMock(HttpCalloutMock.class, new GCPFlowMock(true, true));
    
        Test.startTest();
        DocumentViewerController.ResultWrapper result = DocumentViewerController.getDMSDocument(dc.Id);
        Test.stopTest();
    
        System.assertEquals('Failed to Get Document!!!', result.errorMessage, 'Should set failure message when signed URL is empty');
        System.assertEquals(null, result.base64, 'No content when URL is empty');
    }
    
    @IsTest
    public static void testGetDMSDocumentNegetive() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where CreatedDate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c WHERE Content_Type__c = 'application/pdf' LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"JVBERi0xLjMKJeu3lNC+CjMgMCBvYmoKPDwvVHlwZSAvUGFnZQovUGFyZW50IDEgMCBSCi9SZXNvdXJjZXMgMiAwIFIKL01lZGlhQm94IFswIDAgNTk1LjI3OTk5OTk5OTk5OTk3MjcgODQxLjg4OTk5OTk5OTk5OTk4NjRdCi9Db250ZW50cyA0IDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovTGVuZ3RoIDQyNQo+PgpzdHJlYW0KMC41NjcwMDAwMDAwMDAwMDAxIHcKMCBHCkJUCi9GMSAxNiBUZgoxOC4zOTk5OTk5OTk5OTk5OTg2IFRMCjAgZwo1Ni42OTI5MTMzODU4MjY3Nzc1IDc4NS4xOTcwODY2MTQxNzMyNTg2IFRkCig8IURPQ1RZUEUgaHRtbD4pIFRqClQqICg8aHRtbD4pIFRqClQqICg8aGVhZD4pIFRqClQqICg8L2hlYWQ+KSBUagpUKiAoPGJvZHk+KSBUagpUKiAoPHA+VGhpcyBpcyB2ZXJ5IHNpbXBsZSB0ZW1wbGF0ZSB3aXRoIGZldyBiYXNpYyBtZXJnZSBmaWVsZHMmbmJzcDs8L3A+KSBUagpUKiAoPHA+VGhpcyB0ZW1wbGF0ZSBpcyBjcmVhdGVkIGZvciBMb2FuIGFwcGxpY2F0aW9uIFJYRzI5MDQyMDI1NiB3aGljaCBpcyBjcmVhdGVkIGZvciBwcmltYXJ5IGJvcnJvd2VyIGFzIE5pa2hpbDwvcD4pIFRqClQqICg8L2JvZHk+KSBUagpUKiAoPC9odG1sPikgVGoKRVQKZW5kc3RyZWFtCmVuZG9iagoxIDAgb2JqCjw8L1R5cGUgL1BhZ2VzCi9LaWRzIFszIDAgUiBdCi9Db3VudCAxCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9IZWx2ZXRpY2EtQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhLU9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKOCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0hlbHZldGljYS1Cb2xkT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago5IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvQ291cmllcgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMSAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMiAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZE9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTMgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Sb21hbgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxNCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL1RpbWVzLUJvbGQKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTUgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1JdGFsaWMKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Cb2xkSXRhbGljCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvWmFwZkRpbmdiYXRzCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE4IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvU3ltYm9sCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjIgMCBvYmoKPDwKL1Byb2NTZXQgWy9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUldCi9Gb250IDw8Ci9GMSA1IDAgUgovRjIgNiAwIFIKL0YzIDcgMCBSCi9GNCA4IDAgUgovRjUgOSAwIFIKL0Y2IDEwIDAgUgovRjcgMTEgMCBSCi9GOCAxMiAwIFIKL0Y5IDEzIDAgUgovRjEwIDE0IDAgUgovRjExIDE1IDAgUgovRjEyIDE2IDAgUgovRjEzIDE3IDAgUgovRjE0IDE4IDAgUgo+PgovWE9iamVjdCA8PAo+Pgo+PgplbmRvYmoKMTkgMCBvYmoKPDwKL1Byb2R1Y2VyIChqc1BERiAyLjUuMSkKL0NyZWF0aW9uRGF0ZSAoRDoyMDIzMDQyNzIxMTY0NyswNSczMCcpCj4+CmVuZG9iagoyMCAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovUGFnZXMgMSAwIFIKL09wZW5BY3Rpb24gWzMgMCBSIC9GaXRIIG51bGxdCi9QYWdlTGF5b3V0IC9PbmVDb2x1bW4KPj4KZW5kb2JqCnhyZWYKMCAyMQowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDA2MjggMDAwMDAgbiAKMDAwMDAwMjQ0NSAwMDAwMCBuIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAxNTIgMDAwMDAgbiAKMDAwMDAwMDY4NSAwMDAwMCBuIAowMDAwMDAwODEwIDAwMDAwIG4gCjAwMDAwMDA5NDAgMDAwMDAgbiAKMDAwMDAwMTA3MyAwMDAwMCBuIAowMDAwMDAxMjEwIDAwMDAwIG4gCjAwMDAwMDEzMzMgMDAwMDAgbiAKMDAwMDAwMTQ2MiAwMDAwMCBuIAowMDAwMDAxNTk0IDAwMDAwIG4gCjAwMDAwMDE3MzAgMDAwMDAgbiAKMDAwMDAwMTg1OCAwMDAwMCBuIAowMDAwMDAxOTg1IDAwMDAwIG4gCjAwMDAwMDIxMTQgMDAwMDAgbiAKMDAwMDAwMjI0NyAwMDAwMCBuIAowMDAwMDAyMzQ5IDAwMDAwIG4gCjAwMDAwMDI2OTMgMDAwMDAgbiAKMDAwMDAwMjc3OSAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9TaXplIDIxCi9Sb290IDIwIDAgUgovSW5mbyAxOSAwIFIKL0lEIFsgPEMyMkE2QkMzODY0QUY2RDUzMjIxNEFGRkI3NTRFNDk3PiA8QzIyQTZCQzM4NjRBRjZENTMyMjE0QUZGQjc1NEU0OTc+IF0KPj4Kc3RhcnR4cmVmCjI4ODMKJSVFT0Y=","documentName":"eStamped Loan Agreement.pdf","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Called remoted action method
            DocumentViewerController.ResultWrapper pdf = DocumentViewerController.doCallout(objDocChecklist.Id)    ;
            Test.stopTest();  
            // asserting that doc Content which is returned in pdf variable is not null
            System.assertNotEquals(null, pdf.errorMessage);
        }
    }

    /** 
    * @description To test generate report
    */
    @isTest
    public static void testGenerateReport(){
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where CreatedDate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c WHERE Content_Type__c = 'application/pdf' LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"JVBERi0xLjMKJeu3lNC+CjMgMCBvYmoKPDwvVHlwZSAvUGFnZQovUGFyZW50IDEgMCBSCi9SZXNvdXJjZXMgMiAwIFIKL01lZGlhQm94IFswIDAgNTk1LjI3OTk5OTk5OTk5OTk3MjcgODQxLjg4OTk5OTk5OTk5OTk4NjRdCi9Db250ZW50cyA0IDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovTGVuZ3RoIDQyNQo+PgpzdHJlYW0KMC41NjcwMDAwMDAwMDAwMDAxIHcKMCBHCkJUCi9GMSAxNiBUZgoxOC4zOTk5OTk5OTk5OTk5OTg2IFRMCjAgZwo1Ni42OTI5MTMzODU4MjY3Nzc1IDc4NS4xOTcwODY2MTQxNzMyNTg2IFRkCig8IURPQ1RZUEUgaHRtbD4pIFRqClQqICg8aHRtbD4pIFRqClQqICg8aGVhZD4pIFRqClQqICg8L2hlYWQ+KSBUagpUKiAoPGJvZHk+KSBUagpUKiAoPHA+VGhpcyBpcyB2ZXJ5IHNpbXBsZSB0ZW1wbGF0ZSB3aXRoIGZldyBiYXNpYyBtZXJnZSBmaWVsZHMmbmJzcDs8L3A+KSBUagpUKiAoPHA+VGhpcyB0ZW1wbGF0ZSBpcyBjcmVhdGVkIGZvciBMb2FuIGFwcGxpY2F0aW9uIFJYRzI5MDQyMDI1NiB3aGljaCBpcyBjcmVhdGVkIGZvciBwcmltYXJ5IGJvcnJvd2VyIGFzIE5pa2hpbDwvcD4pIFRqClQqICg8L2JvZHk+KSBUagpUKiAoPC9odG1sPikgVGoKRVQKZW5kc3RyZWFtCmVuZG9iagoxIDAgb2JqCjw8L1R5cGUgL1BhZ2VzCi9LaWRzIFszIDAgUiBdCi9Db3VudCAxCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9IZWx2ZXRpY2EtQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhLU9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKOCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0hlbHZldGljYS1Cb2xkT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago5IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvQ291cmllcgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMSAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMiAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZE9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTMgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Sb21hbgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxNCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL1RpbWVzLUJvbGQKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTUgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1JdGFsaWMKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Cb2xkSXRhbGljCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvWmFwZkRpbmdiYXRzCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE4IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvU3ltYm9sCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjIgMCBvYmoKPDwKL1Byb2NTZXQgWy9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUldCi9Gb250IDw8Ci9GMSA1IDAgUgovRjIgNiAwIFIKL0YzIDcgMCBSCi9GNCA4IDAgUgovRjUgOSAwIFIKL0Y2IDEwIDAgUgovRjcgMTEgMCBSCi9GOCAxMiAwIFIKL0Y5IDEzIDAgUgovRjEwIDE0IDAgUgovRjExIDE1IDAgUgovRjEyIDE2IDAgUgovRjEzIDE3IDAgUgovRjE0IDE4IDAgUgo+PgovWE9iamVjdCA8PAo+Pgo+PgplbmRvYmoKMTkgMCBvYmoKPDwKL1Byb2R1Y2VyIChqc1BERiAyLjUuMSkKL0NyZWF0aW9uRGF0ZSAoRDoyMDIzMDQyNzIxMTY0NyswNSczMCcpCj4+CmVuZG9iagoyMCAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovUGFnZXMgMSAwIFIKL09wZW5BY3Rpb24gWzMgMCBSIC9GaXRIIG51bGxdCi9QYWdlTGF5b3V0IC9PbmVDb2x1bW4KPj4KZW5kb2JqCnhyZWYKMCAyMQowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDA2MjggMDAwMDAgbiAKMDAwMDAwMjQ0NSAwMDAwMCBuIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAxNTIgMDAwMDAgbiAKMDAwMDAwMDY4NSAwMDAwMCBuIAowMDAwMDAwODEwIDAwMDAwIG4gCjAwMDAwMDA5NDAgMDAwMDAgbiAKMDAwMDAwMTA3MyAwMDAwMCBuIAowMDAwMDAxMjEwIDAwMDAwIG4gCjAwMDAwMDEzMzMgMDAwMDAgbiAKMDAwMDAwMTQ2MiAwMDAwMCBuIAowMDAwMDAxNTk0IDAwMDAwIG4gCjAwMDAwMDE3MzAgMDAwMDAgbiAKMDAwMDAwMTg1OCAwMDAwMCBuIAowMDAwMDAxOTg1IDAwMDAwIG4gCjAwMDAwMDIxMTQgMDAwMDAgbiAKMDAwMDAwMjI0NyAwMDAwMCBuIAowMDAwMDAyMzQ5IDAwMDAwIG4gCjAwMDAwMDI2OTMgMDAwMDAgbiAKMDAwMDAwMjc3OSAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9TaXplIDIxCi9Sb290IDIwIDAgUgovSW5mbyAxOSAwIFIKL0lEIFsgPEMyMkE2QkMzODY0QUY2RDUzMjIxNEFGRkI3NTRFNDk3PiA8QzIyQTZCQzM4NjRBRjZENTMyMjE0QUZGQjc1NEU0OTc+IF0KPj4Kc3RhcnR4cmVmCjI4ODMKJSVFT0Y=","documentName":"eStamped Loan Agreement.pdf","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String contId = DocumentViewerController.generateBureauReport(objDocChecklist.Id);
            Test.stopTest();  
            // asserting that doc Content is not nullss
            Assert.isTrue(contId!=null,'contId should not be blank');
        }
    }
    /** 
    * @description To test generate report
    */
     @isTest
    public static void testGenerateReport2(){
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where Createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where Createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where Createddate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c WHERE Content_Type__c = 'image/jpeg' LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        
        ContentVersion conVer = new ContentVersion();
         conVer.PathOnClient = 'BureauReport.jpeg';
         conVer.Title = 'BureauReport';
         conVer.VersionData = EncodingUtil.base64Decode('test');
        conVer.FirstPublishLocationId = objDocChecklist.Id;
        Insert conVer;
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"iVBORw0KGgoAAAANSUhEUgAAABEAAAAOCAMAAAD+MweGAAADAFBMVEUAAAAAAFUAAKoAAP8AJAAAJFUAJKoAJP8ASQAASVUASaoASf8AbQAAbVUAbaoAbf8AkgAAklUAkqoAkv8AtgAAtlUAtqoAtv8A2wAA21UA26oA2/8A/wAA/1UA/6oA//8kAAAkAFUkAKokAP8kJAAkJFUkJKokJP8kSQAkSVUkSaokSf8kbQAkbVUkbaokbf8kkgAkklUkkqokkv8ktgAktlUktqoktv8k2wAk21Uk26ok2/8k/wAk/1Uk/6ok//9JAABJAFVJAKpJAP9JJABJJFVJJKpJJP9JSQBJSVVJSapJSf9JbQBJbVVJbapJbf9JkgBJklVJkqpJkv9JtgBJtlVJtqpJtv9J2wBJ21VJ26pJ2/9J/wBJ/1VJ/6pJ//9tAABtAFVtAKptAP9tJABtJFVtJKptJP9tSQBtSVVtSaptSf9tbQBtbVVtbaptbf9tkgBtklVtkqptkv9ttgBttlVttqpttv9t2wBt21Vt26pt2/9t/wBt/1Vt/6pt//+SAACSAFWSAKqSAP+SJACSJFWSJKqSJP+SSQCSSVWSSaqSSf+SbQCSbVWSbaqSbf+SkgCSklWSkqqSkv+StgCStlWStqqStv+S2wCS21WS26qS2/+S/wCS/1WS/6qS//+2AAC2AFW2AKq2AP+2JAC2JFW2JKq2JP+2SQC2SVW2Saq2Sf+2bQC2bVW2baq2bf+2kgC2klW2kqq2kv+2tgC2tlW2tqq2tv+22wC221W226q22/+2/wC2/1W2/6q2///bAADbAFXbAKrbAP/bJADbJFXbJKrbJP/bSQDbSVXbSarbSf/bbQDbbVXbbarbbf/bkgDbklXbkqrbkv/btgDbtlXbtqrbtv/b2wDb21Xb26rb2//b/wDb/1Xb/6rb////AAD/AFX/AKr/AP//JAD/JFX/JKr/JP//SQD/SVX/Sar/Sf//bQD/bVX/bar/bf//kgD/klX/kqr/kv//tgD/tlX/tqr/tv//2wD/21X/26r/2////wD//1X//6r////qm24uAAAA1ElEQVR42h1PMW4CQQwc73mlFJGCQChFIp0Rh0RBGV5AFUXKC/KPfCFdqryEgoJ8IX0KEF64q0PPnow3jT2WxzNj+gAgAGfvvDdCQIHoSnGYcGDE2nH92DoRqTYJ2bTcsKgqhIi47VdgAWNmwFSFA1UAAT2sSFcnq8a3x/zkkJrhaHT3N+hD3aH7ZuabGHX7bsSMhxwTJLr3evf1e0nBVcwmqcTZuatKoJaB7dSHjTZdM0G1HBTWefly//q2EB7/BEvk5vmzeQaJ7/xKPImpzv8/s4grhAxHl0DsqGUAAAAASUVORK5CYII=","documentName":"eStamped Loan Agreement.png","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String contId;
            try{
            	 contId = DocumentViewerController.generateBureauReport(objDocChecklist.Id);
            }
            catch(Exception ex){
                Assert.isTrue(contId==null,'contId should  be blank');
            }
            Test.stopTest();  
        }
    }
    
    /** 
    * @description To test generate report
    */
     @isTest
    public static void testGenerateReport3(){
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where  Createddate = today];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where createddate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c WHERE Content_Type__c = 'image/png' LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Document_Name__c = 'BureauReport';
        update objDocChecklist;
        
        ContentVersion conVer = new ContentVersion();
         conVer.PathOnClient = 'BureauReport.png';
         conVer.Title = 'BureauReport';
         conVer.VersionData = EncodingUtil.base64Decode('test');
        conVer.FirstPublishLocationId = objDocChecklist.Id;
        Insert conVer;
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"iVBORw0KGgoAAAANSUhEUgAAABEAAAAOCAMAAAD+MweGAAADAFBMVEUAAAAAAFUAAKoAAP8AJAAAJFUAJKoAJP8ASQAASVUASaoASf8AbQAAbVUAbaoAbf8AkgAAklUAkqoAkv8AtgAAtlUAtqoAtv8A2wAA21UA26oA2/8A/wAA/1UA/6oA//8kAAAkAFUkAKokAP8kJAAkJFUkJKokJP8kSQAkSVUkSaokSf8kbQAkbVUkbaokbf8kkgAkklUkkqokkv8ktgAktlUktqoktv8k2wAk21Uk26ok2/8k/wAk/1Uk/6ok//9JAABJAFVJAKpJAP9JJABJJFVJJKpJJP9JSQBJSVVJSapJSf9JbQBJbVVJbapJbf9JkgBJklVJkqpJkv9JtgBJtlVJtqpJtv9J2wBJ21VJ26pJ2/9J/wBJ/1VJ/6pJ//9tAABtAFVtAKptAP9tJABtJFVtJKptJP9tSQBtSVVtSaptSf9tbQBtbVVtbaptbf9tkgBtklVtkqptkv9ttgBttlVttqpttv9t2wBt21Vt26pt2/9t/wBt/1Vt/6pt//+SAACSAFWSAKqSAP+SJACSJFWSJKqSJP+SSQCSSVWSSaqSSf+SbQCSbVWSbaqSbf+SkgCSklWSkqqSkv+StgCStlWStqqStv+S2wCS21WS26qS2/+S/wCS/1WS/6qS//+2AAC2AFW2AKq2AP+2JAC2JFW2JKq2JP+2SQC2SVW2Saq2Sf+2bQC2bVW2baq2bf+2kgC2klW2kqq2kv+2tgC2tlW2tqq2tv+22wC221W226q22/+2/wC2/1W2/6q2///bAADbAFXbAKrbAP/bJADbJFXbJKrbJP/bSQDbSVXbSarbSf/bbQDbbVXbbarbbf/bkgDbklXbkqrbkv/btgDbtlXbtqrbtv/b2wDb21Xb26rb2//b/wDb/1Xb/6rb////AAD/AFX/AKr/AP//JAD/JFX/JKr/JP//SQD/SVX/Sar/Sf//bQD/bVX/bar/bf//kgD/klX/kqr/kv//tgD/tlX/tqr/tv//2wD/21X/26r/2////wD//1X//6r////qm24uAAAA1ElEQVR42h1PMW4CQQwc73mlFJGCQChFIp0Rh0RBGV5AFUXKC/KPfCFdqryEgoJ8IX0KEF64q0PPnow3jT2WxzNj+gAgAGfvvDdCQIHoSnGYcGDE2nH92DoRqTYJ2bTcsKgqhIi47VdgAWNmwFSFA1UAAT2sSFcnq8a3x/zkkJrhaHT3N+hD3aH7ZuabGHX7bsSMhxwTJLr3evf1e0nBVcwmqcTZuatKoJaB7dSHjTZdM0G1HBTWefly//q2EB7/BEvk5vmzeQaJ7/xKPImpzv8/s4grhAxHl0DsqGUAAAAASUVORK5CYII=","documentName":"eStamped Loan Agreement.png","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String contId;
            try{
            	 contId = DocumentViewerController.generateBureauReport(objDocChecklist.Id);
            }
            catch(Exception ex){
                Assert.isTrue(contId==null,'contId should  be blank');
            }
             Assert.isTrue(contId!=null,'contId should not be blank');
            Test.stopTest();  
        }
    }
    
    /** 
    * @description To test generate report
    */
     @isTest
    public static void testGenerateReport4(){
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where createddate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c WHERE Content_Type__c = 'image/jpeg' LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Document_Name__c = 'BureauReport';
        update objDocChecklist;
        DocumentViewerController.ResultWrapper objRW = new DocumentViewerController.ResultWrapper();
        objRW.content ='';
        ContentVersion conVer = new ContentVersion();
         conVer.PathOnClient = 'BureauReport.jpeg';
         conVer.Title = 'BureauReport';
         conVer.VersionData = EncodingUtil.base64Decode('test');
        conVer.FirstPublishLocationId = objDocChecklist.Id;
        Insert conVer;
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"/9j/4AAQSkZJRgABAQAAAQABAAD//gAfQ29tcHJlc3NlZCBieSBqcGVnLXJlY29tcHJlc3P/2wCEAAQEBAQEBAQEBAQGBgUGBggHBwcHCAwJCQkJCQwTDA4MDA4MExEUEA8QFBEeFxUVFx4iHRsdIiolJSo0MjRERFwBBAQEBAQEBAQEBAYGBQYGCAcHBwcIDAkJCQkJDBMMDgwMDgwTERQQDxAUER4XFRUXHiIdGx0iKiUlKjQyNEREXP/CABEIAA4AEQMBIgACEQEDEQH/xAAXAAEAAwAAAAAAAAAAAAAAAAAGAwcI/9oACAEBAAAAADCgzHqitv/EABUBAQEAAAAAAAAAAAAAAAAAAAQH/9oACAECEAAAAI4T/8QAFQEBAQAAAAAAAAAAAAAAAAAABAf/2gAIAQMQAAAApCf/xAApEAACAQIFAQgDAAAAAAAAAAABAgMFEgAEBhEhExAVIiNBQlFjlNHj/9oACAEBAAE/AKFR0rE8iPmREkQVmUcuwJ9v7xXdGtTKc0piWKfqosKSbxzyjnix38RPyqjcjYY7m+mqfgf0xp2tPp+rZSqJD1lhcF4rrbwCG2u2O3IxTtPZfUcGW1RV8zM+bqlDhgeKEiKGGOS2fythfcG9Sx7P/8QAIBEAAQIFBQAAAAAAAAAAAAAAAwARAQIEEhMVIVJhof/aAAgBAgEBPwCpmMIt+Rh7NDtakXj6v//EAB8RAAADCQAAAAAAAAAAAAAAAAABAgMEERITIjFBYf/aAAgBAwEBPwBu8UDRFNp5PYmR0f/Z","documentName":"eStamped Loan Agreement.jpeg","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            String contId;
            try{
            	 contId = DocumentViewerController.generateBureauReport(objDocChecklist.Id);
            }
            catch(Exception ex){
                Assert.isTrue(contId==null,'contId should  be blank');
            }
             Assert.isTrue(contId!=null,'contId should not be blank');
            Test.stopTest();  
        }
    }
    
    @IsTest
    public static void testGetDocument() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where CreatedDate = today];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where createddate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c Where createddate = today LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"JVBERi0xLjMKJeu3lNC+CjMgMCBvYmoKPDwvVHlwZSAvUGFnZQovUGFyZW50IDEgMCBSCi9SZXNvdXJjZXMgMiAwIFIKL01lZGlhQm94IFswIDAgNTk1LjI3OTk5OTk5OTk5OTk3MjcgODQxLjg4OTk5OTk5OTk5OTk4NjRdCi9Db250ZW50cyA0IDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovTGVuZ3RoIDQyNQo+PgpzdHJlYW0KMC41NjcwMDAwMDAwMDAwMDAxIHcKMCBHCkJUCi9GMSAxNiBUZgoxOC4zOTk5OTk5OTk5OTk5OTg2IFRMCjAgZwo1Ni42OTI5MTMzODU4MjY3Nzc1IDc4NS4xOTcwODY2MTQxNzMyNTg2IFRkCig8IURPQ1RZUEUgaHRtbD4pIFRqClQqICg8aHRtbD4pIFRqClQqICg8aGVhZD4pIFRqClQqICg8L2hlYWQ+KSBUagpUKiAoPGJvZHk+KSBUagpUKiAoPHA+VGhpcyBpcyB2ZXJ5IHNpbXBsZSB0ZW1wbGF0ZSB3aXRoIGZldyBiYXNpYyBtZXJnZSBmaWVsZHMmbmJzcDs8L3A+KSBUagpUKiAoPHA+VGhpcyB0ZW1wbGF0ZSBpcyBjcmVhdGVkIGZvciBMb2FuIGFwcGxpY2F0aW9uIFJYRzI5MDQyMDI1NiB3aGljaCBpcyBjcmVhdGVkIGZvciBwcmltYXJ5IGJvcnJvd2VyIGFzIE5pa2hpbDwvcD4pIFRqClQqICg8L2JvZHk+KSBUagpUKiAoPC9odG1sPikgVGoKRVQKZW5kc3RyZWFtCmVuZG9iagoxIDAgb2JqCjw8L1R5cGUgL1BhZ2VzCi9LaWRzIFszIDAgUiBdCi9Db3VudCAxCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9IZWx2ZXRpY2EtQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhLU9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKOCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0hlbHZldGljYS1Cb2xkT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago5IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvQ291cmllcgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMSAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMiAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZE9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTMgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Sb21hbgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxNCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL1RpbWVzLUJvbGQKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTUgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1JdGFsaWMKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Cb2xkSXRhbGljCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvWmFwZkRpbmdiYXRzCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE4IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvU3ltYm9sCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjIgMCBvYmoKPDwKL1Byb2NTZXQgWy9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUldCi9Gb250IDw8Ci9GMSA1IDAgUgovRjIgNiAwIFIKL0YzIDcgMCBSCi9GNCA4IDAgUgovRjUgOSAwIFIKL0Y2IDEwIDAgUgovRjcgMTEgMCBSCi9GOCAxMiAwIFIKL0Y5IDEzIDAgUgovRjEwIDE0IDAgUgovRjExIDE1IDAgUgovRjEyIDE2IDAgUgovRjEzIDE3IDAgUgovRjE0IDE4IDAgUgo+PgovWE9iamVjdCA8PAo+Pgo+PgplbmRvYmoKMTkgMCBvYmoKPDwKL1Byb2R1Y2VyIChqc1BERiAyLjUuMSkKL0NyZWF0aW9uRGF0ZSAoRDoyMDIzMDQyNzIxMTY0NyswNSczMCcpCj4+CmVuZG9iagoyMCAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovUGFnZXMgMSAwIFIKL09wZW5BY3Rpb24gWzMgMCBSIC9GaXRIIG51bGxdCi9QYWdlTGF5b3V0IC9PbmVDb2x1bW4KPj4KZW5kb2JqCnhyZWYKMCAyMQowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDA2MjggMDAwMDAgbiAKMDAwMDAwMjQ0NSAwMDAwMCBuIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAxNTIgMDAwMDAgbiAKMDAwMDAwMDY4NSAwMDAwMCBuIAowMDAwMDAwODEwIDAwMDAwIG4gCjAwMDAwMDA5NDAgMDAwMDAgbiAKMDAwMDAwMTA3MyAwMDAwMCBuIAowMDAwMDAxMjEwIDAwMDAwIG4gCjAwMDAwMDEzMzMgMDAwMDAgbiAKMDAwMDAwMTQ2MiAwMDAwMCBuIAowMDAwMDAxNTk0IDAwMDAwIG4gCjAwMDAwMDE3MzAgMDAwMDAgbiAKMDAwMDAwMTg1OCAwMDAwMCBuIAowMDAwMDAxOTg1IDAwMDAwIG4gCjAwMDAwMDIxMTQgMDAwMDAgbiAKMDAwMDAwMjI0NyAwMDAwMCBuIAowMDAwMDAyMzQ5IDAwMDAwIG4gCjAwMDAwMDI2OTMgMDAwMDAgbiAKMDAwMDAwMjc3OSAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9TaXplIDIxCi9Sb290IDIwIDAgUgovSW5mbyAxOSAwIFIKL0lEIFsgPEMyMkE2QkMzODY0QUY2RDUzMjIxNEFGRkI3NTRFNDk3PiA8QzIyQTZCQzM4NjRBRjZENTMyMjE0QUZGQjc1NEU0OTc+IF0KPj4Kc3RhcnR4cmVmCjI4ODMKJSVFT0Y=","documentName":"eStamped Loan Agreement.pdf","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Called remoted action method
            DocumentViewerController.ResultWrapper pdf = DocumentViewerController.getDocument(objDocChecklist.Id)    ;
            Test.stopTest();  
            // asserting that doc Content which is returned in pdf variable is not null
            System.assertNotEquals(null, pdf);
        }
    }
    
    @IsTest
    public static void testgetDocumentNegetive() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c Where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c Where createddate = today LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c Where createddate = today LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion Where createddate = today LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c  WHERE Content_Type__c = 'application/pdf' LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"JVBERi0xLjMKJeu3lNC+CjMgMCBvYmoKPDwvVHlwZSAvUGFnZQovUGFyZW50IDEgMCBSCi9SZXNvdXJjZXMgMiAwIFIKL01lZGlhQm94IFswIDAgNTk1LjI3OTk5OTk5OTk5OTk3MjcgODQxLjg4OTk5OTk5OTk5OTk4NjRdCi9Db250ZW50cyA0IDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovTGVuZ3RoIDQyNQo+PgpzdHJlYW0KMC41NjcwMDAwMDAwMDAwMDAxIHcKMCBHCkJUCi9GMSAxNiBUZgoxOC4zOTk5OTk5OTk5OTk5OTg2IFRMCjAgZwo1Ni42OTI5MTMzODU4MjY3Nzc1IDc4NS4xOTcwODY2MTQxNzMyNTg2IFRkCig8IURPQ1RZUEUgaHRtbD4pIFRqClQqICg8aHRtbD4pIFRqClQqICg8aGVhZD4pIFRqClQqICg8L2hlYWQ+KSBUagpUKiAoPGJvZHk+KSBUagpUKiAoPHA+VGhpcyBpcyB2ZXJ5IHNpbXBsZSB0ZW1wbGF0ZSB3aXRoIGZldyBiYXNpYyBtZXJnZSBmaWVsZHMmbmJzcDs8L3A+KSBUagpUKiAoPHA+VGhpcyB0ZW1wbGF0ZSBpcyBjcmVhdGVkIGZvciBMb2FuIGFwcGxpY2F0aW9uIFJYRzI5MDQyMDI1NiB3aGljaCBpcyBjcmVhdGVkIGZvciBwcmltYXJ5IGJvcnJvd2VyIGFzIE5pa2hpbDwvcD4pIFRqClQqICg8L2JvZHk+KSBUagpUKiAoPC9odG1sPikgVGoKRVQKZW5kc3RyZWFtCmVuZG9iagoxIDAgb2JqCjw8L1R5cGUgL1BhZ2VzCi9LaWRzIFszIDAgUiBdCi9Db3VudCAxCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9IZWx2ZXRpY2EtQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhLU9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKOCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0hlbHZldGljYS1Cb2xkT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago5IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvQ291cmllcgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMSAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMiAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZE9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTMgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Sb21hbgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxNCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL1RpbWVzLUJvbGQKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTUgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1JdGFsaWMKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Cb2xkSXRhbGljCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvWmFwZkRpbmdiYXRzCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE4IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvU3ltYm9sCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjIgMCBvYmoKPDwKL1Byb2NTZXQgWy9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUldCi9Gb250IDw8Ci9GMSA1IDAgUgovRjIgNiAwIFIKL0YzIDcgMCBSCi9GNCA4IDAgUgovRjUgOSAwIFIKL0Y2IDEwIDAgUgovRjcgMTEgMCBSCi9GOCAxMiAwIFIKL0Y5IDEzIDAgUgovRjEwIDE0IDAgUgovRjExIDE1IDAgUgovRjEyIDE2IDAgUgovRjEzIDE3IDAgUgovRjE0IDE4IDAgUgo+PgovWE9iamVjdCA8PAo+Pgo+PgplbmRvYmoKMTkgMCBvYmoKPDwKL1Byb2R1Y2VyIChqc1BERiAyLjUuMSkKL0NyZWF0aW9uRGF0ZSAoRDoyMDIzMDQyNzIxMTY0NyswNSczMCcpCj4+CmVuZG9iagoyMCAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovUGFnZXMgMSAwIFIKL09wZW5BY3Rpb24gWzMgMCBSIC9GaXRIIG51bGxdCi9QYWdlTGF5b3V0IC9PbmVDb2x1bW4KPj4KZW5kb2JqCnhyZWYKMCAyMQowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDA2MjggMDAwMDAgbiAKMDAwMDAwMjQ0NSAwMDAwMCBuIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAxNTIgMDAwMDAgbiAKMDAwMDAwMDY4NSAwMDAwMCBuIAowMDAwMDAwODEwIDAwMDAwIG4gCjAwMDAwMDA5NDAgMDAwMDAgbiAKMDAwMDAwMTA3MyAwMDAwMCBuIAowMDAwMDAxMjEwIDAwMDAwIG4gCjAwMDAwMDEzMzMgMDAwMDAgbiAKMDAwMDAwMTQ2MiAwMDAwMCBuIAowMDAwMDAxNTk0IDAwMDAwIG4gCjAwMDAwMDE3MzAgMDAwMDAgbiAKMDAwMDAwMTg1OCAwMDAwMCBuIAowMDAwMDAxOTg1IDAwMDAwIG4gCjAwMDAwMDIxMTQgMDAwMDAgbiAKMDAwMDAwMjI0NyAwMDAwMCBuIAowMDAwMDAyMzQ5IDAwMDAwIG4gCjAwMDAwMDI2OTMgMDAwMDAgbiAKMDAwMDAwMjc3OSAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9TaXplIDIxCi9Sb290IDIwIDAgUgovSW5mbyAxOSAwIFIKL0lEIFsgPEMyMkE2QkMzODY0QUY2RDUzMjIxNEFGRkI3NTRFNDk3PiA8QzIyQTZCQzM4NjRBRjZENTMyMjE0QUZGQjc1NEU0OTc+IF0KPj4Kc3RhcnR4cmVmCjI4ODMKJSVFT0Y=","documentName":"eStamped Loan Agreement.pdf","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Called remoted action method
            DocumentViewerController.ResultWrapper pdf = DocumentViewerController.getDocument(objDocChecklist.Id)    ;
            Test.stopTest();  
            // asserting that doc Content which is returned in pdf variable is not null
            System.assertNotEquals(null, pdf.errorMessage);
        }
    }
}