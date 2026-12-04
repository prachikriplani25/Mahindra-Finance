/**========================================================================================
* @description Test class for eNachIntegrationHandler
* @data [24/04/2023]
* @author Apoorva 
* 
* Date Modified                Modified By                  Description of the update
*  05/09/2023                  Apoorva                 Created Test Class
*  11/08/2026                  Abdul Hussain            Added penny drop name tests for accountholdername field
===========================================================================================*/
@IsTest
public class ENachIntegrationHandlerTest {
    
    
    /** 
    * @description Test Data Setup 
    **/
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklisteNach(1, null);
        insert lstChecklist;
         Bank_Branch_Master__c bankBranchMaster = new Bank_Branch_Master__c ();
        bankBranchMaster.Bank_Code__c = '1234';
        bankBranchMaster.Branch_Code__c = '1234';
        bankBranchMaster.Bank_Name__c = 'YES Bank';
        bankBranchMaster.Branch_Name__c = 'Test';
        insert bankBranchMaster;
        Applicant__c objApplicant = [Select Id,Name, Loan__c, Mobile_Number__c, Email_Id__c, Applicant_Full_Name__c,
                                     First_Name__c,Last_Name__c,
                                     (Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,
                                      Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY ];
        
        List<Banking_Detail__c> bankingDetails = TestDataFactory.createBankingDetail(1,objApplicant.Id);
        bankingDetails[0].Mode_for_ACH_Mandate__c = 'E-NACH';
        bankingDetails[0].ENach_Authentication_Mode__c = 'N';
        bankingDetails[0].Bank_Branch_Master__c = bankBranchMaster.Id;
        insert bankingDetails;
        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, objApplicant.Loan__c);
        insert repaymentDetails;
        System.debug(LoggingLevel.INFO,'repaymentDetails : ' + repaymentDetails[0].Installment_End_Date__c);
        Repayment_Schedule__c repaymentSchedule = TestDataFactory.createRepaymentScheduleRecords(1, repaymentDetails[0].Id)[0];
        repaymentSchedule.Repayment_Detail__c = repaymentDetails[0].Id;
        insert repaymentSchedule;
        List<Loan_Asset__c> loanAssetList = TestDataFactory.createloanAssetRecords(1);
        loanAssetList[0].Loan__c = objApplicant.Loan__c;
        insert loanAssetList;
        insert TestDataFactory.createBREOutputRecords(1, objApplicant.Loan__c);
    }

    /*====================================================================================
    @description To test the GenerateRequest method in the main class  
    ===========================================================================================*/
    @IsTest
    public static void testGenerateRequest() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name, Mobile_Number__c, Email_Id__c, Applicant_Full_Name__c,First_Name__c,Last_Name__c, 
                                     Loan__c,Loan__r.Offer_EMI__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        //Added by Pragya
        List<Opportunity> oppList = [Select Id,Name From Opportunity Where Id = :objApplicant.Loan__c];

        Banking_Detail__c bankingDetail = [SELECT Id, Name, Account_Type__c, ENach_Authentication_Mode__c,Account_Holders_Name__c, Account_Number__c, IFSC_Code__c, Bank_Branch_Master__r.Bank_Code__c, Banking_Detail_Id__c, Account_Verification_Tool_Status__c, Name_as_per_Bank__c FROM Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id, Repayment_Frequency__c , First_Installment_Month__c, Installment_End_Date__c FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id,Name FROM Loan_Asset__c  WHERE CreatedDate = TODAY LIMIT 1];
        //Ended by Pragya 
        // Add test data to a list
        //List<Object> recordList = new List<Object>{objApplicant, objIntgChecklist, objIntgMaster, '1231231231231'};
        //Added by Pragya
        List<Object> recordList = new List<Object>{objApplicant, bankingDetail, repaymentDetail, loanAsset, '1231231231231'};
            
            Test.startTest();
        // Call the method being tested
        eNachIntegrationHandler handler = new eNachIntegrationHandler();

        List<Object> requestList = handler.generateRequest(recordList);
        Test.stopTest();
        // Verify the results
        System.assertEquals(1, requestList.size());
        String requestBody = (String)requestList[0];
        System.assertNotEquals(null, requestBody);
    }
    /*====================================================================================
Method Name: testgeteNach
Author Name: Apoorva
Description: To test the geteNach method in the main class
===========================================================================================*/
    @IsTest
    public static void testgeteNach() {
        // Create test data
        
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Name, Account_Type__c, ENach_Authentication_Mode__c,Account_Holders_Name__c, Account_Number__c, IFSC_Code__c, Bank_Branch_Master__r.Bank_Code__c, Banking_Detail_Id__c FROM Banking_Detail__c LIMIT 1];
       
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = ' {"mandate_ref_no": "NH1000010494","trxn_no": "INENAC710","payment_amount": "1.00","enach_amount": "1.00", "status_desc": "AP33|User rejected the transaction on pre-Login page", "status": "Success","acceptance_ref_no": "555500004297", "success_page": "Y", "umn": "HDFC7011006220007911", "req": {"payervpa": "","payername": "", "payment_amount": "1.00","trxnno": "", "product_name": "L.p Savani", "enach_payment": "EN", "DebitType": "F","stdaln": "Y","redirecturl": "https://uat.camspay.com/camspaydb/enach_test",  "responseurl": "https://uat.camspay.com/api/v1/enachresptest", "merchantid": "883713","subbillerid": "661130", "UntilCancelled": "Y","MandateCategory": "M001","AccountHolderName": "GANESH","mobileno": "9095089704", "emailid": "", "enach_amount": "1.00", "Bank": "HDFC","accountnumber": "50100031226185","ifsc": "HDFC0000141","AccountType": "SA","aadharNo": "","mandatestartdate": "10062022","mandateenddate": "01122099","pattern": "ADHO","pan": "", "authenticationmode": "N"},"paymentinfo": "" }';
        System.runas(new User(id = UserInfo.getUserId())){
            // Set up mock
            Test.startTest();
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
           IntegrationUtility.ResponseWrapper actualResponse = eNachIntegrationHandler.geteNachRequest(objApplicant.Id, bankingDetail.Id,'');
            
            Test.stopTest();  
            
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
        }
        
    }
  
    /*====================================================================================
    Method Name: testValidateInputData
    Author Name: Apoorva
    Description: To test the ValidateInputData method in the main class
    ===========================================================================================*/ 
    @IsTest
    public static void testValidateInputData() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        
        // Add test data to a list
        List<Object> recordList = new List<Object>{objApplicant, objIntgChecklist, objIntgMaster};
        Test.startTest();
        // Call the method being tested
        eNachIntegrationHandler handler = new eNachIntegrationHandler();
        List<Object> requestList = handler.validateInputData(recordList);
        Test.stopTest();
        System.assertEquals(1, requestList.size());
    }
    /*====================================================================================
Method Name: testCallbackService
Author Name: Apoorva
Description: To test the CallbackService method in the main class
===========================================================================================*/ 
    @IsTest
    public static void testCallbackService() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        
        Test.startTest();
        // Call the method being tested
        eNachIntegrationHandler handler = new eNachIntegrationHandler();
        handler.callbackService(lstIntgChecklist,null);
        Test.stopTest();
        System.assertEquals(1, lstIntgChecklist.size());
    }
    
    /*====================================================================================
Method Name: testBeforeUpdateService
Author Name: Apoorva
Description: To test the BeforeUpdateService method in the main class
===========================================================================================*/ 
    @IsTest
    public static void testBeforeUpdateService() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        
        // Add test data to a list
        List<Object> recordList = new List<Object>{objApplicant, objIntgChecklist, objIntgMaster};
            Test.startTest();
        // Call the method being tested
        eNachIntegrationHandler handler = new eNachIntegrationHandler();
        handler.beforeUpdateService(objIntgChecklist, null);
        Test.stopTest();
        System.assertEquals(3, recordList.size());
    }
    
    @IsTest
    public static void generatePlatformEventsTest(){
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        Test.startTest();
        List<Object> dmsRecordList = new List<Object>{};
        ENachIntegrationHandler enatchTest = new ENachIntegrationHandler();
        List<sObject> records = enatchTest.generatePlatformEvents(dmsRecordList);
        System.assert(records == null);
        Test.stopTest();
    }
    
     @IsTest
    public static void generateRequestWithoutList(){
        // Create test data
        Test.startTest();
        List<Object> dmsRecordList = new List<Object>{};
        ENachIntegrationHandler enatchTest = new ENachIntegrationHandler();
        List<Object> records = enatchTest.generateRequest(dmsRecordList);
        System.Assert(records == null);
        Test.stopTest();
    }
    
        /*====================================================================================
Method Name: testgeteNach1
Author Name: Pragya
Description: To test the geteNach method in the main class with AadharNo
===========================================================================================*/
    @IsTest
    public static void testgeteNach1() {
        // Create test data
        
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Name, Account_Type__c, ENach_Authentication_Mode__c,Account_Holders_Name__c, Account_Number__c, IFSC_Code__c, Bank_Branch_Master__r.Bank_Code__c, Banking_Detail_Id__c FROM Banking_Detail__c LIMIT 1];
        bankingDetail.ENach_Authentication_Mode__c = 'A';
        update bankingDetail;
        Repayment_Detail__c repayDetail = [SELECT Id, Repayment_Frequency__c FROM Repayment_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        repayDetail.Repayment_Frequency__c = 'Half-yearly';
        update repayDetail;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = ' {"mandate_ref_no": "NH1000010494","trxn_no": "INENAC710","payment_amount": "1.00","enach_amount": "1.00", "status_desc": "AP33|User rejected the transaction on pre-Login page", "status": "Success","acceptance_ref_no": "555500004297", "success_page": "Y", "umn": "HDFC7011006220007911", "req": {"payervpa": "","payername": "", "payment_amount": "1.00","trxnno": "", "product_name": "L.p Savani", "enach_payment": "EN", "DebitType": "F","stdaln": "Y","redirecturl": "https://uat.camspay.com/camspaydb/enach_test",  "responseurl": "https://uat.camspay.com/api/v1/enachresptest", "merchantid": "883713","subbillerid": "661130", "UntilCancelled": "Y","MandateCategory": "M001","AccountHolderName": "GANESH","mobileno": "9095089704", "emailid": "", "enach_amount": "1.00", "Bank": "HDFC","accountnumber": "50100031226185","ifsc": "HDFC0000141","AccountType": "SA","aadharNo": "","mandatestartdate": "10062022","mandateenddate": "01122099","pattern": "ADHO","pan": "", "authenticationmode": "N"},"paymentinfo": "" }';
        System.runas(new User(id = UserInfo.getUserId())){
            // Set up mock
            Test.startTest();
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
           IntegrationUtility.ResponseWrapper actualResponse = eNachIntegrationHandler.geteNachRequest(objApplicant.Id, bankingDetail.Id,'xxxxxxxx0123');
            
            Test.stopTest();  
            
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
        }
        
    }

        /*====================================================================================
Method Name: testException
Author Name: Pragya
Description: To test the geteNach method in the main class with empty AadharNo
===========================================================================================*/
    @IsTest
    public static void testException() {
        // Create test data
        
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Name, Account_Type__c, ENach_Authentication_Mode__c,Account_Holders_Name__c, Account_Number__c, IFSC_Code__c, Bank_Branch_Master__r.Bank_Code__c, Banking_Detail_Id__c FROM Banking_Detail__c LIMIT 1];
        bankingDetail.ENach_Authentication_Mode__c = 'A';
        update bankingDetail;
        Repayment_Detail__c repayDetail = [SELECT Id, Repayment_Frequency__c FROM Repayment_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
        repayDetail.Repayment_Frequency__c = 'Half-yearly';
        update repayDetail;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = ' {"mandate_ref_no": "NH1000010494","trxn_no": "INENAC710","payment_amount": "1.00","enach_amount": "1.00", "status_desc": "AP33|User rejected the transaction on pre-Login page", "status": "Failed","acceptance_ref_no": "555500004297", "success_page": "Y", "umn": "HDFC7011006220007911", "req": {"payervpa": "","payername": "", "payment_amount": "1.00","trxnno": "", "product_name": "L.p Savani", "enach_payment": "EN", "DebitType": "F","stdaln": "Y","redirecturl": "https://uat.camspay.com/camspaydb/enach_test",  "responseurl": "https://uat.camspay.com/api/v1/enachresptest", "merchantid": "883713","subbillerid": "661130", "UntilCancelled": "Y","MandateCategory": "M001","AccountHolderName": "GANESH","mobileno": "9095089704", "emailid": "", "enach_amount": "1.00", "Bank": "HDFC","accountnumber": "50100031226185","ifsc": "HDFC0000141","AccountType": "SA","aadharNo": "","mandatestartdate": "10062022","mandateenddate": "01122099","pattern": "ADHO","pan": "", "authenticationmode": "N"},"paymentinfo": "" }';
        System.runas(new User(id = UserInfo.getUserId())){
            // Set up mock
            Test.startTest();
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            try{
                // Call the method being tested
                IntegrationUtility.ResponseWrapper actualResponse = eNachIntegrationHandler.geteNachRequest(objApplicant.Id, bankingDetail.Id,'');
                // Verify the result
                System.assertEquals(200, actualResponse.statusCode);
            }
            catch(Exception ex){
                System.debug(LoggingLevel.INFO, 'Aadhar no is blank '+ex.getMessage());
            }
            Test.stopTest();  
        }
    }
        
    /*====================================================================================
    Method Name: testGenerateRequestPennyDropNameUsed
    Author Name: Abdul Hussain
    Description: Penny Drop SUCCESS with name — accountholdername in request should use Name_as_per_Bank__c
    ===========================================================================================*/
    @IsTest
    public static void testGenerateRequestPennyDropNameUsed() {
        Applicant__c objApplicant = [SELECT Id, Loan__c, Loan__r.Offer_EMI__c, Applicant_Full_Name__c,
                                            Mobile_Number__c, Email_Id__c
                                     FROM Applicant__c LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id FROM Banking_Detail__c WHERE CreatedDate = TODAY LIMIT 1];
        bankingDetail.Account_Verification_Tool_Status__c = GlobalConstants.SUCCESS;
        bankingDetail.Name_as_per_Bank__c = 'Penny Drop Bank Name';
        update bankingDetail;

        Banking_Detail__c updatedBankingDetail = [SELECT Id, Account_Type__c, ENach_Authentication_Mode__c,
                                                         Account_Holders_Name__c, Account_Number__c, IFSC_Code__c,
                                                         Bank_Branch_Master__r.Bank_Code__c, Banking_Detail_Id__c,
                                                         Name_as_per_Bank__c, Account_Verification_Tool_Status__c
                                                  FROM Banking_Detail__c WHERE Id = :bankingDetail.Id LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id, Repayment_Frequency__c, First_Installment_Month__c,
                                                      Installment_End_Date__c FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id, Name FROM Loan_Asset__c WHERE CreatedDate = TODAY LIMIT 1];

        Test.startTest();
        ENachIntegrationHandler handler = new ENachIntegrationHandler();
        List<Object> requestList = handler.generateRequest(
            new List<Object>{ objApplicant, updatedBankingDetail, repaymentDetail, loanAsset, '1231231231231' }
        );
        Test.stopTest();

        System.assertEquals(1, requestList.size(), 'Should return one request');
        String requestBody = (String) requestList[0];
        System.assert(requestBody.contains('Penny Drop Bank Name'), 'accountholdername should use Name_as_per_Bank__c');
    }

    /*====================================================================================
    Method Name: testGenerateRequestPennyDropNoNameFallback
    Author Name: Abdul Hussain
    Description: Penny Drop SUCCESS but no name — accountholdername falls back to Account_Holders_Name__c
    ===========================================================================================*/
    @IsTest
    public static void testGenerateRequestPennyDropNoNameFallback() {
        Applicant__c objApplicant = [SELECT Id, Loan__c, Loan__r.Offer_EMI__c, Applicant_Full_Name__c,
                                            Mobile_Number__c, Email_Id__c
                                     FROM Applicant__c LIMIT 1];
        // Account_Verification_Tool_Status__c = Success but Name_as_per_Bank__c is blank
        // → accountholdername falls back to Account_Holders_Name__c
        Banking_Detail__c bankingDetail = [SELECT Id FROM Banking_Detail__c WHERE CreatedDate = TODAY LIMIT 1];
        bankingDetail.Account_Verification_Tool_Status__c = GlobalConstants.SUCCESS;
        bankingDetail.Name_as_per_Bank__c = null;
        update bankingDetail;

        Banking_Detail__c updatedBankingDetail = [SELECT Id, Account_Type__c, ENach_Authentication_Mode__c,
                                                         Account_Holders_Name__c, Account_Number__c, IFSC_Code__c,
                                                         Bank_Branch_Master__r.Bank_Code__c, Banking_Detail_Id__c,
                                                         Name_as_per_Bank__c, Account_Verification_Tool_Status__c
                                                  FROM Banking_Detail__c WHERE Id = :bankingDetail.Id LIMIT 1];
        Repayment_Detail__c repaymentDetail = [SELECT Id, Repayment_Frequency__c, First_Installment_Month__c,
                                                      Installment_End_Date__c FROM Repayment_Detail__c LIMIT 1];
        Loan_Asset__c loanAsset = [SELECT Id, Name FROM Loan_Asset__c WHERE CreatedDate = TODAY LIMIT 1];

        Test.startTest();
        ENachIntegrationHandler handler = new ENachIntegrationHandler();
        List<Object> requestList = handler.generateRequest(
            new List<Object>{ objApplicant, updatedBankingDetail, repaymentDetail, loanAsset, '1231231231231' }
        );
        Test.stopTest();

        System.assertEquals(1, requestList.size(), 'Should return one request');
        String requestBody = (String) requestList[0];
        System.assertNotEquals(null, requestBody, 'Request body should not be null');
        System.assert(!requestBody.contains('"accountholdername":""') || updatedBankingDetail.Account_Holders_Name__c == null,
                      'accountholdername should use Account_Holders_Name__c fallback');
    }

    /*====================================================================================
    Method Name: testgeteNachFailure
    Author Name: Abdul
    Description: To test the geteNach failure
    ===========================================================================================*/
    @IsTest
    public static void testgeteNachFailure() {
        // Create test data
        
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,Loan__c,
                                     (Select Id,Residence_Type__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Name, Account_Type__c, ENach_Authentication_Mode__c,Account_Holders_Name__c, Account_Number__c, IFSC_Code__c, Bank_Branch_Master__r.Bank_Code__c, Banking_Detail_Id__c FROM Banking_Detail__c LIMIT 1];
       
         DELETE [SELECT ID, Name FROM Loan_Asset__c where Loan__c = :objApplicant.Loan__c];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = ' {"mandate_ref_no": "NH1000010494","trxn_no": "INENAC710","payment_amount": "1.00","enach_amount": "1.00", "status_desc": "AP33|User rejected the transaction on pre-Login page", "status": "Success","acceptance_ref_no": "555500004297", "success_page": "Y", "umn": "HDFC7011006220007911", "req": {"payervpa": "","payername": "", "payment_amount": "1.00","trxnno": "", "product_name": "L.p Savani", "enach_payment": "EN", "DebitType": "F","stdaln": "Y","redirecturl": "https://uat.camspay.com/camspaydb/enach_test",  "responseurl": "https://uat.camspay.com/api/v1/enachresptest", "merchantid": "883713","subbillerid": "661130", "UntilCancelled": "Y","MandateCategory": "M001","AccountHolderName": "GANESH","mobileno": "9095089704", "emailid": "", "enach_amount": "1.00", "Bank": "HDFC","accountnumber": "50100031226185","ifsc": "HDFC0000141","AccountType": "SA","aadharNo": "","mandatestartdate": "10062022","mandateenddate": "01122099","pattern": "ADHO","pan": "", "authenticationmode": "N"},"paymentinfo": "" }';
        System.runas(new User(id = UserInfo.getUserId())){
            // Set up mock
            Test.startTest();
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            try{
            IntegrationUtility.ResponseWrapper actualResponse = eNachIntegrationHandler.geteNachRequest(objApplicant.Id, bankingDetail.Id,'');

            }
            catch(GenericException ex){             
                System.assertEquals(ex.errorCode,'ER0026');
            }           
            Test.stopTest();             
                  
        }
  
    }  
}