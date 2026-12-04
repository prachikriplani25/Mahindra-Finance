@IsTest
private class DocumentChecklistStatusBatchTest {

    @IsTest
    static void updatesChecklistStatusAndDescription() {
        // Test data
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        Insert loans;

         Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Combined Document';
        objDocMaster.Document_Id__c = 'DM-00000058';
        objDocMaster.related_To__c = 'Loan Application';
        objDocMaster.VF_PageName__c = NULL;
        objDocMaster.Is_System_Generated__c = TRUE;
        objDocMaster.Active__c = TRUE;
        Insert objDocMaster;

        
        Document_Checklist__c dc = new Document_Checklist__c(
            Loan__c = loans[0].Id,
            Document_Generation_Status__c = 'Initiated',
            Integration_Stage_Message__c = null,
            Document_Master__c = objDocMaster.Id
        );
        insert dc;

        Test.startTest();
        Id jobId = Database.executeBatch(new DocumentChecklistStatusBatch(' Document_Generation_Status__c = \'Initiated\''));
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Batch job id should be returned');

        Document_Checklist__c refreshed = [
            SELECT Document_Generation_Status__c, Integration_Stage_Message__c
            FROM Document_Checklist__c
            WHERE Id = :dc.Id
        ];
        System.assertEquals('Not Initiated', refreshed.Document_Generation_Status__c, 'Status should be updated');
        
    }
    
     @IsTest
    static void updatesChecklistStatusAndDescription2() {
        // Test data
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        Insert loans;

         Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Combined Document';
        objDocMaster.Document_Id__c = 'DM-00000058';
        objDocMaster.related_To__c = 'Loan Application';
        objDocMaster.VF_PageName__c = NULL;
        objDocMaster.Is_System_Generated__c = TRUE;
        objDocMaster.Active__c = TRUE;
        Insert objDocMaster;

        
        Document_Checklist__c dc = new Document_Checklist__c(
            Loan__c = loans[0].Id,
            Document_Generation_Status__c = 'Initiated',
            Integration_Stage_Message__c = null,
            Document_Master__c = objDocMaster.Id
        );
        insert dc;

        Test.startTest();
        Id jobId = Database.executeBatch(new DocumentChecklistStatusBatch(' Document_Generation_Status__c = \'Initiated\'', true));
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Batch job id should be returned');

      
        
    }
}