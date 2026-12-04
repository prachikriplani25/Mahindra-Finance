/**
 * @description       : Test Class for Field History Controller
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 20-12-2023
 * @last modified by  : Rohit Goel
**/
@isTest
public with sharing class FieldHistoryControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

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
        coApplicant.Gender__c = 'MALE'; //RG :  Updated as part of UDBTEY-3819
        guarantor.Gender__c = 'MALE';//RG : Updated as part of UDBTEY-3819
        coApplicant.First_Name__c = 'Test';
        coApplicant.Last_Name__c ='Co-Applicant';
        guarantor.First_Name__c = 'Test';
        guarantor.Last_Name__c = 'Guarantor';
        // applicant.Resident_Type__c = 'Resident';
        // coApplicant.Resident_Type__c = 'Resident';
        // guarantor.Resident_Type__c = 'Resident';
        applicant.POI_Type__c = 'Driving_Licence';
        applicant.POI_Expiry_Date__c = System.today()+ 2;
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
        applicant.loan__c = opp.Id;
        coApplicant.Party_Relationship__c = 'Spouse';
        guarantor.Party_Relationship__c = 'Partner';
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
    }
    @isTest
    static void testNullMetadata(){
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            try{
                FieldHistoryController.setMetadataData = false;
                FieldHistoryController.getAuditData(null, 'Opportunity');
            }
            catch(Exception e){
                System.assertEquals('Attempt to de-reference a null object', e.getMessage());
            }
            Test.stopTest();
        }
    }
    @isTest
    static void testPositiveScenario(){
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity loanApplication = [SELECT Id,Name From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            List<Applicant__c> applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c IN ('Applicant','Co-Applicant') and createddate = today];
            Datetime yesterday = Datetime.now().addDays(-1);
            Test.setCreatedDate(applicantRecord[0].Id, yesterday);  
            Address__c lstAddress = [SELECT Id From Address__c where createddate = today Limit 1];
            Account accountRecords = [SELECT Id From Account where createddate = today Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c Where createddate = today Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Where createddate = today Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c Where createddate = today Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Where createddate = today Limit 1];
            /*String jsonInput=		'[ {'+
		'        "objectName": "Opportunity",'+
		'        "relationshipField": "",'+
		'        "identifier": "StageName"'+
		'    },'+
		'    {'+
		'        "objectName": "Applicant__c",'+
		'        "relationshipField"  : "Loan__c",'+
		'        "identifier" : "First_Name__c"'+
		'    }]'; */
            Test.startTest();
            List<FieldHistoryController.AuditWrapper> lst  = FieldHistoryController.getAuditData(loanApplication.Id, 'Opportunity');
            String returnVal = FieldHistoryController.returnDateOrString('2024-09-27 07:00:18');
            String returnVal1 = FieldHistoryController.returnDateOrString('TEST');
            String returnVal2 = FieldHistoryController.returnDateOrString('');
            System.debug('lst '+ lst.size());
            System.assertEquals(8, lst.size());
            Test.stopTest();
        }
    }
    @isTest
    static void testWrongObjectName(){
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity loanApplication = [SELECT Id,Name From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
                Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' and createddate = today Limit 1];
            Address__c lstAddress = [SELECT Id From Address__c where createddate = today Limit 1];
            Account accountRecords = [SELECT Id From Account where createddate = today Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c Where createddate = today Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Where createddate = today Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c Where createddate = today Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Where createddate = today Limit 1];
           /* String jsonInput=		'[ {'+
		'        "objectName": "Opportunit",'+
		'        "relationshipField": "",'+
		'        "identifier": "StageName"'+
		'    },'+
		'    {'+
		'        "objectName": "Applicant",'+
		'        "relationshipField"  : "Loan__c",'+
		'        "identifier" : "First_Name__c"'+
		'    }]'; */
            Test.startTest();
            List<String> objectNames = new List<String>();
            objectNames.add('Applicant');
            objectNames.add('Opportunit');
            try{
                FieldHistoryController.describeResult(objectNames);
            }
            catch(Exception e){
                System.assertEquals('Attempt to de-reference a null object', e.getMessage());
            }
            Test.stopTest();
        }
    }
    @isTest
    static void testWrongField(){
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity loanApplication = [SELECT Id,Name From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
            Applicant__c applicantRecord = [SELECT Id,Applicant_Id__c From Applicant__c where applicant_type__c = 'Applicant' and createddate = today   Limit 1];
            Address__c lstAddress = [SELECT Id From Address__c where createddate = today Limit 1];
            Account accountRecords = [SELECT Id From Account where createddate = today Limit 1];
            Loan_Asset__c loanAssetRecords = [SELECT Id From Loan_Asset__c Where createddate = today Limit 1];
            Charge_Master__c chargeMasterRecords = [SELECT Id From Charge_Master__c Where createddate = today Limit 1];
            Loan_Charge__c loanChargeRecords = [SELECT Id From Loan_Charge__c Where createddate = today Limit 1];
            Banking_Detail__c bankingDetailsList = [SELECT Id,Account_Holders_Name__c, Account_Number__c, Applicant__c,Banking_Detail_Id__c From Banking_Detail__c Where createddate = today Limit 1];
            /*String jsonInput=		'[ {'+
		'        "objectName": "Opportunity",'+
		'        "relationshipField": "",'+
		'        "identifier": "StageName"'+
		'    },'+
		'    {'+
		'        "objectName": "Applicant__c",'+
		'        "relationshipField"  : "Loan__c",'+
		'        "identifier" : "First__c"'+
		'    }]'; */
            Audit_History_Setting__mdt input = new Audit_History_Setting__mdt();
            input.Label = 'Applicant__c';
            input.Relationship_Field__c = 'Loan__c';
            input.Identifier__c = 'First__c';
            input.Field_List__c = 'StageName,Sub_Stage__c';
            
            Test.startTest();
            try{
                FieldHistoryController.queryHistoryObjectWithJSON(input);
            }
            catch(Exception e){
                    System.assertEquals('No such column \'First__c\' on entity \'Applicant__c\'. If you are attempting to use a custom field, be sure to append the \'__c\' after the custom field name. Please reference your WSDL or the describe call for the appropriate names.', e.getMessage());
            }
            Test.stopTest();
        }
    }
}