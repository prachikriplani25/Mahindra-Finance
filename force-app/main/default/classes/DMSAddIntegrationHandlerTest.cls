/**
* @author Apoorva Agrawal
* @date 24/04/2023
* @description Test class for DMSIntegrationHandler
*/
@IsTest
public class DMSAddIntegrationHandlerTest {
 
    /*******************************************************************************************************
    * @description Test Data Setup
    */
    
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY ];
        
        Opportunity opprt = [SELECT Id From Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = opprt.Id;
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Stage__c = 'Initiated Document Generation';
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
    }
    
    /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testAddDMSDocument() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        
          Document_Checklist__c objDocChecklist = [SELECT Id,Document_Name__c,Content_Type__c ,Remarks__c,
                                                   DMS_Identifier__c,Document_Master__c,
                                                   Loan__r.Application_Id__c,
                                                   Loan__c,Stage__c,Checklist_ID__c
                                                   FROM Document_Checklist__c
                                                    WHERE CreatedDate = TODAY LIMIT 1];
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        IntegrationUtility.ResponseWrapper actualResponse = DMSAddintegrationHandler.addDMSDocument(objApplicant.ID, 
                                                                                                    objContent.VersionData,                                                                                                
                                                                                                    objDocChecklist,
                                                                                                    'This is estamped loan agreement document');
         
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
         } 
    }
    
    /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testAddDocumentToDMS() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        
          Document_Checklist__c objDocChecklist = [SELECT Id,Document_Name__c,Content_Type__c ,Remarks__c,
                                                   DMS_Identifier__c,Document_Master__c,
                                                   Loan__r.Application_Id__c,
                                                   Loan__c,Stage__c,Checklist_ID__c
                                                   FROM Document_Checklist__c
                                                    WHERE CreatedDate = TODAY LIMIT 1];
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id =: objContent.Id].ContentDocumentId;
        cdl.LinkedEntityId = objDocChecklist.Id;
        cdl.ShareType = 'V';
        insert cdl;
        
        ContentDocument cd = new ContentDocument(Id = cdl.ContentDocumentId,
                                                 Title = objDocChecklist.Document_Name__c);
        upsert cd;
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        IntegrationUtility.ResponseWrapper actualResponse = DMSAddintegrationHandler.addDocumentToDMS(objDocChecklist);                                                                                                
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
         } 
    }
    
    /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testAddDMSDocumentDefferDML() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
      
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        
        Document_Checklist__c objDocChecklist = [SELECT Id,Document_Name__c,Content_Type__c ,Remarks__c,
                                                   DMS_Identifier__c,Document_Master__c,
                                                   Loan__r.Application_Id__c,
                                                   Loan__c,Stage__c,Checklist_ID__c
                                                   FROM Document_Checklist__c
                                                    WHERE CreatedDate = TODAY LIMIT 1];
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        DMSAddintegrationHandler.deferDML();
        // Call the method being tested
        IntegrationUtility.ResponseWrapper actualResponse = DMSAddintegrationHandler.addDocumentToDMS(objDocChecklist, objContent.Id );
                    
        DMSAddintegrationHandler.performDML();
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
         } 
    }
    /*******************************************************************************************************
    * @description To test the AddDMSDocument method in the main class
    */
    @IsTest
    public static void testAddDMSDocumentWithFailureResponse() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "-1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        
          Document_Checklist__c objDocChecklist = [SELECT Id,Content_Type__c ,Document_Name__c,Remarks__c,
                                                   DMS_Identifier__c,Document_Master__c,
                                                   Loan__r.Application_Id__c,
                                                   Loan__c,Stage__c,Checklist_ID__c
                                                   FROM Document_Checklist__c
                                                    WHERE CreatedDate = TODAY LIMIT 1];
      
        // Set up mock
        Test.startTest();
         System.runAs(testUser) {
        // create the mock response
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        IntegrationUtility.ResponseWrapper actualResponse = DMSAddintegrationHandler.addDMSDocument(objApplicant.ID, 
                                                                                                    objContent.VersionData,                                                                                                
                                                                                                    objDocChecklist,
                                                                                                    'This is estamped loan agreement document');
         
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
        } 
    }
    
}