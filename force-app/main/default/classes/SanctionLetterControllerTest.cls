/**========================================================================================
* @name SanctionLetterControllerTest
* @description Test class for SanctionLetterController
* @date [16/06/2023]
* @author Pragya Awasthi 
===========================================================================================*/

@isTest
public class SanctionLetterControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

        /**
* @description Test setup for test methods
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
        insert opp;
        
        
        List<Applicant__c> applicant = TestDataFactory.createLoanApplicant(3, opp.Id);
        applicant[0].Applicant_Type__c = 'Applicant';
        applicant[0].Consider_for_Financial_Eligibility__c = true;

        applicant[1].Applicant_Type__c = 'Co-Applicant';
        applicant[1].Party_Relationship__c = 'Partner';
        
        applicant[2].Applicant_Type__c = 'Guarantor';
        applicant[2].Party_Relationship__c = 'Partner';
        applicant[2].Consider_for_Financial_Eligibility__c = false;

        insert applicant;
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,applicant[0].Id);
        insert lstAddress[0];
        List<Address__c> lstAddress1 =  TestDataFactory.createLoanApplicantAdd(1,applicant[1].Id);
        insert lstAddress1[0];
        List<Address__c> lstAddress2 =  TestDataFactory.createLoanApplicantAdd(1,applicant[2].Id);
        insert lstAddress2[0];
  

        List<Loan_Asset__c> loanAsset = TestDataFactory.createloanAssetRecords(1);
        loanAsset[0].Loan__c = loanApplication[0].Id;
        loanAsset[0].Name = 'Test Asset';
        loanAsset[0].Asset_Cost__c = 10000.00;
        loanAsset[0].Asset_Finance_Amount__c = 9000.00;
        loanAsset[0].Add_on_Asset_Requirement__c = 'Yes';//No
        insert loanAsset;
        
        List<BRE_Output__c> breOutputList = TestDataFactory.createBREOutputRecords(1,Opp.Id);
        insert breOutputList;
        //List<Repayment_Detail__c> repaymentDetailList = [SELECT Id, Repayment_Frequency__c, Installment_Type__c FROM Repayment_Detail__c];
        List<Repayment_Detail__c> repaymentDetailList = TestDataFactory.createRepaymentDetailRecords(1, Opp.Id);
        insert repaymentDetailList;
        List<Repayment_Schedule__c> repaymentScheduleList = TestDataFactory.createRepaymentScheduleRecords(1,repaymentDetailList[0].Id);
        insert repaymentScheduleList;
        
        List<Add_On_Product__c> addOnProductList = TestDataFactory.createAddOnRecords(1, Opp.Id,applicant[0].Id);
        addOnProductList[0].Name = 'MLS';
        insert addOnProductList;
        
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        Insert accountRecords;
        
        
//List<Add_On_Product__c> relatedInsuranceAddOnProducts = [SELECT Id, Name, Premium__c FROM Add_On_Product__c WHERE recordtypeId =: Schema.SObjectType.Add_On_Product__c.getRecordTypeInfosByName().get('Insurance').getRecordTypeId() AND Loan_Asset__c =: loanAsstList[0].Id];
        Id recId= Schema.SObjectType.Add_On_Product__c.getRecordTypeInfosByName().get('Insurance').getRecordTypeId();                  
        List<Add_On_Product__c> addOnProductList1 = TestDataFactory.createAddOnRecords(2, Opp.Id,applicant[1].Id);
        addOnProductList1[0].Name = 'MAS';
        addOnProductList1[0].RecordTypeId = recId;
        addOnProductList1[0].Is_Active__c = true;
        addOnProductList1[0].Add_To_Loan__c = 'Yes';
        addOnProductList1[0].Loan_Asset__c = loanAsset[0].Id;
        
        addOnProductList1[1].Name = 'MLS';
        addOnProductList1[1].RecordTypeId = recId;
        addOnProductList1[1].Is_Active__c = true;
        addOnProductList1[1].Add_To_Loan__c = 'Yes';
        addOnProductList1[1].Loan_Asset__c = loanAsset[0].Id;
        
        insert addOnProductList1;
        
        List<Charge_Master__c> charges = TestDataFactory.createChargemasterRecords(5);
        charges[0].Charge_Id__c = '5200361';
        charges[0].Charge_Code_Id__c = '5200361';
        charges[1].Charge_Id__c = '5200387';
        charges[1].Charge_Code_Id__c = '5200387';
        charges[2].Charge_Id__c = '74';
        charges[2].Charge_Code_Id__c = '74';
        charges[3].Charge_Id__c = '5200360';
        charges[3].Charge_Code_Id__c = '5200360';
        insert charges;
        
        List<Loan_Charge__c> loanCharges = TestDataFactory.createLoanCharRecords(5, Opp.Id, charges[4].Id);
        loanCharges[0].Loan_Charge_Master__c = charges[0].Id;
        loanCharges[1].Loan_Charge_Master__c = charges[1].Id;
        loanCharges[2].Loan_Charge_Master__c = charges[2].Id;
        loanCharges[3].Loan_Charge_Master__c = charges[3].Id;
        loanCharges[0].Name = GlobalConstants.ADVANCE_EMI;
        
        insert loanCharges;
        
    }
    @isTest
    static void testSanctionLetterController() { 
        opportunity loanApplication1 =[SELECT Id,Branch__c,Tenure__c,Requested_Loan_Amount__c,Sector__c,MMFSL_Executive_Name__c,BE_Code__c,EMI_Frequency__c, Repayment_Mode__c  ,DateTimeCreated__c, Application_Id__c, Margin_Amount__c,Loan_Sanction_Date__c, Branch__r.Name, Branch__r.Branch_Code__c from opportunity limit 1];
        ApexPages.currentPage().getParameters().put('id', loanApplication1.Id);
        SanctionLetterController controller = new SanctionLetterController();

        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
		System.assertNotEquals(null, controller.sanctionLetterDetails);

    }
    
    @isTest
    static void testSanctionLetterControllerWithoutAddon() { 
        opportunity loanApplication1 =[SELECT Id,Branch__c,Tenure__c,Requested_Loan_Amount__c,Sector__c,MMFSL_Executive_Name__c,BE_Code__c,EMI_Frequency__c, Repayment_Mode__c  ,DateTimeCreated__c, Application_Id__c, Margin_Amount__c,Loan_Sanction_Date__c, Branch__r.Name, Branch__r.Branch_Code__c from opportunity limit 1];
        List<Loan_Asset__c> asset = [Select Id From Loan_Asset__c limit 1]; 
        asset[0].Add_on_Asset_Requirement__c = Null;
        update asset;
        ApexPages.currentPage().getParameters().put('id', loanApplication1.Id);
        SanctionLetterController controller = new SanctionLetterController();

        Test.startTest();
        controller.getWrapperData();
        Test.stopTest();
		System.assertNotEquals(null, controller.sanctionLetterDetails);

    }
    
     @isTest
    static void testSanctionLetterController1() {   
        Id recId= Schema.SObjectType.Add_On_Product__c.getRecordTypeInfosByName().get('Other').getRecordTypeId();                  
        opportunity loanApplication1 =[SELECT Id,Branch__c,Tenure__c, Disbursement_To__c, Requested_Loan_Amount__c,Sector__c,
                                            MMFSL_Executive_Name__c,BE_Code__c,EMI_Frequency__c, Repayment_Mode__c  ,
                                            DateTimeCreated__c, Application_Id__c, Margin_Amount__c,Loan_Sanction_Date__c, 
                                            Branch__r.Name, Branch__r.Branch_Code__c from opportunity where Application_Id__c like: TEST_APP_ID_LIKE limit 1];
        Applicant__c applicant = [Select Id From Applicant__c Limit 1];
        Loan_Asset__c asset = [Select Id From Loan_Asset__c Limit 1];
        ApexPages.currentPage().getParameters().put('id', loanApplication1.Id);
        SanctionLetterController controller = new SanctionLetterController();
		List<Add_On_Product__c> addOnProductList1 = TestDataFactory.createAddOnRecords(2, loanApplication1.Id,applicant.Id);
        addOnProductList1[0].Name = 'MAS';
        addOnProductList1[0].RecordTypeId = recId;
        addOnProductList1[0].Loan_Asset__c = asset.Id;
         addOnProductList1[1].Name = 'MLS';
        addOnProductList1[1].RecordTypeId = recId;
        addOnProductList1[1].Loan_Asset__c = asset.Id;
        
        insert addOnProductList1;
        
        List<Add_On_Product__c> addOnProductDetailsLoan=[SELECT id,name, Premium__c, Add_on_Funding_Amount__c from Add_On_Product__c WHERE Loan__c=: loanApplication1.Id]; 
        system.debug('addOnProductDetailsLoan :'+addOnProductDetailsLoan.size());
        delete addOnProductDetailsLoan[0];
        system.debug('addOnProductDetailsLoan :'+addOnProductDetailsLoan.size());
        Test.startTest();
        controller.getWrapperData();
		System.assertNotEquals(null, controller.sanctionLetterDetails);
        
        List<Add_On_Product__c> addOnProductDetailsLoan1=[SELECT id,name, Premium__c, Add_on_Funding_Amount__c from Add_On_Product__c WHERE Loan__c=: loanApplication1.Id]; 
        delete addOnProductDetailsLoan1[0];
        controller.getWrapperData();
		System.assertNotEquals(null, controller.sanctionLetterDetails);
        
        loanApplication1.Disbursement_To__c = 'OEM';
        update loanApplication1;
        
        List<Applicant__c> appList = [SELECT Id,Title__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c FROM Applicant__c WHERE Loan__c=: loanApplication1.Id ];
		for(Applicant__c app: appList){
            app.Middle_Name__c = NULL;
        }
        update appList;
        
        List<Loan_Asset__c> loanAsstList = [SELECT Id, Name, Asset_Cost__c , Asset_Finance_Amount__c , Add_on_Asset_Requirement__c, Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Name FROM Loan_Asset__c WHERE Loan__c=: loanApplication1.Id ];
		loanAsstList[0].Add_on_Asset_Requirement__c = 'No';
        update loanAsstList;
        controller.getWrapperData();
		System.assertNotEquals(null, controller.sanctionLetterDetails);
       

    }
}