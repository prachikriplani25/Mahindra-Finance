/**
 * @description       : This is a test class for LMSSaveInsuranceHandler
 * @author            : Krishna Chandra
 * @group             : 
 * @last modified on  : 12-08-2025
 * @last modified by  : Krishna Chandra
**/
@isTest
public class LMSSaveInsuranceIntegrationHandlerTest {
    @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        Insert branchList;
        List<Opportunity> loanApplications = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplications[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Loan_Account_Number__c ='12133';
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Repayment_Mode__c = 'ACH';
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,loanApplications[0].Id);
        loanApplicant[0].Applicant_Type__c ='Applicant';
        Insert loanApplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        bankingDetailsList[0].Applicant__c = loanapplicant[0].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].recordTypeId = bdRecordTypeId;
        Insert bankingDetailsList;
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
        Variant__c var = new Variant__c();
        var.Name = 'G80 K2 (Petrol)';
        var.Variant_Name__c = 'G80 K2 (Petrol)';
        var.State__c = '08';
        var.Asset_Master_Code__c = '33333'; // RG : Added as part of UDBTEY-3819
        var.Manufacturer_Code__c = '998877';
        var.Asset_Type_Code__c ='2341';
        var.Asset_Type__c ='Alto';
        var.Asset_Category_Code__c ='151';
        Insert var;
        Loan_Asset__c loanAsset = new Loan_Asset__c();
        loanAsset.Name = 'ASSET-0000000'+1;
        loanAsset.Variant__c = var.Id;
        loanAsset.Asset_Cost__c = 1809767;
        loanAsset.Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAsset.Loan__c = opp.Id;   
        loanAsset.LMS_Collateral_Number__c ='COLL00207905';
        loanAsset.Chassis_No__c = 'CHAS99999'; //MT-19769
        loanAsset.Engine_No__c = 'ENG99999'; //MT-19769
        Insert loanAsset;
        Generic_Master__c insuranceMaster = new Generic_Master__c();
        insuranceMaster.Insurance_Company_Code__c = '9';
        insuranceMaster.Insurance_Company_HO_Code__c = '213';
        insuranceMaster.Insurance_Company_Name__c = 'NATIONAL INSURANCE COMPANY LIMITED';
        insuranceMaster.Txn_Id__c ='168072';
        insuranceMaster.Type__c = '	Insurance_Company_Master';
        insuranceMaster.Start_Date__c = Date.newInstance(1991, 1, 4);
        insuranceMaster.End_Date__c = Date.newInstance(2055, 12, 31);
        Id insurancemasterRecordTypeId = Schema.SObjectType.Generic_Master__c.getRecordTypeInfosByDeveloperName().get('Insurance_Company_Master').getRecordTypeId();
        insuranceMaster.RecordTypeId = insurancemasterRecordTypeId;
        Insert insuranceMaster;
        Valuation_Insurance__c insuranceRecord = new Valuation_Insurance__c();
        insuranceRecord.Loan_Asset__c = loanAsset.Id;
        insuranceRecord.Insurance_Company__c = insuranceMaster.Id;
        insuranceRecord.Insurance_Policy_Number__c = '121245434';
        insuranceRecord.Policy_Start_date__c = Date.Today();
        insuranceRecord.Policy_End_date__c = Date.today().addYears(1);
        insuranceRecord.MMFSL_endorsement_in_Insurance__c ='Yes';
        insuranceRecord.Insurance_declared_value__c =1000000;
        insuranceRecord.Premium__c=10000;
        insuranceRecord.Insuarance_Available__c ='Yes';
        Insert insuranceRecord;
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name ='LMS_Save_InsuranceAPI';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/lms/pdd/v1/insurance/saveInsurance';
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Motor Insurance';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Motor Insurance';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplications[0].Id;
        objDocChecklist.Document_Generation_Status__c = 'Initiated';
        objDocChecklist.Content_Type__c = 'application/pdf';
        objDocChecklist.DMS_Identifier__c ='122233';
        docChecklistrecords.add(objDocChecklist);
        Insert docChecklistrecords;
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
    }
     /*
    @author Krishna Chandra Talluri 
    @description : To test the generateRequest method in the LMSSaveInsuranceIntegrationHandler class
    */
    @isTest
    public static void testgenerateRequest(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicaionRecordList =[SELECT Id From Opportunity LIMIT 1];            
            List<object> objList =new List<Object>();
            objList.add(loanApplicaionRecordList[0]);
            LMSSaveInsuranceIntegrationHandler lms =new LMSSaveInsuranceIntegrationHandler(loanApplicaionRecordList[0].Id);
            List<Object> result = lms.generateRequest(objList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the Success Scenario in the LMSSaveInsuranceIntegrationHandler class
    */
    @isTest
    static void testSaveInsuranceSuccess(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            system.debug('receiptRecordList'+loanApplicationRecordList);
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_SAVE_INSURANCE_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{'+
                                        '"status": "success",'+
                                        '"data": "Insurance details saved successfully"'+
                                    '}';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSSaveInsuranceIntegrationHandler si =new LMSSaveInsuranceIntegrationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= si.saveInsuranceDetails();
            system.debug('actualResponse'+actualResponse);
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
    /*
    @author Krishna Chandra Talluri 
    @description : To test the Error Scenario in the LMSSaveInsuranceIntegrationHandler class
    */
    @isTest
    static void testSaveInsuranceFailure(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            system.debug('receiptRecordList'+loanApplicationRecordList);
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_SAVE_INSURANCE_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response = '{'+
                                        '"status": "error",'+
                                        '"error": {'+
                                            '"code": "PD0005",'+
                                            '"messages": ['+
                                                '"Contract number is mandatory"'+
                                            ']'+
                                        '}'+
                                    '}';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSSaveInsuranceIntegrationHandler si =new LMSSaveInsuranceIntegrationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= si.saveInsuranceDetails();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
}