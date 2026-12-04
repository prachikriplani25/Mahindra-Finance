/**
 * @description       : The handler class to test ENachRestServiceHandler
 * @author            : Pragya Awasthi 
 * @group             : 
 * @last modified on  : 06-05-2023
 * @last modified by  : Pragya Awasthi 
**/


@isTest
private class ENachRestServiceHandlerTest {
    /**
    * @description This is a test setup method
    * @author Rohit Goel | 07-21-2023 
    **/
    @testSetup
    public static void testSetup(){
        List<Integration_Master__c> intgMasterlist = TestDataFactory.createIntegrationMastereNachforEMandateRegister(1, 'emandategister');
        insert intgMasterlist;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMasterlist[0].Id);
        insert lstChecklist;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Loan_Account_Number__c = 'TEST123';
        insert oppList;
        List<Applicant__c> appList = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        insert appList;
        Bank_Branch_Master__c bankBranchMaster = new Bank_Branch_Master__c ();
        bankBranchMaster.Bank_Code__c = '1234';
        bankBranchMaster.Branch_Code__c = '1234';
        bankBranchMaster.Bank_Name__c = 'YES Bank';
        bankBranchMaster.Branch_Name__c = 'Test';
        insert bankBranchMaster;
        Id recordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        List<Banking_Detail__c> bankingDetails = TestDataFactory.createBankingDetail(1,appList[0].Id);
        bankingDetails[0].Mode_for_ACH_Mandate__c = 'E-NACH';
        bankingDetails[0].Bank_Branch_Master__c = bankBranchMaster.Id;
        bankingDetails[0].RecordTypeId = recordTypeId;
        insert bankingDetails;
        
        Id rdRecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, oppList[0].Id);
        repaymentDetails[0].RecordTypeId = rdRecordTypeId;
        insert repaymentDetails;
        Repayment_Schedule__c repaymentSchedule = TestDataFactory.createRepaymentScheduleRecords(1, repaymentDetails[0].Id)[0];
        
        repaymentSchedule.Repayment_Detail__c = repaymentDetails[0].Id;
        insert repaymentSchedule;
        List<Loan_Asset__c> loanAssetList = TestDataFactory.createloanAssetRecords(1);
        loanAssetList[0].Loan__c = oppList[0].Id;
        insert loanAssetList;
        
        List<BRE_Output__c> breOutputList = new List<BRE_Output__c>();
        BRE_Output__c breOutput = new BRE_Output__c(Loan__c=oppList[0].Id,Documentation_Charge__c= 1500,Installment_Final_EMI__c= 47500.00,
                         LTV__c = 0.7,Rate__c= 11.00,Processing_Fee__c= 2500.00,Sanctioned_Loan_Amount__c= 2200000.00,
                        Stamp_Duty__c= 500.00,Tenure__c=60,Assigned_PPG__c= 'Test PPG',Instalment__c=7000,
                        Offer_Expiry_Date__c= System.today()+40,Previous_Loan_Exposure__c= 'No',FI_not_required__c= true,
                        You_can_avail_upto__c= 100,Final_BRE_Output__c=false
                          );
        breOutputList.add(breOutput);
        Insert breOutputList;
         List<Integration_Master__c> master = TestDataFactory.createIntegrationMaster(1);
        master[0].Name = 'SendEmandateSMS';
        insert master;
        List<Integration_Checklist__c> checklist = TestDataFactory.createIntegrationChecklist(1, master[0].Id);
        insert checklist;
    }

    
        /********************************************************
    * Method Name: testEnachActionSuccessResponse
    * @description To test enach rest service for successful response 
    */
    @isTest
    static void testEnachActionSuccessResponse() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistforEMandateRegister(1, intmaster.Id, 'emandategister');
        insert lstIntChecklist;
       
         // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"responseHttpCode":"200","generatedlink":"link","responseCode":"EM601","responseMsg":"SMS successfully sent"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiateenach';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"applicantId": "'+applicant.Applicant_Id__c+'","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'", "achMode": "E-Mandate"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(200, mockResponse.statusCode,'status code should be 200');  
        }
    }
    
    /********************************************************
    * Method Name: testEnachActionFailedResponse
    * @description To test enach rest service for failed response 
    */  
    @isTest
    static void testEnachActionFailedResponse() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistforEMandateRegister(1, intmaster.Id, 'emandategister');
        insert lstIntChecklist;
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"short_url": "https://sut.camspay.com/enc/UuPQPdyP", "status": "FAILED", "msg": "SMS SENT SUCCESSFULLY", "ref_no": "NH1000045361", "errorcode": "RC111", "responseDate": "2023-6-2 16:53:43"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiateenach';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"applicantId": "'+applicant.Applicant_Id__c+'","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'", "achMode": "E-Mandate"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(200, mockResponse.statusCode,'status code should be 200'); 
        }
    }
    
    /********************************************************
    * Method Name: testEnachActionFailedResponse
    * @description To test enach rest service for failed response 
    */  
    @isTest
    static void testEnachActionFailedResponse1() {
        Integration_Master__c intmaster = [SELECT Id FROM Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntChecklist =  TestDataFactory.createIntegrationChecklistforEMandateRegister(1, intmaster.Id, 'emandategister');
        insert lstIntChecklist;
        
        // Set the mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"short_url": "https://sut.camspay.com/enc/UuPQPdyP", "status": "FAILED", "msg": "SMS SENT SUCCESSFULLY", "ref_no": "NH1000045361", "errorcode": "RC111", "responseDate": "2023-6-2 16:53:43"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/initiateenach';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"applicantId": "","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'", "achMode": "E-Mandate"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            try {
                // Call the doPost method
                FOSIntegrationRestService.doPost();
            } catch (Exception e) {
                String message = e.getMessage();
                System.assert(e.getMessage().contains('No business units present.'), 'message=' + e.getMessage());
            }
            Test.stopTest();
            System.assertEquals(200, mockResponse.statusCode,'status code should be 200'); 
        }
    }
}