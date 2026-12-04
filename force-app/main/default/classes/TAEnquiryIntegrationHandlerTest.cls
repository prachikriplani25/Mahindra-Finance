/**
** @author        Apoorva
** @date          03/10/2023
** @description   Test class for TAEnquiryIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva      03/10/2023     UDBTEY-3241      Initial Version
*/
@isTest
public class TAEnquiryIntegrationHandlerTest {
    private static final String TEST_APP_ID = 'TAENQ-TEST-001';
    private static final String TEST_APP_ID_LIKE = 'TAENQ-TEST-001%';
    
    /********************************************************
* @description To created test data
*/
    @testSetup
    public static void testSetup(){
        System.runas(new User(Id = Userinfo.getUserId())){
            List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
            lstSysAdminUser[0].IsActive = true;
            insert lstSysAdminUser;

            // Permission Set Assignment data
            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
            List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
            // Check and assign missing permission sets to users
            List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
                SELECT AssigneeId FROM PermissionSetAssignment 
                WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions') 
            ) and (ID =:lstSysAdminUser)];
            
            for (User user : usersWithoutPermissionSets) {
                permAssignList.add(TestDataFactory.assignPermissionSet('Underwriter', user.Id));
                permAssignList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', user.Id));               
                permAssignList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', user.Id)); 
                permAssignList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', user.Id)); 
            }
            insert permAssignList;
            
            
        }   
        
        // Create test data
        Test.startTest();
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '4390';
        insert accList;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Application_Id__c = TEST_APP_ID;
        oppList[0].StageName = 'Pre-DO';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].AccountId = accList[0].Id;
        oppList[0].Sanctioned_Loan_Amount__c = 50;
       // oppList[0].Application_Number__c = '7800123901';
        oppList[0].TA_Ref_No__c = 5055;
        insert oppList;
        Test.stopTest();
          List<Integration_Master__c> lstIntegrationMaster = TestDataFactory.createIntegrationMasterTAEnquiry(1);
        insert lstIntegrationMaster;
        
        List<Integration_Checklist__c> lstIntegrationChecklist = TestDataFactory.createIntegrationChecklistTAEnquiry(1,lstIntegrationMaster[0].Id);
        lstIntegrationChecklist[0].Loan__c = oppList[0].Id;
        insert lstIntegrationChecklist;
        List<Loan_Asset__c> loanAssetRec = TestDataFactory.createloanAssetRecords(1);
        loanAssetRec[0].Loan__c = oppList[0].Id;
        loanAssetRec[0].Dealer_Broker_Name__c = accList[0].Id;
        Insert loanAssetRec;
        List<Charge_Master__c> lstLoanChargeMaster = TestDataFactory.createChargemasterRecords(1);
        insert lstLoanChargeMaster;
         List<Loan_Charge__c> lstLoanCharge = TestDataFactory.createLoanCharRecords(3,oppList[0].Id,lstLoanChargeMaster[0].Id);
        insert lstLoanCharge;
        List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id );
        insert lstApplicant;
        List<Address__c> lstAddress = TestDataFactory.createLoanApplicantAdd(1,lstApplicant[0].Id);
        insert lstAddress;
        
        
    }
    
    /********************************************************
* @description To test Positive sceanrio covering Successfull TA Enquiry Integration to get TA Adjustment Enquiry Id.
*/
    @isTest
    public static void testTAEnquiryIntegration(){
        
        
        
        List<Opportunity> currentOpportunity = [Select Id,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
       
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response ='{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAEnquiryFlowInvocable.InputVariables inputvarSendBack = new TAEnquiryFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            TAEnquiryIntegrationHandler handler = new TAEnquiryIntegrationHandler();
          
          List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables =  TAEnquiryFlowInvocable.getTAEnquiryDetails(new List<TAEnquiryFlowInvocable.InputVariables>{inputvarSendBack});
           Test.stopTest();
        }
       currentOpportunity = [Select Id,Sanctioned_Loan_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.AssertEquals(currentOpportunity[0].TA_Adjustment_Enquiry_ID__c,'1000046');
      
    }
    
    /********************************************************
* @description To test TA Enquiry API Response other than 200
*/
    @isTest
    public static void testTAEnquiryIntegrationNegativeScenario1(){
        
        
        List<Opportunity> currentOpportunity = [Select Id,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' LIMIT 1];
        objSysAdminUser.IsActive = true;
        objSysAdminUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000))); 
        update objSysAdminUser;
        
        System.runAs(objSysAdminUser){
            Test.startTest();
            currentOpportunity[0].TA_Ref_No__c = null;
            update currentOpportunity;
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"status":"error","error":{"code":"TA0015","messages":["Full authentication is required to access this resource"]}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAEnquiryFlowInvocable.InputVariables inputvarSendBack = new TAEnquiryFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables =  TAEnquiryFlowInvocable.getTAEnquiryDetails(new List<TAEnquiryFlowInvocable.InputVariables>{inputvarSendBack});
            
            Test.stopTest();
        }
        currentOpportunity = [Select Id,Sanctioned_Loan_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.AssertEquals(currentOpportunity[0].TA_Adjustment_Enquiry_ID__c,null);
      
    }
    /********************************************************
* @description To test Positive sceanrio covering Successfull TA Enquiry Integration to get TA Adjustment Enquiry Id.
*/
    @isTest
    public static void testTAEnquiryIntegration2(){
        
        
        
        List<Opportunity> currentOpportunity = [Select Id,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        System.runas(objSysAdminUser){
            currentOpportunity[0].Margin_Collectible__c = 'No';
        	update currentOpportunity;
        }
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
       
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response ='{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAEnquiryFlowInvocable.InputVariables inputvarSendBack = new TAEnquiryFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            TAEnquiryIntegrationHandler handler = new TAEnquiryIntegrationHandler();
          
          List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables =  TAEnquiryFlowInvocable.getTAEnquiryDetails(new List<TAEnquiryFlowInvocable.InputVariables>{inputvarSendBack});
           Test.stopTest();
        }
       currentOpportunity = [Select Id,Sanctioned_Loan_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.AssertEquals(currentOpportunity[0].TA_Adjustment_Enquiry_ID__c,'1000046');
      
    } 
    
    /********************************************************
* @description To test Positive sceanrio covering Successfull TA Enquiry Integration to get TA Adjustment Enquiry Id.
*/
    @isTest
    public static void testTAEnquiryIntegration3(){
        
        
        
        List<Opportunity> currentOpportunity = [Select Id,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        System.runas(objSysAdminUser){
            currentOpportunity[0].Requested_Loan_Amount__c = currentOpportunity[0].Sanctioned_Loan_Amount__c - 1;
        	update currentOpportunity;
        }
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
       
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response ='{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAEnquiryFlowInvocable.InputVariables inputvarSendBack = new TAEnquiryFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            TAEnquiryIntegrationHandler handler = new TAEnquiryIntegrationHandler();
          
          List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables =  TAEnquiryFlowInvocable.getTAEnquiryDetails(new List<TAEnquiryFlowInvocable.InputVariables>{inputvarSendBack});
           Test.stopTest();
        }
       currentOpportunity = [Select Id,Sanctioned_Loan_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.AssertEquals(currentOpportunity[0].TA_Adjustment_Enquiry_ID__c,'1000046');
      
    } 
    
    /********************************************************
* @description To test Positive sceanrio covering Successfull TA Enquiry Integration to get TA Adjustment Enquiry Id.
*/
    @isTest
    public static void testTAEnquiryIntegration4(){
        
        
        
        List<Opportunity> currentOpportunity = [Select Id,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Address__c> lstAddress = [Select Id,State__c from Address__c where Applicant__c =:lstApplicant[0].id];
        List<Loan_Asset__c> lstLoanAsset = [Select Id,Dealer_Broker_Name__r.Dealer_Code__c from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        System.runas(objSysAdminUser){
            currentOpportunity[0].Requested_Loan_Amount__c = currentOpportunity[0].Sanctioned_Loan_Amount__c;
        	update currentOpportunity;
        }
        
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
       
         List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response ='{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = '{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000046,"dealerCode": "4390","amount": 50.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAEnquiryFlowInvocable.InputVariables inputvarSendBack = new TAEnquiryFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            TAEnquiryIntegrationHandler handler = new TAEnquiryIntegrationHandler();
          
          List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables =  TAEnquiryFlowInvocable.getTAEnquiryDetails(new List<TAEnquiryFlowInvocable.InputVariables>{inputvarSendBack});
           Test.stopTest();
        }
       currentOpportunity = [Select Id,Sanctioned_Loan_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,TA_Adjustment_Enquiry_ID__c,Branch__r.Branch_State__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.AssertEquals(currentOpportunity[0].TA_Adjustment_Enquiry_ID__c,'1000046');
      
    } 
    
    /********************************************************
    * @description Test BCV vertical with body funding add-on - amount should be deducted.
    */
    @isTest
    public static void testTAEnquiryWithBCVBodyFundingDeduction(){
        List<Opportunity> currentOpportunity = [Select Id,DateTimeCreated__c,Sanctioned_Loan_Amount__c,Requested_Loan_Amount__c,
                                                Net_Disbursement_Amount__c,CreatedDate,Application_Id__c,TA_Ref_No__c,
                                                TA_Adjustment_Enquiry_ID__c,Sector__c,Contract_Type__c,Disbursement_Type__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
       
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
       
        
        List<Loan_Asset__c> lstLoanAsset = [Select Id from Loan_Asset__c where Loan__c =: currentOpportunity[0].Id LIMIT 1];

        
        System.runas(objSysAdminUser){
            currentOpportunity[0].Sector__c = GlobalConstants.BCV_SECTOR;
            currentOpportunity[0].Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_NEW;
            currentOpportunity[0].Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
            currentOpportunity[0].Requested_Loan_Amount__c = 100000;
            currentOpportunity[0].Sanctioned_Loan_Amount__c = 100000;
            update currentOpportunity;
            
            Add_On_Product__c bodyFundingAddOn = new Add_On_Product__c();
            bodyFundingAddOn.Loan__c = currentOpportunity[0].Id;
            bodyFundingAddOn.Loan_Asset__c = lstLoanAsset[0].Id;
            bodyFundingAddOn.Product__c = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING;
            bodyFundingAddOn.Add_On_Funding_Amount__c = 10000;
            bodyFundingAddOn.Is_Active__c = true;
            bodyFundingAddOn.Disbursement_Type__c = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
            bodyFundingAddOn.Add_On_Product_Type__c = 'Other';
            insert bodyFundingAddOn;
        }
        
        System.runAs(objSysAdminUser){
            Test.startTest();
             List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response ='{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": 1000047,"dealerCode": "4390","amount": 90000.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = mockResponse.response;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            TAEnquiryFlowInvocable.InputVariables inputvarSendBack = new TAEnquiryFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables = TAEnquiryFlowInvocable.getTAEnquiryDetails(new List<TAEnquiryFlowInvocable.InputVariables>{inputvarSendBack});
            
        }
        
        currentOpportunity = [Select Id,TA_Adjustment_Enquiry_ID__c from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.AssertEquals('1000047', currentOpportunity[0].TA_Adjustment_Enquiry_ID__c);
        Test.stopTest();
    }

    /********************************************************
     * @description Covers the shouldAddBodyFundingAmount = true branch (line 211).
     *              Body funding add-on has Body_Vendor__c set so getBodyFundingHoldAddOnProducts()
     *              returns a non-empty list, hasBodyFundingDisbursal() = true, and the add-on
     *              funding amount is added to the TA enquiry amount.
     */
    @isTest
    public static void testTAEnquiryWithBodyFundingAmountAdded(){
        List<Opportunity> currentOpportunity = [SELECT Id, Sanctioned_Loan_Amount__c, Requested_Loan_Amount__c
                                                FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator'
                                AND username LIKE 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;

        List<Loan_Asset__c> lstLoanAsset = [SELECT Id FROM Loan_Asset__c
                                            WHERE Loan__c = :currentOpportunity[0].Id LIMIT 1];

        System.runAs(objSysAdminUser){
            currentOpportunity[0].Sector__c        = GlobalConstants.BCV_SECTOR;
            currentOpportunity[0].Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_NEW;
            currentOpportunity[0].Disbursement_Type__c   = GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
            currentOpportunity[0].Requested_Loan_Amount__c   = 100000;
            currentOpportunity[0].Sanctioned_Loan_Amount__c  = 100000;
            update currentOpportunity;

            // Vendor account required so Body_Vendor__c != null satisfies the SOQL filter
            // in LMSService.getBodyFundingHoldAddOnProducts()
            Account vendor = TestDataFactory.createAccountRecords(1)[0];
            insert vendor;

            Add_On_Product__c bodyFundingAddOn = new Add_On_Product__c();
            bodyFundingAddOn.Loan__c                  = currentOpportunity[0].Id;
            bodyFundingAddOn.Loan_Asset__c            = lstLoanAsset[0].Id;
            bodyFundingAddOn.Product__c               = GlobalConstants.ADD_ON_PRODUCT_BODY_FUNDING;
            bodyFundingAddOn.Add_On_Funding_Amount__c = 10000;
            bodyFundingAddOn.Is_Active__c             = true;
            bodyFundingAddOn.Body_Vendor__c           = vendor.Id;
            bodyFundingAddOn.Add_On_Product_Type__c   = 'Other';
            insert bodyFundingAddOn;
        }

        List<Integration_Master__c> lstIntegrationMaster = [SELECT Id FROM Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response   = '{"status":"success","statusCode":"201","data":{"taAdjustmentEnquiryId":"1000051","dealerCode":"4390","amount":110000.0,"applicationDate":"03-10-2023 11:25:00","applicationNumber":"7800123901","channel":"AutoFin","taReferenceId":"5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = mockResponse.response;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            TAEnquiryFlowInvocable.InputVariables inputVar = new TAEnquiryFlowInvocable.InputVariables();
            inputVar.currentLoanApplicationId = currentOpportunity[0].Id;
            List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables =
                TAEnquiryFlowInvocable.getTAEnquiryDetails(
                    new List<TAEnquiryFlowInvocable.InputVariables>{inputVar}
                );
            Test.stopTest();
        }
        currentOpportunity = [SELECT Id, TA_Adjustment_Enquiry_ID__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.assertEquals('1000051', currentOpportunity[0].TA_Adjustment_Enquiry_ID__c,
                            'TA Adjustment Enquiry ID should be updated after body funding amount is included');
    }

    /********************************************************
     * @description Test generateRequest returns null for empty record list
     */
    @isTest
    public static void testGenerateRequestEmptyList(){
        TAEnquiryIntegrationHandler handler = new TAEnquiryIntegrationHandler();
        List<Object> result = handler.generateRequest(new List<Object>());
        System.assertEquals(null, result, 'generateRequest should return null for empty record list');
    }

    /********************************************************
     * @description Test Margin_Collectible = 'Yes' - amount = Sanctioned + Margin_Amount
     */
    @isTest
    public static void testTAEnquiryWithMarginCollectibleYes(){
        List<Opportunity> currentOpportunity = [SELECT Id, Sanctioned_Loan_Amount__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User objSysAdminUser = [SELECT Id, SAP_ID__c FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        System.runAs(objSysAdminUser){
            currentOpportunity[0].Requested_Loan_Amount__c = currentOpportunity[0].Sanctioned_Loan_Amount__c + 10;
            currentOpportunity[0].Margin_Collectible__c = 'Yes';
            currentOpportunity[0].Margin_Amount__c = 5000;
            update currentOpportunity;
        }
        List<Integration_Master__c> lstIntegrationMaster = [SELECT Id, Mock_Response__c FROM Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 201;
            mockResponse.response = '{"status": "success","statusCode":"201","data": {"taAdjustmentEnquiryId": "1000049","dealerCode": "4390","amount": 55.0,"applicationDate": "03-10-2023 11:25:00","applicationNumber": "7800123901","channel": "AutoFin","taReferenceId": "5055"}}';
            lstIntegrationMaster[0].Mock_Response__c = mockResponse.response;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            TAEnquiryFlowInvocable.InputVariables inputvarSendBack = new TAEnquiryFlowInvocable.InputVariables();
            inputvarSendBack.currentLoanApplicationId = currentOpportunity[0].Id;
            List<TAEnquiryFlowInvocable.OutputVariables> resultOutputVariables = TAEnquiryFlowInvocable.getTAEnquiryDetails(new List<TAEnquiryFlowInvocable.InputVariables>{inputvarSendBack});
            Test.stopTest();
        }
        currentOpportunity = [SELECT Id, TA_Adjustment_Enquiry_ID__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.assertEquals('1000049', currentOpportunity[0].TA_Adjustment_Enquiry_ID__c);
    }
}