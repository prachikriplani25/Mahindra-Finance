/**
** @author        Apoorva
** @date          03/10/2023
** @description   Test class for GSTIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva      03/10/2023     UDBTEY-3241      Initial Version
*/
@isTest
public class GSTIntegrationHandlerTest {
    
    /********************************************************
* @description To created test data
*/
    @testSetup
    public static void testSetup(){
        
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 2);
        lstSysAdminUser[0].IsActive = true;
lstSysAdminUser[1].IsActive = true;
        insert lstSysAdminUser;
        
        
        // Permission Set Assignment data
        List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
        List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
        // Check and assign missing permission sets to users
        List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
            SELECT AssigneeId FROM PermissionSetAssignment 
            WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions') 
        ) and (ID =:lstSysAdminUser)];
        
        System.runAs( lstSysAdminUser[0]){
            
            for (User user : usersWithoutPermissionSets) {
                permAssignList.add(TestDataFactory.assignPermissionSet('Underwriter', user.Id));
                permAssignList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', user.Id));               
                permAssignList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', user.Id)); 
                permAssignList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', user.Id)); 
            }
            insert permAssignList;
            
            
        }   
        System.runAs( lstSysAdminUser[1]){
        // Create test data
      
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '9001';
        insert accList;
        Test.startTest();
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Pre-DO';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].AccountId = accList[0].Id;
        insert oppList;
            
        String STATE_CODE = '27';
        State_GST__c stateGST = new State_GST__c();
        stateGST.State_Code__c = STATE_CODE;
        stateGST.GST_State_Code__c = STATE_CODE;
        insert stateGST;
            
        Test.stopTest();
          List<Integration_Master__c> lstIntegrationMaster = TestDataFactory.createIntegrationMastereGST(1);
        insert lstIntegrationMaster;
        
        List<Integration_Checklist__c> lstIntegrationChecklist = TestDataFactory.createIntegrationChecklisteGST(1,lstIntegrationMaster[0].Id);
        lstIntegrationChecklist[0].Loan__c = oppList[0].Id;
        insert lstIntegrationChecklist;
        
        Charge_Master__c chargeMaster = new Charge_Master__c();
        chargeMaster.Transaction_Type__c = 'Disbursal Initiation';
        chargeMaster.Status__c = 'Active';
        chargeMaster.Charge_Id__c = '5200360';
        chargeMaster.Charge_Code_Id__c = '5200360';
        insert chargeMaster;
        
        List<Loan_Charge__c> lstLoanCharge = TestDataFactory.createLoanCharRecords(3,oppList[0].Id,chargeMaster.Id);
        
        insert lstLoanCharge;
        List<Loan_Asset__c> loanAssetRec = TestDataFactory.createloanAssetRecords(1);
        loanAssetRec[0].Loan__c = oppList[0].Id;
        Insert loanAssetRec;
        List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id );
        insert lstApplicant;
        List<Address__c> lstAddress = TestDataFactory.createLoanApplicantAdd(1,lstApplicant[0].Id);
        insert lstAddress;
        }
        
    }
    
    /********************************************************
* @description To test Positive sceanrio covering Successfull GST Integration to get GST.
*/
    @isTest
    public static void testGSTIntegration(){
        
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        objSysAdminUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        update objSysAdminUser;

        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
       
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{"success":true,"statusCode":"200","message":"","result":{"GSTOnlyWebServiceV14Response":{"returnData":{"servicecode":"","sgstaccountnumber":"","sourcebranch":"","sourcestate":38,"sourcesystem":1103,"successstatus":1,"systemcfield1":"","systemcfield2":"","systemcfield3":"","systemcfield4":"","systemcfield5":"","systemdfield1":"2023-10-03T13:17:10.339+05:30","taxsplitinsourcesystem":"","transactioncode":"R","transactiondate":"2023-10-03T13:17:10+05:30","transactionexempt":"N","transactionindicator":"C","transactionpricedcharge":100,"transactiontype":"INTRA","transactionuid":"b698216d-5627-4252-bfff-2655fb2096ac","usercfield1":"","usercfield2":"","usercfield3":"","usercfield4":"","usercfield5":"","userdepartment":"","utgstaccountnumber":"1780438UGST","utgstamount":7.63,"utgstrate":9,"totalinvoicevalue":100,"cessapplicableyn":"","businessunit":"","gstrfield1":"","gstrfield2":"","gstrfield3":"","gstrfield4":"","gstrfield5":"","gstrfield6":"","gstrfield7":"","gstrfield8":"","gstrfield9":1,"gstrfield10":"OTH","gstrfield11":1,"gstrfield12":"","gstrfield13":"","gstrfield14":"","gstrfield15":"N","usercfield6":"","usercfield7":"","usercfield8":"","usercfield9":"","usercfield10":"","usercfield11":"","usercfield12":"","accountexempt":"N","accountid":"","actualuserid":"","bankname":"MAHINDRA & MAHINDRA FINANCIAL SERVICES LTD, LEH","branchexempt":"N","cgstaccountnumber":"1780238CGST","cgstamount":7.63,"cgstrate":9,"cgstsgstutgststate":38,"channel":"","chargeinclusiveoftax":"Y","currencycode":"INR","customerexempt":"N","customerid":"","customername":"Srinivasan Ganamulla","destinationbranch":"","destinationstate":38,"failurereason":"","glaccountid":"","glbranch":"","gstexempted":"N","gstexemptreason":"GST Exemption is not applicable","gstin":"","gstinofbank":"38AAACM2931R1Z0","gstinvoicedate":"2023-10-03T13:17:10+05:30","gstinvoicenumber":"","gstrate":18,"gsttaxamount":15.26,"igstaccountnumber":"","invoicetype":"","originalinvoicenumber":"","originaltransactionid":"","relatedentity":"N","requestdate":"2023-10-03T13:17:10.229+05:30","requesttype":"E","revenueaccountnumber":"","reversaltransactionflag":"N","sac":997111,"sacdescription":"Central banking services","servicechargeexempt":"N","usercfield13":"","usercfield14":"","usercfield15":"","taxroundingdifference":0}}}}';
            lstIntegrationMaster[0].Mock_Response__c = '{"success":true,"statusCode":"200","message":"","result":{"GSTOnlyWebServiceV14Response":{"returnData":{"servicecode":"","sgstaccountnumber":"","sourcebranch":"","sourcestate":38,"sourcesystem":1103,"successstatus":1,"systemcfield1":"","systemcfield2":"","systemcfield3":"","systemcfield4":"","systemcfield5":"","systemdfield1":"2023-10-03T13:17:10.339+05:30","taxsplitinsourcesystem":"","transactioncode":"R","transactiondate":"2023-10-03T13:17:10+05:30","transactionexempt":"N","transactionindicator":"C","transactionpricedcharge":100,"transactiontype":"INTRA","transactionuid":"b698216d-5627-4252-bfff-2655fb2096ac","usercfield1":"","usercfield2":"","usercfield3":"","usercfield4":"","usercfield5":"","userdepartment":"","utgstaccountnumber":"1780438UGST","utgstamount":7.63,"utgstrate":9,"totalinvoicevalue":100,"cessapplicableyn":"","businessunit":"","gstrfield1":"","gstrfield2":"","gstrfield3":"","gstrfield4":"","gstrfield5":"","gstrfield6":"","gstrfield7":"","gstrfield8":"","gstrfield9":1,"gstrfield10":"OTH","gstrfield11":1,"gstrfield12":"","gstrfield13":"","gstrfield14":"","gstrfield15":"N","usercfield6":"","usercfield7":"","usercfield8":"","usercfield9":"","usercfield10":"","usercfield11":"","usercfield12":"","accountexempt":"N","accountid":"","actualuserid":"","bankname":"MAHINDRA & MAHINDRA FINANCIAL SERVICES LTD, LEH","branchexempt":"N","cgstaccountnumber":"1780238CGST","cgstamount":7.63,"cgstrate":9,"cgstsgstutgststate":38,"channel":"","chargeinclusiveoftax":"Y","currencycode":"INR","customerexempt":"N","customerid":"","customername":"Srinivasan Ganamulla","destinationbranch":"","destinationstate":38,"failurereason":"","glaccountid":"","glbranch":"","gstexempted":"N","gstexemptreason":"GST Exemption is not applicable","gstin":"","gstinofbank":"38AAACM2931R1Z0","gstinvoicedate":"2023-10-03T13:17:10+05:30","gstinvoicenumber":"","gstrate":18,"gsttaxamount":15.26,"igstaccountnumber":"","invoicetype":"","originalinvoicenumber":"","originaltransactionid":"","relatedentity":"N","requestdate":"2023-10-03T13:17:10.229+05:30","requesttype":"E","revenueaccountnumber":"","reversaltransactionflag":"N","sac":997111,"sacdescription":"Central banking services","servicechargeexempt":"N","usercfield13":"","usercfield14":"","usercfield15":"","taxroundingdifference":0}}}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            GSTFlowInvocable.InputVariables inputvarSendBack = new GSTFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            GSTIntegrationHandler handler = new GSTIntegrationHandler();
           
           List<GSTFlowInvocable.OutputVariables> resultOutputVariables =  GSTFlowInvocable.getGSTDetails(new List<GSTFlowInvocable.InputVariables>{inputvarSendBack});
           
            GSTIntegrationHandler.createChecklist(lstIntegrationChecklist);
             
            Test.stopTest();
        }
       lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id LIMIT 1 ];
        System.AssertEquals(lstLoanCharge[0].GST_Amount__c,15.26);
      
    }
    
    /********************************************************
* @description To test GST API Response other than 200
*/
    @isTest
    public static void testGSTIntegrationNegativeScenario1(){
        
        
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id from Integration_Checklist__c LIMIT 1];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' LIMIT 1];
        objSysAdminUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            
            mockResponse.response = '{"success":true,"statusCode":"S101","message":"","result":{"GSTOnlyWebServiceV14Response":{"returnData":{"servicecode":"","sgstaccountnumber":"","sourcebranch":"","sourcestate":"MUMBAI","sourcesystem":1103,"successstatus":0,"systemcfield1":"","systemcfield2":"","systemcfield3":"","systemcfield4":"","systemcfield5":"","systemdfield1":"2023-10-03T14:47:53.332+05:30","taxsplitinsourcesystem":"","transactioncode":"","transactiondate":"2023-10-03T14:47:53+05:30","transactionexempt":"N","transactionindicator":"C","transactionpricedcharge":100,"transactiontype":"","transactionuid":"77c004bf-279d-4080-a121-e8566179039d","usercfield1":"","usercfield2":"","usercfield3":"","usercfield4":"","usercfield5":"","userdepartment":"","utgstaccountnumber":"","cessapplicableyn":"","businessunit":"","gstrfield1":"","gstrfield2":"","gstrfield3":"","gstrfield4":"","gstrfield5":"","gstrfield6":"","gstrfield7":"","gstrfield8":"","gstrfield9":1,"gstrfield10":"OTH","gstrfield11":1,"gstrfield12":"","gstrfield13":"","gstrfield14":"","gstrfield15":"N","usercfield6":"","usercfield7":"","usercfield8":"","usercfield9":"","usercfield10":"","usercfield11":"","usercfield12":"","accountexempt":"N","accountid":"","actualuserid":"","bankname":"","branchexempt":"N","cgstaccountnumber":"","cgstsgstutgststate":"","channel":"","chargeinclusiveoftax":"Y","currencycode":"INR","customerexempt":"N","customerid":"","customername":"Srinivasan  Ganamulla","destinationbranch":"","destinationstate":38,"failurereason":"379814 - Invalid Source State","glaccountid":"","glbranch":"","gstexempted":"","gstexemptreason":"","gstin":"","gstinofbank":"","gstinvoicenumber":"","igstaccountnumber":"","invoicetype":"","originalinvoicenumber":"","originaltransactionid":"","relatedentity":"N","requestdate":"2023-10-03T14:47:53.306+05:30","requesttype":"E","revenueaccountnumber":"","reversaltransactionflag":"N","sac":997111,"sacdescription":"","servicechargeexempt":"N","usercfield13":"","usercfield14":"","usercfield15":""}}}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            GSTFlowInvocable.InputVariables inputvarSendBack = new GSTFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<GSTFlowInvocable.OutputVariables> resultOutputVariables =  GSTFlowInvocable.getGSTDetails(new List<GSTFlowInvocable.InputVariables>{inputvarSendBack});
            
            Test.stopTest();
        }
        lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        
        System.AssertNotEquals(lstLoanCharge[0].GST_Amount__c == 15.26,true);
    }
    
    /********************************************************
* @description To test GST API Response other than 200
*/
    @isTest
    public static void testGSTIntegrationNegativeScenario2(){
        
        
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id from Integration_Checklist__c LIMIT 1];
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' LIMIT 1];
        objSysAdminUser.IsActive = true;
        objSysAdminUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        update objSysAdminUser;
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            
            mockResponse.response = '{"success":true,"statusCode":"37984","message":"","result":{"GSTOnlyWebServiceV14Response":{"returnData":{"servicecode":"","sgstaccountnumber":"","sourcebranch":"","sourcestate":"MUMBAI","sourcesystem":1103,"successstatus":0,"systemcfield1":"","systemcfield2":"","systemcfield3":"","systemcfield4":"","systemcfield5":"","systemdfield1":"2023-10-03T14:47:53.332+05:30","taxsplitinsourcesystem":"","transactioncode":"","transactiondate":"2023-10-03T14:47:53+05:30","transactionexempt":"N","transactionindicator":"C","transactionpricedcharge":100,"transactiontype":"","transactionuid":"77c004bf-279d-4080-a121-e8566179039d","usercfield1":"","usercfield2":"","usercfield3":"","usercfield4":"","usercfield5":"","userdepartment":"","utgstaccountnumber":"","cessapplicableyn":"","businessunit":"","gstrfield1":"","gstrfield2":"","gstrfield3":"","gstrfield4":"","gstrfield5":"","gstrfield6":"","gstrfield7":"","gstrfield8":"","gstrfield9":1,"gstrfield10":"OTH","gstrfield11":1,"gstrfield12":"","gstrfield13":"","gstrfield14":"","gstrfield15":"N","usercfield6":"","usercfield7":"","usercfield8":"","usercfield9":"","usercfield10":"","usercfield11":"","usercfield12":"","accountexempt":"N","accountid":"","actualuserid":"","bankname":"","branchexempt":"N","cgstaccountnumber":"","cgstsgstutgststate":"","channel":"","chargeinclusiveoftax":"Y","currencycode":"INR","customerexempt":"N","customerid":"","customername":"Srinivasan  Ganamulla","destinationbranch":"","destinationstate":38,"failurereason":"379814 - Invalid Source State","glaccountid":"","glbranch":"","gstexempted":"","gstexemptreason":"","gstin":"","gstinofbank":"","gstinvoicenumber":"","igstaccountnumber":"","invoicetype":"","originalinvoicenumber":"","originaltransactionid":"","relatedentity":"N","requestdate":"2023-10-03T14:47:53.306+05:30","requesttype":"E","revenueaccountnumber":"","reversaltransactionflag":"N","sac":997111,"sacdescription":"","servicechargeexempt":"N","usercfield13":"","usercfield14":"","usercfield15":""}}}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            GSTFlowInvocable.InputVariables inputvarSendBack = new GSTFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<GSTFlowInvocable.OutputVariables> resultOutputVariables =  GSTFlowInvocable.getGSTDetails(new List<GSTFlowInvocable.InputVariables>{inputvarSendBack});
            
            Test.stopTest();
        }
        lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        
        System.AssertNotEquals(lstLoanCharge[0].GST_Amount__c == 15.26,true);
    }
    
    /********************************************************
* @description To test GST API Response other than 200
*/
    @isTest
    public static void testGSTIntegration400(){
        
        
        
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        
        
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id from Integration_Checklist__c LIMIT 1];

        
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' LIMIT 1];
        objSysAdminUser.IsActive = true;
        objSysAdminUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        update objSysAdminUser;
        
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response ='{"success":false,"statusCode":"400","message":"","result":{"GSTOnlyWebServiceV14Response":{"returnData":{"servicecode":"","sgstaccountnumber":"","sourcebranch":"","successstatus":1,"systemcfield1":"","systemcfield2":"","systemcfield3":"","systemcfield4":"","systemcfield5":"","systemdfield1":"2023-10-03T13:17:10.339+05:30","taxsplitinsourcesystem":"","transactioncode":"R","transactiondate":"2023-10-03T13:17:10+05:30","transactionexempt":"N","transactionindicator":"C","transactionpricedcharge":100,"transactiontype":"INTRA","transactionuid":"b698216d-5627-4252-bfff-2655fb2096ac","usercfield1":"","usercfield2":"","usercfield3":"","usercfield4":"","usercfield5":"","userdepartment":"","utgstaccountnumber":"1780438UGST","utgstamount":7.63,"utgstrate":9,"totalinvoicevalue":100,"cessapplicableyn":"","businessunit":"","gstrfield1":"","gstrfield2":"","gstrfield3":"","gstrfield4":"","gstrfield5":"","gstrfield6":"","gstrfield7":"","gstrfield8":"","gstrfield9":1,"gstrfield10":"OTH","gstrfield11":1,"gstrfield12":"","gstrfield13":"","gstrfield14":"","gstrfield15":"N","usercfield6":"","usercfield7":"","usercfield8":"","usercfield9":"","usercfield10":"","usercfield11":"","usercfield12":"","accountexempt":"N","accountid":"","actualuserid":"","bankname":"MAHINDRA & MAHINDRA FINANCIAL SERVICES LTD, LEH","branchexempt":"N","cgstaccountnumber":"1780238CGST","cgstamount":7.63,"cgstrate":9,"cgstsgstutgststate":38,"channel":"","chargeinclusiveoftax":"Y","currencycode":"INR","customerexempt":"N","customerid":"","customername":"Srinivasan Ganamulla","destinationbranch":"","destinationstate":38,"failurereason":"","glaccountid":"","glbranch":"","gstexempted":"N","gstexemptreason":"GST Exemption is not applicable","gstin":"","gstinofbank":"38AAACM2931R1Z0","gstinvoicedate":"2023-10-03T13:17:10+05:30","gstinvoicenumber":"","gstrate":18,"gsttaxamount": 0.00,"igstaccountnumber":"","invoicetype":"","originalinvoicenumber":"","originaltransactionid":"","relatedentity":"N","requestdate":"2023-10-03T13:17:10.229+05:30","requesttype":"E","revenueaccountnumber":"","reversaltransactionflag":"N","sac":997111,"sacdescription":"Central banking services","servicechargeexempt":"N","usercfield13":"","usercfield14":"","usercfield15":"","taxroundingdifference":0}}}}';
            
            lstIntegrationMaster[0].Mock_Response__c = '{"success":false,"statusCode":"400","message":"","result":{"GSTOnlyWebServiceV14Response":{"returnData":{"servicecode":"","sgstaccountnumber":"","sourcebranch":"","successstatus":1,"systemcfield1":"","systemcfield2":"","systemcfield3":"","systemcfield4":"","systemcfield5":"","systemdfield1":"2023-10-03T13:17:10.339+05:30","taxsplitinsourcesystem":"","transactioncode":"R","transactiondate":"2023-10-03T13:17:10+05:30","transactionexempt":"N","transactionindicator":"C","transactionpricedcharge":100,"transactiontype":"INTRA","transactionuid":"b698216d-5627-4252-bfff-2655fb2096ac","usercfield1":"","usercfield2":"","usercfield3":"","usercfield4":"","usercfield5":"","userdepartment":"","utgstaccountnumber":"1780438UGST","utgstamount":7.63,"utgstrate":9,"totalinvoicevalue":100,"cessapplicableyn":"","businessunit":"","gstrfield1":"","gstrfield2":"","gstrfield3":"","gstrfield4":"","gstrfield5":"","gstrfield6":"","gstrfield7":"","gstrfield8":"","gstrfield9":1,"gstrfield10":"OTH","gstrfield11":1,"gstrfield12":"","gstrfield13":"","gstrfield14":"","gstrfield15":"N","usercfield6":"","usercfield7":"","usercfield8":"","usercfield9":"","usercfield10":"","usercfield11":"","usercfield12":"","accountexempt":"N","accountid":"","actualuserid":"","bankname":"MAHINDRA & MAHINDRA FINANCIAL SERVICES LTD, LEH","branchexempt":"N","cgstaccountnumber":"1780238CGST","cgstamount":7.63,"cgstrate":9,"cgstsgstutgststate":38,"channel":"","chargeinclusiveoftax":"Y","currencycode":"INR","customerexempt":"N","customerid":"","customername":"Srinivasan Ganamulla","destinationbranch":"","destinationstate":38,"failurereason":"","glaccountid":"","glbranch":"","gstexempted":"N","gstexemptreason":"GST Exemption is not applicable","gstin":"","gstinofbank":"38AAACM2931R1Z0","gstinvoicedate":"2023-10-03T13:17:10+05:30","gstinvoicenumber":"","gstrate":18,"gsttaxamount": 0.00,"igstaccountnumber":"","invoicetype":"","originalinvoicenumber":"","originaltransactionid":"","relatedentity":"N","requestdate":"2023-10-03T13:17:10.229+05:30","requesttype":"E","revenueaccountnumber":"","reversaltransactionflag":"N","sac":997111,"sacdescription":"Central banking services","servicechargeexempt":"N","usercfield13":"","usercfield14":"","usercfield15":"","taxroundingdifference":0}}}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            GSTFlowInvocable.InputVariables inputvarSendBack = new GSTFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<GSTFlowInvocable.OutputVariables> resultOutputVariables =  GSTFlowInvocable.getGSTDetails(new List<GSTFlowInvocable.InputVariables>{inputvarSendBack});
            GSTIntegrationHandler handler = new GSTIntegrationHandler();
          
            GSTIntegrationHandler.createChecklist(lstIntegrationChecklist);
            Test.stopTest();
        }
        lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        
        System.AssertNotEquals(lstLoanCharge[0].GST_Amount__c == 0.00,true);
    }
    
    /********************************************************
* @description To test GST ResponseWrapper
*/   
    @isTest
    static void testGSTCalculationResponseWrapper() {
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' LIMIT 1];
        objSysAdminUser.IsActive = true;
        objSysAdminUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        update objSysAdminUser;
        
        String sampleJson = '{"success":true,"statusCode":"200","message":"Success","result":{"GSTOnlyWebServiceV14Response":{"transactionuid":"12345","failurereason":null,"invoicetype":"TypeA","gsttaxamount":"100.00"}}}';
        System.runAs(objSysAdminUser){
            Test.startTest();
           
            GSTIntegrationHandler.GSTCalculationResponseWrapper response = GSTIntegrationHandler.GSTCalculationResponseWrapper.parse(sampleJson);
            Test.stopTest();
        
        System.assertEquals(true, response.success);
        System.assertEquals('200', response.statusCode);
        System.assertEquals('Success', response.message);
        }
    }
     /********************************************************
* @description To test GST API Response input
*/  
    @isTest
    static void testGSTInput() {
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' LIMIT 1];
        objSysAdminUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        System.runAs(objSysAdminUser){
            Test.startTest();
            
            GSTIntegrationHandler.GSTInput input = new GSTIntegrationHandler.GSTInput();
            input.requesttype = 'TypeA';
            input.sac = '12345';
            input.transactionpricedcharge = 100.00;
            input.chargeinclusiveoftax = 'Yes';
            input.transactiondate = '2023-10-03';
            input.transactionuid = '54321';
            input.sourcestate = 'StateA';
            input.destinationstate = 'StateB';
            input.currencycode = 'USD';
            input.sourcesystem = 'SystemA';
            input.relatedentity = 'EntityA';
            input.reversaltransactionflag = 'N';
            input.requestdate = '2023-10-04';
            input.customername = 'CustomerA';
            Test.stopTest();
               
        
        System.assertEquals('TypeA', input.requesttype);
        System.assertEquals('12345', input.sac);
        System.assertEquals(100.00, input.transactionpricedcharge);
        System.assertEquals('Yes', input.chargeinclusiveoftax);
        System.assertEquals('2023-10-03', input.transactiondate);
        System.assertEquals('54321', input.transactionuid);
        System.assertEquals('StateA', input.sourcestate);
        System.assertEquals('StateB', input.destinationstate);
        System.assertEquals('USD', input.currencycode);
        System.assertEquals('SystemA', input.sourcesystem);
        System.assertEquals('EntityA', input.relatedentity);
        System.assertEquals('N', input.reversaltransactionflag);
        System.assertEquals('2023-10-04', input.requestdate);
        System.assertEquals('CustomerA', input.customername);
    }
    }
    
    
}