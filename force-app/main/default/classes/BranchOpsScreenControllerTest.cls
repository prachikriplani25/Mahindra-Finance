/**========================================================================================
* @author : BranchOpsScreenControllerTest
* @description Test Class of BranchOpsScreenController
* Created Date: [10/26/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  10/26/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
@Istest
public class BranchOpsScreenControllerTest {
    
    /*******************************************************************************************************
* @description Test Data Setup
*/
    
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        System.runAs(testUser){
            List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            insert lstAddress;
        }
        
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];  
        Task task = new Task(Subject = 'Call', Type = 'Physical Document Review', Status = 'Open', Loan__c = opprt.Id);
        insert Task;
        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, opprt.Id);
        Insert repaymentDetails;
        
        List<Repayment_Schedule__c> repaymentSchedules = TestDataFactory.createRepaymentScheduleRecords(1, repaymentDetails[0].Id);
        Insert repaymentSchedules;
        
        List<Applicant__c> applicants = [Select Id From Applicant__c WHERE Loan__c =: opprt.Id];
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        objDocMaster.Physical_Copy_Required__c = 'Yes';
        Insert objDocMaster;
        
        Document_Master__c objDocMaster1 = new Document_Master__c();
        objDocMaster1.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster1.Document_Id__c = 'DM-00000055';
        objDocMaster1.Document_Name__c = 'Others';
        objDocMaster1.VF_PageName__c='TestDoc';
        objDocMaster1.Physical_Copy_Required__c = 'Yes';
        Insert objDocMaster1;
        
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = opprt.Id;
        objDocChecklist.Content_Type__c = 'image/jpeg';
        objDocChecklist.Physical_Copy_Verification_Status__c = 'Deferred';
        objDocChecklist.DMS_Identifier__c  = 'test1';
        Insert objDocChecklist;
        
        Document_Checklist__c objDocChecklist2 = new Document_Checklist__c();
        objDocChecklist2.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist2.Document_Master__c = objDocMaster.Id;
        objDocChecklist2.Loan__c = opprt.Id;
        objDocChecklist2.Content_Type__c = 'image/jpeg';
        objDocChecklist2.Physical_Copy_Verification_Status__c = 'Deferred';
        objDocChecklist2.DMS_Identifier__c  = 'test2';
        Insert objDocChecklist2;
    }
    
    /*******************************************************************************************************
* @description To test the UploadDocument method in the main class 
*/
    
    @IsTest
    public static void testUploadDocument() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            List<Opportunity> loans = [Select Id From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%']; 
            
            Integration_Master__c intgmaster = [SELECT Id, Is_Mocked_Response__c FROM Integration_Master__c WHERE Name = 'AddDMSDocuments'];
            intgmaster.Is_Mocked_Response__c = false;
            Update intgmaster;
            
            Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,
                                         (Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,
                                          Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r)
                                         from Applicant__c WHERE Loan__c =: loans[0].Id];
            
            
            Document_Checklist__c objDocChecklist = [SELECT Id,Document_Name__c,Remarks__c,Content_Type__c,
                                                     DMS_Identifier__c,Document_Master__c,Checklist_ID__c,
                                                     Loan__c,Stage__c,Status__c, Loan__r.Application_Id__c
                                                     FROM Document_Checklist__c
                                                     WHERE DMS_Identifier__c  = 'test1'];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "message": "Document added successfully.", "status": "0","statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5679" } } }';
            
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            BranchOpsScreenController.uploadDocument('base64 test', loans[0].Id, JSON.serialize(objDocChecklist));
            Test.stopTest();  
            List<Document_Checklist__c> updatedChecklist = [SELECT Id,Document_Name__c,Remarks__c,
                                                            DMS_Identifier__c,Document_Master__c,
                                                            Loan__c,Stage__c, Status__c, Loan__r.Application_Id__c
                                                            FROM Document_Checklist__c
                                                            WHERE DMS_Identifier__c  = 'test2'];
            System.assert(updatedChecklist[0].DMS_Identifier__c != Null,'identifier should not be null');
        }
        
    }
    
    @IsTest
    public static void testUploadDocumentNegetive() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            Test.startTest();
            Id resultId = BranchOpsScreenController.uploadDocument('base64 test', null, '');
            Test.stopTest(); 
            Assert.isNull(resultId);
        }
    }
    
    @IsTest
    public static void getNumberOfInstallmentsTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
        }
        System.runAs(testUser){
            Test.startTest();
            Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
            Integer installments = BranchOpsScreenController.getNumberOfInstallments(opprt.id);
            Test.stopTest();
            System.assert(installments > 0);
        }
    }
    
    @IsTest
    public static void getNumberOfInstallmentsNegetiveTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            Test.startTest();
            Integer installments = BranchOpsScreenController.getNumberOfInstallments(null);
            Test.stopTest();
            System.assert(installments == null);
        }
    }
    
    @IsTest
    public static void getOtherDocumentTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
        }
        System.runAs(testUser){
            Test.startTest();
            Document_Checklist__c doc = [SELECT Id,Document_Name__c,DMS_Identifier__c,Content_Type__c,Loan__c,Checklist_Id__c,Document_Master__c From Document_Checklist__c WHERE DMS_Identifier__c  = 'test1'];
            Document_Checklist__c otherDoc = BranchOpsScreenController.getOtherDocument(JSON.serialize(doc));
            Test.stopTest();
            System.assert(otherDoc != null);
        }
    }
    
    @IsTest
    public static void getOtherDocumentnNgetiveTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
        }
        System.runAs(testUser){
            Test.startTest();
            Document_Checklist__c otherDoc = BranchOpsScreenController.getOtherDocument('');
            Test.stopTest();
            System.assert(otherDoc == null);
        }
    }
    
    @IsTest
    public static void submitVerificationTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            Test.startTest();
            Document_Checklist__c doc = [SELECT Id From Document_Checklist__c Where Physical_Copy_Verification_Status__c = 'Deferred' LIMIT 1];
            Opportunity opprt = [SELECT Id From Opportunity LIMIT 1];
            opprt.BE_E_mail__c = 'bhavesh.sharma@salesforce.com';
            update opprt;
            doc.Physical_Copy_Verification_Status__c = 'Deferred';
            update doc;
            BranchOpsScreenController.submitVerification(opprt.Id,'Test');
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void submitVerificationWithoutDeferredTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            Test.startTest();
            List<Document_Checklist__c> doc = [SELECT Id From Document_Checklist__c Where Physical_Copy_Verification_Status__c = 'Deferred'];
            Opportunity opprt = [SELECT Id From Opportunity LIMIT 1];
            opprt.BE_E_mail__c = 'bhavesh.sharma@salesforce.com';
            update opprt;
            doc[0].Physical_Copy_Verification_Status__c = 'Verified';
            doc[1].Physical_Copy_Verification_Status__c = 'Verified';
            update doc;
            BranchOpsScreenController.submitVerification(opprt.Id,'');
            Test.stopTest();
        }
    }
    
    @IsTest
    public static void submitVerificationWithoutTaskTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            Test.startTest();
            try{
                Task task = [Select Id From Task WHERE Type = 'Physical Document Review'];
                Delete task;
                Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
                opprt.BE_E_mail__c = 'bhavesh.sharma@salesforce.com';
                update opprt;
                BranchOpsScreenController.submitVerification(opprt.Id,'');
            }catch(Exception e){
                System.assertEquals(e.getMessage(),'Script-thrown exception');
            }
            
            Test.stopTest();
        }
    }
    
}