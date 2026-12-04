/**
 * @description       : Test Class for DisbursalhandlerSchedulable
 * @author            : Krishna Chandra
 * @group             : 
 * @last modified on  : 17-02-2024
 * @last modified by  : Krishna Chandra Talluri
**/
@isTest
public class DisbursalHandlerSchedulableTest {
    
    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

    @TestSetup
    static void makeData(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.DO_Issuance_Date__c = System.today()+ 2;
        opp.Disbursement_Type__c= GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        opp.LMS_Integration_Status__c ='Not Started';
        opp.TA_Adjustment_Enquiry_ID__c ='';
        opp.Disbursement_To__c ='Dealer';
		opp.Disbursement_Type__c = 'TA adjustment';
        opp.stagename='DO Issuance';
        opp.sub_stage__C = 'DO Issued';
        opp.Loan_Account_Number__c ='12133';
        opp.Repayment_Mode__c = 'ACH';
        Insert opp;
        
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,opp.Id);
        loanApplicant[0].Applicant_Type__c ='Applicant';
        Insert loanApplicant;
        
        List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, opp.Id);
        bankingDetailsList[0].Applicant__c = loanApplicant[0].Id;
        Id bdRecordTypeId = Schema.SObjectType.Banking_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Banking_Detail').getRecordTypeId();
        bankingDetailsList[0].recordTypeId = bdRecordTypeId;
        Insert bankingDetailsList;
        
        Id repaymentRecordTypeId = Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        List<Repayment_Detail__c> applicantRD = TestDataFactory.createRepaymentDetailRecords(1,  opp.Id);
        List<Repayment_Detail__c> allRepayments = new List<Repayment_Detail__c>{applicantRD[0]};
        applicantRD[0].recordTypeId = repaymentRecordTypeId;
        insert allRepayments;
        
        List<Repayment_Schedule__c> schedule = TestDataFactory.createRepaymentScheduleRecords(1,allRepayments[0].Id);
        insert schedule;
        
        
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
        insert var;
        
        Loan_Asset__c loanAsset = new Loan_Asset__c();
        loanAsset.Name = 'ASSET-0000000'+1;
        loanAsset.Variant__c = var.Id;
        loanAsset.Asset_Cost__c = 1809767;
        loanAsset.Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAsset.Loan__c = opp.Id;    
		loanAsset.LMS_Collateral_Number__c ='COLL00207905';
        insert loanAsset;
        
        Add_On_Product__c obAddOn = new Add_On_Product__c();
        obAddOn.Loan__c = opp.Id;
        obAddOn.Name = 'Mahindra Arogya Suraksha';
        obAddOn.Add_On_Product_Type__c = 'Insurance';
        obAddOn.Add_to_Loan__c  = 'Yes';
        obAddOn.Is_Active__c = true;
        obAddOn.add_on_funding_amount__c = 450.50;
        obAddOn.Relation_with_Applicant__c = 'Son';
        obAddOn.Applicant__c = loanApplicant[0].Id;
        obAddOn.Product__c = '7';
        insert obAddOn;
        
        
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name ='LMS_CreateInstrument_API';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/finnone/v1/processInstrumentCreation';
        
        
        Integration_Master__c objIntMasterdisbursal = new Integration_Master__c();
        objIntMasterdisbursal.Name = 'LMS_Disbursal_API';
        objIntMasterdisbursal.Http_Method__c = 'POST';
        objIntMasterdisbursal.End_Point_URL__c = 'callout:APIGee_Credentials/finnone/v1/handleSubsequentDisbursalRequest';
        objIntMasterdisbursal.Content_Type__c = 'application/json';
        
        Insert new List<Integration_Master__c>{intgMaster,objIntMasterdisbursal};
            
        
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
    }
    /**
    * @description 
    * @author Krishna Chandra Talluri | 17-02-2024 
    **/
    @isTest
    static void testScheduleMethod(){   
        String expr = '0 0 23 * * ?';      
        Id jobId ;  
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        Opportunity opp =[Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        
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
        
        DisbursalHandlerSchedulable myClass = new DisbursalHandlerSchedulable(opp.Id,GlobalConstants.LMS_DISBURSAL_API);
        System.runAs(objSysAdminUser){
            Test.startTest();
            jobId = system.schedule('Test Sched', expr, myClass);
            Test.stopTest();
        }
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, 
                          NextFireTime
                          FROM CronTrigger WHERE id = :jobId];
        Assert.areEqual(expr, 
                        ct.CronExpression,'Cron Expression is same');
    }
    
    
    @isTest
    static void testCreateInstrument(){
        
        String expr = '0 0 23 * * ?'; 
        Id jobId;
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
                                                    From Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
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
            DisbursalHandlerSchedulable myClass = new DisbursalHandlerSchedulable(loanApplicationRecordList[0].Id,GlobalConstants.LMS_CREATE_INSTRUMENT_API);
            jobId = system.schedule('Test Sched', expr, myClass);
            Test.stopTest();  
        }
    }
    
    @isTest
    static void testCreateInstrumentException(){
        
        String expr = '0 0 23 * * ?'; 
        Id jobId;
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            
            List<Opportunity> loanApplicationRecordList =[SELECT Id,Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
            loanApplicationRecordList[0].Repayment_Mode__c = null;
            Update loanApplicationRecordList;
            
            system.debug('receiptRecordList'+loanApplicationRecordList);
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			objIntgChecklist.Loan__c = loanApplicationRecordList[0].Id;
            update objIntgChecklist;
            
            List<Banking_Detail__c> bankingDetailList =[Select Id,IFSC_Code__c, Account_Holders_Name__c, Account_Number__c,UMRN_Number__c,
                                                    Mandate_Status__c,Mandate_Registration_Date__c,Mode_for_ACH_Mandate__c 
                                                    From Banking_Detail__c  WHERE CreatedDate = TODAY LIMIT 1];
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
            DisbursalHandlerSchedulable myClass = new DisbursalHandlerSchedulable(loanApplicationRecordList[0].Id,GlobalConstants.LMS_CREATE_INSTRUMENT_API);
            jobId = system.schedule('Test Sched', expr, myClass);
            Test.stopTest();  
        }
    }

    @isTest
    static void testDisbursalErrorResponsePath(){
        String expr = '0 0 23 * * ?';
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        Opportunity opp = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{'+
                                '  "successMessage": null,'+
                                '  "errorDescription": "Disbursal failed"'+
                              ' }';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        System.runAs(objSysAdminUser){
            Test.startTest();
            system.schedule(
                'Test Sched Error Path',
                expr,
                new DisbursalHandlerSchedulable(opp.Id, GlobalConstants.LMS_DISBURSAL_API)
            );
            Test.stopTest();
        }
    }

    @isTest
    static void testThreeArgConstructorWithNonTargetJob(){
        Opportunity opp = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];

        Test.startTest();
        new DisbursalHandlerSchedulable(
            opp.Id,
            'UNUSED_JOB_FOR_COVERAGE',
            opp.Id
        ).execute(null);
        Test.stopTest();
    }

    private static IntegrationUtility.ResponseWrapper getDisbursalSuccessResponse(){
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{'+
                                '  "successMessage": "Disbursal Operation Initiated Successfully",'+
                                '  "errorDescription": null'+
                              ' }';
        return mockResponse;
    }

    private static IntegrationUtility.ResponseWrapper getInstrumentResponse(String responseCode){
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{'+
                                '"acknowledgement": null,'+
                                '"responseCode": "'+responseCode+'",'+
                                '"responseString": "Instrument(s) data capturing done successfully.",'+
                                '"payload": null,'+
                                '"instrumentRefId": null,'+
                                '"pdcRefId": null,'+
                                '"repaymentMode": null'+
                              '}';
        return mockResponse;
    }

    private static void linkInstrumentChecklist(Id opportunityId){
        Integration_Master__c objIntgMaster = [Select Id from Integration_Master__c WHERE Name=:GlobalConstants.LMS_CREATE_INSTRUMENT_API LIMIT 1];
        Integration_Checklist__c objIntgChecklist = [Select Id, Loan__c from Integration_Checklist__c WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
        objIntgChecklist.Loan__c = opportunityId;
        update objIntgChecklist;
    }

    private static void runSchedulable(Id opportunityId, String apiName, Id relatedLoanApplicationId){
        String expr = '0 0 23 * * ?';
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser){
            Test.startTest();
            if(relatedLoanApplicationId == null){
                system.schedule('Test Sched ' + apiName + String.valueOf(System.now().getTime()), expr, new DisbursalHandlerSchedulable(opportunityId, apiName));
            } else{
                system.schedule('Test Sched ' + apiName + String.valueOf(System.now().getTime()), expr, new DisbursalHandlerSchedulable(opportunityId, apiName, relatedLoanApplicationId));
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testDisbursalSuccessWithNullRelatedLoan(){
        Opportunity opp = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(getDisbursalSuccessResponse()));
        runSchedulable(opp.Id, GlobalConstants.LMS_DISBURSAL_API, null);
    }

    @isTest
    static void testDisbursalSuccessWithRelatedLoan(){
        Opportunity opp = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        List<Related_Loan_Application__c> relatedLoans = TestDataFactory.createRelatedLoanApplication(1, opp.Id, GlobalConstants.LMS_DISBURSAL_API_INITIATED);
        insert relatedLoans;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(getDisbursalSuccessResponse()));
        runSchedulable(opp.Id, GlobalConstants.LMS_DISBURSAL_API, relatedLoans[0].Id);
    }

    @isTest
    static void testCreateInstrumentFailureResponseAndEligibilityByEMandate(){
        Opportunity opp = [Select Id, Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
        linkInstrumentChecklist(opp.Id);

        opp.Repayment_Mode__c = 'ACH';
        update opp;

        List<Banking_Detail__c> bankingDetailList =[Select Id, Mandate_Status__c, Mode_for_ACH_Mandate__c From Banking_Detail__c Where CreatedDate = TODAY LIMIT 1];
        bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.EMANDATE;
        bankingDetailList[0].Mandate_Status__c = GlobalConstants.ACTIVE;
        update bankingDetailList;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(getInstrumentResponse('failure')));
        runSchedulable(opp.Id, GlobalConstants.LMS_CREATE_INSTRUMENT_API, null);
    }

    @isTest
    static void testCreateInstrumentSuccessForIBT(){
        Opportunity opp = [Select Id, Contract_Type__c, Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
        linkInstrumentChecklist(opp.Id);
        opp.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
        opp.Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_CASH;
        update opp;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(getInstrumentResponse('success')));
        runSchedulable(opp.Id, GlobalConstants.LMS_CREATE_INSTRUMENT_API, null);
    }

    @isTest
    static void testCreateInstrumentSuccessWithRelatedLoanUpdate(){
        Opportunity opp = [Select Id, Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
        linkInstrumentChecklist(opp.Id);
        opp.Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_CASH;
        update opp;

        List<Related_Loan_Application__c> relatedLoans = TestDataFactory.createRelatedLoanApplication(1, opp.Id, GlobalConstants.LMS_CREATE_INSTRUMENT_API_ERROR);
        insert relatedLoans;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(getInstrumentResponse('success')));
        runSchedulable(opp.Id, GlobalConstants.LMS_CREATE_INSTRUMENT_API, relatedLoans[0].Id);
    }

    @isTest
    static void testCreateInstrumentSuccessWithoutRelatedLoan(){
        Opportunity opp = [Select Id, Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
        linkInstrumentChecklist(opp.Id);
        opp.Repayment_Mode__c = GlobalConstants.REPAYMENT_MODE_CASH;
        update opp;

        delete [Select Id from Related_Loan_Application__c where Parent_Loan_Application__c = :opp.Id];
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(getInstrumentResponse('success')));
        runSchedulable(opp.Id, GlobalConstants.LMS_CREATE_INSTRUMENT_API, null);
    }

    @isTest
    static void testCreateInstrumentEligibilityByUPIPath(){
        Opportunity opp = [Select Id, Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
        linkInstrumentChecklist(opp.Id);
        opp.Repayment_Mode__c = 'ACH';
        update opp;

        List<Banking_Detail__c> bankingDetailList =[Select Id, Mandate_Status__c, Mode_for_ACH_Mandate__c From Banking_Detail__c LIMIT 1];
        bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.UPI;
        bankingDetailList[0].Mandate_Status__c = GlobalConstants.ACCEPTED;
        update bankingDetailList;

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(getInstrumentResponse('failure')));
        runSchedulable(opp.Id, GlobalConstants.LMS_CREATE_INSTRUMENT_API, null);
    }

    @isTest
    static void testCreateInstrumentEligibilityEvaluatesDuplicateActiveCheck(){
        Opportunity opp = [Select Id, Repayment_Mode__c From Opportunity WHERE Loan_Account_Number__c ='12133' LIMIT 1];
        linkInstrumentChecklist(opp.Id);
        opp.Repayment_Mode__c = 'ACH';
        update opp;

        List<Banking_Detail__c> bankingDetailList = [Select Id, Mandate_Status__c, Mode_for_ACH_Mandate__c From Banking_Detail__c LIMIT 1];
        bankingDetailList[0].Mode_for_ACH_Mandate__c = GlobalConstants.ENACH;
        bankingDetailList[0].Mandate_Status__c = null;
        update bankingDetailList;

        runSchedulable(opp.Id, GlobalConstants.LMS_CREATE_INSTRUMENT_API, null);
    }
}