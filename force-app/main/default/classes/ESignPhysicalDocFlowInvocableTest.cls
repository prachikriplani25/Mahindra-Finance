/**
 * @description       : 
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 10-10-2023
 * @last modified by  : Rohit Goel
**/
@isTest
public with sharing class ESignPhysicalDocFlowInvocableTest {
     /**
    * @description Test Setup method
    * @author Rohit Goel | 10-10-2023 
    **/
    @TestSetup
    public static void testSetup(){
        // Create test data
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '16422';
        insert accList;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Post Sanction';
        oppList[0].Sub_Stage__c = 'Document Generation';
        oppList[0].AccountId = accList[0].Id;
        oppList[0].Disbursement_Type__c = 'TA adjustment';
        oppList[0].Application_Id__c ='APP-1234';
        insert oppList;
        List<Loan_Asset__c> loanAssetRec = TestDataFactory.createloanAssetRecords(1);
        loanAssetRec[0].Loan__c = oppList[0].Id;
        loanAssetRec[0].Dealer_Broker_Name__c = accList[0].Id;
        Insert loanAssetRec;
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'Esign';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v2/EsignRequest';
        objIntMaster.Content_Type__c = 'application/json';
        insert objIntMaster;
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Agreement';
        objDocMaster.Document_Id__c = 'DM-00011152';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id, objDocMaster.Id);
        lstDocChecklist[0].Document_Master__c = objDocMaster.Id;
        lstDocChecklist[0].Document_Name__c ='Loan Agreement';
        lstDocChecklist[0].eSign_Status__c = 'eSign - Failed';
        lstDocChecklist[0].Is_Physical_Signed__c = true;
        lstDocChecklist[0].Loan__c = oppList[0].Id;
        insert lstDocChecklist;
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheckEsign(1, null);
        lstContentVersion[0].FirstPublishLocationId = lstDocChecklist[0].Id;
        lstContentVersion[0].Title ='Loan Agreement';
        insert lstContentVersion;
        List<Integration_Master__c> intgMaster=TestDataFactory.createIntegrationMasterGetDMS(1);  
        intgMaster.addAll(TestDataFactory.createIntegrationMasterLeegalityIntegration(1));     
        insert intgMaster;
        System.runAs (new User(id= UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            testUser.SAP_ID__c ='Admin';
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            insert permissionList;
            }
    }
    /**
    * @description Test method to test signature method
    * @author Rohit Goel | 10-10-2023 
    **/
    @isTest
    public static void testGetMahindraRepSignature(){
        String masterName =GlobalConstants.ESIGN_INTEGRATION_MASTER;
        Opportunity testOpporutnity = [SELECT Id,Name,CPC_Pre_DO_Verification_Task_Status__c FROM Opportunity where Application_Id__c ='APP-1234' Limit 1];
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null, testOpporutnity.Id, GlobalConstants.ESIGN_INTEGRATION_MASTER);
        Document_Checklist__c docChecklist = [SELECT Id,eSign_Status__c,Is_Physical_Signed__c,Document_Name__c,Loan__r.Application_Id__c,Content_Type__c from Document_Checklist__c WHERE Loan__r.Application_Id__c = 'APP-1234' LIMIT 1];
        testOpporutnity.CPC_Pre_DO_Verification_Task_Status__c = 'Completed';
        String jsonResponse ='{"status":"success","message":"recieved","docket_id":"6523d382236d4018d307266d","signer_info":[{"signer_ref_id":"0485e40f-59a6-4d1d-9696-40310bbfdd86","signer_id":"6523d382236d4018d3072670","document_id":"6523d382236d4018d307266e","reference_doc_id":"a059H000002MD5VQAW"}],"api_response_id":"6523d383236d4018d3072679","custom":[{"document_id":"6523d382236d4018d307266e","appName":"MMFSL-Salesforce-UDAAN-UAT"}],"response_time_stamp":"2023-10-09T15:48:43","NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"JVBERi0xLjMKJeu3lNC+CjMgMCBvYmoKPDwvVHlwZSAvUGFnZQovUGFyZW50IDEgMCBSCi9SZXNvdXJjZXMgMiAwIFIKL01lZGlhQm94IFswIDAgNTk1LjI3OTk5OTk5OTk5OTk3MjcgODQxLjg4OTk5OTk5OTk5OTk4NjRdCi9Db250ZW50cyA0IDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovTGVuZ3RoIDQyNQo+PgpzdHJlYW0KMC41NjcwMDAwMDAwMDAwMDAxIHcKMCBHCkJUCi9GMSAxNiBUZgoxOC4zOTk5OTk5OTk5OTk5OTg2IFRMCjAgZwo1Ni42OTI5MTMzODU4MjY3Nzc1IDc4NS4xOTcwODY2MTQxNzMyNTg2IFRkCig8IURPQ1RZUEUgaHRtbD4pIFRqClQqICg8aHRtbD4pIFRqClQqICg8aGVhZD4pIFRqClQqICg8L2hlYWQ+KSBUagpUKiAoPGJvZHk+KSBUagpUKiAoPHA+VGhpcyBpcyB2ZXJ5IHNpbXBsZSB0ZW1wbGF0ZSB3aXRoIGZldyBiYXNpYyBtZXJnZSBmaWVsZHMmbmJzcDs8L3A+KSBUagpUKiAoPHA+VGhpcyB0ZW1wbGF0ZSBpcyBjcmVhdGVkIGZvciBMb2FuIGFwcGxpY2F0aW9uIFJYRzI5MDQyMDI1NiB3aGljaCBpcyBjcmVhdGVkIGZvciBwcmltYXJ5IGJvcnJvd2VyIGFzIE5pa2hpbDwvcD4pIFRqClQqICg8L2JvZHk+KSBUagpUKiAoPC9odG1sPikgVGoKRVQKZW5kc3RyZWFtCmVuZG9iagoxIDAgb2JqCjw8L1R5cGUgL1BhZ2VzCi9LaWRzIFszIDAgUiBdCi9Db3VudCAxCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9IZWx2ZXRpY2EtQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhLU9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKOCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0hlbHZldGljYS1Cb2xkT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago5IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvQ291cmllcgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMSAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMiAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZE9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTMgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Sb21hbgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxNCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL1RpbWVzLUJvbGQKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTUgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1JdGFsaWMKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Cb2xkSXRhbGljCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvWmFwZkRpbmdiYXRzCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE4IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvU3ltYm9sCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjIgMCBvYmoKPDwKL1Byb2NTZXQgWy9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUldCi9Gb250IDw8Ci9GMSA1IDAgUgovRjIgNiAwIFIKL0YzIDcgMCBSCi9GNCA4IDAgUgovRjUgOSAwIFIKL0Y2IDEwIDAgUgovRjcgMTEgMCBSCi9GOCAxMiAwIFIKL0Y5IDEzIDAgUgovRjEwIDE0IDAgUgovRjExIDE1IDAgUgovRjEyIDE2IDAgUgovRjEzIDE3IDAgUgovRjE0IDE4IDAgUgo+PgovWE9iamVjdCA8PAo+Pgo+PgplbmRvYmoKMTkgMCBvYmoKPDwKL1Byb2R1Y2VyIChqc1BERiAyLjUuMSkKL0NyZWF0aW9uRGF0ZSAoRDoyMDIzMDQyNzIxMTY0NyswNSczMCcpCj4+CmVuZG9iagoyMCAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovUGFnZXMgMSAwIFIKL09wZW5BY3Rpb24gWzMgMCBSIC9GaXRIIG51bGxdCi9QYWdlTGF5b3V0IC9PbmVDb2x1bW4KPj4KZW5kb2JqCnhyZWYKMCAyMQowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDA2MjggMDAwMDAgbiAKMDAwMDAwMjQ0NSAwMDAwMCBuIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAxNTIgMDAwMDAgbiAKMDAwMDAwMDY4NSAwMDAwMCBuIAowMDAwMDAwODEwIDAwMDAwIG4gCjAwMDAwMDA5NDAgMDAwMDAgbiAKMDAwMDAwMTA3MyAwMDAwMCBuIAowMDAwMDAxMjEwIDAwMDAwIG4gCjAwMDAwMDEzMzMgMDAwMDAgbiAKMDAwMDAwMTQ2MiAwMDAwMCBuIAowMDAwMDAxNTk0IDAwMDAwIG4gCjAwMDAwMDE3MzAgMDAwMDAgbiAKMDAwMDAwMTg1OCAwMDAwMCBuIAowMDAwMDAxOTg1IDAwMDAwIG4gCjAwMDAwMDIxMTQgMDAwMDAgbiAKMDAwMDAwMjI0NyAwMDAwMCBuIAowMDAwMDAyMzQ5IDAwMDAwIG4gCjAwMDAwMDI2OTMgMDAwMDAgbiAKMDAwMDAwMjc3OSAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9TaXplIDIxCi9Sb290IDIwIDAgUgovSW5mbyAxOSAwIFIKL0lEIFsgPEMyMkE2QkMzODY0QUY2RDUzMjIxNEFGRkI3NTRFNDk3PiA8QzIyQTZCQzM4NjRBRjZENTMyMjE0QUZGQjc1NEU0OTc+IF0KPj4Kc3RhcnR4cmVmCjI4ODMKJSVFT0Y=","documentName":"eStamped Loan Agreement.pdf","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                  Title = docChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Loan__c = testOpporutnity.Id;
        update objIntgChecklist;
            User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = jsonResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Test.startTest();
            System.runAs(u){
                UPDATE testOpporutnity;
            }
            Test.stopTest();    
            System.assertEquals('eSign - Failed', [SELECT Id,eSign_Status__c,Is_Physical_Signed__c from Document_Checklist__c where Id=: docChecklist.Id].eSign_Status__c,'Matched');
}
}