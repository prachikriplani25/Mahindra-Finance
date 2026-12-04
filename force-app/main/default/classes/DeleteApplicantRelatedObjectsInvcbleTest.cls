/**
** @author        Abdul Hussain
** @date         
** @description   Test class for DeleteApplicantRelatedObjectsInvocable
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer              			 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain                    12/08/2024     	 MT-1218   		 Initial Version
*/
@isTest
public with sharing class DeleteApplicantRelatedObjectsInvcbleTest {
    @testSetup
     /********************************************************
    * @description To created test data
    */ 
    public static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        loanapplicant[0].Applicant_Type__c = 'Co-Applicant';
        Insert loanapplicant;

        Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
        objIntChecklist.Is_Latest__c = true;
        objIntChecklist.Reference_ID__c = '12344';
        objIntChecklist.Applicant__c =loanapplicant[0].Id;
        Insert objIntChecklist;

        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
    }

    /*
    @description : To test  delete applicant and its related objects
    ***/
     @isTest
    public static void testDeleteApplicantRelatedRecords(){
        Opportunity loanApplication = [SELECT Id From Opportunity Limit 1];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c,Is_Active__c From Applicant__c where Loan__c =: loanApplication.Id ];
        System.runas(objSysAdminUser){
            applicantRecord[0].Is_Active__c = false;
            Update as System applicantRecord;
            List<Integration_Checklist__c> intgChecklistRecords = [SELECT Id From Integration_Checklist__c WHERE Applicant__c=:applicantRecord[0].Id ];
            applicantRecord = [SELECT Id,Applicant_Id__c,Is_Active__c From Applicant__c where Loan__c =: loanApplication.Id ];
           
            System.assertEquals(0, applicantRecord.size(), 'Applicant records should be deleted');
            System.assertEquals(0, intgChecklistRecords.size(), 'Integration checklist records should be deleted');
        }
    }


}