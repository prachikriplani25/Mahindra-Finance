/**========================================================================================
* @author : BranchOpsPendingDocumentsControllerTest
* @description Test Class for BranchOpsPendingDocumentsController
* Created Date: [10/26/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  10/26/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
@IsTest
public class BranchOpsPendingDocumentsControllerTest {
    
    /*******************************************************************************************************
* @description Test Data Setup
*/
    @TestSetup
    public static void testSetup()
    {
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        List<Opportunity> loans;
        System.runAs(testUser){
            loans = TestDataFactory.createLoanApplication(1);
            insert loans;
        }
        List<Document_Master__c> docMasters = TestDataFactory.createDocumentMasters(1);
        docMasters[0].Physical_Copy_Required__c = 'Yes';
        insert docMasters;
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, loans[0].Id);
        insert applicants;
        List<Document_Checklist__c> docs = TestDataFactory.createDocumentChecklist(1, applicants[0].Id, docMasters[0].Id);
        docs[0].Physical_Copy_Verification_Status__c = 'Deferred';
        docs[0].Loan__c = loans[0].Id;
        insert docs;
        
        Folder f = [Select Id from Folder where Name = 'Shared Documents' LIMIT 1];
        
        Document objDocument = new Document();
        objDocument.Name = 'Mahindra Finance';
        objDocument.FolderId = f.Id;
        insert objDocument;
        
        
    }
    @IsTest
    public static void getDocumentsTest(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            List<Opportunity> loans = [Select Id, Application_Id__c, Application_Number__c,MMFSL_Executive_Name__c,Branch_Ops_Personnel__r.Name,
                                       DO_Issuance_Date__c,Branch__r.Name,Physical_Verification_Completion_Date__c From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
            Test.startTest();
            BranchOpsPendingDocumentsController bpc = new BranchOpsPendingDocumentsController(); 
            BranchOpsPendingDocumentsController.lanId = loans[0].Application_Number__c;
            BranchOpsPendingDocumentsController.loanId = loans[0].Id;
            BranchOpsPendingDocumentsController.applicationId = loans[0].Application_Id__c;
            BranchOpsPendingDocumentsController.beName = loans[0].MMFSL_Executive_Name__c;
            BranchOpsPendingDocumentsController.doDate = loans[0].DO_Issuance_Date__c;
            BranchOpsPendingDocumentsController.completetionDate = loans[0].Physical_Verification_Completion_Date__c;
            BranchOpsPendingDocumentsController.branch = loans[0].Branch__r.Name;
            BranchOpsPendingDocumentsController.branchOpsPs = loans[0].Application_Id__c;
            List<Document_Checklist__c> documents = BranchOpsPendingDocumentsController.getDocuments();
            Test.stopTest();
            System.assert(documents.size() > 0);
        }
    }
}