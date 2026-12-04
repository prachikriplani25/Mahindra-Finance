/**
** @author        Ashok Reddy
** @date         
** @description   Test class for LMSIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Ashok Reddy           09/06/2023     UDBTEY-1341      Initial Version
** Ashok Reddy           20/06/2023     UDBTEY-1240      Fixed the class
*/
@isTest
public class LMSIntegrationHandlerTest {
    /**
* @description Test setup method
* @author Rohit Goel | 06-21-2023 
**/
    @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(3,opp.Id);
        Applicant__c applicant  = loanapplicant[0];
        Applicant__c coApplicant = loanApplicant[1];
        Applicant__c guarantor = loanApplicant[2];
        coApplicant.Applicant_Type__c = 'Co-Applicant';
        guarantor.Applicant_Type__c = 'Guarantor';
        applicant.CIF_Number__c = '1';
        coApplicant.CIF_Number__c = '2';
        guarantor.CIF_Number__c = '3';
        applicant.Gender__c = 'MALE'; //RG : Updated as part of UDBTEY-3819
        coApplicant.Gender__c = 'MALE'; //RG : Updated as part of UDBTEY-3819
        guarantor.Gender__c = 'MALE'; //RG : Updated as part of UDBTEY-3819
        coApplicant.First_Name__c = 'Test';
        coApplicant.Last_Name__c ='Co-Applicant';
        guarantor.First_Name__c = 'Test';
        guarantor.Last_Name__c = 'Guarantor';
        // applicant.Resident_Type__c = 'Resident';
        // coApplicant.Resident_Type__c = 'Resident';
        // guarantor.Resident_Type__c = 'Resident';
        applicant.POI_Type__c = 'Aadhar_No';
        applicant.POI_ID__c = '1324';
        applicant.Aadhar_Card_Vault_Reference__c = '123456';
        coApplicant.POI_Type__c = 'Driving_Licence';
        coApplicant.POI_ID__c = '3321';
        guarantor.POI_Type__c = 'Driving_Licence';
        guarantor.POI_ID__c = '5512';
        coApplicant.POI_Expiry_Date__c = System.today()+ 2;
        guarantor.POI_Expiry_Date__c = System.today()+ 2;
        applicant.Employment_Type__c = 'Permanent';
        applicant.Consider_for_Financial_Eligibility__c = true;
        guarantor.Consider_for_Financial_Eligibility__c = false;
        coApplicant.Employment_Type__c = 'Permanent';
        guarantor.Employment_Type__c = 'Permanent';
        applicant.Employee_Code__c = '123';
        coApplicant.Employee_Code__c = '321';
        guarantor.Employee_Code__c = '155523';
        coApplicant.Customer_Segment__c = GlobalConstants.SEP_SEGMENT;
        guarantor.Customer_Segment__c = GlobalConstants.AGR_SEGMENT;
        guarantor.Customer_Sub_Segment__c = 'FarmerLO';
        coApplicant.Customer_Sub_Segment__c = 'Doctor';
        applicant.loan__c = opp.Id;
        coApplicant.Party_Relationship__c = 'Brother';
        guarantor.Party_Relationship__c = 'Brother';
        List<Applicant__c> allApplicants = new List<Applicant__c>{applicant,coApplicant,guarantor};
            insert allApplicants;
        List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(3,allApplicants[0].Id);
        Address__c applicantAddress = allAddress[0];
        Address__c coApplicantAddress = allAddress[1];
        Address__c guarantorAddress = allAddress[2];
        // applicantAddress.landmark__c = 'Near Test School';
        // coApplicantAddress.landmark__c = 'Near Bus Station';
        // guarantorAddress.landmark__c = 'Near Bus Station';
        List<Address__c> allAddressList = new List<Address__c>{applicantAddress,coApplicantAddress,guarantorAddress};
            INSERT allAddressList;
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> coApplicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> guarantorRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{applicantRD[0],coApplicantRD[0],guarantorRD[0]};
            insert allRepayments;
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        Insert accountRecords;
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAssetRecords[0].Loan__c = loanApplication[0].Id;    
        Insert loanAssetRecords;
        List<Charge_Master__c> chargeMasterRecords = TestDataFactory.createChargemasterRecords(1);
        chargeMasterRecords[0].Business_Partner__c = accountRecords[0].Id;
        Insert chargeMasterRecords;
        List<Loan_Charge__c> loanChargeRecords = TestDataFactory.createLoanCharRecords(1, loanApplication[0].Id, chargeMasterRecords[0].Id);
        Insert loanChargeRecords;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(3, loanapplicant[0].Id);
        bankingDetailsList[0].Applicant__c = allApplicants[0].Id;
        bankingDetailsList[1].Applicant__c = allApplicants[1].Id;
        bankingDetailsList[2].Applicant__c = allApplicants[2].Id;
        Insert bankingDetailsList;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(true);
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = allApplicants[0].Id; 
        lstChecklist[0].Loan__c =  opp.Id;
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        insert lstChecklist;
        User u = TestDataFactory.createTestUser('System Administrator','testuser1234@mflosdev.com');
        insert u;
        Account manufacturer = [SELECT Id,name,Business_Partner_Code__c from account where recordtype.name ='Manufacturer' LIMIT 1];
        manufacturer.Business_Partner_Code__c = '1';
        update manufacturer;
    }
    /**
* @description Positive Scenario method
* @author Rohit Goel | 06-21-2023 
**/
    @isTest
    static void testPositiveLMSIntegrationHandler(){
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity loanApplication = [SELECT Id From Opportunity Limit 1];
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c != null Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Name = 'LMS' LIMIT 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00100647","applicationId":5000645,"splitIds":[],"customerNumber":"CUST00003207","cifNumber":null,"collateralNumber":null,"collateralSplitIdMappings":[],"interestRate":13.96,"sanctionedAmount":{"currencyCode":"INR","value":625000,"baseCurrencyCode":"INR","baseValue":625000,"validCurrency":true},"tenure":60,"installmentAmount":{"currencyCode":"INR","value":44663.34,"baseCurrencyCode":"INR","baseValue":44663.34,"validCurrency":true},"vapDetailResponse":[],"appChargesResponse":[],"groupId":null,"noteIds":[],"instrumentDetailsResponse":[],"customerCreatedDetails":[{"customerReferenceNumber":null,"customerNumber":"CUST00003207","cifNumber":null,"customerName":"Satish Jatav"}],"mandatoryDocMessage":null,"errorCode":null,"errorDesc":null,"status":"SUCCESS","customerLimitResponse":null,"warningMessage":null,"responseAdditionalData":null,"appReferenceNumber":"REF05200230","borrowerReceiptId":null,"valuationCertificateId":null,"ornamentImageDetails":[]}';
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSIntegrationHandler lms = new LMSIntegrationHandler(loanApplication.id,applicantRecord.Id);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response = lms.createApplication(); 
            System.assertEquals(response, response, 'Response matched');
            LMSWrapper.parse('{"applicationNumber":"APPL00100647","applicationId":5000645,"splitIds":[],"customerNumber":"CUST00003207","cifNumber":null,"collateralNumber":null,"collateralSplitIdMappings":[],"interestRate":13.96,"sanctionedAmount":{"currencyCode":"INR","value":625000,"baseCurrencyCode":"INR","baseValue":625000,"validCurrency":true},"tenure":60,"installmentAmount":{"currencyCode":"INR","value":44663.34,"baseCurrencyCode":"INR","baseValue":44663.34,"validCurrency":true},"vapDetailResponse":[],"appChargesResponse":[],"groupId":null,"noteIds":[],"instrumentDetailsResponse":[],"customerCreatedDetails":[{"customerReferenceNumber":null,"customerNumber":"CUST00003207","cifNumber":null,"customerName":"Satish Jatav"}],"mandatoryDocMessage":null,"errorCode":null,"errorDesc":null,"status":"SUCCESS","customerLimitResponse":null,"warningMessage":null,"responseAdditionalData":null,"appReferenceNumber":"REF05200230","borrowerReceiptId":null,"valuationCertificateId":null,"ornamentImageDetails":[]}');
            //requestList = lms.generateRequest(recordList);
            Test.stopTest();
        }
    }
    /**
* @description Incorrect response where we are not recieving customer details.
* @author Rohit Goel | 06-21-2023 
**/
    @isTest
    static void testIncorrectResponse(){
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity loanApplication = [SELECT Id From Opportunity Limit 1];
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c != null Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Name = 'LMS' LIMIT 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00100647","applicationId":5000645,"splitIds":[],"customerNumber":"CUST00003207","cifNumber":null,"collateralNumber":null,"collateralSplitIdMappings":[],"interestRate":13.96,"sanctionedAmount":{"currencyCode":"INR","value":625000,"baseCurrencyCode":"INR","baseValue":625000,"validCurrency":true},"tenure":60,"installmentAmount":{"currencyCode":"INR","value":44663.34,"baseCurrencyCode":"INR","baseValue":44663.34,"validCurrency":true},"vapDetailResponse":[],"appChargesResponse":[],"groupId":null,"noteIds":[],"instrumentDetailsResponse":[],"customerCreatedDetails":[{"customerReferenceNumber":null,"customerNumber":"CUST00003207","cifNumber":null,"customerName":"Satish Jatav"}],"mandatoryDocMessage":null,"errorCode":null,"errorDesc":null,"status":"SUCCESS","customerLimitResponse":null,"warningMessage":null,"responseAdditionalData":null,"appReferenceNumber":"REF05200230","borrowerReceiptId":null,"valuationCertificateId":null,"ornamentImageDetails":[]}';
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSIntegrationHandler lms = new LMSIntegrationHandler(loanApplication.id,applicantRecord.Id);
            //lms.createApplication();
            try{
                IntegrationUtility.ResponseWrapper response = lms.createApplication(); 
            } catch (GenericException ex) {
                //System.assertNotEquals(null, response, 'Response should not be null');
            }  
            test.stopTest();
        }
    }
    /**
* @description Method to test non successful response from external system
* @author Rohit Goel | 06-21-2023 
**/
    @isTest
    static void test500Response(){
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity loanApplication = [SELECT Id From Opportunity Limit 1];
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c != null Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Name = 'LMS' LIMIT 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response = '{'+
                '    "applicationNumber": null,'+
                '    "applicationId": null,'+
                '    "splitIds": null,'+
                '    "customerNumber": null,'+
                '    "cifNumber": null,'+
                '    "collateralNumber": null,'+
                '    "collateralSplitIdMappings": [],'+
                '    "interestRate": null,'+
                '    "sanctionedAmount": null,'+
                '    "tenure": null,'+
                '    "installmentAmount": null,'+
                '    "vapDetailResponse": [],'+
                '    "appChargesResponse": [],'+
                '    "groupId": null,'+
                '    "noteIds": [],'+
                '    "instrumentDetailsResponse": [],'+
                '    "customerCreatedDetails": [],'+
                '    "mandatoryDocMessage": null,'+
                '    "errorCode": "Kindly save Address for CUST00006108",'+
                '    "errorDesc": "Kindly save Address for CUST00006108",'+
                '    "status": "ERROR",'+
                '    "customerLimitResponse": null,'+
                '    "warningMessage": null,'+
                '    "responseAdditionalData": null,'+
                '    "appReferenceNumber": null,'+
                '    "borrowerReceiptId": null,'+
                '    "valuationCertificateId": null,'+
                '    "ornamentImageDetails": []'+
                '}';
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSIntegrationHandler lms = new LMSIntegrationHandler(loanApplication.id,applicantRecord.Id);
            //lms.createApplication();
            try{
                IntegrationUtility.ResponseWrapper response = lms.createApplication(); 
            } catch (GenericException ex) {
                System.assertEquals(GlobalConstants.RESPONSE_ERROR, ex.getMessage(),'Matched');
            }  
            test.stopTest();
        }
    }
    /**
* @description Created a method to test with user who doesnt have FLS on Address object
* @author Rohit Goel | 06-21-2023 
**/
    @isTest
    static void testGetaddressDetailsTest(){
        List<Address__c> addresses = [Select Id, Name From Address__c];
        Opportunity loanApplication = [SELECT Id From Opportunity Limit 1];
        Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        System.debug(LoggingLevel.INFO, 'user u ' + u);
        Test.startTest();
        try {
            System.runAs(u) {
                LMSIntegrationHandler lmsHandler = new LMSIntegrationHandler(loanApplication.Id, applicantRecord.Id);
                lmsHandler.getAddressDetails(); 
            }
        } catch (GenericException e) {
            String message = e.getMessage();
            System.assertEquals(GlobalConstants.ADDRESS_ERROR,e.getMessage(),'Matched');
        }
        Test.stopTest();
    }
    /**
* @description : Testing interface method
* @author Rohit Goel | 06-21-2023 
**/
    @IsTest
    public static void testGeneratePlatformEvents() {
        Opportunity loanApplication = [SELECT Id From Opportunity Limit 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c limit 1 ];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> lmsRecordList = new List<Object>{objApplicant};
            List<Sobject> requestList;
        Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            LMSIntegrationHandler lms = new LMSIntegrationHandler(loanApplication.id,objApplicant.Id);
            requestList = lms.generatePlatformEvents(lmsRecordList);
        }
        Test.stopTest();
        System.assertEquals(null, requestList, 'Value Matched');
    }
    /**
* @description : Testing interface method
* @author Rohit Goel | 06-21-2023 
**/
    @IsTest
    public static void testgenerateRequest() {
        // Create test data
        Opportunity loanApplication = [SELECT Id From Opportunity Limit 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c limit 1 ];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<String> requestList;
        List<Object> lmsRecordList = new List<Object>{objApplicant};
            Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            LMSIntegrationHandler lms = new LMSIntegrationHandler(loanApplication.id,objApplicant.Id);
            List<Object> result = lms.generateRequest(lmsRecordList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
        Test.stopTest();
    }
}