/**
** @author        Sayalee Kulkarni
** @date          06/12/2023
** @description   Test class for CombinedDocumentIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      06/12/2023     UDBTEY-4625      Initial Version
*/
@isTest
public class CombinedDocumentIntegrationHandlerTest {
    /**
	* @description Test setup method
	* @author Sayalee Kulkarni | 06/12/2023 
	**/
    @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        branchList[0].Branch_City__c = 'Pune';
        branchList[0].Branch_Code__c = '087';
        branchList[0].Branch_Pincode__c  = '444303';
        branchList[0].Branch_ID__c = '2345';
        branchList[0].Name = 'XYZ';
        insert branchList;
        List<Zip_Code__c> branchZipCodes = TestDataFactory.createZipCode(1);
        branchZipCodes[0].Area_Code__c = branchList[0].Branch_City__c;
        branchZipCodes[0].Area_Description__c = 'Pune Area Description';
        insert branchZipCodes;
        Test.startTest();
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Sector__c = 'BAU';
        opp.MMFSL_Executive_Name__c = 'PQR';
        opp.BE_Code__c = '123';
        opp.EMI_Frequency__c = '2';
        opp.Repayment_Mode__c = 'Cash'; 
        opp.DateTimeCreated__c = System.today();
        opp.Loan_Sanction_Date__c = Date.today();
        opp.Margin_Amount__c = 233.49;
        opp.Application_Number__c = '2345'; 
        Insert opp;
        
        Schema.DescribeSObjectResult recordTypes = Applicant__c.SObjectType.getDescribe();
        Map<String,Id> applicantRecordTypes = new Map<String,Id>();
        
        for(Schema.RecordTypeInfo recordType : recordTypes.getRecordTypeInfos()){
            applicantRecordTypes.put(recordType.getName(),recordType.getRecordTypeId());
        }
        
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(5,opp.Id);
        Applicant__c applicant  = loanapplicant[0];
        Applicant__c coApplicant = loanApplicant[1];
        Applicant__c guarantor = loanApplicant[2];
        Applicant__c reference1 = loanApplicant[3];
        Applicant__c reference2 = loanApplicant[4];
        
        applicant.RecordTypeId = applicantRecordTypes.get(GlobalConstants.APPLICANT);
        coApplicant.RecordTypeId = applicantRecordTypes.get(GlobalConstants.CO_APPLICANT);
        guarantor.RecordTypeId = applicantRecordTypes.get(GlobalConstants.GUARANTOR);
        
        reference1.First_Name__c = 'HIJ';
        reference2.First_Name__c = 'JKL';
        reference1.Last_Name__c = 'HIJ';
        reference2.Last_Name__c = 'JKL';
        
        reference1.Mobile_Number__c = '9823357046'; 
        reference2.Mobile_Number__c = '9823357046'; 
        
        reference1.Loan__c = loanApplication[0].Id; 
        reference2.Loan__c = loanApplication[0].Id; 
            
        reference1.Consider_for_Financial_Eligibility__c = FALSE;
        reference2.Consider_for_Financial_Eligibility__c = FALSE;
        
        applicant.Applicant_Type__c = 'Applicant';
        coApplicant.Applicant_Type__c = GlobalConstants.CO_APPLICANT;
        guarantor.Applicant_Type__c = GlobalConstants.GUARANTOR;
        reference1.Applicant_Type__c = GLobalConstants.REFERENCE;
        reference2.Applicant_Type__c = GLobalConstants.REFERENCE;
        
        applicant.Constitution__c = 'Indiv';
        coApplicant.Constitution__c = 'Indiv';
        guarantor.Constitution__c = 'Indiv';
        
        applicant.CIF_Number__c = '1';
        coApplicant.CIF_Number__c = '2';
        guarantor.CIF_Number__c = '3';
        
        applicant.Gender__c = 'MALE'; //RG : Updated as part of UDBTEY-3819
        coApplicant.Gender__c = 'MALE'; //RG : Updated as part of UDBTEY-3819
        guarantor.Gender__c = 'MALE'; //RG : Updated as part of UDBTEY-3819
        
        applicant.First_Name__c = 'Test';
        applicant.Middle_Name__c = 'Middle';
        applicant.Last_Name__c ='Primary Applicant';
        coApplicant.First_Name__c = 'Test';
        coApplicant.Middle_Name__c = 'Middle';
        coApplicant.Last_Name__c ='Co-Applicant';
        guarantor.First_Name__c = 'Test';
        coApplicant.Middle_Name__c = 'Middle';
        guarantor.Last_Name__c = 'Guarantor';
        
        applicant.title__c = 'MR';
        coApplicant.title__c = 'MR';
        guarantor.title__c = 'MR';
        
        applicant.Date_of_Birth__c = Date.newinstance(1960, 2, 17);
        coApplicant.Date_of_Birth__c = Date.newinstance(1960, 2, 17);
        guarantor.Date_of_Birth__c = Date.newinstance(1960, 2, 17);
        
        applicant.Marital_Status__c = 'Married';
        coApplicant.Marital_Status__c = 'Married';
        guarantor.Marital_Status__c = 'Married';
        
        applicant.Nationality__c = 'Indian';
        coApplicant.Nationality__c = 'Indian';
        guarantor.Nationality__c = 'Indian';
        
        applicant.Father_Name__c = 'PQR'; 
        coApplicant.Father_Name__c = 'PQR'; 
        guarantor.Father_Name__c = 'PQR';
        
        applicant.Mother_Name__c = 'XYZ'; 
        coApplicant.Mother_Name__c = 'XYZ'; 
        guarantor.Mother_Name__c = 'XYZ';
        
        applicant.Mobile_Number__c = '9823357046'; 
        coApplicant.Mobile_Number__c = '9823357046'; 
        guarantor.Mobile_Number__c = '9823357046'; 
        
        applicant.Politically_Exposed_Person__c = 'No';
        coApplicant.Politically_Exposed_Person__c = 'No';
        guarantor.Politically_Exposed_Person__c = 'No';
        
        applicant.Alternate_Mobile_Number__c = '9823357046';
        coApplicant.Alternate_Mobile_Number__c = '9823357046'; 
        guarantor.Alternate_Mobile_Number__c = '9823357046'; 
        
        applicant.Email_Id__c = 'xyz@gmail.com';
        coApplicant.Email_Id__c = 'xyz@gmail.com';
        guarantor.Email_Id__c = 'xyz@gmail.com';
        
        applicant.PAN_ID__c = 'DMPMK3568E'; 
        coApplicant.PAN_ID__c = 'DMPMK3568E'; 
        guarantor.PAN_ID__c = 'DMPMK3568E'; 
        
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
        
        applicant.Customer_Segment__c = GlobalConstants.SEP_SEGMENT;
        applicant.Customer_Sub_Segment__c = 'Othprof'; //'Others Professional';
        
        coApplicant.Customer_Segment__c = GlobalConstants.SEP_SEGMENT;
        guarantor.Customer_Segment__c = GlobalConstants.AGR_SEGMENT;
        guarantor.Customer_Sub_Segment__c = 'FarmerLO'; //'Farmer(Land Owner)';
        coApplicant.Customer_Sub_Segment__c = 'Doctor';
        
        applicant.loan__c = opp.Id;
        coApplicant.Loan__c = opp.Id;
        guarantor.Loan__c = opp.Id;
        
        coApplicant.Party_Relationship__c = 'Brother';
        guarantor.Party_Relationship__c = 'Brother';
        
        applicant.Declared_Annual_Gross_Income__c = 200.45;
        applicant.Total_Employment__c = 1;
        applicant.Religion__c = 'Hindu';
        applicant.Category__c = 'General';
		applicant.PSL_Category__c = 'Agriculture - With No Land Holding';
		applicant.Landholding__c = 'Up to 2.5 Acre (1 ha)';
		applicant.Agriculture_Category__c = 'Tenant farmer';
		applicant.Purpose_of_Loan__c = 'Agri Transportation';
		applicant.Education_Qualification__c = 'GRADUATE';
		applicant.Date_of_Incorporation__c = Date.today();
        applicant.POA_Type__c = 'Aadhar_No';//spelling mistake.
        applicant.POA_ID__c = '1234';
        applicant.Name_as_per_POI__c = 'Test Name';
        applicant.Name_as_per_POA__c = 'Test Name';
        insert applicant;
        insert coApplicant;
        insert guarantor;
        Test.stopTest();
        List<Applicant__c> referenceList = new List<Applicant__c>{reference1, reference2};
        insert referenceList;
        
        List<Address__c> addressesToBeInserted = new List<Address__c>();
        List<Address__c> primaryApplicantAddress = TestDataFactory.createLoanApplicantAdd(2,applicant.Id);
        primaryApplicantAddress[0].Address_Type__c = 'Permanent';
        primaryApplicantAddress[0].Applicant__c = applicant.Id;
        primaryApplicantAddress[1].Address_Type__c = 'Current';
        primaryApplicantAddress[1].Applicant__c = applicant.Id;
        insert primaryApplicantAddress;
        
        List<Address__c> coApplicantAddress = TestDataFactory.createLoanApplicantAdd(2,coApplicant.Id);
        coApplicantAddress[0].Address_Type__c = 'Permanent';
        coApplicantAddress[0].Applicant__c = coApplicant.Id;
        coApplicantAddress[1].Address_Type__c = 'Current';
        coApplicantAddress[1].Applicant__c = coApplicant.Id;
        insert coApplicantAddress;
        
        List<Address__c> guarantorApplicantAddress = TestDataFactory.createLoanApplicantAdd(2,guarantor.Id);
        guarantorApplicantAddress[0].Address_Type__c = 'Permanent';
        guarantorApplicantAddress[0].Applicant__c = guarantor.Id;
        guarantorApplicantAddress[1].Address_Type__c = 'Current';
        guarantorApplicantAddress[1].Applicant__c = guarantor.Id;
        insert guarantorApplicantAddress;
        
        insert addressesToBeInserted; 
        
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        applicantRD[0].Interest_Charge_Type__c = 'Charge separately';
        applicantRD[0].Installment_Mode__c = 'Advance';
        applicantRD[0].Customer_AIR__c = 10.15;
        insert applicantRD;
        List<Repayment_Detail__c> coApplicantRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> guarantorRD = TestDataFactory.createRepaymentDetailRecords(1, loanApplication[0].Id);
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{coApplicantRD[0],guarantorRD[0]};
        insert allRepayments;
        List<Repayment_Schedule__c> repaymentScheduleList = TestDataFactory.createRepaymentScheduleRecords(4, applicantRD[0].Id);
        repaymentScheduleList[0].Is_Active__c = false;
        insert repaymentScheduleList; 
        
        List<BRE_Output__c> breOutputList = TestDataFactory.createBREOutputRecords(1, loanApplication[0].Id);
        breOutputList[0].Final_BRE_Output__c = TRUE;
        insert breOutputList; 
        
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        Insert accountRecords;
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAssetRecords[0].Loan__c = loanApplication[0].Id;    
        loanAssetRecords[0].Add_on_Asset_Requirement__c = 'Yes';
        loanAssetRecords[0].Asset_Usage__c = 'Personal';
        loanAssetRecords[0].Asset_Finance_Amount__c = 23.45;
        Insert loanAssetRecords;
        
        List<Add_On_Product__c> addOnProductList = TestDataFactory.createAddOnRecords(2,loanApplication[0].Id, NULL);
        Id insuranceRecordTypeId = Schema.SObjectType.Add_On_Product__c.getRecordTypeInfosByName().get('Insurance').getRecordTypeId();
        addOnProductList[0].Name = 'MAS';
        addOnProductList[0].Premium__c = 2340.44;
        addOnProductList[0].recordTypeId = insuranceRecordTypeId;
        addOnProductList[0].Add_To_Loan__c = 'Yes';
        addOnProductList[0].Add_on_Funding_Amount__c = 245.33;
        addOnProductList[1].Name = 'MLS';
        addOnProductList[1].Premium__c = 2340.44;
        addOnProductList[1].recordTypeId = insuranceRecordTypeId;
        addOnProductList[1].Add_To_Loan__c = 'Yes';
        addOnProductList[1].Add_on_Funding_Amount__c = 245.33;
        insert addOnProductList;
        
        List<Charge_Master__c> chargeMasterRecords = TestDataFactory.createChargemasterRecords(1);
        chargeMasterRecords[0].Business_Partner__c = accountRecords[0].Id;
        Insert chargeMasterRecords;
        List<Loan_Charge__c> loanChargeRecords = TestDataFactory.createLoanCharRecords(1, loanApplication[0].Id, chargeMasterRecords[0].Id);
        loanChargeRecords[0].Name = 'Advance EMI';
        Insert loanChargeRecords;
        
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(true);
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Applicant__c = applicant.Id; 
        lstChecklist[0].Loan__c =  opp.Id;
      
        insert lstChecklist;
        List<Viability_Template__c> relatedViabilityTemplate = TestDataFactory.createAgrViabilityTemplate(1,applicant.Id);
        relatedViabilityTemplate[0].Applicant__c = applicant.Id;
        relatedViabilityTemplate[0].Number_of_Dependents__c = 2;
        insert relatedViabilityTemplate;
        User u = TestDataFactory.createTestUser('System Administrator','testuser1234@mflosdev.com');
        insert u;
        insert new Trigger_Deactivation_Settings__c(
            SetupOwnerId = u.Id,
            Opportunity_Trigger__c = true
        );
        Account manufacturer = [SELECT Id,name,Business_Partner_Code__c from account where recordtype.name ='Manufacturer' LIMIT 1];
        manufacturer.Business_Partner_Code__c = '1';
        update manufacturer;

        Query_Verification__c queryVarificationRecord = TestDataFactory.createQueryVerification(primaryApplicantAddress[1].Id,applicant.Id);
        Insert queryVarificationRecord;
    }

    private static String generateRequest(Id applicationId){
        List<Opportunity> loanApplicationList = Utility.getLoanRecords(new Set<String>{applicationId});
        List<Applicant__c> primaryApplicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.APPLICANT);
        List<Applicant__c> coApplicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.CO_APPLICANT);
        List<Applicant__c> guarantorApplicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.GUARANTOR);
        List<Viability_Template__c> viabilityTemplatePrimaryApplicantList = [
            SELECT Id, Number_of_Dependents__c, Number_of_family_members__c, Number_of_earning_family_members__c
            FROM Viability_Template__c
            WHERE Applicant__c = :primaryApplicantList[0].Id
            WITH SYSTEM_MODE
        ];
        List<Loan_Asset__c> loanAssetRecords = Utility.getLoanAssetRecords(new Set<String>{applicationId});
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(
            Loan__c = applicationId,
            Reference_ID__c = 'test-reference'
        );

        return (String)new CombinedDocumentIntegrationHandler().generateRequest(new List<Object>{
            loanApplicationList[0],
            primaryApplicantList[0],
            coApplicantList.isEmpty() ? null : coApplicantList[0],
            guarantorApplicantList.isEmpty() ? null : guarantorApplicantList[0],
            viabilityTemplatePrimaryApplicantList.isEmpty() ? null : viabilityTemplatePrimaryApplicantList[0],
            loanAssetRecords,
            integrationChecklist
        }).get(0);
    }

    private static String getBranchAddress(String requestBody){
        Map<String,Object> request = (Map<String,Object>)JSON.deserializeUntyped(requestBody);
        Map<String,Object> templateInfo = (Map<String,Object>)request.get('template_info');
        Map<String,Object> templateParams = (Map<String,Object>)templateInfo.get('template_params');
        return (String)templateParams.get('branch_address');
    }

    @isTest
    private static void testBranchAddressUsesAreaDescription(){
        Opportunity loanApplication = [SELECT Id FROM Opportunity WHERE Application_Number__c = '2345' LIMIT 1];
        Zip_Code__c branchZipCode = [
            SELECT Area_Description__c
            FROM Zip_Code__c
            WHERE Area_Code__c = 'Pune'
            LIMIT 1
        ];

        Test.startTest();
        String branchAddress = getBranchAddress(generateRequest(loanApplication.Id));
        Test.stopTest();

        System.assert(branchAddress.contains(branchZipCode.Area_Description__c), 'Branch address should contain the mapped area description.');
        System.assert(!branchAddress.contains('Pune'), 'Branch address should not contain the branch city code when a mapping exists.');
    }

    @isTest
    private static void testBranchAddressFallsBackToCityCode(){
        Opportunity loanApplication = [SELECT Id, Branch__c FROM Opportunity WHERE Application_Number__c = '2345' LIMIT 1];
        Branch__c branch = new Branch__c(Id = loanApplication.Branch__c, Branch_City__c = 'UNMAPPED');
        update branch;

        Test.startTest();
        String branchAddress = getBranchAddress(generateRequest(loanApplication.Id));
        Test.stopTest();

        System.assert(branchAddress.contains('UNMAPPED'), 'Branch address should retain the original city code when no mapping exists.');
    }
    
    /**
    * @description To test the Document Generation through DO API
    **/
    @isTest
    private static void testDocumentGenerationGenerationThroughAPI(){
        Opportunity loanApplication = [SELECT Id,Branch__c, Branch__r.Name, Branch__r.Branch_Code__c,DO_Number__c,Loan_Account_Number__c,Application_Id__c,Disbursement_Type__c FROM Opportunity WHERE Application_Number__c = '2345' LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE UserName = 'testuser1234@mflosdev.com' LIMIT 1];
		loanApplication.DO_Number__c = 3455;
        loanApplication.Loan_Account_Number__c = '5445';
        loanApplication.Disbursement_Type__c = 'TA adjustment';

        System.runAs(testUser){
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Combined Document';
        objDocMaster.Document_Id__c = 'DM-00000058';
        objDocMaster.related_To__c = 'Loan Application';
        objDocMaster.VF_PageName__c = NULL;
        objDocMaster.Is_System_Generated__c = TRUE;
        objDocMaster.Active__c = TRUE;
        Insert objDocMaster;
        
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Combined Document';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication.Id;
        objDocChecklist.Document_Generation_Status__c = 'Initiated';
        objDocChecklist.Content_Type__c = 'application/pdf';
        docChecklistrecords.add(objDocChecklist);
        insert docChecklistrecords;
       
        List<Integration_Master__c> integrationMasterList = new List<Integration_Master__c>();
        List<Integration_Master__c> dmsIntgMasterList = TestDataFactory.createIntegrationMasterAddDMS(1);
        dmsIntgMasterList[0].Is_Mocked_Response__c = true;

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.ESIGN_PDF_GENERATION_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/Esign/v1/generatePdfFromTemplate';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"status": "success","reference_id": "1356786778898667877888999","content": "JVBERi0xLjQKJdPr6eEKMSAwIG9iago8PC9DcmVhdG9yIChDaHJvbWl1bSkKL1Byb2R1Y2VyIChTa2lhL1BERiBtNzgpCi9DcmVhdGlvbkRhdGUgKEQ6MjAyMzExMjgxNDE0NDgrMDAnMDAnKQovTW9kRGF0ZSAoRDoyMDIzMTEyODE0MTQ0OCswMCcwMCcpPj4KZW5kb2JqCjMgMCBvYmoKPDwvY2EgMQovQk0gL05vcm1hbD4+CmVuZG9iago0IDAgb2JqCjw8L1R5cGUgL1hPYmplY3QKL1N1YnR5cGUgL0ltYWdlCi9XaWR0aCA2MTMKL0hlaWdodCA3NTIKL0NvbG9yU3BhY2UgL0RldmljZVJHQgovU01hc2sgNSAwIFIKL0JpdHNQZXJDb21wb25lbnQgOAovRmlsdGVyIC9GbGF0ZURlY29kZQovTGVuZ3RoIDQ2NzAwPj4gc3RyZWFtCnic7J07k6PKsoX///85VhsyGEOGDEXskIGBg4GBo7iBgSPnZmVCqUQVUC8kkNYXfebM7hEvqZtFZmWufDwAAMeg7x9d1+XYT5++E88DtU2zfDT617edDx+uv17O9HW/3z1fL2dHf9Z1VVfV+J990zTdvWvqmv7yusmjKm/n05/1/f5GBy7+6H/m50h/p902Te3zPvRdT2fu/DGQSytOf+fJV3G6t639etoJnSGdanm70VVk+dGyoUujk6KrHk9GXX55u85ewvXiuITntfzRp2BdyHDhCxvaWz2GD7GmTWVb/UX7ojdk8mn83//9X753BQCwPe8TljdBt026XXuK14PFiG5lVVWScEQcTmsZKZfP65UajndOuruyXA7Hvd9b0Tj7zk8vo7su3cMn/6SUsa7a9vkIMWgo39LpLymaZe7K/Lq+qjO/8kGnTq81X3a5FK1LVdOhD7fhz4z+R3+h/5x9LlCfTjmnevR90ln7c5d3e0lkT3/t66PLY/zBI/0trKOIYk5+Jj3l8p3PfgCAnUD3kzf86tPtpVQBztXzPsN6V9Jdju51cafHsqLCEZ8jkoLQK0kZ7X/i6Ow1KBv3R9GchEL0gtWTUcGXloPylnK/JT06G8Ihd356uya7pMvRBzVl4no9f/xu33cvMbIR8f2pZyTr9OYeEl4eGC6O61JaOb+Jet+q0ny9t1ymXP27ky0AgCzQQ7t/0PfgIKJ23dBWUTnbtvXfrrvf6Q5px25BR/TcVtSc1NW+Lklm6v3w5T9TtTdOKtK2q/s31UHlaUPec3tvKnYuTsPeipPzOcQZwRWLR6L+09mEONT6dqdkTxQEiu/nXic1Z3RpfaAjc8FH0NThsEqfPRTyzmi83883fLJQDglWx3J0zeM4VLURWwqlg0TPJslDpzD+Dqch6d0thF0g8yNpr+7SaHN/"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c=200;
        
        integrationMasterList.addAll(dmsIntgMasterList);
        integrationMasterList.add(objIntMaster);
        Insert integrationMasterList;
        
        List<Applicant__c> applicantList = [SELECT Id,Middle_Name__c From Applicant__c WHERE Loan__c = :loanApplication.Id];
        for(Applicant__c app : applicantList){
        	app.Middle_Name__c = null;    
        }
        
        Test.startTest();
            update loanApplication;
            update applicantList;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"status": "success","reference_id": "1356786778898667877888999","content": "JVBERi0xLjQKJdPr6eEKMSAwIG9iago8PC9DcmVhdG9yIChDaHJvbWl1bSkKL1Byb2R1Y2VyIChTa2lhL1BERiBtNzgpCi9DcmVhdGlvbkRhdGUgKEQ6MjAyMzExMjgxNDE0NDgrMDAnMDAnKQovTW9kRGF0ZSAoRDoyMDIzMTEyODE0MTQ0OCswMCcwMCcpPj4KZW5kb2JqCjMgMCBvYmoKPDwvY2EgMQovQk0gL05vcm1hbD4+CmVuZG9iago0IDAgb2JqCjw8L1R5cGUgL1hPYmplY3QKL1N1YnR5cGUgL0ltYWdlCi9XaWR0aCA2MTMKL0hlaWdodCA3NTIKL0NvbG9yU3BhY2UgL0RldmljZVJHQgovU01hc2sgNSAwIFIKL0JpdHNQZXJDb21wb25lbnQgOAovRmlsdGVyIC9GbGF0ZURlY29kZQovTGVuZ3RoIDQ2NzAwPj4gc3RyZWFtCnic7J07k6PKsoX///85VhsyGEOGDEXskIGBg4GBo7iBgSPnZmVCqUQVUC8kkNYXfebM7hEvqZtFZmWufDwAAMeg7x9d1+XYT5++E88DtU2zfDT617edDx+uv17O9HW/3z1fL2dHf9Z1VVfV+J990zTdvWvqmv7yusmjKm/n05/1/f5GBy7+6H/m50h/p902Te3zPvRdT2fu/DGQSytOf+fJV3G6t639etoJnSGdanm70VVk+dGyoUujk6KrHk9GXX55u85ewvXiuITntfzRp2BdyHDhCxvaWz2GD7GmTWVb/UX7ojdk8mn83//9X753BQCwPe8TljdBt026XXuK14PFiG5lVVWScEQcTmsZKZfP65UajndOuruyXA7Hvd9b0Tj7zk8vo7su3cMn/6SUsa7a9vkIMWgo39LpLymaZe7K/Lq+qjO/8kGnTq81X3a5FK1LVdOhD7fhz4z+R3+h/5x9LlCfTjmnevR90ln7c5d3e0lkT3/t66PLY/zBI/0trKOIYk5+Jj3l8p3PfgCAnUD3kzf86tPtpVQBztXzPsN6V9Jdju51cafHsqLCEZ8jkoLQK0kZ7X/i6Ow1KBv3R9GchEL0gtWTUcGXloPylnK/JT06G8Ihd356uya7pMvRBzVl4no9f/xu33cvMbIR8f2pZyTr9OYeEl4eGC6O61JaOb+Jet+q0ny9t1ymXP27ky0AgCzQQ7t/0PfgIKJ23dBWUTnbtvXfrrvf6Q5px25BR/TcVtSc1NW+Lklm6v3w5T9TtTdOKtK2q/s31UHlaUPec3tvKnYuTsPeipPzOcQZwRWLR6L+09mEONT6dqdkTxQEiu/nXic1Z3RpfaAjc8FH0NThsEqfPRTyzmi83883fLJQDglWx3J0zeM4VLURWwqlg0TPJslDpzD+Dqch6d0thF0g8yNpr+7SaHN/"}';
             Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
                Document_Checklist__c finalChecklist = [SELECT Id, Document_Name__c,Content_Type__c,Checklist_ID__c,Document_Master__r.Id, Document_Master__r.Document_Name__c, Document_Master__r.VF_PageName__c,Loan__c, Stage__c, Integration_Stage_Message__c,Document_Generation_Status__c FROM Document_Checklist__c WHERE Document_Name__c = 'Combined Document' AND Loan__c = :loanApplication.Id];
           	
            GenerateDocumentQueueable docQueueble = new GenerateDocumentQueueable(loanApplication.Id,GlobalConstants.ACTION_GENERATE_DOCUMENTS,finalChecklist);
            docQueueble.generateDocumentAddToDMS(finalChecklist);
        Test.stopTest();
            Document_Checklist__c checklistToBeAssert = [SELECT Id, Document_Generation_Status__c FROM Document_Checklist__c WHERE Document_Name__c = 'Combined Document' AND Loan__c = :loanApplication.Id];
            System.assert(checklistToBeAssert.Document_Generation_Status__c == 'Initiated','Document Generation should be Initiated.');
        }
    }  

}