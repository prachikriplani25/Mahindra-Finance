/**
** @author        Sayalee Kulkarni
** @date          26/09/2023
** @description   Test class for TAIntegrationHandlerFlowAction
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      26/09/2023     UDBTEY-2800      Initial Version
*/
@isTest
public class TAIntegrationHandlerFlowActionTest {
    
    /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
        // Create test data
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '9001';
        insert accList;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(10);
        oppList[0].StageName = 'Post Sanction';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        // Required for TAIntegrationHandler eligibility
        oppList[0].Disbursement_To__c = GlobalConstants.DEALER;
        oppList[0].Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        insert oppList;
        List<Loan_Asset__c> loanAssetRec = TestDataFactory.createloanAssetRecords(1);
        loanAssetRec[0].Loan__c = oppList[0].Id;
        loanAssetRec[0].Dealer_Broker_Name__c = accList[0].Id;
        Insert loanAssetRec;
        User testUser = [SELECT Id FROM User WHERE Id =: UserInfo.getUserId()];
        // SAP_Id__c is unique in some orgs; use a unique value per test run to avoid DUPLICATE_VALUE.
        testUser.SAP_Id__c = 'Admin' + String.valueOf(DateTime.now().getTime());
        update testUser;
    }
    
    /********************************************************
    * @description To test Positive sceanrio covering Successfull TA Integration to get balance summary.
    */
    @isTest
    public static void testTAIntegration(){
        
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity Limit 1];
        User currentUser = [SELECT Id FROM USER WHERE Id =: UserInfo.getUserId()];
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.TA_BALANCE_SUMMARY_API;
        objIntMaster.Http_Method__c = 'GET';
        objIntMaster.End_Point_URL__c = 'callout: APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 0, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 0, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0, "taBalanceAmountBuckets": [ { "startRange": 0, "endRange": 0, "taBalanceAmount": 0 } ] } }';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
        
        System.runAs(currentUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 150, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 50, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0, "taBalanceAmountBuckets": [ { "startRange": 0, "endRange": 0, "taBalanceAmount": 0 } ] } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAIntegrationHandlerFlowAction.InputVariables inputvarSendBack = new TAIntegrationHandlerFlowAction.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<TAIntegrationHandlerFlowAction.OutputVariables> resultOutputVariables =  TAIntegrationHandlerFlowAction.getBalanceSummaryFromTASystem(new List<TAIntegrationHandlerFlowAction.InputVariables>{inputvarSendBack});
            Test.stopTest(); 
            List<Opportunity> currentLoanApplication = [SELECT Id, TA_Ref_Balance__c, TA_Ageing__c FROM Opportunity WHERE Id =: currentOpportunity[0].Id];
            
            System.Assert(currentLoanApplication[0].TA_Ref_Balance__c == 150,'Populating Disbursement field Correctly');
            System.Assert(currentLoanApplication[0].TA_Ageing__c == 50,'Populating Disbursement field Correctly');
            System.assert(resultOutputVariables[0].returnMessage == GlobalConstants.TA_INTERGRATION_FOR_BALANCE_SUMMARY_SUCCESS,'TA Integration for Balance Summary is Successful');
        }
    }
    
    /********************************************************
    * @description To test TA API Response other than 400
    */
    @isTest
    public static void testTAIntegrationNegativeScenario1(){
        
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity Limit 1];
        User currentUser = [SELECT Id FROM USER WHERE Id =: UserInfo.getUserId()];
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.TA_BALANCE_SUMMARY_API;
        objIntMaster.Http_Method__c = 'GET';
        objIntMaster.End_Point_URL__c = 'callout: APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{     "status": "error",     "error": {         "code": "TA0015",        "messages": [             "User with userId: 121321 not found"         ]     } }';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
        
        System.runAs(currentUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 150, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 0, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0, "taBalanceAmountBuckets": [ { "startRange": 0, "endRange": 0, "taBalanceAmount": 0 } ] } }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAIntegrationHandlerFlowAction.InputVariables inputvarSendBack = new TAIntegrationHandlerFlowAction.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<TAIntegrationHandlerFlowAction.OutputVariables> resultOutputVariables =  TAIntegrationHandlerFlowAction.getBalanceSummaryFromTASystem(new List<TAIntegrationHandlerFlowAction.InputVariables>{inputvarSendBack});
            System.assert(resultOutputVariables[0].returnMessage == GlobalConstants.TA_INTERGRATION_FOR_BALANCE_SUMMARY_FAILURE,'Correct failure message populated when Status code is anything other than 200');
            TAIntegrationHandler handler = new TAIntegrationHandler();
            List<Object> objList = handler.generateRequest(currentOpportunity);
            System.assert(objList == NULL,'Ensuring Generate Request is returning NULL');
            Test.stopTest();
        }
       
    }
    
	/********************************************************
    * @description To  test Exception Scenario
    */    
	@isTest
    public static void testTAIntegrationNegativeScenario2(){
        
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity Limit 1];
        User currentUser = [SELECT Id FROM USER WHERE Id =: UserInfo.getUserId()];
        
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.TA_BALANCE_SUMMARY_API;
        objIntMaster.Http_Method__c = 'GET';
        objIntMaster.End_Point_URL__c = 'callout: APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{     "status": "error",     "error": {         "code": "TA0015",        "messages": [             "User with userId: 121321 not found"         ]     } }';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c=200;
        insert objIntMaster;
        
        System.runAs(currentUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "status": "success", "data": { "dealerCode": "string", "taAccountId": 0, "taAccountStatus": "Active", "availableLimit": 0, "totalLimit": 0, "rolloverLimitAmount": 0, "amountPendingApproval": 0, "amountPendingDisbursement": 0, "currentOutstandingBalance": 0, "previousDayOutstanding": 0, "previousMonthOutstanding": 0, "previousMonthOpeningOutstanding": 0, "previousMonthTaInterest": 0, "previousDayTaInterest": 0, "outstandingBalanceAgeing": 0, "taInterestAgeing": 0, "averageTaDisbursement": 0, "tranchesInAgeing": 0, "creditBalance": 0, "creditBalanceAgeing": 0, "numberOfActivePipelineCases": 0, "pipelineAmount": 0 }';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            List<TAIntegrationHandlerFlowAction.OutputVariables> resultOutputVariables;
            try{
                TAIntegrationHandlerFlowAction.InputVariables inputvarSendBack = new TAIntegrationHandlerFlowAction.InputVariables();
                inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
                resultOutputVariables =  TAIntegrationHandlerFlowAction.getBalanceSummaryFromTASystem(new List<TAIntegrationHandlerFlowAction.InputVariables>{inputvarSendBack});
            }catch(Exception e){
                System.assert(resultOutputVariables[0].returnMessage == e.getMessage(),'Covering exceptions'); 
            }
            Test.stopTest();
        }
       
    }

    /********************************************************
    * @description To cover Body Funding TAAdjustment
    */
    @isTest
    public static void testBodyFundingTAAdjustment(){

        // Ensure Integration Master exists (avoid duplicate inserts across tests)
        List<Integration_Master__c> existingMasters = [
            SELECT Id, End_Point_URL__c, Http_Method__c, Content_Type__c, Success_Code__c
            FROM Integration_Master__c
            WHERE Name = :GlobalConstants.TA_BALANCE_SUMMARY_API
            LIMIT 1
        ];
        Integration_Master__c objIntMaster;
        if (existingMasters.isEmpty()) {
            objIntMaster = new Integration_Master__c();
            objIntMaster.Name = GlobalConstants.TA_BALANCE_SUMMARY_API;
            objIntMaster.Http_Method__c = 'GET';
            objIntMaster.End_Point_URL__c =
                'callout:APIGee_Credentials_TA_API/trade-advance-service/v1/dealers/{dealerCode}/balance-summary';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.Is_Mocked_Response__c = false;
            objIntMaster.Active__c = TRUE;
            objIntMaster.Success_Code__c = 200;
            insert objIntMaster;
        } else {
            objIntMaster = existingMasters[0];
            // Harden endpoint format (avoid "callout: " with a space)
            if (objIntMaster.End_Point_URL__c != null && objIntMaster.End_Point_URL__c.startsWith('callout: ')) {
                objIntMaster.End_Point_URL__c = objIntMaster.End_Point_URL__c.replace('callout: ', 'callout:');
                update objIntMaster;
            }
        }

        // Pick the exact Opportunity created in @testSetup that has a Loan Asset
        Opportunity opp = [
            SELECT Id, Vertical__c, Contract_Type__c, Disbursement_To__c, Disbursement_Type__c
            FROM Opportunity
            WHERE Id IN (SELECT Loan__c FROM Loan_Asset__c)
            LIMIT 1
        ];
        opp.Sector__c = GlobalConstants.BCV_SECTOR;
        opp.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_NEW;
        opp.Disbursement_To__c = GlobalConstants.DEALER;
        opp.Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        update opp;

        // Use the dealer account from setup (linked via Loan_Asset__c.Dealer_Broker_Name__c)
        Loan_Asset__c loanAsset = [
            SELECT Id, Loan__c, Dealer_Broker_Code__c, Dealer_Broker_Name__c
            FROM Loan_Asset__c
            WHERE Loan__c = :opp.Id
            LIMIT 1
        ];
        Account dealer = [
            SELECT Id, Dealer_Code__c
            FROM Account
            WHERE Id = :loanAsset.Dealer_Broker_Name__c
            LIMIT 1
        ];
       
        Applicant__c applicant = TestDataFactory.createLoanApplicant(1, opp.Id)[0];
        insert applicant;

        Account vendorDealer = TestDataFactory.createAccountRecords(1)[0];
        vendorDealer.Dealer_Code__c = '9002';
        insert vendorDealer;

        Add_On_Product__c bodyFundingAddOn = new Add_On_Product__c();
        bodyFundingAddOn.Name = 'Body Funding';
        bodyFundingAddOn.Loan__c = opp.Id;
        bodyFundingAddOn.Applicant__c = applicant.Id;
        bodyFundingAddOn.Is_Active__c = true;
        bodyFundingAddOn.Product__c = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING;
        bodyFundingAddOn.Add_On_Funding_Amount__c = 1000;
        // Satisfy org validation rules (some orgs require these when Add_On_Product_Type__c = Insurance)
        bodyFundingAddOn.Add_On_Product_Type__c = 'Insurance';
        bodyFundingAddOn.Nominee_Name__c = 'Test Nominee';
        bodyFundingAddOn.Relation_with_Applicant__c = 'Son';
        bodyFundingAddOn.Disbursement_To__c = GlobalConstants.DEALER;
        bodyFundingAddOn.Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        bodyFundingAddOn.Vendor_Same_as_Dealer__c = GlobalConstants.NO;
        bodyFundingAddOn.Body_Vendor__c = vendorDealer.Id;
        insert bodyFundingAddOn;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response =
            '{ "status": "success", "data": { "taAccountId": 123, "currentOutstandingBalance": 150, "outstandingBalanceAgeing": 50 } }';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        Test.startTest();
        TAIntegrationHandler.deferDML();
        String result1 = TAIntegrationHandler.getBalanceSummaryFromTASystem(opp.Id);
        TAIntegrationHandler.performDML();
        Test.stopTest();

        Opportunity oppAfter1 = [
            SELECT Id, TA_Ref_Balance__c, TA_Ageing__c, TA_Ref_No__c
            FROM Opportunity
            WHERE Id = :opp.Id
            LIMIT 1
        ];
        Add_On_Product__c addOnAfter1 = [
            SELECT Id, Vendor_Same_as_Dealer__c, TA_Ref_Balance__c, TA_Ageing__c, TA_Ref_No__c
            FROM Add_On_Product__c
            WHERE Id = :bodyFundingAddOn.Id
            LIMIT 1
        ];
        System.assertEquals(GlobalConstants.TA_INTERGRATION_FOR_BALANCE_SUMMARY_SUCCESS, result1);
        System.assertEquals(Decimal.valueOf('150'), oppAfter1.TA_Ref_Balance__c);
        System.assertEquals(Decimal.valueOf('50'), oppAfter1.TA_Ageing__c);
        System.assertEquals(Decimal.valueOf('123'), oppAfter1.TA_Ref_No__c);
        System.assertEquals(Decimal.valueOf('150'), addOnAfter1.TA_Ref_Balance__c);
        System.assertEquals(Decimal.valueOf('50'), addOnAfter1.TA_Ageing__c);
        System.assertEquals(Decimal.valueOf('123'), addOnAfter1.TA_Ref_No__c);

    }
}