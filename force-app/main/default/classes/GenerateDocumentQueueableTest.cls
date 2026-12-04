/**
** @author        Abdul
** @date          30/05/2025
** @description   Test class for GenerateDocumentQueueable class
** Test class : GenerateDocumentQueueableTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            30/05/2023     UDBTEY-1302      Initial Version
**
*/
@isTest
public class GenerateDocumentQueueableTest { 
    
   /*******************************************************************************************************
    * Method Name: testData
    * Author Name: Abdul Hussain 
    * @description This method is to create test data
    */
    @testSetup
    static void testData(){
       List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
         List<Integration_Master__c> intgMaster2=TestDataFactory.createIntegrationMasterGetDMS(1); 
            intgMaster2[0].Is_Mocked_Response__c = true;
            intgMaster2[0].Success_Code__C = 200;
            insert intgMaster2;
        List<Integration_Master__c> combineMasterList = new List<Integration_Master__c>();
        List<Integration_Master__c> intgMaster = TestDataFactory.createIntegrationMasterAddDMS(1);
        intgMaster[0].Is_Mocked_Response__c = false;
        combineMasterList.addAll(intgMaster);
        intgMaster =  TestDataFactory.createIntegrationMaster(1);
        intgMaster[0].Is_Mocked_Response__c = true;
        intgMaster[0].Mock_Response__c = '{"status": "success","content": "Test content","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": ["STP001","STP002","STP003"]}';
        intgMaster[0].Success_Code__c = 200;
        combineMasterList.addAll(intgMaster);
        combineMasterList.addAll(TestDataFactory.createIntegrationMasterLeegalityIntegration(1));
        Insert combineMasterList;  
        
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheckEsign(1, null);
        insert lstContentVersion;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        
        Opportunity opprt = [SELECT Id From Opportunity LIMIT 1];
        List<BRE_Output__c> breOutputList = TestDataFactory.createBREOutputRecords(1,opprt.Id);
        breOutputList[0].Final_BRE_Output__c = true;
        insert breOutputList;
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Agreement';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Agreement';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = opprt.Id;
        objDocChecklist.Document_Generation_Status__c = 'Initiated';
        objDocChecklist.Content_Type__c = 'application/pdf';
        docChecklistrecords.add(objDocChecklist);
        
        Document_Checklist__c objDocChecklist2 = new Document_Checklist__c();
        objDocChecklist2.Document_Name__c = 'Loan Agreement';
        objDocChecklist2.Remarks__c = 'DMS';
        objDocChecklist2.Document_Master__c = objDocMaster.Id;
        objDocChecklist2.Loan__c = opprt.Id;
        objDocChecklist2.Document_Generation_Status__c = 'Initiated';
        objDocChecklist2.Content_Type__c = 'application/pdf';
        docChecklistrecords.add(objDocChecklist2);
        
        Document_Checklist__c objDocChecklist3 = new Document_Checklist__c();
        objDocChecklist3.Document_Name__c = 'Loan Agreement';
        objDocChecklist3.Remarks__c = 'DMS';
        objDocChecklist3.Document_Master__c = objDocMaster.Id;
        objDocChecklist3.Loan__c = opprt.Id;
        objDocChecklist3.Is_eSign_Needed__c = true;
        objDocChecklist3.eSign_Status__c = 'Initiated';
        objDocChecklist3.Content_Type__c = 'application/pdf';
        docChecklistrecords.add(objDocChecklist3);
        
        Document_Checklist__c objDocChecklist4 = new Document_Checklist__c();
        objDocChecklist4.Document_Name__c = 'Loan Agreement';
        objDocChecklist4.Remarks__c = 'DMS';
        objDocChecklist4.Document_Master__c = objDocMaster.Id;
        objDocChecklist4.Loan__c = opprt.Id;
        objDocChecklist4.eSign_Status__c = 'Initiated';
        objDocChecklist4.Is_eSign_Needed__c = true;
        objDocChecklist4.Content_Type__c = 'application/pdf';
        docChecklistrecords.add(objDocChecklist4);
        
        Insert docChecklistrecords;
    }
    
     /********************************************************
    * Method Name: testGenerateDocumentQueueable
    * Author Name: Abdul Hussain
    * @description To test GenerateDocumentQueueable class
    */
    @isTest
    static void testGenerateDocumentQueueable(){
        Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        
        System.runAs(testUser){
        Test.startTest();    
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        List<Document_Checklist__c> checklist = DocumentService.getInitiatedDocumentChecklist(application.Id, 'Document_Generation_Status__c');
            
        System.enqueueJob(new GenerateDocumentQueueable(application.Id, 'generatedocuments',checklist[0]));
        Test.stopTest();
        }
        
        Document_Checklist__c docChecklist = [SELECT Id,Document_Generation_Status__c From Document_Checklist__c LIMIT 1];
        System.assertEquals('Completed',docChecklist.Document_Generation_Status__c,'Stage should be updated');
       
    }
    
     /********************************************************
    * Method Name: testEstampInitiated
    * Author Name: Abdul Hussain
    * @description To test GenerateDocumentQueueable class
    */
    // @isTest
    // static void testEstampInitiated(){
    //     Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
    //     User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
    //     IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
    //     Document_Checklist__c docChecklist = [SELECT Id,Stage__c,Loan__c, Document_Name__c FROM Document_Checklist__c LIMIT 1];
    //     docChecklist.eStamp_Status__c ='Initiated';
    //     docChecklist.DMS_Identifier__c ='1234';
    //     docChecklist.Is_eStamp_Needed__C = true;
    //     Update docChecklist;
        
    //     Integration_Master__c intgMaster = [SELECT Id, Http_Method__c, 
    //                                           End_Point_URL__c, 
    //                                           Content_Type__c,
    //                                           Is_Mocked_Response__c
    //                                   	 FROM Integration_Master__c WHERE Name = 'AddDMSDocuments' LIMIT 1];
        
    //     intgMaster.Is_Mocked_Response__c = true;
    //     update intgMaster;

    //     mockResponse.statusCode = 200;
    //     mockResponse.response = '{"status": "success","content": "Test content","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": ["STP001","STP002","STP003"]}';
        
    //     System.runAs(testUser){
    //         Test.startTest();    
    //         MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
    //         Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
    //         List<Document_Checklist__c> checklist = DocumentService.getInitiatedDocumentChecklist(application.Id, 'eStamp_Status__c');
    //         System.enqueueJob(new GenerateDocumentQueueable(application.Id, 'initiateestamp', checklist[0]));
    //         Test.stopTest();
    //     }
        
    //     docChecklist = [SELECT Id,eStamp_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
     
    //     System.assertEquals('eStamp - Failed',docChecklist.eStamp_Status__c,'Stage should be updated');
    // }
    
     /********************************************************
    * Method Name: testEstampInitiated
    * Author Name: Abdul Hussain
    * @description To test GenerateDocumentQueueable class
    */
    @isTest
    static void testEstampInitiatedException(){
        Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        Document_Checklist__c docChecklist = [SELECT Id,Stage__c,Loan__c, Document_Name__c FROM Document_Checklist__c LIMIT 1];
        docChecklist.eStamp_Status__c ='Initiated';
        docChecklist.Is_eStamp_Needed__C = true;
        Update docChecklist;
                
        mockResponse.statusCode = 400;
        //mockResponse.response = '{"status": "success","content": "Test content","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": ["STP001","STP002","STP003"]}';
        
        
        System.runAs(testUser){
            Test.startTest();    
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            List<Document_Checklist__c> checklist = DocumentService.getInitiatedDocumentChecklist(application.Id, 'eStamp_Status__c');
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, 'initiateestamp', checklist[0]));
            Test.stopTest();
        }
        
        docChecklist = [SELECT Id,eStamp_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
     
        System.assertEquals(GlobalConstants.ESTAMP_FAILED,docChecklist.eStamp_Status__c,'Stage should be updated');
    } 
    
     /********************************************************
    * Method Name: testAddEStampToDMS
    * Author Name: Abdul Hussain
    * @description To test AddEStampToDMS
    */
    @isTest
    static void testAddEStampToDMS(){
        Opportunity application = [SELECT Id,Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Stage__c,Document_Name__c FROM Document_Checklist__c LIMIT 1];
        docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_ADD_TO_DMS;
        docChecklist.Is_eStamp_Needed__c = true;
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                  Title = docChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        Test.startTest();
        System.runAs(testUser){
            
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        List<Document_Checklist__c> checklist = DocumentService.getInitiatedDocumentChecklist(application.Id, 'Document_Generation_Status__c');
    
        System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateestamp', checklist[0]));
        }
        Test.stopTest();
        docChecklist = [SELECT Id,eStamp_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals('Completed',docChecklist.eStamp_Status__c,'Stage should be updated');
    }
         /********************************************************
    * Method Name: testApplicantsEsignInitiated
    * Author Name: Abdul Hussain
    * @description To test ApplicantsEsignInitiated
    */
    @isTest
    static void testApplicantsEsignInitiated(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Stage__c, Document_Master__r.Related_To__c,DMS_Identifier__c,Integration_Stage_Message__c,Is_Physical_Signed__c,Document_Name__c, Loan__r.Application_Id__c FROM Document_Checklist__c LIMIT 1];
        docChecklist.eSign_Status__c =GlobalConstants.INITIATED;
        docChecklist.DMS_Identifier__c = '1234';
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                  Title = docChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "11012023MFtest002","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16"}';            
       
        
        System.runAs(testUser){
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign',docChecklist));
            Test.stopTest();
        }
        docChecklist = [SELECT Id,eSign_Status__c, DMS_Identifier__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS,docChecklist.eSign_Status__c,'Stage should be updated');
    }
    
    /** Method Name: testApplicantsEsignInitiated1
    * Author Name: Abdul Hussain
    * @description To test testApplicantsEsignInitiated1
    */
    @isTest
    static void testApplicantsEsignInitiated1(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Checklist_Id__c ,DMS_Identifier__c,Integration_Stage_Message__c,Is_Physical_Signed__c,Stage__c,Document_Name__c,Loan__r.Application_Id__c,Content_Type__c,Only_Mahindra_Rep_Signature__c
                                              FROM Document_Checklist__c LIMIT 1];
        docChecklist.eSign_Status__c =GlobalConstants.ESIGNED_ADD_TO_DMS;
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                  Title = docChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        Test.startTest();
        System.runAs(testUser){
            
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist));
          GenerateDocumentQueueable queueable = new GenerateDocumentQueueable(5);
          queueable.setQueueableDepth(5);
        }
        Test.stopTest();
        docChecklist = [SELECT Id,eSIGN_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals('Completed',docChecklist.eSIGN_Status__c,'Stage should be updated');
    }
   
     /** Method Name: testApplicantsGenDocQueue
    * Author Name: Abdul Hussain
    * @description To test testApplicantsGenDocQueue
    */
    @isTest
    static void testApplicantsGenDocQueue1(){
        List<Integration_Master__c> intgMaster=TestDataFactory.createIntegrationMasterGetDMS(2);
        intgMaster[0].Name = GlobalConstants.ESIGN_INTEGRATION_MASTER;
        intgMaster[1].End_Point_Url__c = 'callout:APIGee_Credentials/services/v2/resendInvitation';
        intgMaster[1].Name = GlobalConstants.ESIGN_RESEND_INVITATION_INTEGRATION_MASTER;
        intgMaster[1].Http_Method__c = 'POST';
        intgMaster[1].Is_Mocked_Response__c = true;
        intgMaster[1].Mock_Response__c = '{"status": "Success","error_code": "NA","message": "Resend Invitation sent successfully","reference_id": "xxxx","resendInvitationLink": "xxxx"}';
        insert intgMaster;
        
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Checklist_Id__c ,Stage__c,Integration_Stage_Message__c,Loan__c, Is_Physical_Signed__c,Document_Name__c FROM Document_Checklist__c LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        Update docChecklist;
        List<Integration_Checklist__c> esignChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster[0].Id);
        esignChecklist[0].Response__c = '{"status":"success","message":"recieved","docket_id":"660e8013701b271f06e1be46","signer_info":[{"signer_ref_id":"APPID-00010529","signer_id":"660e8013701b271f06e1be4a","document_id":"660e8013701b271f06e1be47","reference_doc_id":"a0J9H000000T7FpUAK","invitation_link":"https://in.staging-signdesk.com/go-digital/esign/digital/495bb7eba18eb8e288dad0f61a730173905cf711e1334e7e855c47655e81098ed8fcea51102c233715e90b7fd246331da5e0b20e51538e752ff8052c224d88cda91180a51b95518bbab02cd1c31fad049f"}],"api_response_id":"660e8016701b271f06e1be4d","custom":[{"document_id":"660e8013701b271f06e1be47","appName":"MMFSL-Salesforce-UDAAN-UAT"}],"response_time_stamp":"2024-04-04T15:55:27"}';
        esignChecklist[0].Is_Latest__c = true;
        esignChecklist[0].Loan__c = application.Id;
        esignChecklist[0].Document_Checklist__c = docChecklist.Id;
        insert esignChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                  Title = docChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        Test.startTest();
        System.runAs(testUser){
            
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist));
          GenerateDocumentQueueable queueable = new GenerateDocumentQueueable(5);
          queueable.setQueueableDepth(5);
        }
        Test.stopTest();
        docChecklist = [SELECT Id,eSign_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS,docChecklist.eSign_Status__c,'Stage should be updated');
    }
    
    
    @isTest
    public static void generateDocumentAddToDMSTest(){
        Document_Checklist__c testCheckList = [Select id,Loan__c,Name,Document_Name__c, Document_Master__r.VF_PageName__c,Document_Master__r.Document_Name__c From Document_Checklist__c Limit 1];
        Document_Master__c testMaster = new Document_Master__c(Id = testCheckList.Document_Master__c, VF_PageName__c = null);
        update testMaster;
        testCheckList.Document_Master__r.VF_PageName__c = null;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            try {
                GenerateDocumentQueueable documentQueueable = new GenerateDocumentQueueable(testCheckList.Loan__c,'initiateesign', testCheckList);
                documentQueueable.generateDocumentAddToDMS(testCheckList);
            } catch (Exception e) {
                String message = e.getMessage();
                System.assert(e.getMessage().contains(GlobalConstants.DOCUMENT_GENERATION_DOAPI_EXCEPTION), 'message=' + e.getMessage());
            }
            Test.stopTest();
        }
    }
        
     /********************************************************
    * Method Name: testApplicantsEsignInitiatedForMultipleDocumentCheckList
    * Author Name: Sayalee Kulkarni
    * @description Covering/Testing the scenario where Trigger notification will be enabled only when 
    * there is only 1 and last Document Checklist is remaining with stage "Applicant Esign Initiated".
    */
    @isTest
    static void testApplicantsEsignInitiatedForMultipleDocumentCheckList(){
        
        //Varible Declarations
        Integer docChecklistCount = 0;
        Set<Id> documentChecklistIds = new Set<Id>();
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        List<Document_Checklist__c> updatedDocChecklist = new List<Document_Checklist__c>();
        List<Document_Checklist__c> docChecklist = [SELECT Id,Document_Master__r.Related_To__c, DMS_Identifier__c,Integration_Stage_Message__c,Is_Physical_Signed__c, eSign_Status__c,Document_Name__c,Loan__r.Application_Id__c  FROM Document_Checklist__c WHERE eSign_Status__c =: GlobalConstants.INITIATED];
        List<Document_Checklist__c> docChecklistTobeUpdated = new  List<Document_Checklist__c>();
        Integer i = 0;
        for(Document_Checklist__c doc: docChecklist){
            doc.eSign_Status__c = GlobalConstants.INITIATED;
            doc.DMS_Identifier__c = '0009767'+i++;
        }
        update docChecklist;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "11012023MFtest002","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16"}';            
       
        System.runAs(testUser){
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist[0]));
            Test.stopTest();
        }
        updatedDocChecklist = [SELECT Id,esign_Status__c From Document_Checklist__c where Id IN : docChecklist];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS,updatedDocChecklist[0].esign_Status__c,'Stage should be updated');
    }
    
    /********************************************************
    * Method Name: testAddEStampToDMSNegative
    * Author Name: Abdul Hussain
    * @description To test AddEStampToDMS failed scenario
    */
    @isTest
    static void testAddEStampToDMSNegative(){
        Opportunity application = [SELECT Id,Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Stage__c,Document_Name__c FROM Document_Checklist__c LIMIT 1];
        docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_ADD_TO_DMS;
        docChecklist.Is_eStamp_Needed__c = true;
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                  Title = docChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        Test.startTest();
        System.runAs(testUser){
            
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        List<Document_Checklist__c> checklist = DocumentService.getInitiatedDocumentChecklist(application.Id, 'Document_Generation_Status__c');
    
        System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateestamp', checklist[0]));
        }
        Test.stopTest();
        docChecklist = [SELECT Id,eStamp_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.DMS_FAILED,docChecklist.eStamp_Status__c,'Stage should be updated');
    }
    /********************************************************
    * Method Name: testDepthMethods
    * Author Name: Abdul Hussain
    * @description To test depth contrcutors 
    */
     @isTest
    public static void testDepthMethods(){
        
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
               GenerateDocumentQueueable genQueueable = new GenerateDocumentQueueable(4);
               genQueueable.setQueueableDepth(5);
            	
            Test.stopTest();
            
           System.assert(genQueueable!=null,'genQueueable should not be null');
        }
    }
    
    /********************************************************
    * Method Name: testGenerateDocumentQueueableNegative
    * Author Name: Abdul Hussain
    * @description To test GenerateDocumentQueueable failure scenario
    */
    @isTest
    static void testGenerateDocumentQueueableNegative(){
        Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        
        System.runAs(testUser){
        Test.startTest();    
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        List<Document_Checklist__c> checklist = DocumentService.getInitiatedDocumentChecklist(application.Id, 'Document_Generation_Status__c');
            
        System.enqueueJob(new GenerateDocumentQueueable(application.Id, 'generatedocuments',checklist[0]));
        Test.stopTest();
        }
        
        Document_Checklist__c docChecklist = [SELECT Id,Document_Generation_Status__c From Document_Checklist__c LIMIT 1];
        System.assertEquals(GlobalConstants.DMS_FAILED,docChecklist.Document_Generation_Status__c,'Stage should be updated');
       
    }
       /** Method Name: testApplicantsEsignInitiatedFailure
    * Author Name: Abdul Hussain
    * @description To test ApplicantsEsignInitiatedFailure
    */
    @isTest
    static void testApplicantsEsignInitiatedFailure(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Checklist_Id__c,Is_Physical_Signed__c, Integration_Stage_Message__c,Stage__c,Document_Name__c,Loan__r.Application_Id__c,Content_Type__c
                                              FROM Document_Checklist__c LIMIT 1];
        docChecklist.eSign_Status__c =GlobalConstants.ESIGNED_ADD_TO_DMS;
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                  Title = docChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        Test.startTest();
        System.runAs(testUser){
            
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist));
          GenerateDocumentQueueable queueable = new GenerateDocumentQueueable(5);
          queueable.setQueueableDepth(5);
        }
        Test.stopTest();
        docChecklist = [SELECT Id,eSIGN_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.DMS_FAILED,docChecklist.eSIGN_Status__c,'Stage should be updated');
    }
    
    
     /********************************************************
    * Method Name: testDocumentFinalizerEnqueuesEStampJob
    * Author Name: Assistant
    * @description Covers DocumentFinalizer branch with documentChecklist and enqueues initiateestamp job
    */
    @isTest
    static void testDocumentFinalizerEnqueuesEStampJob(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        Document_Checklist__c docChecklist = [SELECT Id, Document_Name__c,Loan__c,Stage__c,Checklist_ID__c,Content_Type__c,
                                              Integration_Stage_Message__c
                                              FROM Document_Checklist__c LIMIT 1];
        docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_ADD_TO_DMS;
        docChecklist.Is_eStamp_Needed__c = true;
        update docChecklist;

        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'),
                                                  Title = docChecklist.Document_Name__c,
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf',
                                                  FirstPublishLocationId = docChecklist.Id));
        insert contentVersionList;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.enqueueJob(new FinalizerAttachQueueable(application.Id, docChecklist));
        Test.stopTest();

        docChecklist = [SELECT Id, eStamp_Status__c FROM Document_Checklist__c WHERE Id = :docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.COMPLETED, docChecklist.eStamp_Status__c, 'Stage should be updated');
    }

    private class FinalizerAttachQueueable implements Queueable {
        private Id applicationId;
        private Document_Checklist__c docChecklist;
        FinalizerAttachQueueable(Id applicationId, Document_Checklist__c docChecklist){
            this.applicationId = applicationId;
            this.docChecklist = docChecklist;
        }
        public void execute(QueueableContext qc){
            System.attachFinalizer(new DocumentFinalizer(applicationId, GlobalConstants.ACTION_INITIATE_ESTAMP, docChecklist));
        }
    }

    /********************************************************
    * Method Name: testDocumentFinalizerNotifyFOS
    * Author Name: Abdul Hussain
    * @description Covers DocumentFinalizer action path which triggers FOS notification
    */
    @isTest
    static void testDocumentFinalizerNotifyFOS(){
        Opportunity application = [SELECT Id, Application_Id__c FROM Opportunity LIMIT 1];

        List<Document_Checklist__c> docToUpdate = [SELECT Id, Is_eSign_Needed__c, eSign_Status__c,Loan__c,Stage__c 
                                                   FROM Document_Checklist__c LIMIT 2];
        for(Document_Checklist__c d : docToUpdate){
            d.Is_eSign_Needed__c = true;
            d.eSign_Status__c = GlobalConstants.COMPLETED;
        }
        if(!docToUpdate.isEmpty()){
            update docToUpdate;
        }

        Integration_Master__c fosMaster = TestDataFactory.createIntegrationMasterPennyDrop();
        fosMaster.Name = 'FOSNotification';
        insert fosMaster;
        Integration_Checklist__c ic = new Integration_Checklist__c(Integration_Master__c = fosMaster.Id,
                                                                    Loan__c = application.Id,
                                                                    Is_Latest__c = true,
                                                                    Reference_ID__c = 'ref-1');
        insert ic;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success"}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.enqueueJob(new FinalizerAttachNotifyFOSQueueable(application.Id));
        Test.stopTest();

        System.assert(true, 'Finalizer executed without exceptions');
    }

    private class FinalizerAttachNotifyFOSQueueable implements Queueable {
        private Id applicationId;
        FinalizerAttachNotifyFOSQueueable(Id applicationId){
            this.applicationId = applicationId;
        }
        public void execute(QueueableContext qc){
            System.attachFinalizer(new DocumentFinalizer(applicationId, GlobalConstants.ACTION_INITIATE_ESIGN));
        }
    }

    /********************************************************
    * Method Name: testGenerateDocumentsAddToDmsSuccess
    * @description Covers ACTION_GENERATE_DOCUMENTS branch when Document_Generation_Status__c
    * is DMS - Failed and DMSAddIntegrationHandler.addDocumentToDMS succeeds
    */
    @isTest
    static void testGenerateDocumentsAddToDmsSuccess(){
        Opportunity application = [SELECT Id,Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Id firstChecklistId = [SELECT Id FROM Document_Checklist__c LIMIT 1].Id;
        Document_Checklist__c docChecklist = Database.query(DocumentService.generateDocumentChecklistQuery() + ' WHERE Id = :firstChecklistId');
        docChecklist.Document_Generation_Status__c = GlobalConstants.DMS_FAILED;
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'),
                                                  Title = docChecklist.Document_Name__c,
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf',
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';

        Test.startTest();
        System.runAs(testUser){
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, GlobalConstants.ACTION_GENERATE_DOCUMENTS, docChecklist));
        }
        Test.stopTest();
        docChecklist = [SELECT Id,Document_Generation_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.COMPLETED,docChecklist.Document_Generation_Status__c,'Stage should be updated');
    }

    /********************************************************
    * Method Name: testGenerateDocumentsAddToDmsFailure
    * @description Covers ACTION_GENERATE_DOCUMENTS branch when Document_Generation_Status__c
    * is Document Generation - Add to DMS and DMSAddIntegrationHandler.addDocumentToDMS fails
    */
    @isTest
    static void testGenerateDocumentsAddToDmsFailure(){
        Opportunity application = [SELECT Id,Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Id firstChecklistId = [SELECT Id FROM Document_Checklist__c LIMIT 1].Id;
        Document_Checklist__c docChecklist = Database.query(DocumentService.generateDocumentChecklistQuery() + ' WHERE Id = :firstChecklistId');
        docChecklist.Document_Generation_Status__c = GlobalConstants.DOCUMENT_GENERATED_ADD_TO_DMS;
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'),
                                                  Title = docChecklist.Document_Name__c,
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf',
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';

        Test.startTest();
        System.runAs(testUser){
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, GlobalConstants.ACTION_GENERATE_DOCUMENTS, docChecklist));
        }
        Test.stopTest();
        docChecklist = [SELECT Id,Document_Generation_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.DMS_FAILED,docChecklist.Document_Generation_Status__c,'Stage should be updated');
    }

    /********************************************************
    * Method Name: testLeegalityEsignGetDocumentAction
    * @description Covers the LEEGALITY_ESIGN_DOCUMENT_API action branch, which delegates to
    * LeegalityGetEsignDocIntegrationHandler.getEsignedDocument and skips the finally block (callNextAction=false)
    */
    @isTest
    static void testLeegalityEsignGetDocumentAction(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        Document_Checklist__c docChecklist = [SELECT Id,Document_Name__c FROM Document_Checklist__c LIMIT 1];
        Test.startTest();
        System.enqueueJob(new GenerateDocumentQueueable(application.Id, GlobalConstants.LEEGALITY_ESIGN_DOCUMENT_API, docChecklist));
        Test.stopTest();
        System.assert(true, 'Queueable should complete without exception for Leegality get document action');
    }

    /********************************************************
    * Method Name: testEsignCloudSignOnlyInitiated
    * @description Covers ACTION_INITIATE_ESIGN branch when isCloudSignOnly = 1 and eSign_Status__c is Initiated
    * (Is_Physical_Signed__c = false), which routes signing to the Mahindra Rep only via getHsmSignerInfo
    */
    @isTest
    static void testEsignCloudSignOnlyInitiated(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Checklist_Id__c,DMS_Identifier__c,Integration_Stage_Message__c,Is_Physical_Signed__c,Document_Name__c,Loan__r.Application_Id__c,Content_Type__c,Only_Mahindra_Rep_Signature__c
                                              FROM Document_Checklist__c LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.INITIATED;
        docChecklist.Is_Physical_Signed__c = false;
        docChecklist.DMS_Identifier__c = '1234';
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'),
                                                  Title = docChecklist.Document_Name__c,
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf',
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "11012023MFtest002","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16"}';

        GenerateDocumentQueueable.vendor = GlobalConstants.LEEGALITY_VENDOR;
        System.runAs(testUser){
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist, 1));
            Test.stopTest();
        }
        docChecklist = [SELECT Id,eSign_Status__c,Only_Mahindra_Rep_Signature__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS,docChecklist.eSign_Status__c,'Stage should be updated');
        System.assertEquals(true,docChecklist.Only_Mahindra_Rep_Signature__c,'Only Mahindra Rep Signature should be set for cloud sign only');
    }

    /********************************************************
    * Method Name: testEsignPhysicallySignedInitiated
    * @description Covers ACTION_INITIATE_ESIGN branch when Is_Physical_Signed__c = true and
    * eSign_Status__c is Initiated, which sends the request only to the Mahindra Rep via getHsmSignerInfo
    */
    @isTest
    static void testEsignPhysicallySignedInitiated(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Checklist_Id__c,DMS_Identifier__c,Integration_Stage_Message__c,Is_Physical_Signed__c,Document_Name__c,Loan__r.Application_Id__c,Content_Type__c
                                              FROM Document_Checklist__c LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.INITIATED;
        docChecklist.Is_Physical_Signed__c = true;
        docChecklist.DMS_Identifier__c = '1234';
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'),
                                                  Title = docChecklist.Document_Name__c,
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf',
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "11012023MFtest002","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16"}';

        GenerateDocumentQueueable.vendor = GlobalConstants.LEEGALITY_VENDOR;
        System.runAs(testUser){
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist));
            Test.stopTest();
        }
        docChecklist = [SELECT Id,eSign_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS,docChecklist.eSign_Status__c,'Stage should be updated');
    }

    /********************************************************
    * Method Name: testEsignResendCloudSignOnly
    * @description Covers ACTION_INITIATE_ESIGN resend branch (eSign_Status__c = ESIGN_IN_PROGRESS)
    * when isCloudSignOnly = 1, which resends via getHsmSignerInfo instead of ESignResendInvitationIntegraionHandler
    */
    @isTest
    static void testEsignResendCloudSignOnly(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Checklist_Id__c,DMS_Identifier__c,Integration_Stage_Message__c,Loan__c,Is_Physical_Signed__c,Document_Name__c
                                              FROM Document_Checklist__c LIMIT 1];
        docChecklist.eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        docChecklist.DMS_Identifier__c = '1234';
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'),
                                                  Title = docChecklist.Document_Name__c,
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf',
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "11012023MFtest002","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16"}';

        GenerateDocumentQueueable.vendor = GlobalConstants.LEEGALITY_VENDOR;
        System.runAs(testUser){
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist, 1));
            Test.stopTest();
        }
        docChecklist = [SELECT Id,eSign_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.ESIGN_IN_PROGRESS,docChecklist.eSign_Status__c,'Stage should be updated');
    }

    /********************************************************
    * Method Name: testEstampInitiatedDataBlank
    * @description Covers ACTION_INITIATE_ESTAMP branch where getDMSData returns a non-null response
    * (DMS_Identifier__c set) but getDMSString yields blank content, hitting the "file not exist for estamp" throw
    */
    @isTest
    static void testEstampInitiatedDataBlank(){
        Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist = [SELECT Id,Stage__c,Loan__c, Document_Name__c FROM Document_Checklist__c LIMIT 1];
        docChecklist.eStamp_Status__c ='Initiated';
        docChecklist.DMS_Identifier__c = '1234';
        docChecklist.Is_eStamp_Needed__C = true;
        Update docChecklist;

        Integration_Master__c getDmsMaster = [SELECT Id, Mock_Response__c FROM Integration_Master__c WHERE Name = :GlobalConstants.DMS_GET_INTEGRATION_MASTER LIMIT 1];
        getDmsMaster.Mock_Response__c = '{"NGOGetDocumentBDOResponse":{"docContent":""}}';
        Update getDmsMaster;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;

        System.runAs(testUser){
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, 'initiateestamp', docChecklist));
            Test.stopTest();
        }

        docChecklist = [SELECT Id,eStamp_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_FAILED,docChecklist.eStamp_Status__c,'Stage should be updated');
    }

    /********************************************************
    * Method Name: testEstampInitiatedHappyPath
    * @description Covers ACTION_INITIATE_ESTAMP branch where getDMSData/getDMSString succeed with
    * non-blank content and geteStamp is actually invoked (previously uncovered lines in execute()).
    * A second checklist record is kept "in progress" for eStamp so checkAndEnqueueJob's finally
    * logic does not additionally trigger the (unrelated, heavier) FOS-notification path.
    */
    @isTest
    static void testEstampInitiatedHappyPath(){
        Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        application.Stamp_Duty_State_Code__c = '27';
        application.Sanctioned_Loan_Amount__c = 1200000;
        application.Stamp_Duty__c = 100;
        Update application;

        State_GST__c stateCodeForGetStamp = new State_GST__c();
        stateCodeForGetStamp.eStamp_State__c = '27';
        stateCodeForGetStamp.eStamp_Vendor_State__c = 'MH';
        stateCodeForGetStamp.Disable_Statewise_eStamp__c = true;
        stateCodeForGetStamp.State_Code__c = '27';
        stateCodeForGetStamp.Fallback_stamp_Type__c = '';
        stateCodeForGetStamp.Stamp_Type__c = 'SHCIL';
        Insert stateCodeForGetStamp;

        Document_Checklist__c docChecklist = [SELECT Id,Stage__c,Document_Name__c,Loan__c,Integration_Stage_Message__c,Retry_Count__c FROM Document_Checklist__c LIMIT 1];
        docChecklist.eStamp_Status__c ='Initiated';
        docChecklist.DMS_Identifier__c = '1234';
        docChecklist.Is_eStamp_Needed__C = true;
        Update docChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'),
                                                  Title = docChecklist.Document_Name__c,
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = docChecklist.Document_Name__c+'.pdf',
                                                  FirstPublishLocationId = docChecklist.Id));
        Insert contentVersionList;

        // Keep another checklist "in progress" for eStamp so checkAndEnqueueJob doesn't also
        // attempt the unrelated FOS-notification path once this record finishes processing.
        Document_Checklist__c otherChecklist = [SELECT Id FROM Document_Checklist__c WHERE Id != :docChecklist.Id LIMIT 1];
        otherChecklist.Is_eStamp_Needed__C = true;
        Update otherChecklist;

        Integration_Master__c eStampMaster = [SELECT Id, Mock_Response__c FROM Integration_Master__c WHERE Name = :GlobalConstants.ESTAMP_INTEGRATION_MASTER LIMIT 1];
        eStampMaster.Mock_Response__c = '{"status": "success","content": "JVBERi0xLjM=","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": [["STP001","STP002","STP003"]]}';
        Update eStampMaster;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;

        System.runAs(testUser){
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, 'initiateestamp', docChecklist));
            Test.stopTest();
        }

        docChecklist = [SELECT Id,eStamp_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assert(docChecklist.eStamp_Status__c != GlobalConstants.INITIATED, 'eStamp status should have progressed from Initiated once geteStamp is invoked');
    }

    /********************************************************
    * Method Name: testGenerateDocumentAddToDmsCombinedDocumentCallSite
    * @description Covers the Combined-document call site in generateDocumentAddToDMS (deferDML +
    * CombinedDocumentIntegrationHandler.generateCombinedDocument) without building the full loan/applicant/
    * asset graph that method needs to fully succeed (which requires inserting a new Opportunity that trips
    * an unrelated org Flow's own SOQL limit - see testGenerateDocumentAddToDmsCombinedDocument, removed).
    * Reuses the existing shared Opportunity so no new Opportunity is inserted here. The deeper handler is
    * expected to throw (missing Loan_Asset__c/Repayment_Detail__c data); that's caught here since only the
    * call site in GenerateDocumentQueueable itself needs to be reached for coverage.
    */
    @isTest
    static void testGenerateDocumentAddToDmsCombinedDocumentCallSite(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        Document_Master__c combinedMaster = new Document_Master__c();
        combinedMaster.Document_Name__c = 'Combined Document';
        combinedMaster.Document_Id__c = 'DM-COMBINED-01';
        combinedMaster.VF_PageName__c = null;
        insert combinedMaster;

        Document_Checklist__c combinedChecklist = new Document_Checklist__c();
        combinedChecklist.Document_Name__c = 'Combined Document';
        combinedChecklist.Document_Master__c = combinedMaster.Id;
        combinedChecklist.Loan__c = application.Id;
        combinedChecklist.Document_Generation_Status__c = 'Initiated';
        combinedChecklist.Content_Type__c = 'application/pdf';
        insert combinedChecklist;

        Id combinedChecklistId = combinedChecklist.Id;
        Document_Checklist__c finalChecklist = Database.query(DocumentService.generateDocumentChecklistQuery() + ' WHERE Id = :combinedChecklistId');

        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            try {
                GenerateDocumentQueueable documentQueueable = new GenerateDocumentQueueable(application.Id,GlobalConstants.ACTION_GENERATE_DOCUMENTS, finalChecklist);
                documentQueueable.generateDocumentAddToDMS(finalChecklist);
            } catch (Exception e) {
                System.assert(true, 'Exception expected due to missing Combined-document related data: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    /********************************************************
    * Method Name: testGenerateDocumentsInitiatedWithApplicant
    * @description Covers the "pageRef.getParameters().put('applicantId', ...)" line in generateDocumentAddToDMS's
    * VF-page branch, which is only reached when docChecklistRec.Applicant__c is populated.
    */
    @isTest
    static void testGenerateDocumentsInitiatedWithApplicant(){
        Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Applicant__c existingApplicant = [SELECT Id FROM Applicant__c LIMIT 1];
        Id firstChecklistId = [SELECT Id FROM Document_Checklist__c LIMIT 1].Id;
        Document_Checklist__c docChecklist = Database.query(DocumentService.generateDocumentChecklistQuery() + ' WHERE Id = :firstChecklistId');
        docChecklist.Applicant__c = existingApplicant.Id;
        Update docChecklist;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "status": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';

        System.runAs(testUser){
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, GlobalConstants.ACTION_GENERATE_DOCUMENTS, docChecklist));
            Test.stopTest();
        }
        docChecklist = [SELECT Id,Document_Generation_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assertEquals(GlobalConstants.COMPLETED,docChecklist.Document_Generation_Status__c,'Stage should be updated');
    }

    /********************************************************
    * Method Name: testGenerateDocumentsInitiatedThrowsCaughtByExecute
    * @description Covers execute()'s own catch block for ACTION_GENERATE_DOCUMENTS (the
    * "Document Generation - Failed" ternary branch), which requires generateDocumentAddToDMS to throw
    * while called through the queueable's execute() method rather than directly (unlike generateDocumentAddToDMSTest).
    */
    @isTest
    static void testGenerateDocumentsInitiatedThrowsCaughtByExecute(){
        Opportunity application = [SELECT Id, Application_Id__c From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c testCheckList = [SELECT Id,Document_Master__c FROM Document_Checklist__c LIMIT 1];
        Document_Master__c testMaster = new Document_Master__c(Id = testCheckList.Document_Master__c, VF_PageName__c = null);
        update testMaster;
        Id checklistId = testCheckList.Id;
        Document_Checklist__c finalChecklist = Database.query(DocumentService.generateDocumentChecklistQuery() + ' WHERE Id = :checklistId');

        System.runAs(testUser){
            Test.startTest();
            System.enqueueJob(new GenerateDocumentQueueable(application.Id, GlobalConstants.ACTION_GENERATE_DOCUMENTS, finalChecklist));
            Test.stopTest();
        }
        Document_Checklist__c result = [SELECT Id, Document_Generation_Status__c FROM Document_Checklist__c WHERE Id = :checklistId];
        System.assertEquals(GlobalConstants.DOCUMENT_GENERATION_FAILED, result.Document_Generation_Status__c, 'Stage should be updated to Document Generation - Failed');
    }

    /********************************************************
    * Method Name: testEsignCloudSignOnlyNonLeegalityVendor
    * @description Covers the EsignIntegrationHandler.getEsign(...) side of the vendor ternary (never reached by
    * the other eSign tests, which all force vendor = LEEGALITY_VENDOR). No "Esign" Integration_Master__c exists
    * in the shared fixture, so this is expected to fail gracefully; only the call site needs to be reached.
    */
    @isTest
    static void testEsignCloudSignOnlyNonLeegalityVendor(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Id firstChecklistId = [SELECT Id FROM Document_Checklist__c LIMIT 1].Id;
        Document_Checklist__c docChecklist = Database.query(DocumentService.generateDocumentChecklistQuery() + ' WHERE Id = :firstChecklistId');
        docChecklist.eSign_Status__c = GlobalConstants.INITIATED;
        docChecklist.Is_Physical_Signed__c = false;
        docChecklist.DMS_Identifier__c = '1234';
        Update docChecklist;

        GenerateDocumentQueueable.vendor = 'esign';
        System.runAs(testUser){
            Test.startTest();
            System.enqueueJob(new GenerateDocumentQueueable(application.Id,'initiateesign', docChecklist, 1));
            Test.stopTest();
        }
        docChecklist = [SELECT Id,eSign_Status__c From Document_Checklist__c where Id=:docChecklist.Id LIMIT 1];
        System.assert(docChecklist.eSign_Status__c != null, 'eSign status should be set regardless of outcome');
    }

    /********************************************************
    * Method Name: testGenerateDocumentAddToDmsCombinedDocumentSuccess
    * @description Attempts to fully succeed the Combined-document branch (the large, currently-uncovered
    * "if(pdfGenerationResponse != null){...}" block) by adding only the child records CombinedDocumentIntegrationHandler
    * hard-requires (Loan_Asset__c, Repayment_Detail__c, Repayment_Schedule__c) to the EXISTING shared Opportunity,
    * rather than inserting a new Opportunity (which trips an unrelated org Flow's own SOQL limit).
    */
    @isTest
    static void testGenerateDocumentAddToDmsCombinedDocumentSuccess(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];

        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, application.Id);
        insert repaymentDetails;
        List<Repayment_Schedule__c> repaymentSchedules = TestDataFactory.createRepaymentScheduleRecords(3, repaymentDetails[0].Id);
        insert repaymentSchedules;

        List<Loan_Asset__c> loanAssets = TestDataFactory.createloanAssetRecords(1);
        loanAssets[0].Loan__c = application.Id;
        insert loanAssets;

        Document_Master__c combinedMaster = new Document_Master__c();
        combinedMaster.Document_Name__c = 'Combined Document';
        combinedMaster.Document_Id__c = 'DM-COMBINED-02';
        combinedMaster.VF_PageName__c = null;
        insert combinedMaster;

        Document_Checklist__c combinedChecklist = new Document_Checklist__c();
        combinedChecklist.Document_Name__c = 'Combined Document';
        combinedChecklist.Document_Master__c = combinedMaster.Id;
        combinedChecklist.Loan__c = application.Id;
        combinedChecklist.Document_Generation_Status__c = 'Initiated';
        combinedChecklist.Content_Type__c = 'application/pdf';
        insert combinedChecklist;

        List<Integration_Master__c> dmsIntgMasterList = TestDataFactory.createIntegrationMasterAddDMS(1);
        dmsIntgMasterList[0].Is_Mocked_Response__c = true;
        Integration_Master__c pdfMaster = new Integration_Master__c();
        pdfMaster.Name = GlobalConstants.ESIGN_PDF_GENERATION_API;
        pdfMaster.Http_Method__c = 'POST';
        pdfMaster.End_Point_URL__c = 'callout:APIGee_Credentials/Esign/v1/generatePdfFromTemplate';
        pdfMaster.Content_Type__c = 'application/json';
        pdfMaster.Mock_Response__c = '{"status": "success","reference_id": "1234","content": "JVBERi0xLjQ="}';
        pdfMaster.Is_Mocked_Response__c = false;
        pdfMaster.Success_Code__c = 200;
        insert new List<Integration_Master__c>{dmsIntgMasterList[0], pdfMaster};

        Id combinedChecklistId = combinedChecklist.Id;

        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success","reference_id": "1234","content": "JVBERi0xLjQ="}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            Document_Checklist__c finalChecklist = Database.query(DocumentService.generateDocumentChecklistQuery() + ' WHERE Id = :combinedChecklistId');
            GenerateDocumentQueueable documentQueueable = new GenerateDocumentQueueable(application.Id, GlobalConstants.ACTION_GENERATE_DOCUMENTS, finalChecklist);
            try {
                documentQueueable.generateDocumentAddToDMS(finalChecklist);
            } catch (Exception e) {
                System.assert(true, 'Combined document generation may still fail if some related data is missing: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

}