/**
** @author        
** @date         
** @description   Test class for Document Checklist and Content Document Deletion Scenario
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      12/07/2023     UDBTEY-1446     Testing for Document Checklist and Content Document Deletion Scenario
*/
@isTest
public class DocChecklistAndContDocumentDeletionTest {
    
    /**
     * @description Test Data Setup
     */
     @testSetup
    public static void testSetup(){
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        Insert loanapplicant;
    }
    
    /********************************************************
    * Method Name: testContentDocumentDeletionPositiveScenario
    * @author  : Sayalee Kulkarni
    * @description To test Content Document Deletion
    */
    @isTest
    static void testContentDocumentDeletionPositiveScenario() {
        List<Opportunity> lstOpportunity = [Select Id from Opportunity  WHERE CreatedDate = TODAY limit 1];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
      
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = lstOpportunity[0].Id;
        Insert objDocChecklist;
        
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.txt',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testContentVersion;
        
        ContentDocument testContentDocument = [Select Id from ContentDocument LIMIT 1];
     	testContentDocument.Title =  objDocChecklist.Document_Name__c;
        update testContentDocument;
        
        ContentDocumentLink testContentDocumentLink = new ContentDocumentLink(
            ContentDocumentId = testContentDocument.Id,
            LinkedEntityId = objDocChecklist.ID,
            ShareType = 'V'
        );
        insert testContentDocumentLink;
  		
        //Updating the status of Document Checklist
		objDocChecklist.Document_Generation_Status__c = GlobalConstants.COMPLETED ;
        update objDocChecklist;
       
        Test.startTest();
        // Call the method being tested
        DocChecklistAndContDocumentDeletionBatch deleteBatch = new DocChecklistAndContDocumentDeletionBatch();
        DataBase.executeBatch(deleteBatch);
        Test.stopTest();
        List<ContentDocument> contentDocumentList = [SELECT Id FROM ContentDocument WHERE Id =: testContentDocumentLink.ContentDocumentId];
        System.assertEquals(contentDocumentList.size(), 0, 'Content Document will be deleted when related document checklist Document Generation Status is Completed');
        
    } 
    
    /********************************************************
    * Method Name: testContentDocumentDeletionNegativeScenario
    * @author  : Sayalee Kulkarni
    * @description To test Content Document Deletion
    */
    @isTest
    static void testContentDocumentDeletionNegativeScenario() {
         List<Opportunity> lstOpportunity = [Select Id from Opportunity  WHERE CreatedDate = TODAY limit 1];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
      
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
         objDocChecklist.Loan__c = lstOpportunity[0].Id;
        Insert objDocChecklist;
        
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.txt',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testContentVersion;
        
        ContentDocument testContentDocument = [Select Id from ContentDocument LIMIT 1];
     	testContentDocument.Title =  objDocChecklist.Document_Name__c;
        update testContentDocument;
        
        ContentDocumentLink testContentDocumentLink = new ContentDocumentLink(
            ContentDocumentId = testContentDocument.Id,
            LinkedEntityId = objDocChecklist.ID,
            ShareType = 'V'
        );
        insert testContentDocumentLink;
  		
        //Updating the status of Document Checklist
		objDocChecklist.Document_Generation_Status__c = 'In Progress' ;
        update objDocChecklist;
       
        Test.startTest();
        // Call the method being tested
        DocChecklistAndContDocumentDeletionBatch deleteBatch = new DocChecklistAndContDocumentDeletionBatch();
        DataBase.executeBatch(deleteBatch);
        Test.stopTest();
        List<ContentDocument> contentDocumentList = [SELECT Id FROM ContentDocument WHERE Id =: testContentDocumentLink.ContentDocumentId];
        System.assertNotEquals(contentDocumentList.size(), 0, 'Content Document will NOT be deleted when related document checklist Document Generation Status is Completed');
        
    } 
    
    /********************************************************
    * Method Name: testDocumentChecklistDeletionPositiveScenario
    * @author  : Sayalee Kulkarni
    * @description To test Document Checklist Deletion
    */
    @isTest
    static void testDocumentChecklistDeletionPositiveScenario() {
        
        //Getting and updating Opportunity with DO Issuance stage
        Opportunity currentLoan = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023'];
        currentLoan.StageName  = GlobalConstants.DO_ISSUANCE;
        update currentLoan;
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
      
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        
        objDocChecklist.DMS_Identifier__c = NULL;
        objDocChecklist.Loan__c = currentLoan.Id;
        Insert objDocChecklist;
        
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.txt',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testContentVersion;
        
        ContentDocument testContentDocument = [Select Id from ContentDocument LIMIT 1];
     	testContentDocument.Title =  objDocChecklist.Document_Name__c;
        update testContentDocument;
        
        ContentDocumentLink testContentDocumentLink = new ContentDocumentLink(
            ContentDocumentId = testContentDocument.Id,
            LinkedEntityId = objDocChecklist.ID,
            ShareType = 'V'
        );
        insert testContentDocumentLink;
  
        Test.startTest();
        // Call the method being tested
        DocChecklistAndContDocumentDeletionBatch deleteBatch = new DocChecklistAndContDocumentDeletionBatch();
        DataBase.executeBatch(deleteBatch);
        Test.stopTest();
        List<Document_Checklist__c> documentCheckList = [SELECT Id,DMS_Identifier__c FROM Document_Checklist__c WHERE Id =: objDocChecklist.Id];
        System.assertEquals(documentCheckList.size(), 0,'Document Checklist will be deleted when related Loans stage will be DO Issuance and DMS Identifier will be NULL');
        
    } 
    
    /********************************************************
    * Method Name: testDocumentChecklistDeletionNegativeScenario
    * @author  : Sayalee Kulkarni
    * @description To test Document Checklist Deletion
    */
    @isTest
    static void testDocumentChecklistDeletionNegativeScenario() {
        
        //Getting and updating Opportunity with DO Generation sub stage
        Opportunity currentLoan = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023'];
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
      
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        
        objDocChecklist.DMS_Identifier__c = NULL;
        objDocChecklist.Loan__c = currentLoan.Id;
        Insert objDocChecklist;
        
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.txt',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testContentVersion;
        
        ContentDocument testContentDocument = [Select Id from ContentDocument LIMIT 1];
     	testContentDocument.Title =  objDocChecklist.Document_Name__c;
        update testContentDocument;
        
        ContentDocumentLink testContentDocumentLink = new ContentDocumentLink(
            ContentDocumentId = testContentDocument.Id,
            LinkedEntityId = objDocChecklist.ID,
            ShareType = 'V'
        );
        insert testContentDocumentLink;
  
        Test.startTest();
        // Call the method being tested
        DocChecklistAndContDocumentDeletionBatch deleteBatch = new DocChecklistAndContDocumentDeletionBatch();
        DataBase.executeBatch(deleteBatch);
        Test.stopTest();
        List<Document_Checklist__c> documentCheckList = [SELECT Id,DMS_Identifier__c FROM Document_Checklist__c WHERE Id =: objDocChecklist.Id];
        System.assertNotEquals(documentCheckList.size(), 0,'Document Checklist will NOT be deleted when related Loans substage will be DO Generation and DMS Identifier will be NULL');
        
    } 
    
    /********************************************************
    * Method Name: testDocumentChecklistDeletionExceptionHandlingScenario
    * @author  : Sayalee Kulkarni
    * @description To test Document Checklist Deletion Exception Handling Scenario
    */
    @isTest
    static void testDocumentChecklistDeletionExceptionHandlingScenario() {
        
        //Getting and updating Opportunity with DO Generation sub stage
        Opportunity currentLoan = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'APPLOS2023'];
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
      
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        
        objDocChecklist.DMS_Identifier__c = NULL;
        objDocChecklist.Loan__c = currentLoan.Id;
        Insert objDocChecklist;
        
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.txt',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testContentVersion;
        
        ContentDocument testContentDocument = [Select Id from ContentDocument LIMIT 1];
     	testContentDocument.Title =  objDocChecklist.Document_Name__c;
        update testContentDocument;
        
        ContentDocumentLink testContentDocumentLink = new ContentDocumentLink(
            ContentDocumentId = testContentDocument.Id,
            LinkedEntityId = objDocChecklist.ID,
            ShareType = 'V'
        );
        insert testContentDocumentLink;
        try{
            Test.startTest();
            // Call the method being tested
            DocChecklistAndContDocumentDeletionBatch deleteBatch = new DocChecklistAndContDocumentDeletionBatch();
            DataBase.executeBatch(deleteBatch);
            Test.stopTest();
            List<Document_Checklist__c> documentCheckList = [SELECT Id,DMS_Identifier__c FROM Document_Checklist__c WHERE CreatedDate = TODAY ];
            System.assertEquals(documentCheckList.size(), 1,'Document Checklist will NOT be deleted when related Loans substage will be DO Generation and DMS Identifier will be NULL');
        }catch(Exception e){
            System.assertNOTEquals(e.getMessage(),NULL);
        }
      
        
    } 
        /********************************************************
        * Method Name: testDocumentChecklistDeletionSchedulingScenario
        * @author  : Sayalee Kulkarni
        * @description To cover scheduling scenario
        */
     static testMethod void testDocumentChecklistDeletionSchedulingScenario() {    
          List<Opportunity> lstOpportunity = [Select Id from Opportunity  WHERE CreatedDate = TODAY limit 1];
         Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
      
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
          objDocChecklist.Loan__c = lstOpportunity[0].Id;
        Insert objDocChecklist;
        
        ContentVersion testContentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.txt',
            VersionData = Blob.valueOf('Test document content')
        );
        insert testContentVersion;
        
        ContentDocument testContentDocument = [Select Id from ContentDocument LIMIT 1];
     	testContentDocument.Title =  objDocChecklist.Document_Name__c;
        update testContentDocument;
        
        ContentDocumentLink testContentDocumentLink = new ContentDocumentLink(
            ContentDocumentId = testContentDocument.Id,
            LinkedEntityId = objDocChecklist.ID,
            ShareType = 'V'
        );
        insert testContentDocumentLink;
  		
        //Updating the status of Document Checklist
		objDocChecklist.Document_Generation_Status__c = GlobalConstants.COMPLETED ;
        update objDocChecklist;
       
         Test.startTest();
         DocChecklistAndContDocumentDeletionBatch deletionBatch = new DocChecklistAndContDocumentDeletionBatch();   
         String chron = '0 0 23 * * ?';        
         system.schedule('Test Scheduling', chron, deletionBatch);
         deletionBatch.execute(null);
         Test.stopTest();
          List<ContentDocument> contentDocumentList = [SELECT Id FROM ContentDocument WHERE Id =: testContentDocumentLink.ContentDocumentId];
        System.assertEquals(contentDocumentList.size(), 0, 'Content Document will be deleted when related document checklist Document Generation Status is Completed');
    }
 }