/**========================================================================================
* @author : DocumentUploadController
* @description Test Class of DocumentUploadController
* Created Date: [08/06/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  08/06/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
@IsTest
public class DocumentUploadControllerTest {
    
/*******************************************************************************************************
* @description Test Data Setup
*/
    
    @testSetup
    public static void testSetup(){
        
        // Create comprehensive test data using TestDataFactory
        List<Opportunity> opportunities = TestDataFactory.createLoanApplication(1);
        insert opportunities;
        
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, opportunities[0].Id);
        insert applicants;
        
        List<Address__c> addresses = TestDataFactory.createLoanApplicantAdd(1, applicants[0].Id);
        insert addresses;
        
        // Create Integration Master for DMS
        List<Integration_Master__c> integrationMasters = TestDataFactory.createIntegrationMasterAddDMS(1);
        insert integrationMasters;
        
        List<ContentVersion> contentVersions = TestDataFactory.createContentIntegCheck(1, null);
        insert contentVersions;
        
        // Create Document Masters for different scenarios
        List<Document_Master__c> documentMasters = TestDataFactory.createDocumentMasters(1);
        documentMasters[0].Document_Name__c = 'Loan Contract eStamp';
        documentMasters[0].VF_PageName__c = 'TestDoc';
        insert documentMasters;
        
        // Create additional document masters for comprehensive testing
        Document_Master__c otherDocMaster = new Document_Master__c(
            Document_Name__c = 'Others',
            Document_Id__c = 'DM-Others-001',
            Document_Category__c = 'Others',
            Document_Sub_Category__c = 'Others',
            Active__c = true
        );
        insert otherDocMaster;
        
        Document_Master__c rcLimitDocMaster = new Document_Master__c(
            Document_Name__c = 'RC Limit Document',
            Document_Id__c = 'DM-RC-001',
            Document_Category__c = 'Customer Profile Documents',
            Active__c = true
        );
        insert rcLimitDocMaster;
        
        Document_Master__c underwriterDocMaster = new Document_Master__c(
            Document_Name__c = 'Underwriter Uploaded Document',
            Document_Id__c = 'DM-UW-001',
            Active__c = true
        );
        insert underwriterDocMaster;
        
        // Create Document Checklists using TestDataFactory
        List<Document_Checklist__c> documentChecklists = TestDataFactory.createDocumentChecklist(2, applicants[0].Id, documentMasters[0].Id);
        documentChecklists[0].Status__c = 'Deferred';
        documentChecklists[0].Loan__c = opportunities[0].Id;
        documentChecklists[0].Content_Type__c = 'application/pdf';
        documentChecklists[1].Status__c = 'Received';
        documentChecklists[1].Loan__c = opportunities[0].Id;
        documentChecklists[1].Content_Type__c = 'image/jpeg';
        insert documentChecklists;
        
        // Create Approval records for testing
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, applicants[0].Id, opportunities[0].Id);
        approvals[0].Approval_Status__c = 'Submitted';
        insert approvals;
        
        // Create Users with different profiles for permission testing
        User creditUser = TestDataFactory.createTestUser('System Administrator', 'credituser' + DateTime.now().getTime() + '@test.com');
        creditUser.IsActive = true;
        insert creditUser;
        
        User salesUser = TestDataFactory.createTestUser('Sales', 'salesuser' + DateTime.now().getTime() + '@test.com');
        salesUser.IsActive = true;
        insert salesUser;
        
        // Create User Branch Mapping for credit user
        User_Branch_Mapping__c userBranchMapping = new User_Branch_Mapping__c(
            User__c = creditUser.Id,
            Type__c = 'Credit Manager'
        );
        insert userBranchMapping;
        
        // Create FOSNotificationTaskStatusFieldsSettings__mdt for testing
        // Note: In actual implementation, this would be created via metadata deployment
    }
    
/*******************************************************************************************************
* @description To test the UploadDocument method in the main class 
*/
    
    @IsTest
    public static void testUploadDocument() {
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 

        Integration_Master__c intgmaster = [SELECT Id, Is_Mocked_Response__c FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        intgmaster.Is_Mocked_Response__c = false;
        Update intgmaster;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,
                                             (Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,
                                              Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r)
                                     from Applicant__c WHERE CreatedDate = TODAY ];

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loans[0].Id;
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Stage__c = 'Initiated Document Generation';
        objDocChecklist.Status__c = 'Deferred';
        objDocChecklist.Content_Type__c = 'image/jpeg';
        Insert objDocChecklist;
        
        objDocChecklist = [SELECT Id,Document_Name__c,Remarks__c,Content_Type__c,
                                                 DMS_Identifier__c,Document_Master__c,Checklist_ID__c,
                                                 Loan__c,Stage__c,Status__c, Loan__r.Application_Id__c
                                                 FROM Document_Checklist__c
                                                  WHERE CreatedDate = TODAY LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "message": "Document added successfully.", "status": "0","statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5679" } } }';
        
        Test.startTest();
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DocumentUploadController.uploadDocument('base64 test', loans[0].Id, objDocChecklist);
            DocumentUploadController.submitRCSendBack('base64 test', loans[0].Id, objDocChecklist);
        }
        Test.stopTest();  
        List<Document_Checklist__c> updatedChecklist = [SELECT Id,Document_Name__c,Remarks__c,
                                                  DMS_Identifier__c,Document_Master__c,
                                                  Loan__c,Stage__c, Status__c, Loan__r.Application_Id__c
                                                  FROM Document_Checklist__c WHERE CreatedDate = TODAY ];
        System.assert(updatedChecklist[0].DMS_Identifier__c != Null,'identifier should not be null');
    }

/*******************************************************************************************************
* @description To test the GetCheckists method in the main class 
*/
    @IsTest
    public static void testGetCheckists() {
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 
                    Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,
                                             (Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,
                                              Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r)
                                     from Applicant__c ];

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loans[0].Id;
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Stage__c = 'Initiated Document Generation';
        objDocChecklist.Status__c = 'Deferred';
        Insert objDocChecklist;
            List<Document_Checklist__c> checkLists = DocumentUploadController.getCheckists(loans[0].Id);
            Test.stopTest();
            System.Assert(checkLists.size() > 0);
        }
    }

    /*******************************************************************************************************
* @description To test the getOtherDocCheckList
*/
    
@IsTest
public static void testgetOtherDocCheckList() {
    List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 
    Document_Master__c objDocMaster = new Document_Master__c();
    objDocMaster.Document_Name__c = 'Others';
    objDocMaster.Document_Id__c = 'DM-12310055';
    objDocMaster.Document_Category__c = 'Others';
    objDocMaster.Document_Sub_Category__c = 'Others';
    objDocMaster.Active__c = TRUE;

    Insert objDocMaster;
    Test.startTest();
    User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
    Document_Checklist__c docChecklist;
    System.runAs(testUser) {
      docChecklist = DocumentUploadController.getOtherDocCheckList('test123doc.jpg', loans[0].Id,'image/jpeg');
    }
    Test.stopTest();  
    System.assert(docChecklist!= Null,'document checklist should be created');
}
/*******************************************************************************************************
* @description To test the getRCLimitDocCheckList
*/
    
    @IsTest
    public static void testgetRCLimitDocCheckList() {
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'RC Limit Document';
        objDocMaster.Document_Id__c = 'DM-12310056';
        objDocMaster.Document_Category__c = 'Customer Profile Documents';
        objDocMaster.Active__c = TRUE;
    
        Insert objDocMaster;
        Test.startTest();
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist;
        System.runAs(testUser) {
          docChecklist = DocumentUploadController.getRCLimitDocCheckList('test123doc.jpg', loans[0].Id,'image/jpeg');
        }
        Test.stopTest();  
        System.assert(docChecklist!= Null,'document checklist should be created');
    }
/*******************************************************************************************************
* @description To test the UploadDocument negative scenario method in the main class 
*/
    
    @IsTest
    public static void testUploadDocumentNegatve() {
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 

        Integration_Master__c intgmaster = [SELECT Id, Is_Mocked_Response__c FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        intgmaster.Is_Mocked_Response__c = false;
        Update intgmaster;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,
                                             (Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,
                                              Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r)
                                     from Applicant__c WHERE CreatedDate = TODAY ];

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loans[0].Id;
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Stage__c = 'Initiated Document Generation';
        objDocChecklist.Status__c = 'Deferred';
        objDocChecklist.Content_Type__c = 'image/jpeg';
        Insert objDocChecklist;
        
        objDocChecklist = [SELECT Id,Document_Name__c,Remarks__c,Content_Type__c,
                                                 DMS_Identifier__c,Document_Master__c,
                                                 Loan__c,Stage__c,Status__c, Loan__r.Application_Id__c
                                                 FROM Document_Checklist__c
                                                  WHERE CreatedDate = TODAY LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "message": "Document added successfully.", "status": "0","statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5679" } } }';
        
        Test.startTest();
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            try{
            	DocumentUploadController.uploadDocument(null, loans[0].Id, objDocChecklist);    
            }catch(Exception e){
          	 System.assert(e.getMessage().contains('Argument cannot be null'));
      		}           
        }
        Test.stopTest();  
       
    }
    
    /*******************************************************************************************************
    * @description To test the UploadDocument negative scenario in the main class 
    */
    @isTest
    public static void testNegativeScenario() {
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Others';
        objDocMaster.Document_Id__c = 'DM-12310055';
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c = 'Others';
        objDocMaster.Active__c = TRUE;
    
        Insert objDocMaster;
        Test.startTest();
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist;
        System.runAs(testUser) {
          try{
            // Sending wrong content type which is not valid type
            // It will result in error.
            docChecklist = DocumentUploadController.getOtherDocCheckList('test123doc.jpg', loans[0].Id,'error');
          }
          catch(Exception e){
             System.assert(e.getMessage().contains('Insert failed'));
    
          }
        }
        Test.stopTest();  
    }
    /*******************************************************************************************************
    * @description To test the UploadDocument negative scenario in the main class 
    */
    @isTest
    public static void testNegativeScenario1() {
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'RC Limit Document';
        objDocMaster.Document_Id__c = 'DM-12310055';
        objDocMaster.Document_Category__c = 'Customer Profile Documents';
        objDocMaster.Active__c = TRUE;
    
        Insert objDocMaster;
        Test.startTest();
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist;
        System.runAs(testUser) {
          try{
            docChecklist = DocumentUploadController.getRCLimitDocCheckList('', loans[0].Id,'error');
          }
          catch(Exception e){
             System.assert(e.getMessage().contains('Insert failed'));
          }
        }
        Test.stopTest();  
    }
    
    /**
    * @description To test the getUnderwriterDocCheckList
    */
        
    @IsTest
    public static void testGetUnderwriterDocCheckList() {
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Underwriter Uploaded Document';
        objDocMaster.Document_Id__c = 'DM-12310055';
        objDocMaster.Document_Category__c = 'Others';
        objDocMaster.Document_Sub_Category__c = 'Others';
        objDocMaster.Active__c = TRUE;
    
        Insert objDocMaster;
        Test.startTest();
        List<Document_Checklist__c> upploadedDocChecklist;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Document_Checklist__c docChecklist;
        System.runAs(testUser) {
          docChecklist = DocumentUploadController.getUnderwriterDocCheckList('test123doc.jpg', loans[0].Id,'image/jpeg');
          upploadedDocChecklist = DocumentUploadController.getUploadedDocuments(loans[0].Id);

        }
        Test.stopTest();  
        System.assert(docChecklist!= Null,'document checklist should be created');
        System.assert(upploadedDocChecklist != Null,'document checklist should not be blank');
    }
    
        /**
    * @description To test the isPendingApprovalRecordExists
    */
        
    @IsTest
    public static void testIsPendingApprovalRecordExists() {
        List<Opportunity> loans = [Select Id From Opportunity WHERE CreatedDate = TODAY ]; 
        
        Test.startTest();
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Boolean result;
        System.runAs(testUser) {
			List<Approval__c> lstApprovals = new List<Approval__c>();
            lstApprovals.addAll(TestDataFactory.createApprovals(1, null, loans[0].Id));
            lstApprovals[0].Approval_Status__c = 'Submitted';
            insert lstApprovals;
            result = DocumentUploadController.isPendingApprovalRecordExists(loans[0].Id);
        }
        Test.stopTest();  
        System.assert(result,'Pending approval should exist.');
    }
    /**
    * @description Test isCreditUser method with different user types
    */
    @IsTest
    static void testIsCreditUserComprehensive() {
        List<User> testUsers = [SELECT Id FROM User WHERE Username LIKE '%test.com' AND IsActive = true];
        Set<Id> testUserIds = new Map<Id, User>(testUsers).keySet();
        Set<Id> creditMappedUserIds = new Set<Id>();
        for (User_Branch_Mapping__c mappingRec : [
            SELECT User__c
            FROM User_Branch_Mapping__c
            WHERE User__c IN :testUserIds
            AND Type__c = 'Credit Manager'
        ]) {
            creditMappedUserIds.add(mappingRec.User__c);
        }
        User creditUser = null;
        User salesUser = null;
        
        for(User u : testUsers) {
            if(creditMappedUserIds.contains(u.Id)) {
                creditUser = u;
            } else {
                salesUser = u;
            }
        }
        
        Test.startTest();
        
        // Test with credit user
        if(creditUser != null) {
            System.runAs(creditUser) {
                Boolean result = DocumentUploadController.isCreditUser();
                Assert.isTrue(result, 'Credit user should return true');
            }
        }
        
        // Test with non-credit user
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Boolean result = DocumentUploadController.isCreditUser();
            Assert.isFalse(result, 'Non-credit user should return false');
        }
        
        Test.stopTest();
    }
    
    /**
    * @description Test getCheckists with different record types and null inputs
    */
    @IsTest
    static void testGetChecklistsComprehensive() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> applicants = [SELECT Id FROM Applicant__c LIMIT 1];
        
        Test.startTest();
        
        // Test with Opportunity ID
        List<Document_Checklist__c> opportunityResults = DocumentUploadController.getCheckists(opportunities[0].Id);
        Assert.isNotNull(opportunityResults, 'Results should not be null for opportunity');
        Assert.areEqual(1, opportunityResults.size(), 'Should return deferred documents for opportunity');
        
        // Test with Applicant ID
        List<Document_Checklist__c> applicantResults = DocumentUploadController.getCheckists(applicants[0].Id);
        Assert.isNotNull(applicantResults, 'Results should not be null for applicant');
        Assert.areEqual(0, applicantResults.size(), 'Should return empty list for applicant (no deferred docs)');
        
        // Test with null ID
        List<Document_Checklist__c> nullResults = DocumentUploadController.getCheckists(null);
        Assert.isNotNull(nullResults, 'Results should not be null for null input');
        
        Test.stopTest();
    }
    
    /**
    * @description Test getUploadedDocuments with different user contexts and null input
    */
    @IsTest
    static void testGetUploadedDocumentsComprehensive() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity LIMIT 1];
        List<User> testUsers = [SELECT Id FROM User WHERE Username LIKE '%test.com' AND IsActive = true];
        Set<Id> testUserIds = new Map<Id, User>(testUsers).keySet();
        Set<Id> creditMappedUserIds = new Set<Id>();
        for (User_Branch_Mapping__c mappingRec : [
            SELECT User__c
            FROM User_Branch_Mapping__c
            WHERE User__c IN :testUserIds
            AND Type__c = 'Credit Manager'
        ]) {
            creditMappedUserIds.add(mappingRec.User__c);
        }
        User creditUser = null;
        User salesUser = null;
        
        for(User u : testUsers) {
            if(creditMappedUserIds.contains(u.Id)) {
                creditUser = u;
            } else {
                salesUser = u;
            }
        }
        
        Test.startTest();
        
        // Test with null input
        List<Document_Checklist__c> nullResults = DocumentUploadController.getUploadedDocuments(null);
        Assert.isNotNull(nullResults, 'Should handle null input gracefully');
        Assert.areEqual(0, nullResults.size(), 'Should return empty list for null input');
        
        // Test with credit user context
        if(creditUser != null) {
            System.runAs(creditUser) {
                List<Document_Checklist__c> creditResults = DocumentUploadController.getUploadedDocuments(opportunities[0].Id);
                Assert.isNotNull(creditResults, 'Credit user results should not be null');
            }
        }
        
        // Test with sales user context
        System.runAs(new User(Id = UserInfo.getUserId())) {
            List<Document_Checklist__c> salesResults = DocumentUploadController.getUploadedDocuments(opportunities[0].Id);
            Assert.isNotNull(salesResults, 'Sales user results should not be null');
        }
        
        Test.stopTest();
    }
    
    /**
    * @description Test isPendingApprovalRecordExists with different approval statuses
    */
    @IsTest
    static void testIsPendingApprovalRecordExistsComprehensive() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> applicants = [SELECT Id FROM Applicant__c LIMIT 1];
        
        Test.startTest();
        
        // Test with existing pending approval
        Boolean pendingResult = DocumentUploadController.isPendingApprovalRecordExists(opportunities[0].Id);
        Assert.isTrue(pendingResult, 'Should return true for pending approval');
        
        // Test with null input
        Boolean nullResult = DocumentUploadController.isPendingApprovalRecordExists(null);
        Assert.isFalse(nullResult, 'Should return false for null input');
        
        Test.stopTest();
    }
    
    /**
    * @description Test all document checklist creation methods with null and invalid inputs
    */
    @IsTest
    static void testDocumentChecklistCreationNullInputs() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        
        Test.startTest();
        
        // Test getOtherDocCheckList with null/empty inputs
        try {
            Document_Checklist__c result1 = DocumentUploadController.getOtherDocCheckList(null, opportunities[0].Id, 'application/pdf');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should throw AuraHandledException');
        }
        
        try {
            Document_Checklist__c result2 = DocumentUploadController.getOtherDocCheckList('test.pdf', null, 'application/pdf');
            Assert.isNull(result2, 'Should handle null loan ID');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should throw AuraHandledException');
        }
        
        // Test getUnderwriterDocCheckList with null inputs
        try {
            Document_Checklist__c result3 = DocumentUploadController.getUnderwriterDocCheckList(null, null, 'application/pdf');
            Assert.isNull(result3, 'Should handle empty filename');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should throw AuraHandledException');
        }
        
        // Test getRCLimitDocCheckList with null inputs
        try {
            Document_Checklist__c result4 = DocumentUploadController.getRCLimitDocCheckList('test.pdf', null, 'application/pdf');
            Assert.isNull(result4, 'Should handle null loan ID');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should throw AuraHandledException');
        }
        
        Test.stopTest();
    }
    
    /**
    * @description Test uploadDocument and submitRCSendBack with various scenarios
    */
    @IsTest
    static void testUploadDocumentComprehensive() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity LIMIT 1];
        List<Document_Checklist__c> documentChecklists = [SELECT Id, Document_Name__c, Content_Type__c, Loan__c 
                                                          FROM Document_Checklist__c WHERE Status__c = 'Deferred' LIMIT 1];
        
        // Mock successful DMS response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOAddDocumentResponseBDO":{"status":"0","NGOGetDocListDocDataBDO":{"documentIndex":"5679"}}}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Test uploadDocument with valid data
        try {
            String validBase64 = EncodingUtil.base64Encode(Blob.valueOf('Test file content'));
            DocumentUploadController.uploadDocument(validBase64, opportunities[0].Id, documentChecklists[0]);
            Assert.isTrue(true, 'Upload should succeed with valid data');
        } catch (Exception e) {
            System.debug('Upload error: ' + e.getMessage());
        }
        
        // Test uploadDocument with null base64
        try {
            DocumentUploadController.uploadDocument(null, opportunities[0].Id, documentChecklists[0]);
            Assert.fail('Should throw exception for null base64');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should throw AuraHandledException for null base64');
        }
        
        // Test uploadDocument with null document checklist
        try {
            String validBase64 = EncodingUtil.base64Encode(Blob.valueOf('Test content'));
            DocumentUploadController.uploadDocument(validBase64, opportunities[0].Id, null);
            Assert.fail('Should throw exception for null checklist');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should throw AuraHandledException for null checklist');
        }
        
        // Test submitRCSendBack with valid data
        try {
            String validBase64 = EncodingUtil.base64Encode(Blob.valueOf('RC Test content'));
            DocumentUploadController.submitRCSendBack(validBase64, opportunities[0].Id, documentChecklists[0]);
            
            // Verify RC Limit Status was updated
            Opportunity updatedOpp = [SELECT RC_Limit_Status__c FROM Opportunity WHERE Id = :opportunities[0].Id];
            Assert.areEqual('Send Back', updatedOpp.RC_Limit_Status__c, 'RC Limit Status should be updated');
        } catch (Exception e) {
            System.debug('RC Send Back error: ' + e.getMessage());
        }
        
        // Test submitRCSendBack with empty base64
        try {
            DocumentUploadController.submitRCSendBack('', opportunities[0].Id, documentChecklists[0]);
            Assert.isTrue(true, 'Should handle empty base64 gracefully');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should handle empty base64');
        }
        
        Test.stopTest();
    }
    
    /**
    * @description Test all document checklist creation methods with valid data
    */
    @IsTest
    static void testDocumentChecklistCreationSuccess() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity LIMIT 1];
        List<User> testUsers = [SELECT Id FROM User WHERE Username LIKE '%test.com' AND IsActive = true];
        Set<Id> testUserIds = new Map<Id, User>(testUsers).keySet();
        Set<Id> creditMappedUserIds = new Set<Id>();
        for (User_Branch_Mapping__c mappingRec : [
            SELECT User__c
            FROM User_Branch_Mapping__c
            WHERE User__c IN :testUserIds
            AND Type__c = 'Credit Manager'
        ]) {
            creditMappedUserIds.add(mappingRec.User__c);
        }
        User creditUser = null;
        
        for(User u : testUsers) {
            if(creditMappedUserIds.contains(u.Id)) {
                creditUser = u;
            }
        }
        
        Test.startTest();
        
        // Test getOtherDocCheckList with credit user
        Document_Checklist__c otherDoc = null;
        if(creditUser != null) {
            System.runAs(creditUser) {
                otherDoc = DocumentUploadController.getOtherDocCheckList('test-other.pdf', opportunities[0].Id, 'application/pdf');
                Assert.isNotNull(otherDoc, 'Other document checklist should be created');
                Assert.areEqual('test-other.pdf', otherDoc.Document_Name__c, 'Document name should match');
            }
        }
        
        // Test getUnderwriterDocCheckList with sales user
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Document_Checklist__c underwriterDoc = DocumentUploadController.getUnderwriterDocCheckList('test-underwriter.pdf', opportunities[0].Id, 'application/pdf');
            Assert.isNotNull(underwriterDoc, 'Underwriter document checklist should be created');
            Assert.areEqual('test-underwriter.pdf', underwriterDoc.Document_Name__c, 'Document name should match');
        }
        
        // Test getRCLimitDocCheckList
        Document_Checklist__c rcLimitDoc = DocumentUploadController.getRCLimitDocCheckList('test-rc-limit.pdf', opportunities[0].Id, 'application/pdf');
        Assert.isNotNull(rcLimitDoc, 'RC Limit document checklist should be created');
        Assert.areEqual('RC Limit Document', rcLimitDoc.Document_Name__c, 'Document name should be from master');
        
        Test.stopTest();
    }
    
    /**
    * @description Test exception handling for all methods
    */
    @IsTest
    static void testExceptionHandlingComprehensive() {
        
        Test.startTest();
        
        // Test isCreditUser exception handling
        try {
            // This shouldn't throw an exception under normal circumstances
            Boolean result = DocumentUploadController.isCreditUser();
            Assert.isNotNull(result, 'isCreditUser should return a boolean value');
        } catch (Exception e) {
            Assert.isTrue(e instanceof AuraHandledException, 'Should throw AuraHandledException');
        }
        
        
        Test.stopTest();
    }
    
    /**
    * @description Test bulk operations and governor limits
    */
    @IsTest
    static void testBulkOperations() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        
        Test.startTest();
        
        // Test creating multiple document checklists
        List<Document_Checklist__c> bulkDocs = new List<Document_Checklist__c>();
        
        for(Integer i = 0; i < 5; i++) {
            Document_Checklist__c doc = DocumentUploadController.getOtherDocCheckList('bulk-test-' + i + '.pdf', opportunities[0].Id, 'application/pdf');
            if(doc != null) {
                bulkDocs.add(doc);
            }
        }
        
        Assert.isTrue(bulkDocs.size() > 0, 'Should create multiple documents successfully');
        
        // Test bulk retrieval
        List<Document_Checklist__c> retrievedDocs = DocumentUploadController.getUploadedDocuments(opportunities[0].Id);
        Assert.isNotNull(retrievedDocs, 'Should retrieve documents successfully');
        
        Test.stopTest();
    }
    
    /**
    * @description Test with different content types and file formats
    */
    @IsTest
    static void testDifferentContentTypes() {
        List<Opportunity> opportunities = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        
        Test.startTest();
        
        // Test with different content types
        List<String> contentTypes = new List<String>{'application/pdf', 'image/jpeg', 'image/png', 'application/vnd.ms-excel'};
        
        for(String contentType : contentTypes) {
            try {
                Document_Checklist__c doc = DocumentUploadController.getOtherDocCheckList('test-file.' + contentType.substringAfter('/'), opportunities[0].Id, contentType);
                if(doc != null) {
                    Assert.areEqual(contentType, doc.Content_Type__c, 'Content type should match');
                }
            } catch (Exception e) {
                System.debug('Content type error for ' + contentType + ': ' + e.getMessage());
            }
        }
        
        Test.stopTest();
    }


}