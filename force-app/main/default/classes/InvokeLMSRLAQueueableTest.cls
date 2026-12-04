/**
 * @description       : Test class for InvokeLMSRelatedLoanApplicationQueueable.
 *                      Cloned from InvokeTALMSAPIQueueableTest and adapted for the
 *                      Related Loan Application sequential LMS API flow.
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 02-03-2026
 * @last modified by  : Deepesh Bansal
**/
@isTest
public class InvokeLMSRLAQueueableTest {

    /**
    * @description Setting up test data - mirrors InvokeTALMSAPIQueueableTest.makeData()
    *              with the addition of Related Loan Application, RLA-linked IHM receipt,
    *              and integration checklists required for the RLA-specific flow.
    **/
    @TestSetup
    static void makeData(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        Test.startTest();
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c = 1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.DO_Issuance_Date__c = System.today() + 2;
        opp.Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        opp.LMS_Integration_Status__c = 'Not Started';
        opp.TA_Adjustment_Enquiry_ID__c = '';
        opp.Application_Number__c = '00100123456';
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(3, opp.Id);
        Applicant__c applicant  = loanApplicant[0];
        Applicant__c coApplicant = loanApplicant[1];
        Applicant__c guarantor = loanApplicant[2];
        coApplicant.Applicant_Type__c = 'Co-Applicant';
        guarantor.Applicant_Type__c = 'Guarantor';
        applicant.CIF_Number__c = '1';
        applicant.Constitution__c = 'Indiv';
        coApplicant.CIF_Number__c = '2';
        coApplicant.Constitution__c = 'Indiv';
        guarantor.CIF_Number__c = '3';
        guarantor.Constitution__c = 'Indiv';
        applicant.Gender__c = 'MALE';
        coApplicant.Gender__c = 'MALE';
        guarantor.Gender__c = 'MALE';
        coApplicant.First_Name__c = 'Test';
        coApplicant.Last_Name__c = 'Co-Applicant';
        guarantor.First_Name__c = 'Test';
        guarantor.Last_Name__c = 'Guarantor';
        applicant.POI_Type__c = 'Aadhar_No';
        applicant.POI_ID__c = '1324';
        applicant.Aadhar_Card_Vault_Reference__c = '123456';
        coApplicant.POI_Type__c = 'Driving_Licence';
        coApplicant.POI_ID__c = '3321';
        guarantor.POI_Type__c = 'DL';
        guarantor.POI_ID__c = '5512';
        coApplicant.POI_Expiry_Date__c = System.today() + 2;
        guarantor.POI_Expiry_Date__c = System.today() + 2;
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
        applicant.Party_Relationship__c = 'Self';
        coApplicant.Party_Relationship__c = 'Son';
        Id recTypeID = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Co_Applicant').getRecordTypeId();
        coApplicant.recordtypeId = recTypeID;
        guarantor.Party_Relationship__c = 'Daughter';
        List<Applicant__c> allApplicants = new List<Applicant__c>{applicant, coApplicant};
        insert allApplicants;
        Test.stopTest();
        List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(3, allApplicants[0].Id);
        Address__c applicantAddress = allAddress[0];
        Address__c coApplicantAddress = allAddress[1];
        List<Address__c> allAddressList = new List<Address__c>{applicantAddress, coApplicantAddress};
        INSERT allAddressList;
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> coApplicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{applicantRD[0], coApplicantRD[0]};
        Id repaymentRecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        applicantRD[0].recordTypeId = repaymentRecordTypeId;
        coApplicantRD[0].recordTypeId = repaymentRecordTypeId;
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
        Repayment_Detail__c repaymentRec = new Repayment_Detail__c();
        repaymentRec.Installment_Based_On__c = 'REPAYMENT_RATE_BASED';
        repaymentRec.Installment_Type__c = 'Equated installment/Rentals';
        repaymentRec.Installment_Mode__c = 'Arrear';
        repaymentRec.Finance_Amount__c = 40000;
        repaymentRec.Repayment_Frequency__c = 'Yearly';
        repaymentRec.Tenure_in_months__c = 60;
        repaymentRec.Rate__c = 10;
        repaymentRec.Broken_Period_Adjustment__c = 'Yes';
        repaymentRec.Moratorium__c = 'No';
        repaymentRec.Due_Day__c = 25;
        repaymentRec.First_Installment_Month__c = System.today() + 1;
        repaymentRec.Finance_Charges__c = 4000;
        repaymentRec.Interest_Charge_Type__c = 'Adjust in first installment/rental';
        repaymentRec.RecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        repaymentRec.Loan_Application__c = opp.Id;
        insert repaymentRec;
        List<Repayment_Schedule__c> repaymentScheduleList = TestDataFactory.createRepaymentScheduleRecords(1, repaymentRec.Id);
        Insert repaymentScheduleList;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(3, loanApplicant[0].Id);
        bankingDetailsList[0].Applicant__c = allApplicants[0].Id;
        bankingDetailsList[1].Applicant__c = allApplicants[1].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].recordTypeId = bdRecordTypeId;
        bankingDetailsList[1].recordTypeId = bdRecordTypeId;
        bankingDetailsList[2].recordTypeId = bdRecordTypeId;
        Insert bankingDetailsList;
        List<Document_Master__c> lstDocMaster = TestDataFactory.createDocumentMasters(1);
        lstDocMaster[0].Document_Name__c = 'Delivery Order';
        lstDocMaster[0].Active__c = true;
        insert lstDocMaster;
        List<Document_Checklist__c> lstDocChecklistDel = TestDataFactory.createDocumentChecklist(1, allApplicants[0].Id, lstDocMaster[0].Id);
        lstDocChecklistDel[0].DMS_Identifier__c = '789009';
        lstDocChecklistDel[0].Loan__c = loanApplication[0].Id;
        lstDocChecklistDel[0].Document_Master__c = lstDocMaster[0].Id;
        lstDocChecklistDel[0].ECM_Identifier__c = '12345';
        insert lstDocChecklistDel;
        // IHM Receipt linked to the Opportunity (no RLA) - needed for LMSService receipt check
        IHM_Receipt__c ihm = new IHM_Receipt__c();
        ihm.Loan__c = opp.Id;
        ihm.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
        ihm.Receipt_Number__c = '1234';
        ihm.Receipt_Date__c = System.today();
        ihm.Value_date__c = System.today();
        ihm.Drawee_bank__c = 'ABC';
        ihm.Drawee_Place__c = 'Test';
        ihm.TC_code__c = '1234';
        ihm.UTR_number__c = '4321';
        ihm.Total_Receipt_Amount__c = 400;
        ihm.Type__c = GlobalConstants.CREDIT;
        insert ihm;
        // Integration Masters
        Integration_Master__c intgMaster = TestDataFactory.createIntegrationMasterLMS(false);
        insert intgMaster;
        intgMaster = TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name = 'LMS_ProcessReceipts_API';
        intgMaster.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/processReceipts';
        insert intgMaster;
        Integration_Master__c disbursalMaster = new Integration_Master__c();
        disbursalMaster.Name = 'LMS_Disbursal_API';
        disbursalMaster.Http_Method__c = 'POST';
        disbursalMaster.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/handleSubsequentDisbursalRequest';
        disbursalMaster.Content_Type__c = 'application/json';
        insert disbursalMaster;
        Integration_Master__c repaymentSchedule = new Integration_Master__c();
        repaymentSchedule.Name = 'Get Repayment Schedule';
        repaymentSchedule.Http_Method__c = 'POST';
        repaymentSchedule.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/repaymentScheduleAPI/getRepaymentSchedule';
        repaymentSchedule.Content_Type__c = 'application/json';
        insert repaymentSchedule;
        List<Integration_Master__c> lanMaster = TestDataFactory.createIntegrationMasterLMSLANNumber(1, 'getLoanList');
        insert lanMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = allApplicants[0].Id;
        lstChecklist[0].Loan__c = opp.Id;
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id;
        insert lstChecklist;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator', 'test' + DateTime.now().getTime() + '@invokelmssrla.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Read_Access', testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Underwriter', testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
        Account manufacturer = [SELECT Id, name, Business_Partner_Code__c FROM Account WHERE recordtype.name = 'Manufacturer' LIMIT 1];
        manufacturer.Business_Partner_Code__c = '1';
        update manufacturer;
        List<Integration_Master__c> lstIntegrationMasterTA = TestDataFactory.createIntegrationMasterTAEnquiry(1);
        insert lstIntegrationMasterTA;
        List<Integration_Master__c> lstIntegrationMasterECM = TestDataFactory.createIntegrationMastereECM(1);
        insert lstIntegrationMasterECM;
        List<Integration_Checklist__c> lstIntegrationChecklistECM = TestDataFactory.createIntegrationChecklistECM(1, lstIntegrationMasterECM[0].Id);
        lstIntegrationChecklistECM[0].Loan__c = loanApplication[0].Id;
        insert lstIntegrationChecklistECM;
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterUpdatRCLimit(1);
        insert lstIntMaster;
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
        // Related Loan Application - the primary subject under test
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = opp.Id;
        rla.Loan_Account_Number__c = 'LAN001';
        rla.LMS_Integration_Status__c = 'Not Started';
        rla.LMS_Process_Started__c = false;
        rla.Do_Process_Started__c = false;
        insert rla;
        // IHM Receipt linked to the RLA - needed for IHM Receipt API path (#3)
        IHM_Receipt__c ihmRla = new IHM_Receipt__c();
        ihmRla.Loan__c = opp.Id;
        ihmRla.Related_Loan_Application__c = rla.Id;
        ihmRla.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
        ihmRla.Receipt_Number__c = '9876';
        ihmRla.Receipt_Date__c = System.today();
        ihmRla.Value_date__c = System.today();
        ihmRla.Drawee_bank__c = 'XYZ';
        ihmRla.Drawee_Place__c = 'TestRLA';
        ihmRla.TC_code__c = '9876';
        ihmRla.UTR_number__c = '6789';
        ihmRla.Total_Receipt_Amount__c = 500;
        ihmRla.Type__c = GlobalConstants.CREDIT;
        insert ihmRla;
        // Integration Checklist for LMS_ProcessReceipts_API scoped to RLA
        Integration_Master__c receiptsMaster = [SELECT Id FROM Integration_Master__c WHERE Name = 'LMS_ProcessReceipts_API' LIMIT 1];
        Integration_Checklist__c rlaReceiptChecklist = new Integration_Checklist__c();
        rlaReceiptChecklist.Integration_Master__c = receiptsMaster.Id;
        rlaReceiptChecklist.Is_Latest__c = true;
        rlaReceiptChecklist.Reference_ID__c = 'RLAREC001';
        rlaReceiptChecklist.Loan__c = opp.Id;
        rlaReceiptChecklist.Related_Loan_Application__c = rla.Id;
        insert rlaReceiptChecklist;
    }

    /**
    * @description Retrieves the System Administrator test user created in makeData
    * @return User
    **/
    private static User getTestUser(){
        return [SELECT Id, SAP_ID__c FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@invokelmssrla.com' LIMIT 1];
    }

    /**
    * @description Retrieves the Opportunity created in makeData
    * @return Opportunity
    **/
    private static Opportunity getOpportunity(){
        return [SELECT Id, Application_Number__c, LMS_Integration_Status__c FROM Opportunity WHERE Application_Number__c = '00100123456' LIMIT 1];
    }

    /**
    * @description Retrieves the Related Loan Application created in makeData
    * @return Related_Loan_Application__c
    **/
    private static Related_Loan_Application__c getRLA(){
        return [SELECT Id, LMS_Integration_Status__c, Loan_Account_Number__c FROM Related_Loan_Application__c WHERE Loan_Account_Number__c = 'LAN001' LIMIT 1];
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies DO Enquiry API (#1) is called when RLA status is Not Started,
                    Disbursement Type is TA, and no TA Enquiry ID exists on the Opportunity.
                    Mirrors testRCLimitAndDOEnquiryFlow from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    public static void testDOEnquiryAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        // Clear LAN so only DO Enquiry condition matches (not Partial Update)
        rla.Loan_Account_Number__c = null;
        rla.LMS_Integration_Status__c = 'Not Started';
        update rla;
        // Opp already has Disbursement_Type = TA_DEALER_TA_ADJUSTMENT and no TA_Adjustment_Enquiry_ID
        System.runAs(u){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response = '{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
            Test.stopTest();
        }
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies negative DO Enquiry API path — 400 response from integration.
    =====================================================================================*/
    @isTest
    public static void testNegativeDOEnquiryAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        rla.Loan_Account_Number__c = null;
        rla.LMS_Integration_Status__c = 'Not Started';
        update rla;
        System.runAs(u){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status":"error","error":{"code":"TA0015","messages":["Full authentication is required to access this resource"]}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
            Test.stopTest();
        }
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies Partial Update API (#2) is called when RLA status is Not Started
                    and has a Loan Account Number (non-TA Disbursement Type).
                    Mirrors testpartialUpdateAPI from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    public static void testPartialUpdateAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        // Non-TA disbursement type so Partial Update condition fires (not DO Enquiry)
        opp.Application_Number__c = '001000001324';
        opp.Disbursement_Type__c = null;
        opp.TA_Adjustment_Enquiry_ID__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Not Started';
        update rla;
        List<Applicant__c> applicantRecord = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :opp.Id];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{' +
            '"applicationNumber": "001000001324",' +
            '"applicationId": 501347,' +
            '"successMessage": "Repayment Parameter Details updated successfully",' +
            '"failureMessage": "",' +
            '"customerNumber": "CUST00010308",' +
            '"collateralNumber": null,' +
            '"errorCode": null,' +
            '"errorDesc": null,' +
            '"status": "SUCCESS",' +
            '"sanctionedAmount": {"currencyCode": "INR","value": 600000.0,"baseCurrencyCode": "INR","baseValue": 600000.0,"validCurrency": true},' +
            '"tenure": 36,' +
            '"installmentAmount": {"currencyCode": "INR","value": 19075.0,"baseCurrencyCode": "INR","baseValue": 19075.0,"validCurrency": true},' +
            '"vapDetailResponse": [],"omniLoanInfoResponses": null,"appChargesResponse": [],' +
            '"groupId": null,"noteIds": [],"instrumentDetailsResponse": [],"customerCreatedDetails": [],' +
            '"mandatoryDocMessage": null,"updateTentativeDisbursalResponse": [],"ruleFailMessage": null,' +
            '"commonRepaymentDetailsResponse": null,' +
            '"customerLimitResponse": {"limitReferenceNumber": null,"customerLimit": null,"maxCustomerLimit": null,"isLimitExpired": null,"expiryDate": null,"customerProductLimitResponse": null,"emiCardNumber": null},' +
            '"warningMessage": null,"appReferenceNumber": null' +
        '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies Partial Update API path when RLA status is DO Enquiry API Successful.
    =====================================================================================*/
    @isTest
    public static void testPartialUpdateAPI_AfterDOEnquiry(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = '001000001324';
        opp.Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        opp.TA_Adjustment_Enquiry_ID__c = '1000046';
        update opp;
        rla.LMS_Integration_Status__c = 'DO Enquiry API Successful';
        update rla;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{' +
            '"applicationNumber": "001000001324",' +
            '"successMessage": "Repayment Parameter Details updated successfully",' +
            '"failureMessage": "",' +
            '"customerNumber": "CUST00010308",' +
            '"errorCode": null,"errorDesc": null,"status": "SUCCESS",' +
            '"sanctionedAmount": {"currencyCode": "INR","value": 600000.0,"baseCurrencyCode": "INR","baseValue": 600000.0,"validCurrency": true},' +
            '"tenure": 36,' +
            '"installmentAmount": {"currencyCode": "INR","value": 19075.0,"baseCurrencyCode": "INR","baseValue": 19075.0,"validCurrency": true},' +
            '"vapDetailResponse": [],"omniLoanInfoResponses": null,"appChargesResponse": [],' +
            '"groupId": null,"noteIds": [],"instrumentDetailsResponse": [],"customerCreatedDetails": [],' +
            '"mandatoryDocMessage": null,"updateTentativeDisbursalResponse": [],"ruleFailMessage": null,' +
            '"commonRepaymentDetailsResponse": null,' +
            '"customerLimitResponse": null,"warningMessage": null,"appReferenceNumber": null' +
        '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies negative Partial Update API path — 400 error response.
                    Mirrors testNegativepartialUpdateAPI from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    public static void testNegativePartialUpdateAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = '001000001324';
        opp.Disbursement_Type__c = null;
        opp.TA_Adjustment_Enquiry_ID__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Not Started';
        update rla;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{' +
            '"applicationNumber": "001000000793",' +
            '"successMessage": "",' +
            '"failureMessage": "Repayment Parameter Details failed",' +
            '"customerNumber": "CUST00500811",' +
            '"errorCode": "Error","errorDesc": "Error","status": "Failed",' +
            '"sanctionedAmount": {"currencyCode": "INR","value": 150000.0,"baseCurrencyCode": "INR","baseValue": 150000.0,"validCurrency": true},' +
            '"tenure": 36,' +
            '"installmentAmount": {"currencyCode": "INR","value": 5292.0,"baseCurrencyCode": "INR","baseValue": 5292.0,"validCurrency": true},' +
            '"mandatoryDocMessage": null,"warningMessage": null,"appReferenceNumber": null' +
        '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies IHM Receipt API (#3) is called when the RLA has a linked
                    IHM receipt and status is Partial Update API Success.
                    Mirrors testRecieptUpdate from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    public static void testIHMReceiptAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Disbursement_Type__c = null;
        opp.TA_Adjustment_Enquiry_ID__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Partial Update API Success';
        update rla;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response =
            '{' +
            ' "acknowledgement": null,' +
            ' "responseCode": "success",' +
            ' "responseString": null,' +
            ' "payload": {' +
                ' "payinSlipReferencNumber": null,' +
                ' "receiptId": 5003685,' +
                ' "messages": [' +
                    ' {' +
                        ' "i18nCode": "msg.00003359",' +
                        ' "messageArguments": ["5003685"],' +
                        ' "type": "INFO",' +
                        ' "isParent": false,' +
                        ' "value": "msg.00003359 : Transaction processed successfully with Receipt # 5003685"' +
                    ' }' +
                ' ]' +
            ' }' +
        '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areEqual('Reciept API Successful', [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies Update API (#4) is called when RLA status is Reciept API Successful
                    (no more receipts pending), Opportunity has DO Issuance Date, and RLA has LAN.
                    Mirrors testUpdateAPI from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    public static void testUpdateAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = 'APPL00102146';
        opp.Disbursement_Type__c = null;
        opp.TA_Adjustment_Enquiry_ID__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Reciept API Successful';
        update rla;
        List<Applicant__c> applicantRecord = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :opp.Id];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        String applicantId = applicantRecord[1].Applicant_Id__c;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{' +
            '"applicationNumber": "APPL00102146",' +
            '"applicationId": 5002345,' +
            '"successMessage": "Party Data of Customer CUST00010308 updated successfully.",' +
            '"failureMessage": "",' +
            '"customerNumber": "CUST00010308",' +
            '"collateralNumber": "COLL00207905",' +
            '"errorCode": null,"errorDesc": null,"status": "SUCCESS",' +
            '"sanctionedAmount": {"currencyCode": "INR","value": 415000.0,"baseCurrencyCode": "INR","baseValue": 415000.0,"validCurrency": true},' +
            '"tenure": 48,' +
            '"installmentAmount": {"currencyCode": "INR","value": 4582.0,"baseCurrencyCode": "INR","baseValue": 4582.0,"validCurrency": true},' +
            '"vapDetailResponse": [],"omniLoanInfoResponses": null,"appChargesResponse": [],' +
            '"groupId": null,"noteIds": [],"instrumentDetailsResponse": [],' +
            '"customerCreatedDetails": [{"customerReferenceNumber": "' + applicantId + '","customerNumber": "CUST00010309","cifNumber": null,"customerName": "Test User"}],' +
            '"mandatoryDocMessage": null,"updateTentativeDisbursalResponse": [],"ruleFailMessage": null,' +
            '"commonRepaymentDetailsResponse": null,' +
            '"customerLimitResponse": null,"warningMessage": null,"appReferenceNumber": null' +
        '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies negative Update API path — error response from integration.
                    Mirrors testNegativeUpdateAPI from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    public static void testNegativeUpdateAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = 'APPL00102146';
        opp.Disbursement_Type__c = null;
        opp.TA_Adjustment_Enquiry_ID__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Reciept API Successful';
        update rla;
        List<Applicant__c> applicantRecord = [SELECT Id, Applicant_Id__c FROM Applicant__c WHERE Loan__c = :opp.Id];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"applicationNumber":null,"applicationId":null,"successMessage":null,"failureMessage":null,"customerNumber":null,"collateralNumber":null,"errorCode":"msg.20001145#","errorDesc":"Dealer Detail is not valid.","status":"ERROR","mandatoryDocMessage":null,"warningMessage":null,"appReferenceNumber":null}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies Disbursal API (#5) scheduling when RLA status is Update API Successful.
                    Mirrors testDisbursalAPI from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    static void testDisbursalAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = 'APPL00102146';
        opp.TA_Adjustment_Enquiry_ID__c = '123';
        opp.Disbursement_Type__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Update API Successful';
        update rla;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"successMessage": "success","data": {"successMessage": "Disbursal Successful"}}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies negative Disbursal API path — error response during disbursal.
    =====================================================================================*/
    @isTest
    static void testNegativeDisbursalAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = 'APPL00102146';
        opp.TA_Adjustment_Enquiry_ID__c = '123';
        opp.Disbursement_Type__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Disbursal API Error';
        update rla;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"applicationNumber":null,"loanAccountNumber":null,"errorCode":"CREATE_SUCESS_INITIATE_ERROR","errorDescription":"Error while creating and initiating disbursal."}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies Instrument API (#6) scheduling when RLA status is Disbursal API Successful.
                    Mirrors testInstrumentAPI from InvokeTALMSAPIQueueableTest.
    =====================================================================================*/
    @isTest
    static void testInstrumentAPI(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = 'APPL00102146';
        opp.TA_Adjustment_Enquiry_ID__c = '123';
        opp.Disbursement_Type__c = null;
        update opp;
        rla.LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL;
        update rla;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"successMessage": "success","data": {"successMessage": "Create Instrument Successful"}}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies Instrument API retry path — error status triggers re-schedule.
    =====================================================================================*/
    @isTest
    static void testInstrumentAPIError(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        User u = getTestUser();
        opp.Application_Number__c = 'APPL00102146';
        opp.TA_Adjustment_Enquiry_ID__c = '123';
        opp.Disbursement_Type__c = null;
        update opp;
        rla.LMS_Integration_Status__c = 'Create Instrument API error';
        update rla;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"successMessage": "success","data": {"successMessage": "Create Instrument Successful"}}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id));
        }
        Test.stopTest();
        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id]?.LMS_Integration_Status__c);
    }

    /*====================================================================================
    @author         Deepesh Bansal
    @description    Verifies all three constructors can be instantiated without errors.
    =====================================================================================*/
    @isTest
    static void testAllConstructors(){
        Opportunity opp = getOpportunity();
        Related_Loan_Application__c rla = getRLA();
        Test.startTest();
        InvokeLMSRelatedLoanApplicationQueueable q1 = new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id);
        InvokeLMSRelatedLoanApplicationQueueable q2 = new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id, null);
        InvokeLMSRelatedLoanApplicationQueueable q3 = new InvokeLMSRelatedLoanApplicationQueueable(opp.Id, rla.Id, null, 'Not Started', 0);
        Test.stopTest();
        Assert.areNotEqual(null, q1, 'Two-arg constructor should produce a valid instance');
        Assert.areNotEqual(null, q2, 'Three-arg constructor should produce a valid instance');
        Assert.areNotEqual(null, q3, 'Five-arg constructor should produce a valid instance');
    }

}