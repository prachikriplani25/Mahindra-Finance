/**
** @author        Krishna Chandra Talluri
** @date          12/10/2025
** @description   Test class for LMSContractAutoClosureIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            12/10/2025     	MT-12249      Initial Version
**
*/
@isTest
public class LMSContractAutoClosureIntegrationTest {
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
        intgMaster.Name ='LMS_Contract_AutoClosure_API';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/autofin/v1/contract/closure';
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        Parent_Child_Contract_Detail__c parentChildContract = new Parent_Child_Contract_Detail__c();
        parentChildContract.Asset_Finance_Amount__c = 120000;
        parentChildContract.Closure_Value__c  = 120000;
        parentChildContract.Contract_Number__c  ='6666555';
        parentChildContract.Loan_Application__c = loanApplications[0].Id;
        parentChildContract.Is_Active__c = True;
        parentChildContract.Is_Child__c = True;
        Insert parentChildContract;
        system.debug('parentChildContract'+parentChildContract);
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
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
            List<Opportunity> loanApplicaionRecordList =[SELECT Id From Opportunity LIMIT 1];            
            List<object> objList =new List<Object>();
            objList.add(loanApplicaionRecordList[0]);
            LMSContractAutoClosureIntegrationHandler lms =new LMSContractAutoClosureIntegrationHandler(loanApplicaionRecordList[0].Id);
             List<Object> result = lms.generateRequest(objList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the Success Scenario in the LMSContractAutoClosureIntegrationHandler class
    */
    @isTest
    static void testContractAutoClosureSuccess(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name='LMS_Contract_AutoClosure_API' LIMIT 1];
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
            mockResponse.statusCode = 200;
            mockResponse.response = '{'+
                                        '"status": "success",'+
                						'"data": {'+
                									'"message" : "CSS has Already Approved at Final Level For The Entered Contract Entries has also Approved is Closed"'+
                                                 '}'+
                                    '}';
        // Create required custom metadata test data
        Test.startTest();
        // create the mock response
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Map<String, LMSContractAutoClosureIntegrationHandler.ClosureResponseWrapper> responseMap = new Map<String, LMSContractAutoClosureIntegrationHandler.ClosureResponseWrapper>();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the method being tested
            LMSContractAutoClosureIntegrationHandler cc =new LMSContractAutoClosureIntegrationHandler(loanApplicationRecordList[0].Id);
            responseMap = cc.closeRelatedContracts();
            system.debug('actualResponse'+responseMap);
            // Add null checks for the response
            System.assertNotEquals(null, responseMap, 'Response should not be null');
            if (responseMap != null) {
                System.assertEquals(mockResponse.statusCode, Integer.valueof(responseMap.get(parentChildContract.Contract_Number__c).responseCode), 'Status codes should match');
            }
            Test.stopTest();  
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the Success Scenario in the LMSContractAutoClosureIntegrationHandler class
    */
    @isTest
    static void testContractAutoClosureError(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name='LMS_Contract_AutoClosure_API' LIMIT 1];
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
            mockResponse.response = '{' +
                                       ' "status": "error",'+
                                        '"error": {'+
                                           ' "code": "ER0001",'+
                                           ' "messages": ['+
                                              '  "Closure Date Should be Current date"'+
                                          '  ]'+
                                       ' }'+
                                    '}';
        // Create required custom metadata test data
        Test.startTest();
        // create the mock response
        Map<String, LMSContractAutoClosureIntegrationHandler.ClosureResponseWrapper> responseMap = new Map<String, LMSContractAutoClosureIntegrationHandler.ClosureResponseWrapper>();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Call the method being tested
            LMSContractAutoClosureIntegrationHandler cc =new LMSContractAutoClosureIntegrationHandler(loanApplicationRecordList[0].Id);
            responseMap = cc.closeRelatedContracts();
            system.debug('actualResponse'+responseMap);
            // Add null checks for the response
            System.assertNotEquals(null, responseMap, 'Response should not be null');
            if (responseMap != null) {
                System.assertEquals(mockResponse.statusCode, Integer.valueof(responseMap.get(parentChildContract.Contract_Number__c).responseCode), 'Status codes should match');
            }
            Test.stopTest();  
        }
    }
}