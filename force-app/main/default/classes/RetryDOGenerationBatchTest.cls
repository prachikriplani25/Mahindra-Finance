@isTest
public class RetryDOGenerationBatchTest {

    @testSetup
    static void setup() {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>{
            TestDataFactory.assignPermissionSet('FOS_Integration_User_Additional_Permission', testUser.Id)
        };
        insert permissionList;
        System.runAs(testUser){
            List<Branch__c> branchList = TestDataFactory.createBranch(1);
            insert branchList;
            setupDoGenerationData(branchList[0].Id);
        }
    }
    
    private static User getTestUser(){
        return [Select Id, Name From User Where Email = 'test@test.com' and lastName = 'user' LIMIT 1];
    }
    
    private static Opportunity setupDoGenerationData(Id branchId){
        // Document master and checklist
        Document_Master__c docMaster = new Document_Master__c();
        docMaster.Document_Name__c = GlobalConstants.DELIVERY_ORDER;
        docMaster.Document_Id__c = 'DM-000000234';
        docMaster.Active__c = true;
        insert docMaster;
		        
        List<Opportunity> loanApplicationList = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplicationList[0];
        opp.DO_Number__c = Long.valueOf('1002023102700001');
        opp.Loan_Account_Number__c = 'LAN001';
        opp.Margin_Amount__c = 1000;
        opp.Branch__c = branchId;
        opp.Disbursement_Type__c = 'Regular';
        opp.Lead_Source_Type__c = '98';
        opp.StageName = GlobalConstants.DO_ISSUANCE;
        opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
        opp.Sanctioned_Loan_Amount__c = 10000;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        insert opp;
        
        // Applicant and address
        List<Applicant__c> applicantList = TestDataFactory.createLoanApplicant(1, opp.Id);
        applicantList[0].Applicant_Type__c = 'Applicant';
        applicantList[0].Father_Name__c = 'Mr. Ramesh Kumar';
        applicantList[0].Spouse_Name__c = null;
        applicantList[0].Consider_for_Financial_Eligibility__c = true;
        applicantList[0].PSL_Category__c = 'Agriculture - With Land Holding';
        applicantList[0].Agriculture_Category__c = 'Farmer (Own Land)';
        applicantList[0].Landholding__c = 'Above 5 Acre (2 ha)';
        insert applicantList;
        
        List<Address__c> addressList = TestDataFactory.createLoanApplicantAdd(1, applicantList[0].Id);
        addressList[0].Address_Type__c = 'Current';
        insert addressList;
        
        // Dealer and location
        List<Account> dealerList = TestDataFactory.createAccountRecords(1);
        insert dealerList;
        
        Dealer_Location__c dealerLocation = new Dealer_Location__c();
        dealerLocation.Name = 'DL-00000002';
        dealerLocation.Dealer__c = dealerList[0].Id;
        dealerLocation.Dealer_Location_Code__c = 'DL-00000002';
        dealerLocation.Branch__c = opp.Branch__c;
        insert dealerLocation;
        
        // Loan asset
        List<Loan_Asset__c> loanAssetList = TestDataFactory.createloanAssetRecords(1);
        loanAssetList[0].Loan__c = opp.Id;
        loanAssetList[0].Add_on_Asset_Requirement__c = 'Yes';
        loanAssetList[0].Dealer_Broker_Name__c = dealerList[0].Id;
        loanAssetList[0].Dealer_Location__c = dealerLocation.Id;
        insert loanAssetList;
        
        // Add-on product
        List<Add_On_Product__c> addOnProducts = TestDataFactory.createAddOnRecords(1, opp.Id, applicantList[0].Id);
        addOnProducts[0].Add_On_Product_Type__c = 'Other';
        addOnProducts[0].Loan_Asset__c = loanAssetList[0].Id;
        addOnProducts[0].Add_On_Asset_Cost__c = 1000;
        addOnProducts[0].Add_on_Funding_Amount__c = 5000;
        addOnProducts[0].Loan__c = opp.Id;
        addOnProducts[0].Add_to_Loan__c = 'Yes';
        insert addOnProducts;
        
        Document_Checklist__c docChecklist = new Document_Checklist__c();
        docChecklist.Document_Name__c = GlobalConstants.DELIVERY_ORDER;
        docChecklist.Document_Master__c = docMaster.Id;
        docChecklist.Loan__c = opp.Id;
        docChecklist.Active__c = true;
        docChecklist.Content_Type__c = 'application/pdf';
        docChecklist.Document_Generation_Status__c = '';
        insert docChecklist;
        
        // Integration masters
        List<Integration_Master__c> integrationMasterList = new List<Integration_Master__c>();
        List<Integration_Master__c> dmsIntgMasterList = TestDataFactory.createIntegrationMasterAddDMS(1);
        dmsIntgMasterList[0].Is_Mocked_Response__c = false;
        
        Integration_Master__c esignMaster = new Integration_Master__c();
        esignMaster.Name = GlobalConstants.ESIGN_PDF_GENERATION_API;
        esignMaster.Http_Method__c = 'POST';
        esignMaster.End_Point_URL__c = 'callout:APIGee_Credentials/Esign/v1/generatePdfFromTemplate';
        esignMaster.Content_Type__c = 'application/json';
        esignMaster.Mock_Response__c = '{"status": "success"}';
        esignMaster.Is_Mocked_Response__c = false;
        esignMaster.Success_Code__c = 200;
        
        Integration_Master__c dDasMaster = new Integration_Master__c();
        dDasMaster.Name = GlobalConstants.DDAS_INTEGRATION_MASTER;
        dDasMaster.Http_Method__c = 'POST';
        dDasMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/insert';
        dDasMaster.Content_Type__c = 'application/json';
        dDasMaster.Mock_Response__c = '{"message": "success"}';
        dDasMaster.Is_Mocked_Response__c = true;
        dDasMaster.Success_Code__c = 200;
        
        Integration_Master__c qrUdoMaster = new Integration_Master__c();
        qrUdoMaster.Name = GlobalConstants.QR_UDO_API;
        qrUdoMaster.Http_Method__c = 'POST';
        qrUdoMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/QRUDOApi';
        qrUdoMaster.Content_Type__c = 'application/json';
        qrUdoMaster.Mock_Response__c = '{"status": "success","QRBase64" : "test"}';
        qrUdoMaster.Encryption_Key__c = 'test';
        qrUdoMaster.Is_Mocked_Response__c = true;
        qrUdoMaster.Success_Code__c = 200;
        
        integrationMasterList.addAll(dmsIntgMasterList);
        integrationMasterList.add(esignMaster);
        integrationMasterList.add(dDasMaster);
        integrationMasterList.add(qrUdoMaster);
        insert integrationMasterList;
        
        return opp;
    }
    
    @isTest
    static void testBatchExecution() {
        User uRec = getTestUser();
        System.runAs(uRec){
            Opportunity opp = [SELECT Id, Retry_LMS_Integration__c FROM Opportunity WHERE Retry_LMS_Integration__c = false LIMIT 1];
            opp.Retry_LMS_Integration__c = true;
            opp.Is_Do_Generation_Successful__c = true;
            opp.LMS_Integration_Status__c = 'Partial Update API Error';
            update opp;
            
            Test.startTest();
            Database.executeBatch(new RetryDOGenerationBatch(), 1);
            Test.stopTest();
            
            Opportunity updatedOpp = [SELECT Id, Retry_LMS_Integration__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertEquals(false, updatedOpp.Retry_LMS_Integration__c, 'Retry flag should be reset by batch');
        }
    }

    @isTest
    static void testExecuteDirectly() {
        User uRec = getTestUser();
        System.runAs(uRec){
            Opportunity opp = [SELECT Id, Retry_LMS_Integration__c FROM Opportunity WHERE Retry_LMS_Integration__c = false LIMIT 1];
            opp.Retry_LMS_Integration__c = true;
            opp.Is_Do_Generation_Successful__c = true;
            opp.LMS_Integration_Status__c = 'Partial Update API Error';
            update opp;

            RetryDOGenerationBatch batch = new RetryDOGenerationBatch();
            batch.execute(null, new List<Opportunity>{opp});

            Opportunity updatedOpp = [SELECT Id, Retry_LMS_Integration__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertEquals(false, updatedOpp.Retry_LMS_Integration__c, 'Retry flag should be reset by execute');
        }
    }
    
    @isTest
    static void testSchedulable() {
        User uRec = getTestUser();
        System.runAs(uRec){
            Test.startTest();
            String cronExp = '0 0 0 15 3 ? 2029';
            System.schedule('Test Retry DO Batch', cronExp, new RetryDOGenerationBatch());
            Test.stopTest();
        }
    }
}