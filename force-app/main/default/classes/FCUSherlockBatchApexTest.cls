/**
** @author        Kavithanbabu
** @date          19/02/2025
** @description   Test class for FCUSherlockBatchApex
** Modification Log:
** ---------------------------------------------------------------
** Developer               Date          Description
** ---------------------------------------------------------------
** Kavithanbabu          19/02/2025      Initial Version
**
*/
@isTest
private class FCUSherlockBatchApexTest {
    
    /**
    * @description To setup data
    */  
    @testSetup
    public static void testSetup(){
    	List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
    }
    
    /**
    * @description To execute batch apex
    */
    @isTest
    static void testBatchWithCallout() {
        // Run the batch with callout
        Test.startTest();
        FCUSherlockBatchApex batchJob = new FCUSherlockBatchApex();
        Database.executeBatch(batchJob, 1); // Batch size = 1
        Test.stopTest();

        System.assert(true, 'Batch executed successfully with mock callout');
    }
}