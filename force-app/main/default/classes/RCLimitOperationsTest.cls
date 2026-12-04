/**
** @author        Krishna Chandra Talluri
** @date          19/09/2024
** @description   Test class for RCLimitOperations
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            19/09/2024       MT-2267      Initial Version
**
*/
@IsTest
public class RCLimitOperationsTest {
@testSetup
    public static void testSetup(){
        Integration_Master__c integMaster = TestDataFactory.createIntegrationMaster(1)[0];
            integMaster.Name ='RCLimitAPI';
            integMaster.Is_Mocked_Response__c = true;
			integMaster.Mock_Response__c = '{'+
                                               ' "amount": "3000000",'+
                                               ' "dealer_Code": "26469",'+
                                               ' "dealer_End_Date": "2055-12-31 00:00:00.0",'+
                                               ' "rc_Updated": "2",'+
                                               ' "count": "3",'+
                                               ' "no_Of_Busi_Done": "0",'+
                                               ' "aging_Days": "2",'+
                                               ' "max_Allowable_Lmt_Dys": "0",'+
                                               ' "rc_Pending": "1",'+
                                               ' "rc_Amt_Pending": "0"'+
                                                '}';
            insert integMaster;
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplications = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplications[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.RC_Limit_Status__c = 'Not Available';
        opp.Loan_Account_Number__c ='12133';
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Repayment_Mode__c = 'ACH';
        opp.Sector__c ='BFE';
        Insert opp;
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
        loanAsset.Dealer_Broker_Name__c = accountRecords[1].Id;
        loanAsset.Loan__c = loanApplications[0].Id;    
		loanAsset.LMS_Collateral_Number__c ='COLL00207905';
        insert loanAsset;
        System.runAs (new User(id= UserInfo.getUserId())) {
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        lstSysAdminUser[0].UserName = 'test@mmfsl.com';
        insert lstSysAdminUser;
        }
        
    }
    
     @isTest
    public static void testcallRCAPIFromFlow2(){
        Test.startTest();
        Integration_Master__c integMaster =[Select Id, Name, Is_Mocked_Response__c, Mock_Response__c FROM Integration_Master__c Where Name ='RCLimitAPI'];
        integMaster.Mock_Response__c ='{'+
                                               ' "amount": "3000",'+
                                               ' "dealer_Code": "26469",'+
                                               ' "dealer_End_Date": "2055-12-31 00:00:00.0",'+
                                               ' "rc_Updated": "2",'+
                                               ' "count": "3",'+
                                               ' "no_Of_Busi_Done": "0",'+
                                               ' "aging_Days": "2",'+
                                               ' "max_Allowable_Lmt_Dys": "0",'+
                                               ' "rc_Pending": "1",'+
                                               ' "rc_Amt_Pending": "0"'+
                                                '}';
        Update integMaster;
        List<Opportunity> oppList =[Select Id, Application_Id__c, Sanctioned_Loan_Amount__c, RC_Limit_Amount__c, RC_Limit_Count__c,
                                    RC_Limit_Days__c, RC_Utilisation_Amount__c, RC_Utilisation_Count__c, RC_Utilisation_Days__c,
                                    RC_Limit_Check_Date__c, RC_Dealer_End_Date__c, RC_Limit_Status__c, StageName, FOS_Stage__c  From Opportunity LIMIT 1];
        User testUser = [SELECT id FROM user WHERE UserName = 'test@mmfsl.com' LIMIT 1];
      	system.runAs(testUser){
            RCLimitOperations.callRCAPIFromFlow(oppList);
     	 }
        Assert.areEqual(oppList[0].RC_Limit_Status__c, 'Not Available','Status is Not available');
        Test.stopTest();
    }

    /**
    * @description Directly exercises the Queueable execute() method and constructor, which no
    * existing test calls (this class is never actually enqueued anywhere - see the class-level
    * comment noting it is unused). Calling execute() directly avoids needing System.enqueueJob,
    * and reuses the Opportunity/Loan_Asset__c already created in testSetup - no new records.
    */
    @isTest
    public static void testExecuteQueueable() {
        List<Opportunity> oppList = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        RCLimitOperations instance = new RCLimitOperations(oppList);
        instance.execute(null);
        Test.stopTest();

        System.assertEquals(oppList, instance.opptyList, 'The constructor should store the passed-in Opportunity list');
    }

    /**
    * @description Directly exercises getRCLimitForRelatedDealers' catch block. Passing a null
    * opptyList throws a NullPointerException at the isEmpty() call, which is caught internally
    * and logged rather than propagated.
    */
    @isTest
    public static void testGetRCLimitForRelatedDealers_NullList() {
        Test.startTest();
        String result = RCLimitOperations.getRCLimitForRelatedDealers(null, false);
        Test.stopTest();

        System.assertEquals(null, result, 'rcStatus should stay null since the exception is caught before it could be set');
    }

    /**
    * @description Directly exercises both branches of callRCAPIFromFlow's if/else by presetting
    * the public static rcStatus field. getRCLimitForRelatedDealers never actually reassigns
    * rcStatus (that logic is commented out in the production class), so whatever value is set
    * beforehand is simply returned unchanged and read back by callRCAPIFromFlow.
    */
    @isTest
    public static void testCallRCAPIFromFlow_BothStatusBranches() {
        List<Opportunity> oppList = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        RCLimitOperations.rcStatus = GlobalConstants.RC_LIMIT_AVAILABLE;
        List<RCLimitOperations.OutputVariables> availableResult = RCLimitOperations.callRCAPIFromFlow(oppList);

        RCLimitOperations.rcStatus = GlobalConstants.NOT_AVAILABLE;
        List<RCLimitOperations.OutputVariables> notAvailableResult = RCLimitOperations.callRCAPIFromFlow(oppList);
        Test.stopTest();

        System.assertEquals(true, availableResult[0].isRCBalanceAvailable, 'Should be available when rcStatus is RC_LIMIT_AVAILABLE');
        System.assertEquals(GlobalConstants.RC_LIMIT_FLOW_DISPLAY_MESSAGE_AVAILABLE, availableResult[0].messageToDisplay, 'Message should match the available case');
        System.assertEquals(false, notAvailableResult[0].isRCBalanceAvailable, 'Should not be available when rcStatus is NOT_AVAILABLE');
        System.assertEquals(GlobalConstants.RC_LIMIT_FLOW_DISPLAY_MESSAGE_NOT_AVAILABLE, notAvailableResult[0].messageToDisplay, 'Message should match the not-available case');
    }
}