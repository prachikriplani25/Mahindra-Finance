/**
** @author        Krishna Chandra Talluri
** @date          12/10/2025
** @description   Test class for LMSContractNOCHoldIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            12/10/2025     	MT-12251      Initial Version
**
*/
@isTest
public class LMSContractNOCHoldIntegrationHandlerTest {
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
        opp.Tenure__c =1;
        opp.Loan_Account_Number__c ='12133';
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Repayment_Mode__c = 'ACH';
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,loanApplications[0].Id);
        loanApplicant[0].Applicant_Type__c ='Applicant';
        Insert loanApplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        bankingDetailsList[0].Applicant__c = loanapplicant[0].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].recordTypeId = bdRecordTypeId;
        Insert bankingDetailsList;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name = GlobalConstants.LMS_CONTRACT_NOC_HOLD_API;
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/lms/noc/v2/saveRestrictRevokeContract';
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        Parent_Child_Contract_Detail__c parentChildContract = new Parent_Child_Contract_Detail__c();
        parentChildContract.Asset_Finance_Amount__c = 120000;
        parentChildContract.Closure_Value__c  = 120000;
        parentChildContract.Contract_Number__c  ='6666555';
        parentChildContract.Loan_Application__c = loanApplications[0].Id;
        parentChildContract.Is_Active__c = True;
        Insert parentChildContract;
        String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplications[0].Id+' - Disbursement_case';
            newCase.Status ='Completed';
            newCase.Loan_Application__c = loanApplications[0].Id;
            newCase.Type ='Disbursement';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
        	newCase.OwnerId = UserInfo.getUserId();
            caseRecordList.add(newCase);
        //Insert caseRecordList;
        system.debug('parentChildContract'+parentChildContract);
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            testUser.FederationIdentifier =testUser.SAP_ID__c;
            Update testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
        
    }
    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the generateRequest method in the LMSContractAutoClosureIntegrationHandler class
    ===========================================================================================*/
     @isTest
    public static void testgenerateRequest(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicaionRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            List<object> objList =new List<Object>();
            objList.add(loanApplicaionRecordList[0]);
            LMSContractNOCHoldIntegrationHandler lms =new LMSContractNOCHoldIntegrationHandler(loanApplicaionRecordList[0].Id);
             List<Object> result = lms.generateRequest(objList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the Success Scenario in the LMSContractAutoClosureIntegrationHandler class
    */
    @isTest
    static void testContractNOCSuccess(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_NOC_HOLD_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case newCase = new Case();
            newCase.Subject =loanApplicationRecordList[0].Id+' - Disbursement_case';
            newCase.Status ='Completed';
            newCase.Loan_Application__c = loanApplicationRecordList[0].Id;
            newCase.Type ='Disbursement';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
        	newCase.OwnerId = UserInfo.getUserId();
            Insert newCase;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id,Contract_Number__c,Asset_Finance_Amount__c,Closure_Value__c,
                                                                   Is_Active__c,Is_Child__c,Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            system.debug('parentChildContract2'+parentChildContract);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{'+
                                        '"statusCode": 200,'+
                						'"message": "Contract restricted successfully : 10015662"'+
                                                 
                                    '}';
            Test.startTest();
            // create the mock response
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSContractNOCHoldIntegrationHandler cc =new LMSContractNOCHoldIntegrationHandler(loanApplicationRecordList[0].Id);
            responseList = cc.holdNOCForRelatedContracts();
            System.assertEquals(mockResponse.statusCode, Integer.valueof(responseList[0]));
            Test.stopTest();  
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the error Scenario in the LMSContractAutoClosureIntegrationHandler class
    */
    @isTest
    static void testContractNOCError(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_NOC_HOLD_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id,Contract_Number__c,Asset_Finance_Amount__c,Closure_Value__c,
                                                                   Is_Active__c,Is_Child__c,Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            system.debug('parentChildContract2'+parentChildContract);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response = '{'+
                                        '"statusCode": 500,'+
                						'"message": "Contract restricted successfully : 10015662"'+
                                                 
                                    '}';
            Test.startTest();
            // create the mock response
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSContractNOCHoldIntegrationHandler cc =new LMSContractNOCHoldIntegrationHandler(loanApplicationRecordList[0].Id);
            responseList = cc.holdNOCForRelatedContracts();
            System.assertEquals(mockResponse.statusCode, Integer.valueof(responseList[0]));
            Test.stopTest();  
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the NOC Already Restricted Scenario (substring match in error message)
    */
    @isTest
    static void testContractNOCAlreadyRestrictedScenario(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_NOC_HOLD_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id,Contract_Number__c,Asset_Finance_Amount__c,Closure_Value__c,
                                                                   Is_Active__c,Is_Child__c,Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            system.debug('parentChildContract2'+parentChildContract);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            // Simulate error response with NOC_ALREADY_RESTRICTED_MESSAGE as substring
            mockResponse.response = '{'+
                                        '"status": "error",'+
                                        '"error": {'+
                                            '"messages": ["Contract is already restricted by user ABC123"]'+
                                        '}'+
                                    '}';
            Test.startTest();
            // create the mock response
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSContractNOCHoldIntegrationHandler cc =new LMSContractNOCHoldIntegrationHandler(loanApplicationRecordList[0].Id);
            responseList = cc.holdNOCForRelatedContracts();
            // Verify that despite error status, contract is marked as SUCCESS due to substring match
            List<Parent_Child_Contract_Detail__c> updatedContracts = [SELECT Id, NOC_Hold_API_Integration_Status__c 
                                                                       FROM Parent_Child_Contract_Detail__c 
                                                                       WHERE Id = :parentChildContract.Id];
            System.assertEquals(GlobalConstants.SUCCESS, updatedContracts[0].NOC_Hold_API_Integration_Status__c, 
                               'Contract should be marked as SUCCESS when NOC is already restricted');
            Test.stopTest();  
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the  master error Scenario in the LMSContractAutoClosureIntegrationHandler class
    */
    @isTest
    static void testContractNOCMasterError(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CONTRACT_NOC_HOLD_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            Delete objIntgMaster;
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            Parent_Child_Contract_Detail__c parentChildContract = [SELECT Id,Contract_Number__c,Asset_Finance_Amount__c,Closure_Value__c,
                                                                   Is_Active__c,Is_Child__c,Loan_Application__c
                                                                   FROM Parent_Child_Contract_Detail__c
                                                                   WHERE Loan_Application__c =: loanApplicationRecordList[0].Id];
            system.debug('parentChildContract2'+parentChildContract);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response = '{'+
                                        '"statusCode": 500,'+
                						'"message": "Contract restricted successfully : 10015662"'+
                                                 
                                    '}';
            Test.startTest();
            // create the mock response
            List<String> responseList = new List<String>();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSContractNOCHoldIntegrationHandler cc =new LMSContractNOCHoldIntegrationHandler(loanApplicationRecordList[0].Id);
            try{
                responseList = cc.holdNOCForRelatedContracts();
            	System.assertEquals(mockResponse.statusCode, Integer.valueof(responseList[0]));
            }
            catch(Exception e){
                system.debug(e.getmessage());
            }            
            Test.stopTest();  
        }
    }
}