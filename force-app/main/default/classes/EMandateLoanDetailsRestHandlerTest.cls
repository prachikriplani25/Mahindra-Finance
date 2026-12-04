/**
 * @description       : This is test class for EMandateLoanDetailsRestHandler
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 10-08-2026
 * @last modified by  : Abdul Hussain
**/
@isTest
public with sharing class EMandateLoanDetailsRestHandlerTest {
    /**
    * @description Setting up data for test methods
    * @author Rohit Goel | 08-10-2023 
    **/
	@testSetup
    public static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        loanApplication[0].Loan_Account_Number__c = 'LOAN00001';
        loanApplication[0].Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_ACH;
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        Insert loanapplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        bankingDetailsList[0].Mandate_Status__c = 'Requested';
        bankingDetailsList[0].Mode_for_ACH_Mandate__c = 'E-Mandate';
        Insert bankingDetailsList;
        List<Repayment_Detail__c> repayment = TestDataFactory.createRepaymentDetailRecords(1,loanApplication[0].Id);
        insert repayment;
        List<Loan_Asset__c> loanAsset = TestDataFactory.createloanAssetRecords(1);
        loanAsset[0].Loan__c  = loanApplication[0].Id;
        insert loanAsset;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterPennyDrop();
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = loanapplicant[0].Id; 
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        insert lstChecklist;
    }
    
    /**
    * @description Positive Scenario method
    * @author Rohit Goel | 08-10-2023 
    **/
	@isTest
    static void testDocumentRestService(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c from Opportunity where id = : applicantList[0].Loan__c LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"requestNo":"'+applicantList[0].Applicant_Id__c+'" , "callingSystem":"'+bankingDetailsList[0].Banking_Detail_Id__c+'" }';
        String requestBody='{'+
		'"requestNo":"'+ opp.Loan_Account_Number__c +'",'+
		'"callingSystem": "Salesforce",'+
		'"requestType": "PREDO"'+
		'}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        //EMandateLoanDetailsRestHandler.ResponseWrapper res = (EMandateLoanDetailsRestHandler.ResponseWrapper) JSON.deserialize(response.responseBody.toString(),EMandateLoanDetailsRestHandler.ResponseWrapper.class);
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM001', res.responseCode, 'Response Code matches');
    }
    /**
    * @description Negative Scenario method
    * @author Rohit Goel | 08-10-2023 
    **/
    @isTest
    static void testIncorrectRequest(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c from Opportunity where id = : applicantList[0].Loan__c LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"requestNo":"'+applicantList[0].Applicant_Id__c+'" , "callingSystem":"'+bankingDetailsList[0].Banking_Detail_Id__c+'" }';
        String requestBody='{'+
		'"requestNo":"'+ opp.Loan_Account_Number__c +'",'+
		'"requestType": "PREDO"'+
		'}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        //EMandateLoanDetailsRestHandler.ResponseWrapper res = (EMandateLoanDetailsRestHandler.ResponseWrapper) JSON.deserialize(response.responseBody.toString(),EMandateLoanDetailsRestHandler.ResponseWrapper.class);
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM400', res.responseCode, 'Response Code matches');
    }
    /**
    * @description Negative Scenario method
    * @author Rohit Goel | 08-10-2023 
    **/
    @isTest
    static void testWrongId(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"requestNo":"'+applicantList[0].Applicant_Id__c+'" , "callingSystem":"'+bankingDetailsList[0].Banking_Detail_Id__c+'" }';
        String requestBody='{'+
		'"requestNo":"'+ '1'+bankingDetailsList[0].Banking_Detail_Id__c +'",'+
        '"callingSystem": "Salesforce",'+
		'"requestType": "PREDO"'+
		'}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        //EMandateLoanDetailsRestHandler.ResponseWrapper res = (EMandateLoanDetailsRestHandler.ResponseWrapper) JSON.deserialize(response.responseBody.toString(),EMandateLoanDetailsRestHandler.ResponseWrapper.class);
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM002', res.responseCode, 'Response Code matches');
    }
    /**
    * @description No record found negative scenario
    * @author Rohit Goel | 08-10-2023 
    **/
    @isTest
    static void testnoBankingRecordFound(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c from Opportunity where id = : applicantList[0].Loan__c LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"requestNo":"'+applicantList[0].Applicant_Id__c+'" , "callingSystem":"'+bankingDetailsList[0].Banking_Detail_Id__c+'" }';
        String requestBody='{'+
		'"requestNo":"'+ opp.Loan_Account_Number__c +'",'+
        '"callingSystem": "Salesforce",'+
		'"requestType": "PREDO"'+
		'}';
        DELETE bankingDetailsList;
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        //EMandateLoanDetailsRestHandler.ResponseWrapper res = (EMandateLoanDetailsRestHandler.ResponseWrapper) JSON.deserialize(response.responseBody.toString(),EMandateLoanDetailsRestHandler.ResponseWrapper.class);
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM002', res.responseCode, 'Response Code matches');
    }
    /**
    * @description Opportunity Stage is Cancelled
    * @author Rohit Goel | 08-10-2023 
    **/
    @isTest
    static void testOpportunityClosedState(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c from Opportunity where id = : applicantList[0].Loan__c LIMIT 1];
        opp.StageName = GlobalConstants.CANCELLED;
        UPDATE opp;
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"requestNo":"'+applicantList[0].Applicant_Id__c+'" , "callingSystem":"'+bankingDetailsList[0].Banking_Detail_Id__c+'" }';
        String requestBody='{'+
		'"requestNo":"'+ opp.Loan_Account_Number__c +'",'+
        '"callingSystem": "Salesforce",'+
		'"requestType": "PREDO"'+
		'}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        //EMandateLoanDetailsRestHandler.ResponseWrapper res = (EMandateLoanDetailsRestHandler.ResponseWrapper) JSON.deserialize(response.responseBody.toString(),EMandateLoanDetailsRestHandler.ResponseWrapper.class);
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM003', res.responseCode, 'Response Code matches');
    }
    /**
    * @description Mandate Status is Failed (Negative Scenario)
    * @author Rohit Goel | 08-10-2023 
    **/
    @isTest
    static void testwithRepaymentModeCash(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        bankingDetailsList[0].Mandate_Status__c = 'Started';
        UPDATE bankingDetailsList;
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c,Repayment_Mode__c from Opportunity where id = : applicantList[0].Loan__c LIMIT 1];
        opp.Repayment_Mode__c = 'Cash';
        update opp;
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        //String requestBody = '{"requestNo":"'+applicantList[0].Applicant_Id__c+'" , "callingSystem":"'+bankingDetailsList[0].Banking_Detail_Id__c+'" }';
        String requestBody='{'+
		'"requestNo":"'+ opp.Loan_Account_Number__c +'",'+
        '"callingSystem": "Salesforce",'+
		'"requestType": "PREDO"'+
		'}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        //EMandateLoanDetailsRestHandler.ResponseWrapper res = (EMandateLoanDetailsRestHandler.ResponseWrapper) JSON.deserialize(response.responseBody.toString(),EMandateLoanDetailsRestHandler.ResponseWrapper.class);
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM002', res.responseCode, 'Response Code matches');
    }
    /**
    * @description Mandate Status as Rejected
    * @author Rohit Goel | 08-10-2023 
    **/
    @isTest
    static void testRejectedMandateSTatus(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        bankingDetailsList[0].Mandate_Status__c = GlobalConstants.REJECT;
        UPDATE bankingDetailsList;
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c,Repayment_Mode__c from Opportunity where id = : applicantList[0].Loan__c LIMIT 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody='{'+
		'"requestNo":"'+ opp.Loan_Account_Number__c +'",'+
        '"callingSystem": "Salesforce",'+
		'"requestType": "PREDO"'+
		'}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM001', res.responseCode, 'Response Code matches');
    }

    /**
    * @description Penny Drop succeeded with name_at_bank — customerName should be the Penny Drop verified name from Name_as_per_Bank__c
    * @author Abdul Hussain | 10-08-2026 
    **/
    @isTest
    static void testCustomerNameFromPennyDropSuccess(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c From Applicant__c WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        bankingDetailsList[0].Account_Verification_Tool_Status__c = GlobalConstants.SUCCESS;
        bankingDetailsList[0].Name_as_per_Bank__c = 'Penny Drop Verified Name';
        UPDATE bankingDetailsList;
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c from Opportunity where id = :applicantList[0].Loan__c LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"requestNo":"' + opp.Loan_Account_Number__c + '","callingSystem":"Salesforce","requestType":"PREDO"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM001', res.responseCode, 'Response Code matches');
        System.assertEquals('Penny Drop Verified Name', res.customerName, 'Customer name should be Penny Drop verified name from Name_as_per_Bank__c');
    }

    /**
    * @description Penny Drop failed — customerName should fall back to applicant full name
    * @author Abdul Hussain | 10-08-2026 
    **/
    @isTest
    static void testCustomerNameFallbackWhenPennyDropFails(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c,Applicant_Full_Name__c From Applicant__c WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        bankingDetailsList[0].Account_Verification_Tool_Status__c = null;
        bankingDetailsList[0].Name_as_per_Bank__c = null;
        UPDATE bankingDetailsList;
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c from Opportunity where id = :applicantList[0].Loan__c LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"requestNo":"' + opp.Loan_Account_Number__c + '","callingSystem":"Salesforce","requestType":"PREDO"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM001', res.responseCode, 'Response Code matches');
        System.assertEquals(applicantList[0].Applicant_Full_Name__c, res.customerName, 'Customer name should fall back to applicant full name');
    }

    /**
    * @description Penny Drop succeeded but no name returned — customerName should fall back to applicant full name
    * @author Abdul Hussain | 10-08-2026 
    **/
    @isTest
    static void testCustomerNameFallbackWhenPennyDropSuccessNoName(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Loan__c,Applicant_Full_Name__c From Applicant__c WHERE CreatedDate = TODAY Limit 1];
        List<Banking_Detail__c> bankingDetailsList = [SELECT Id,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        bankingDetailsList[0].Account_Verification_Tool_Status__c = GlobalConstants.SUCCESS;
        bankingDetailsList[0].Name_as_per_Bank__c = null;
        UPDATE bankingDetailsList;
        Opportunity opp = [SELECT Id,StageName,Loan_Account_Number__c from Opportunity where id = :applicantList[0].Loan__c LIMIT 1];
        RestRequest request = new RestRequest();
        request.requestURI = 'action/getLoanDetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"requestNo":"' + opp.Loan_Account_Number__c + '","callingSystem":"Salesforce","requestType":"PREDO"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response = response;
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            FOSIntegrationRestService.doPost();
            Test.stopTest();
        }
        EMandateLoanDetailsRestHandler.ResponseWrapper res = EMandateLoanDetailsRestHandler.parse(response.responseBody.toString());
        System.assertEquals('EM001', res.responseCode, 'Response Code matches');
        System.assertEquals(applicantList[0].Applicant_Full_Name__c, res.customerName, 'Customer name should fall back to applicant full name when Penny Drop returned no name');
    }
}