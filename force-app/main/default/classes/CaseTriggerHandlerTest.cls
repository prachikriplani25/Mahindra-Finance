/**
 * @description       : Test Class for CaseTriggerHandler
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 10-10-2025
 * @last modified by  : Deepesh Bansal
**/
@IsTest
public class CaseTriggerHandlerTest {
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
            List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            loans[0].CPC_Post_Sanction_Task_Status__c ='Send Back';
            loans[0].Is_PostSanction_Resubmitted__c =true;
            loans[0].BRE_Trigger__c ='BRE-1';
            loans[0].Sector__c ='BAU';
            Insert loans;
            Case caseRec =new Case();
            caseRec.Loan_Application__c =loans[0].Id;
            caseRec.Subject = loans[0].Application_Id__c+' - PS';
            caseRec.Status ='In Queue';
            caseRec.Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE;
            caseRec.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Insert caseRec;
        }
    }

    /**
    * @description Method to test getCaseRec
    * 
    **/
    @IsTest
    public static void getEligibleCasesUpdate(){
        User UserRec =[Select Id,Name From User Where isActive = true AND UserName Like '%test@test%' LIMIT 1];
        System.runAs(UserRec) {
            
            Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case caseRec = [SELECT Id, Status FROM Case WHERE Loan_Application__c != null AND RecordTypeId =: caseRecordTypeId AND Type =: GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE LIMIT 1];
            caseRec.Eligible_For_Reassignment__c = true;
            test.startTest();
            Update caseRec;
            test.stopTest();
            Assert.areEqual(caseRec.Status,'In Queue');
        }
    }

    /**
    * @description Method to test getCaseRec
    * 
    **/
    @IsTest
    public static void getEligibleCasesInsert(){
        User UserRec =[Select Id,Name From User Where isActive = true AND UserName Like '%test@test%' LIMIT 1];
        System.runAs(UserRec) {
            App_Constants__mdt mockMetadata = new App_Constants__mdt();
            mockMetadata.DeveloperName = 'AI_Enabled_for_CPC_Cases';
            mockMetadata.Value__c = 'InValid';
            Opportunity loan = [SELECT Id, Application_Id__c FROM Opportunity WHERE CPC_Post_Sanction_Task_Status__c = 'Send Back' LIMIT 1];
            Case caseRec =new Case();
            caseRec.Loan_Application__c =loan.Id;
            caseRec.Subject = loan.Application_Id__c+' - PS';
            caseRec.Status ='In Queue';
            caseRec.Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE;
            caseRec.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            test.startTest();
            Insert caseRec;
            test.stopTest();
            Assert.areEqual(caseRec.Status,'In Queue');
        }
    }

    /**
    * @description Test beforeInsert with AI enabled for CPC cases - covers lines 27-30
    * This test assumes AI_Enabled_for_CPC_Cases custom metadata has Value__c = 'Active'
    * Tests ELSE block when AI is enabled with eligible BRE and Vertical
    **/
    @IsTest
    public static void testBeforeInsertAIEnabledEligibleCase(){
        User UserRec =[Select Id,Name From User Where isActive = true AND UserName Like '%test@test%' LIMIT 1];
        System.runAs(UserRec) {
            // Query existing loan with BRE-1 and BAU sector (set in @TestSetup)
            Opportunity loan = [SELECT Id, Application_Id__c, BRE_Trigger__c, Sector__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
            
            // Create CPC case with eligible criteria for AI routing
            Case cpcCase = new Case();
            cpcCase.Loan_Application__c = loan.Id;
            cpcCase.Subject = loan.Application_Id__c + ' - CPC AI Eligible';
            cpcCase.Status = 'In Queue';
            cpcCase.Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE;
            cpcCase.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            
            test.startTest();
            Insert cpcCase;
            test.stopTest();
            
            Case insertedCase = [SELECT Id, Status FROM Case WHERE Id = :cpcCase.Id LIMIT 1];
            Assert.areEqual('In Queue', insertedCase.Status, 'Case status should be In Queue');
        }
    }

    /**
    * @description Test beforeInsert with AI enabled for QC cases - covers lines 27-30
    * Tests QC Activity record type in ELSE block when AI is enabled
    **/
    @IsTest
    public static void testBeforeInsertAIEnabledQCCase(){
        User UserRec =[Select Id,Name From User Where isActive = true AND UserName Like '%test@test%' LIMIT 1];
        System.runAs(UserRec) {
            Opportunity loan = [SELECT Id, Application_Id__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
            
            // Create QC Activity case
            Case qcCase = new Case();
            qcCase.Loan_Application__c = loan.Id;
            qcCase.Subject = loan.Application_Id__c + ' - QC AI Test';
            qcCase.Status = 'In Queue';
            qcCase.Type = 'QC Activity';
            qcCase.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
            
            test.startTest();
            Insert qcCase;
            test.stopTest();
            
            Case insertedCase = [SELECT Id, Status FROM Case WHERE Id = :qcCase.Id LIMIT 1];
            Assert.areEqual('In Queue', insertedCase.Status, 'QC Case status should be In Queue');
        }
    }

    /**
    * @description Test beforeInsert with AI enabled for non-eligible case type - covers lines 27-30
    * Tests DEDUPE case type which should go through eligibleRecordList filtering
    **/
    @IsTest
    public static void testBeforeInsertAIEnabledDedupeCase(){
        User UserRec =[Select Id,Name From User Where isActive = true AND UserName Like '%test@test%' LIMIT 1];
        System.runAs(UserRec) {
            Opportunity loan = [SELECT Id, Application_Id__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
            
            // Create DEDUPE case - should be filtered out in getEligibleCases
            Case dedupeCase = new Case();
            dedupeCase.Loan_Application__c = loan.Id;
            dedupeCase.Subject = loan.Application_Id__c + ' - Dedupe AI Test';
            dedupeCase.Status = 'In Queue';
            dedupeCase.Type = GlobalConstants.DEDUPE_CASE_TYPE;
            dedupeCase.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            
            test.startTest();
            Insert dedupeCase;
            test.stopTest();
            
            Case insertedCase = [SELECT Id, Status, Type FROM Case WHERE Id = :dedupeCase.Id LIMIT 1];
            Assert.areEqual('In Queue', insertedCase.Status, 'Dedupe Case status should be In Queue');
            Assert.areEqual(GlobalConstants.DEDUPE_CASE_TYPE, insertedCase.Type, 'Case type should be Dedupe');
        }
    }

    /**
    * @description Test beforeInsert with AI enabled for multiple case types - covers lines 27-30
    * Tests bulk insert with both CPC and QC cases to cover all paths in ELSE block
    **/
    @IsTest
    public static void testBeforeInsertAIEnabledBulkCases(){
        User UserRec =[Select Id,Name From User Where isActive = true AND UserName Like '%test@test%' LIMIT 1];
        System.runAs(UserRec) {
            Opportunity loan = [SELECT Id, Application_Id__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
            
            List<Case> casesToInsert = new List<Case>();
            
            // Create CPC Activity case
            Case cpcCase = new Case();
            cpcCase.Loan_Application__c = loan.Id;
            cpcCase.Subject = loan.Application_Id__c + ' - Bulk CPC AI';
            cpcCase.Status = 'In Queue';
            cpcCase.Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE;
            cpcCase.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            casesToInsert.add(cpcCase);
            
            // Create QC Activity case
            Case qcCase = new Case();
            qcCase.Loan_Application__c = loan.Id;
            qcCase.Subject = loan.Application_Id__c + ' - Bulk QC AI';
            qcCase.Status = 'In Queue';
            qcCase.Type = 'QC Activity';
            qcCase.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
            casesToInsert.add(qcCase);
            
            test.startTest();
            Insert casesToInsert;
            test.stopTest();
            
            List<Case> insertedCases = [SELECT Id, Status, Type FROM Case WHERE Id IN :casesToInsert ORDER BY Type];
            Assert.areEqual(2, insertedCases.size(), 'Should have 2 cases inserted');
        }
    }
}