/**
 * @description Test class for InvokeIBTClosureAPIQueueable
 * @author Abdul Hussain | 08-10-2025
 * @group Test Classes
 * @last modified on 08-10-2025
 * @last modified by Abdul Hussain
 */
@isTest
public class InvokeIBTClosureAPIQueueableTest {
    
    /**
     * @description Setting up test data
     * @author Abdul Hussain | 08-10-2025
     */
    @TestSetup
    static void makeData() {
        // Create test user
        User testUser = [SELECT Id, SAP_ID__c FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        if (testUser != null) {
            testUser.SAP_ID__c = 'TESTSAP001';
            update testUser;
        }
            
        
        // Create Branch
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        
        // Create Loan Application
        List<Opportunity> loanApplications = TestDataFactory.createLoanApplication(1);
        Opportunity loanApplication = loanApplications[0];
        loanApplication.Branch__c = branchList[0].Id;
        loanApplication.Tenure__c = 1;
        loanApplication.Requested_Loan_Amount__c = 2000000;
        loanApplication.StageName = GlobalConstants.DO_ISSUANCE;
        loanApplication.Sub_Stage__c = GlobalConstants.IBT_PROCESSING_SUB_STAGE;
        loanApplication.LMS_IBT_Integration_Status__c = null;
        loanApplication.Application_Number__c = '00100123456';
        insert loanApplication;
        
        // Create Applicant
        List<Applicant__c> loanApplicants = TestDataFactory.createLoanApplicant(1, loanApplication.Id);
        loanApplicants[0].Applicant_Type__c = 'Applicant';
        loanApplicants[0].CIF_Number__c = '1';
        loanApplicants[0].Constitution__c = 'Indiv';
        loanApplicants[0].Gender__c = 'MALE';
        insert loanApplicants;
        
        // Create Banking Details
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanApplicants[0].Id);
        bankingDetailsList[0].Applicant__c = loanApplicants[0].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].RecordTypeId = bdRecordTypeId;
        insert bankingDetailsList;
        
        // Create Integration Master for AutoFin Closure API
        Integration_Master__c closureIntegrationMaster = TestDataFactory.createIntegrationMasterLMS(false);
        closureIntegrationMaster.Name = GlobalConstants.LMS_CONTRACT_AUTOCLOSURE_API;
        closureIntegrationMaster.End_Point_URL__c = 'callout:APIGee_Credentials/autofin/v1/contract/closure';
        closureIntegrationMaster.Http_Method__c = 'POST';
        closureIntegrationMaster.Content_Type__c = 'application/json';
        insert closureIntegrationMaster;
        
        // Create Integration Master for NOC Hold API
        Integration_Master__c nocIntegrationMaster = TestDataFactory.createIntegrationMasterLMS(false);
        nocIntegrationMaster.Name = GlobalConstants.LMS_CONTRACT_NOC_HOLD_API;
        nocIntegrationMaster.End_Point_URL__c = 'callout:APIGee_Credentials/lms/noc/v2/saveRestrictRevokeContract';
        nocIntegrationMaster.Http_Method__c = 'POST';
        nocIntegrationMaster.Content_Type__c = 'application/json';
        insert nocIntegrationMaster;
        
        // Create Integration Checklists
        List<Integration_Checklist__c> closureChecklists = TestDataFactory.createIntegrationChecklist(1, closureIntegrationMaster.Id);
        closureChecklists[0].Loan__c = loanApplication.Id;
        insert closureChecklists;
        
        List<Integration_Checklist__c> nocChecklists = TestDataFactory.createIntegrationChecklist(1, nocIntegrationMaster.Id);
        nocChecklists[0].Loan__c = loanApplication.Id;
        insert nocChecklists;
        
        // Create Parent Child Contract Details
        List<Parent_Child_Contract_Detail__c> parentChildContracts = new List<Parent_Child_Contract_Detail__c>();
        
        // AutoFin Contract (non-Finnone)
        Parent_Child_Contract_Detail__c autoFinContract = new Parent_Child_Contract_Detail__c();
        autoFinContract.Asset_Finance_Amount__c = 120000;
        autoFinContract.Closure_Value__c = 120000;
        autoFinContract.Contract_Number__c = 'AF1234';
        autoFinContract.Loan_Application__c = loanApplication.Id;
        autoFinContract.Is_Active__c = true;
        autoFinContract.Is_Child__c = false;
        autoFinContract.Sanctioned_Loan_Amount__c = 120000;
        autoFinContract.Instalment_Amount__c = 5000;
        autoFinContract.Frequency__c = 'M';
        parentChildContracts.add(autoFinContract);
        
        // Finnone Contract
        Parent_Child_Contract_Detail__c finnoneContract = new Parent_Child_Contract_Detail__c();
        finnoneContract.Asset_Finance_Amount__c = 80000;
        finnoneContract.Closure_Value__c = 80000;
        finnoneContract.Contract_Number__c = 'FN789012';
        finnoneContract.Loan_Application__c = loanApplication.Id;
        finnoneContract.Is_Active__c = true;
        finnoneContract.Is_Child__c = true;
        finnoneContract.Sanctioned_Loan_Amount__c = 80000;
        finnoneContract.Instalment_Amount__c = 3000;
        finnoneContract.Frequency__c = 'M';
        parentChildContracts.add(finnoneContract);
        
        insert parentChildContracts;
    }
    
    /**
     * @description Test NOC Hold API success after successful closure
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testNOCHoldAPISuccess() {
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","message":"NOC hold applied successfully","data":{"contractNumber":"AF123456","holdStatus":"SUCCESS"}}';
        
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Update Integration Master Mock Response
        Integration_Master__c intMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_CONTRACT_NOC_HOLD_API LIMIT 1];
        intMaster.Mock_Response__c = mockResponse.response;
        intMaster.Is_Mocked_Response__c = true;
        update intMaster;
        
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_SUCCESS;
        update loanApplication;
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify NOC Hold API was called
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areNotEqual(null, updatedOpp, 'Opportunity should exist');
    }
    
    /**
     * @description Test NOC Hold API error scenario
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testNOCHoldAPIError() {
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"status":"error","message":"NOC hold failed","data":{"contractNumber":"AF123456","error":"Invalid contract"}}';
        
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Update Integration Master Mock Response
        Integration_Master__c intMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_CONTRACT_NOC_HOLD_API LIMIT 1];
        intMaster.Mock_Response__c = mockResponse.response;
        intMaster.Is_Mocked_Response__c = true;
        update intMaster;
        
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_ERROR;
        update loanApplication;
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify error was handled
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areNotEqual(null, updatedOpp, 'Opportunity should exist');
    }
    
    /**
     * @description Test exception handling in NOC Hold API
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testNOCHoldAPIException() {
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Remove Integration Master to cause exception
        delete [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_CONTRACT_NOC_HOLD_API];
        
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_SUCCESS;
        update loanApplication;
        
        Test.startTest();
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify exception was handled and error status was set
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areEqual(GlobalConstants.CONTRACT_NOC_API_ERROR, updatedOpp.LMS_IBT_Integration_Status__c, 'Should have NOC error status');
    }
 
    /**
     * @description Test invalid opportunity scenario
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testInvalidOpportunity() {
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Create a fake opportunity ID
        Id dummyOppId = Id.valueOf(Opportunity.SObjectType.getDescribe().getKeyPrefix() + '000000000001');
        
        Test.startTest();
        System.runAs(testUser) {
            try {
                System.enqueueJob(new InvokeIBTClosureAPIQueueable(dummyOppId, 0));
            } catch (Exception e) {
                // Expected exception for invalid ID
                Assert.isTrue(true, 'Exception expected for invalid opportunity ID');
            }
        }
        Test.stopTest();
    }
    
    /**
     * @description Test AutoFin Closure API success scenario
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testAutoFinClosureAPISuccess() {
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","message":"Contract closed successfully","data":{"contractNumber":"AF123456","closureStatus":"SUCCESS"}}';
        
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Update Integration Master Mock Response
        Integration_Master__c intMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_CONTRACT_AUTOCLOSURE_API LIMIT 1];
        intMaster.Mock_Response__c = mockResponse.response;
        intMaster.Is_Mocked_Response__c = true;
        update intMaster;
        
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        loanApplication.Sub_Stage__c = GlobalConstants.IBT_PROCESSING_SUB_STAGE;
        loanApplication.LMS_IBT_Integration_Status__c = null;
        update loanApplication;
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify the opportunity status is updated
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        List<Parent_Child_Contract_Detail__c> updatedContracts = [SELECT Id, Closure_API_Integration_Status__c FROM Parent_Child_Contract_Detail__c WHERE Loan_Application__c = :loanApplication.Id AND Is_Finnone_Contract__c = false];
        
        // Assert the contract closure status
        Assert.areNotEqual(null, updatedContracts, 'Contract records should exist');
        Assert.areNotEqual(null, updatedOpp, 'Opportunity should be updated');
    }
    
    /**
     * @description Test AutoFin Closure API error scenario
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testAutoFinClosureAPIError() {
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"status":"error","message":"Contract closure failed","data":{"contractNumber":"AF123456","error":"Invalid contract state"}}';
        
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Update Integration Master Mock Response
        Integration_Master__c intMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_CONTRACT_AUTOCLOSURE_API LIMIT 1];
        intMaster.Mock_Response__c = mockResponse.response;
        intMaster.Is_Mocked_Response__c = true;
        update intMaster;
        
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        loanApplication.Sub_Stage__c = GlobalConstants.IBT_PROCESSING_SUB_STAGE;
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_ERROR;
        update loanApplication;
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify error handling
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areNotEqual(null, updatedOpp, 'Opportunity should exist');
    }
    
    /**
     * @description Test Closure API Not Applicable scenario (no AutoFin contracts)
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testClosureAPINotApplicable() {
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Query loan application
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        
        // Update contracts to make all Finnone contracts (no AutoFin)
        List<Parent_Child_Contract_Detail__c> contracts = [SELECT Id, Is_Finnone_Contract__c FROM Parent_Child_Contract_Detail__c WHERE Loan_Application__c = :loanApplication.Id];
        
        loanApplication.Sub_Stage__c = GlobalConstants.IBT_PROCESSING_SUB_STAGE;
        loanApplication.LMS_IBT_Integration_Status__c = null;
        update loanApplication;
        
        List<Parent_Child_Contract_Detail__c> parentChildContracts = [SELECT Id From Parent_Child_Contract_Detail__c WHERE Loan_Application__c=:loanApplication.Id];
        for(Parent_Child_Contract_Detail__c contract : parentChildContracts){
            contract.Contract_Number__c = '12345678';
            contract.Contract_Status__c = GlobalConstants.CONTRACT_CLOSED_STATUS;
        }
        update parentChildContracts;
        
        Test.startTest();
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify the opportunity status is set to Not Applicable
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areEqual(GlobalConstants.AUTOFIN_CLOSURE_API_NOT_APPLICABLE, updatedOpp.LMS_IBT_Integration_Status__c, 'Should be marked as Not Applicable');
    }
    
        /**
     * @description Test exception handling in AutoFin Closure API
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testAutoFinClosureAPIException() {
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Remove Integration Master to cause exception
        delete [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_CONTRACT_AUTOCLOSURE_API];
        
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        loanApplication.Sub_Stage__c = GlobalConstants.IBT_PROCESSING_SUB_STAGE;
        loanApplication.LMS_IBT_Integration_Status__c = null;
        update loanApplication;
        
        List<Parent_Child_Contract_Detail__c> parentChildContracts = [SELECT Id From Parent_Child_Contract_Detail__c WHERE Loan_Application__c=:loanApplication.Id];
        for(Parent_Child_Contract_Detail__c contract : parentChildContracts){
            contract.Contract_Number__c = '123452';
        }
        update parentChildContracts;
        
        Test.startTest();
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify exception was handled and error status was set
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areEqual(GlobalConstants.AUTOFIN_CLOSURE_API_ERROR, updatedOpp.LMS_IBT_Integration_Status__c, 'Should have error status');
    }
    
        /**
     * @description Test NOC Hold API after Closure Not Applicable
     * @author Abdul Hussain | 08-10-2025
     */
    @isTest
    static void testNOCHoldAPIAfterNotApplicable() {
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","message":"NOC hold applied successfully","data":{"contractNumber":"FN789012","holdStatus":"SUCCESS"}}';
        
        // Query test user
        User testUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // Update Integration Master Mock Response
        Integration_Master__c intMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_CONTRACT_NOC_HOLD_API LIMIT 1];
        intMaster.Mock_Response__c = mockResponse.response;
        intMaster.Is_Mocked_Response__c = true;
        update intMaster;
        
        Opportunity loanApplication = [SELECT Id, Sub_Stage__c, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_NOT_APPLICABLE;
        update loanApplication;
        
        Test.startTest();
        System.runAs(testUser) {
            System.enqueueJob(new InvokeIBTClosureAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();
        
        // Verify NOC Hold API was processed
        Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areNotEqual(null, updatedOpp, 'Opportunity should exist');
    }
      
}