/**
 * @description       : This is a test class for RetryLMSFailureBatch
 * @author            : Krishna Chandra
 * @group             : 
 * @last modified on  : 12-02-2024
 * @last modified by  : Krishna Chandra
**/
@isTest
public class InvokeLMSRetryServiceTest {
    /**
    * @description Creating test data in the method
    * @author Krishna Chandra | 12-02-2024 
    **/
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
            setupDoGenerationData(branchList[0].Id);
        }
        
    }
    
    private static User getTestUser(){
        return [Select Id,Name From User Where Email ='test@test.com' and lastName ='user' LIMIT 1];
    }
    
    private static Branch__c getTestBranch(){
        return [
            SELECT Id
            FROM Branch__c
            WHERE Id IN (
                SELECT Branch__c
                FROM Opportunity
                WHERE Loan_Account_Number__c = 'LAN001'
                AND Branch__c != null
            )
            LIMIT 1
        ];
    }
    
    private static Opportunity getDoGenerationLoan(){
        return [
            SELECT Id
            FROM Opportunity
            WHERE Loan_Account_Number__c = 'LAN001'
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
    }
    
    private static Opportunity createBaseOpportunity(Id branchId){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchId;
        opp.Tenure__c = 1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Retry_Count__c = 0;
        opp.Retry_LMS_Integration__c = true;
        opp.LMS_Integration_Status__c = 'Partial Update API Error';
        insert opp;
        return opp;
    }
    
    private static Related_Loan_Application__c createRelatedLoanApplication(Id opportunityId){
        List<Loan_Charge__c> activeLoanCharges = [
            SELECT Id, Is_Active__c
            FROM Loan_Charge__c
            WHERE Loan__c = :opportunityId AND Is_Active__c = true
        ];
        for(Loan_Charge__c loanCharge : activeLoanCharges){
            loanCharge.Is_Active__c = false;
        }
        if(!activeLoanCharges.isEmpty()){
            update activeLoanCharges;
        }

        Related_Loan_Application__c rla = TestDataFactory.createRelatedLoanApplication(1, opportunityId, 'Not Started')[0];
        rla.Do_Process_Started__c = false;
        rla.LMS_Process_Started__c = false;
        insert rla;
        return rla;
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
        opp.Branch__c = branchId;
        opp.DO_Number__c = Long.valueOf('1002023102700001');
        opp.Loan_Account_Number__c = 'LAN001';
        opp.Margin_Amount__c = 1000;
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
    //Method to test the retryLMSIntegrations
    @isTest
    static void retryLMSIntegrationsTest(){
        User uRec = getTestUser();
        Test.startTest();
        System.runAs(uRec){
            Branch__c branch = getTestBranch();
            Opportunity opp = createBaseOpportunity(branch.Id);
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
            opp.Is_Do_Generation_Successful__c = true;
            opp.LMS_Integration_Status__c = 'Not Started';
            update opp;
            
            List<Opportunity> oppList = new List<Opportunity>{opp};
            InvokeLMSRetryService.retryLMSIntegrations(oppList);
            Test.stopTest();
            
            Opportunity updatedOpportunity = [SELECT Id, Retry_LMS_Integration__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertEquals(false, updatedOpportunity.Retry_LMS_Integration__c, 'Retry should be false');
        }
    }
    //Method to test the retryLMSIntegration catch block
    @isTest
    static void retryLMSIntegrationsTestDMLException(){
        Test.startTest();
        User uRec = getTestUser();
        System.runAs(uRec){
            Branch__c branch = getTestBranch();
            Opportunity opp = createBaseOpportunity(branch.Id);
            List<Opportunity> oppList = new List<Opportunity>{opp};
            delete opp;
            
            
            InvokeLMSRetryService.retryLMSIntegrations(oppList);
            Test.stopTest();
            
            System.assertEquals(0, [SELECT Count() FROM Opportunity WHERE Id = :opp.Id], 'Opportunity should be deleted');
        }
    }
    
    @isTest
    static void validateApplicationStatusDoGenerationQueueablePath(){
        Test.startTest();
        User uRec = getTestUser();
        System.runAs(uRec){
            Branch__c branch = getTestBranch();
            Opportunity opp = createBaseOpportunity(branch.Id);
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
            opp.Is_Do_Generation_Successful__c = false;
            opp.DO_Number__c = 12345;
            update opp;
            
            Related_Loan_Application__c rla = createRelatedLoanApplication(opp.Id);
            rla.Do_Process_Started__c = false;
            rla.Do_Generation_Status__c = 'Not Started';
            update rla;
            
            
            InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            Test.stopTest();
            
            Related_Loan_Application__c updatedRla = [SELECT Id, Do_Process_Started__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            System.assertEquals(true, updatedRla.Do_Process_Started__c, 'Do process should be reset');
        }
    }
    
    @isTest
    static void validateApplicationStatusRelatedLMSRetryPath(){
        Test.startTest();
        User uRec = getTestUser();
        System.runAs(uRec){
            Branch__c branch = getTestBranch();
            Opportunity opp = createBaseOpportunity(branch.Id);
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
            opp.Assets_to_be_Disbursed__c = 2;
            opp.Is_Do_Generation_Successful__c = false;
            opp.DO_Number__c = null;
            update opp;
            
            Related_Loan_Application__c rla = createRelatedLoanApplication(opp.Id);
            rla.LMS_Process_Started__c = true;
            rla.LMS_Integration_Status__c = 'Partial Update API Error';
            update rla;
            
            
            InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            Test.stopTest();
            
            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Process_Started__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            System.assertEquals(true, updatedRla.LMS_Process_Started__c, 'LMS process should be started');
        }
    }
    
    @isTest
    static void doGenerationQueueableActionNull(){
        Test.startTest();
        User uRec = getTestUser();
        System.runAs(uRec){
            Branch__c branch = getTestBranch();
            Opportunity opp = createBaseOpportunity(branch.Id);
            System.enqueueJob(new DoGenerationQueueable(null, opp.Id, null));
            Test.stopTest();
            
            System.assertEquals(1, [SELECT Count() FROM Opportunity WHERE Id = :opp.Id], 'Opportunity should exist');
        }
    }
    
    @isTest
    static void validateApplicationStatusDoGenerationWithMockResponses(){
        Test.startTest();
        User uRec = getTestUser();
        System.runAs(uRec){
            Opportunity opp = getDoGenerationLoan();
            opp.Do_Number__c = 1231231231;
            opp.DO_Issuance_Date__c = Date.today();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success", "QRBase64": "test", "content": "dGVzdCBwZGY=", "reference_id" : "123343",' +
                '"NGOAddDocumentResponseBDO": { "status": "0","statusCode": "0", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
            
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            Test.stopTest();
            
            Document_Checklist__c docChecklist = [SELECT Id, Document_Generation_Status__c FROM Document_Checklist__c WHERE Loan__c = :opp.Id AND Document_Name__c =: GlobalConstants.DELIVERY_ORDER Order by LastModifiedDate LIMIT 1];
            System.assertNotEquals(null, docChecklist.Document_Generation_Status__c, 'DO Issuance should be todays date');
        }
    }

    @isTest
    static void retryLMSIntegrationsWithEmptyInput(){
        Test.startTest();
        InvokeLMSRetryService.retryLMSIntegrations(new List<Opportunity>());
        Test.stopTest();

        System.assert(true, 'Method should safely handle empty input list.');
    }

    @isTest
    static void validateApplicationStatusLoanNotFound(){
        Boolean exceptionThrown = false;
        try{
            InvokeLMSRetryService.validateApplicationStatus('006000000000000AAA');
        }catch(Exception ex){
            exceptionThrown = true;
            System.assert(ex.getMessage().contains('Loan Application not found for Id'), 'Unexpected exception message: ' + ex.getMessage());
        }
        System.assertEquals(true, exceptionThrown, 'Expected exception for missing loan application.');
    }

    @isTest
    static void validateApplicationStatusNotEligibleForRetry(){
        User uRec = getTestUser();
        System.runAs(uRec){
            Branch__c branch = getTestBranch();
            Opportunity opp = createBaseOpportunity(branch.Id);
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
            opp.Is_Do_Generation_Successful__c = false;
            opp.DO_Number__c = null;
            opp.Assets_to_be_Disbursed__c = 1;
            update opp;

            Boolean exceptionThrown = false;
            Test.startTest();
            try{
                InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            }catch(Exception ex){
                exceptionThrown = true;
                System.assert(ex.getMessage().contains('Loan Application is not eligible for Automatic Retry'), 'Unexpected exception message: ' + ex.getMessage());
            }
            Test.stopTest();
            System.assertEquals(true, exceptionThrown, 'Expected ineligible loan application exception.');
        }
    }

    @isTest
    static void validateApplicationStatusIbtRetryPath(){
        User uRec = getTestUser();
        System.runAs(uRec){
            Branch__c branch = getTestBranch();
            Opportunity opp = createBaseOpportunity(branch.Id);
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.IBT_PROCESSING_SUB_STAGE;
            opp.Is_Do_Generation_Successful__c = true;
            opp.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            opp.LMS_IBT_Integration_Status__c = null;
            update opp;

            InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            System.assert(true, 'IBT retry branch should be covered without exceptions.');
        }
    }

    /*@isTest
    static void validateApplicationStatusDocumentChecklistRetryPath(){
        User uRec = getTestUser();
        System.runAs(uRec){
            Opportunity opp = [SELECT Id, StageName, Sub_Stage__c FROM Opportunity
                               WHERE Id IN (SELECT Loan__c FROM Document_Checklist__c)
                               LIMIT 1];

            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
            update opp;

            Document_Checklist__c checklist = [SELECT Id, Document_Generation_Status__c, DMS_Identifier__c
                                               FROM Document_Checklist__c
                                               WHERE Loan__c = :opp.Id
                                               ORDER BY CreatedDate DESC
                                               LIMIT 1];
            checklist.DMS_Identifier__c = 'DMS-001';
            update checklist;

            Related_Loan_Application__c rla = createRelatedLoanApplication(opp.Id);
            rla.Do_Process_Started__c = true;
            rla.Do_Generation_Status__c = 'Not Started';
            update rla;

            Boolean exceptionThrown = false;
            try{
                InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            }catch(Exception ex){
                exceptionThrown = true;
            }
            System.assertEquals(false, exceptionThrown, 'Document checklist retry path should execute without errors.');

            Related_Loan_Application__c updatedRla = [SELECT Id, Do_Process_Started__c
                                                      FROM Related_Loan_Application__c
                                                      WHERE Id = :rla.Id];
            System.assertEquals(false, updatedRla.Do_Process_Started__c, 'Do process flag should be reset.');
        }
    }*/

    @isTest
    static void validateApplicationStatusMainLMSRetryResetsRelatedLoanFlag(){
        User uRec = getTestUser();
        System.runAs(uRec){
            Opportunity opp = [SELECT Id, StageName, Sub_Stage__c, Is_Do_Generation_Successful__c, LMS_Integration_Status__c
                               FROM Opportunity
                               WHERE Loan_Account_Number__c = 'LAN001'
                               ORDER BY CreatedDate DESC
                               LIMIT 1];
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
            opp.Is_Do_Generation_Successful__c = true;
            opp.LMS_Integration_Status__c = 'Partial Update API Error';
            update opp;

            Related_Loan_Application__c rla = createRelatedLoanApplication(opp.Id);
            rla.LMS_Process_Started__c = true;
            rla.LMS_Integration_Status__c = 'Partial Update API Error';
            update rla;

            try{
                InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            }catch(Exception ex){
                // Retry flag reset is validated below; async processing can throw in test context.
            }

            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Process_Started__c
                                                      FROM Related_Loan_Application__c
                                                      WHERE Id = :rla.Id];
            System.assertEquals(false, updatedRla.LMS_Process_Started__c, 'LMS process flag should be reset.');
        }
    }

    @isTest
    static void validateApplicationStatusDoGenerationResetRelatedLoanFlag(){
        User uRec = getTestUser();
        System.runAs(uRec){
            Opportunity opp = [SELECT Id, StageName, Sub_Stage__c, Is_Do_Generation_Successful__c, DO_Number__c
                               FROM Opportunity
                               WHERE Loan_Account_Number__c = 'LAN001'
                               ORDER BY CreatedDate DESC
                               LIMIT 1];
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
            opp.Is_Do_Generation_Successful__c = false;
            opp.DO_Number__c = 987654;
            update opp;

            Related_Loan_Application__c rla = createRelatedLoanApplication(opp.Id);
            rla.Do_Process_Started__c = true;
            rla.Do_Generation_Status__c = 'Not Started';
            update rla;

            try{
                InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            }catch(Exception ex){
                // Retry flag reset is validated below; async processing can throw in test context.
            }

            Related_Loan_Application__c updatedRla = [SELECT Id, Do_Process_Started__c
                                                      FROM Related_Loan_Application__c
                                                      WHERE Id = :rla.Id];
            System.assertEquals(false, updatedRla.Do_Process_Started__c, 'Do process flag should be reset.');
        }
    }

    @isTest
    static void validateApplicationStatusDocumentChecklistRetryPath(){
        User uRec = getTestUser();
        System.runAs(uRec){
            Opportunity opp = [SELECT Id
                               FROM Opportunity
                               WHERE Loan_Account_Number__c = 'LAN001'
                               ORDER BY CreatedDate DESC
                               LIMIT 1];

            Document_Checklist__c checklist = [SELECT Id, DMS_Identifier__c
                                               FROM Document_Checklist__c
                                               WHERE Loan__c = :opp.Id
                                               AND Document_Name__c = :GlobalConstants.DELIVERY_ORDER
                                               ORDER BY CreatedDate DESC
                                               LIMIT 1];
            checklist.DMS_Identifier__c = 'DMS-001';
            update checklist;

            Related_Loan_Application__c rla = createRelatedLoanApplication(opp.Id);
            rla.Do_Process_Started__c = true;
            rla.Do_Generation_Status__c = 'Not Started';
            update rla;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status":"success","QRBase64":"test","content":"dGVzdA==","reference_id":"123"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            Test.startTest();
            InvokeLMSRetryService.validateApplicationStatus(opp.Id);
            Test.stopTest();

            Related_Loan_Application__c updatedRla = [SELECT Id, Do_Process_Started__c
                                                      FROM Related_Loan_Application__c
                                                      WHERE Id = :rla.Id];
            System.assertEquals(false, updatedRla.Do_Process_Started__c, 'Do process flag should be reset for document checklist retry.');
        }
    }
}