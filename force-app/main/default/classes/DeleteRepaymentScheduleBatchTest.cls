@isTest
public class DeleteRepaymentScheduleBatchTest {
    
    @isTest
    static void testDeleteRepaymentScheduleBatch() {
        // Step 1: Setup test data
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.DO_Issuance_Date__c = System.today()+ 2;
        opp.Secondary_Lead_Source_Code_Name__c ='Test Lead';
        opp.Repayment_Mode__c ='ACH';
        opp.Sector__c ='BFE';
        opp.Contract_Type__c ='New';
        Insert opp;
        Id repaymentRecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        Insert applicantRD;
        List<Repayment_Schedule__c> repaymentSchedules = new List<Repayment_Schedule__c>();
        for (Integer i = 0; i < 10; i++) {
            repaymentSchedules.add(new Repayment_Schedule__c(
                Installment_Number__c =i,
                Interest_Amount__c =100,
                Date__c =system.today(),
                Amount__c =10000,
                Repayment_Detail__c =applicantRD[0].Id,
                Is_Active__c = false // Setting Is_Active__c as false to be picked up by the batch
            ));
        }
        
        insert repaymentSchedules; // Insert the records to the database
        
        // Step 2: Start the batch job
        DeleteRepaymentScheduleBatch batch = new DeleteRepaymentScheduleBatch();
        Test.startTest();
        // Run the batch job with scope size 200 (default scope size in batch)
        Database.executeBatch(batch, 200); 
        Test.stopTest();
        
        // Step 3: Verify the results
        // All Repayment_Schedule__c records should be deleted
        List<Repayment_Schedule__c> deletedRepayments = [SELECT Id FROM Repayment_Schedule__c WHERE CreatedDate = TODAY ];
        System.assertEquals(0, deletedRepayments.size(), 'All Repayment_Schedule__c records should be deleted');
    }
}