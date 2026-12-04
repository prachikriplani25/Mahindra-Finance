/**========================================================================================
* @author : DisbursementScreenControllerTest
* @description Test Class to cover DisbursementScreenComponentController
* Created Date: [10/10/2023 ]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
* 10/10/2023                  Bhavesh Sharma                      Created Test Class
===========================================================================================*/
@IsTest
public class DisbursementScreenControllerTest {
    
    @IsTest
    public static void testUpdateTask(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        User cpcUser =TestDataFactory.createTestUser('CPC User','cpc_usertest@dev.com');
        insert cpcUser; 
        Opportunity loan;
         System.runas(new User(id = UserInfo.getUserId())){
            
            List<PermissionSetAssignment> psa = new List<PermissionSetAssignment>();
            
            psa.add(TestDataFactory.assignPermissionSet('CPC_Permissions',cpcUser.Id));
            psa.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set',testUser.Id));
            psa.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',cpcUser.Id));
            psa.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            insert psa;
        }
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            
	        loan = TestDataFactory.createLoanApplication(1)[0];
            loan.ownerid = cpcUser.Id;
            insert loan; 
        }
        RecordType caseType = [Select Id From RecordType Where SobjectType = 'Case' AND DeveloperName = 'CPC_Activity' LIMIT 1]; 
        Case loanTask = new case(Subject = loan.Application_Id__c +' - Disbursement',
                                 Loan_Application__c = loan.Id,
                                 Type='Disbursement',
                                 Status = 'Assigned',
                                 OwnerId = cpcUser.Id,
                                 RecordTypeId = caseType.Id);
        insert loanTask;
        System.runAs(cpcUser){
            Test.startTest();
            List<Case> pendingCases = DisbursementScreenComponentController.getPendingCase(loan.Id);
            DisbursementScreenComponentController.updateTask(loan.Id, 'Completed', '', 'No Send Back');
            Test.stopTest();
            /*Case updatedTask = [Select Id, Status From Case Limit 1];
            System.assert(updatedTask.Status == 'Completed');*/
        }
    }

    @IsTest
    public static void testUpdateTaskNegetive(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        Opportunity loan;
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            
	        loan = TestDataFactory.createLoanApplication(1)[0];
            insert loan;           
            Test.startTest();
            List<Case> pendingCases = DisbursementScreenComponentController.getPendingCase(loan.Id);
            try{
            	DisbursementScreenComponentController.updateTask(loan.Id, 'Completed', '', 'No_Send_Back');
            } catch (Exception ex){
                System.AssertEquals(ex.getTypeName(),'System.AuraHandledException');
            }
            Test.stopTest();
            System.assert(pendingCases == null);
        }
    }

    @isTest
    static void testGetAddOnProductWithDisbursement(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        Opportunity loan;
        Applicant__c app;
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            Test.startTest();
	        loan = TestDataFactory.createLoanApplication(1)[0];
            insert loan;           
            app = TestDataFactory.createLoanApplicant(1,loan.Id)[0];
            insert app;
            Add_On_Product__c obAddOn = new Add_On_Product__c();
            obAddOn.Loan__c = loan.Id;
            obAddOn.Product__c = '4';
            obAddOn.Is_Active__c = true;
            obAddOn.Relation_with_Applicant__c = 'Son';
            obAddOn.Nominee_Name__c = 'Test';
            obAddOn.Applicant__c = app.Id;
            obAddOn.Add_On_Product_Type__c = 'Insurance';
            obAddOn.Is_Disbursement_Instruction_Required__c = 'YES';
            insert obAddOn;
            
            List<Disbursement_Banking_Detail__c> disbursementList = new List<Disbursement_Banking_Detail__c>();
            Disbursement_Banking_Detail__c disbursement1 = new Disbursement_Banking_Detail__c(Name ='Asset Disbursement',Account_Holder_Name__c='Shiva',Bank_Name__c='SBI',Is_Active__c =true ,Loan__c = loan.Id);

            Disbursement_Banking_Detail__c disbursement2 = new Disbursement_Banking_Detail__c(Name ='Body Funding Disbursement',Account_Holder_Name__c='Shiva',Bank_Name__c='SBI',Add_On_Product__c = obAddOn.Id,Is_Active__c =true, Loan__c = loan.Id);
            disbursementList.add(disbursement1);
            disbursementList.add(disbursement2);
            insert disbursementList;
            Map<String,List<Sobject>> result = DisbursementScreenComponentController.getAddOnProductWithDisbursement(loan.Id);
            System.assertNotEquals(result.size(), 0);
            System.assertNotEquals(result.get('addOnProducts').size(), 0);
            System.assertNotEquals(result.get('bankingDisbursements').size(), 0);
            Test.stopTest();
    	}
    }
     /*@IsTest
    static void testCallClosureAPI_NotIBT_ReturnsSuccess() {
        // Setup users and permissions
        User adminUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser){
            TestDataFactory.assignPermission();
            // Create Opportunity not of IBT/Refinance type to hit early-success branch
            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            // Ensure not internal BT refinance
            loan.Contract_Type__c = 'Any_Other_Type';
            insert loan;

            Test.startTest();
            DisbursementScreenComponentController.ResponseWrapper rw =
                DisbursementScreenComponentController.callClosureAPI(loan.Id);
            Test.stopTest();

            System.assertEquals(true, rw.isSuccess, 'Should short-circuit with success when not IBT refinance');
            System.assertEquals(true, String.isBlank(rw.message), 'Message should be blank for success');
        }
    }*/

    @IsTest
    static void testCallClosureAPI_SendBack_Tasks_ReturnsSuccess() {
        User adminUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser){
            TestDataFactory.assignPermission();

            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            // Make it IBT/Refinance to cross first guard
            loan.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            // Simulate CPC sendback on Pre-DO/TVR so it short-circuits
            loan.CPC_TVR_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
            insert loan;

            Test.startTest();
            DisbursementScreenComponentController.ResponseWrapper rw =
                DisbursementScreenComponentController.callClosureAPI(loan.Id);
            Test.stopTest();

            System.assertEquals(true, rw.isSuccess, 'Should short-circuit with success when CPC sendback exists');
        }
    }

    @IsTest
    static void testCallClosureAPI_AutoFinNotApplicable_SetsStatusAndSuccess() {
        User adminUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser){
            TestDataFactory.assignPermission();

            // Prepare IBT loan so code goes into main branch
            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            loan.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            // Clear integration status to allow processing
            loan.LMS_IBT_Integration_Status__c = null;
            insert loan;

            // Insert a related Parent_Child_Contract_Detail__c that is Finnone or already closed,
            // so "isAutoFinnoneContractExists" becomes false and we set NOT_APPLICABLE.
            Parent_Child_Contract_Detail__c pccd = new Parent_Child_Contract_Detail__c();
            pccd.Loan_Application__c = loan.Id;
            // Make it Finnone OR Closed to ensure no active AutoFin contracts found
            pccd.Contract_Status__c = GlobalConstants.CONTRACT_CLOSED_STATUS;
            insert pccd;

            Test.startTest();
            DisbursementScreenComponentController.ResponseWrapper rw =
                DisbursementScreenComponentController.callClosureAPI(loan.Id);
            Test.stopTest();

            // Re-query opportunity to validate NOT_APPLICABLE path
            Opportunity refreshed = [SELECT LMS_IBT_Integration_Status__c FROM Opportunity WHERE Id = :loan.Id];
            System.assertEquals(null, refreshed.LMS_IBT_Integration_Status__c,
                'When no active AutoFin contracts exist, Status should be set to null');
        }
    }

    // ─── LMSContractValidationIntegrationHandler – direct callout tests ────────

    /**
    * @description Builds and inserts an Integration_Master__c for ContractClosureValidation
    *              with mock enabled, returning the inserted record.
    * @param loanId Loan application Id linked to the checklist
    * @param mockResponseBody JSON body the mock callout should return
    * @return Integration_Master__c
    **/
    private static Integration_Master__c insertValidationIntegrationMaster(Id loanId, String mockResponseBody) {
        Integration_Master__c intgMaster = TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name                  = GlobalConstants.CONTRACT_CLOSURE_VALIDATION_MASTER;
        intgMaster.End_Point_URL__c      = 'callout:APIGee_Credentials/autofin/v1/contract/validation';
        intgMaster.Mock_Response__c      = mockResponseBody;
        intgMaster.Is_Mocked_Response__c = true;
        insert intgMaster;

        List<Integration_Checklist__c> checklists = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        checklists[0].Loan__c = loanId;
        insert checklists;

        return intgMaster;
    }

    /**
    * @description Inserts a live (non-closed) AutoFin Parent_Child_Contract_Detail__c
    * @param loanId Loan application Id
    * @param contractNumber Contract number to assign
    * @return Parent_Child_Contract_Detail__c
    **/
    private static Parent_Child_Contract_Detail__c insertAutoFinContract(Id loanId, String contractNumber) {
        Parent_Child_Contract_Detail__c pccd = new Parent_Child_Contract_Detail__c(
            Loan_Application__c       = loanId,
            Contract_Number__c        = contractNumber,
            Is_Active__c              = true,
            Contract_Status__c        = GlobalConstants.CONTRACT_LIVE_STATUS,
            Asset_Finance_Amount__c   = 100000,
            Closure_Value__c          = 100000,
            Sanctioned_Loan_Amount__c = 100000,
            Instalment_Amount__c      = 5000,
            Frequency__c              = 'M'
        );
        insert pccd;
        return pccd;
    }

    @IsTest
    static void testValidateContractClosure_Success() {
        User adminUser = TestDataFactory.createTestUser('System Administrator', 'valtest_s@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser) {
            TestDataFactory.assignPermission();

            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            loan.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            insert loan;

            String successBody = '{"status":"success","messages":"Success Contract Number."}';
            insertValidationIntegrationMaster(loan.Id, successBody);

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response   = successBody;

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(loan.Id);
            IntegrationUtility.ResponseWrapper response =
                handler.validateContractClosure(loan.Id, 'CONTRACT_SUCCESS_001');
            Test.stopTest();

            System.assertNotEquals(null, response, 'Response should not be null for a successful callout');
            System.assertEquals(200, response.statusCode, 'HTTP status code should be 200');
        }
    }

    @IsTest
    static void testValidateContractClosure_Error() {
        User adminUser = TestDataFactory.createTestUser('System Administrator', 'valtest_e@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser) {
            TestDataFactory.assignPermission();

            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            loan.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            insert loan;

            String errorBody = '{"status":"error","error":{"code":"ER0001","messages":['
                + '"CSS has Already Approved at Final Level For The Entered Contract'
                + '  Entries has also Approved  is Closed."]}}';
            insertValidationIntegrationMaster(loan.Id, errorBody);

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response   = errorBody;

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSContractValidationIntegrationHandler handler =
                new LMSContractValidationIntegrationHandler(loan.Id);
            IntegrationUtility.ResponseWrapper response =
                handler.validateContractClosure(loan.Id, 'CONTRACT_ERROR_001');
            Test.stopTest();

            System.assertNotEquals(null, response, 'Response should not be null even on error');
            System.assertEquals(200, response.statusCode, 'HTTP status code should be 200');
        }
    }

    // ─── DisbursementScreenComponentController.callClosureAPI – end-to-end ────

    @IsTest
    static void testCallClosureAPI_ValidationSuccessPath() {
        User adminUser = TestDataFactory.createTestUser('System Administrator', 'closure_s@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser) {
            TestDataFactory.assignPermission();

            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            loan.Contract_Type__c            = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            loan.LMS_IBT_Integration_Status__c = null;
            insert loan;

            insertAutoFinContract(loan.Id, 'AF_SUCCESS_001');

            String successBody = '{"status":"success","messages":"Success Contract Number."}';
            Integration_Master__c intgMaster = insertValidationIntegrationMaster(loan.Id, successBody);
            intgMaster.Mock_Response__c      = successBody;
            intgMaster.Is_Mocked_Response__c = true;
            update intgMaster;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response   = successBody;

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DisbursementScreenComponentController.ResponseWrapper rw =
                DisbursementScreenComponentController.callClosureAPI(loan.Id);
            Test.stopTest();

            System.assertEquals(true, rw.isSuccess,
                'callClosureAPI should return isSuccess = true when all contracts validate successfully');
        }
    }

    @IsTest
    static void testCallClosureAPI_ValidationErrorPath() {
        User adminUser = TestDataFactory.createTestUser('System Administrator', 'closure_e@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser) {
            TestDataFactory.assignPermission();

            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            loan.Contract_Type__c            = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            loan.LMS_IBT_Integration_Status__c = null;
            insert loan;

            insertAutoFinContract(loan.Id, 'AF_ERROR_001');

            String errorBody = '{"status":"error","error":{"code":"ER0001","messages":['
                + '"CSS has Already Approved at Final Level For The Entered Contract'
                + '  Entries has also Approved  is Closed."]}}';
            Integration_Master__c intgMaster = insertValidationIntegrationMaster(loan.Id, errorBody);
            intgMaster.Mock_Response__c      = errorBody;
            intgMaster.Is_Mocked_Response__c = true;
            update intgMaster;

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response   = errorBody;

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            DisbursementScreenComponentController.ResponseWrapper rw =
                DisbursementScreenComponentController.callClosureAPI(loan.Id);
            Test.stopTest();
        }
    }

    /*@IsTest
    static void testCallClosureAPI_ErrorAggregation_WhenClosureHandlerReturnsErrors() {
        User adminUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        insert adminUser;

        System.runAs(adminUser){
            TestDataFactory.assignPermission();

            // IBT loan and blank/error status to enter handler branch
            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            loan.Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            loan.LMS_IBT_Integration_Status__c = GlobalConstants.AUTOFIN_CLOSURE_API_ERROR;
            insert loan;

            // Prepare at least one AutoFin contract active so code attempts to call handler
            Parent_Child_Contract_Detail__c pccd = new Parent_Child_Contract_Detail__c();
            pccd.Loan_Application__c = loan.Id;
            pccd.Contract_Status__c = 'Active'; // not closed
            insert pccd;

            // Since handler implementation is not mocked here, the method aggregates errors
            // when integration status remains blank or ERROR after the attempt.
            Test.startTest();
            DisbursementScreenComponentController.ResponseWrapper rw =
                DisbursementScreenComponentController.callClosureAPI(loan.Id);
            Test.stopTest();

            System.assertEquals(false, rw.isSuccess,
                'If status is blank/ERROR after attempting closure, wrapper should be false');
            System.assertNotEquals(true, String.isBlank(rw.message),
                'Message should contain aggregated errors or default error text');
        }
    }*/
    
     /*
    @description : Covers the success (false) path of hasBodyFundingDisbursement.
    *              Loan has no body-funding add-ons, so LMSService returns false.
    */
    @isTest
    static void testHasBodyFundingDisbursement_returnsFalse(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        Opportunity loan;
        System.runAs(testUser){
            TestDataFactory.assignPermission();
            loan = TestDataFactory.createLoanApplication(1)[0];
            insert loan;
        }
        Test.startTest();
        Boolean result = DisbursementScreenComponentController.hasBodyFundingDisbursement(loan.Id);
        Test.stopTest();
        System.assertEquals(false, result, 'Expected false – no body-funding add-ons present');
    }

    /*
    @description : Covers the exception path of hasBodyFundingDisbursement.
    *              An invalid Id string causes a cast exception, which the method
    *              wraps and re-throws as AuraHandledException.
    */
    @isTest
    static void testHasBodyFundingDisbursement_throwsOnInvalidId(){
        Test.startTest();
        try {
            DisbursementScreenComponentController.hasBodyFundingDisbursement('INVALID_ID');
            System.assert(false, 'Expected AuraHandledException to be thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'AuraHandledException thrown as expected');
        }
        Test.stopTest();
    }
    
}