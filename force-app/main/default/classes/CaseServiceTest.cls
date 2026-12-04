/**
 * @description       : Test Class for Case Service
 * @author            : Krishna Chandra Talluri
 * @group             : 
 * @last modified on  : 29-11-2023
 * @last modified by  : Krishna Chandra Talluri
**/
@IsTest
public class CaseServiceTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

	 @TestSetup
    static void makeData(){
        List<User> testUsers= new List<User>();
        testUsers.addAll(TestDataFactory.createTestUsers('System Administrator', 1));
        insert testUsers;
        List<PermissionSet> ps = [SELECT Id 
                            FROM PermissionSet 
                            WHERE Name IN ('CPC_Permissions','Admin_Permissions', 'All_Objects_Fields_Read_Access','All_Objects_Fields_Write_Access') ];
        List<PermissionSetAssignment> psAssignmentList =new List<PermissionSetAssignment>();
        for(PermissionSet permissionRec :ps){
            PermissionSetAssignment assignmentRec =new PermissionSetAssignment();
            assignmentRec.AssigneeId =testUsers[0].Id;
            assignmentRec.PermissionSetId =permissionRec.Id;
            psAssignmentList.add(assignmentRec);
        }
        Insert psAssignmentList;
        System.runAs(testUsers[0]) {
            List<Opportunity> loans = TestDataFactory.createLoanApplication(2);
            loans[1].CPC_TVR_Task_Status__c ='Send Back';
            loans[1].Is_PreDO_Resubmitted__c =true;
            Insert loans;
            Case caseRec =new Case();
            caseRec.Loan_Application__c =loans[0].Id;
            caseRec.Subject = loans[0].Application_Id__c+' - TVR';
            caseRec.Status ='In Queue';
            caseRec.Type ='TVR';
            caseRec.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Insert caseRec;
            List<Document_Master__c> docMasterRecList =TestDataFactory.createDocumentMasters(1);
            Insert docMasterRecList;
            Document_Checklist__c objDocChecklist = new Document_Checklist__c();
            objDocChecklist.Document_Name__c = 'eStamp';
            objDocChecklist.Remarks__c = 'DMS';
            objDocChecklist.DMS_Identifier__c = '4630862';
            objDocChecklist.Document_Master__c = docMasterRecList[0].Id;
            objDocChecklist.Content_Type__c = 'application/pdf';
            objDocChecklist.Loan__c =loans[0].id;
            Insert objDocChecklist;
        }
        
        
    }
    /**
    * @description Method to test getApplicationRelatedCase
    * 
    **/
    @IsTest
    public static void getCaseRelatedToApplication(){
        User UserRec =[Select Id,Name From User Where UserName Like '%test@test%' AND isActive = true LIMIT 1];
        System.runAs(UserRec) {
            Opportunity loanApplicationrec =[Select Id,Is_PreDO_Resubmitted__c ,StageName ,Sub_Stage__c  FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
            Set<String> caseTypeSet =new Set<String>{'Sent Back', 'Completed', 'Closed'};
            Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            List<Case> caseRecList =CaseService.getApplicationRelatedCase(loanApplicationrec.Id, caseRecordTypeId, caseTypeSet, 'TVR');
            Integer caseCount = 0;
            for(Case caseRec : caseRecList){
                if(caseRec.OwnerId == UserRec.Id){
                    caseCount += 1;
                }
            }
            Assert.areEqual(caseCount,0);
        }
    }
     /**
    * @description Method to test getCaseRec
    * 
    **/
     @IsTest
        public static void getCaseRecordForInsert(){
            User UserRec =[Select Id,Name From User Where isActive = true LIMIT 1];
            System.runAs(UserRec) {
                Case caseRec =new case();
                Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
                List<Opportunity> loanRecords =[Select Id,Is_PreDO_Resubmitted__c ,StageName ,Sub_Stage__c,CPC_TVR_Task_Status__c,Application_Id__c  FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE];
                caseRec =CaseService.getCaseRec(loanRecords[0], loanRecords[1], caseRecordTypeId);
                Assert.areEqual(caseRec.Status,'In Queue');
            }
        }
      /**
    * @description Method to test getEntryCaseRec
    * 
    **/
     @IsTest
        public static void getEntryCaseRecordForInsert(){
            User UserRec =[Select Id,Name From User Where isActive = true LIMIT 1];
            System.runAs(UserRec) {
                Case caseRec =new case();
                Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
                List<Opportunity> loanRecords =[Select Id,Is_PreDO_Resubmitted__c ,StageName ,Sub_Stage__c,CPC_TVR_Task_Status__c,Application_Id__c  FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE];
                List<Document_Checklist__c> docCheckListRec =[Select Id,Loan__c,SPDC_Entry_Checker_Status__c From Document_Checklist__c Where Loan__r.Application_Id__c like: TEST_APP_ID_LIKE];
                caseRec =CaseService.getEntryCaseRec(loanRecords[0], docCheckListRec[0], caseRecordTypeId);
                Assert.areEqual(caseRec.Status,'In Queue');
            }
        }
      /**
    * @description Method to test getEntryCaseRec
    * 
    **/
     @IsTest
        public static void getEntryCaseRecordForInsert2(){
            User UserRec =[Select Id,Name From User Where isActive = true LIMIT 1];
            System.runAs(UserRec) {
                Case caseRec =new case();
                Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
                List<Opportunity> loanRecords =[Select Id,Is_PreDO_Resubmitted__c ,StageName ,Sub_Stage__c,CPC_TVR_Task_Status__c,Application_Id__c  FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE];
                List<Document_Checklist__c> docCheckListRec =[Select Id,Loan__c,SPDC_Entry_Checker_Status__c From Document_Checklist__c Where Loan__r.Application_Id__c like: TEST_APP_ID_LIKE];
                docCheckListRec[0].SPDC_Entry_Checker_Status__c =GlobalConstants.SEND_BACK_ACTION;
                Update docCheckListRec;
                caseRec =CaseService.getEntryCaseRec(loanRecords[0], docCheckListRec[0], caseRecordTypeId);
                Assert.areEqual(caseRec.Status,'In Queue');
            }
        }
     /**
    * @description Method to test getLatestCaseOwner
    * 
    **/
    @IsTest
    public static void getLatestCaseOwnerTest(){
        User UserRec =[Select Id,Name From User Where isActive = true LIMIT 1];
        System.runAs(UserRec) {
            Opportunity loanApplicationrec =[Select Id,Is_PreDO_Resubmitted__c ,StageName ,Sub_Stage__c  FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
            User uRec =CaseService.getLatestCaseOwner(loanApplicationrec.Id,'TVR');
            Assert.areEqual(uRec,null);
        }
    }
    /**
    * @description Method to test getApplicationRelatedLatestCase
    * 
    **/
    @IsTest
    public static void testGetApplicationRelatedLatestCase(){
        User UserRec =[Select Id,Name From User Where UserName Like '%test@test%' AND isActive = true LIMIT 1];
        System.runAs(UserRec) {
            Opportunity loanApplicationrec =[Select Id,Is_PreDO_Resubmitted__c ,StageName ,Sub_Stage__c  FROM Opportunity  Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
            Set<String> caseTypeSet =new Set<String>{'Sent Back', 'Completed', 'Closed'};
            Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case caseRec = CaseService.getApplicationRelatedLatestCase(loanApplicationrec.Id, caseRecordTypeId, caseTypeSet, 'TVR');
            
            Assert.isTrue(caseRec!=null,'Case should not be blank');
        }
    }
}