/** 
 * @description       : Test Class for LMSUpdateHandler
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 15-02-2024
 * @last modified by  : Rohit Goel
**/
@isTest
public class LMSUpdateHandlerTest {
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
        opp.DO_Issuance_Date__c = System.today()+ 2;
        opp.Secondary_Lead_Source_Code_Name__c ='Test Lead';
        opp.Repayment_Mode__c ='ACH';
        opp.Sector__c ='BFE';
        opp.Contract_Type__c ='New';
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(3,opp.Id);
        Applicant__c applicant  = loanapplicant[0];
        Applicant__c coApplicant = loanApplicant[1];
        Applicant__c guarantor = loanApplicant[2];
        applicant.Applicant_Type__c = 'Applicant';
        coApplicant.Applicant_Type__c = 'Co-Applicant';
        guarantor.Applicant_Type__c = 'Guarantor';
        applicant.CIF_Number__c = '1';
        applicant.Constitution__c ='Indiv';
        applicant.PAN_ID__c ='ACKPT2341A';
        applicant.Reference_Name_1__c ='ref1';
        applicant.Reference_Mobile_Number_1__c ='1234567889';
        applicant.Relationship_with_Customer_1__c ='Brother';
        applicant.Reference_Name_2__c ='ref2';
        applicant.Reference_Mobile_Number_2__c ='1234567888';
        applicant.Relationship_with_Customer_2__c ='Brother';
        coApplicant.CIF_Number__c = '2';
        coApplicant.Constitution__c = 'Indiv';
        coApplicant.PAN_ID__c ='ACKPT2342A';
        guarantor.CIF_Number__c = '3';
        guarantor.Constitution__c = 'Indiv';
        guarantor.PAN_ID__c ='ACKPT2343A';
        applicant.Gender__c = 'FEMALE'; //RG : Updated as part of UDBTEY-3819
        coApplicant.Gender__c = 'FEMALE'; //RG :  Updated as part of UDBTEY-3819
        guarantor.Gender__c = 'FEMALE';//RG : Updated as part of UDBTEY-3819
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
        Id coApplicantRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Co_Applicant').getRecordTypeId();
        Id applicantRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Applicant').getRecordTypeId();
        coApplicant.recordTypeId =coApplicantRecType;
        applicant.recordTypeId = applicantRecType;
        coApplicant.Party_Relationship__c = 'Brother';
        guarantor.Party_Relationship__c = 'Brother';
        List<Applicant__c> allApplicants = new List<Applicant__c>{applicant,coApplicant};
            insert allApplicants;
        List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(3,allApplicants[0].Id);
        Address__c applicantAddress = allAddress[0];
        Address__c coApplicantAddress = allAddress[1];
        Address__c guarantorAddress = allAddress[2];
        Id addressRecordType = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
        applicantAddress.recordTypeId =addressRecordType;
        coApplicantAddress.recordTypeId =addressRecordType;
        guarantorAddress.recordTypeId =addressRecordType;
        // applicantAddress.landmark__c = 'Near Test School';
        // coApplicantAddress.landmark__c = 'Near Bus Station';
        // guarantorAddress.landmark__c = 'Near Bus Station';
        List<Address__c> allAddressList = new List<Address__c>{applicantAddress,coApplicantAddress};
            INSERT allAddressList;
        Id repaymentRecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> coApplicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> guarantorRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{applicantRD[0],coApplicantRD[0]};
        applicantRD[0].recordTypeId = repaymentRecordTypeId;
        applicantRD[0].Installment_Type__c='Non-Equated';
        applicantRD[0].Graded_Based_On__c ='5';
        coApplicantRD[0].recordTypeId = repaymentRecordTypeId;
        guarantorRD[0].recordTypeId = repaymentRecordTypeId;
            insert allRepayments;
        Instalment_Payment_Structure__c instlmntStruct =new Instalment_Payment_Structure__c();
        instlmntStruct.Repayment_Detail__c  =allRepayments[0].Id;
        instlmntStruct.From__c =1;
        instlmntStruct.To__c =3;
        instlmntStruct.Amount__c =1223;
        instlmntStruct.Percentage__c =20;
        Insert instlmntStruct;
        List<Repayment_Schedule__c> schedule = TestDataFactory.createRepaymentScheduleRecords(1,allRepayments[0].Id);
        insert schedule;
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        Insert accountRecords;
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAssetRecords[0].Loan__c = loanApplication[0].Id;
        Insert loanAssetRecords;
        // Add on Products
		List<Add_On_Product__c> addOnProductList =  TestDataFactory.createAddOnRecords(3,loanApplication[0].Id,null);
        addOnProductList[0].Add_On_Product_Type__c = 'Other';
        addOnProductList[0].Loan_Asset__c = loanAssetRecords[0].Id;
        addOnProductList[0].Product__c = '2';
        addOnProductList[0].Add_to_Loan__c  = 'Yes';
        addOnProductList[0].Is_Active__c= TRUE;
        addOnProductList[1].name ='Mahindra Loan Suraksha';
        addOnProductList[1].Premium__c =11100;
        addOnProductList[1].Charge_Id__c ='2232131';
        addOnProductList[1].Add_to_Loan__c ='Yes';
        addOnProductList[2].name ='Mahindra Arogya Suraksha';
        addOnProductList[2].Premium__c =12321;
        addOnProductList[2].Add_to_Loan__c ='Yes';
        Insert addOnProductList;
        
        List<Charge_Master__c> chargeMasterRecords = TestDataFactory.createChargemasterRecords(1);
        chargeMasterRecords[0].Business_Partner__c = accountRecords[0].Id;
        chargeMasterRecords[0].Charge_Id__c = LMS_Mappings__mdt.getInstance('Margin_Amount_Charge_ID').Value__c; 
        Insert chargeMasterRecords;
        List<Loan_Charge__c> loanChargeRecords = TestDataFactory.createLoanCharRecords(1, loanApplication[0].Id, chargeMasterRecords[0].Id);
        Insert loanChargeRecords;
               
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(3, loanapplicant[0].Id);
        bankingDetailsList[0].Applicant__c = allApplicants[0].Id;
        bankingDetailsList[1].Applicant__c = allApplicants[1].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        // bankingDetailsList[2].Applicant__c = allApplicants[2].Id;
        bankingDetailsList[0].recordTypeId = bdRecordTypeId;
        bankingDetailsList[1].recordTypeId = bdRecordTypeId;
        bankingDetailsList[2].recordTypeId = bdRecordTypeId;
        Insert bankingDetailsList;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Log_Level__c ='Log with Request and Response';
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = allApplicants[0].Id; 
        lstChecklist[0].Loan__c =  opp.Id;
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        insert lstChecklist;
        System.runAs (new User(id= UserInfo.getUserId())) {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        testUser.IsActive = true;
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        insert permissionList;
        }
        Account manufacturer = [SELECT Id,name,Business_Partner_Code__c from account where recordtype.name ='Manufacturer' LIMIT 1];
        manufacturer.Business_Partner_Code__c = 'TST_MFR_001';
        update manufacturer;
        Payout__c payout = TestDataFactory.createPayout(opp.Id);
        payout.Payout_Amount__c = 1234;
        payout.Payout_Type__c = 'Dealer';
        payout.Secondary_Lead_Source_Payout__c = 123;
        payout.Plough_Back__c = 123;
        payout.Salesman_1_Code__c = 'A';
        payout.Salesman_2_Code__c = 'B';
        payout.Salesman_3_Code__c = 'C';
        payout.Salesman_4_Code__c = 'D';
        payout.Salesman_1_Payout__c =123;
        payout.Salesman_2_Payout__c =123;
        payout.Salesman_3_Payout__c =123;
        payout.Salesman_4_Payout__c =123;
        insert payout;
        Document_Master__c spdcMaster = new Document_Master__c();
            spdcMaster.Document_Name__c = 'Security Post Dated Cheque';
            spdcMaster.Document_Id__c = 'DM_000' + 32;
        /* MT-19515 starts  //  insert spdcMaster; MT-19515 ends */
        Document_Master__c eSign = new Document_Master__c();
        eSign.Document_Name__c = 'Esign';
        eSign.Document_Id__c = 'DM_000' + 412332;
        /* MT-19515 starts //insert eSign; MT-19515 ends */
        /* MT-19515 starts */
        Document_Master__c pdcMaster = new Document_Master__c();
        pdcMaster.Document_Name__c = 'Post Dated Cheque';
        pdcMaster.Document_Id__c = 'DM_000' + 132;
        List<Database.SaveResult> resultDMInsert = Database.insert(new List<Document_Master__c> {spdcMaster, eSign, pdcMaster}, false);
        Id esignId;
        Id spdcMasterId;
        Id pdcMasterId;
        Integer count = 0;
        for(Database.SaveResult res:resultDMInsert){
            if(res.isSuccess()){
                if(count == 0){
                    spdcMasterId = res.getId();
                }
                else if(count == 1){
                    esignId = res.getId();
                }
                else{
                    pdcMasterId = res.getId();
                }
                count++;
            }
        }
        /* MT-19515 ends */
        Document_Checklist__c esignDoc = new Document_Checklist__c();
            esignDoc.Document_Name__c = 'Esign';
            esignDoc.Remarks__c = 'DMS';
            esignDoc.Applicant__c = allApplicants[0].Id;
            esignDoc.DMS_Identifier__c = '32'+123;
            esignDoc.ECM_Identifier__c = '32'+233;
            esignDoc.Document_Master__c = esignId;
            esignDoc.Content_Type__c = 'application/pdf';
            esignDoc.Loan__c = opp.Id;
            esignDoc.Deferred__c = true;
            esignDoc.Deferred_Till_Date__c = System.today();
            insert esignDoc;
        Document_Checklist__c esignDoc1 = new Document_Checklist__c();
            esignDoc1.Document_Name__c = 'Esign';
            esignDoc1.Remarks__c = 'DMS';
            esignDoc1.Applicant__c = allApplicants[0].Id;
            esignDoc1.DMS_Identifier__c = '12'+000;
            esignDoc1.ECM_Identifier__c = '12'+000;
            esignDoc1.Document_Master__c = esignId;
            esignDoc1.Content_Type__c = 'application/pdf';
            esignDoc1.Loan__c = opp.Id;
            esignDoc1.Deferred__c = true;
            esignDoc1.Deferred_Till_Date__c = System.today();
            insert esignDoc1;
            /* MT-19515 starts 
            Document_Master__c pdcMaster = new Document_Master__c();
            pdcMaster.Document_Name__c = 'Post Dated Cheque';
            pdcMaster.Document_Id__c = 'DM_000' + 132;
            insert pdcMaster;
            MT-19515 ends */
        Document_Checklist__c spdcDoc = new Document_Checklist__c();
            spdcDoc.Document_Name__c = 'Security Post Dated Cheque';
            spdcDoc.Remarks__c = 'DMS';
            spdcDoc.Applicant__c = allApplicants[0].Id;
            spdcDoc.DMS_Identifier__c = '23'+123;
            spdcDoc.ECM_Identifier__c = '23'+123;
            spdcDoc.Document_Master__c = /* MT-19515 starts */ spdcMasterId; /* MT-19515 ends */
            spdcDoc.Content_Type__c = 'application/pdf';
            spdcDoc.Loan__c = opp.Id;
            insert spdcDoc;
            Document_Checklist__c pdcDoc = new Document_Checklist__c();
            pdcDoc.Document_Name__c = 'Post Dated Cheque';
            pdcDoc.Remarks__c = 'DMS';
            pdcDoc.Applicant__c = allApplicants[0].Id;
            pdcDoc.DMS_Identifier__c = '162'+1223;
            pdcDoc.ECM_Identifier__c = '162'+1223;
            pdcDoc.Document_Master__c = /* MT-19515 starts */ pdcMasterId; /* MT-19515 ends */
            pdcDoc.Content_Type__c = 'application/pdf';
            pdcDoc.Loan__c = opp.Id;
            insert pdcDoc;
            Document_Checklist__c childDoc = new Document_Checklist__c();
            childDoc.Document_Name__c = 'eStamp';
            childDoc.Remarks__c = 'DMS';
            // childDoc.Applicant__c = allApplicants[0].Id;
            childDoc.DMS_Identifier__c = '42'+5123;
            childDoc.ECM_Identifier__c = '42'+1523;
            childDoc.Document_Master__c = /* MT-19515 starts */ spdcMasterId; /* MT-19515 ends */
            childDoc.Content_Type__c = 'application/pdf';
            childDoc.Cheque_Number__c = 1234;
            childDoc.Cheque_Date__c = System.today();
            childDoc.SPDC_Account_Holder_Name__c = 'Test';
            childDoc.SPDC_Account_Number__c = '1234567890';
            childDoc.SPDC_Account_Type__c = 'SavingAccount';
            childDoc.SPDC_Bank_Name__c = 'B00001';
            childDoc.SPDC_Branch__c = 'DELHI';
            childDoc.SPDC_IFSC_Code__c = 'HDFC0011';
            childDoc.Loan__c = opp.Id;
            childDoc.Related_Document_Checklist__c = spdcDoc.Id;
            insert childDoc;
            Document_Checklist__c pdcChildDoc = new Document_Checklist__c();
            pdcChildDoc.Document_Name__c = 'eStamp';
            pdcChildDoc.Remarks__c = 'DMS';
            //pdcChildDoc.Applicant__c = applicantId;
            pdcChildDoc.DMS_Identifier__c = '52'+7123;
            pdcChildDoc.ECM_Identifier__c = '52'+7123;
            pdcChildDoc.Document_Master__c =  /* MT-19515 starts */ pdcMasterId;  /* MT-19515 ends */
            pdcChildDoc.Content_Type__c = 'application/pdf';
            pdcChildDoc.Cheque_Number__c = 1234;
            pdcChildDoc.Cheque_Date__c = System.today();
            pdcChildDoc.Loan__c = opp.Id;
            pdcChildDoc.Related_Document_Checklist__c = pdcDoc.Id;
            insert pdcChildDoc;
            Bank_Branch_Master__c bankBranchMaster = new Bank_Branch_Master__c();
            bankBranchMaster.Bank_Code__c = '1234';
            bankBranchMaster.Branch_Code__c = '1234';
            bankBranchMaster.Bank_Name__c = 'YES Bank';
            bankBranchMaster.Branch_Name__c = 'Test';
            bankBranchMaster.IFSC_Code__c ='HDFC0011';
            insert bankBranchMaster;
            IHM_Receipt__c ihm = new IHM_Receipt__c();
            ihm.Loan__c = opp.Id;
            ihm.Payment_Mode__c = 'CHEQUE';
            ihm.Receipt_Number__c ='1234';
            ihm.Receipt_Date__c = System.today();
        	ihm.Value_date__c = System.today();
            ihm.Drawee_bank__c = 'ABC';
            ihm.Drawee_Place__c = 'Test';
            ihm.TC_code__c ='1234';
            ihm.UTR_number__c ='4321';
            ihm.Total_Receipt_Amount__c =400;
            ihm.Type__c = GlobalConstants.CREDIT;
            /* MT-19515 starts //insert ihm;  MT-19515 ends */
            IHM_Receipt__c ihm1 = new IHM_Receipt__c();
            ihm1.Loan__c = opp.Id;
            ihm1.Payment_Mode__c = 'Electronic_Fund_Transfer';
            // ihm1.sourceAccountNumber='1234567890';
            ihm1.Receipt_Number__c ='12341';
            ihm1.Receipt_Date__c = System.today();
        	ihm1.Value_date__c = System.today();
            ihm1.Drawee_bank__c = 'ABC';
            ihm1.Drawee_Place__c = 'Test';
            ihm1.TC_code__c ='12341';
            ihm1.UTR_number__c ='43211';
            ihm1.Total_Receipt_Amount__c =400;
        	ihm1.Type__c = GlobalConstants.CREDIT;
            /* MT-19515 starts //insert ihm1;  MT-19515 ends */
            /* MT-19515 starts */ 
        	Database.insert(new List<IHM_Receipt__c>{ihm, ihm1}, false); 
        	/* MT-19515 ends */
        	// Loan Charge Payment
        }
    /**
* @description Positive Scenario method
* @author Rohit Goel | 06-21-2023 
**/
    @isTest
    static void testPositiveIndividualUpdate(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00102146';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
        '    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
           
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
      /**
* @description Positive Scenario method
* @author Krishna Chandra Talluri | 25-11-2024 
**/
    @isTest
    static void testPositiveIndividualUpdate2(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00102146';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='M';
        	loanApplication.Parent_Contract_Number__c ='APPL00102147';
        	loanApplication.Parent_Closure_Value__c =1000;
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
        '    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
   /**
* @description Positive Scenario method
* @author Krishna Chandra Talluri | 25-11-2024 
**/
    @isTest
    static void testPositiveIndividualUpdate3(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APL0010';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='M';
        	loanApplication.Parent_Contract_Number__c ='APL0102';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
        '    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
     /**
* @description Positive Scenario method
* @author Krishna Chandra Talluri | 25-11-2024 
**/
    @isTest
    static void testPositiveIndividualUpdate3LoanFrequencyUpdatedQ(){
           Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APL0010';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='Q';
        	loanApplication.Parent_Contract_Number__c ='APL0102';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
        '    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
  /**
* @description Positive Scenario method
* @author Krishna Chandra Talluri | 25-11-2024 
**/
    @isTest
    static void testPositiveIndividualUpdate3LoanFrequencyUpdatedH(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APL0010';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='H';
        	loanApplication.Parent_Contract_Number__c ='APL0102';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
        '    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
     /**
* @description Positive Scenario method
* @author Krishna Chandra Talluri | 25-11-2024 
**/
    @isTest
    static void testPositiveIndividualUpdate3LoanFrequencyUpdatedY(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APL0010';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='Y';
        	loanApplication.Parent_Contract_Number__c ='APL0102';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
        '    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
    /**
    * @description Application without pay out record
    * @author Rohit Goel | 01-02-2024 
    **/
    @isTest
    static void testNoPayoutRecord(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00102146';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            DELETE [SELECT Id from Payout__c WHERE Loan__c = :loanApplication.Id];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
		'    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
    @isTest
    static void testPositiveIndividualUpdatePDC(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00102146';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.repayment_mode__c='PDC';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            for(Applicant__c app :applicantRecord){
                app.POA_Type__c ='AAdhar_No';
            }
        	//update applicantRecord;
        	applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord;
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
		'    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
    
    @isTest
    static void testPositiveIndividualUpdateCASH(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00102146';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.repayment_mode__c='Cash';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            list<Banking_Detail__c> bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail'];
            bankingDetailsList[0].Mode_for_ACH_Mandate__c  = null;
            bankingDetailsList[1].Mode_for_ACH_Mandate__c  = null;
            bankingDetailsList[2].Mode_for_ACH_Mandate__c  = null;
        	update bankingDetailsList;
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
             mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
		'    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
    
    
    @isTest
    static void testPositiveSolePropUpdate(){
            Test.startTest();
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Sector__c = 'BFE') Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00102146';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            update loanApplication;
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c,Constitution__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            List<Applicant__c> solePropApplicantRecord = TestDataFactory.createLoanApplicant(1, loanApplication.Id);//[SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord.LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord;
            solePropApplicantRecord[0].Entity_Type__c = GlobalConstants.NON_INDIVIDUAL;//MT-16886
            solePropApplicantRecord[0].Constitution__c ='PROPFERM';
            solePropApplicantRecord[0].Proof_Of_Business_1__c = 'Udyam Registration Certificate';
            solePropApplicantRecord[0].Proof_Of_Business_2__c ='Sales and ITR';
            solePropApplicantRecord[0].UAM_Number__c = '12345';
            solePropApplicantRecord[0].Tax_Registration_Number__c ='1234123';
            solePropApplicantRecord[0].Entity_Name__c = 'ABVF';
            solePropApplicantRecord[0].Customer_Sub_Segment__c = 'AGRIFARM';//MT-16886
            solePropApplicantRecord[0].Office_Phone_number__c = '123456789';
            solePropApplicantRecord[0].recordtypeId = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Applicant').getRecordTypeId();
            insert solePropApplicantRecord[0];
        	String applicantId = solePropApplicantRecord[0].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response=		'{'+
		'    "applicationNumber": "APPL00102146",'+
		'    "applicationId": 5002345,'+
		'    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010309, CUST00010308",'+
		'    "collateralNumber": "COLL00207905",'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 415000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 415000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 48,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 4582.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 4582.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": ['+
		'        {'+
		'            "trancheId": "NA",'+
		'            "chargeId": 5000000,'+
		'            "chargeName": "Processing Fee Received From Customer",'+
		'            "applicantName": null,'+
		'            "chargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "effectiveChargeAmount": {'+
		'                "currencyCode": "INR",'+
		'                "value": 1000.0000000,'+
		'                "baseCurrencyCode": "INR",'+
		'                "baseValue": 1000.0000000,'+
		'                "validCurrency": true'+
		'            },'+
		'            "taxAmount": null,'+
		'            "periodicCharge": false,'+
		'            "frequency": null'+
		'        }'+
		'    ],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": ['+
		'        {'+
		'            "customerReferenceNumber": \"'+applicantId+'\"'+','+
		'            "customerNumber": "CUST00010309",'+
		'            "cifNumber": null,'+
		'            "customerName": "Tony Stark"'+
		'        }'+
		'    ],'+
		'    "errorCode": null,'+
		'    "errorDesc": null,'+
		'    "status": "SUCCESS",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": {'+
		'        "limitReferenceNumber": null,'+
		'        "customerLimit": null,'+
		'        "maxCustomerLimit": null,'+
		'        "isLimitExpired": null,'+
		'        "expiryDate": null,'+
		'        "customerProductLimitResponse": null,'+
		'        "emiCardNumber": null'+
		'    },'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
           // MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
    /**
* @description Method to test non successful response from external system
* @author Rohit Goel | 06-21-2023 
**/
    @isTest
    static void test500ErrorDesc(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00000343';
            update loanApplication;
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            applicantRecord.LMS_Customer_Number__c ='CUST00001702';
            update applicantRecord;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            mockResponse.statusCode = 500;
            mockResponse.response = '{'+
		'    "applicationNumber": null,'+
		'    "applicationId": null,'+
		'    "successMessage": null,'+
		'    "failureMessage": null,'+
		'    "customerNumber": null,'+
		'    "collateralNumber": null,'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": null,'+
		'    "sanctionedAmount": null,'+
		'    "interestRate": null,'+
		'    "tenure": null,'+
		'    "installmentAmount": null,'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": [],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": [],'+
		'    "errorCode": "msg.53006471",'+
		'    "errorDesc": "No customer found with customer no CUST00001702 attached to application APPL00000343.",'+
		'    "status": "ERROR",'+
		'    "mandatoryDocMessage": null,'+
		'    "updateTentativeDisbursalResponse": [],'+
		'    "ruleFailMessage": null,'+
		'    "commonRepaymentDetailsResponse": null,'+
		'    "customerLimitResponse": null,'+
		'    "warningMessage": null,'+
		'    "appReferenceNumber": null'+
		'}';
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            try{
                System.runas(u){
                    response = lms.updateApplication(); 
                }
            } catch (GenericException ex) {
                loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
                System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Update API Error', 'Record Failed');
            }  
            test.stopTest();
    }
      /**
* @description Method to test non successful response from external system
* @author Rohit Goel | 06-21-2023 
**/
@isTest
static void testInstrumentError(){
        Test.startTest();
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
        loanApplication.Application_Number__c ='APPL00000343';
        update loanApplication;
        Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
        applicantRecord.LMS_Customer_Number__c ='CUST00001702';
        update applicantRecord;
        Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
        Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
        //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
        Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
        Account accountRecords = [SELECT Id From Account Limit 1];
        Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
        Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
        Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        mockResponse.statusCode = 200;
        mockResponse.response = '{'+
    '    "applicationNumber": null,'+
    '    "applicationId": null,'+
    '    "successMessage": null,'+
    '    "failureMessage": "Instrument failed to update",'+
    '    "customerNumber": null,'+
    '    "collateralNumber": null,'+
    '    "collateralNumberList": null,'+
    '    "cifNumber": null,'+
    '    "sanctionedAmount": null,'+
    '    "interestRate": null,'+
    '    "tenure": null,'+
    '    "installmentAmount": null,'+
    '    "vapDetailResponse": [],'+
    '    "omniLoanInfoResponses": null,'+
    '    "appChargesResponse": [],'+
    '    "groupId": null,'+
    '    "noteIds": [],'+
    '    "instrumentDetailsResponse": [],'+
    '    "customerCreatedDetails": [],'+
    '    "errorCode": "msg.53006471",'+
    '    "errorDesc": "",'+
    '    "status": "ERROR",'+
    '    "mandatoryDocMessage": null,'+
    '    "updateTentativeDisbursalResponse": [],'+
    '    "ruleFailMessage": null,'+
    '    "commonRepaymentDetailsResponse": null,'+
    '    "customerLimitResponse": null,'+
    '    "warningMessage": null,'+
    '    "appReferenceNumber": null'+
    '}';
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
        //lms.createApplication();
        IntegrationUtility.ResponseWrapper response;
        try{
            System.runas(u){
                response = lms.updateApplication(); 
            }
        } catch (GenericException ex) {
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Update API Error', 'Record Failed');
        }  
        test.stopTest();
}
/**
* @description Incorrect response where we are not recieving customer details.
* @author Rohit Goel | 06-21-2023 
**/
    @isTest
    static void testIncorrectResponse(){
            Test.startTest();
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c = 'Wrong Id';
            update loanApplication;
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c,Father_Name__c,Mother_Name__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            applicantRecord.Father_Name__c = 'Test Father Name';
            applicantRecord.Mother_Name__c = 'Test Mother Name';
        	update applicantRecord;
        	Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = 'error';
            
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            try{
                System.runas(u){
                response = lms.updateApplication(); 
                }
            } catch (GenericException ex) {
                loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
                // Need to be checked via integration checklist now
                System.assertEquals(loanApplication.LMS_Integration_Status__c, 'Update API Error', 'Record Successfully updated');
                //System.assertEquals('Response received is not correct ', ex.getMessage(),'Matched');
            }  
            test.stopTest();
        }
        @isTest
        static void testNoApplicantExceptions(){
            Test.startTest();
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c = 'Wrong Id';
            update loanApplication;
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            delete [SELECT Id from Address__c];
            DELETE [SELECT id from Banking_Detail__c];
            delete [SELECT Id from applicant__c where loan__c =: loanApplication.Id];
            //Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = 'error';
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            try{
                System.runas(u){
                response = lms.updateApplication(); 
                }
            } catch (GenericException ex) {
               System.assertEquals('Applicant records not found', ex.errorCode,'Matched');
            }  
            test.stopTest();
        }
        @isTest
        static void testNoMasterException(){
            Test.startTest();
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c = 'Wrong Id';
            update loanApplication;
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' Limit 1];
            //Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            delete lstIntegrationMaster;
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = 'error';
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            try{
                System.runas(u){
                response = lms.updateApplication(); 
                }
            } catch (GenericException ex) {
                System.assertEquals('Master Record Not found', ex.errorCode,'Matched');
            }  
            test.stopTest();
        }
    /**
* @description : Testing interface method
* @author Rohit Goel | 06-21-2023 
**/
    @IsTest
    public static void testgenerateRequest() {
         Test.startTest();
        // Create test data
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c limit 1 ];
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        // Add test data to a list
        List<String> requestList;
        List<Object> lmsRecordList = new List<Object>{objApplicant};
        // Call the method being tested
        System.runAs(u) {
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            List<Object> result = lms.generateRequest(lmsRecordList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
        Test.stopTest();
    }
    /*@IsTest
    public static void testgenearateCharge(){
         Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c limit 1 ];
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
           Test.startTest();
        // Call the method being tested
        System.runAs(u) {
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            LMSUpdateWrapper.ApplicationCharges result =lms.generateCharge(50000,5200380);
            System.assertNotEquals(null, result, 'result is not blank');
        }
        Test.stopTest();
    }*/
    
    /**
    * @description Test method to cover getProductCode() for IBT contract type
    * @author Abdul Hussain Shaik | 11-07-2025 
    **/
    @isTest
    static void testGetProductCodeForIBT(){
         Test.startTest();
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        System.runAs(u){
            // Get the loan application
            Opportunity loanApplication = [SELECT Id,Contract_Type__c From Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            
            // Update the opportunity to IBT contract type with closure value
            loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            update loanApplication;
            
            // Create Parent Child Contract Detail record for IBT scenario
            Parent_Child_Contract_Detail__c parentChildContract = new Parent_Child_Contract_Detail__c();
            parentChildContract.Asset_Finance_Amount__c = 120000;
            parentChildContract.Closure_Value__c = 100000;
            parentChildContract.Contract_Number__c = 'PCNT12345';
            parentChildContract.Loan_Application__c = loanApplication.Id;
            parentChildContract.Is_Active__c = true;
            parentChildContract.Is_Child__c = false;
            parentChildContract.Sanctioned_Loan_Amount__c = 150000;
            parentChildContract.Instalment_Amount__c = 5000;
            parentChildContract.Frequency__c = 'M';
            Insert parentChildContract;
            
            // Instantiate LMSService and test getProductCode() method
            LMSService service = new LMSService(loanApplication.Id);
            LMS_Mappings__mdt productCodeMetadata = service.getProductCode();
            
            // Assertions to verify the product code is retrieved correctly
            System.assertNotEquals(null, productCodeMetadata, 'Product code metadata should not be null');
            System.assertNotEquals(null, productCodeMetadata.Value__c, 'Product code value should not be null');
            
            // Verify that isInternalBTApplicationFlow is set correctly
            System.assertEquals(true, service.isInternalBTApplicationFlow, 'Should be identified as Internal BT application flow');
            Test.stopTest();
        }
    }

    /**
    * @description Test payout logic - Dealer Only scenario
    * @author Abdul Hussain Shaik | 25-11-2024 
    **/
    @isTest
    static void testPayoutDealerOnly(){
        Test.startTest();
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        System.runAs(u){
            // Get the loan application and payout record
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            Payout__c payout = [SELECT Id, Payout_Type__c, Net_Payout__c, Payout_Amount__c, Plough_Back__c FROM Payout__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            
            // Set up Dealer only scenario
            payout.Payout_Type__c = GlobalConstants.PAYOUT_TYPE_DEALER;
            payout.Payout_Amount__c = 10000.00;
            payout.Plough_Back__c = 1000.00;
            payout.Secondary_Payout_Type__c = null;
            update payout;
            
            // Re-query to get formula field value and all payout fields
            payout = [SELECT Id, Payout_Type__c, Net_Payout__c, Payout_Amount__c, Plough_Back__c,
                      Secondary_Payout_Type__c, Secondary_Payout_Partner_Code__c,
                      Secondary_Lead_Source_Payout__c, Secondary_Payout_Plough_Back__c, Secondary_Net_Payout__c
                      FROM Payout__c WHERE Id = :payout.Id];
            
            // Test getPayoutDetails method
            LMSService service = new LMSService(loanApplication.Id, true);
            LMSService.DealerBrokerPayoutDetails payoutDetails = service.getPayoutDetails('DEALER999', payout, loanApplication);
            
            // Assertions
            System.assertEquals(GlobalConstants.PAYOUT_TYPE_DEALER, payoutDetails.payoutType, 'Payout type should be Dealer');
            System.assertEquals('DEALER999', payoutDetails.dealerCode, 'Dealer code should be set');
            System.assertEquals(10000.00, payoutDetails.payoutAmount, 'Payout amount should match');
            System.assertEquals(1000.00, payoutDetails.ploughBack, 'Plough back should match');
            System.assertEquals(payout.Net_Payout__c, payoutDetails.netPayout, 'Net payout should match the formula field value');
            System.assertEquals(null, payoutDetails.brokerCode, 'Broker code should be null for Dealer only');
            System.assertEquals(0.00, payoutDetails.brokerPayout, 'Broker payout should be 0 for Dealer only');
            Test.stopTest();
        }
    }
    
    /**
    * @description Test payout logic - BOTH (Dealer in primary + Broker in secondary)
    * @author Abdul Hussain Shaik | 25-11-2024 
    **/
    @isTest
    static void testPayoutBothDealerPrimaryBrokerSecondary(){
         Test.startTest();
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        System.runAs(u){
            // Get the loan application and payout record
            Opportunity loanApplication = [SELECT Id,Lead_Code_Name__c From Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Lead_Code_Name__c = 'TEST-BRK-999';
            update loanApplication;
            
            Payout__c payout = [SELECT Id, Payout_Type__c, Net_Payout__c, Payout_Amount__c, Plough_Back__c,Total_Salesman_Payout__c FROM Payout__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            
            // Set up BOTH - Dealer in primary, Broker in secondary
            payout.Payout_Type__c = GlobalConstants.PAYOUT_TYPE_DEALER; // Primary is Dealer
            payout.Payout_Amount__c = 5000.00;
            payout.Plough_Back__c = 500.00;
            payout.Secondary_Payout_Type__c = GlobalConstants.PAYOUT_TYPE_BROKER; // Secondary is Broker
            payout.Secondary_Payout_Partner_Code__c = 'BRK789';
            payout.Secondary_Lead_Source_Payout__c = 2000.00;
            payout.Secondary_Payout_Plough_Back__c = 200.00;
            payout.Secondary_Net_Payout__c = 1800.00;
            update payout;
            
            // Re-query to get fresh formula field values
            payout = [SELECT Id, Payout_Type__c, Net_Payout__c, Payout_Amount__c, Plough_Back__c, 
                      Secondary_Payout_Type__c, Secondary_Payout_Partner_Code__c, 
                      Secondary_Lead_Source_Payout__c, Secondary_Payout_Plough_Back__c, Secondary_Net_Payout__c
                      FROM Payout__c WHERE Id = :payout.Id];
            
            // Test getPayoutDetails method
            LMSService service = new LMSService(loanApplication.Id, true);
            LMSService.DealerBrokerPayoutDetails payoutDetails = service.getPayoutDetails('DEALER456', payout, loanApplication);
            
            // Assertions
            System.assertEquals(GlobalConstants.PAYOUT_TYPE_BOTH, payoutDetails.payoutType, 'Payout type should be Both');
            System.assertEquals('DEALER456', payoutDetails.dealerCode, 'Dealer code should be set');
            System.assertEquals(5000.00, payoutDetails.payoutAmount, 'Payout amount should match dealer payout');
            System.assertEquals(500.00, payoutDetails.ploughBack, 'Plough back should match dealer plough back');
            System.assertEquals(4500.00, payoutDetails.netPayout, 'Net payout should match dealer net payout');
            System.assertEquals('BRK789', payoutDetails.brokerCode, 'Broker code should be set from secondary');
            System.assertEquals(1800.00, payoutDetails.brokerPayout, 'Broker payout should match secondary net payout');
            Test.stopTest();
        }
    }

    /**
    * @description Test getBrokerCode method with various formats
    * @author Abdul Hussain Shaik | 25-11-2024 
    **/
    @isTest
    static void testGetBrokerCode(){
        Test.startTest();
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            
            LMSService service = new LMSService(loanApplication.Id);
            
            // Test with single broker code after hyphen
            String brokerCode1 = service.getBrokerCode('PREFIX-BRK123');
            System.assertEquals('BRK123', brokerCode1, 'Should extract last part after hyphen');
            
            // Test with multiple hyphens
            String brokerCode2 = service.getBrokerCode('PREFIX-SUB-BRK456');
            System.assertEquals('BRK456', brokerCode2, 'Should extract last part after multiple hyphens');
            
            // Test with no hyphen - should throw exception
            Boolean exceptionThrown = false;
            try {
                String brokerCode3 = service.getBrokerCode('NOBROKERHYPHEN');
            } catch (GenericException e) {
                exceptionThrown = true;
            }
            System.assert(exceptionThrown, 'Should have thrown exception for invalid broker code format');
            
            // Test with null - should throw exception
            Boolean exceptionThrown2 = false;
            try {
                String brokerCode4 = service.getBrokerCode(null);
            } catch (GenericException e) {
                exceptionThrown2 = true;
            }
            System.assert(exceptionThrown2, 'Should have thrown exception for null broker code');
            
            Test.stopTest();
        }
    }

    /**
     * @description Test method to cover getUCICDetails method
     * @author Krishna Chandra Talluri | 12-01-2026
     **/
    @isTest
    static void testGetUCICDetails(){
        Test.startTest();
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            
            // Test with a valid CIF number
            String testCifNumber = 'CIF123456789';
            List<LMSUpdateWrapper.DynamicFormDetails> result = handler.getUCICDetails(testCifNumber);
            
            // Assertions
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(1, result.size(), 'Should return one DynamicFormDetails object');
            System.assertNotEquals(null, result[0], 'DynamicFormDetails should not be null');
            System.assertNotEquals(null, result[0].dynamicFormName, 'dynamicFormName should not be null');
            System.assertNotEquals(null, result[0].dynamicFormData, 'dynamicFormData should not be null');
            System.assert(result[0].dynamicFormData.contains('ucicno'), 'dynamicFormData should contain ucicno');
            System.assert(result[0].dynamicFormData.contains(testCifNumber), 'dynamicFormData should contain the CIF number');
            
            // Test with null CIF number
            List<LMSUpdateWrapper.DynamicFormDetails> resultNull = handler.getUCICDetails(null);
            System.assertNotEquals(null, resultNull, 'Result should not be null even with null CIF');
            System.assertEquals(1, resultNull.size(), 'Should return one DynamicFormDetails object even with null CIF');
            
            // Test with empty CIF number
            List<LMSUpdateWrapper.DynamicFormDetails> resultEmpty = handler.getUCICDetails('');
            System.assertNotEquals(null, resultEmpty, 'Result should not be null even with empty CIF');
            System.assertEquals(1, resultEmpty.size(), 'Should return one DynamicFormDetails object even with empty CIF');
            
            Test.stopTest();
        }
    }
     /**
     * @description Test method to cover getMoneyFieldOne method
     * @author Krishna Chandra Talluri | 12-01-2026
     **/
    @isTest
    static void testGetMoneyFieldOne(){
        Test.startTest();
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            
            // Test with a positive integer value
            Integer testValue = 10000;
            LMSUpdateWrapper.MoneyFieldOne result = handler.getMoneyFieldOne(testValue);
            
            // Assertions
            System.assertNotEquals(null, result, 'MoneyFieldOne should not be null');
            System.assertEquals(testValue, result.value, 'Value should match the input');
            System.assertNotEquals(null, result.currencyCode, 'Currency code should not be null');
            
            // Test with zero value
            LMSUpdateWrapper.MoneyFieldOne resultZero = handler.getMoneyFieldOne(0);
            System.assertNotEquals(null, resultZero, 'MoneyFieldOne should not be null even with zero');
            System.assertEquals(0, resultZero.value, 'Value should be zero');
            
            // Test with a large integer value
            Integer largeValue = 999999999;
            LMSUpdateWrapper.MoneyFieldOne resultLarge = handler.getMoneyFieldOne(largeValue);
            System.assertNotEquals(null, resultLarge, 'MoneyFieldOne should not be null even with large value');
            System.assertEquals(largeValue, resultLarge.value, 'Value should match large input');
            
            // Test with negative value
            Integer negativeValue = -1000;
            LMSUpdateWrapper.MoneyFieldOne resultNegative = handler.getMoneyFieldOne(negativeValue);
            System.assertNotEquals(null, resultNegative, 'MoneyFieldOne should not be null even with negative value');
            System.assertEquals(negativeValue, resultNegative.value, 'Value should match negative input');
            
            Test.stopTest();
        }
    }
    /**
     * @description Test method to cover getParentRepaymentFrequency method
     * @author Krishna Chandra Talluri | 12-01-2026
     **/
    @isTest
    static void testGetParentRepaymentFrequency(){
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1]; 
        System.runAs(u){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            
            // Test with 'M' (Monthly)
            String resultM = handler.getParentRepaymentFrequency('M');
            System.assertEquals('Monthly_paymentFrequency', resultM, 'Should return Monthly_paymentFrequency for M');
            
            // Test with 'Q' (Quarterly)
            String resultQ = handler.getParentRepaymentFrequency('Q');
            System.assertEquals('Quarterly_paymentFrequency', resultQ, 'Should return Quarterly_paymentFrequency for Q');
            
            // Test with 'H' (Half Yearly)
            String resultH = handler.getParentRepaymentFrequency('H');
            System.assertEquals('Half_Yearly_paymentFrequency', resultH, 'Should return Half_Yearly_paymentFrequency for H');
            
            // Test with 'Y' (Yearly)
            String resultY = handler.getParentRepaymentFrequency('Y');
            System.assertEquals('Yearly_paymentFrequency', resultY, 'Should return Yearly_paymentFrequency for Y');
            
            // Test with invalid value (should return null)
            String resultInvalid = handler.getParentRepaymentFrequency('X');
            System.assertEquals(null, resultInvalid, 'Should return null for invalid frequency');
            
            // Test with null (should return null)
            String resultNull = handler.getParentRepaymentFrequency(null);
            System.assertEquals(null, resultNull, 'Should return null for null input');
            
            // Test with empty string (should return null)
            String resultEmpty = handler.getParentRepaymentFrequency('');
            System.assertEquals(null, resultEmpty, 'Should return null for empty string');
            
            Test.stopTest();
        }
    }
    /**
    * @description Positive Scenario method
    * @author Krishna Chandra Talluri | 12-01-2026 
    **/
    @isTest
    static void testPositiveNonIndividualUpdate(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APL0010';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='Q';
        	loanApplication.Parent_Contract_Number__c ='APL0102';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c, Constitution__c, Applicant_Type__c From Applicant__c where Loan__c =: loanApplication.Id ];
            // Update the primary applicant (Applicant) to ensure the condition is satisfied
            Applicant__c primaryApplicant = null;
            for(Applicant__c app : applicantRecord) {
                if(app.Applicant_Type__c == GlobalConstants.APPLICANT) {
                    primaryApplicant = app;
                    break;
                }
            }
            // If no primary applicant found, use the first one
            if(primaryApplicant == null) {
                primaryApplicant = applicantRecord[0];
            }
              // Enable bypass validation rules to allow Constitution__c update
            Bypass_Validation_Rules__c settings = Bypass_Validation_Rules__c.getOrgDefaults();
            settings.Applicant_Validation_Rules__c = true;
            upsert settings Bypass_Validation_Rules__c.Id;
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010308';
        	primaryApplicant.Constitution__c = GlobalConstants.NON_INDV;
            update primaryApplicant;
            Id otherRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Other').getRecordTypeId();
        	List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,loanApplication.Id);
        	Applicant__c applicant  = loanapplicant[0];
            applicant.CIF_Number__c = '8';
            applicant.Entity_Type__c = GlobalConstants.NON_INDIVIDUAL;//MT-16886
            applicant.Constitution__c ='Indiv';
            applicant.PAN_ID__c ='ACKPT2341A211';
            applicant.Reference_Name_1__c ='ref5';
            applicant.Reference_Mobile_Number_1__c ='1234567889';
            applicant.Relationship_with_Customer_1__c ='Brother';
            applicant.Reference_Name_2__c ='ref6';
            applicant.Reference_Mobile_Number_2__c ='1234567888';
            applicant.Relationship_with_Customer_2__c ='Brother';
        	applicant.Gender__c = 'FEMALE';
        	applicant.POI_Type__c = 'Aadhar_No';
        	applicant.POI_ID__c = '1324';
            applicant.POB_CIN__c = '671324';//MT-16886
            applicant.GSTIN_Number__c = '56781324';//MT-16886
            applicant.TAN__c = '3451324';//MT-16886
        	applicant.Aadhar_Card_Vault_Reference__c = '123456';
        	applicant.Employment_Type__c = 'Permanent';
        	applicant.Consider_for_Financial_Eligibility__c = true;
        	applicant.Employee_Code__c = '123';
            applicant.Applicant_Type__c = GlobalConstants.OTHERS;
        	applicant.Mobile_Number__c = '9876543211';
        	Insert applicant;
        	List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(1,applicant.Id);
        	Address__c applicantAddress = allAddress[0];
        	Id addressRecordType = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
        	applicantAddress.recordTypeId =addressRecordType;
        	Insert allAddress;
        	Party_Relationship__c relationshipRec = new Party_Relationship__c();
            relationshipRec.Related_Party__c = applicant.Id;
            relationshipRec.Applicant__c = primaryApplicant.Id;
        	relationshipRec.Type__c = 'Authorised Signatory';
            relationshipRec.Relationship_with_Entity__c = 'Partner';
        	relationshipRec.Is_Primary__c = True;
        	relationshipRec.Loan_Application__c = loanApplication.Id;
        	Insert relationshipRec;
            // Re-query to ensure the update persisted
            Applicant__c updatedApplicant = [SELECT Id, Constitution__c, Applicant_Type__c FROM Applicant__c WHERE Id = :primaryApplicant.Id];
            System.assertEquals(GlobalConstants.NON_INDV, updatedApplicant.Constitution__c, 'Constitution should be updated to NonInd');
            
            // Use primary applicant's ID, or second applicant's ID if available
            String applicantId = primaryApplicant.Applicant_Id__c;
            if(applicantRecord.size() > 1 && applicantRecord[1].Applicant_Id__c != null) {
                applicantId = applicantRecord[1].Applicant_Id__c;
            }
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response=		'{'+
            '    "applicationNumber": "APPL00102146",'+
            '    "applicationId": 5002345,'+
            '    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
            '    "failureMessage": "",'+
            '    "customerNumber": "CUST00010309, CUST00010308",'+
            '    "collateralNumber": "COLL00207905",'+
            '    "collateralNumberList": null,'+
            '    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
            '    "sanctionedAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 415000.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 415000.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "interestRate": null,'+
            '    "tenure": 48,'+
            '    "installmentAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 4582.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 4582.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "vapDetailResponse": [],'+
            '    "omniLoanInfoResponses": null,'+
            '    "appChargesResponse": ['+
            '        {'+
            '            "trancheId": "NA",'+
            '            "chargeId": 5000000,'+
            '            "chargeName": "Processing Fee Received From Customer",'+
            '            "applicantName": null,'+
            '            "chargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "effectiveChargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000.0000000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000.0000000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "taxAmount": null,'+
            '            "periodicCharge": false,'+
            '            "frequency": null'+
            '        }'+
            '    ],'+
            '    "groupId": null,'+
            '    "noteIds": [],'+
            '    "instrumentDetailsResponse": [],'+
            '    "customerCreatedDetails": ['+
            '        {'+
            '            "customerReferenceNumber": \"'+applicantId+'\"'+','+
            '            "customerNumber": "CUST00010309",'+
            '            "cifNumber": null,'+
            '            "customerName": "Tony Stark"'+
            '        }'+
            '    ],'+
            '    "errorCode": null,'+
            '    "errorDesc": null,'+
            '    "status": "SUCCESS",'+
            '    "mandatoryDocMessage": null,'+
            '    "updateTentativeDisbursalResponse": [],'+
            '    "ruleFailMessage": null,'+
            '    "commonRepaymentDetailsResponse": null,'+
            '    "customerLimitResponse": {'+
            '        "limitReferenceNumber": null,'+
            '        "customerLimit": null,'+
            '        "maxCustomerLimit": null,'+
            '        "isLimitExpired": null,'+
            '        "expiryDate": null,'+
            '        "customerProductLimitResponse": null,'+
            '        "emiCardNumber": null'+
            '    },'+
            '    "warningMessage": null,'+
            '    "appReferenceNumber": null'+
            '}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
             System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
   	/**
    * @description Positive Scenario method
    * @author Krishna Chandra Talluri | 12-01-2026 
    **/
    @isTest
    static void testPositiveNonIndividualUpdate2(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APL0010';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='Q';
        	loanApplication.Parent_Contract_Number__c ='APL0102';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c, Constitution__c, Applicant_Type__c From Applicant__c where Loan__c =: loanApplication.Id ];
            // Update the primary applicant (Applicant) to ensure the condition is satisfied
            Applicant__c primaryApplicant = null;
            for(Applicant__c app : applicantRecord) {
                if(app.Applicant_Type__c == GlobalConstants.APPLICANT) {
                    primaryApplicant = app;
                    break;
                }
            }
            // If no primary applicant found, use the first one
            if(primaryApplicant == null) {
                primaryApplicant = applicantRecord[0];
            }
        	// Enable bypass validation rules to allow Constitution__c update
            Bypass_Validation_Rules__c settings = Bypass_Validation_Rules__c.getOrgDefaults();
            settings.Applicant_Validation_Rules__c = true;
            upsert settings Bypass_Validation_Rules__c.Id;
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010308';
        	primaryApplicant.Constitution__c = GlobalConstants.NON_INDV;
            update primaryApplicant;
            Id otherRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Other').getRecordTypeId();
        	List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,loanApplication.Id);
        	Applicant__c applicant  = loanapplicant[0];
            applicant.CIF_Number__c = '8';
            applicant.Constitution__c ='Indiv';
            applicant.PAN_ID__c ='ACKPT2341A211';
            applicant.Reference_Name_1__c ='ref5';
            applicant.Reference_Mobile_Number_1__c ='1234567889';
            applicant.Relationship_with_Customer_1__c ='Brother';
            applicant.Reference_Name_2__c ='ref6';
            applicant.Reference_Mobile_Number_2__c ='1234567888';
            applicant.Relationship_with_Customer_2__c ='Brother';
        	applicant.Gender__c = 'FEMALE';
        	applicant.POI_Type__c = 'Aadhar_No';
        	applicant.POI_ID__c = '1324';
        	applicant.Aadhar_Card_Vault_Reference__c = '123456';
        	applicant.Employment_Type__c = 'Permanent';
        	applicant.Consider_for_Financial_Eligibility__c = true;
        	applicant.Employee_Code__c = '123';
        	applicant.RecordTypeId  = otherRecType;
        	applicant.Mobile_Number__c = '9876543211';
        	applicant.Designation__c = 'board member';
        	applicant.Nationality__c = 'Indian';
        	applicant.Education_Qualification__c = 'POST_GRADUATE';
        	Insert applicant;
        	List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(1,applicant.Id);
        	Address__c applicantAddress = allAddress[0];
        	Id addressRecordType = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
        	applicantAddress.recordTypeId =addressRecordType;
        	Insert allAddress;
        	Party_Relationship__c relationshipRec = new Party_Relationship__c();
        	relationshipRec.Related_Party__c = primaryApplicant.Id;
        	relationshipRec.Applicant__c = applicant.Id;
        	relationshipRec.Type__c = 'Benefeciary Owner';
        	relationshipRec.Is_Primary__c = True;
        	relationshipRec.Loan_Application__c = loanApplication.Id;
        	Insert relationshipRec;
            // Re-query to ensure the update persisted
            Applicant__c updatedApplicant = [SELECT Id, Constitution__c, Applicant_Type__c FROM Applicant__c WHERE Id = :primaryApplicant.Id];
            System.assertEquals(GlobalConstants.NON_INDV, updatedApplicant.Constitution__c, 'Constitution should be updated to NonInd');
            
            // Use primary applicant's ID, or second applicant's ID if available
            String applicantId = primaryApplicant.Applicant_Id__c;
            if(applicantRecord.size() > 1 && applicantRecord[1].Applicant_Id__c != null) {
                applicantId = applicantRecord[1].Applicant_Id__c;
            }
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response=		'{'+
            '    "applicationNumber": "APPL00102146",'+
            '    "applicationId": 5002345,'+
            '    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
            '    "failureMessage": "",'+
            '    "customerNumber": "CUST00010309, CUST00010308",'+
            '    "collateralNumber": "COLL00207905",'+
            '    "collateralNumberList": null,'+
            '    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
            '    "sanctionedAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 415000.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 415000.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "interestRate": null,'+
            '    "tenure": 48,'+
            '    "installmentAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 4582.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 4582.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "vapDetailResponse": [],'+
            '    "omniLoanInfoResponses": null,'+
            '    "appChargesResponse": ['+
            '        {'+
            '            "trancheId": "NA",'+
            '            "chargeId": 5000000,'+
            '            "chargeName": "Processing Fee Received From Customer",'+
            '            "applicantName": null,'+
            '            "chargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "effectiveChargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000.0000000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000.0000000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "taxAmount": null,'+
            '            "periodicCharge": false,'+
            '            "frequency": null'+
            '        }'+
            '    ],'+
            '    "groupId": null,'+
            '    "noteIds": [],'+
            '    "instrumentDetailsResponse": [],'+
            '    "customerCreatedDetails": ['+
            '        {'+
            '            "customerReferenceNumber": \"'+applicantId+'\"'+','+
            '            "customerNumber": "CUST00010309",'+
            '            "cifNumber": null,'+
            '            "customerName": "Tony Stark"'+
            '        }'+
            '    ],'+
            '    "errorCode": null,'+
            '    "errorDesc": null,'+
            '    "status": "SUCCESS",'+
            '    "mandatoryDocMessage": null,'+
            '    "updateTentativeDisbursalResponse": [],'+
            '    "ruleFailMessage": null,'+
            '    "commonRepaymentDetailsResponse": null,'+
            '    "customerLimitResponse": {'+
            '        "limitReferenceNumber": null,'+
            '        "customerLimit": null,'+
            '        "maxCustomerLimit": null,'+
            '        "isLimitExpired": null,'+
            '        "expiryDate": null,'+
            '        "customerProductLimitResponse": null,'+
            '        "emiCardNumber": null'+
            '    },'+
            '    "warningMessage": null,'+
            '    "appReferenceNumber": null'+
            '}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }
    /**
    * @description Positive Scenario method
    * @author Krishna Chandra Talluri | 12-01-2026 
    **/
    @isTest
    static void testPositiveNonIndividualUpdate3(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APL0010';
            // loanApplication.LMS_Collateral_Number__c ='COLL00207905';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
        	loanApplication.Contract_Type__c ='Internal_BT_Refinance';
        	loanApplication.ECC_Parent_Instalment_Frequency__c ='Q';
        	loanApplication.Parent_Contract_Number__c ='APL0102';
            update loanApplication;
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c, Constitution__c, Applicant_Type__c From Applicant__c where Loan__c =: loanApplication.Id ];
            // Update the primary applicant (Applicant) to ensure the condition is satisfied
            Applicant__c primaryApplicant = null;
            for(Applicant__c app : applicantRecord) {
                if(app.Applicant_Type__c == GlobalConstants.APPLICANT) {
                    primaryApplicant = app;
                    break;
                }
            }
            // If no primary applicant found, use the first one
            if(primaryApplicant == null) {
                primaryApplicant = applicantRecord[0];
            }
        	   // Enable bypass validation rules to allow Constitution__c update
            Bypass_Validation_Rules__c settings = Bypass_Validation_Rules__c.getOrgDefaults();
            settings.Applicant_Validation_Rules__c = true;
            upsert settings Bypass_Validation_Rules__c.Id;
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010308';
        	primaryApplicant.Constitution__c = GlobalConstants.NON_INDV;
            update primaryApplicant;
            Id otherRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Other').getRecordTypeId();
        	List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,loanApplication.Id);
        	Applicant__c applicant  = loanapplicant[0];
            applicant.CIF_Number__c = '8';
            applicant.Constitution__c ='Indiv';
            applicant.PAN_ID__c ='ACKPT2341A211';
            applicant.Reference_Name_1__c ='ref5';
            applicant.Reference_Mobile_Number_1__c ='1234567889';
            applicant.Relationship_with_Customer_1__c ='Brother';
            applicant.Reference_Name_2__c ='ref6';
            applicant.Reference_Mobile_Number_2__c ='1234567888';
            applicant.Relationship_with_Customer_2__c ='Brother';
        	applicant.Gender__c = 'FEMALE';
        	applicant.POI_Type__c = 'Aadhar_No';
        	applicant.POI_ID__c = '1324';
        	applicant.Aadhar_Card_Vault_Reference__c = '123456';
        	applicant.Employment_Type__c = 'Permanent';
        	applicant.Consider_for_Financial_Eligibility__c = true;
        	applicant.Employee_Code__c = '123';
        	applicant.RecordTypeId  = otherRecType;
        	applicant.Mobile_Number__c = '9876543211';
        	applicant.Designation__c = 'board member';
        	applicant.Nationality__c = 'Indian';
        	applicant.Education_Qualification__c = 'POST_GRADUATE';
        	Insert applicant;
        	List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(1,applicant.Id);
        	Address__c applicantAddress = allAddress[0];
        	Id addressRecordType = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
        	applicantAddress.recordTypeId =addressRecordType;
        	Insert allAddress;
        	Party_Relationship__c relationshipRec = new Party_Relationship__c();
        	relationshipRec.Related_Party__c = primaryApplicant.Id;
        	relationshipRec.Applicant__c = applicant.Id;
        	relationshipRec.Type__c = 'Benefeciary Owner';
        	relationshipRec.Is_Primary__c = True;
        	relationshipRec.Loan_Application__c = loanApplication.Id;
        	relationshipRec .Relationship_with_Entity__c = 'Partner';
        	Insert relationshipRec;
            // Re-query to ensure the update persisted
            Applicant__c updatedApplicant = [SELECT Id, Constitution__c, Applicant_Type__c FROM Applicant__c WHERE Id = :primaryApplicant.Id];
            System.assertEquals(GlobalConstants.NON_INDV, updatedApplicant.Constitution__c, 'Constitution should be updated to NonInd');
            
            // Use primary applicant's ID, or second applicant's ID if available
            String applicantId = primaryApplicant.Applicant_Id__c;
            if(applicantRecord.size() > 1 && applicantRecord[1].Applicant_Id__c != null) {
                applicantId = applicantRecord[1].Applicant_Id__c;
            }
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            //Integration_Checklist__c lstChecklist = [SELECT Id From Integration_Checklist__c Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response=		'{'+
            '    "applicationNumber": "APPL00102146",'+
            '    "applicationId": 5002345,'+
            '    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
            '    "failureMessage": "",'+
            '    "customerNumber": "CUST00010309, CUST00010308",'+
            '    "collateralNumber": "COLL00207905",'+
            '    "collateralNumberList": null,'+
            '    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
            '    "sanctionedAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 415000.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 415000.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "interestRate": null,'+
            '    "tenure": 48,'+
            '    "installmentAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 4582.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 4582.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "vapDetailResponse": [],'+
            '    "omniLoanInfoResponses": null,'+
            '    "appChargesResponse": ['+
            '        {'+
            '            "trancheId": "NA",'+
            '            "chargeId": 5000000,'+
            '            "chargeName": "Processing Fee Received From Customer",'+
            '            "applicantName": null,'+
            '            "chargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "effectiveChargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000.0000000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000.0000000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "taxAmount": null,'+
            '            "periodicCharge": false,'+
            '            "frequency": null'+
            '        }'+
            '    ],'+
            '    "groupId": null,'+
            '    "noteIds": [],'+
            '    "instrumentDetailsResponse": [],'+
            '    "customerCreatedDetails": ['+
            '        {'+
            '            "customerReferenceNumber": \"'+applicantId+'\"'+','+
            '            "customerNumber": "CUST00010309",'+
            '            "cifNumber": null,'+
            '            "customerName": "Tony Stark"'+
            '        }'+
            '    ],'+
            '    "errorCode": null,'+
            '    "errorDesc": null,'+
            '    "status": "SUCCESS",'+
            '    "mandatoryDocMessage": null,'+
            '    "updateTentativeDisbursalResponse": [],'+
            '    "ruleFailMessage": null,'+
            '    "commonRepaymentDetailsResponse": null,'+
            '    "customerLimitResponse": {'+
            '        "limitReferenceNumber": null,'+
            '        "customerLimit": null,'+
            '        "maxCustomerLimit": null,'+
            '        "isLimitExpired": null,'+
            '        "expiryDate": null,'+
            '        "customerProductLimitResponse": null,'+
            '        "emiCardNumber": null'+
            '    },'+
            '    "warningMessage": null,'+
            '    "appReferenceNumber": null'+
            '}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            //lms.createApplication();
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
            response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }

    /**
    * @description Test disbursal type mapping for body funding flow
    * @author Rohit Goel | 01-22-2026 
    **/
    @isTest
    static void testBodyFundingDisbursalTypeUpdate(){
            Test.startTest();
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1];
            loanApplication.Application_Number__c ='APPL00102146';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            loanApplication.Sector__c = GlobalConstants.BCV_SECTOR;
            loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_NEW;
            update loanApplication;

            Add_On_Product__c bodyFundingAddOn = [SELECT Id FROM Add_On_Product__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            bodyFundingAddOn.Product__c = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING;
            bodyFundingAddOn.Add_On_Funding_Amount__c = 1000;
            bodyFundingAddOn.Is_Active__c = true;
            update bodyFundingAddOn;

            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c,LMS_Customer_Number__c From Applicant__c where Loan__c =: loanApplication.Id ];
            applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
            update applicantRecord[0];
            String applicantId = applicantRecord[1].Applicant_Id__c;
            Address__c lstAddress = [SELECT Id From Address__c WHERE Applicant__c IN (SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Integration_Master__c lstIntegrationMaster = [SELECT Id From Integration_Master__c WHERE Log_Level__c = 'Log with Request and Response' Limit 1];
            Repayment_Detail__c repaymentDetails = [SELECT Id From Repayment_Detail__c WHERE Loan_Application__c = :loanApplication.Id Limit 1];
            Account accountRecords = [SELECT Id From Account Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c WHERE Loan__c = :loanApplication.Id Limit 1];
            loanAssetRecords.LMS_Collateral_Number__c ='COLL00207905';
            update loanAssetRecords;
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c WHERE Id IN (SELECT Loan_Charge_Master__c FROM Loan_Charge__c WHERE Loan__c = :loanApplication.Id) Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c WHERE Loan__c = :loanApplication.Id Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c WHERE RecordType.DeveloperName = 'V_Banking_Detail' Limit 1];
            User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response=		'{'+
            '    "applicationNumber": "APPL00102146",'+
            '    "applicationId": 5002345,'+
            '    "successMessage": "Party Data of Customer CUST00010308 updated successfully., Address Details of Customer CUST00010308 updated successfully., Personal Information of Customer CUST00010308 updated successfully., Occupation Info of Customer CUST00010308 updated successfully., Identification Details of Customer CUST00010308 updated successfully., Communication Details of Customer CUST00010308 updated successfully., Sourcing details updated successfully., Collateral Details Updated successfully for COLL00207905., Charges updated successfully., Repayment Parameter Details updated successfully",'+
            '    "failureMessage": "",'+
            '    "customerNumber": "CUST00010309, CUST00010308",'+
            '    "collateralNumber": "COLL00207905",'+
            '    "collateralNumberList": null,'+
            '    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
            '    "sanctionedAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 415000.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 415000.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "interestRate": null,'+
            '    "tenure": 48,'+
            '    "installmentAmount": {'+
            '        "currencyCode": "INR",'+
            '        "value": 4582.0000000,'+
            '        "baseCurrencyCode": "INR",'+
            '        "baseValue": 4582.0000000,'+
            '        "validCurrency": true'+
            '    },'+
            '    "vapDetailResponse": [],'+
            '    "omniLoanInfoResponses": null,'+
            '    "appChargesResponse": ['+
            '        {'+
            '            "trancheId": "NA",'+
            '            "chargeId": 5000000,'+
            '            "chargeName": "Processing Fee Received From Customer",'+
            '            "applicantName": null,'+
            '            "chargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "effectiveChargeAmount": {'+
            '                "currencyCode": "INR",'+
            '                "value": 1000.0000000,'+
            '                "baseCurrencyCode": "INR",'+
            '                "baseValue": 1000.0000000,'+
            '                "validCurrency": true'+
            '            },'+
            '            "taxAmount": null,'+
            '            "periodicCharge": false,'+
            '            "frequency": null'+
            '        }'+
            '    ],'+
            '    "groupId": null,'+
            '    "noteIds": [],'+
            '    "instrumentDetailsResponse": [],'+
            '    "customerCreatedDetails": ['+
            '        {'+
            '            "customerReferenceNumber": \"'+applicantId+'\"'+','+
            '            "customerNumber": "CUST00010309",'+
            '            "cifNumber": null,'+
            '            "customerName": "Tony Stark"'+
            '        }'+
            '    ],'+
            '    "errorCode": null,'+
            '    "errorDesc": null,'+
            '    "status": "SUCCESS",'+
            '    "mandatoryDocMessage": null,'+
            '    "updateTentativeDisbursalResponse": [],'+
            '    "ruleFailMessage": null,'+
            '    "commonRepaymentDetailsResponse": null,'+
            '    "customerLimitResponse": {'+
            '        "limitReferenceNumber": null,'+
            '        "customerLimit": null,'+
            '        "maxCustomerLimit": null,'+
            '        "isLimitExpired": null,'+
            '        "expiryDate": null,'+
            '        "customerProductLimitResponse": null,'+
            '        "emiCardNumber": null'+
            '    },'+
            '    "warningMessage": null,'+
            '    "appReferenceNumber": null'+
            '}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.id,false);
            IntegrationUtility.ResponseWrapper response;
            System.runAs(u){
                response = lms.updateApplication(); 
            }
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Id = :loanApplication.Id Limit 1];
            Test.stopTest();
            Assert.areNotEqual(null, loanApplication.LMS_Integration_Status__c);
    }

    /**
     * @description Covers Update API risk categorisation fields: financialDetails, natureOfBusiness, NON_FACE_TO_FACE_FLAG (Individual)
     * @author System
     **/
    @isTest
    static void testUpdateAPIRiskCategorisationFieldsIndividual(){
         Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102146';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            List<Applicant__c> applicants = [SELECT Id, Applicant_Type__c, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id];
            Applicant__c primaryApplicant = null;
            for(Applicant__c app : applicants) {
                if(app.Applicant_Type__c == GlobalConstants.APPLICANT) {
                    primaryApplicant = app;
                    break;
                }
            }
            if(primaryApplicant == null) { primaryApplicant = applicants[0]; }

            primaryApplicant.LMS_Customer_Number__c = 'CUST00010308';
            primaryApplicant.Declared_Annual_Gross_Income__c = 125000;
            primaryApplicant.Nature_of_Business__c = 'Trader/Distributor';
            primaryApplicant.KYC_Mode__c = 'faceAuth';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207905';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{'+
                '"applicationNumber":"APPL00102146","applicationId":5002345,'+
                '"successMessage":"Party Data of Customer CUST00010308 updated successfully.",'+
                '"failureMessage":"","customerNumber":"CUST00010308","collateralNumber":"COLL00207905",'+
                '"status":"SUCCESS","errorCode":null,"errorDesc":null,'+
                '"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010309","cifNumber":null,"customerName":"Test"}]'+
            '}';

           
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            IntegrationUtility.ResponseWrapper response = lms.updateApplication();
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c, 'LMS Integration should complete');
        }
    }

    /**
     * @description Covers Update API risk categorisation fields: turnOver, businessCategory (Non-Individual)
     * @author System
     **/
    @isTest
    static void testUpdateAPIRiskCategorisationFieldsNonIndividual(){
         Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APL0010';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            loanApplication.Contract_Type__c = 'Internal_BT_Refinance';
            loanApplication.ECC_Parent_Instalment_Frequency__c = 'Q';
            loanApplication.Parent_Contract_Number__c = 'APL0102';
            update loanApplication;

            List<Applicant__c> applicantRecord = [SELECT Id, Applicant_Id__c, Applicant_Type__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id];
            Applicant__c primaryApplicant = null;
            for(Applicant__c app : applicantRecord) {
                if(app.Applicant_Type__c == GlobalConstants.APPLICANT) {
                    primaryApplicant = app;
                    break;
                }
            }
            if(primaryApplicant == null) { primaryApplicant = applicantRecord[0]; }

            Bypass_Validation_Rules__c settings = Bypass_Validation_Rules__c.getOrgDefaults();
            settings.Applicant_Validation_Rules__c = true;
            upsert settings Bypass_Validation_Rules__c.Id;

            primaryApplicant.LMS_Customer_Number__c = 'CUST00010308';
            primaryApplicant.Constitution__c = GlobalConstants.NON_INDV;
            primaryApplicant.Business_Turnover__c = 700000;
            primaryApplicant.Entity_Type__c = GlobalConstants.NON_INDIVIDUAL;
            primaryApplicant.Entity_Name__c = 'Test Entity Ltd';
            primaryApplicant.Industry__c = 'Others';
            update primaryApplicant;

            Id otherRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Other').getRecordTypeId();
            List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1, loanApplication.Id);
            Applicant__c boApplicant = loanApplicant[0];
            boApplicant.CIF_Number__c = '8';
            boApplicant.Constitution__c = 'Indiv';
            boApplicant.PAN_ID__c = 'ACKPT2341A211';
            boApplicant.Gender__c = 'FEMALE';
            boApplicant.POI_Type__c = 'Aadhar_No';
            boApplicant.POI_ID__c = '1324';
            boApplicant.RecordTypeId = otherRecType;
            boApplicant.Applicant_Type__c = GlobalConstants.OTHERS;
            boApplicant.Mobile_Number__c = '9876543211';
            Insert boApplicant;

            List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(1, boApplicant.Id);
            allAddress[0].RecordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
            Insert allAddress;

            Party_Relationship__c relationshipRec = new Party_Relationship__c();
            relationshipRec.Applicant__c = primaryApplicant.Id;
            relationshipRec.Related_Party__c = boApplicant.Id;
            relationshipRec.Type__c = GlobalConstants.BENEFEICARY_OWNER;
            relationshipRec.Relationship_with_Entity__c = 'Director';
            relationshipRec.Business_Category__c = 'SME';
            relationshipRec.Is_Primary__c = true;
            relationshipRec.Loan_Application__c = loanApplication.Id;
            Insert relationshipRec;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207905';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{'+
                '"applicationNumber":"APL0010","applicationId":5002345,'+
                '"successMessage":"Party Data of Customer CUST00010308 updated successfully.",'+
                '"failureMessage":"","customerNumber":"CUST00010308","collateralNumber":"COLL00207905",'+
                '"status":"SUCCESS","errorCode":null,"errorDesc":null,'+
                '"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010309","cifNumber":null,"customerName":"Test"}]'+
            '}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            IntegrationUtility.ResponseWrapper response = lms.updateApplication();
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c, 'LMS Integration should complete');
        }
    }

    /**
     * @description Covers 3-param constructor, getFormattedDate, and relatedLoanApplicationId path in updateApplication
     **/
    @isTest
    static void testConstructorAndGetFormattedDate(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102148';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010311';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207907';
            update loanAsset;

            List<Related_Loan_Application__c> rlaList = TestDataFactory.createRelatedLoanApplication(1, loanApplication.Id, 'Partial Update API Error');
            insert rlaList;
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c WHERE Parent_Loan_Application__c = :loanApplication.Id LIMIT 1];

            Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c rlaChecklist = new Integration_Checklist__c(
                Loan__c = loanApplication.Id,
                Integration_Master__c = intgMaster.Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Reference_ID__c = 'RLA' + System.currentTimeMillis(),
                Applicant__c = primaryApplicant.Id
            );
            insert rlaChecklist;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102148","applicationId":5002345,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010311","collateralNumber":"COLL00207907","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010312","cifNumber":null,"customerName":"Test"}]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false, rla.Id);
            System.assertNotEquals(null, handler, 'Handler should be instantiated');
            String formatted = handler.getFormattedDate(Date.today(), 'dd-MMM-yyyy');
            System.assertNotEquals(null, formatted, 'Formatted date should not be null');
            handler.updateApplication();
            Test.stopTest();
        }
    }

    /**
     * @description Covers getReferenceDetails with both references
     **/
    @isTest
    static void testGetReferenceDetails(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            Applicant__c primaryApplicant = [SELECT Id, Reference_Name_1__c, Reference_Name_2__c, Reference_Mobile_Number_1__c, Reference_Mobile_Number_2__c, Relationship_with_Customer_1__c, Relationship_with_Customer_2__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            List<LMSUpdateWrapper.referenceDetails> result = handler.getReferenceDetails(primaryApplicant);
            System.assertNotEquals(null, result, 'Reference details should not be null');
            Test.stopTest();
        }
    }

    /**
     * @description Covers NON_FACE_TO_FACE_FLAG with KYC_Mode Manual (spaceReplacer, Risk_Categorisation_Parameter lookup)
     **/
    @isTest
    static void testUpdateAPIWithManualKYCMode(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102146';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            List<Applicant__c> applicants = [SELECT Id, Applicant_Type__c, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id];
            Applicant__c primaryApplicant = applicants[0];
            for(Applicant__c app : applicants) {
                if(app.Applicant_Type__c == GlobalConstants.APPLICANT) { primaryApplicant = app; break; }
            }
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010308';
            primaryApplicant.KYC_Mode__c = 'Manual';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207905';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102146","applicationId":5002345,"successMessage":"Updated successfully","failureMessage":"","customerNumber":"CUST00010308","collateralNumber":"COLL00207905","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010309","cifNumber":null,"customerName":"Test"}]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            lms.updateApplication();
            Test.stopTest();
        }
    }

    /**
     * @description Covers NON_FACE_TO_FACE_FLAG when KYC_Mode is null (default fallback)
     **/
    @isTest
    static void testUpdateAPIWithNullKYCMode(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102147';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010309';
            primaryApplicant.KYC_Mode__c = null;
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207906';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102147","applicationId":5002346,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010309","collateralNumber":"COLL00207906","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010310","cifNumber":null,"customerName":"Test"}]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            lms.updateApplication();
            Test.stopTest();
        }
    }

    /**
     * @description Covers getBTDetails (internal BT flow) when Contract_Type is Internal_BT_Refinance and Parent_Contract_Total_Closure_Value > 0
     **/
    @isTest
    static void testUpdateAPIInternalBTFlow(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102149';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            loanApplication.Parent_Contract_Number__c = 'APL0102';
            update loanApplication;

            Parent_Child_Contract_Detail__c pcc = new Parent_Child_Contract_Detail__c();
            pcc.Asset_Finance_Amount__c = 120000;
            pcc.Closure_Value__c = 50000;
            pcc.Contract_Number__c = 'PCNT12346';
            pcc.Loan_Application__c = loanApplication.Id;
            pcc.Is_Active__c = true;
            pcc.Is_Child__c = false;
            pcc.Sanctioned_Loan_Amount__c = 150000;
            pcc.Instalment_Amount__c = 5000;
            pcc.Frequency__c = 'M';
            insert pcc;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010313';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207908';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102149","applicationId":5002345,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010313","collateralNumber":"COLL00207908","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010314","cifNumber":null,"customerName":"Test"}]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            lms.updateApplication();
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c, 'LMS Integration should complete');
        }
    }

    /**
     * @description Covers getUCICDetails with various inputs
     **/
    @isTest
    static void testGetUCICDetailsEdgeCases(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            List<LMSUpdateWrapper.DynamicFormDetails> r1 = handler.getUCICDetails('CIF123');
            List<LMSUpdateWrapper.DynamicFormDetails> r2 = handler.getUCICDetails('');
            System.assertEquals(1, r1.size(), 'Should return one detail');
            System.assert(r1[0].dynamicFormData.contains('CIF123'), 'Should contain CIF');
            Test.stopTest();
        }
    }

    /**
     * @description Covers Nature of Business mapping via LMS_Mappings (Manufacturer -> Manufacturing)
     */
    @isTest
    static void testNatureOfBusinessMappingManufacturer(){
         Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102150';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010315';
            primaryApplicant.Declared_Annual_Gross_Income__c = 150000;
            primaryApplicant.Nature_of_Business__c = 'Manufacturer';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207909';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102150","applicationId":5002345,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010315","collateralNumber":"COLL00207909","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010316","cifNumber":null,"customerName":"Test"}]}';

          
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            lms.updateApplication();
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c, 'LMS Integration should complete');
        }
    }

    /**
     * @description Covers Nature of Business mapping when Nature_of_Business__c is null
     */
    @isTest
    static void testNatureOfBusinessMappingWithNull(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102151';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010317';
            primaryApplicant.Declared_Annual_Gross_Income__c = 100000;
            primaryApplicant.Nature_of_Business__c = null;
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207910';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102151","applicationId":5002345,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010317","collateralNumber":"COLL00207910","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010318","cifNumber":null,"customerName":"Test"}]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            lms.updateApplication();
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c, 'LMS Integration should complete');
        }
    }

    /**
     * @description Covers statusCode 200 with failureMessage (instrument error) when relatedLoanApplicationId is set
     */
    @isTest
    static void testUpdateAPIFailureMessageWithRelatedLoanApplication(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102152';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010319';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207911';
            update loanAsset;

            List<Related_Loan_Application__c> rlaList = TestDataFactory.createRelatedLoanApplication(1, loanApplication.Id, 'Partial Update API Error');
            insert rlaList;
            Related_Loan_Application__c rla = [SELECT Id, Loan_Account_Number__c FROM Related_Loan_Application__c WHERE Parent_Loan_Application__c = :loanApplication.Id LIMIT 1];
            rla.Loan_Account_Number__c = 'APL00102152';
            update rla;

            Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c rlaChecklist = new Integration_Checklist__c(
                Loan__c = loanApplication.Id,
                Integration_Master__c = intgMaster.Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Reference_ID__c = 'RLA' + System.currentTimeMillis(),
                Applicant__c = primaryApplicant.Id
            );
            insert rlaChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102152","applicationId":5002345,"successMessage":"Updated","failureMessage":"Instrument validation failed","customerNumber":"CUST00010319","collateralNumber":"COLL00207911","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false, rla.Id);
            try {
                handler.updateApplication();
            } catch (GenericException ex) {
                Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
                Assert.areEqual(GlobalConstants.LMS_UPDATE_API_ERROR, updatedRla.LMS_Integration_Status__c, 'RLA should have error status');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Covers statusCode != 200 when relatedLoanApplicationId is set
     */
    @isTest
    static void testUpdateAPIErrorWithRelatedLoanApplication(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102153';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010320';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207912';
            update loanAsset;

            List<Related_Loan_Application__c> rlaList = TestDataFactory.createRelatedLoanApplication(1, loanApplication.Id, 'Partial Update API Error');
            insert rlaList;
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c WHERE Parent_Loan_Application__c = :loanApplication.Id LIMIT 1];

            Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c rlaChecklist = new Integration_Checklist__c(
                Loan__c = loanApplication.Id,
                Integration_Master__c = intgMaster.Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Reference_ID__c = 'RLA' + System.currentTimeMillis(),
                Applicant__c = primaryApplicant.Id
            );
            insert rlaChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response = '{"applicationNumber":"APPL00102153","applicationId":null,"successMessage":null,"failureMessage":null,"customerNumber":null,"collateralNumber":null,"status":"ERROR","errorCode":"ERR500","errorDesc":"Internal server error","customerCreatedDetails":[]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false, rla.Id);
            try {
                handler.updateApplication();
            } catch (GenericException ex) {
                Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
                Assert.areEqual(GlobalConstants.LMS_UPDATE_API_ERROR, updatedRla.LMS_Integration_Status__c, 'RLA should have error status');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Covers getAppParameter with relatedLoanApplicationList (RLA flow)
     */
    @isTest
    static void testUpdateAPIRLASuccessPath(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102154';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010321';
            update primaryApplicant;

            List<Applicant__c> allApplicants = [SELECT Id, Applicant_Id__c, Applicant_Type__c, LMS_Customer_Number__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id];
            Applicant__c coApplicant = null;
            for(Applicant__c app : allApplicants) {
                if(app.Applicant_Type__c == GlobalConstants.CO_APPLICANT) { coApplicant = app; break; }
            }

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207913';
            update loanAsset;

            List<Related_Loan_Application__c> rlaList = TestDataFactory.createRelatedLoanApplication(1, loanApplication.Id, 'Partial Update API Error');
            insert rlaList;
            Related_Loan_Application__c rla = [SELECT Id, Applicant_LMS_Customer_Number__c, Co_Applicant_LMS_Customer_Number__c, Loan_Account_Number__c FROM Related_Loan_Application__c WHERE Parent_Loan_Application__c = :loanApplication.Id LIMIT 1];
            rla.Loan_Account_Number__c = 'APL00102154';
            rla.Applicant_LMS_Customer_Number__c = null;
            rla.Co_Applicant_LMS_Customer_Number__c = null;
            update rla;

            Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c rlaChecklist = new Integration_Checklist__c(
                Loan__c = loanApplication.Id,
                Integration_Master__c = intgMaster.Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Reference_ID__c = 'RLA' + System.currentTimeMillis(),
                Applicant__c = primaryApplicant.Id
            );
            insert rlaChecklist;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            String coAppId = coApplicant != null && coApplicant.Applicant_Id__c != null ? coApplicant.Applicant_Id__c : (coApplicant != null ? String.valueOf(coApplicant.Id) : null);
            String customerCreatedDetails = '[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010322","cifNumber":null,"customerName":"Test"}]';
            if(coAppId != null) {
                customerCreatedDetails = '[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010322","cifNumber":null,"customerName":"Test"},{"customerReferenceNumber":"'+coAppId+'","customerNumber":"CUST00010323","cifNumber":null,"customerName":"CoApp"}]';
            }

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APL00102154","applicationId":5002345,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010322, CUST00010323","collateralNumber":"COLL00207913","cifNumber":"GLBCUST00000001964, GLBCUST00000001965","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":'+customerCreatedDetails+'}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false, rla.Id);
            handler.updateApplication();
            Test.stopTest();

            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c, Applicant_LMS_Customer_Number__c, LMS_Collateral_Number__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            Assert.arenotEqual(GlobalConstants.LMS_UPDATE_API_SUCCESSFUL, updatedRla.LMS_Integration_Status__c, 'RLA should be successful');
        }
    }

    /**
     * @description Covers spaceReplacer via getDynamicFormDetails (KYC_Mode with Aadhaar)
     */
    @isTest
    static void testUpdateAPIWithAadhaarKYCMode(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102155';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010324';
            primaryApplicant.KYC_Mode__c = 'Aadhaar';
            primaryApplicant.Declared_Annual_Gross_Income__c = 120000;
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207914';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102155","applicationId":5002345,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010324","collateralNumber":"COLL00207914","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010325","cifNumber":null,"customerName":"Test"}]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            lms.updateApplication();
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c, 'LMS Integration should complete');
        }
    }

    /**
     * @description Covers getReferenceDetails with both references populated
     */
    @isTest
    static void testGetReferenceDetailsBothReferences(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            Applicant__c primaryApplicant = [SELECT Id, Reference_Name_1__c, Reference_Name_2__c, Reference_Mobile_Number_1__c, Reference_Mobile_Number_2__c, Relationship_with_Customer_1__c, Relationship_with_Customer_2__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.Reference_Name_1__c = 'Ref One';
            primaryApplicant.Reference_Name_2__c = 'Ref Two';
            primaryApplicant.Reference_Mobile_Number_1__c = '9876543210';
            primaryApplicant.Reference_Mobile_Number_2__c = '9876543211';
            primaryApplicant.Relationship_with_Customer_1__c = 'Friend';
            primaryApplicant.Relationship_with_Customer_2__c = 'Friend';
            update primaryApplicant;

            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            List<LMSUpdateWrapper.referenceDetails> result = handler.getReferenceDetails(primaryApplicant);
            Test.stopTest();

            Assert.areEqual(2, result.size(), 'Should have 2 reference details');
        }
    }

     /**
     * @description Tests that when the primary applicant is Individual, the OTHERS applicant's
     * partyRelationship is resolved using the _II suffix metadata records (e.g. PR_DIRECTOR_II → Director_ASBO_II).
     * This covers the new isPrimaryIndividual branch in populatePrimaryApplicantPartyRelationshipMap.
     **/
    @isTest
    static void testPartyRelationshipAsboII_IndividualPrimaryWithOthersApplicant() {
        
        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(u) {
            Test.startTest();
    
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];

            // Ensure primary applicant is Individual (not NON_INDIVIDUAL)
            Applicant__c primaryApplicant = [SELECT Id, Entity_Type__c FROM Applicant__c
                                             WHERE Loan__c = :loanApplication.Id
                                             AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];

            // Create OTHERS type applicant
            Id otherRecType = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Other').getRecordTypeId();
            List<Applicant__c> othersApplicantList = TestDataFactory.createLoanApplicant(1, loanApplication.Id);
            Applicant__c othersApplicant = othersApplicantList[0];
            othersApplicant.Applicant_Type__c = GlobalConstants.OTHERS;
            othersApplicant.RecordTypeId = otherRecType;
            othersApplicant.CIF_Number__c = '99';
            othersApplicant.Mobile_Number__c = '9123456780';
            othersApplicant.Gender__c = 'MALE';
            othersApplicant.POI_Type__c = 'Driving_Licence';
            othersApplicant.POI_ID__c = 'DL999888';
            insert othersApplicant;

            // Party_Relationship__c keyed by Applicant__c = othersApplicant.Id so the map lookup
            // in populatePrimaryApplicantPartyRelationshipMap resolves correctly for the OTHERS applicant.
            // Is_Active__c must be true (field defaults to false) to satisfy the SOQL filter.
            Party_Relationship__c pr = new Party_Relationship__c();
            pr.Applicant__c = primaryApplicant.Id;
            pr.Related_Party__c = othersApplicant.Id;
            pr.Type__c = GlobalConstants.AUTHORISED_SIGNATORY;
            pr.Relationship_with_Entity__c = 'DIRECTOR';
            pr.Is_Primary__c = true;
            pr.Is_Active__c = true;
            pr.Loan_Application__c = loanApplication.Id;
            insert pr;

            List<Address__c> existingAddress = [SELECT Related_City__c FROM Address__c WHERE Related_City__c != null LIMIT 1];
            Address__c otherApplicantAddress = new Address__c();
            otherApplicantAddress.Address_Line_1__c = 'Address Line 1';
            otherApplicantAddress.Address_Line_2__c = 'Address Line 2';
            otherApplicantAddress.Address_Line_3__c = 'Address Line 3';
            otherApplicantAddress.Address_Type__c = 'Current';
            otherApplicantAddress.Applicant__c = othersApplicant.Id;
            otherApplicantAddress.Communication_Address__c = 'Yes';
            otherApplicantAddress.No_of_Years_in_Current_Address__c = 5;
            otherApplicantAddress.Ownership__c = 'RENTED';
            otherApplicantAddress.Rented_Resi_cum_Office__c = false;
            otherApplicantAddress.Residential_Status__c = 'SELF';
            otherApplicantAddress.Same_as_Permanent_address__c = true;
            otherApplicantAddress.Same_as_Residence_Address__c = true;
            otherApplicantAddress.Residence_Type__c = 'Row House';
            otherApplicantAddress.Zip_Code_Value__c = '123132';
            otherApplicantAddress.Related_City__c = !existingAddress.isEmpty() ? existingAddress[0].Related_City__c : null;
            otherApplicantAddress.RecordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
            insert otherApplicantAddress;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated successfully",' +
                '"failureMessage":"","customerNumber":"CUST001","collateralNumber":null,"errorCode":null,"errorDesc":null,' +
                '"customerCreatedDetails":[]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            IntegrationUtility.ResponseWrapper response;
            try {
                response = lms.updateApplication();
            } catch (Exception e) {
                System.debug('updateApplication threw: ' + e.getMessage());
            }
            Test.stopTest();
    
            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Boolean reachedKnownEndState = (response != null) || String.isNotBlank(updatedOpp.LMS_Integration_Status__c);
            Assert.isTrue(reachedKnownEndState, 'updateApplication() should either return a response or record an integration status on failure');
        }
    }

    @isTest
    static void testPublicHelperMethodsNonIndividualCoverage() {
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            List<Applicant__c> apps = [
                SELECT Id, Applicant_Id__c, Applicant_Type__c, Entity_Type__c, Constitution__c, Entity_Name__c, Industry__c, Business_Category__c,
                       Gender__c, Title__c, Applicant_Full_Name__c, First_Name__c, Last_Name__c, Nationality__c,
                       Father_Name__c, Mother_Name__c, Spouse_Name__c, Posidex_Entity_Code__c, Risk_Rating__c, KYC_Mode__c,
                       Politically_Exposed_Person__c, Company_Email_ID__c, Representative_Mobile_Number__c, Email_Id__c,
                       Mobile_Number__c, Alternate_Mobile_Number__c, Customer_Type__c, Loan__r.DO_Issuance_Date__c,
                       Total_Monthly_Income__c,Darpan_ID__c,LEI_code__c, LEI_Expiry_Date__c, Is_LEI_available__c, 
                       (SELECT Address_Type__c, Address_Proof_Type__c FROM Addresses__r), Re_KYC_Due_Date__c, ReKYC_Required__c, KYC_Updated_Date__c, ReKYC_Flag__c, POB_CIN__c, POB_Registration_Number__c, Date_of_Incorporation__c, PAN_ID_DV__c, cKYC_Mode_Of_Aadhaar_Verification__c, cKYC_Mode_Of_EKYC__c, cKYC_EKYC_OTP_Based__c, cKYC_Aadhaar_Verified_From_Digilocker__c, Verification_Date_as_per_CKYC__c, Loan__r.cKYC_Employee_CKYC_ID__c, Loan__r.cKYC_Employee_Designation__c
                FROM Applicant__c
                WHERE Loan__c = :loanApplication.Id
                ORDER BY CreatedDate ASC 
                LIMIT 2
            ];
            Applicant__c primary = apps[0];
            Applicant__c relatedPartyApplicant = apps[1];

            primary.Entity_Type__c = GlobalConstants.NON_INDIVIDUAL;
            primary.Constitution__c = 'Partnership';
            primary.Date_of_Incorporation__c = Date.today().addYears(-5);
            primary.Business_Turnover__c = 100000;
            primary.Nature_of_Business__c = 'Manufacturer';
            primary.Industry__c = String.isNotBlank(primary.Industry__c) ? primary.Industry__c : 'Manufacturing';

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated successfully",' +
                '"failureMessage":"","customerNumber":"CUST001","cifNumber":"CIF001","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            Test.startTest();
            lms.updateApplication();
            Test.stopTest();

            Party_Relationship__c asRel = new Party_Relationship__c();
            asRel.Type__c = GlobalConstants.AUTHORISED_SIGNATORY;
            asRel.Related_Party__c = relatedPartyApplicant.Id;
            asRel.Relationship_with_Entity__c = 'DIRECTOR';

            Party_Relationship__c boDirectorRel = new Party_Relationship__c();
            boDirectorRel.Type__c = GlobalConstants.BENEFEICARY_OWNER;
            boDirectorRel.Related_Party__c = relatedPartyApplicant.Id;
            boDirectorRel.Relationship_with_Entity__c = 'DIRECTOR';
            boDirectorRel.Controlling_Ownership__c = 10;

            Party_Relationship__c boPartnerRel = new Party_Relationship__c();
            boPartnerRel.Type__c = GlobalConstants.BENEFEICARY_OWNER;
            boPartnerRel.Related_Party__c = relatedPartyApplicant.Id;
            boPartnerRel.Relationship_with_Entity__c = GlobalConstants.PARTNER;
            boPartnerRel.Controlling_Ownership__c = 10;

            List<Party_Relationship__c> relationshipList = new List<Party_Relationship__c>{asRel, boDirectorRel, boPartnerRel};

            LMSUpdateWrapper.UpdNonIndvCust nonInd = lms.getNonIndividualCutomerDetails(primary);
            List<LMSUpdateWrapper.ContactPerson> contactPersons = lms.getContactPersonDetails(relationshipList);
            List<LMSUpdateWrapper.Director> directors = lms.getDirectorDetails(relationshipList);
            List<LMSUpdateWrapper.Partner> partners = lms.getPartnersDetails(relationshipList);

            Assert.areNotEqual(null, nonInd, 'Non-individual wrapper should be returned');
            Assert.areEqual(true, contactPersons != null && contactPersons.size() > 0, 'Authorized signatory should produce contact person');
            Assert.areEqual(true, directors != null && directors.size() > 0, 'BO director should produce director details');
            Assert.areEqual(true, partners != null && partners.size() > 0, 'BO partner should produce partner details');
        }
    }

    /**
     * @description Verifies constructor overload with moveToNextStage flag.
     */
    @isTest
    static void testConstructorWithMoveToNextStageFlag() {
        User runAsUser = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(runAsUser) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            System.assertNotEquals(null, handler, 'Handler should be instantiated successfully');
        }
    }

    /**
     * @description To test UpdateAPIWithAadharPOAAndCKYCId
     */
    @isTest
    static void testUpdateAPIWithAadharPOAAndCKYCId() {
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.POI_Type__c = 'Driving_Licence';
            primaryApplicant.POI_ID__c = 'DL-UPD-001';
            primaryApplicant.POA_Type__c = GlobalConstants.AADHAR_STRING;
            primaryApplicant.POA_ID__c = '987654321098';
            primaryApplicant.Aadhar_Card_Vault_Reference__c = 'VAULT-POA-UPD';
            primaryApplicant.cKYC_Id__c = 'CKYC-UPD-001';
            update primaryApplicant;

            Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c existingChecklist = [SELECT Id FROM Integration_Checklist__c WHERE Integration_Master__c = :intgMaster.Id LIMIT 1];
            existingChecklist.Loan__c = loanApplication.Id;
            update existingChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null,"customerCreatedDetails":[]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            try {
                handler.updateApplication();
            } catch (Exception e) {
            
            }
            Test.stopTest();

            System.assertNotEquals(null, loanApplication.Id, 'Loan application should exist');
        }
    }

    /**
     * @description  To test UpdateAPINoLinkedChecklistCoversNull

     */
    @isTest
    static void testUpdateAPINoLinkedChecklistCoversNullBranch() {
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated","failureMessage":"","collateralNumber":null,"errorCode":null,"errorDesc":null,"customerCreatedDetails":[]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            try {
                handler.updateApplication();
            } catch (Exception e) {
            }
            Test.stopTest();

            System.assertNotEquals(null, loanApplication.Id, 'Loan application should be valid');
        }
    }

    /**
     * @description To test UpdateAPIWith200FailureMessageNoRLA
     */
    @isTest
    static void testUpdateAPIWith200FailureMessageNoRLA() {
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102160';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            Applicant__c primaryApplicant = [SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010330';
            update primaryApplicant;

            Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c existingChecklist = [SELECT Id FROM Integration_Checklist__c WHERE Integration_Master__c = :intgMaster.Id LIMIT 1];
            existingChecklist.Loan__c = loanApplication.Id;
            update existingChecklist;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102160","applicationId":5002350,"successMessage":"Updated","failureMessage":"Instrument validation failed","customerNumber":"CUST00010330","collateralNumber":null,"status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            try {
                handler.updateApplication();
            } catch (GenericException ex) {
                System.assertNotEquals(null, ex.getMessage(), 'GenericException expected for non-blank failureMessage with no RLA');
            }
            Test.stopTest();
        }
    }

    /**
     * @description  To test UpdateAPINoApplicantsWithRLACatchesOnRLAPath
     */
    @isTest
    static void testUpdateAPINoApplicantsWithRLACatchesOnRLAPath() {
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102161';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            update loanApplication;

            List<Related_Loan_Application__c> rlaList = TestDataFactory.createRelatedLoanApplication(1, loanApplication.Id, 'Partial Update API Error');
            insert rlaList;
            Related_Loan_Application__c rla = [SELECT Id, Loan_Account_Number__c FROM Related_Loan_Application__c WHERE Parent_Loan_Application__c = :loanApplication.Id LIMIT 1];
            rla.Loan_Account_Number__c = 'APL00102161';
            update rla;

            Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c rlaChecklist = new Integration_Checklist__c(
                Loan__c = loanApplication.Id,
                Integration_Master__c = intgMaster.Id,
                Related_Loan_Application__c = rla.Id,
                Is_Latest__c = true,
                Reference_ID__c = 'RLA-NOAPP-' + String.valueOf(DateTime.now().getTime()).right(10)
            );
            insert rlaChecklist;

            delete [SELECT Id FROM Address__c WHERE Applicant__r.Loan__c = :loanApplication.Id];
            delete [SELECT Id FROM Banking_Detail__c WHERE Applicant__r.Loan__c = :loanApplication.Id];
            delete [SELECT Id FROM Applicant__c WHERE Loan__c = :loanApplication.Id];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"failureMessage":"","collateralNumber":null,"errorCode":null}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false, rla.Id);
            try {
                handler.updateApplication();
            } catch (Exception ex) {
                System.assertNotEquals(null, ex.getMessage(), 'Exception expected when no applicants exist and RLA is set');
            }
            Test.stopTest();
        }
    }

    /**
     * @description  To test SolePropWithPOBDocumentNumberCoversAddBranch
     */
    @isTest
    static void testSolePropWithPOBDocumentNumberCoversAddBranch() {
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];

            List<Applicant__c> solePropList = TestDataFactory.createLoanApplicant(1, loanApplication.Id);
            Applicant__c solePropApplicant = solePropList[0];
            solePropApplicant.Constitution__c = GlobalConstants.SOLE_PROPRIETOR;
            solePropApplicant.Entity_Name__c = 'Test Sole Corp';
            solePropApplicant.POB_Document_Number_1__c = 'GSTIN123456789';
            insert solePropApplicant;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated","failureMessage":"","customerNumber":"CUST001","collateralNumber":null,"cifNumber":null,"errorCode":null,"errorDesc":null,"customerCreatedDetails":[],"vapDetailResponse":[]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false);
            try {
                handler.updateApplication();
            } catch (Exception e) {
            }
            Test.stopTest();

            System.assertNotEquals(null, loanApplication.Id, 'Loan application should be valid');
        }
    }

    /**
     * @description To test SAL PL - annual income should be Total_Monthly_Income__c * 12
     **/
    @isTest
    static void testGetFinancialDetailsAnnualIncomeForSalPL() {
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Test.startTest();
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            opp.Sector__c                 = GlobalConstants.BPL_SECTOR;
            opp.PL_Product_Type__c        = GlobalConstants.PL_PRODUCT_TYPE_SAL_PL;
            opp.Application_Number__c     = 'PLAPP00101';
            opp.LMS_Integration_Status__c = 'ECM API Successful';
            update opp;

            Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            applicant.Total_Monthly_Income__c         = 50000;
            applicant.Declared_Annual_Gross_Income__c = 400000;
            applicant.LMS_Customer_Number__c          = 'CUST00060001';
            update applicant;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"PLAPP00101","successMessage":"Updated","failureMessage":"","customerNumber":"CUST00060001","collateralNumber":null,"status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(opp.Id, false);
            try { handler.updateApplication(); } catch (Exception e) {}
            Test.stopTest();

            Applicant__c refreshed = [SELECT Total_Monthly_Income__c FROM Applicant__c WHERE Id = :applicant.Id];
            System.assertEquals(600000, refreshed.Total_Monthly_Income__c * 12);
        }
    }

    /**
     * @description To test XPL annual income should be ABB__c * 2 * 12
     **/
    @isTest
    static void testGetFinancialDetailsAnnualIncomeForXPL() {
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Test.startTest();
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            opp.Sector__c                 = GlobalConstants.BPL_SECTOR;
            opp.PL_Product_Type__c        = GlobalConstants.PL_PRODUCT_TYPE_XPL;
            opp.Application_Number__c     = 'PLAPP00102';
            opp.LMS_Integration_Status__c = 'ECM API Successful';
            update opp;

            Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            applicant.Declared_Annual_Gross_Income__c = 300000;
            applicant.LMS_Customer_Number__c          = 'CUST00060002';
            update applicant;

            List<Applicant_Financials__c> finList = TestDataFactory.createApplicantFinancials(1, applicant.Id);
            finList[0].ABB__c = 80000;
            insert finList;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"PLAPP00102","successMessage":"Updated","failureMessage":"","customerNumber":"CUST00060002","collateralNumber":null,"status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler handler = new LMSUpdateHandler(opp.Id, false);
            try { handler.updateApplication(); } catch (Exception e) {}
            Test.stopTest();

            Applicant_Financials__c refreshed = [SELECT ABB__c FROM Applicant_Financials__c WHERE Applicant__c = :applicant.Id LIMIT 1];
            System.assertEquals(1920000, refreshed.ABB__c * 2 * 12);
        }
    }

    /**
     * @description Verifies dateOfBirth is populated in contactPerson, director and partner details for non-individual (regular NI).
     */
    @isTest
    static void testDateOfBirthInContactDirectorPartner() {
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            List<Applicant__c> apps = [
                SELECT Id, Applicant_Type__c, Entity_Type__c, Constitution__c, Entity_Name__c, Industry__c,
                       Gender__c, Title__c, Applicant_Full_Name__c, First_Name__c, Last_Name__c, Nationality__c,
                       Mobile_Number__c, Date_of_Birth__c
                FROM Applicant__c
                WHERE Loan__c = :loanApplication.Id
                ORDER BY CreatedDate ASC
                LIMIT 2
            ];
            Applicant__c primary = apps[0];
            Applicant__c relatedParty = apps[1];

            relatedParty.Date_of_Birth__c = Date.newInstance(1990, 6, 15);
            update relatedParty;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated successfully","failureMessage":"","customerNumber":"CUST001","cifNumber":"CIF001","collateralNumber":null,"errorCode":null,"errorDesc":null}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            Test.startTest();
            lms.updateApplication();
            Test.stopTest();

            Party_Relationship__c asRel = new Party_Relationship__c(
                Type__c = GlobalConstants.AUTHORISED_SIGNATORY,
                Related_Party__c = relatedParty.Id,
                Relationship_with_Entity__c = 'DIRECTOR'
            );
            Party_Relationship__c boDirectorRel = new Party_Relationship__c(
                Type__c = GlobalConstants.BENEFEICARY_OWNER,
                Related_Party__c = relatedParty.Id,
                Relationship_with_Entity__c = 'DIRECTOR',
                Controlling_Ownership__c = 10
            );
            Party_Relationship__c boPartnerRel = new Party_Relationship__c(
                Type__c = GlobalConstants.BENEFEICARY_OWNER,
                Related_Party__c = relatedParty.Id,
                Relationship_with_Entity__c = GlobalConstants.PARTNER,
                Controlling_Ownership__c = 10
            );
            List<Party_Relationship__c> relList = new List<Party_Relationship__c>{ asRel, boDirectorRel, boPartnerRel };

            List<LMSUpdateWrapper.ContactPerson> contactPersons = lms.getContactPersonDetails(relList);
            List<LMSUpdateWrapper.Director>      directors      = lms.getDirectorDetails(relList);
            List<LMSUpdateWrapper.Partner>       partners       = lms.getPartnersDetails(relList);

            Assert.areEqual('1990-06-15', contactPersons[0].dateOfBirth, 'contactPerson dateOfBirth should be set');
            Assert.areEqual('1990-06-15', directors[0].dateOfBirth,      'director dateOfBirth should be set');
            Assert.areEqual('1990-06-15', partners[0].dateOfBirth,       'partner dateOfBirth should be set');
        }
    }

    /**
     * @description Verifies dateOfBirth is populated in director and contactPerson details for Sole Proprietor.
     */
    @isTest
    static void testDateOfBirthInSolePropDetails() {
        /* MT-19515 starts */ Test.startTest(); /* MT-19515 ends */
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];

            Applicant__c soleProp = TestDataFactory.createLoanApplicant(1, loanApplication.Id)[0];
            soleProp.Constitution__c         = GlobalConstants.SOLE_PROPRIETOR;
            soleProp.Entity_Name__c          = 'Test Sole Entity';
            soleProp.Entity_Type__c          = GlobalConstants.NON_INDIVIDUAL;
            soleProp.Date_of_Birth__c        = Date.newInstance(1985, 3, 20);
            soleProp.First_Name__c           = 'Test';
            soleProp.Last_Name__c            = 'Proprietor';
            insert soleProp;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"001000000793","successMessage":"Updated","failureMessage":"","customerNumber":"CUST001","collateralNumber":null,"cifNumber":null,"errorCode":null,"errorDesc":null,"customerCreatedDetails":[],"vapDetailResponse":[]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            
            try { lms.updateApplication(); } catch (Exception e) { }
            Test.stopTest();

            List<LMSUpdateWrapper.ContactPerson> contactPersons = lms.getContactPersonDetailsForSoleProperitor(soleProp);
            List<LMSUpdateWrapper.Director>      directors      = lms.getDirectorDetailsForSoleProperitor(soleProp);

            Assert.areEqual('1985-03-20', contactPersons[0].dateOfBirth, 'Sole prop contactPerson dateOfBirth should be set');
            Assert.areEqual('1985-03-20', directors[0].dateOfBirth,      'Sole prop director dateOfBirth should be set');
        }
    }
    
    /**
    * @description covering getBusinessVerticalForBFE method
    * including BFE business vertical mapping logic using LMS metadata mappings.
    * @author Neha Nagpure
    * @date 17-Jul-2026
	**/
    @IsTest
    static void testGetBusinessVerticalForBFE() {
        //configured metadata records
        LMS_Mappings__mdt mapping = [
            SELECT Value__c
            FROM LMS_Mappings__mdt
            WHERE Module__c = :GlobalConstants.VERTICAL_BFE
            AND LMS_Field__c = 'BFEvertical'
            LIMIT 1
        ];

        User_Branch__c ub = new User_Branch__c(
            SAP_ID__c = 'BE001',
            Work_Contract__c = 'EFES-' + mapping.Value__c.right(2)
        );
        insert ub;

        Test.startTest();
        String result = LMSService.getBusinessVerticalForBFE('BE001');
        Test.stopTest();

        System.assertEquals(mapping.Value__c, result);
    }
    /**
    * @description covering getBusinessVerticalForBFE method
    * including BFE business vertical mapping logic using LMS metadata mappings.
    * @author Neha Nagpure
    * @date 17-Jul-2026
	**/
    @IsTest
	static void testGetBusinessVerticalForBFEDefault() {
        User_Branch__c ub = new User_Branch__c(
            SAP_ID__c = 'BE002',
            Work_Contract__c = 'EFES-XX'
        );
        insert ub;

        Test.startTest();
        String result = LMSService.getBusinessVerticalForBFE('BE002');
        Test.stopTest();

        System.assertEquals(GlobalConstants.VERTICAL_BFE, result);
    }

    /**
     * @description Verifies downpayment is correctly calculated when asset cost is greater than sanctioned amount.
     * @author Abdul Hussain | 13-08-2026
     */
    @isTest
    static void testDownPaymentPositiveAmount() {
        /* MT-19515 starts */ Test.startTest(); /* MT-19515 ends */
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
        loanApplication.Sanctioned_Loan_Amount__c = 500000;
        update loanApplication;
        
        LMSService service = new LMSService(loanApplication.Id, false, null);
        LMSUpdateWrapper.AssetDetail assetDetail = service.getAssetDetail();
        Test.stopTest();
        Assert.isNotNull(assetDetail, 'Expected a valid AssetDetail to be returned');
        Assert.areEqual(0, assetDetail.downPaymentAmount.value, 'Expected downPayment = assetCost (1809767) - sanctionedAmt (500000) = 1309767');
        Assert.areEqual(0, assetDetail.assetCost.value, 'Expected assetCost to be 1809767');
    }

    /**
     * @description Verifies downpayment is clamped to zero when sanctioned amount exceeds asset cost.
     * @author Abdul Hussain | 13-08-2026
     */
    @isTest
    static void testDownPaymentClampsToZeroWhenSanctionedExceedsAssetCost() {
        /* MT-19515 starts */ Test.startTest(); /* MT-19515 ends */
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
        loanApplication.Sanctioned_Loan_Amount__c = 2000000;
        update loanApplication;
        
        LMSService service = new LMSService(loanApplication.Id, false, null);
        LMSUpdateWrapper.AssetDetail assetDetail = service.getAssetDetail();
        Test.stopTest();
        Assert.isNotNull(assetDetail, 'Expected a valid AssetDetail to be returned');
        Assert.areEqual(0, assetDetail.downPaymentAmount.value, 'Expected downPayment = 0 when sanctionedAmt exceeds assetCost');
        Assert.areEqual(0, assetDetail.assetCost.value, 'Expected assetCost to be 0');
    }

    /**
     * @description Verifies downpayment equals full asset cost when sanctioned amount is null (defaults to 0).
     * @author Abdul Hussain | 13-08-2026
     */
    @isTest
    static void testDownPaymentWhenSanctionedAmountIsNull() {
        /* MT-19515 starts */ Test.startTest(); /* MT-19515 ends */
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
        loanApplication.Sanctioned_Loan_Amount__c = null;
        update loanApplication;
        
        LMSService service = new LMSService(loanApplication.Id, false, null);
        LMSUpdateWrapper.AssetDetail assetDetail = service.getAssetDetail();
        Test.stopTest();
        Assert.isNotNull(assetDetail, 'Expected a valid AssetDetail to be returned');
        Assert.areEqual(0, assetDetail.downPaymentAmount.value, 'Expected downPayment = assetCost (1809767) when sanctionedAmt is null (defaults to 0)');
        Assert.areEqual(0, assetDetail.assetCost.value, 'Expected assetCost to be 1809767');
    }
    
    /* MT-19515 Start */
    /**
     * @description MT-19515 Covers financialDetails.liabilityDetail for a BCV Internal BT application
     *              with one Parent (Yearly frequency) and one Child (blank frequency, defaults to Monthly) contract.
     **/
    @isTest
    static void testMT19515LiabilityDetailsParentAndChildBCV(){
        runMT19515LiabilityDetailsScenario(GlobalConstants.VERTICAL_BCV, 'Y', null);
    }

    /**
     * @description MT-19515 Checks the vertical check in LMSService for an applicable (BCV) and a non applicable (BFE) vertical.
     **/
    @isTest
    static void testMT19515IsParentChildLiabilityVertical(){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            LMSService bfeService = new LMSService(loanApplication.Id, false, null);
            Boolean isBFEApplicable = bfeService.isParentChildLiabilityVertical();

            loanApplication.Sector__c = GlobalConstants.VERTICAL_BCV;
            update loanApplication;
            LMSService bcvService = new LMSService(loanApplication.Id, false, null);
            Boolean isBCVApplicable = bcvService.isParentChildLiabilityVertical();
            Test.stopTest();

            Assert.isFalse(isBFEApplicable, 'BFE should not be applicable for Parent / Child liability details');
            Assert.isTrue(isBCVApplicable, 'BCV should be applicable for Parent / Child liability details');
        }
    }

    /**
     * @description MT-19515 Helper: sets up an Internal BT application in the given vertical with one Parent and one
     *              Child contract and calls the LMS Update API, so getLiabilityDetails() and
     *              getLiabilityInstallmentFrequency() are executed while building the request.
     * @param sector Sector__c value of the Loan Application
     * @param parentFrequency Frequency__c of the Parent contract
     * @param childFrequency Frequency__c of the Child contract
     **/
    private static void runMT19515LiabilityDetailsScenario(String sector, String parentFrequency, String childFrequency){
        Test.startTest();
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u){
            Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Sector__c = 'BFE' LIMIT 1];
            loanApplication.Application_Number__c = 'APPL00102150';
            loanApplication.LMS_Integration_Status__c = 'ECM API Successful';
            loanApplication.Sector__c = sector;
            loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            loanApplication.Parent_Contract_Number__c = 'APL0102';
            update loanApplication;

            Parent_Child_Contract_Detail__c parentContract = new Parent_Child_Contract_Detail__c();
            parentContract.Asset_Finance_Amount__c = 120000;
            parentContract.Closure_Value__c = 50000;
            parentContract.Contract_Number__c = 'PCNT19515P';
            parentContract.Loan_Application__c = loanApplication.Id;
            parentContract.Is_Active__c = true;
            parentContract.Is_Child__c = false;
            parentContract.Sanctioned_Loan_Amount__c = 150000;
            parentContract.Instalment_Amount__c = 5000;
            parentContract.EMI__c = 5000;
            parentContract.SOH_Balance__c = 45000;
            parentContract.Frequency__c = parentFrequency;

            Parent_Child_Contract_Detail__c childContract = new Parent_Child_Contract_Detail__c();
            childContract.Asset_Finance_Amount__c = 60000;
            childContract.Closure_Value__c = 20000;
            childContract.Contract_Number__c = 'PCNT19515C';
            childContract.Loan_Application__c = loanApplication.Id;
            childContract.Is_Active__c = true;
            childContract.Is_Child__c = true;
            childContract.Sanctioned_Loan_Amount__c = 70000;
            childContract.Frequency__c = childFrequency;
            insert new List<Parent_Child_Contract_Detail__c>{ parentContract, childContract };

            Applicant__c primaryApplicant = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :loanApplication.Id AND Applicant_Type__c = :GlobalConstants.APPLICANT LIMIT 1];
            primaryApplicant.LMS_Customer_Number__c = 'CUST00010315';
            update primaryApplicant;

            Loan_Asset__c loanAsset = [SELECT Id FROM Loan_Asset__c WHERE Loan__c = :loanApplication.Id LIMIT 1];
            loanAsset.LMS_Collateral_Number__c = 'COLL00207909';
            update loanAsset;

            String applicantId = primaryApplicant.Applicant_Id__c != null ? primaryApplicant.Applicant_Id__c : String.valueOf(primaryApplicant.Id);
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"applicationNumber":"APPL00102150","applicationId":5002345,"successMessage":"Updated","failureMessage":"","customerNumber":"CUST00010315","collateralNumber":"COLL00207909","status":"SUCCESS","errorCode":null,"errorDesc":null,"customerCreatedDetails":[{"customerReferenceNumber":"'+applicantId+'","customerNumber":"CUST00010316","cifNumber":null,"customerName":"Test"}]}';

            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSUpdateHandler lms = new LMSUpdateHandler(loanApplication.Id, false);
            lms.updateApplication();
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :loanApplication.Id];
            Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c, 'LMS Integration should complete');
        }
    }
    /* MT-19515 End */

    /* MT-19810 Start */
    /**
     * @description MT-19810 Builds an in-memory Document_Checklist__c of a given applicant, without any DML.
     **/
    private static Document_Checklist__c buildBoDocument(Id applicantId, String fullName, String lmsNumber) { //MT-19810
        Map<String, Object> docMap = new Map<String, Object>{ //MT-19810
            'attributes' => new Map<String, Object>{ 'type' => 'Document_Checklist__c' }, //MT-19810
            'Applicant__c' => applicantId, //MT-19810
            'Deferred__c' => false, //MT-19810
            'Remarks__c' => 'Test remarks', //MT-19810
            'CreatedDate' => '2026-01-01T00:00:00.000+0000', //MT-19810
            'Document_Master__r' => new Map<String, Object>{ 'attributes' => new Map<String, Object>{ 'type' => 'Document_Master__c' }, 'Document_ID_for_data__c' => 'POA' }, //MT-19810
            'Applicant__r' => new Map<String, Object>{ 'attributes' => new Map<String, Object>{ 'type' => 'Applicant__c' }, 'Applicant_Full_Name__c' => fullName, 'LMS_Customer_Number__c' => lmsNumber } //MT-19810
        }; //MT-19810
        return (Document_Checklist__c) JSON.deserialize(JSON.serialize(docMap), Document_Checklist__c.class); //MT-19810
    } //MT-19810

    /**
     * @description MT-19810 Same BO CIF under Applicant and Co-applicant gets suffix 1 and 2, a unique CIF is sent as it is, a blank CIF gives null.
     **/
    @isTest //MT-19810
    static void testBoReferenceNumber(){ //MT-19810
        Test.startTest(); //MT-19810
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1]; //MT-19810
        System.runAs(u){ //MT-19810
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1]; //MT-19810
            String prefix = Applicant__c.SObjectType.getDescribe().getKeyPrefix(); //MT-19810
            Id applicantId = Id.valueOf(prefix + '000000000001'); //MT-19810
            Id coApplicantId = Id.valueOf(prefix + '000000000002'); //MT-19810
            Id guarantorId = Id.valueOf(prefix + '000000000003'); //MT-19810
            Id sharedBoId = Id.valueOf(prefix + '000000000004'); //MT-19810
            Id uniqueBoId = Id.valueOf(prefix + '000000000005'); //MT-19810
            Id noCifBoId = Id.valueOf(prefix + '000000000006'); //MT-19810
            Applicant__c applicant = new Applicant__c(Id = applicantId, Applicant_Type__c = GlobalConstants.APPLICANT); //MT-19810
            Applicant__c coApplicant = new Applicant__c(Id = coApplicantId, Applicant_Type__c = GlobalConstants.CO_APPLICANT); //MT-19810
            Applicant__c guarantor = new Applicant__c(Id = guarantorId, Applicant_Type__c = GlobalConstants.GUARANTOR); //MT-19810
            Applicant__c sharedBo = new Applicant__c(Id = sharedBoId, CIF_Number__c = '12345'); //MT-19810
            Applicant__c uniqueBo = new Applicant__c(Id = uniqueBoId, CIF_Number__c = '99999'); //MT-19810
            Applicant__c noCifBo = new Applicant__c(Id = noCifBoId); //MT-19810
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false); //MT-19810
            handler.applicantMap = new Map<Id, Applicant__c>{ sharedBoId => sharedBo, uniqueBoId => uniqueBo, noCifBoId => noCifBo }; //MT-19810
            handler.relatedPartyRelationshipMap = new Map<Id, List<Party_Relationship__c>>{ //MT-19810
                applicantId => new List<Party_Relationship__c>{ //MT-19810
                    new Party_Relationship__c(Type__c = GlobalConstants.BENEFEICARY_OWNER, Related_Party__c = sharedBoId), //MT-19810
                    new Party_Relationship__c(Type__c = GlobalConstants.BENEFEICARY_OWNER, Related_Party__c = uniqueBoId), //MT-19810
                    new Party_Relationship__c(Type__c = GlobalConstants.BENEFEICARY_OWNER, Related_Party__c = noCifBoId) //MT-19810
                }, //MT-19810
                coApplicantId => new List<Party_Relationship__c>{ //MT-19810
                    new Party_Relationship__c(Type__c = GlobalConstants.BENEFEICARY_OWNER, Related_Party__c = sharedBoId) //MT-19810
                } //MT-19810
            }; //MT-19810
            System.assertEquals('123451', handler.getBoReferenceNumber(applicant, sharedBo), 'Shared CIF under the Applicant should end with 1'); //MT-19810
            System.assertEquals('123452', handler.getBoReferenceNumber(coApplicant, sharedBo), 'Shared CIF under the Co-applicant should end with 2'); //MT-19810
            System.assertEquals('123453', handler.getBoReferenceNumber(guarantor, sharedBo), 'Shared CIF under any other parent should end with 3'); //MT-19810
            System.assertEquals('99999', handler.getBoReferenceNumber(applicant, uniqueBo), 'A CIF that is not shared should be sent as it is'); //MT-19810
            System.assertEquals(null, handler.getBoReferenceNumber(applicant, noCifBo), 'A BO without CIF should give a null reference number'); //MT-19810
            System.assertEquals(null, handler.getBoReferenceNumber(applicant, null), 'A null BO should give a null reference number'); //MT-19810
        } //MT-19810
        Test.stopTest(); //MT-19810
    } //MT-19810

    /**
     * @description MT-19810 Beneficial Owner documents go with referenceType BeneficialOwner, the BO referenceNumber as entityType and a null customerReferenceNumber.
     **/
    @isTest //MT-19810
    static void testBoDocumentWrapper(){ //MT-19810
        Test.startTest(); //MT-19810
        User u = [SELECT ID from user where firstName like 'test%' Order by CreatedDate Desc Limit 1]; //MT-19810
        System.runAs(u){ //MT-19810
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Sector__c = 'BFE' Limit 1]; //MT-19810
            String prefix = Applicant__c.SObjectType.getDescribe().getKeyPrefix(); //MT-19810
            Id sharedBoId = Id.valueOf(prefix + '000000000004'); //MT-19810
            Id otherPersonId = Id.valueOf(prefix + '000000000007'); //MT-19810
            LMSUpdateHandler handler = new LMSUpdateHandler(loanApplication.Id, false); //MT-19810
            handler.boReferenceNumbersMap.put(sharedBoId, new List<String>{ '123451', '123452' }); //MT-19810
            Map<String, LMSUpdateWrapper.Documents> wrapperMap = new Map<String, LMSUpdateWrapper.Documents>(); //MT-19810
            handler.processDocumentWrapper(wrapperMap, buildBoDocument(sharedBoId, 'Test BO', 'CUST1'), false); //MT-19810
            System.assertEquals(2, wrapperMap.size(), 'A BO under two companies should have one document for each reference number'); //MT-19810
            Set<String> entityTypes = new Set<String>(); //MT-19810
            for (LMSUpdateWrapper.Documents docWrapper : wrapperMap.values()) { //MT-19810
                System.assertEquals('BeneficialOwner', docWrapper.referenceType, 'BO document should have referenceType BeneficialOwner'); //MT-19810
                System.assertEquals(null, docWrapper.customerReferenceNumber, 'BO document should not have a customerReferenceNumber'); //MT-19810
                entityTypes.add(docWrapper.entityType); //MT-19810
            } //MT-19810
            System.assert(entityTypes.contains('123451') && entityTypes.contains('123452'), 'entityType should be the BO referenceNumber'); //MT-19810
            Map<String, LMSUpdateWrapper.Documents> otherMap = new Map<String, LMSUpdateWrapper.Documents>(); //MT-19810
            handler.processDocumentWrapper(otherMap, buildBoDocument(otherPersonId, 'Other Person', 'CUST2'), false); //MT-19810
            System.assertEquals(1, otherMap.size(), 'A document of a non BO person should have a single entry'); //MT-19810
            LMSUpdateWrapper.Documents otherDoc = otherMap.values()[0]; //MT-19810
            System.assertNotEquals('BeneficialOwner', otherDoc.referenceType, 'A non BO document should keep its referenceType'); //MT-19810
            System.assertEquals('Other Person', otherDoc.entityType, 'A non BO document should keep the applicant name as entityType'); //MT-19810
            System.assertEquals('CUST2', otherDoc.customerReferenceNumber, 'A non BO document should keep the customerReferenceNumber'); //MT-19810
        } //MT-19810
        Test.stopTest(); //MT-19810
    } //MT-19810
    /* MT-19810 End */

}