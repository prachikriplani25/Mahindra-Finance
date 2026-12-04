/**========================================================================================
* @name CPCSendbackRemarksBatch
* @description Test class for CPCSendbackRemarksBatch
* @date [13/12/2023]
* @author Sachin Badgujar 
===========================================================================================*/
@isTest
public class CPCSendbackRemarksBatchTest {
/*====================================================================================
Method Name: testBatchExecution
Author Name: Sachin Badgujar 
Description: To test the execution of the schedule class
===========================================================================================*/  
    @isTest
    static void testBatchExecution() {
        // Test data setup
        // Create test opportunities
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Are_Sendback_Remarks_Staged__c = false;
        oppList[0].BE_Code__c = 'abmID1';
        oppList[0].Loan_Account_Number__c = 'LAN002';
        oppList[0].application_id__c = 'APP14242424';
        oppList[0].Margin_Amount_Details_CPCRemarks__c = 'OpRemark1';
        oppList[0].Cash_Flow_Details_CPCRemarks__c = 'OpRemark2';
        oppList[0].Documents_CPCRemarks__c = 'OpRemark3';
        insert oppList;
        
        List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id );
        insert lstApplicant;
 Schema.DescribeSObjectResult recordTypes = Applicant__c.SObjectType.getDescribe();
        Map<String,Id> applicantRecordTypes = new Map<String,Id>();
        
        for(Schema.RecordTypeInfo recordType : recordTypes.getRecordTypeInfos()){
            applicantRecordTypes.put(recordType.getName(),recordType.getRecordTypeId());
        }
        // Create Applicant record
        List<Applicant__c> applicantRecord = TestDataFactory.createLoanApplicant(3,oppList[0].id);
        applicantRecord[0].Address_Details_CPCRemarks__c = 'Address Remark';
        applicantRecord[0].Basic_Customer_Profile_CPCRemarks__c = 'Basic Remark';
        applicantRecord[0].KYC_Details_CPCRemarks__c = 'KYC Remark';
        applicantRecord[0].Personal_Details_CPCRemarks__c = 'Personal Remark';
        applicantRecord[0].PrioritySector_Landing_Detail_CPCRemarks__c = 'PrioritySector Remark';
        applicantRecord[0].Documents_CPCRemarks__c = 'Documents Remark';
         applicantRecord[1].Address_Details_CPCRemarks__c = 'Address Remark';
        applicantRecord[1].Basic_Customer_Profile_CPCRemarks__c = 'Basic Remark';
        applicantRecord[1].KYC_Details_CPCRemarks__c = 'KYC Remark';
        applicantRecord[1].Personal_Details_CPCRemarks__c = 'Personal Remark';
        applicantRecord[1].PrioritySector_Landing_Detail_CPCRemarks__c = 'PrioritySector Remark';
        applicantRecord[1].Documents_CPCRemarks__c = 'Documents Remark'; 
        applicantRecord[2].Address_Details_CPCRemarks__c = 'Address Remark';
        applicantRecord[2].Basic_Customer_Profile_CPCRemarks__c = 'Basic Remark';
        applicantRecord[2].KYC_Details_CPCRemarks__c = 'KYC Remark';
        applicantRecord[2].Personal_Details_CPCRemarks__c = 'Personal Remark';
        applicantRecord[2].PrioritySector_Landing_Detail_CPCRemarks__c = 'PrioritySector Remark';
        applicantRecord[2].Documents_CPCRemarks__c = 'Documents Remark';
    	applicantRecord[0].Applicant_Type__c = 'Applicant';
        applicantRecord[1].Applicant_Type__c = 'Co-Applicant';
        applicantRecord[1].Party_Relationship__c = 'Partner';
        applicantRecord[2].Applicant_Type__c = 'Guarantor';
        applicantRecord[2].Party_Relationship__c = 'Partner';
        applicantRecord[2].Consider_for_Financial_Eligibility__c = false;   
        applicantRecord[0].RecordTypeId = applicantRecordTypes.get(GlobalConstants.APPLICANT);
        applicantRecord[1].RecordTypeId = applicantRecordTypes.get(GlobalConstants.CO_APPLICANT);
        applicantRecord[2].RecordTypeId = applicantRecordTypes.get(GlobalConstants.GUARANTOR);

        insert applicantRecord;

        List<Document_Master__c> lstDocMaster = TestDataFactory.createDocumentMasters(1);
        lstDocMaster[0].Document_Name__c = 'Delivery Order';
        lstDocMaster[0].Active__c = true;
        insert lstDocMaster;
        
         List<Document_Checklist__c> lstDocChecklistDel = TestDataFactory.createDocumentChecklist(1,applicantRecord[0].Id,lstDocMaster[0].Id);
        lstDocChecklistDel[0].DMS_Identifier__c = '789009';
        lstDocChecklistDel[0].Loan__c = oppList[0].Id;
        lstDocChecklistDel[0].Document_Master__c = lstDocMaster[0].Id;
        insert lstDocChecklistDel;
      
        oppList[0].StageName = 'DO Issuance';
        oppList[0].Sub_Stage__c = 'DO Generation';
    
        update oppList;
        // Create test deviations conditions
        Deviations_Conditions__c devConRecord = new Deviations_Conditions__c();
        devConRecord.Loan__c = oppList[0].id;
        devConRecord.Sanctioned_Conditions_Detail_CPCRemarks__c = 'Sanctioned Remark';
        insert devConRecord;
        
        // Create Loan Asset record
        List<Loan_Asset__c> loanAssetRecord = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecord[0].Loan__c = oppList[0].id;
        loanAssetRecord[0].LoanAsset_Details_CPCRemarks__c = 'LoanAsset Remark';
        insert loanAssetRecord;

       
        // Create Add On Product record
        List<Add_On_Product__c> addOnRecord = TestDataFactory.createAddOnRecords(1,oppList[0].id,applicantRecord[0].id);
        addOnRecord[0].AddOn_Product_Details_CPCRemarks__c = 'AddOn Remark';
        insert addOnRecord;
        
        // Create Viability Template record
        List<Viability_Template__c> viaTempRecord = TestDataFactory.createAgrViabilityTemplate(1,applicantRecord[0].id);
        viaTempRecord[0].Employment_Income_Details_CPCRemarks__c = 'Employment Remark';
        insert viaTempRecord;
        
        // Create Banking Detail record
        List<Banking_Detail__c> banDetRecord = TestDataFactory.createBankingDetail(1,applicantRecord[0].id);
        banDetRecord[0].Banking_Details_CPCRemarks__c = 'Banking Remark';
        insert banDetRecord;
        
        // Start the batch job
        Test.startTest();
        CPCSendbackRemarksBatch batch = new CPCSendbackRemarksBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // Verify the results
        // Query and assert the CPC_Sendback_Remarks_Staging__c records created during batch execution
        List<CPC_Sendback_Remarks_Staging__c> stagingRecords = [SELECT Id FROM CPC_Sendback_Remarks_Staging__c WHERE CreatedDate = TODAY];
        System.assertEquals(stagingRecords.size(), 1, 'Unexpected number of staging records created.');

        // Query and assert that the Are_Sendback_Remarks_Staged__c field is set to true on the relevant Opportunity records
        List<Opportunity> updatedOpportunities = [SELECT Id, Are_Sendback_Remarks_Staged__c FROM Opportunity WHERE Id IN :oppList];
        for (Opportunity opp : updatedOpportunities) {
            System.assertEquals(true, opp.Are_Sendback_Remarks_Staged__c, 'Are_Sendback_Remarks_Staged__c not set to true.');
        }  
    }
    
     @isTest
    static void testScheduler() {
        // Create a test user with the 'CPC Executive' role
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'Standard User']; 
        UserRole role = [SELECT Id FROM UserRole WHERE Name = 'CPC Executive' LIMIT 1];
        //User Data
        User testUser = new User(
            ProfileId = profile.Id,
            UserRoleId = role.Id,
            Username = 'test'+DateTime.now().getTime()+'@test.com',
            Email = 'testuser@example.com',
            Alias = 'tuser',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            FirstName = 'Test',
            LastName = 'User',
            SAP_ID__c='1233',//dtt
            IsActive = true
        );
        insert testUser;
        
        // Schedule the job
        Test.startTest();
        CPCSendbackRemarksBatch scheduler = new CPCSendbackRemarksBatch();
        String jobId = System.schedule('CPCSendbackRemarksBatch', '0 0 * * * ?', scheduler);
        Test.stopTest();
        // Assert that the job has been scheduled
        System.assertEquals(1, [SELECT count() FROM CronTrigger WHERE Id = :jobId]);
    }
}