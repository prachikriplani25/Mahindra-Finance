/**
** @author        Abdul
** @date          18/07/2023
** @description   This is a test class for TATGenericHelper
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            18/07/2023    UDBTEY-1805    Initial Version
**
*/
@isTest
public with sharing class TATGenericHelpertTest {

    private static final String TEST_APP_ID_LIKE = 'APPLOS2023%';
   
        /*****************************
    * @description Method to to setup data 
    */
        
    @testSetup
    public static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
    }
    /*****************************
    * @description Method to test the update scenario 
    */
    @isTest
    public static void testUpdateTAT(){
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Opportunity opprt = [SELECT Id,StageName From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        opprt.StageName = 'KYC';
        Test.startTest();
        System.runAs(testUser) {
            Update opprt;
        }
        List<Loan_TAT__c> loanTats = [SELECT Id From Loan_TAT__c Where Loan__c=:opprt.Id];
        System.assertEquals(2, loanTats.size());
    }
     /*****************************
    * @description Method to test the update scenario 
    */
    @isTest
    public static void testUpdateTATWithBranchState(){
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        Opportunity opprt = [SELECT Id,StageName From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Branch__c branch = [SELECT Id,Branch_State__c From Branch__c WHERE Branch_Code__c = 'BAN0' LIMIT 1];
        branch.Branch_State__c = 'Maharashtra';
        update branch;
        
        opprt.StageName = 'KYC';
        Test.startTest();
        System.runAs(testUser) {
            Update opprt;
        }
        List<Loan_TAT__c> loanTats = [SELECT Id From Loan_TAT__c Where Loan__c=:opprt.Id];
        System.assertEquals(2, loanTats.size());
    }
}