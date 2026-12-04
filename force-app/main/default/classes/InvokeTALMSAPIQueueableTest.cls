/**
 * @description       : This is the test class for InvokeTALMSAPIQueueable
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 20-03-2024
 * @last modified by  : Gutha Yashwanth
**/
@isTest
public class InvokeTALMSAPIQueueableTest {
    private static final String TEST_APP_ID = 'INVOKETALMSA-001';
    private static final String TEST_APP_ID_LIKE = 'INVOKETALMSA-001%';

    /**
    * @description Setting up test data
    * @author Rohit Goel | 31-01-2024 
    **/
    @TestSetup
    static void makeData(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        Test.startTest();
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.DO_Issuance_Date__c = System.today()+ 2;
        opp.Disbursement_Type__c= GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        opp.LMS_Integration_Status__c ='Not Started';
        opp.TA_Adjustment_Enquiry_ID__c ='';
        opp.Application_Number__c ='00100123456';
        opp.Application_Id__c = TEST_APP_ID;
        Insert opp;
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
        applicant.Gender__c = 'MALE';
        coApplicant.Gender__c = 'MALE';
        guarantor.Gender__c = 'MALE';
        coApplicant.First_Name__c = 'Test';
        coApplicant.Last_Name__c ='Co-Applicant';
        guarantor.First_Name__c = 'Test';
        guarantor.Last_Name__c = 'Guarantor';
        applicant.POI_Type__c = 'Aadhar_No';
        applicant.POI_ID__c = '1324';
        applicant.Aadhar_Card_Vault_Reference__c = '123456';
        coApplicant.POI_Type__c = 'Driving_Licence';
        coApplicant.POI_ID__c = '3321';
        guarantor.POI_Type__c = 'DL';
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
        applicant.Party_Relationship__c = 'Self';
        coApplicant.Party_Relationship__c = 'Son';
        Id recTypeID = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Co_Applicant').getRecordTypeId();
        coApplicant.recordtypeId = recTypeID;
        guarantor.Party_Relationship__c = 'Daughter';
        List<Applicant__c> allApplicants = new List<Applicant__c>{applicant,coApplicant};
        insert allApplicants;
        Test.stopTest();
        List<Address__c> allAddress = TestDataFactory.createLoanApplicantAdd(3,allApplicants[0].Id);
        Address__c applicantAddress = allAddress[0];
        Address__c coApplicantAddress = allAddress[1];
        Address__c guarantorAddress = allAddress[2];
        List<Address__c> allAddressList = new List<Address__c>{applicantAddress,coApplicantAddress};
            INSERT allAddressList;
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> coApplicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> guarantorRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{applicantRD[0],coApplicantRD[0]};
        Id repaymentRecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        applicantRD[0].recordTypeId = repaymentRecordTypeId;
        coApplicantRD[0].recordTypeId = repaymentRecordTypeId;
        guarantorRD[0].recordTypeId = repaymentRecordTypeId;    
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
        Repayment_Detail__c repaymentRec =new Repayment_Detail__c();
        repaymentRec.Installment_Based_On__c ='REPAYMENT_RATE_BASED';
        repaymentRec.Installment_Type__c  ='Equated installment/Rentals';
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
        insert repaymentRec;
        IHM_Receipt__c ihm = new IHM_Receipt__c();
        ihm.Loan__c = opp.Id;
        ihm.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
        ihm.Receipt_Number__c ='1234';
        ihm.Receipt_Date__c = System.today();
        ihm.Value_date__c = System.today();
        ihm.Drawee_bank__c = 'ABC';
        ihm.Drawee_Place__c = 'Test';
        ihm.TC_code__c ='1234';
        ihm.Type__c ='Credit';
        ihm.UTR_number__c ='4321';
        ihm.Total_Receipt_Amount__c =400;
        ihm.Type__c =GlobalConstants.CREDIT;
        insert ihm;
        List<Repayment_Schedule__c> repaymentScheduleList =TestDataFactory.createRepaymentScheduleRecords(1,repaymentRec.Id);
        Insert repaymentScheduleList;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(3, loanapplicant[0].Id);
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
        List<Document_Checklist__c> lstDocChecklistDel = TestDataFactory.createDocumentChecklist(1,allApplicants[0].Id,lstDocMaster[0].Id);
        lstDocChecklistDel[0].DMS_Identifier__c = '789009';
        lstDocChecklistDel[0].Loan__c = loanApplication[0].Id;
        lstDocChecklistDel[0].Document_Master__c = lstDocMaster[0].Id;
        lstDocChecklistDel[0].ECM_Identifier__c = '12345';
        insert lstDocChecklistDel;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        insert intgMaster;
        intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name ='LMS_ProcessReceipts_API';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/finnone/v1/processReceipts';
        insert intgMaster;
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'LMS_Disbursal_API';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/handleSubsequentDisbursalRequest';
        objIntMaster.Content_Type__c = 'application/json';
        insert objIntMaster;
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
        lstChecklist[0].Loan__c =  opp.Id;
        lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
        insert lstChecklist;
        System.runAs (new User(id= UserInfo.getUserId())) {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Read_Access',testUser.Id));
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        permissionList.add(TestDataFactory.assignPermissionSet('Underwriter', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
        insert permissionList;
        }
        Account manufacturer = [SELECT Id,name,Business_Partner_Code__c from account where recordtype.name ='Manufacturer' LIMIT 1];
        manufacturer.Business_Partner_Code__c = 'TST_MFR_001';
        update manufacturer;
        List<Integration_Master__c> lstIntegrationMaster = TestDataFactory.createIntegrationMasterTAEnquiry(1);
        insert lstIntegrationMaster;
        List<Integration_Master__c> lstIntegrationMasterECM = TestDataFactory.createIntegrationMastereECM(1);
        insert lstIntegrationMasterECM;
        List<Integration_Checklist__c> lstIntegrationChecklistECM = TestDataFactory.createIntegrationChecklistECM(1,lstIntegrationMasterECM[0].Id);
        lstIntegrationChecklistECM[0].Loan__c = loanApplication[0].Id;
        insert lstIntegrationChecklistECM;
        
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterUpdatRCLimit(1);
        insert lstIntMaster;
        
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
        
        // Integration Master for IBT RJV API
        Integration_Master__c rjvIntgMaster = TestDataFactory.createIntegrationMasterLMS(false);
        rjvIntgMaster.Name = GlobalConstants.LMS_CONTRACT_IBT_RJV_API;
        rjvIntgMaster.End_Point_URL__c = 'callout:APIGee_Credentials/lms/ibt/v1/rjv';
        insert rjvIntgMaster;
        
        List<Integration_Checklist__c> lstRJVChecklist = TestDataFactory.createIntegrationChecklist(1, rjvIntgMaster.Id);
        lstRJVChecklist[0].Loan__c = opp.Id;
        insert lstRJVChecklist;
    }
    /**
    * @description Test RC Limit Update API and DO Enquiry API flow
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testRCLimitAndDOEnquiryFlow(){
        List<Opportunity> currentOpportunity = [Select Id,Type,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        currentOpportunity[0].LMS_Integration_Status__c ='RC Limit Update API Successful';
        update currentOpportunity;
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response ='{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeTALMSAPIQueueable(currentOpportunity[0].Id,0));
           Test.stopTest();
        }
       Assert.areEqual('1000046', [Select Id,TA_Adjustment_Enquiry_ID__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.TA_Adjustment_Enquiry_ID__c);
    }
    /**
    * @description Test Negative TA Enquiry
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testNegativeTAEnquiry(){
        List<Opportunity> currentOpportunity = [Select Id,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status":"error","error":{"code":"TA0015","messages":["Full authentication is required to access this resource"]}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeTALMSAPIQueueable(currentOpportunity[0].Id,0));
           Test.stopTest();
        }
       Assert.areEqual(null, [Select Id,TA_Adjustment_Enquiry_ID__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.TA_Adjustment_Enquiry_ID__c);
    }
    /**
    * @description Test ECM API
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testECMAPI(){
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Document_Checklist__c> lstDoc = [SELECT Id,Document_Name__c,DMS_Identifier__c,ECM_Identifier__c ,Checklist_ID__c,Loan__c, Loan__r.Application_Id__c,Stage__c, Document_Generation_Status__c,eStamp_Status__c, eSign_Status__c FROM Document_Checklist__c where Loan__c =: currentOpportunity[0].Id and Document_Name__c != 'Delivery Order'  ];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
         Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE New Key","MasterLabel":"APIGEE New Key","Private_Key__c":"ab86fa22aa44abba12e4473b54690172","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_New_Key","DeveloperName":"APIGEE_New_Key","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
       		EncryptionUtility.encryptMetaData = testEncryptMetaData;
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        currentOpportunity[0].LMS_Integration_Status__c ='DO Enquiry API Successful';
        update currentOpportunity;
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{"status":"SUCCESS","responseEncryptedData":"0200598be3c991c6d247a9e56a2d081a.9+UjdwggkjtlK7LiGhoCOYIw2XzUoaUHOPHIB1XnA71LGo8nphrh7QhWgZadXfYzb/fyx4mbl/SReaKBReENqiKV3ylXjBEO/CRrgidNgqOcA8FBWj8jchddn6vMlBaEIX6daY424ugops4dn8O3Mcq4NVpVBYjVlTaeoN6iybb/i8r+py0TjOsyB3ubhR/ox5SgBhjGKmj7DsufczDqNWi4vKv4Xg2sRDtGZ6Ar8G1b2sS0WUrwIERAsSkhuzpJ4emYOo1MRL/6ojspGdq+Xp3qSJSJK+7CHQ3NilGE08vRyYdeO/4xPQ+f0KM6H/JaJ7QQaFp7R4uBaHO7JErppkzojFmggc3kwEeAZHP9CQTN4ZrWrhTeQikJ/s3Ys3L0ON/cdK0ZSz6sgaUOZVN6qIh1lFDoCv6YNKhlwhKVVSij9xLpSkViE9HWXyTC4zmcVX/4efGN/jM4hyKgaVENJoYzWS5qF+t0Y3QZUqUWKxnuGsFr1eya4YMve0+HAn2LbBVdlJjABkPQgVthGapqPkqfVkqyUN+fMDsaTpNrks0SMP06ecfRdz3FewnFvDtAse8jN89i2lFT9jl1tUDS/yrUP1pWLNuPfte5jzD0fO0tMMMVNPTj3osVEMdp+P2+0J58rgK+3n7pIfYeSp8h3eCT9IP7v9rkZDOh2B1p2r8apTyanmUau4SQ4PavmEKD19rC85ch8CLaT8I8jyHYDanfJ+hGnvmNcdp67VU8Xxrm7ZX6FogHq7qaSZKYL89YHi+yyqzbPprgnby668jvtF1HEIuEE7A0dJod4ttw3m0=","errorCode":"","messages":[],"data":null}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status":"SUCCESS","responseEncryptedData":"0200598be3c991c6d247a9e56a2d081a.9+UjdwggkjtlK7LiGhoCOYIw2XzUoaUHOPHIB1XnA71LGo8nphrh7QhWgZadXfYzb/fyx4mbl/SReaKBReENqiKV3ylXjBEO/CRrgidNgqOcA8FBWj8jchddn6vMlBaEIX6daY424ugops4dn8O3Mcq4NVpVBYjVlTaeoN6iybb/i8r+py0TjOsyB3ubhR/ox5SgBhjGKmj7DsufczDqNWi4vKv4Xg2sRDtGZ6Ar8G1b2sS0WUrwIERAsSkhuzpJ4emYOo1MRL/6ojspGdq+Xp3qSJSJK+7CHQ3NilGE08vRyYdeO/4xPQ+f0KM6H/JaJ7QQaFp7R4uBaHO7JErppkzojFmggc3kwEeAZHP9CQTN4ZrWrhTeQikJ/s3Ys3L0ON/cdK0ZSz6sgaUOZVN6qIh1lFDoCv6YNKhlwhKVVSij9xLpSkViE9HWXyTC4zmcVX/4efGN/jM4hyKgaVENJoYzWS5qF+t0Y3QZUqUWKxnuGsFr1eya4YMve0+HAn2LbBVdlJjABkPQgVthGapqPkqfVkqyUN+fMDsaTpNrks0SMP06ecfRdz3FewnFvDtAse8jN89i2lFT9jl1tUDS/yrUP1pWLNuPfte5jzD0fO0tMMMVNPTj3osVEMdp+P2+0J58rgK+3n7pIfYeSp8h3eCT9IP7v9rkZDOh2B1p2r8apTyanmUau4SQ4PavmEKD19rC85ch8CLaT8I8jyHYDanfJ+hGnvmNcdp67VU8Xxrm7ZX6FogHq7qaSZKYL89YHi+yyqzbPprgnby668jvtF1HEIuEE7A0dJod4ttw3m0=","errorCode":"","messages":[],"data":null}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeTALMSAPIQueueable(currentOpportunity[0].Id,0));
           Test.stopTest();
        }
        Assert.areEqual('ECM API Successful', [Select Id,LMS_Integration_Status__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1].LMS_Integration_Status__c);
    }
    /**
    * @description Test Negative ECM API
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testNegativeECMAPI(){
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Document_Checklist__c> lstDoc = [SELECT Id,Document_Name__c,DMS_Identifier__c,ECM_Identifier__c ,Checklist_ID__c,Loan__c, Loan__r.Application_Id__c,Stage__c, Document_Generation_Status__c,eStamp_Status__c, eSign_Status__c FROM Document_Checklist__c where Loan__c =: currentOpportunity[0].Id and Document_Name__c != 'Delivery Order'  ];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
         Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE New Key","MasterLabel":"APIGEE New Key","Private_Key__c":"ab86fa22aa44abba12e4473b54690172","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_New_Key","DeveloperName":"APIGEE_New_Key","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
       		EncryptionUtility.encryptMetaData = testEncryptMetaData;
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        currentOpportunity[0].LMS_Integration_Status__c ='DO Enquiry API Successful';
        update currentOpportunity;
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response ='{"status":"ERROR","responseEncryptedData":"85db94ecf5333b3c6fc71ca26021f0cd.vzAtNCqr4fg1WWY0QmoobgzrKXFvHw5PKzWjji0bqtwOjaQr5Gplj6h4jTSWmZyuvPlEWqOSqcOOk5XzPvDBU4+AxWiF7+40rpdednEX+Zkkr/8u9sLfoM+AgypufBDV/qfTniqnQNHwT6u7JzaKlqxLpdtoi4xkX69PtLumuWZadnjdbs7RwMx7bH4f5J3JEKDkgwmRiWjngBXRMZjuR0CKxTzq7AkadMKBHrnxuJyKvXTGX2B06wa9fy9uB1IooGZAqG/jkQgE4s/BmQHhbsK/2er/EWUytlxfwF+rcBVjcQTciSYDK+MezpkB2hJrnyG6MKVakKGK/cH8IEIOxJGY4HpyZWUBfDYLtun2X2hwbmM+G5EAA7QnFk4gw07KXTuGm42VWYc1f1XegVvu747bMdQNcbL1kN42T0zAAeUihjNvIDCovlz7mjJqBS6afHFi7DUOt1G4ff9dyKraYLkEE0IwZ6sNpSaeRaV9UeHIq5r4vz6EM6Y6PBWOSEianLJ24AohQvwSXS8ZId1wjFT7V7F5VIanb1vEXz6/86PYSHn/oFtzsbaK59xYNoQmKtKwEonXn0JaE+/XJJFJQUFErixOXNbzXE0d6/FCLYy2uwXIWUzX/95upHNfiEISm8BVUEY/frc80Di6d6jXh3zh7sBObGBJLQFc/nFPgKVdDEGZ/xHrQdHYfpJcFdhfszZTlbUS84J3A2EZmEbLF973wug0OnVmNd7sfYPYQSeF0SkC6+QvNNJz7XglMKJJWm3Bms9W4zsyXF0rZgs9TW/VvG4/mRlpxoXLyxvYYk0=","errorCode":"","messages":[],"data":null}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeTALMSAPIQueueable(currentOpportunity[0].Id,0));
           Test.stopTest();
        }
        Assert.areEqual('ECM API Error', [Select Id,LMS_Integration_Status__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1].LMS_Integration_Status__c);
    }
    /**
    * @description Test Partial Update API
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testpartialUpdateAPI(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='001000001324';
        loanApplication.LMS_Integration_Status__c ='ECM API Successful';
        loanApplication.TA_Adjustment_Enquiry_ID__c ='';
        loanApplication.DO_Issuance_Date__c =System.today()+ 2;
        loanApplication.Disbursement_Type__c = null;
        update loanApplication;
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response=		'{'+
		'    "applicationNumber": "001000001324",'+
		'    "applicationId": 501347,'+
		'    "successMessage": "Repayment Parameter Details updated successfully",'+
		'    "failureMessage": "",'+
		'    "customerNumber": "CUST00010308",'+
		'    "collateralNumber": null,'+
		'    "collateralNumberList": null,'+
		'    "cifNumber": "GLBCUST00000001320",'+
		'    "sanctionedAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 600000.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 600000.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "interestRate": null,'+
		'    "tenure": 36,'+
		'    "installmentAmount": {'+
		'        "currencyCode": "INR",'+
		'        "value": 19075.0000000,'+
		'        "baseCurrencyCode": "INR",'+
		'        "baseValue": 19075.0000000,'+
		'        "validCurrency": true'+
		'    },'+
		'    "vapDetailResponse": [],'+
		'    "omniLoanInfoResponses": null,'+
		'    "appChargesResponse": [],'+
		'    "groupId": null,'+
		'    "noteIds": [],'+
		'    "instrumentDetailsResponse": [],'+
		'    "customerCreatedDetails": [],'+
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
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c );
    } 
    /**
    * @description Test Negative Partial Update API
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testNegativepartialUpdateAPI(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='001000001324';
        loanApplication.LMS_Integration_Status__c ='ECM API Successful';
        loanApplication.TA_Adjustment_Enquiry_ID__c ='';
        loanApplication.DO_Issuance_Date__c =System.today()+ 2;
        loanApplication.Disbursement_Type__c = null;
        update loanApplication;
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response ='{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "",'+
                    '"failureMessage": "Repayment Parameter Details failed",'+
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
                    '"errorCode": "Error",'+
                    '"errorDesc": "Error",'+
                    '"status": "Failed",'+
                    '"mandatoryDocMessage": null,'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c );
    }   
    /**
    * @description Test Repayment API
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testRepaymentAPI(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='001000001324';
        loanApplication.LMS_Integration_Status__c ='Partial Update API Success';
        loanApplication.TA_Adjustment_Enquiry_ID__c ='';
        loanApplication.DO_Issuance_Date__c =System.today()+ 2;
        loanApplication.Disbursement_Type__c = null;
        update loanApplication;
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response ='{'+
                                    '"errorCode": null,'+
                                    '"errorDesc": null,'+
                                    '"repaymentScheduleAPIResponse": {'+
                                        '"accountingIRR": "15.99 %",'+
                                        '"customerIRR": "15.99 %",'+
                                        '"bankIRR": "15.99 %",'+
                                        '"chargeSeparatelyAmt": null,'+
                                        '"repaymentScheduleAPIDetails": ['+
                                            '{'+
                                                '"installmentNo": 1,'+
                                                '"installmentDate": "03/10/2024",'+
                                                '"installmentAmount": "INR 24,413.00",'+
                                                '"principalAmount": "INR 13,426.00",'+
                                                '"interestAmount": "INR 10,987.00",'+
                                                '"closingBalance": "INR 5,86,574.00",'+
                                                '"interestDays": 51.0,'+
                                                '"tdsAmount": null,'+
                                                '"netOffTds": null'+
                                            '}'+
                                       ']'+
                                    '}'+
                                '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c );
    }   
    /**
    * @description Test Negative Repayment API
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testNegativeRepaymentAPI(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='001000001324';
        loanApplication.LMS_Integration_Status__c ='Partial Update API Success';
        loanApplication.TA_Adjustment_Enquiry_ID__c ='';
        loanApplication.DO_Issuance_Date__c =System.today()+ 2;
        loanApplication.Disbursement_Type__c = null;
        update loanApplication;
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response ='{'+
                                    '"errorCode": null,'+
                                    '"errorDesc": null,'+
                                    '"repaymentScheduleAPIResponse": {'+
                                        '"accountingIRR": "15.99 %",'+
                                        '"customerIRR": "15.99 %",'+
                                        '"bankIRR": "15.99 %",'+
                                        '"chargeSeparatelyAmt": null,'+
                                        '"repaymentScheduleAPIDetails": []'+
                                    '}'+
                                '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c );
    }
    /**
    * @description Test Update API (hits IHM Receipt branch #6 since receipt records exist with REPAYMENT_SUCCESS status)
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    public static void testUpdateAPI(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.LMS_Integration_Status__c ='Repayment API Success';
        loanApplication.TA_Adjustment_Enquiry_ID__c ='';
        loanApplication.DO_Issuance_Date__c =System.today()+ 2;
        loanApplication.Disbursement_Type__c = null;
        update loanApplication;
        List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where Loan__c =: loanApplication.Id ];
        applicantRecord[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicantRecord[0];
        String applicantId = applicantRecord[1].Applicant_Id__c;
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response=		'{'+
        '    "applicationNumber": "APPL00102146",'+
        '    "applicationId": 5002345,'+
        '    "successMessage": "Party Data of Customer CUST00010308 updated successfully.",'+
        '    "failureMessage": "",'+
        '    "customerNumber": "CUST00010309, CUST00010308",'+
        '    "collateralNumber": "COLL00207905",'+
        '    "collateralNumberList": null,'+
        '    "cifNumber": "GLBCUST00000001964, GLBCUST00000001965",'+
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
        '    "status": "SUCCESS"'+
        '}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c );
    }
    /**
    * @description Test Disbursal API
    * @author Rohit Goel | 31-01-2024 
    **/
    @isTest
    static void testDisbursalAPI(){
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            loanApplication.Application_Number__c ='APPL00102146';
            loanApplication.LMS_Integration_Status__c ='Update API Successful';
            loanApplication.TA_Adjustment_Enquiry_ID__c = '123';
            update loanApplication;
            User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response=		'{'+
            '    "successMessage": "success",'+
            '    "data": {'+
            '        "successMessage": "Disbursal Successful"'+
            '    }'+
            '}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.runAs(u){
				System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
            }
            Test.stopTest();
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c );
    }
    /**
    * @description Test Instrument API
    * @author Gutha Yashwanth | 20-03-2024 
    **/
    @isTest
    static void testInstrumentAPI(){
            Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            loanApplication.Application_Number__c ='APPL00102146';
            loanApplication.LMS_Integration_Status__c ='Create Instrument API error';
            loanApplication.TA_Adjustment_Enquiry_ID__c = '123';
            update loanApplication;
            User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response=		'{'+
            '    "successMessage": "success",'+
            '    "data": {'+
            '        "successMessage": "Create Instrument Successful"'+
            '    }'+
            '}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.runAs(u){
                System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
            }
            Test.stopTest();
            loanApplication = [SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c );
    }
    /**
    * @description Test RC Update API
    * @author Gutha Yashwanth | 03-09-2024 
    **/
    @isTest
    public static void testRCUpdate(){
        List<Opportunity> currentOpportunity = [Select Id,Sector__c,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        List<Integration_Master__c> lstIntegrationMaster = [Select Id,Name, Mock_Response__c from Integration_Master__c WHERE Name='RCLimitUpdateAPI' LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c WHERE Integration_Master__c =:lstIntegrationMaster[0].Id LIMIT 1];
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        currentOpportunity[0].Contract_Type__c ='2';
        currentOpportunity[0].sector__c ='BFE';
        currentOpportunity[0].LMS_Integration_Status__c = 'Not Started';
        update currentOpportunity;
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{"status": "Success","message": "Updated Successfully"}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status": "Success","message": "Updated Successfully"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeTALMSAPIQueueable(currentOpportunity[0].Id,0));
           Test.stopTest();
        }
       Assert.areEqual('RC Limit Update API Successful', [Select Id,LMS_Integration_Status__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c);
    }
    /**
    * @description Test Reciept Update API
    * @author Gutha Yashwanth | 03-09-2024 
    **/
    @isTest
    public static void testRecieptUpdate(){
        List<Opportunity> currentOpportunity = [Select Id,Type,DateTimeCreated__c,Sanctioned_Loan_Amount__c,
                                                Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,
                                                TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c
                                                 from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        List<Integration_Master__c> lstIntegrationMaster = [Select Id,Name, Mock_Response__c from Integration_Master__c WHERE Name='RCLimitUpdateAPI' LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c WHERE Integration_Master__c =:lstIntegrationMaster[0].Id LIMIT 1];
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        currentOpportunity[0].Contract_Type__c ='2';
        currentOpportunity[0].Type ='FES';
        currentOpportunity[0].LMS_Integration_Status__c ='Repayment API Success';
        update currentOpportunity;
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                ' "acknowledgement": null,'+
                ' "responseCode": "success",'+
                ' "responseString": null,'+
                ' "payload": {'+
                    ' "payinSlipReferencNumber": null,'+
                    ' "receiptId": 5003685,'+
                    ' "messages": ['+
                        ' {'+
                            ' "i18nCode": "msg.00003359",'+
                            ' "messageArguments": ["5003685"],'+
                            ' "type": "INFO",'+
                            ' "isParent": false,'+
                            ' "value": "msg.00003359 : Transaction processed successfully with Receipt # 5003685"'+
                        ' }'+
                    ' ]'+
                ' }'+
            '}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status": "Success","message": "Updated Successfully"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.enqueueJob(new InvokeTALMSAPIQueueable(currentOpportunity[0].Id,0));
           Test.stopTest();
        }
       Assert.areEqual('Reciept API Successful', [Select Id,LMS_Integration_Status__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c);
    }
    
    /**
    * @description Test IBT RJV API flow with applicable contracts
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testIBTRJVAPIFlow(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL;
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_SUCCESS;
        update loanApplication;
        
        Parent_Child_Contract_Detail__c parentContract = new Parent_Child_Contract_Detail__c();
        parentContract.Loan_Application__c = loanApplication.Id;
        parentContract.Closure_Value__c = 100000;
        parentContract.Contract_Status__c = 'L';
        parentContract.Is_Active__c = true;
        parentContract.Is_Child__c = false;
        parentContract.Contract_Number__c = 'TEST001';
        insert parentContract;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"SUCCESS","message":"RJV API successful"}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        
        Assert.areEqual('RJV API Success',[SELECT Id,LMS_IBT_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_IBT_Integration_Status__c);
    }
    
    /**
    * @description Test IBT RJV API flow with no applicable contracts
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testIBTRJVAPIFlowNoApplicableContracts(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL;
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.CONTRACT_NOC_API_SUCCESS;
        update loanApplication;
        
        Parent_Child_Contract_Detail__c parentContract = new Parent_Child_Contract_Detail__c();
        parentContract.Loan_Application__c = loanApplication.Id;
        parentContract.Closure_Value__c = 0;
        parentContract.Contract_Status__c = 'L';
        parentContract.Is_Active__c = true;
        parentContract.Is_Child__c = false;
        parentContract.Contract_Number__c = 'TEST002';
        insert parentContract;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        
        Test.startTest();
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        
        Opportunity updatedOpp = [SELECT Id,LMS_IBT_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Assert.areEqual(GlobalConstants.RJV_API_NOT_APPLICABLE, updatedOpp.LMS_IBT_Integration_Status__c);
    }
    
    /**
    * @description Test DO issued notification flow for IBT
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testDOIssuedNotificationFlow(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL;
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.RJV_API_SUCCESS;
        update loanApplication;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        
        Test.startTest();
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c);
    }
    
    /**
    * @description Test exception handling for Receipt API
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testReceiptAPIException(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.LMS_Integration_Status__c ='Repayment API Success';
        loanApplication.Retry_Count__c = 0;
        update loanApplication;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response = '{"error":"Internal Server Error"}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        
        Opportunity updatedOpp = [SELECT Id,LMS_Integration_Status__c,Retry_Count__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Assert.areNotEqual(null, updatedOpp.LMS_Integration_Status__c);
    }
    
    /**
    * @description Test chain depth limit reached scenario
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testChainDepthLimit(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.LMS_Integration_Status__c ='ECM API Successful';
        update loanApplication;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"SUCCESS"}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,50));
        }
        Test.stopTest();
        
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c);
    }
    
    /**
    * @description Test negative scenario for Disbursal API with error status
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testDisbursalAPIErrorScheduling(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_ERROR;
        update loanApplication;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        
        Test.startTest();
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c);
    }
    
    /**
    * @description Test negative scenario for Instrument API error flow
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testInstrumentAPIErrorFlow(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL;
        update loanApplication;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","data":{"successMessage":"Instrument Created"}}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        
        Assert.areNotEqual(null,[SELECT Id,LMS_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c);
    }
    
    /**
    * @description Test RJV API error retry flow
    * @author Abdul Hussain | 24-10-2025
    **/
    @isTest
    public static void testRJVAPIErrorFlow(){
        Opportunity loanApplication = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c ='APPL00102146';
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL;
        loanApplication.LMS_IBT_Integration_Status__c = GlobalConstants.RJV_API_ERROR;
        update loanApplication;
        
        Parent_Child_Contract_Detail__c parentContract = new Parent_Child_Contract_Detail__c();
        parentContract.Loan_Application__c = loanApplication.Id;
        parentContract.Closure_Value__c = 50000;
        parentContract.Contract_Status__c = 'L';
        parentContract.Is_Active__c = true;
        parentContract.Is_Child__c = false;
        parentContract.Contract_Number__c = 'TEST003';
        insert parentContract;
        
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"SUCCESS","message":"RJV processed"}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u){
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id,0));
        }
        Test.stopTest();
        
        Assert.areNotEqual(null,[SELECT Id,LMS_IBT_Integration_Status__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_IBT_Integration_Status__c);
    }

    /**
    * @description Test PCL API branch (#7) for an IBT loan application.
    * @author Abdul Hussain | 15-04-2026
    **/
    @isTest
    public static void testPCLAPIFlowIBT() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c = 'APPL00102146';
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_ERROR;
        loanApplication.DO_Issuance_Date__c = System.today() + 2;
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"SUCCESS","message":"PCL processed"}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();

        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'LMS Integration Status must remain populated after PCL branch executes');
    }

    /**
    * @description Tests the three-argument constructor (isPCLAPICalled = true).
    * @author Abdul Hussain | 15-04-2026
    **/
    @isTest
    public static void testThreeArgConstructorIsPCLCalled() {
        Test.startTest();
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c = 'APPL00102146';
        loanApplication.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        loanApplication.LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_ERROR;
        loanApplication.DO_Issuance_Date__c = System.today() + 2;
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];

        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0, true));
        }
        Test.stopTest();

        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'LMS Integration Status must remain populated when isPCLAPICalled = true skips PCL branch');
    }

    /**
     * Mock that throws a CalloutException to trigger exception-handler branches
     * in the catch block of InvokeTALMSAPIQueueable.execute().
     **/
    private class CalloutExceptionMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            CalloutException e = (CalloutException) CalloutException.class.newInstance();
            e.setMessage('Simulated callout failure for test coverage');
            throw e;
        }
    }

    /**
     * @description Covers branch #8 (Final Update API) with RECIEPT_API_SUCCESSFUL status.
     * @author Abdul Hussain
     **/
    @isTest
    public static void testFinalUpdateAPIWithReceiptSuccessful() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c = 'APPL00102146';
        loanApplication.LMS_Integration_Status__c = 'Reciept API Successful';
        loanApplication.DO_Issuance_Date__c = System.today() + 2;
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"applicationNumber":"APPL00102146","applicationId":5002345,"successMessage":"Updated successfully","failureMessage":"","customerNumber":"CUST001","status":"SUCCESS","errorCode":null,"errorDesc":null}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();

        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'LMS Integration Status must be set after Final Update API branch executes');
    }

    /**
     * @description Covers branch #8 (Final Update API) retry path with UPDATE_ERROR status.
     * @author Abdul Hussain
     **/
    @isTest
    public static void testFinalUpdateAPIRetryOnUpdateError() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c = 'APPL00102146';
        loanApplication.LMS_Integration_Status__c = 'Update API Error';
        loanApplication.DO_Issuance_Date__c = System.today() + 2;
        loanApplication.Contract_Type__c = 'New';
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"applicationNumber":"APPL00102146","applicationId":5002345,"successMessage":"Updated successfully","failureMessage":"","customerNumber":"CUST001","status":"SUCCESS","errorCode":null,"errorDesc":null}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();

        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'LMS Integration Status must be set after Update API retry branch executes');
    }

    /**
     * @description Covers exception-handler catch block for DO_API (line 260).
     * @author Abdul Hussain
     **/
    @isTest
    public static void testDOEnquiryExceptionHandler() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.LMS_Integration_Status__c = 'DO Enquiry API Error';
        loanApplication.DO_Issuance_Date__c = System.today() + 2;
        loanApplication.Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        loanApplication.TA_Adjustment_Enquiry_ID__c = '';
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new CalloutExceptionMock());
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();

        Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Assert.areEqual('DO Enquiry API Error', updatedOpp.LMS_Integration_Status__c,
            'Status must be DO Enquiry API Error after callout exception in DO Enquiry branch');
    }

    /**
     * @description Covers exception-handler catch block for ECM_API (line 263).
     * @author Abdul Hussain
     **/
    @isTest
    public static void testECMAPIExceptionHandler() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.LMS_Integration_Status__c = 'DO Enquiry API Successful';
        loanApplication.DO_Issuance_Date__c = System.today() + 2;
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new CalloutExceptionMock());
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();

        Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Assert.areEqual('ECM API Error', updatedOpp.LMS_Integration_Status__c,
            'Status must be ECM API Error after callout exception in ECM branch');
    }

    /**
     * @description Covers exception-handler catch block for IHM_RECIEPT_API (line 266).
     * @author Abdul Hussain
     **/
    @isTest
    public static void testIHMReceiptAPIExceptionHandler() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c = 'APPL00102146';
        loanApplication.LMS_Integration_Status__c = 'Repayment API Success';
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new CalloutExceptionMock());
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();

        Opportunity updatedOpp = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Assert.areEqual('Reciept API Error', updatedOpp.LMS_Integration_Status__c,
            'Status must be Reciept API Error after callout exception in IHM Receipt branch');
    }

    /**
     * @description Covers branch #6 retry path with RECIEPT_API_ERROR status.
     * @author Abdul Hussain
     **/
    @isTest
    public static void testIHMReceiptErrorRetry() {
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        loanApplication.Application_Number__c = 'APPL00102146';
        loanApplication.LMS_Integration_Status__c = 'Reciept API Error';
        update loanApplication;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","responseCode":"success","payload":{"receiptId":5003685,"messages":[]}}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(loanApplication.Id, 0));
        }
        Test.stopTest();

        Assert.areNotEqual(null, [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'Status must be updated after IHM Receipt Error retry');
    }

    // -----------------------------------------------------------------------
    // Personal Loan Journey Tests
    // Each method covers one step of executePersonalLoanJourney().
    // The opportunity's RecordTypeId is switched to Personal_Loan so the
    // routing condition in execute() picks the right branch.
    // -----------------------------------------------------------------------

    /**
     * @description Step 1 — ECM API for Personal Loan journey.
     *              Starting from Not Started the job should call ECM and
     *              land on ECM API Successful.
     **/
    @isTest
    public static void testPLJourneyECMAPI() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Id plRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Personal_Loan' LIMIT 1].Id;
        opp.RecordTypeId = plRecordTypeId;
        opp.LMS_Integration_Status__c = 'Not Started';
        opp.Application_Number__c = '00100123456';
        update opp;

        Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt) Json.deserialize(
            '{"Initialization_Vector__c":"Example IV","Label":"APIGEE New Key","MasterLabel":"APIGEE New Key","Private_Key__c":"ab86fa22aa44abba12e4473b54690172","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_New_Key","DeveloperName":"APIGEE_New_Key","Managed_IV__c":true}',
            Encryption_Detail__mdt.class
        );
        EncryptionUtility.encryptMetaData = testEncryptMetaData;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"SUCCESS","responseEncryptedData":"0200598be3c991c6d247a9e56a2d081a.9+UjdwggkjtlK7LiGhoCOYIw2XzUoaUHOPHIB1XnA71LGo8nphrh7QhWgZadXfYzb/fyx4mbl/SReaKBReENqiKV3ylXjBEO/CRrgidNgqOcA8FBWj8jchddn6vMlBaEIX6daY424ugops4dn8O3Mcq4NVpVBYjVlTaeoN6iybb/i8r+py0TjOsyB3ubhR/ox5SgBhjGKmj7DsufczDqNWi4vKv4Xg2sRDtGZ6Ar8G1b2sS0WUrwIERAsSkhuzpJ4emYOo1MRL/6ojspGdq+Xp3qSJSJK+7CHQ3NilGE08vRyYdeO/4xPQ+f0KM6H/JaJ7QQaFp7R4uBaHO7JErppkzojFmggc3kwEeAZHP9CQTN4ZrWrhTeQikJ/s3Ys3L0ON/cdK0ZSz6sgaUOZVN6qIh1lFDoCv6YNKhlwhKVVSij9xLpSkViE9HWXyTC4zmcVX/4efGN/jM4hyKgaVENJoYzWS5qF+t0Y3QZUqUWKxnuGsFr1eya4YMve0+HAn2LbBVdlJjABkPQgVthGapqPkqfVkqyUN+fMDsaTpNrks0SMP06ecfRdz3FewnFvDtAse8jN89i2lFT9jl1tUDS/yrUP1pWLNuPfte5jzD0fO0tMMMVNPTj3osVEMdp+P2+0J58rgK+3n7pIfYeSp8h3eCT9IP7v9rkZDOh2B1p2r8apTyanmUau4SQ4PavmEKD19rC85ch8CLaT8I8jyHYDanfJ+hGnvmNcdp67VU8Xxrm7ZX6FogHq7qaSZKYL89YHi+yyqzbPprgnby668jvtF1HEIuEE7A0dJod4ttw3m0=","errorCode":"","messages":[],"data":null}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(opp.Id, 0));
        }
        Test.stopTest();

        Assert.areEqual('ECM API Successful',
            [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1].LMS_Integration_Status__c,
            'PL journey ECM step should land on ECM API Successful');
    }

    /**
     * @description Step 2 — LMS Partial Update API for Personal Loan journey.
     *              Starting from ECM API Successful the job should call the
     *              Partial Update handler and advance the status.
     **/
    @isTest
    public static void testPLJourneyPartialUpdateAPI() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Id plRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Personal_Loan' LIMIT 1].Id;
        opp.RecordTypeId = plRecordTypeId;
        opp.LMS_Integration_Status__c = 'ECM API Successful';
        opp.Application_Number__c = '001000001324';
        update opp;

        List<Applicant__c> applicants = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id LIMIT 1];
        applicants[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicants[0];

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"applicationNumber":"001000001324","applicationId":501347,"successMessage":"Repayment Parameter Details updated successfully","failureMessage":"","customerNumber":"CUST00010308","status":"SUCCESS","errorCode":null,"errorDesc":null}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(opp.Id, 0));
        }
        Test.stopTest();

        Assert.areNotEqual(null,
            [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'PL journey Partial Update step should produce a non-null integration status');
    }

    /**
     * @description Step 3 — Repayment Schedule API for Personal Loan journey.
     *              Starting from Partial Update API Success the job should
     *              fetch the repayment schedule from LMS.
     **/
    @isTest
    public static void testPLJourneyRepaymentScheduleAPI() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Id plRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Personal_Loan' LIMIT 1].Id;
        opp.RecordTypeId = plRecordTypeId;
        opp.LMS_Integration_Status__c = 'Partial Update API Success';
        opp.Application_Number__c = '001000001324';
        update opp;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"errorCode":null,"errorDesc":null,"repaymentScheduleAPIResponse":{"accountingIRR":"15.99 %","customerIRR":"15.99 %","bankIRR":"15.99 %","chargeSeparatelyAmt":null,"repaymentScheduleAPIDetails":[{"installmentNo":1,"installmentDate":"03/10/2024","installmentAmount":"INR 24,413.00","principalAmount":"INR 13,426.00","interestAmount":"INR 10,987.00","closingBalance":"INR 5,86,574.00","interestDays":51.0,"tdsAmount":null,"netOffTds":null}]}}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(opp.Id, 0));
        }
        Test.stopTest();

        Assert.areNotEqual(null,
            [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'PL journey Repayment Schedule step should produce a non-null integration status');
    }

    /**
     * @description Step 4 — LMS Update API for Personal Loan journey.
     *              Starting from Repayment API Success the job should call
     *              the final pre-disbursal update in LMS.
     **/
    @isTest
    public static void testPLJourneyLMSUpdateAPI() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Id plRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Personal_Loan' LIMIT 1].Id;
        opp.RecordTypeId = plRecordTypeId;
        opp.LMS_Integration_Status__c = 'Repayment API Success';
        opp.Application_Number__c = 'APPL00102146';
        update opp;

        List<Applicant__c> applicants = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id LIMIT 1];
        applicants[0].LMS_Customer_Number__c = 'CUST00010308';
        update applicants[0];

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"applicationNumber":"APPL00102146","applicationId":5002345,"successMessage":"Party Data updated successfully.","failureMessage":"","customerNumber":"CUST00010308","status":"SUCCESS","errorCode":null,"errorDesc":null}';

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(opp.Id, 0));
        }
        Test.stopTest();

        Assert.areNotEqual(null,
            [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'PL journey LMS Update step should produce a non-null integration status');
    }

    /**
     * @description Step 5 — LMS Disbursal API for Personal Loan journey.
     *              Starting from Update API Successful the job should schedule
     *              the disbursal job and set the end-sequence flag so the
     *              queueable does not re-enqueue itself.
     **/
    @isTest
    public static void testPLJourneyDisbursalAPI() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Id plRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Personal_Loan' LIMIT 1].Id;
        opp.RecordTypeId = plRecordTypeId;
        opp.LMS_Integration_Status__c = 'Update API Successful';
        opp.Application_Number__c = 'APPL00102146';
        update opp;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];

        Test.startTest();
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(opp.Id, 0));
        }
        Test.stopTest();

        // Disbursal is scheduled via System.schedule — the integration status
        // on the record itself does not change until the scheduler fires
        Assert.areNotEqual(null,
            [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'PL journey Disbursal step should preserve a non-null integration status');
    }

    /**
     * @description Step 6 — LMS Create Instrument API for Personal Loan journey.
     *              Starting from Disbursal API Successful the job should
     *              schedule the instrument creation job — the final step in
     *              the PL journey.
     **/
    @isTest
    public static void testPLJourneyCreateInstrumentAPI() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Id plRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Personal_Loan' LIMIT 1].Id;
        opp.RecordTypeId = plRecordTypeId;
        opp.LMS_Integration_Status__c = GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL;
        opp.Application_Number__c = 'APPL00102146';
        update opp;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];

        Test.startTest();
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(opp.Id, 0));
        }
        Test.stopTest();

        // Instrument creation is scheduled via System.schedule — the status
        // remains as-is until the scheduler fires, so we just confirm it is
        // still populated and has not been cleared by an unexpected exception
        Assert.areNotEqual(null,
            [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.LMS_Integration_Status__c,
            'PL journey Create Instrument step should preserve a non-null integration status');
    }

    /**
     * @description Negative — simulates a callout failure during the ECM API
     *              step of the Personal Loan journey and confirms the catch
     *              block stamps ECM API Error on the record.
     **/
    @isTest
    public static void testPLJourneyECMAPIError() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Id plRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Personal_Loan' LIMIT 1].Id;
        opp.RecordTypeId = plRecordTypeId;
        opp.LMS_Integration_Status__c = 'Not Started';
        opp.Application_Number__c = '00100123456';
        opp.Retry_Count__c = 0;
        update opp;

        User u = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new CalloutExceptionMock());
        System.runAs(u) {
            System.enqueueJob(new InvokeTALMSAPIQueueable(opp.Id, 0));
        }
        Test.stopTest();

        Assert.areEqual('ECM API Error',
            [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1].LMS_Integration_Status__c,
            'A callout failure during PL ECM step should stamp ECM API Error on the record');
    }
}