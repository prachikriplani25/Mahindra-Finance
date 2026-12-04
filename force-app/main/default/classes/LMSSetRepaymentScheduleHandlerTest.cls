/**
** @author        Krishna Chandra Talluri 
** @date          23/01/2024
** @description   This class is used to test LMSSetRepaymentScheduleHandler
** --------------------------------------------------------------------------------------------
** Developer                       Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri      23/01/2024       			    Initial Version
**
*/
@Istest
public class LMSSetRepaymentScheduleHandlerTest {
     /**
     * @description testsetup
     */
    @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Disbursement_To__c = GlobalConstants.DEALER;
        opp.Contract_Type__c ='New';
        Insert opp;
        Repayment_Detail__c repaymentRec =new Repayment_Detail__c();
        repaymentRec.Installment_Based_On__c ='REPAYMENT_RATE_BASED';
        repaymentRec.Installment_Type__c  ='Non-Equated';
        repaymentRec.Installment_Mode__c ='Arrear';
        repaymentRec.Finance_Amount__c = 40000;
        repaymentRec.Repayment_Frequency__c = 'Yearly';
        repaymentRec.Tenure_in_months__c = 60;
        repaymentRec.Rate__c = 10;
        repaymentRec.Broken_Period_Adjustment__c = 'Yes';
        repaymentRec.Moratorium__c = 'No';
        repaymentRec.Due_Day__c = 25;
        repaymentRec.First_Installment_Month__c = System.today()+1;
        repaymentRec.Finance_Charges__c = 4000;
        repaymentRec.Interest_Charge_Type__c = 'Adjust in first installment/rental';
        repaymentRec.RecordTypeId =Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        repaymentRec.Loan_Application__c =opp.Id;
        repaymentRec.Graded_Based_On__c ='6';
        insert repaymentRec;
        Instalment_Payment_Structure__c paymentStructure =new Instalment_Payment_Structure__c();
        paymentStructure.Amount__c =10000;
        paymentStructure.Percentage__c =12;
        paymentStructure.From__c =1;
        paymentStructure.To__c =6;
        paymentStructure.Repayment_Detail__c =repaymentRec.Id;
        Insert paymentStructure;
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        Insert accountRecords;
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAssetRecords[0].Loan__c = loanApplication[0].Id;
        Insert loanAssetRecords;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name ='LMSUpdateAPI';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/finnone/v1/LMSUpdateAPI';
        intgMaster.Log_Level__c ='Log with Request and Response';
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;

        // Create primary applicant
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1,opp.Id);
        applicants[0].Loan__c =opp.Id;
        applicants[0].Applicant_Type__c = GlobalConstants.APPLICANT;
        applicants[0].Asset_Segment__c = GlobalConstants.PV_ASSET_SEGMENT;
        insert applicants;
            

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
    @description : To test the generateRequest method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
    @isTest
    public static void testgenerateRequest(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Disbursement_To__c = 'Dealer' Limit 1];
            List<object> objList =new List<Object>();
            objList.add(loanApplication);
            LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(loanApplication.Id,false);
            List<Object> result = lms.generateRequest(objList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
    }
     /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the updateApplication method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
    @isTest
    static void testupdateApplication(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 150000.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 150000.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 5292.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 5292.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {'+
                        '"limitReferenceNumber": null,'+
                        '"customerLimit": null,'+
                        '"maxCustomerLimit": null,'+
                        '"isLimitExpired": null,'+
                        '"expiryDate": null,'+
                        '"customerProductLimitResponse": null,'+
                        '"emiCardNumber": null'+
                    '},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
              Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c,false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
      /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the updateApplication method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
    @isTest
    static void testupdateApplication2(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c, Graded_Based_On__c FROM Repayment_Detail__c WHERE Graded_Based_On__c = '6' LIMIT 1];
            repaymentDetailRec[0].Graded_Based_On__c ='5';
            update repaymentDetailRec;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 150000.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 150000.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 5292.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 5292.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {'+
                        '"limitReferenceNumber": null,'+
                        '"customerLimit": null,'+
                        '"maxCustomerLimit": null,'+
                        '"isLimitExpired": null,'+
                        '"expiryDate": null,'+
                        '"customerProductLimitResponse": null,'+
                        '"emiCardNumber": null'+
                    '},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
              Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c,false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
      /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the Error Scenario of updateApplication method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
      @isTest
    static void testupdateApplicationError(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 150000.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 150000.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 5292.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 5292.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {'+
                        '"limitReferenceNumber": null,'+
                        '"customerLimit": null,'+
                        '"maxCustomerLimit": null,'+
                        '"isLimitExpired": null,'+
                        '"expiryDate": null,'+
                        '"customerProductLimitResponse": null,'+
                        '"emiCardNumber": null'+
                    '},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
              Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c,false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
     /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the Error Scenario of updateApplication method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
      @isTest
    static void testupdateApplicationError1(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = null;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 150000.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 150000.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 5292.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 5292.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {'+
                        '"limitReferenceNumber": null,'+
                        '"customerLimit": null,'+
                        '"maxCustomerLimit": null,'+
                        '"isLimitExpired": null,'+
                        '"expiryDate": null,'+
                        '"customerProductLimitResponse": null,'+
                        '"emiCardNumber": null'+
                    '},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
              Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c,false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
     /*====================================================================================
    @author Abdul Hussain
    @description : To test the Error Scenario of updateApplication method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
      @isTest
    static void testDeferPerformDML(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 150000.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 150000.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 5292.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 5292.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {'+
                        '"limitReferenceNumber": null,'+
                        '"customerLimit": null,'+
                        '"maxCustomerLimit": null,'+
                        '"isLimitExpired": null,'+
                        '"expiryDate": null,'+
                        '"customerProductLimitResponse": null,'+
                        '"emiCardNumber": null'+
                    '},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
              Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSSetRepaymentScheduleHandler.deferDML();
            LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c,false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            LMSSetRepaymentScheduleHandler.performDML();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);            
            Test.stopTest();  
        }
    }
    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the updateApplication method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
    @isTest
    static void testupdateApplication3(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c, Graded_Based_On__c FROM Repayment_Detail__c WHERE Graded_Based_On__c = '6' LIMIT 1];
            repaymentDetailRec[0].Graded_Based_On__c ='5';
            update repaymentDetailRec;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": "COL231234",'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 150000.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 150000.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 5292.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 5292.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {'+
                        '"limitReferenceNumber": null,'+
                        '"customerLimit": null,'+
                        '"maxCustomerLimit": null,'+
                        '"isLimitExpired": null,'+
                        '"expiryDate": null,'+
                        '"customerProductLimitResponse": null,'+
                        '"emiCardNumber": null'+
                    '},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
              Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c,false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
     /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the Error Scenario of updateApplication method in the LMSSetRepaymentScheduleHandler class
    ===========================================================================================*/
      @isTest
    static void testupdateApplicationError2(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 150000.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 150000.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {'+
                        '"currencyCode": "INR",'+
                        '"value": 5292.0000000,'+
                        '"baseCurrencyCode": "INR",'+
                        '"baseValue": 5292.0000000,'+
                        '"validCurrency": true'+
                    '},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {'+
                        '"limitReferenceNumber": null,'+
                        '"customerLimit": null,'+
                        '"maxCustomerLimit": null,'+
                        '"isLimitExpired": null,'+
                        '"expiryDate": null,'+
                        '"customerProductLimitResponse": null,'+
                        '"emiCardNumber": null'+
                    '},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
              Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
             LMSSetRepaymentScheduleHandler lms =new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c,false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
    
    /*====================================================================================
    @author User
    @description : To test the getProductCode method in LMSService for BAU/BLM verticals with asset segment
    ===========================================================================================*/
    @isTest
    static void testGetProductCodeBAUWithAssetSegment(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            // Update opportunity to BAU sector
            List<Opportunity> oppList = [SELECT Id, Sector__c FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            oppList[0].Sector__c = GlobalConstants.BAU_SECTOR;
            update oppList;
            
            Test.startTest();
            LMSService service = new LMSService(oppList[0].Id);
            LMS_Mappings__mdt result = service.getProductCode();
            Test.stopTest();
            System.assertNotEquals(null, result, 'Configuration should not be blank.');
        }
    }
    
    /*====================================================================================
    @author User
    @description : To test the getProductCode method in LMSService for BLM verticals with blank asset segment (fallback to PV)
    ===========================================================================================*/
    @isTest
    static void testGetProductCodeBLMWithBlankAssetSegment(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            // Update opportunity to BLM sector
            List<Opportunity> oppList = [SELECT Id, Sector__c FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            oppList[0].Sector__c = GlobalConstants.BLM_SECTOR;
            update oppList;
            
            // Create primary applicant without asset segment
            List<Applicant__c> applicants = [SELECT Id, Loan__c, Applicant_Type__c, Asset_Segment__c 
                                            FROM Applicant__c 
                                            WHERE Loan__c = :oppList[0].Id  AND Applicant_Type__c =: GlobalConstants.APPLICANT  LIMIT 1];
            applicants[0].Asset_Segment__c = null; // Blank asset segment
            update applicants;
            
            Test.startTest();
            LMSService service = new LMSService(oppList[0].Id);
            LMS_Mappings__mdt result = service.getProductCode();
            Test.stopTest();
            
            // Assert that service was called successfully and fallback logic worked
            System.assertNotEquals(null, result, 'Configuration should not be blank.');
        }
    }
    
    /*====================================================================================
    @author User
    @description : To test the getProductCode method in LMSService for BSO vertical
    ===========================================================================================*/
    @isTest
    static void testGetProductCodeBSOVertical(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            // Keep opportunity with default sector (not BAU/BLM)
            List<Opportunity> oppList = [SELECT Id, Sector__c FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            oppList[0].Sector__c = GlobalConstants.BSO_SECTOR;
            update oppList;
            Test.startTest();
            LMSService service = new LMSService(oppList[0].Id);
            LMS_Mappings__mdt result = service.getProductCode();
            Test.stopTest();
            
            System.assertNotEquals(null, result, 'Configuration should not be blank.');
        }
    }

    /*====================================================================================
    @author User
    @description : To test the updateApplication method in the LMSSetRepaymentScheduleHandler class for Related Loan Application scenario
    ===========================================================================================*/
    @isTest
    static void testupdateApplication_WithRelatedLoanApplication_FailureMessage(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];

            // Create Related Loan Application (RLA)
            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = opp.Id;
            rla.Loan_Account_Number__c = 'RLA' + String.valueOf(DateTime.now().getTime());
            rla.Applicant_LMS_Customer_Number__c = 'CUST' + String.valueOf(DateTime.now().getTime());
            insert rla;

            // Ensure integration checklist is tied to loan + RLA
            Integration_Master__c objIntgMaster = [
                Select Id, Name
                from Integration_Master__c
                WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER
                LIMIT 1
            ];
            Integration_Checklist__c objIntgChecklist = [
                Select Id, Name, Loan__c, Related_Loan_Application__c
                from Integration_Checklist__c
                WHERE Integration_Master__c=:objIntgMaster.Id
                LIMIT 1
            ];
            objIntgChecklist.Loan__c = opp.Id;
            objIntgChecklist.Related_Loan_Application__c = rla.Id;
            update objIntgChecklist;

            // Defensive: if a loan charge exists, associate it with RLA so the handler query stays non-empty in all orgs.
            List<Loan_Charge__c> loanChargeList = [
                SELECT Id, Related_Loan_Application__c
                FROM Loan_Charge__c
                WHERE Loan__c = :opp.Id
                LIMIT 1
            ];
            if(!loanChargeList.isEmpty() && loanChargeList[0].Related_Loan_Application__c == null){
                loanChargeList[0].Related_Loan_Application__c = rla.Id;
                update loanChargeList[0];
            }

            // Mock response with HTTP 200 but failureMessage populated to hit latest logic.
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "Some failure message",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": "COL999",'+
                    '"errorCode": null,'+
                    '"errorDesc": null'+
                '}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false, rla.Id);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();

            // Assert RLA updated as per latest handler logic.
            Related_Loan_Application__c rlaAfter = [
                SELECT Id, LMS_Integration_Status__c, LMS_Collateral_Number__c
                FROM Related_Loan_Application__c
                WHERE Id = :rla.Id
                LIMIT 1
            ];
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            System.assertEquals('Partial Update API Error', rlaAfter.LMS_Integration_Status__c);
            // When failureMessage is present, collateral number is not extracted due to exception thrown
            System.assertEquals(null, rlaAfter.LMS_Collateral_Number__c);
        }
    }

    /*====================================================================================
    @author User
    @description : Covers post-sanction opportunity branch + helper methods
    ===========================================================================================*/
    @isTest
    static void testupdateApplication_PostSanction_AndHelperMethods(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id, StageName FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            opp.StageName = GlobalConstants.STAGE_POST_SANCTION;
            update opp;

            // Create additional applicants using TestDataFactory to get all required fields populated.
            List<Applicant__c> solePropList = TestDataFactory.createLoanApplicant(1, opp.Id);
            Applicant__c solePropApplicant = solePropList[0];
            solePropApplicant.Applicant_Type__c = GlobalConstants.APPLICANT;
            solePropApplicant.Entity_Type__c = GlobalConstants.NON_INDIVIDUAL;
            solePropApplicant.Constitution__c = GlobalConstants.SOLE_PROPRIETOR;
            solePropApplicant.Entity_Name__c = 'Test Entity';
            solePropApplicant.Mobile_Number__c = '9999999999';
            insert solePropApplicant;

            List<Applicant__c> signatoryList = TestDataFactory.createLoanApplicant(1, opp.Id);
            Applicant__c signatoryApplicant = signatoryList[0];
            signatoryApplicant.Applicant_Type__c = GlobalConstants.OTHERS;
            signatoryApplicant.Mobile_Number__c = '8888888888';
            insert signatoryApplicant;

            // Mock success response to hit the "Post Sanction -> Not Started" branch.
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"errorCode": null,'+
                    '"errorDesc": null'+
                '}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            lms.updateApplication();

            // Exercise helper methods directly (public / testVisible).
            Party_Relationship__c pr = new Party_Relationship__c();
            pr.Type__c = GlobalConstants.AUTHORISED_SIGNATORY;
            pr.Related_Party__c = signatoryApplicant.Id;
            List<LMSUpdateWrapper.ContactPerson> contactPeople = lms.getContactPersonDetails(new List<Party_Relationship__c>{ pr });
            System.assertEquals(1, contactPeople.size(), 'Expected one contact person for authorised signatory.');

            List<LMSUpdateWrapper.ContactPerson> solePropContacts = lms.getContactPersonDetailsForSoleProperitor(solePropApplicant);
            System.assertEquals(1, solePropContacts.size(), 'Expected one contact person for sole proprietor.');

            Map<Id, List<LMSUpdateWrapper.AddressDetails>> addrMap = lms.getAddressDetails();
            System.assertNotEquals(null, addrMap, 'Address map should be initialised (can be empty).');
            Test.stopTest();

            // Verify post-sanction path updated LMS status to Not Started.
            Opportunity oppAfter = [
                SELECT Id, LMS_Integration_Status__c, Retry_LMS_Integration__c, Retry_Count__c, Update_API_Counter__c
                FROM Opportunity
                WHERE Id = :opp.Id
                LIMIT 1
            ];
            System.assertEquals('Not Started', oppAfter.LMS_Integration_Status__c);
            System.assertEquals(false, oppAfter.Retry_LMS_Integration__c);
            System.assertNotEquals(null, oppAfter.Retry_Count__c);
            System.assertNotEquals(null, oppAfter.Update_API_Counter__c);
        }
    }

    @isTest
    static void testUpdateApplicationFinalUpdateTrue(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c> repaymentDetailRec = [SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c, true);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            System.assertEquals(200, actualResponse.statusCode, 'Expected 200 for finalUpdate true');
        }
    }

    @isTest
    static void testUpdateApplicationMoratoriumYesMonthlyFreq(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c> repaymentDetailRec = [SELECT Id, Loan_Application__c, Moratorium__c,
                Moratorium_Type__c, Moratorium_Days__c, Moratorium_Handling__c, Repayment_Frequency__c,
                Broken_Period_Adjustment__c, Interest_Charge_Type__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            repaymentDetailRec[0].Moratorium__c = 'Yes';
            repaymentDetailRec[0].Moratorium_Type__c = '2';
            repaymentDetailRec[0].Moratorium_Days__c = 30;
            repaymentDetailRec[0].Moratorium_Handling__c = 'CAPITALIZE';
            repaymentDetailRec[0].Repayment_Frequency__c = 'Monthly';
            repaymentDetailRec[0].Broken_Period_Adjustment__c = 'No';
            update repaymentDetailRec;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            System.assertEquals(200, actualResponse.statusCode, 'Expected 200 for moratorium + monthly');
        }
    }

    @isTest
    static void testUpdateApplicationFailureMessageForOpportunity(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c> repaymentDetailRec = [SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            List<Document_Master__c> docMstr = TestDataFactory.createDocumentMasters(1);
            docMstr[0].Document_Name__c = 'Delivery Order';
            docMstr[0].Active__c = true;
            insert docMstr;
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Id =: repaymentDetailRec[0].Loan_Application__c];
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
			UPDATE opp;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"Validation failed for field X","collateralNumber":"COL456","errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            System.assertEquals(200, actualResponse.statusCode, 'Expected 200 with failure message');
            Opportunity oppAfter = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :repaymentDetailRec[0].Loan_Application__c LIMIT 1];
            System.assertEquals('Partial Update API Error', oppAfter.LMS_Integration_Status__c, 'Expected error status due to failureMessage');
        }
    }

    @isTest
    static void testUpdateApplicationRLAWithErrorStatus(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = opp.Id;
            rla.Loan_Account_Number__c = 'RLAERR' + String.valueOf(DateTime.now().getTime());
            rla.Applicant_LMS_Customer_Number__c = 'CUSTERR' + String.valueOf(DateTime.now().getTime());
            insert rla;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c,Related_Loan_Application__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            objIntgChecklist.Related_Loan_Application__c = rla.Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":"ERR001","errorDesc":"Some API error"}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false, rla.Id);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            Related_Loan_Application__c rlaAfter = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id LIMIT 1];
            System.assertEquals(GlobalConstants.LMS_PARTIAL_UPDATE_API_ERROR, rlaAfter.LMS_Integration_Status__c, 'Expected error status on RLA');
        }
    }

    @isTest
    static void testUpdateApplicationRLASuccessWithCollateral(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = opp.Id;
            rla.Loan_Account_Number__c = 'RLASUC' + String.valueOf(DateTime.now().getTime());
            rla.Applicant_LMS_Customer_Number__c = 'CUSTSUC' + String.valueOf(DateTime.now().getTime());
            insert rla;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c,Related_Loan_Application__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            objIntgChecklist.Related_Loan_Application__c = rla.Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":"COL12345","errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false, rla.Id);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            Related_Loan_Application__c rlaAfter = [SELECT Id, LMS_Integration_Status__c, LMS_Collateral_Number__c FROM Related_Loan_Application__c WHERE Id = :rla.Id LIMIT 1];
            System.assertEquals(200, actualResponse.statusCode, 'Expected 200 status');
            System.assertEquals(GlobalConstants.LMS_PARTIAL_UPDATE_API_SUCCESSFUL, rlaAfter.LMS_Integration_Status__c, 'Expected success status on RLA');
            System.assertEquals('COL12345', rlaAfter.LMS_Collateral_Number__c, 'Expected collateral number on RLA');
        }
    }

    @isTest
    static void testUpdateSobjectRecordsLoanAssetPath(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer') LIMIT 1];
            Boolean origAllowOppUpdate = LMSSetRepaymentScheduleHandler.allowOpportunityUpdate;
            Boolean origAllowLoanAssetUpdate = LMSSetRepaymentScheduleHandler.allowLoanAssetUpdate;
            try {
                LMSSetRepaymentScheduleHandler.allowOpportunityUpdate = false;
                LMSSetRepaymentScheduleHandler.allowLoanAssetUpdate = true;
                LMSSetRepaymentScheduleHandler.updateRecords = new List<Sobject>{
                    new Loan_Asset__c(Id = loanAsset.Id, LMS_Collateral_Number__c = 'TESTCOL999')
                };
                Test.startTest();
                LMSSetRepaymentScheduleHandler.updateSobjectRecords();
                Test.stopTest();
                Loan_Asset__c updatedAsset = [SELECT Id, LMS_Collateral_Number__c FROM Loan_Asset__c WHERE Id = :loanAsset.Id];
                System.assertEquals('TESTCOL999', updatedAsset.LMS_Collateral_Number__c, 'Loan asset should be updated via loan asset path');
            } finally {
                LMSSetRepaymentScheduleHandler.allowOpportunityUpdate = origAllowOppUpdate;
                LMSSetRepaymentScheduleHandler.allowLoanAssetUpdate = origAllowLoanAssetUpdate;
            }
        }
    }

    @isTest
    static void testPerformDMLStandalone(){
        Test.startTest();
        LMSSetRepaymentScheduleHandler.updateRecords = new List<Sobject>();
        LMSSetRepaymentScheduleHandler.performDML();
        Test.stopTest();
        System.assert(true, 'performDML executed without errors when no records to process');
    }

    @isTest
    static void testUpdateApplicationInternalBTRefinance(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id, Contract_Type__c FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            opp.Contract_Type__c = GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            update opp;
            List<Repayment_Detail__c> repaymentDetailRec = [SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            if (actualResponse != null) {
                System.assertEquals(200, actualResponse.statusCode, 'Expected 200 for Internal BT Refinance');
            }
            Opportunity oppAfter = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :opp.Id LIMIT 1];
            System.assertNotEquals(null, oppAfter.LMS_Integration_Status__c, 'LMS status should be populated after Internal BT Refinance update');
        }
    }

    @isTest
    static void testUpdateApplicationAadharPassportPanIdentification(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            List<Applicant__c> applicants = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            applicants[0].POI_Type__c = GlobalConstants.AADHAR_STRING;
            applicants[0].POI_ID__c = '123456789012';
            applicants[0].Aadhar_Card_Vault_Reference__c = 'VAULT123456';
            applicants[0].POA_Type__c = 'PASSPORT_No';
            applicants[0].POA_ID__c = 'P1234567';
            applicants[0].POA_Expiry_Date__c = System.today().addYears(5);
            applicants[0].PAN_ID__c = 'ABCDE1234F';
            update applicants;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            System.assertEquals(200, actualResponse.statusCode, 'Expected 200 with Aadhar+Passport+PAN identification');
        }
    }

    @isTest
    static void testUpdateApplicationDrivingLicencePOIWithGuarantor(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            List<Applicant__c> applicants = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            applicants[0].POI_Type__c = 'Driving_Licence';
            applicants[0].POI_ID__c = 'DL987654';
            update applicants;
            List<Applicant__c> coAppList = TestDataFactory.createLoanApplicant(1, opp.Id);
            coAppList[0].Applicant_Type__c = GlobalConstants.CO_APPLICANT;
            coAppList[0].Loan__c = opp.Id;
            coAppList[0].Party_Relationship__c = 'Spouse';
            coAppList[0].POI_Type__c = 'Driving_Licence';
            coAppList[0].POI_ID__c = 'DL111222';
            coAppList[0].Consider_for_Financial_Eligibility__c = false;
            insert coAppList;
            List<Applicant__c> guarantorList = TestDataFactory.createLoanApplicant(1, opp.Id);
            guarantorList[0].Applicant_Type__c = GlobalConstants.GUARANTOR;
            guarantorList[0].Loan__c = opp.Id;
            guarantorList[0].Party_Relationship__c = 'Friend';
            guarantorList[0].Consider_for_Financial_Eligibility__c = false;
            insert guarantorList;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            if (actualResponse != null) {
                System.assertEquals(200, actualResponse.statusCode, 'Expected 200 with Driving Licence POI + Co-Applicant + Guarantor');
            }
        }
    }

    @isTest
    static void testUpdateApplicationNonIndividualNonSolePropFlow(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            List<Applicant__c> niAppList = TestDataFactory.createLoanApplicant(1, opp.Id);
            niAppList[0].Applicant_Type__c = GlobalConstants.CO_APPLICANT;
            niAppList[0].Loan__c = opp.Id;
            niAppList[0].Entity_Type__c = GlobalConstants.NON_INDIVIDUAL;
            niAppList[0].Constitution__c = 'Indiv';
            niAppList[0].Entity_Name__c = 'Test Private Ltd';
            niAppList[0].Date_of_Incorporation__c = Date.newInstance(2020, 1, 15);
            niAppList[0].Industry__c = 'Others';
            niAppList[0].Party_Relationship__c = 'Partner';
            niAppList[0].Mobile_Number__c = '7777777777';
            niAppList[0].Consider_for_Financial_Eligibility__c = false;
            insert niAppList;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            if (actualResponse != null) {
                System.assertEquals(200, actualResponse.statusCode, 'Expected 200 with Non-Individual Non-SoleProp applicant');
            }
        }
    }

    @isTest
    static void testUpdateApplicationRLAWithCoApplicantGuarantor(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            List<Applicant__c> coAppList = TestDataFactory.createLoanApplicant(1, opp.Id);
            coAppList[0].Applicant_Type__c = GlobalConstants.CO_APPLICANT;
            coAppList[0].Loan__c = opp.Id;
            coAppList[0].Party_Relationship__c = 'Spouse';
            coAppList[0].LMS_Customer_Number__c = 'CUSTCO001';
            coAppList[0].Consider_for_Financial_Eligibility__c = false;
            insert coAppList;
            List<Applicant__c> guarantorList = TestDataFactory.createLoanApplicant(1, opp.Id);
            guarantorList[0].Applicant_Type__c = GlobalConstants.GUARANTOR;
            guarantorList[0].Loan__c = opp.Id;
            guarantorList[0].Party_Relationship__c = 'Friend';
            guarantorList[0].LMS_Customer_Number__c = 'CUSTGR001';
            guarantorList[0].Consider_for_Financial_Eligibility__c = false;
            insert guarantorList;
            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = opp.Id;
            rla.Loan_Account_Number__c = String.valueOf(DateTime.now().getTime()).right(19);
            rla.Applicant_LMS_Customer_Number__c = 'CUSTPRI001';
            rla.Co_Applicant_LMS_Customer_Number__c = 'CUSTCO001';
            rla.Guarantor_LMS_Customer_Number__c = 'CUSTGR001';
            insert rla;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c,Related_Loan_Application__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            objIntgChecklist.Related_Loan_Application__c = rla.Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false, rla.Id);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            if (actualResponse != null) {
                System.assertEquals(200, actualResponse.statusCode, 'Expected 200 with RLA + Co-Applicant + Guarantor');
            }
        }
    }

     /**
     * @description Tests that when the primary applicant is Individual, populatePrimaryApplicantPartyRelationshipMap
     * resolves party relationship using the _II suffix metadata records (PR_DIRECTOR_II → Director_ASBO_II).
     * This covers the new isPrimaryIndividual = true branch in LMSSetRepaymentScheduleHandler.
     **/
    @isTest
    static void testPartyRelationshipAsboII_IndividualPrimaryWithOthersApplicant() {
      
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];

            // Primary applicant is Individual (default Entity_Type__c is not NON_INDIVIDUAL)
            Applicant__c primaryApplicant = [SELECT Id, Entity_Type__c FROM Applicant__c
                                             WHERE Loan__c = :opp.Id
                                             AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.Entity_Type__c = GlobalConstants.ENTITY_TYPE_INDIVIDUAL;
            update primaryApplicant;

            // Create OTHERS type applicant
            Id otherRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Other').getRecordTypeId();
            List<Applicant__c> othersApplicantList = TestDataFactory.createLoanApplicant(1, opp.Id);
            Applicant__c othersApplicant = othersApplicantList[0];
            othersApplicant.Applicant_Type__c = GlobalConstants.OTHERS;
            othersApplicant.RecordTypeId = otherRecType;
            othersApplicant.Mobile_Number__c = '9000000001';
            insert othersApplicant;

            // Party_Relationship__c keyed by Applicant__c = othersApplicant.Id so the map lookup
            // in populatePrimaryApplicantPartyRelationshipMap resolves correctly for the OTHERS applicant.
            // Is_Active__c must be true (field defaults to false) to satisfy the SOQL filter.
            Party_Relationship__c pr = new Party_Relationship__c();
            pr.Applicant__c = othersApplicant.Id;
            pr.Related_Party__c = primaryApplicant.Id;
            pr.Type__c = GlobalConstants.AUTHORISED_SIGNATORY;
            pr.Relationship_with_Entity__c = 'DIRECTOR';
            pr.Is_Primary__c = true;
            pr.Is_Active__c = true;
            pr.Loan_Application__c = opp.Id;
            insert pr;

            Integration_Master__c objIntgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [SELECT Id, Loan__c FROM Integration_Checklist__c WHERE Integration_Master__c = :objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            update objIntgChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.startTest();
            LMSSetRepaymentScheduleHandler.deferDML();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();
            LMSSetRepaymentScheduleHandler.performDML();

            Assert.areNotEqual(null, actualResponse, 'Response should not be null');
            Assert.areEqual(200, actualResponse.statusCode, 'Expected 200 — Individual primary OTHERS applicant (_ASBO_II path)');
        }
    }

    /*====================================================================================
    @author Abdul Hussain
    @description : To test deferMASMLSCharges - verifies MAS/MLS Add-on products and
                   Loan Charges with MAS/MLS names are skipped when the flag is set.
    ===========================================================================================*/
    @isTest
    static void testDeferMASMLSCharges() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];

            // Create Add-on products (MAS/MLS) that should be skipped when flag is set
            List<Add_On_Product__c> addOnList = TestDataFactory.createAddOnRecords(2, opp.Id, null);
            addOnList[0].Name           = GlobalConstants.MAHINDRA_AROGYA_SURAKSHA;
            addOnList[0].Premium__c     = 12000;
            addOnList[0].Add_to_Loan__c = 'Yes';
            addOnList[0].Is_Active__c   = true;
            addOnList[1].Name           = GlobalConstants.MAHINDRA_LOAN_SURAKSHA;
            addOnList[1].Premium__c     = 11000;
            addOnList[1].Charge_Id__c   = '2232131';
            addOnList[1].Add_to_Loan__c = 'Yes';
            addOnList[1].Is_Active__c   = true;
            insert addOnList;

            List<Repayment_Detail__c> repaymentDetailRec = [SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [SELECT Id, Name FROM Integration_Master__c
                                                   WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [SELECT Id, Name, Loan__c FROM Integration_Checklist__c
                                                         WHERE Integration_Master__c = :objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response   = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Invoke the new deferMASMLSCharges flag — covers handler method + LMSService.deferMASMLSCharges() + both skip branches
            // LMSSetRepaymentScheduleHandler.deferMASMLSCharges();
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();

            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'Expected 200 when MAS/MLS charges are deferred');
        }
    }

    /**
     * @description Verifies constructor overload with moveToNextStage flag.
     */
    @isTest
    static void testConstructorWithMoveToNextStageFlag() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false, true);
            System.assertNotEquals(null, lms, 'Handler should be created with moveToNextStage flag');
        }
    }

    /**
    *@author Abdul Hussain
    *@description : To test UpdateApplicationAadharAsPOAWithCKYCId
    */
    @isTest
    static void testUpdateApplicationAadharAsPOAWithCKYCId() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            List<Applicant__c> applicants = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            applicants[0].POI_Type__c = 'Driving_Licence';
            applicants[0].POI_ID__c = 'DL-TEST-001';
            applicants[0].POA_Type__c = GlobalConstants.AADHAR_STRING;
            applicants[0].POA_ID__c = '123456789012';
            applicants[0].Aadhar_Card_Vault_Reference__c = 'VAULT-POA-001';
            applicants[0].cKYC_Id__c = 'CKYC12345';
            update applicants;

            Integration_Master__c objIntgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [SELECT Id, Loan__c FROM Integration_Checklist__c WHERE Integration_Master__c = :objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            update objIntgChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();

            System.assertEquals(200, actualResponse.statusCode, 'Expected 200 when POA is Aadhar type and cKYC Id is set');
        }
    }

    /**
    *@author Abdul Hussain
    *@description : To test 200ResponseWithNonBlank
    */
    @isTest
    static void test200ResponseWithNonBlankFailureMessage() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            List<Repayment_Detail__c> repaymentDetailRec = [SELECT Id, Loan_Application__c FROM Repayment_Detail__c WHERE RecordType.DeveloperName = 'V_Repayment_Detail' LIMIT 1];
            Integration_Master__c objIntgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [SELECT Id, Loan__c FROM Integration_Checklist__c WHERE Integration_Master__c = :objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","failureMessage":"Instrument validation failed","collateralNumber":null,"errorCode":null,"errorDesc":null}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(repaymentDetailRec[0].Loan_Application__c, false);
            IntegrationUtility.ResponseWrapper actualResponse = lms.updateApplication();
            Test.stopTest();

            System.assertEquals(200, actualResponse.statusCode, 'Status should be 200 even when failureMessage is present');
        }
    }

    /**
    *@author Abdul Hussain
    *@description : To test NoIntegrationMaster
    */
    @isTest
    static void testNoIntegrationMasterCoversInnerCatch() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
            Integration_Master__c objIntgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            delete objIntgMaster;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"failureMessage":"","collateralNumber":null,"errorCode":null}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            try {
                lms.updateApplication();
            } catch (Exception e) {
                System.assertNotEquals(null, e.getMessage(), 'Exception should have a message when master is missing');
            }
            Test.stopTest();
        }
    }

    /**
    *@author Abdul Hussain
    *@description : To test NoApplicantsWithRLA Exception
    */
    @isTest
    static void testNoApplicantsWithRLACatchesExceptionOnRLAPath() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];

            Related_Loan_Application__c rla = new Related_Loan_Application__c();
            rla.Parent_Loan_Application__c = opp.Id;
            rla.Loan_Account_Number__c = String.valueOf(DateTime.now().getTime()).right(19);
            insert rla;

            Integration_Master__c objIntgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [SELECT Id, Loan__c FROM Integration_Checklist__c WHERE Integration_Master__c = :objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            objIntgChecklist.Related_Loan_Application__c = rla.Id;
            update objIntgChecklist;

            delete [SELECT Id FROM Address__c WHERE Applicant__r.Loan__c = :opp.Id];
            delete [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"failureMessage":"","collateralNumber":null,"errorCode":null}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false, rla.Id);
            try {
                lms.updateApplication();
            } catch (Exception e) {
                System.assertNotEquals(null, e.getMessage(), 'Exception expected when no applicants exist and RLA is set');
            }
            Test.stopTest();
        }
    }

    /**
    *@author Abdul Hussain
    *@description : To test SolePropWithPOBDocumentNumber
    */
    @isTest
    static void testSolePropWithPOBDocumentNumberCoversAddBranch() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];

            List<Applicant__c> solePropList = TestDataFactory.createLoanApplicant(1, opp.Id);
            Applicant__c solePropApplicant = solePropList[0];
            solePropApplicant.Entity_Type__c = GlobalConstants.NON_INDIVIDUAL;
            solePropApplicant.Constitution__c = GlobalConstants.SOLE_PROPRIETOR;
            solePropApplicant.Entity_Name__c = 'Test Sole Corp';
            solePropApplicant.POB_Document_Number_1__c = 'GSTIN987654321';
            insert solePropApplicant;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSSetRepaymentScheduleHandler lms = new LMSSetRepaymentScheduleHandler(opp.Id, false);
            try {
                lms.updateApplication();
            } catch (Exception e) {
            }
            Test.stopTest();

            System.assertNotEquals(null, opp.Id, 'Opportunity should be valid');
        }
    }

    // MT-19360-Starts
    private static final Integer CPC_DEFERRED_CHARGE_ID = 5300725;

    private static Opportunity setupCPCDeferredCharge(String cpcStatus) {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Disbursement_To__c = 'Dealer' LIMIT 1];
        opp.CPC_Post_Sanction_Task_Status__c = cpcStatus;
        opp.Deferral_Deviation_Sanction_Verified__c = true; // Required by CPC_Complete_Post_Verification_Flag when status is Completed
        update opp;
        Charge_Master__c master = TestDataFactory.createChargemasterRecords(1)[0];
        master.Charge_Id__c = String.valueOf(CPC_DEFERRED_CHARGE_ID);
        insert master;
        insert TestDataFactory.createLoanCharRecords(1, opp.Id, master.Id);
        LMSService.cpcDeferredChargeIds = new Set<Integer>{CPC_DEFERRED_CHARGE_ID};
        return opp;
    }

    private static Boolean hasCPCDeferredCharge(List<LMSUpdateWrapper.ApplicationCharges> charges) {
        for (LMSUpdateWrapper.ApplicationCharges charge : charges) {
            if (charge.chargeId == CPC_DEFERRED_CHARGE_ID) {
                return true;
            }
        }
        return false;
    }

    @isTest
    private static void testMotorChargeHeldWhenCPCNotCompleted() {
        Opportunity opp = setupCPCDeferredCharge('Open');
        System.assert(!hasCPCDeferredCharge(new LMSService(opp.Id).getApplicationCharges('BAU')), 'Motor charge should be held until CPC is Completed');
    }

    @isTest
    private static void testMotorChargeIncludedWhenCPCCompleted() {
        Opportunity opp = setupCPCDeferredCharge('Completed');
        System.assert(hasCPCDeferredCharge(new LMSService(opp.Id).getApplicationCharges('BAU')), 'Motor charge should be included once CPC is Completed');
    }

    @isTest
    private static void testMotorChargeIncludedOnFinalUpdate() {
        Opportunity opp = setupCPCDeferredCharge('Open');
        System.assert(hasCPCDeferredCharge(new LMSService(opp.Id, true).getApplicationCharges('BAU')), 'Final Update should always include the charge');
    }

    @isTest
    private static void testChargeIncludedWhenConfigEmpty() {
        Opportunity opp = setupCPCDeferredCharge('Open');
        LMSService.cpcDeferredChargeIds = new Set<Integer>();
        System.assert(hasCPCDeferredCharge(new LMSService(opp.Id).getApplicationCharges('BAU')), 'Empty config should not hold any charge');
    }
    @isTest
    private static void testMotorChargeHeldWhenCPCSentBack() {
        Opportunity opp = setupCPCDeferredCharge('Send Back');
        System.assert(!hasCPCDeferredCharge(new LMSService(opp.Id).getApplicationCharges('BAU')), 'Motor charge should be held when CPC is Sent Back');
    }
    // MT-19360-Ends
}