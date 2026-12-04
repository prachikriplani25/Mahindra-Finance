/**
* @testclass SPDCEntryScreenTest
* @description The test class to test SPDCEntryScreen
* @date [09/11/2023]
* @author Pragya Awasthi 
*/
@isTest
public class SPDCEntryScreenTest {
    
    /*******************************************************************************************************
* Method Name testData
* Author Name Pragya Awasthi
* @description This method is to create test data
*/
    @testSetup
    static void testData(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        insert loanApplication; 
        List<Document_Master__c> docMasters = TestDataFactory.createDocumentMasters(1);
        docMasters[0].Document_Name__c = 'Security Post Dated Cheque';
        insert docMasters;
        
        Document_Checklist__c docChecklist = new Document_Checklist__c();
        docChecklist.Document_Name__c = 'Security Post Dated Cheque';
        docChecklist.Document_Master__c = docMasters[0].Id;
        docChecklist.Loan__c = loanApplication[0].Id;
        // adding users lookup for testing
        docChecklist.SPDC_Entry_Checker__c = UserInfo.getUserId();
        docChecklist.SPDC_Entry_Maker__c = UserInfo.getUserId();
        insert docChecklist;
        
        System.runAs (new User(id= UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            insert permissionList;
        }
    }

/********************************************************
    * Method Name testCPCUserGetData
    * Author Name Pragya Awasthi
    * @description Positive Scenario of getting data
*/
    @isTest
    public static void testCPCUserGetData(){
        List<Opportunity> oppList = [SELECT Id FROM Opportunity];
        List<Document_Checklist__c> doc = [SELECT Id, Document__c, View_Document__c, Document_Name__c 
                                           	FROM Document_Checklist__c WHERE Document_Name__c = 'Security Post Dated Cheque' AND Loan__c =: oppList[0].Id];
        Profile prof = [select id from profile where Name='CPC User'];
        User usr = [SELECT Id,ProfileId from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        usr.ProfileId =prof.Id;
        update usr;
        System.runas(usr){
            oppList[0].OwnerId = usr.id;
            update oppList;
            Test.startTest();
            
            TestDataFactory.assignPermission();
            String taskRecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByName().get('Activity').getRecordTypeId();
            Task applicant1Task = new Task();
            applicant1Task.Loan__c = oppList[0].Id;
            applicant1Task.Status = 'In Progress';
            applicant1Task.OwnerId =usr.Id;
            applicant1Task.Type ='SPDC Entry Checker';
            applicant1Task.RecordTypeId = taskRecordTypeId;
            insert applicant1Task;
            
            SPDCEntryScreen.DocDetailsWrapper result = SPDCEntryScreen.getData(oppList[0].Id);
            Assert.areEqual(doc[0].Id, result.docChecklistRecord.Id, 'Document Checklist Id should match');
            Test.stopTest();
        } 
    }
    
    /********************************************************
    * Method Name testCPCUserGetData
    * Author Name Pragya Awasthi
    * @description Positive Scenario of getting data
*/
    @isTest
    public static void testCPCUserGetDataNegetive(){
        List<Opportunity> oppList = [SELECT Id FROM Opportunity];
        List<Document_Checklist__c> doc = [SELECT Id, Document__c, View_Document__c, Document_Name__c 
                                           	FROM Document_Checklist__c WHERE Document_Name__c = 'Security Post Dated Cheque' AND Loan__c =: oppList[0].Id];
        Profile prof = [select id from profile where Name='CPC User'];
        User usr = [SELECT Id,ProfileId from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        usr.ProfileId =prof.Id;
        update usr;
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
       
        System.runas(testUser){
         String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case newCase = new Case(
                Status = 'Open',
                Loan_Application__c = oppList[0].Id,
                Type = GlobalConstants.SPDC_ENTRY_CHECKER_TASK_TYPE,
                RecordTypeId = caseRecordTypeId,
                OwnerId = usr.Id
            );
            
            Insert newCase;
            oppList[0].OwnerId = usr.Id;
            update oppList[0];
        }
        
        System.runas(usr){
            Test.startTest();
            
            TestDataFactory.assignPermission();
            String taskRecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByName().get('Activity').getRecordTypeId();
            Task applicant1Task = new Task();
            applicant1Task.Loan__c = oppList[0].Id;
            applicant1Task.Status = 'In Progress';
            applicant1Task.OwnerId =usr.Id;
            applicant1Task.Type ='SPDC Entry Checker';
            applicant1Task.RecordTypeId = taskRecordTypeId;
            insert applicant1Task;
            
            SPDCEntryScreen.DocDetailsWrapper result = SPDCEntryScreen.getData(oppList[0].Id);
            Assert.areEqual(doc[0].Id, result.docChecklistRecord.Id, 'Document Checklist Id should match');
            Test.stopTest();
        } 
    }
    
/********************************************************
    * Method Name testBranchOpsUserGetData
    * Author Name Abdul Hussain
    * @description to test getdata for branch ops user
*/
    @isTest
    public static void testBranchOpsUserGetData(){
        List<Opportunity> oppList = [SELECT Id FROM Opportunity];
        List<Document_Checklist__c> doc = [SELECT Id, Document__c, View_Document__c, Document_Name__c 
                                           FROM Document_Checklist__c 
                                           WHERE Document_Name__c = 'Security Post Dated Cheque' AND Loan__c =: oppList[0].Id];
        Profile prof = [select id from profile where Name='Branch Ops User'];
        User usr = [SELECT Id,ProfileId from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        usr.ProfileId =prof.Id;
        update usr;
        System.runas(usr){
            oppList[0].OwnerId = usr.id;
            update oppList;
            Test.startTest();
           
            SPDCEntryScreen.DocDetailsWrapper result = SPDCEntryScreen.getData(oppList[0].Id);
            Assert.areEqual(doc[0].Id, result.docChecklistRecord.Id, 'Document Checklist Id should match');
            Test.stopTest();
        } 
    }  

/********************************************************
    * Method Name testGetBankMasterDetails
    * Author Name Pragya Awasthi
    * @description Positive Scenario of getting Bank Master Details
*/    
    @isTest
    static void testGetBankMasterDetails() {
        String testIFSC = 'SBIN0014678';
        Bank_Branch_Master__c testRecord = new Bank_Branch_Master__c();
        testRecord.IFSC_Code__c = testIFSC;
        testRecord.Branch_Name__c = 'Test Branch';
        testRecord.Bank_Name__c = 'Test Bank';
        testRecord.Branch_Code__c = 'HYDERABAD';
        insert testRecord;
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        System.runas(u){
            Test.startTest();
            SPDCEntryScreen.BankDetailsWrapper result = SPDCEntryScreen.getBankMasterDetails(testIFSC);
            
            Assert.areEqual('Test Bank', result.bankName, 'Bank Name should match');
            Assert.areEqual('Test Branch', result.branch, 'Branch Name should match');
            Test.stopTest();
        }
    }

/********************************************************
    * Method Name testGetBankMasterDetails
    * Author Name Pragya Awasthi
    * @description Negative Scenario of getting Bank Master Details
*/       
    @isTest
    static void testGetBankMasterDetailsNoRecord() {
        String testIFSC = '';
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        System.runas(u){
            Test.startTest();
            SPDCEntryScreen.BankDetailsWrapper result = SPDCEntryScreen.getBankMasterDetails(testIFSC);
        
            Assert.areEqual('', result.bankName, 'Bank Name should be empty');
            Assert.areEqual('', result.branch, 'Branch Name should be empty');
            Test.stopTest();
        }
    }

/********************************************************
    * Method Name testGetLoanandCreateCase
    * Author Name Pragya Awasthi
    * @description Positive Scenario of getting Loan Application and creating related Case and update SPDC Entry Checker Status on SPDC Doc Checklist
    * Last modified by Krishna Chandra Talluri
*/       
    @IsTest
    static void testGetLoanandCreateCase() {
        List<Opportunity> oppList = [SELECT Id, Application_Id__c FROM Opportunity];
        List<Document_Checklist__c> doc = [SELECT Id, Document__c, Document_Name__c 
                                           FROM Document_Checklist__c 
                                           WHERE Document_Name__c = 'Security Post Dated Cheque' AND Loan__c =: oppList[0].Id];
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        System.runas(u){
            Test.startTest();
            SPDCEntryScreen.getLoanandCreateCase(oppList[0].Id);
			Case createdCase = [SELECT Subject, Status,Type,Loan_Application__c,RecordTypeId, OwnerId FROM Case WHERE Loan_Application__c=:oppList[0].Id];
            Assert.areEqual('In Queue', createdCase.Status, 'Task Status must be In Queue');
            Assert.areEqual('SPDC Checker Activity', createdCase.Type, 'Task Type must be SPDC Checker Activity');
            Assert.areEqual(Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId(), createdCase.RecordTypeId, 'Case Record Type must be CPC Activity');
            
            Document_Checklist__c updatedDocChecklist = [SELECT SPDC_Entry_Checker_Status__c FROM Document_Checklist__c WHERE Id = :doc[0].Id];
            Assert.areEqual('Open', updatedDocChecklist.SPDC_Entry_Checker_Status__c, 'SPDC Entry Checker Status must be Open');
            Test.stopTest();
        }
    }
    
    /********************************************************
    * Method Name testUpdateCaseAndDocumentChecklist
    * Author Name Abdul Hussain
    * @description to test updateTaskAndDocumentChecklist
    * Last modified by Krishna Chandra Talluri
    */
    @isTest
    public static void testUpdateCaseAndDocumentChecklist(){
        List<Opportunity> oppList = [SELECT Id,Application_Id__c FROM Opportunity];
        List<Document_Checklist__c> doc = [SELECT Id, Document__c, View_Document__c, Document_Name__c,SPDC_Entry_Checker_Status__c FROM Document_Checklist__c WHERE Document_Name__c = 'Security Post Dated Cheque' AND Loan__c =: oppList[0].Id];
        Profile prof = [select id from profile where Name='Branch Ops User'];
        User usr = [SELECT Id,ProfileId from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        
        System.runas(usr){
            Test.startTest();
            TestDataFactory.assignPermission();
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case newCase = new Case();
            newCase.Subject =oppList[0].Application_Id__c+' - SPDC Checker Activity';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c =oppList[0].Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            if(doc[0].SPDC_Entry_Checker_Status__c ==GlobalConstants.SEND_BACK_ACTION){
                newCase.Is_Resubmitted__c =true;
            }
            else{
                newCase.Is_Resubmitted__c =false;
            }
            Insert newCase;
            List <Document_Checklist__c> docChecklist = [SELECT Id, Document__c, View_Document__c,Loan__c,
                                                    Number_Of_Cheques_Branch_Ops__c,SPDC_Entry_Checker_Status__c,
                                                    SPDC_Entry_Maker__c,SPDC_Entry_Checker__c,
                                                    CPC_Remarks__c
                                                    FROM Document_Checklist__c 
                                                    WHERE Document__c = 'Security Post Dated Cheque'
                                                    AND Loan__c =:oppList[0].Id 
                                                    ];
            
            SPDCEntryScreen.updateCaseAndDocumentChecklist(docChecklist[0], newCase.Id,
                                                          'Proceed','data looks good');
            Case caseRecord = [SELECT Id,Status FROM Case WHERE Id=:newCase.Id];
           	Assert.areEqual('Completed',caseRecord.Status, 'Status should be completed');
            Test.stopTest();
        } 
    } 
    
    
        /********************************************************
    * Method Name testUpdateCaseAndDocumentChecklist
    * Author Name Abdul Hussain
    * @description to test updateTaskAndDocumentChecklist
    * Last modified by Krishna Chandra Talluri
    */
    @isTest
    public static void testSendBackUpdateCaseAndDocumentChecklist(){
        List<Opportunity> oppList = [SELECT Id,Application_Id__c FROM Opportunity];
        List<Document_Checklist__c> doc = [SELECT Id, Document__c, View_Document__c, Document_Name__c FROM Document_Checklist__c WHERE Document_Name__c = 'SPDC' AND Loan__c =: oppList[0].Id];
        User usr = [SELECT Id,ProfileId from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        
        System.runas(usr){
            Test.startTest();
            TestDataFactory.assignPermission();
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case newCase = new Case();
            newCase.Subject =oppList[0].Application_Id__c+' - SPDC Checker Activity';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c =oppList[0].Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            Insert newCase;
            List <Document_Checklist__c> docChecklist = [SELECT Id, Document__c, View_Document__c,Loan__c,
                                                    Number_Of_Cheques_Branch_Ops__c,SPDC_Entry_Checker_Status__c,
                                                    SPDC_Entry_Maker__c,SPDC_Entry_Checker__c,
                                                    CPC_Remarks__c
                                                    FROM Document_Checklist__c 
                                                    WHERE Document__c = 'Security Post Dated Cheque'
                                                    AND Loan__c =:oppList[0].Id 
                                                    ];
            
            SPDCEntryScreen.updateCaseAndDocumentChecklist(docChecklist[0], newCase.Id,
                                                          'Send Back','Re-validate the data');
            Case caseRecord = [SELECT Id,Status FROM Case WHERE Id=:newCase.Id];
            Assert.areEqual('Sent Back',caseRecord.status, 'Status should be Sent Back');
            Test.stopTest();
        } 
    }  
}