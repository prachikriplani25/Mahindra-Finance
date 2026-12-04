/**
 * @description       : Test Class for LMSDisbursalHandler
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 04-03-2024
 * @last modified by  : Rohit Goel
**/
@IsTest
public class LMSDisbursalHandlerTest {
    /**
    * @description Method to create all the data required in test class
    * @author Rohit Goel | 10-11-2023 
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
        opp.DO_Issuance_Date__c = System.today()+ 2;
		opp.Application_Number__c ='APPL00102146';
		opp.Disbursement_To__c ='Dealer';
		opp.Disbursement_Type__c = 'TA adjustment';
        opp.stagename='DO Issuance';
        opp.sub_stage__C = 'DO Issued';
        insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(3,opp.Id);
        Applicant__c applicant  = loanapplicant[0];
        Applicant__c coApplicant = loanApplicant[1];
        Applicant__c guarantor = loanApplicant[2];
        coApplicant.Applicant_Type__c = 'Co-Applicant';
        guarantor.Applicant_Type__c = 'Guarantor';
        applicant.CIF_Number__c = '1';
        applicant.Constitution__c ='Indiv';
        coApplicant.CIF_Number__c = '2';
        coApplicant.Constitution__c = 'Indiv';
        guarantor.CIF_Number__c = '3';
        guarantor.Constitution__c = 'Indiv';
        Id coApplicantRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Co_Applicant').getRecordTypeId();
        Id applicantRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Applicant').getRecordTypeId();
        applicant.Gender__c = 'FEMALE'; //RG : Updated as part of UDBTEY-3819
        coApplicant.Gender__c = 'FEMALE'; //RG :  Updated as part of UDBTEY-3819
        guarantor.Gender__c = 'FEMALE';//RG : Updated as part of UDBTEY-3819
        coApplicant.First_Name__c = 'Test';
        coApplicant.Last_Name__c ='Co-Applicant';
        guarantor.First_Name__c = 'Test';
        guarantor.Last_Name__c = 'Guarantor';
        coApplicant.recordTypeId =coApplicantRecType;
        applicant.recordTypeId = applicantRecType;
        // applicant.Resident_Type__c = 'Resident';
        // coApplicant.Resident_Type__c = 'Resident';
        // guarantor.Resident_Type__c = 'Resident';
        applicant.POI_Type__c = 'AAdhar_No';
        applicant.POI_ID__c = '1324';
        applicant.Aadhar_Card_Vault_Reference__c = '123456';
        coApplicant.POI_Type__c = 'Driving_Licence';
        coApplicant.POI_ID__c = '3321';
        guarantor.POI_Type__c = 'Driving_Licence';
        guarantor.POI_ID__c = '5512';
		applicant.LMS_Customer_Number__c = 'CUST00010308';
		coApplicant.LMS_Customer_Number__c = 'CUST00010309';
		guarantor.LMS_Customer_Number__c = 'CUST00010310';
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
        List<Applicant__c> allApplicants = new List<Applicant__c>{applicant,coApplicant};
            insert allApplicants;
        List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(3,allApplicants[0].Id);
        Address__c applicantAddress = allAddress[0];
        Address__c coApplicantAddress = allAddress[1];
        Address__c guarantorAddress = allAddress[2];
        // applicantAddress.landmark__c = 'Near Test School';
        // coApplicantAddress.landmark__c = 'Near Bus Station';
        // guarantorAddress.landmark__c = 'Near Bus Station';
        Id addressRecordType = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
        applicantAddress.recordTypeId =addressRecordType;
        coApplicantAddress.recordTypeId =addressRecordType;
        // guarantorAddress.recordTypeId =addressRecordType;
        List<Address__c> allAddressList = new List<Address__c>{applicantAddress,coApplicantAddress};
            INSERT allAddressList;
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        applicantRD[0].Interest_Charge_Type__c = GlobalConstants.INTRST_CHARG_SEPARATELY;
        applicantRD[0].Installment_Mode__c = 'Advance';
        List<Repayment_Detail__c> coApplicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> guarantorRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        applicantRD[0].RecordTypeId =Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        coApplicantRD[0].RecordTypeId =Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{applicantRD[0]};
            insert allRepayments;
        List<Account> accountRecords = TestDataFactory.createAccountRecords(2);
		accountRecords[0].Beneficiary_Name__c = 'Test';
		accountRecords[0].Account_No__c = '12312312';
        accountRecords[0].IFSC_Code__c ='YESB0SKNS08';
        accountRecords[1].Beneficiary_Name__c = 'Test1';
		accountRecords[1].Account_No__c = '123123121';
        accountRecords[1].Business_Partner_Code__c = '9398877';
        accountRecords[1].Business_Partner_ID__c = '93198877';
        accountRecords[1].Dealer_Code__c ='M002';
        accountRecords[1].IFSC_Code__c ='YESB0SKNS08';
        accountRecords[1].RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Manufacturer').getRecordTypeId();
        Insert accountRecords;
        // Account manufacturer = [SELECT Id,name,Business_Partner_Code__c from account where recordtype.name ='Manufacturer' LIMIT 1];
        // manufacturer.Business_Partner_Code__c = '1';
        // update manufacturer;
        Variant__c var = new Variant__c();
        var.Name = 'G80 K2 (Petrol)';
        var.Variant_Name__c = 'G80 K2 (Petrol)';
        var.State__c = '08';
        var.Asset_Master_Code__c = '33333'; // RG : Added as part of UDBTEY-3819
        var.Manufacturer_Code__c = '998877';
        var.Asset_Type_Code__c ='2341';
        var.Asset_Type__c ='Alto';
        var.Asset_Category_Code__c ='151';
        insert var;
        Loan_Asset__c loanAsset = new Loan_Asset__c();
        loanAsset.Name = 'ASSET-0000000'+1;
        loanAsset.Variant__c = var.Id;
        loanAsset.Asset_Cost__c = 1809767;
        loanAsset.Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAsset.Loan__c = loanApplication[0].Id;    
		loanAsset.LMS_Collateral_Number__c ='COLL00207905';
        insert loanAsset;
        Add_On_Product__c obAddOn = new Add_On_Product__c();
        obAddOn.Loan__c = loanApplication[0].Id;
        obAddOn.Name = 'Mahindra Arogya Suraksha';
        obAddOn.Add_On_Product_Type__c = 'Insurance';
        obAddOn.Add_to_Loan__c  = 'Yes';
        obAddOn.Is_Active__c = true;
        obAddOn.add_on_funding_amount__c = 450.50;
        obAddOn.Nominee_Name__c = 'Test';
        obAddOn.Relation_with_Applicant__c = 'Son';
        obAddOn.Applicant__c = allApplicants[0].Id;
        obAddOn.Product__c = '7';
        insert obAddOn;

        Add_On_Product__c nonInsurance = new Add_On_Product__c();
        nonInsurance.Loan__c = loanApplication[0].Id;
        nonInsurance.Name = 'Accessories/Implements';
        nonInsurance.Add_On_Product_Type__c = 'Other';
        nonInsurance.Add_to_Loan__c  = 'Yes';
        nonInsurance.Is_Active__c = true;
        nonInsurance.add_on_funding_amount__c = 450.50;
        nonInsurance.Relation_with_Applicant__c = 'Son';
        nonInsurance.Applicant__c = allApplicants[0].Id;
        nonInsurance.Product__c = '1';
        nonInsurance.Loan_Asset__c = loanAsset.Id;
        insert nonInsurance;
        // List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        // loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].Id;
        // loanAssetRecords[0].Loan__c = loanApplication[0].Id;    
		// loanAssetRecords[0].LMS_Collateral_Number__c ='COLL00207905';
        // loanAssetRecords[0].Variant__c = var.Id;
        // Insert loanAssetRecords;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(2, loanapplicant[0].Id);
        bankingDetailsList[0].Applicant__c = allApplicants[0].Id;
        bankingDetailsList[1].Applicant__c = allApplicants[1].Id;
        bankingDetailsList[1].RecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].RecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        // bankingDetailsList[0].Account_Type__c = 'Current';
        // bankingDetailsList[1].Account_Type__c = 'Current';


        // bankingDetailsList[2].Applicant__c = allApplicants[2].Id;
        Insert bankingDetailsList;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        insert intgMaster;
		Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'LMS_Disbursal_API';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/handleSubsequentDisbursalRequest';
        objIntMaster.Content_Type__c = 'application/json';
        insert objIntMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = allApplicants[0].Id; 
        lstChecklist[0].Loan__c =  opp.Id;
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        insert lstChecklist;
        System.runAs (new User(id= UserInfo.getUserId())) {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Underwriter', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
		insert permissionList;
        }
        IHM_Receipt__c ihm = new IHM_Receipt__c();
        ihm.Loan__c = opp.Id;
        ihm.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
        ihm.Receipt_Number__c ='1234';
        ihm.Receipt_Date__c = System.today();
        ihm.Value_date__c = System.today();
        ihm.Drawee_bank__c = 'ABC';
        ihm.Drawee_Place__c = 'Test';
        ihm.TC_code__c ='1234';
        ihm.UTR_number__c ='4321';
        ihm.Total_Receipt_Amount__c =10;
        ihm.Type__c = GlobalConstants.CREDIT;
        insert ihm;
        Bank_Branch_Master__c bankBranchMaster = new Bank_Branch_Master__c();
            bankBranchMaster.Bank_Code__c = '12314';
            bankBranchMaster.Branch_Code__c = '12134';
            bankBranchMaster.Bank_Name__c = 'YES Bank';
            bankBranchMaster.Branch_Name__c = 'Test1';
            bankBranchMaster.IFSC_Code__c = 'YESB0SKNS08';
            insert bankBranchMaster;
        IHM_Receipt__c chequeIHM = new IHM_Receipt__c();
        chequeIHM.Loan__c = opp.Id;
        chequeIHM.Payment_Mode__c = 'CHEQUE';
        chequeIHM.Receipt_Number__c ='12134';
        chequeIHM.Receipt_Date__c = System.today();
        chequeIHM.Value_date__c = System.today();
        chequeIHM.Drawee_bank__c = 'ABC';
        chequeIHM.Drawee_Place__c = 'Test';
        chequeIHM.TC_code__c ='12314';
        chequeIHM.UTR_number__c ='43121';
        chequeIHM.Total_Receipt_Amount__c =10;
        chequeIHM.Bank_Master__c = bankBranchMaster.Id;
        insert chequeIHM;
        List<Charge_Master__c> chargeMasterRecords = TestDataFactory.createChargemasterRecords(2);
        chargeMasterRecords[0].Business_Partner__c = accountRecords[0].Id;
        chargeMasterRecords[1].Business_Partner__c = accountRecords[0].Id;
        chargeMasterRecords[0].Charge_Id__c = '50001000';
        chargeMasterRecords[0].Charge_Code_Id__c ='50000100';
        chargeMasterRecords[1].Charge_Id__c = '50001008';
        chargeMasterRecords[1].Charge_Code_Id__c ='50010008';
        Insert chargeMasterRecords;
        List<Loan_Charge__c> loanChargeRecords = new List<Loan_Charge__c>();
        Loan_Charge__c loanCharge = new Loan_Charge__c();
            loanCharge.External_Id__c = 'LC-1' ;
            loanCharge.Loan__c = opp.Id;
            loanCharge.Charge_Amount__c = 10;
            loanCharge.Loan_Charge_Master__c = chargeMasterRecords[0].Id;
            loanChargeRecords.add(loanCharge);
            Loan_Charge__c loanCharge1 = new Loan_Charge__c();
            loanCharge1.External_Id__c = 'LC-2';
            loanCharge1.Loan__c = opp.Id;
            loanCharge1.Charge_Amount__c = 10;
            loanCharge1.Loan_Charge_Master__c = chargeMasterRecords[1].Id;
            loanChargeRecords.add(loanCharge1);
        Insert loanChargeRecords;
        Loan_Charge_Payment__c loanChargePayment = new Loan_Charge_Payment__c();
        loanChargePayment.Amount__c =10;
        loanChargePayment.IHM_Receipt__c = ihm.Id;
        loanChargePayment.Loan_Charge__c = loanChargeRecords[0].Id;
        insert loanChargePayment;
        Disbursement_Banking_Detail__c disbursementBankingDetailRec =new Disbursement_Banking_Detail__c();
        disbursementBankingDetailRec.IFSC_CODE__c = 'YESB0SKNS08';
        disbursementBankingDetailRec.Account_Holder_Name__c ='TESTDEALERBank';
        disbursementBankingDetailRec.Account_No__c ='12312312';
        disbursementBankingDetailRec.Account_Type__c ='Current';
        disbursementBankingDetailRec.Bank_branch_name__c ='YES Bank';
        disbursementBankingDetailRec.Bank_Name__c ='Test1';
        disbursementBankingDetailRec.Loan__c =loanApplication[0].Id;
        disbursementBankingDetailRec.Is_Active__c = true;
        Insert disbursementBankingDetailRec;
    }
     /**
    * @description Test method for disbursalto TA Account
    * @author Rohit Goel | 10-11-2023 
    **/
	@isTest
    static void testPositive(){
        Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
    /**
    * @description Test method for disbursal hold scenario
    **/
    @isTest
    static void testDisbursalHold(){
        Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        	loanApplication.Hold_Disbursement_Amount__c  =10000;
        	loanApplication.Hold_Disbursement__c ='Yes';
        	Update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
    /**
    * @description Test method to do disbursal to regular account scenario
    * @author Rohit Goel | 10-11-2023 
    **/
	@isTest
    static void testRegularDisbursal(){
        Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            loanApplication.Disbursement_Type__c = 'Regular';
            loanApplication.Disbursement_Mode__c ='RTGS';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
    /**
    * @description  Test method to do disbursal to OEM account scenario
    * @author Rohit Goel | 10-11-2023 
    **/
	@isTest
    static void testOEMDisbursal(){
        Test.startTest();
            Opportunity loanApplication = [SELECT Id,Total_Cash_Flow__c,Dealer_Subvention__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            loanApplication.Disbursement_Type__c = 'Regular';
            loanApplication.Disbursement_Mode__c ='Account Transfer';
            loanApplication.Disbursement_To__c ='OEM';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
     /**
    * @description Test method to send invalid receipt scenario
    * @author Rohit Goel | 10-11-2023 
    **/
	@isTest
    static void testInvalidReceipt(){
        Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            String json = '{"applicationNumber":null,"loanAccountNumber":null,"responseReferenceNumber":"8bb405cd-78b9-4919-8dcd-35b2872f7da4","disbursalEntryResponse":[],"successMessage":null,"chargesResponse":[],"receiptResponse":[],"instrumentDetailsResponse":[],"errorCode":"CREATE_SUCESS_INITIATE_ERROR","errorDescription":"Error while creating and initiating dse Invalid Receipt Bank Code."}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            //System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Success', 'Record Successfully updated');
            Test.stopTest();
            Assert.areEqual('Disbursal API Error',loanApplication.LMS_Integration_Status__c);
    }
     /**
    * @description test incorrect response
    * @author Rohit Goel | 10-11-2023 
    **/
    @isTest
    static void testIncorrectResponse(){
        Test.startTest();
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        String applicantId = applicantRecord[1].Applicant_Id__c;
        Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
        Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
        //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
        Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
        Account accountRecords = [SELECT Id From Account Limit 1];
        Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
        Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response= 'error';
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
        IntegrationUtility.ResponseWrapper response;
        System.runAs(u){
                lh.sendDisbursalRequest();
        }
        loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        //System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Success', 'Record Successfully updated');
        Test.stopTest();
        System.assertEquals(1, [SELECT ID from Log__c WHERE User__c = :u.Id LIMIT 1].size(), 'Log Record Created');
}
/**
    * @description test error response
    * @author Rohit Goel | 10-11-2023 
    **/
    @isTest
    static void testWrongDate(){
        Test.startTest();
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        String applicantId = applicantRecord[1].Applicant_Id__c;
        Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
        Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
        //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
        Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
        Account accountRecords = [SELECT Id From Account Limit 1];
        Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
        Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        String json=		'{'+
		'    "applicationNumber": null,'+
		'    "loanAccountNumber": null,'+
		'    "responseReferenceNumber": "274dcb26-ca00-4999-b8f8-b884c13ed261",'+
		'    "disbursalEntryResponse": [],'+
		'    "successMessage": null,'+
		'    "chargesResponse": [],'+
		'    "receiptResponse": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "errorCode": "CREATE_SUCESS_INITIATE_ERROR",'+
		'    "errorDescription": "Error while creating and initiating dse Sanction Date cannot be greater than Disbursal Date."'+
		'}';
        mockResponse.response= json;
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
        IntegrationUtility.ResponseWrapper response;
        System.runAs(u){
            try{
                lh.sendDisbursalRequest();
            }
            catch(Exception e){
                if(e.getTypeName() == 'GenericException'){
                    GenericException ex = (GenericException)e;
                    System.debug(LoggingLevel.Info,'##' + ex.errorCode);
                }
                else 
                {
                    System.debug(LoggingLevel.Info,'##1 ' + e.getMessage());
                }
            }
        }
        loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        //System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Success', 'Record Successfully updated');
        Test.stopTest();
        System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Disbursal API Error', 'Record Successfully updated');
}
/**
    * @description test error response
    * @author Rohit Goel | 10-11-2023 
    **/
    @isTest
    static void testSystemDown(){
        Test.startTest();
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        String applicantId = applicantRecord[1].Applicant_Id__c;
        Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
        Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
        //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
        Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
        Account accountRecords = [SELECT Id From Account Limit 1];
        Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
        Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        String json='{"error": "ERR01I","message": "Backend Service not responding"}';
        mockResponse.response= json;
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
        IntegrationUtility.ResponseWrapper response;
        System.runAs(u){
            try{
                lh.sendDisbursalRequest();
            }
            catch(Exception e){
                if(e.getTypeName() == 'GenericException'){
                    GenericException ex = (GenericException)e;
                    System.debug(LoggingLevel.Info,'##' + ex.errorCode);
                }
                else 
                {
                    System.debug(LoggingLevel.Info,'##1 ' + e.getMessage());
                }
            }
        }
        loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        //System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Success', 'Record Successfully updated');
        Test.stopTest();
        System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Disbursal API Error', 'Record Successfully updated');
}
 /**
    * @description test no master record created error
    * @author Rohit Goel | 10-11-2023 
    **/
@isTest
static void testNoMaster(){
    Test.startTest();
    Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
    List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
    String applicantId = applicantRecord[1].Applicant_Id__c;
    Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
    List<Integration_Master__c> lstIntegrationMaster = [SELECT Id From Integration_Master__c];
    delete lstIntegrationMaster;
    //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
    Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
    Account accountRecords = [SELECT Id From Account Limit 1];
    Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
    Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
    Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
    Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
    User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
    IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
    mockResponse.statusCode = 200;
    String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
        mockResponse.response=	json;
    MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
    Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
    LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
    IntegrationUtility.ResponseWrapper response;
    System.runAs(u){
        try{
            lh.sendDisbursalRequest();
        }
        catch(Exception e){
            if(e.getTypeName() == 'GenericException'){
                GenericException ex = (GenericException)e;
                System.assertEquals('Master Record Not found', ex.errorCode, 'Matching');
            }
        }
    }
    loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
    Test.stopTest();
   // System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Disbursal API Error', 'Record Successfully updated');
}
    
 /**
    * @description test generate request method
    * @author Rohit Goel | 10-11-2023 
    **/
@IsTest
public static void testgenerateRequest() {
    // Create test data
    Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
    Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c limit 1 ];
    User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
    // Add test data to a list
    List<String> requestList;
    List<Object> lmsRecordList = new List<Object>{objApplicant};
        Test.startTest();
    // Call the method being tested
    List<Object>result;
    System.runAs(u) {
        LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
        result = lh.generateRequest(lmsRecordList);
    }
    Test.stopTest();
    System.assertEquals(0, result.size(), 'Value Matched');
}
    /**
    * @description Test method for getBankMaster helper
    **/
    @IsTest
    public static void testgetBankMaster(){
        Test.startTest();
         Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
    Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c limit 1 ];
    User u = [SELECT ID from user where firstName = 'test'ORDER BY CreatedDate Desc LIMIT 1];
          
    // Call the method being tested
   List<Bank_Branch_Master__c> bankMasterList =new List<Bank_Branch_Master__c>(); 
    System.runAs(u) {
        LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
        bankMasterList = lh.getBankMaster('YESB0SKNS08');
    }
    Test.stopTest();
    }
    
     /**
    * @description  Test method to do disbursal to Applicant
    **/
	@isTest
    static void testApplicantDisbursal(){
            Test.startTest();
       	    Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
        
            loanApplication.Disbursement_Type__c = 'Regular';
            loanApplication.Disbursement_Mode__c ='Account Transfer';
            loanApplication.Disbursement_To__c ='Applicant';
        	loanApplication.Repayment_Account_from__c = applicantRecord[0].Id;
            update loanApplication;
            
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
        	Disbursement_Banking_Detail__c disbursementBankingDetailsList =[Select Id, Loan__c FROM Disbursement_Banking_Detail__c
                                            WHERE Loan__c =:loanApplication.Id LIMIT 1];
        	Delete disbursementBankingDetailsList;
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
        	IHM_Receipt__c ihm =[SELECT Id,Loan__c,Payment_Mode__c FROM IHM_Receipt__c WHERE Loan__c =:loanApplication.Id LIMIT 1];
        	ihm.Payment_Mode__c ='CASH';
        	Update ihm;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }  
    
      /**
    * @description  Test method to do disbursal to Applicant
    **/
	@isTest
    static void testCoApplicantDisbursal(){
         	Test.startTest();
       	    Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
        
            loanApplication.Disbursement_Type__c = 'Regular';
            loanApplication.Disbursement_Mode__c ='Account Transfer';
            loanApplication.Disbursement_To__c ='Co-Applicant';
        	loanApplication.Repayment_Account_from__c = applicantRecord[1].Id;
            update loanApplication;
            
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
      /**
    * @description  Test method to do disbursal to Applicant
    **/
	@isTest
    static void testSellerDisbursal(){
        	Test.startTest();
       	    Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
        
            loanApplication.Disbursement_Type__c = 'Regular';
            loanApplication.Disbursement_Mode__c ='Account Transfer';
            loanApplication.Disbursement_To__c ='Seller';
        	loanApplication.Repayment_Account_from__c =null;
            update loanApplication;
            
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
    /**
    * @description Test method for Internal BT
    * @author Abdul Hussain | 07-11-2024 
    **/
	@isTest
    static void testInternalBTPositive(){
        	Test.startTest();
            Opportunity loanApplication = [SELECT Id,Contract_Type__c,Parent_Contract_Number__c 
                                           	From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        
        	loanApplication.Parent_Contract_Number__c = '1000023456789';
            loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            update loanApplication;
        
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
    
    /**
    * @description Test method to do disbursal to hold payment scenario
    * @author Deepesh Bansal | 19-11-2024 
    **/
	@isTest
    static void testRegularHoldDisbursal(){
        Test.startTest();
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        loanApplication.Disbursement_Type__c = 'Regular';
        loanApplication.Disbursement_Mode__c ='RTGS';
        loanApplication.Contract_Type__c = 'Sale_Purchase';
        update loanApplication;
        Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
        List<Valuation_Insurance__c> lstInsuranceValuations = TestDataFactory.createInsuranceValuations(2,loanAssetRecords.Id);
        lstInsuranceValuations[0].Insuarance_Available__c = 'Yes';
        lstInsuranceValuations[0].Policy_Expiring_Renewal_Option__c = 'Proceed with MIBL Insurance';
        insert lstInsuranceValuations;
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        String applicantId = applicantRecord[1].Applicant_Id__c;
        Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
        Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
        //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
        Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
        Account accountRecords = [SELECT Id From Account Limit 1];
        Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
        Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
        User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        String json=		'{'+
            '    "applicationNumber": "001000000755",'+
            '    "loanAccountNumber": null,'+
            '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
            '    "disbursalEntryResponse": ['+
            '        {'+
            '            "disbursalReferenceNumber": 5002608,'+
            '            "disbursalAmount": "INR~150000.00",'+
            '            "adjustmentAmount": "INR~-3350.00"'+
            '        }'+
            '    ],'+
            '    "successMessage": "Disbursal Operation Initiated Successfully",'+
            '    "chargesResponse": ['+
            '        {'+
            '            "chargeId": 5201088,'+
            '            "isFp": false,'+
            '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1250.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201089,'+
            '            "isFp": false,'+
            '            "chargeName": "Processing Fee Received From Customer",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1000.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201090,'+
            '            "isFp": false,'+
            '            "chargeName": "STAMP CHARGES RECEIVED",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 100.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201091,'+
            '            "isFp": false,'+
            '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1000.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        }'+
            '    ],'+
            '    "receiptResponse": [],'+
            '    "instrumentDetailsResponse": [],'+
            '    "errorCode": null,'+
            '    "errorDescription": null'+
            '}';
        mockResponse.response=	json;
        Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
        IntegrationUtility.ResponseWrapper response;
        System.runAs(u){
            lh.sendDisbursalRequest();
        }
        loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        Test.stopTest();
        Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
    
    
    /**
    * @description Test method for getAutofinBTDisbursalEntry
    * @author Abdul Hussain | 07-10-2025 
    **/
    @isTest
    static void testGetAutofinBTDisbursalEntry(){
        Test.startTest();
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1]; 
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        update loanApplication;
        
        // Create Parent_Child_Contract_Detail__c records for testing
        Parent_Child_Contract_Detail__c autofinContract = new Parent_Child_Contract_Detail__c();
        autofinContract.Loan_Application__c = loanApplication.Id;
        autofinContract.Contract_Number__c = '789012';
        autofinContract.Closure_Value__c = 75000;
        insert autofinContract;
        
        User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        String json=		'{'+
            '    "applicationNumber": "001000000755",'+
            '    "loanAccountNumber": null,'+
            '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
            '    "disbursalEntryResponse": ['+
            '        {'+
            '            "disbursalReferenceNumber": 5002608,'+
            '            "disbursalAmount": "INR~150000.00",'+
            '            "adjustmentAmount": "INR~-3350.00"'+
            '        }'+
            '    ],'+
            '    "successMessage": "Disbursal Operation Initiated Successfully",'+
            '    "chargesResponse": ['+
            '        {'+
            '            "chargeId": 5201088,'+
            '            "isFp": false,'+
            '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1250.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201089,'+
            '            "isFp": false,'+
            '            "chargeName": "Processing Fee Received From Customer",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1000.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201090,'+
            '            "isFp": false,'+
            '            "chargeName": "STAMP CHARGES RECEIVED",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 100.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201091,'+
            '            "isFp": false,'+
            '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1000.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        }'+
            '    ],'+
            '    "receiptResponse": [],'+
            '    "instrumentDetailsResponse": [],'+
            '    "errorCode": null,'+
            '    "errorDescription": null'+
            '}';
        mockResponse.response=	json;
        Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
       
        System.runAs(u){
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            lh.sendDisbursalRequest();
        }
        Test.stopTest();
        loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
        
    }


    /**
    * @description Test method for testing Internal BT with Parent Closure Value
    * @author Abdul Hussain | 07-10-2025 
    **/
    @isTest
    static void testInternalBTWithParentClosure(){
        Test.startTest();
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        loanApplication.Sanctioned_Loan_Amount__c = 100000;
        update loanApplication;
        
        // Create Parent_Child_Contract_Detail__c records for testing
        Parent_Child_Contract_Detail__c autofinContract = new Parent_Child_Contract_Detail__c();
        autofinContract.Loan_Application__c = loanApplication.Id;
        autofinContract.Contract_Number__c = '78901245';
        autofinContract.Closure_Value__c = 75000;
        insert autofinContract;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        String json=		'{'+
            '    "applicationNumber": "001000000755",'+
            '    "loanAccountNumber": null,'+
            '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
            '    "disbursalEntryResponse": ['+
            '        {'+
            '            "disbursalReferenceNumber": 5002608,'+
            '            "disbursalAmount": "INR~150000.00",'+
            '            "adjustmentAmount": "INR~-3350.00"'+
            '        }'+
            '    ],'+
            '    "successMessage": "Disbursal Operation Initiated Successfully",'+
            '    "chargesResponse": ['+
            '        {'+
            '            "chargeId": 5201088,'+
            '            "isFp": false,'+
            '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1250.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201089,'+
            '            "isFp": false,'+
            '            "chargeName": "Processing Fee Received From Customer",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1000.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201090,'+
            '            "isFp": false,'+
            '            "chargeName": "STAMP CHARGES RECEIVED",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 100.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        },'+
            '        {'+
            '            "chargeId": 5201091,'+
            '            "isFp": false,'+
            '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
            '            "applicantName": null,'+
            '            "chargeAmount": 1000.00,'+
            '            "pendingAmount": 0.00,'+
            '            "isAdjusted": true,'+
            '            "entryNumber": 1,'+
            '            "operationNumber": 1,'+
            '            "chargeAdjustmentType": "Collectable and Deductable"'+
            '        }'+
            '    ],'+
            '    "receiptResponse": [],'+
            '    "instrumentDetailsResponse": [],'+
            '    "errorCode": null,'+
            '    "errorDescription": null'+
            '}';
        mockResponse.response=	json;
        Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        User u = [SELECT ID from user where firstName = 'test' ORDER BY CreatedDate Desc LIMIT 1];
        
        System.runAs(u){
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            lh.sendDisbursalRequest();
        }
        
        Test.stopTest();
        loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
    /**
    * @description Test method for body funding add-on disbursal flows
    **/
    @isTest
    static void testBodyFundingAddOnDisbursal() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id, Contract_Type__c, Vertical__c,Sector__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        loanApplication.Sector__c = GlobalConstants.BCV_SECTOR;
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_NEW;
        update loanApplication;

        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];

        Account bodyVendor = new Account(Name = 'Body Vendor', Dealer_Code__c = 'BD001');
        insert bodyVendor;

        List<Applicant__c> applicants = [SELECT Id, Applicant_Type__c, LMS_Customer_Number__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id];
        Applicant__c coApplicant;
        for (Applicant__c applicant : applicants) {
            if (applicant.Applicant_Type__c == GlobalConstants.CO_APPLICANT) {
                coApplicant = applicant;
                break;
            }
        }

        Add_On_Product__c bodyFundingAddOn = new Add_On_Product__c(
            Loan__c = loanApplication.Id,
            Name = 'Body Funding Add-On',
            Product__c = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING,
            Add_On_Product_Type__c = 'Other',
            Loan_Asset__c = loanAsset.Id,
            Add_On_Funding_Amount__c = 1000,
            Hold_Disbursement__c = GlobalConstants.YES,
            Disbursement_To__c = GlobalConstants.DEALER,
            Disbursement_Type__c = 'Regular',
            Body_Vendor__c = bodyVendor.Id,
            Is_Active__c = true
        );
        bodyFundingAddOn.Vendor_Same_as_Dealer__c = GlobalConstants.NO;
        insert bodyFundingAddOn;

        Disbursement_Banking_Detail__c addOnBanking = new Disbursement_Banking_Detail__c(
            Add_On_Product__c = bodyFundingAddOn.Id,
            Loan__c = loanApplication.Id,
            Is_Active__c = true,
            IFSC_CODE__c = 'YESB0SKNS08',
            Account_Holder_Name__c = 'TESTDEALERBank',
            Account_No__c = '12312312',
            Account_Type__c = 'Current',
            Bank_branch_name__c = 'YES Bank',
            Bank_Name__c = 'Test1'
        );
        insert addOnBanking;

        Add_On_Product__c coApplicantAddOn = new Add_On_Product__c(
            Loan__c = loanApplication.Id,
            Name = 'Body Funding Co-Applicant',
            Product__c = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING,
            Add_On_Product_Type__c = 'Other',
            Loan_Asset__c = loanAsset.Id,
            Add_On_Funding_Amount__c = 1500,
            Hold_Disbursement__c = GlobalConstants.NO,
            Disbursement_To__c = GlobalConstants.CO_APPLICANT,
            Disbursement_Type__c = 'Regular',
            Applicant__c = coApplicant != null ? coApplicant.Id : null,
            Is_Active__c = true
        );
        insert coApplicantAddOn;

        Disbursement_Banking_Detail__c coApplicantBanking = new Disbursement_Banking_Detail__c(
            Add_On_Product__c = coApplicantAddOn.Id,
            Loan__c = loanApplication.Id,
            Is_Active__c = true,
            IFSC_CODE__c = 'YESB0SKNS08',
            Account_Holder_Name__c = 'COAPPLICANTBANK',
            Account_No__c = '45645645',
            Account_Type__c = 'Current',
            Bank_branch_name__c = 'YES Bank',
            Bank_Name__c = 'Test1'
        );
        insert coApplicantBanking;

        Add_On_Product__c financierAddOn = new Add_On_Product__c(
            Loan__c = loanApplication.Id,
            Name = 'Body Funding Financier',
            Product__c = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING,
            Add_On_Product_Type__c = 'Other',
            Loan_Asset__c = loanAsset.Id,
            Add_On_Funding_Amount__c = 2500,
            Hold_Disbursement__c = GlobalConstants.YES,
            Disbursement_To__c = GlobalConstants.FINANCIER,
            Disbursement_Type__c = 'Regular',
            Is_Active__c = true
        );
        insert financierAddOn;

        Disbursement_Banking_Detail__c financierBanking = new Disbursement_Banking_Detail__c(
            Add_On_Product__c = financierAddOn.Id,
            Loan__c = loanApplication.Id,
            Is_Active__c = true,
            IFSC_CODE__c = 'YESB0SKNS08',
            Account_Holder_Name__c = 'FINANCIERBANK',
            Account_No__c = '78978978',
            Account_Type__c = 'Current',
            Bank_branch_name__c = 'YES Bank',
            Bank_Name__c = 'Test1'
        );
        insert financierBanking;

        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response =
            '{' +
            '    "applicationNumber": "001000000755",' +
            '    "loanAccountNumber": null,' +
            '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",' +
            '    "disbursalEntryResponse": [' +
            '        {' +
            '            "disbursalReferenceNumber": 5002608,' +
            '            "disbursalAmount": "INR~150000.00",' +
            '            "adjustmentAmount": "INR~-3350.00"' +
            '        }' +
            '    ],' +
            '    "successMessage": "Disbursal Operation Initiated Successfully",' +
            '    "chargesResponse": [],' +
            '    "receiptResponse": [],' +
            '    "instrumentDetailsResponse": [],' +
            '    "errorCode": null,' +
            '    "errorDescription": null' +
            '}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            lh.sendDisbursalRequest();
        }
        Test.stopTest();

        loanApplication = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }

    /**
    * @description Test method for related loan application disbursal
    **/
    @isTest
    static void testRelatedLoanApplicationDisbursal() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];

        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = loanApplication.Id;
        rla.Loan_Account_Number__c = 'RLA-0001';
        rla.Do_Generation_Status__c = 'Not Started';
        insert rla;

        Integration_Master__c master = [SELECT Id FROM Integration_Master__c WHERE Name = 'LMS_Disbursal_API' LIMIT 1];
        Integration_Checklist__c relatedChecklist = new Integration_Checklist__c(
            Loan__c = loanApplication.Id,
            Integration_Master__c = master.Id,
            Related_Loan_Application__c = rla.Id,
            Is_Latest__c = true
        );
        insert relatedChecklist;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response =
            '{' +
            '    "applicationNumber": "001000000755",' +
            '    "loanAccountNumber": null,' +
            '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",' +
            '    "disbursalEntryResponse": [' +
            '        {' +
            '            "disbursalReferenceNumber": 5002608,' +
            '            "disbursalAmount": "INR~150000.00",' +
            '            "adjustmentAmount": "INR~-3350.00"' +
            '        }' +
            '    ],' +
            '    "successMessage": "Disbursal Operation Initiated Successfully",' +
            '    "chargesResponse": [],' +
            '    "receiptResponse": [],' +
            '    "instrumentDetailsResponse": [],' +
            '    "errorCode": null,' +
            '    "errorDescription": null' +
            '}';

        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id, rla.Id);
            lh.sendDisbursalRequest();
        }
        Test.stopTest();

        rla = [SELECT Id, LMS_Integration_Status__c, LMS_Disbursal_ID__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
        Assert.areNotEqual(null, rla.LMS_Integration_Status__c);
        //Assert.areNotEqual(null, rla.LMS_Disbursal_ID__c);
    }

    /**
    * @description Minimal test for OEM disbursal with Dealer Subvention (covers getOEMPayeeDetails, getDealerPayeeEntry, getTotalDeductibleChargeAmount)
    **/
    @isTest
    static void testOEMWithDealerSubvention() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id, Dealer_Subvention__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        loanApplication.Disbursement_To__c = GlobalConstants.OEM;
        loanApplication.Disbursement_Type__c = 'Regular';
        loanApplication.Dealer_Subvention__c = 1000;
        update loanApplication;

        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response =
            '{"applicationNumber":"001000000755","disbursalEntryResponse":[{"disbursalReferenceNumber":5002608}],"successMessage":"Disbursal Operation Initiated Successfully","errorDescription":null}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            lh.sendDisbursalRequest();
        }
        Test.stopTest();

        loanApplication = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }

    /**
    * @description Minimal test for constructor with null relatedLoanApplicationId
    **/
    @isTest
    static void testConstructorWithNullRelatedLoan() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        Test.startTest();
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id, null);
            Assert.areNotEqual(null, lh);
        }
        Test.stopTest();
    }

    /**
    * @description Minimal test for body funding add-on with Vendor_Same_as_Dealer = Yes
    **/
    @isTest
    static void testBodyFundingVendorSameAsDealer() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id, Contract_Type__c, Sector__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        loanApplication.Sector__c = GlobalConstants.BCV_SECTOR;
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_NEW;
        update loanApplication;

        Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];

        Add_On_Product__c bodyFundingAddOn = new Add_On_Product__c(
            Loan__c = loanApplication.Id,
            Name = 'Body Funding Add-On',
            Product__c = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING,
            Add_On_Product_Type__c = 'Other',
            Loan_Asset__c = loanAsset.Id,
            Add_On_Funding_Amount__c = 500,
            Hold_Disbursement__c = GlobalConstants.NO,
            Disbursement_To__c = GlobalConstants.DEALER,
            Disbursement_Type__c = 'Regular',
            Vendor_Same_as_Dealer__c = GlobalConstants.YES,
            Is_Active__c = true
        );
        insert bodyFundingAddOn;

        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response =
            '{"applicationNumber":"001000000755","disbursalEntryResponse":[{"disbursalReferenceNumber":5002608}],"successMessage":"Disbursal Operation Initiated Successfully","errorDescription":null}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            lh.sendDisbursalRequest();
        }
        Test.stopTest();

        loanApplication = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
        Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }

    /**
    * @description Minimal test for getDisbursalHoldPayment with Credit_Days > 0
    **/
    @isTest
    static void testGetDisbursalHoldPayment() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id, Credit_Days__c, Hold_Disbursement__c, Hold_Disbursement_Amount__c, Sanctioned_Loan_Amount__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        loanApplication.Hold_Disbursement__c = GlobalConstants.YES;
        loanApplication.Hold_Disbursement_Amount__c = 5000;
        loanApplication.Credit_Days__c = 0;
        update loanApplication;

        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response =
            '{"applicationNumber":"001000000755","disbursalEntryResponse":[{"disbursalReferenceNumber":5002608}],"successMessage":"Disbursal Operation Initiated Successfully","errorDescription":null}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            LMSDisbursalWrapper.PayeeDetails holdPayee = lh.getDisbursalHoldPayment(5000);
            Assert.areNotEqual(null, holdPayee);
            Assert.areEqual('5000', holdPayee.paymentAmount);
        }
        Test.stopTest();
    }

    @isTest
    static void testPayeeDetailsFullHoldPercentageBranch() {
        Test.startTest();
        Opportunity loanApplication = [
            SELECT Id, Disbursement_To__c, Disbursement_Type__c, Hold_Disbursement__c, Hold_Disbursement_Type__c,
                   Hold_Disbursement_Percentage__c, Hold_Disbursement_Amount__c, Credit_Days__c,
                   Sanctioned_Loan_Amount__c
            FROM Opportunity
            WHERE Application_Number__c = 'APPL00102146'
            LIMIT 1
        ];
        loanApplication.Disbursement_To__c = GlobalConstants.DEALER;
        loanApplication.Disbursement_Type__c = 'Regular';
        loanApplication.Hold_Disbursement__c = GlobalConstants.YES;
        loanApplication.Hold_Disbursement_Type__c = GlobalConstants.PERCENT_HOLD_DISB_TYPE;
        loanApplication.Hold_Disbursement_Percentage__c = 100;
        loanApplication.Hold_Disbursement_Amount__c = 0;
        loanApplication.Credit_Days__c = 0;
        if (loanApplication.Sanctioned_Loan_Amount__c == null) {
            loanApplication.Sanctioned_Loan_Amount__c = 100000;
        }
        update loanApplication;

        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            List<LMSDisbursalWrapper.PayeeDetails> payees = lh.getPayeeDetails();
            Assert.areNotEqual(0, payees.size(), 'Payee list should not be empty for full-hold branch.');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetPaymentDetailsRtgsBranch() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id, Disbursement_Type__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        loanApplication.Disbursement_Type__c = 'Regular';
        update loanApplication;

        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            LMSDisbursalWrapper.PaymentDetails pd = lh.getPaymentDetails(1000000);
            Assert.areNotEqual(null, pd, 'Payment details should be generated.');
        }
        Test.stopTest();
    }

    @isTest
    static void testOEMPayeeDetailsMissingDealerBankMaster() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id, Disbursement_To__c, Disbursement_Type__c, Dealer_Subvention__c FROM Opportunity WHERE Application_Number__c = 'APPL00102146' LIMIT 1];
        loanApplication.Disbursement_To__c = GlobalConstants.OEM;
        loanApplication.Disbursement_Type__c = 'Regular';
        loanApplication.Dealer_Subvention__c = 1000;
        update loanApplication;

        Loan_Asset__c asset = [SELECT Id, Dealer_Broker_Name__c FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
        Account dealer = [SELECT Id, IFSC_Code__c FROM Account WHERE Id = :asset.Dealer_Broker_Name__c LIMIT 1];
        dealer.IFSC_Code__c = 'INVALID00001';
        update dealer;

        Boolean exceptionThrown = false;
        User u = [SELECT Id FROM User WHERE FirstName = 'test' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            try {
                lh.getOEMPayeeDetails();
            } catch (Exception ex) {
                exceptionThrown = true;
                Assert.isNotNull(ex.getMessage(), 'Exception message should be populated.');
            }
        }
        Test.stopTest();
        Assert.isTrue(exceptionThrown, 'Expected missing bank master exception for dealer IFSC.');
    }
     /**
    * @description Test method for disbursalto TA Account
    * @author Rohit Goel | 10-11-2023 
    **/
	@isTest
    static void testPLPositive1(){
        Test.startTest();
            Opportunity loanApplication = [SELECT Id,Sector__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        	loanApplication.Sector__c ='BPL';
			Update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
     /**
    * @description Test method for disbursalto TA Account
    * @author Rohit Goel | 10-11-2023 
    **/
	@isTest
    static void testPLPositive2(){
        Test.startTest();
            Opportunity loanApplication = [SELECT Id,Sector__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
        	loanApplication.Sector__c ='BPL';
			Update loanApplication;
        	List<Disbursement_Banking_Detail__c> disbursementBankRecList =[SELECT Id,Loan__c FROM Disbursement_Banking_Detail__c WHERE Loan__c =:loanApplication.Id];
        	Delete disbursementBankRecList;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Limit 1];
            User u = [SELECT ID from user where firstName = 'test'  ORDER BY CreatedDate Desc LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            String json=		'{'+
        '    "applicationNumber": "001000000755",'+
        '    "loanAccountNumber": null,'+
        '    "responseReferenceNumber": "c000196d-fe30-4ece-aa2a-dd6e71988734",'+
        '    "disbursalEntryResponse": ['+
        '        {'+
        '            "disbursalReferenceNumber": 5002608,'+
        '            "disbursalAmount": "INR~150000.00",'+
        '            "adjustmentAmount": "INR~-3350.00"'+
        '        }'+
        '    ],'+
        '    "successMessage": "Disbursal Operation Initiated Successfully",'+
        '    "chargesResponse": ['+
        '        {'+
        '            "chargeId": 5201088,'+
        '            "isFp": false,'+
        '            "chargeName": "Margin Money Received from Customer by MMFSL",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1250.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201089,'+
        '            "isFp": false,'+
        '            "chargeName": "Processing Fee Received From Customer",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201090,'+
        '            "isFp": false,'+
        '            "chargeName": "STAMP CHARGES RECEIVED",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 100.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        },'+
        '        {'+
        '            "chargeId": 5201091,'+
        '            "isFp": false,'+
        '            "chargeName": "DOCUMENTATION CHARGES - RU",'+
        '            "applicantName": null,'+
        '            "chargeAmount": 1000.00,'+
        '            "pendingAmount": 0.00,'+
        '            "isAdjusted": true,'+
        '            "entryNumber": 1,'+
        '            "operationNumber": 1,'+
        '            "chargeAdjustmentType": "Collectable and Deductable"'+
        '        }'+
        '    ],'+
        '    "receiptResponse": [],'+
        '    "instrumentDetailsResponse": [],'+
        '    "errorCode": null,'+
        '    "errorDescription": null'+
        '}';
            mockResponse.response=	json;
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSDisbursalHandler lh = new LMSDisbursalHandler(loanApplication.Id);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
					lh.sendDisbursalRequest();
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Number__c = 'APPL00102146' Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null,loanApplication.LMS_Integration_Status__c);
    }
}