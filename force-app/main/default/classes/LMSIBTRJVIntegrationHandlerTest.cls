/**
** @author        Abdul Hussain
** @date          23/10/2025
** @description   Test class for LMSIBTRJVIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain                      23/10/2025                     Initial Version
**
*/
@isTest
public class LMSIBTRJVIntegrationHandlerTest {
    /**
    * @description testsetup
    */
    @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplications = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplications[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c = 1;
        opp.Loan_Account_Number__c = '12133';
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Repayment_Mode__c = 'ACH';
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1, loanApplications[0].Id);
        loanApplicant[0].Applicant_Type__c = 'Applicant';
        Insert loanApplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        bankingDetailsList[0].Applicant__c = loanapplicant[0].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].recordTypeId = bdRecordTypeId;
        Insert bankingDetailsList;
        Integration_Master__c intgMaster = TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name = GlobalConstants.LMS_CONTRACT_IBT_RJV_API;
        intgMaster.End_Point_URL__c = 'callout:APIGee_Credentials/lms/ibt/v1/rjv';
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        Parent_Child_Contract_Detail__c parentChildContract = new Parent_Child_Contract_Detail__c();
        parentChildContract.Asset_Finance_Amount__c = 120000;
        parentChildContract.Closure_Value__c = 120000;
        parentChildContract.Contract_Number__c = '6666555';
        parentChildContract.Loan_Application__c = loanApplications[0].Id;
        parentChildContract.Is_Active__c = True;
        parentChildContract.Is_Child__c = True;
        Insert parentChildContract;
        String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        List<Case> caseRecordList = new List<Case>();
        
        Case newCase = new Case();
        newCase.Subject = loanApplications[0].Id + ' - Disbursement_case';
        newCase.Status = 'Completed';
        newCase.Loan_Application__c = loanApplications[0].Id;
        newCase.Type = 'Disbursement';
        newCase.RecordTypeId = caseRecordTypeId;
        newCase.Run_Assignment_Logic__c = true;
        newCase.OwnerId = UserInfo.getUserId();
        caseRecordList.add(newCase);
        system.debug('parentChildContract' + parentChildContract);
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator', 'test' + DateTime.now().getTime() + '@test.com');
            Insert testUser;
            testUser.FederationIdentifier = testUser.SAP_ID__c;
            Update testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
    }
    
    /*====================================================================================
    @author Abdul Hussain
    @description : To test the generateRequest method in the LMSIBTRJVIntegrationHandler class
    ===========================================================================================*/
    @isTest
    public static void testGenerateRequest(){
        User objSysAdminUser = [Select Id, SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicaionRecordList = [SELECT Id From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            List<object> objList = new List<Object>();
            objList.add(loanApplicaionRecordList[0]);
            LMSIBTRJVIntegrationHandler lms = new LMSIBTRJVIntegrationHandler(loanApplicaionRecordList[0].Id);
            List<Object> result = lms.generateRequest(objList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
    }
    
    /*
    @author Abdul Hussain
    @description : To test the Success Scenario in the LMSIBTRJVIntegrationHandler class
    */
    @isTest
    static void testRJVAPISuccess(){
        User objSysAdminUser = [Select Id, SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id, Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_IBT_RJV_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id, Name, Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case newCase = new Case();
            newCase.Subject = loanApplicationRecordList[0].Id + ' - Disbursement_case';
            newCase.Status = 'Completed';
            newCase.Loan_Application__c = loanApplicationRecordList[0].Id;
            newCase.Type = 'Disbursement';
            newCase.RecordTypeId = caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            newCase.OwnerId = UserInfo.getUserId();
            Insert newCase;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id, Contract_Number__c, Asset_Finance_Amount__c, Closure_Value__c,
                                                                   Is_Active__c, Is_Child__c, Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            system.debug('parentChildContract2' + parentChildContract);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{' +
                                        '"status": "success",' +
                                        '"message": "RJV processed successfully"' +
                                    '}';
            Test.startTest();
            // create the mock response
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the method being tested
            LMSIBTRJVIntegrationHandler handler = new LMSIBTRJVIntegrationHandler(loanApplicationRecordList[0].Id);
            responseList = handler.processRelatedContracts();
            System.assertEquals(mockResponse.statusCode, Integer.valueof(responseList[0]), 'Status code should match');
            
            // Verify that the contract was marked as SUCCESS
            List<Parent_Child_Contract_Detail__c> updatedContracts = [SELECT Id, RJV_API_Integration_Status__c 
                                                                       FROM Parent_Child_Contract_Detail__c 
                                                                       WHERE Id = :parentChildContract.Id];
            System.assertEquals(GlobalConstants.SUCCESS, updatedContracts[0].RJV_API_Integration_Status__c, 
                               'Contract should be marked as SUCCESS');
            
            // Verify that the opportunity was updated with success status
            Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplicationRecordList[0].Id];
            System.assertEquals(GlobalConstants.RJV_API_SUCCESS, updatedOpp.LMS_IBT_Integration_Status__c, 
                               'Opportunity should be marked with RJV_API_SUCCESS');
            Test.stopTest();
        }
    }
    
    /*
    @author Abdul Hussain
    @description : To test the error Scenario in the LMSIBTRJVIntegrationHandler class
    */
    @isTest
    static void testRJVAPIError(){
        User objSysAdminUser = [Select Id, SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id, Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_IBT_RJV_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id, Name, Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id, Contract_Number__c, Asset_Finance_Amount__c, Closure_Value__c,
                                                                   Is_Active__c, Is_Child__c, Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            system.debug('parentChildContract2' + parentChildContract);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response = '{' +
                                        '"status": "error",' +
                                        '"error": {' +
                                            '"messages": ["Internal server error"]' +
                                        '}' +
                                    '}';
            Test.startTest();
            // create the mock response
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the method being tested
            LMSIBTRJVIntegrationHandler handler = new LMSIBTRJVIntegrationHandler(loanApplicationRecordList[0].Id);
            responseList = handler.processRelatedContracts();
            System.assertEquals(mockResponse.statusCode, Integer.valueof(responseList[0]), 'Status code should match');
            
            // Verify that the contract was marked as ERROR
            List<Parent_Child_Contract_Detail__c> updatedContracts = [SELECT Id, RJV_API_Integration_Status__c 
                                                                       FROM Parent_Child_Contract_Detail__c 
                                                                       WHERE Id = :parentChildContract.Id];
            System.assertEquals(GlobalConstants.ERROR, updatedContracts[0].RJV_API_Integration_Status__c, 
                               'Contract should be marked as ERROR');
            
            // Verify that the opportunity was updated with error status
            Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplicationRecordList[0].Id];
            System.assertEquals(GlobalConstants.RJV_API_ERROR, updatedOpp.LMS_IBT_Integration_Status__c, 
                               'Opportunity should be marked with RJV_API_ERROR');
            Test.stopTest();
        }
    }
    
    /*
    @author Abdul Hussain
    @description : To test the error Scenario with error message parsing
    */
    @isTest
    static void testRJVAPIErrorWithMessage(){
        User objSysAdminUser = [Select Id, SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id, Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_IBT_RJV_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id, Name, Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id, Contract_Number__c, Asset_Finance_Amount__c, Closure_Value__c,
                                                                   Is_Active__c, Is_Child__c, Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{' +
                                        '"status": "error",' +
                                        '"error": {' +
                                            '"messages": ["Invalid contract number provided"]' +
                                        '}' +
                                    '}';
            Test.startTest();
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSIBTRJVIntegrationHandler handler = new LMSIBTRJVIntegrationHandler(loanApplicationRecordList[0].Id);
            responseList = handler.processRelatedContracts();
            System.assertEquals(mockResponse.statusCode, Integer.valueof(responseList[0]), 'Status code should match');
            Test.stopTest();
        }
    }
    
    /*
    @author Abdul Hussain
    @description : To test the master error Scenario in the LMSIBTRJVIntegrationHandler class
    */
    @isTest
    static void testRJVAPIMasterError(){
        User objSysAdminUser = [Select Id, SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id, Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_IBT_RJV_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id, Name, Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            Delete objIntgMaster;
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id, Contract_Number__c, Asset_Finance_Amount__c, Closure_Value__c,
                                                                   Is_Active__c, Is_Child__c, Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            system.debug('parentChildContract2' + parentChildContract);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response = '{' +
                                        '"status": "error",' +
                                        '"message": "Internal error"' +
                                    '}';
            Test.startTest();
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSIBTRJVIntegrationHandler handler = new LMSIBTRJVIntegrationHandler(loanApplicationRecordList[0].Id);
            try{
                responseList = handler.processRelatedContracts();
            }
            catch(Exception e){
                system.debug(e.getmessage());
                System.assert(e.getMessage() != null, 'Exception should be thrown for missing master record');
            }
            Test.stopTest();
        }
    }
    
    /*
    @author Abdul Hussain
    @description : To test the scenario where Closure Value is 0 or negative
    */
    @isTest
    static void testRJVAPIWithZeroClosureValue(){
        User objSysAdminUser = [Select Id, SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id, Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_IBT_RJV_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id, Name, Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id, Contract_Number__c, Asset_Finance_Amount__c, Closure_Value__c,
                                                                   Is_Active__c, Is_Child__c, Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            // Set closure value to 0
            parentChildContract.Closure_Value__c = 0;
            update parentChildContract;
            
            Test.startTest();
            LMSIBTRJVIntegrationHandler handler = new LMSIBTRJVIntegrationHandler(loanApplicationRecordList[0].Id);
            List<String> responseList = handler.processRelatedContracts();
            
            // Verify that the contract was marked as API_NOT_APPLICABLE
            List<Parent_Child_Contract_Detail__c> updatedContracts = [SELECT Id, RJV_API_Integration_Status__c 
                                                                       FROM Parent_Child_Contract_Detail__c 
                                                                       WHERE Id = :parentChildContract.Id];
            System.assertEquals(GlobalConstants.API_NOT_APPLICABLE, updatedContracts[0].RJV_API_Integration_Status__c, 
                               'Contract should be marked as API_NOT_APPLICABLE when Closure_Value__c is 0');
            
            // Verify that the opportunity was updated with success status (since no contracts needed processing)
            Opportunity updatedOpp = [SELECT Id, LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loanApplicationRecordList[0].Id];
            System.assertEquals(GlobalConstants.RJV_API_SUCCESS, updatedOpp.LMS_IBT_Integration_Status__c, 
                               'Opportunity should be marked with RJV_API_SUCCESS when all contracts have Closure_Value__c <= 0');
            Test.stopTest();
        }
    }
    
    /*
    @author Abdul Hussain
    @description : To test the dataGenerator method
    */
    @isTest
    static void testDataGenerator(){
        User objSysAdminUser = [Select Id, SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id, Loan_Account_Number__c From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id, Contract_Number__c, Asset_Finance_Amount__c, Closure_Value__c,
                                                                   Is_Active__c, Is_Child__c, Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            
            Test.startTest();
            LMSIBTRJVIntegrationHandler handler = new LMSIBTRJVIntegrationHandler(loanApplicationRecordList[0].Id);
            handler.loanApplication = loanApplicationRecordList[0];
            handler.parentChildContract = parentChildContract;
            String requestJson = handler.dataGenerator();
            
            System.assertNotEquals(null, requestJson, 'Request JSON should not be null');
            System.assert(requestJson.contains('contractNumberNew'), 'Request should contain contractNumberNew');
            System.assert(requestJson.contains('contractNumberOld'), 'Request should contain contractNumberOld');
            System.assert(requestJson.contains('amount'), 'Request should contain amount');
            System.assert(requestJson.contains('docDate'), 'Request should contain docDate');
            Test.stopTest();
        }
    }
}