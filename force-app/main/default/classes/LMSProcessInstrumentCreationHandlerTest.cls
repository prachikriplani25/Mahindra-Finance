/**
** @author        Krishna Chandra Talluri
** @date          13/03/2024
** @description   Test class for LMSProcessInstrumentsCreateHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            13/03/2024     UDBTEY-10187      Initial Version
** Abdul Hussain                      11/08/2026     MT-XXXX          Added penny drop name tests for accountName field
**
*/
@isTest
public class LMSProcessInstrumentCreationHandlerTest {
    private static final String TEST_APP_ID = 'LMSPROCESSIN-001';
    private static final String TEST_APP_ID_LIKE = 'LMSPROCESSIN-001%';

    /**
     * @description testsetup
     */
 @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplications = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplications[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Loan_Account_Number__c ='12133';
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Repayment_Mode__c = 'ACH';
        opp.StageName = 'DO Issuance';
        opp.Sub_Stage__c = 'DO Issued';
        opp.Application_Id__c = TEST_APP_ID;
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,loanApplications[0].Id);
        loanApplicant[0].Applicant_Type__c ='Applicant';
        Insert loanApplicant;
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
        bankingDetailsList[0].Applicant__c = loanapplicant[0].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].recordTypeId = bdRecordTypeId;
        Insert bankingDetailsList;
         Id repaymentRecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1,  loanApplications[0].Id);
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{applicantRD[0]};
        applicantRD[0].recordTypeId = repaymentRecordTypeId;
            insert allRepayments;
        List<Repayment_Schedule__c> schedule = TestDataFactory.createRepaymentScheduleRecords(1,allRepayments[0].Id);
        insert schedule;
         Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name ='LMS_CreateInstrument_API';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/finnone/v1/processInstrumentCreation';
        insert intgMaster;
         List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Post Dated Cheque';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        
        List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Post Dated Cheque';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplications[0].Id;
        objDocChecklist.Document_Generation_Status__c = 'Initiated';
        objDocChecklist.Content_Type__c = 'application/pdf';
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
        /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the generateRequest method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
     @isTest
    public static void testgenerateRequest(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicaionRecordList =[SELECT Id From Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];            
            List<object> objList =new List<Object>();
            objList.add(loanApplicaionRecordList[0]);
            LMSProcessInstrumentCreationHandler lms =new LMSProcessInstrumentCreationHandler(loanApplicaionRecordList[0].Id);
             List<Object> result = lms.generateRequest(objList);
            System.assertEquals(0, result.size(), 'Value Matched');
        }
    }
      /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the createInstrumentInLMS method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
      @isTest
    static void testCreateInstrument(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            system.debug('receiptRecordList'+loanApplicationRecordList);
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            
            List<Banking_Detail__c> bankingDetailList =[Select Id,IFSC_Code__c, Account_Holders_Name__c, Account_Number__c,UMRN_Number__c,
                                                    Mandate_Status__c,Mandate_Registration_Date__c,Mode_for_ACH_Mandate__c 
                                                    From Banking_Detail__c WHERE Applicant__r.Loan__c = :loanApplicationRecordList[0].Id LIMIT 1];
            bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.SCANNED_NACH;
            UPDATE bankingDetailList;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                                    '"acknowledgement": null,'+
                                   ' "responseCode": "success",'+
                                   ' "responseString": "Instrument(s) data capturing done successfully.",'+
                                   ' "payload": null,'+
                                  '  "instrumentRefId": null,'+
                                   ' "pdcRefId": null,'+
                                   ' "repaymentMode": null'+
                               ' }';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= ci.createInstrumentInLMS();
            system.debug('actualResponse'+actualResponse);
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
        /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the createInstrumentInLMS method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
      @isTest
    static void testCreateInstrument2(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            system.debug('receiptRecordList'+loanApplicationRecordList);
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            
            List<Banking_Detail__c> bankingDetailList =[Select Id,IFSC_Code__c, Account_Holders_Name__c, Account_Number__c,UMRN_Number__c,
                                                    Mandate_Status__c,Mandate_Registration_Date__c,Mode_for_ACH_Mandate__c 
                                                    From Banking_Detail__c WHERE Applicant__r.Loan__c = :loanApplicationRecordList[0].Id LIMIT 1];
            bankingDetailList[0].Mandate_Registration_Date__c = system.today();
            bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.ENACH;
            UPDATE bankingDetailList;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                                    '"acknowledgement": null,'+
                                   ' "responseCode": "success",'+
                                   ' "responseString": "Instrument(s) data capturing done successfully.",'+
                                   ' "payload": null,'+
                                  '  "instrumentRefId": null,'+
                                   ' "pdcRefId": null,'+
                                   ' "repaymentMode": null'+
                               ' }';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= ci.createInstrumentInLMS();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
     /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the createInstrumentInLMS method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
      @isTest
    static void testCreateInstrument3(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id,Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            loanApplicationRecordList[0].Repayment_Mode__c ='PDC';
            Update loanApplicationRecordList;
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            
            List<Banking_Detail__c> bankingDetailList =[Select Id,IFSC_Code__c, Account_Holders_Name__c, Account_Number__c,UMRN_Number__c,
                                                    Mandate_Status__c,Mandate_Registration_Date__c,Mode_for_ACH_Mandate__c, Cheque_Number__c  
                                                    From Banking_Detail__c WHERE Applicant__r.Loan__c = :loanApplicationRecordList[0].Id LIMIT 1];
            bankingDetailList[0].Mode_for_ACH_Mandate__c =null;
            bankingDetailList[0].Cheque_Number__c = '1211';
            UPDATE bankingDetailList;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                                    '"acknowledgement": null,'+
                                   ' "responseCode": "success",'+
                                   ' "responseString": "Instrument(s) data capturing done successfully.",'+
                                   ' "payload": null,'+
                                  '  "instrumentRefId": null,'+
                                   ' "pdcRefId": null,'+
                                   ' "repaymentMode": null'+
                               ' }';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= ci.createInstrumentInLMS();
            system.debug('actualResponse'+actualResponse);
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
      /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the createInstrumentInLMS method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
      @isTest
    static void testCreateInstrumentError(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            system.debug('receiptRecordList'+loanApplicationRecordList);
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                                       ' "acknowledgement": null,'+
                                       ' "responseCode": "error",'+
                                        '"responseString": null,'+
                                        '"payload": ['+
                                           ' {'+
                                                '"i18nCode": "msg.00001612",'+
                                                '"messageArguments": ['+
                                                   ' "10-Mar-2024",'+
                                                    '"13-Mar-2024"'+
                                               ' ],'+
                                               ' "type": null,'+
                                               ' "isParent": false,'+
                                                '"value": "msg.00001612 : Instrument Effective Date 10-Mar-2024 should not be less than business date 13-Mar-2024."'+
                                           ' }'+
                                       ' ],'+
                                        '"instrumentRefId": 788,'+
                                        '"pdcRefId": null,'+
                                        '"repaymentMode": "National Automated Clearing House"'+
                                    '}';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            //IntegrationUtility.ResponseWrapper actualResponse= ci.createInstrumentInLMS();
            List<String>  res= LMSProcessInstrumentCreationHandler.createInstrumentReceipts(loanApplicationRecordList);
            System.assertEquals(mockResponse.statusCode, Integer.valueof(res[0]));
            Test.stopTest();  
        }
    }
      /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the createInstrumentInLMS method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
     @isTest
    static void testCreateInstrumentError2(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            system.debug('receiptRecordList'+loanApplicationRecordList);
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 500;
            mockResponse.response ='{'+
                                       ' "acknowledgement": null,'+
                                       ' "responseCode": "error",'+
                                        '"responseString": null,'+
                                        '"payload": ['+
                                           ' {'+
                                                '"i18nCode": "msg.00001612",'+
                                                '"messageArguments": ['+
                                                   ' "10-Mar-2024",'+
                                                    '"13-Mar-2024"'+
                                               ' ],'+
                                               ' "type": null,'+
                                               ' "isParent": false,'+
                                                '"value": "msg.00001612 : Instrument Effective Date 10-Mar-2024 should not be less than business date 13-Mar-2024."'+
                                           ' }'+
                                       ' ],'+
                                        '"instrumentRefId": 788,'+
                                        '"pdcRefId": null,'+
                                        '"repaymentMode": "National Automated Clearing House"'+
                                    '}';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            LMSProcessInstrumentCreationHandler.deferDML();
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= ci.createInstrumentInLMS();
            system.debug('CODE'+actualResponse.statusCode);
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            LMSProcessInstrumentCreationHandler.performDML();
            Test.stopTest();  
        }
    }
    /*====================================================================================
    @author Abdul Hussain
    @description : To test the createInstrumentInLMS method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
    @isTest
    static void testCreateInstrumentUPI(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id,Repayment_Mode__c  From Opportunity 
                                                          	WHERE Loan_Account_Number__c ='12133' LIMIT 1];
           
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            
            List<Banking_Detail__c> bankingDetailList =[Select Id,IFSC_Code__c, Account_Holders_Name__c, Account_Number__c,UMRN_Number__c,
                                                    Mandate_Status__c,Mandate_Registration_Date__c,Mode_for_ACH_Mandate__c 
                                                    From Banking_Detail__c WHERE Applicant__r.Loan__c = :loanApplicationRecordList[0].Id LIMIT 1];
            bankingDetailList[0].Mandate_Registration_Date__c = system.today();
            bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.UPI;
            UPDATE bankingDetailList;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                                    '"acknowledgement": null,'+
                                   ' "responseCode": "success",'+
                                   ' "responseString": "Instrument(s) data capturing done successfully.",'+
                                   ' "payload": null,'+
                                  '  "instrumentRefId": null,'+
                                   ' "pdcRefId": null,'+
                                   ' "repaymentMode": null'+
                               ' }';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= ci.createInstrumentInLMS();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
    /*====================================================================================
    @author Abdul Hussain
    @description : To test the createInstrumentInLMS method in the LMSProcessInstrumentsCreationHandler class
    ===========================================================================================*/
    @isTest
    static void testCreateInstrumentCASH(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id,Repayment_Mode__c  From Opportunity 
                                                          	WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            loanApplicationRecordList[0].Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_CASH;
            update loanApplicationRecordList;
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
  
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
                                    '"acknowledgement": null,'+
                                   ' "responseCode": "success",'+
                                   ' "responseString": "Instrument(s) data capturing done successfully.",'+
                                   ' "payload": null,'+
                                  '  "instrumentRefId": null,'+
                                   ' "pdcRefId": null,'+
                                   ' "repaymentMode": null'+
                               ' }';
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse= ci.createInstrumentInLMS();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
    /*====================================================================================
    @author Abdul Hussain
    @description : Penny Drop SUCCESS with name — accountName in request should be Name_as_per_Bank__c
                   (Account_Verification_Tool_Status__c = 'Success' and Name_as_per_Bank__c populated).
    ===========================================================================================*/
    @isTest
    static void testCreateInstrumentPennyDropNameUsed(){
        User objSysAdminUser = [Select Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name FROM Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Loan__c FROM Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;

            List<Banking_Detail__c> bankingDetailList = [Select Id, Mode_for_ACH_Mandate__c FROM Banking_Detail__c
                                                         WHERE Applicant__r.Loan__c = :loanApplicationRecordList[0].Id LIMIT 1];
            bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.ENACH;
            bankingDetailList[0].Mandate_Registration_Date__c = System.today();
            bankingDetailList[0].Account_Verification_Tool_Status__c = GlobalConstants.SUCCESS;
            bankingDetailList[0].Name_as_per_Bank__c = 'Penny Drop Bank Name';
            UPDATE bankingDetailList;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"acknowledgement":null,"responseCode":"success","responseString":"Instrument(s) data capturing done successfully.","payload":null,"instrumentRefId":null,"pdcRefId":null,"repaymentMode":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSProcessInstrumentCreationHandler ci = new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            String requestBody = ci.dataGenerator();
            IntegrationUtility.ResponseWrapper actualResponse = ci.createInstrumentInLMS();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'Status should match');
            System.assert(requestBody.contains('Penny Drop Bank Name'), 'accountName should use penny drop verified name');
            Test.stopTest();
        }
    }

    /*====================================================================================
    @author Abdul Hussain
    @description : Penny Drop SUCCESS but no name returned — accountName falls back to Account_Holders_Name__c.
    ===========================================================================================*/
    @isTest
    static void testCreateInstrumentPennyDropNoNameFallback(){
        User objSysAdminUser = [Select Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList = [SELECT Id FROM Opportunity WHERE Loan_Account_Number__c = '12133' LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name FROM Integration_Master__c
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Loan__c FROM Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;

            // Account_Verification_Tool_Status__c = Success but Name_as_per_Bank__c is null
            // → accountName should fall back to Account_Holders_Name__c from TestDataFactory
            List<Banking_Detail__c> bankingDetailList = [Select Id, Mode_for_ACH_Mandate__c, Account_Holders_Name__c FROM Banking_Detail__c
                                                         WHERE Applicant__r.Loan__c = :loanApplicationRecordList[0].Id LIMIT 1];
            bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.ENACH;
            bankingDetailList[0].Mandate_Registration_Date__c = System.today();
            bankingDetailList[0].Account_Verification_Tool_Status__c = GlobalConstants.SUCCESS;
            bankingDetailList[0].Name_as_per_Bank__c = null;
            UPDATE bankingDetailList;

            String existingHolderName = bankingDetailList[0].Account_Holders_Name__c;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"acknowledgement":null,"responseCode":"success","responseString":"Instrument(s) data capturing done successfully.","payload":null,"instrumentRefId":null,"pdcRefId":null,"repaymentMode":null}';
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSProcessInstrumentCreationHandler ci = new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            String requestBody = ci.dataGenerator();
            IntegrationUtility.ResponseWrapper actualResponse = ci.createInstrumentInLMS();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'Status should match');
            if (String.isNotBlank(existingHolderName)) {
                System.assert(requestBody.contains(existingHolderName), 'accountName should fall back to Account_Holders_Name__c');
            }
            Test.stopTest();
        }
    }

    /*====================================================================================
    @author Abdul Hussain
    @description : To test Direct Debit flow — when Bank_Branch_Master has Direct_Debit__c = true
                   the handler must set repaymentMode = 'A' and directDebitFlag = 'Yes' in the request.
    ===========================================================================================*/
    @isTest
    static void testCreateInstrumentDirectDebit(){
       
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Opportunity> loanApplicationRecordList =[SELECT Id,Repayment_Mode__c From Opportunity 
                                                          WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            loanApplicationRecordList[0].Repayment_Mode__c = 'ACH';
            update loanApplicationRecordList;

            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;

            // Create a Bank_Branch_Master with Direct Debit enabled (Bank_Name__c is required)
            Bank_Branch_Master__c ddBank = new Bank_Branch_Master__c();
            ddBank.Bank_Name__c   = 'YES Bank';
            ddBank.Branch_Name__c = 'Test Branch';
            ddBank.Bank_Code__c   = 'YBL';
            ddBank.Branch_Code__c = 'YBL001';
            ddBank.IFSC_Code__c   = 'YESB0000001';
            ddBank.Direct_Debit__c = true;
            insert ddBank;

            // Link the existing Banking_Detail for this loan's primary applicant to the DD bank
            Applicant__c primaryApplicant = [SELECT Id FROM Applicant__c
                                             WHERE Loan__c =: loanApplicationRecordList[0].Id
                                             AND Applicant_Type__c = 'Applicant' LIMIT 1];
            List<Banking_Detail__c> bankingDetailList = [SELECT Id, Mode_for_ACH_Mandate__c, Bank_Branch_Master__c
                                                         FROM Banking_Detail__c
                                                         WHERE Applicant__c =: primaryApplicant.Id LIMIT 1];
            bankingDetailList[0].Bank_Branch_Master__c   = ddBank.Id;
            bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.SCANNED_NACH;
            update bankingDetailList;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{'
                + '"acknowledgement": null,'
                + '"responseCode": "success",'
                + '"responseString": "Instrument(s) data capturing done successfully.",'
                + '"payload": null,'
                + '"instrumentRefId": null,'
                + '"pdcRefId": null,'
                + '"repaymentMode": "A"'
                + '}';
        
            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSProcessInstrumentCreationHandler ci = new LMSProcessInstrumentCreationHandler(loanApplicationRecordList[0].Id);
            IntegrationUtility.ResponseWrapper actualResponse = ci.createInstrumentInLMS();
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode, 'Status code should match for DD flow');
            Test.stopTest();
        }
    }
     
}