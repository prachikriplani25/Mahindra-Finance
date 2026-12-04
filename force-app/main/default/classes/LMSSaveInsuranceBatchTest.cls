/**
 * @description       : This is a Test class for LMSSaveInsuranceBatch
 * @author            : Krishna Chandra
 * @group             : 
 * @last modified on  : 13-08-2025
 * @last modified by  : Krishna Chandra
**/
@isTest
public class LMSSaveInsuranceBatchTest {
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('FOS_Integration_User_Additional_Permission',testUser.Id));
        insert permissionList;
        System.runAs(testUser){
            List<Branch__c> branchList = TestDataFactory.createBranch(1);
            insert branchList;
            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
            Opportunity opp = loanApplication[0];
            opp.Branch__c = branchList[0].Id;
            opp.Tenure__c =1;
            opp.Requested_Loan_Amount__c = 2000000;
            opp.Retry_Count__c =0;
            opp.Retry_LMS_Integration__c =true;
            opp.PDD_Integration_Status__c ='Insurance API Error';
            opp.Sector__c ='BRE';
            opp.Contract_Type__c = 'External_Refinance';
            opp.StageName ='DO Issuance';
            opp.Sub_Stage__c ='DO Issued';
            opp.DO_Issuance_Date__c = System.today();
            opp.LMS_Integration_Status__c ='Create Instrument API successful';
            Insert opp;
        }
        
    }
     //Method to test the LMSSaveInsuranceBatch
    @isTest
    static void LMSSaveInsuranceBatchTest(){
        User uRec =[Select Id,Name From User Where Email ='test@test.com' and lastName ='user' LIMIT 1];
        System.runAs(uRec){
            Test.startTest();
            LMSSaveInsuranceBatch ba= new LMSSaveInsuranceBatch();
            Id jobid= Database.executeBatch(ba);
            Test.stopTest();
        }
    }
    //Method to test the LMSSaveInsuranceBatchSchedulable
    @isTest 
    static void testScheduledExecution() {
        User uRec =[Select Id,Name From User Where Email ='test@test.com' and lastName ='user' LIMIT 1];
        System.runAs(uRec){
        Test.startTest();
        // Schedule the batch by calling the schedulable execute method
        LMSSaveInsuranceBatch scheduler = new LMSSaveInsuranceBatch();
        scheduler.execute(null); // Passing null for SchedulableContext in test
        Opportunity opp =[Select Id, PDD_Integration_Status__c FROM Opportunity LIMIT 1 ];
        Assert.areEqual('Insurance API Error', opp.PDD_Integration_Status__c); 
        Test.stopTest();
        }
    }
}