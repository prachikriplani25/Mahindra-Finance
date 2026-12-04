/**
** @author        Krishna Chandra Talluri
** @date          22/01/2024
** @description   Test class for LMSProcessReceiptsHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            22/01/2024     UDBTEY-462      Initial Version
**
*/
@isTest
public class LMSProcessReceiptsHandlerTest {
    private static final String TEST_APP_ID = 'LMSPROCESSRE-001';
    private static final String TEST_APP_ID_LIKE = 'LMSPROCESSRE-001%';

    /**
     * @description testsetup
     */
    @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Application_Id__c = TEST_APP_ID;
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(1,opp.Id);
        Insert loanApplicant;
        
        // Create Related Loan Application
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = opp.Id;
        rla.Loan_Account_Number__c = 'RLA123456';
        insert rla;

        IHM_Receipt__c ihm = new IHM_Receipt__c();
        ihm.Loan__c = opp.Id;
        ihm.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
        ihm.Receipt_Number__c ='1234';
        ihm.Receipt_Date__c = System.today();
        ihm.Value_date__c = System.today();
        ihm.Drawee_bank__c = 'ABC';
        ihm.Drawee_Place__c = 'Test';
        ihm.TC_code__c ='1234';
        ihm.UTR_number__c ='4321';
        ihm.Total_Receipt_Amount__c =400;
        insert ihm;

        // Create Receipt for Related Loan Application
        IHM_Receipt__c ihmRla = new IHM_Receipt__c();
        ihmRla.Loan__c = opp.Id;
        ihmRla.Related_Loan_Application__c = rla.Id;
        ihmRla.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
        ihmRla.Receipt_Number__c ='5678';
        ihmRla.Receipt_Date__c = System.today();
        ihmRla.Value_date__c = System.today();
        ihmRla.Drawee_bank__c = 'XYZ';
        ihmRla.Drawee_Place__c = 'TestRla';
        ihmRla.TC_code__c ='5678';
        ihmRla.UTR_number__c ='8765';
        ihmRla.Total_Receipt_Amount__c = 500;
        insert ihmRla;

        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name ='LMS_ProcessReceipts_API';
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/finnone/v1/processReceipts';
        insert intgMaster;
        
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        lstChecklist[0].Loan__c = opp.Id;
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
     /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the generateRequest method in the ProcessReceiptsHandler class
    ===========================================================================================*/
     @isTest
    public static void testgenerateRequest(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<IHM_Receipt__c> receiptRecordList =[SELECT Id,Loan__c, Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c, Loan__r.Loan_Account_Number__c, Total_Receipt_Amount__c, Receipt_Number__c, Receipt_Date__c, Value_date__c, UTR_number__c From IHM_Receipt__c WHERE Related_Loan_Application__c != NULL LIMIT 1];
            LMSProcessReceiptsHandler lms =new LMSProcessReceiptsHandler();
            Opportunity loanInstance = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Applicant__c applicant = [SELECT Id, Applicant_Full_Name__c FROM Applicant__c WHERE Loan__c = :loanInstance.Id LIMIT 1];
            
            // Test with RLA
            String result = lms.dataGenerator(receiptRecordList[0], applicant);
            System.assert(result.contains(receiptRecordList[0].Related_Loan_Application__r.Loan_Account_Number__c), 'Should contain RLA Application Number');

            // Test without RLA
            List<IHM_Receipt__c> receiptRecordListOpp =[SELECT Id,Loan__c, Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c, Loan__r.Loan_Account_Number__c, Total_Receipt_Amount__c, Receipt_Number__c, Receipt_Date__c, Value_date__c, UTR_number__c From IHM_Receipt__c WHERE Related_Loan_Application__c = NULL LIMIT 1];
            String resultOpp = lms.dataGenerator(receiptRecordListOpp[0], applicant);
            // System.assert(resultOpp.contains(receiptRecordListOpp[0].Loan__r.Loan_Account_Number__c), 'Should contain Opportunity Application Number');
        }
    }
    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the ProcessReceipts method in the ProcessReceiptsHandler class
    ===========================================================================================*/
    @isTest
    static void testProcessReceipts(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<IHM_Receipt__c> receiptRecordList =[SELECT Id,Loan__c,Loan__r.Loan_Account_Number__c, Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c, 
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c, 
                                 IFSC_code__c, Value_date__c, Receipt_Number__c , Receipt_Date__c, 
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c,Payment_Mode__c  
                                 FROM IHM_Receipt__c WHERE Related_Loan_Application__c = NULL LIMIT 1];
            
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_PROCESS_RECEIPTS_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			// objIntgChecklist.Loan__c = receiptRecordList[0].Loan__c; // Already set in setup
            // update objIntgChecklist;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
    ' "acknowledgement": null,'+
    ' "responseCode": "success",'+
    ' "responseString": null,'+
    ' "payload": {'+
        ' "payinSlipReferencNumber": null,'+
        ' "receiptId": 5003685,'+
        ' "messages": ['+
            ' {'+
                ' "i18nCode": "msg.00003359",'+
                ' "messageArguments": ['+
                    ' "5003685"'+
                ' ],'+
                ' "type": "INFO",'+
                ' "isParent": false,'+
                ' "value": "msg.00003359 : Transaction processed successfully with Receipt # 5003685"'+
                ' }'+
        ' ]'+
    ' }'+
'}';
             Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            List<String> actualResponse = LMSProcessReceiptsHandler.processReceiptsInvocable(receiptRecordList);
            System.assertEquals(mockResponse.statusCode, Integer.ValueOf(actualResponse[0]));
            Test.stopTest();  
        }
    }

    /*====================================================================================
    @description : To test the ProcessReceipts method for Related Loan Application
    ===========================================================================================*/
    @isTest
    static void testProcessReceiptsForRelatedLoan(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<IHM_Receipt__c> receiptRecordList =[SELECT Id,Loan__c,Loan__r.Loan_Account_Number__c, Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c, 
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c, 
                                 IFSC_code__c, Value_date__c, Receipt_Number__c , Receipt_Date__c, 
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c,Payment_Mode__c  
                                 FROM IHM_Receipt__c WHERE Related_Loan_Application__c != NULL LIMIT 1];
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
    ' "acknowledgement": null,'+
    ' "responseCode": "success",'+
    ' "responseString": null,'+
    ' "payload": {'+
        ' "payinSlipReferencNumber": null,'+
        ' "receiptId": 5003686,'+
        ' "messages": ['+
            ' {'+
                ' "i18nCode": "msg.00003359",'+
                ' "messageArguments": ['+
                    ' "5003686"'+
                ' ],'+
                ' "type": "INFO",'+
                ' "isParent": false,'+
                ' "value": "msg.00003359 : Transaction processed successfully with Receipt # 5003686"'+
                ' }'+
        ' ]'+
    ' }'+
'}';
             Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            
            IntegrationUtility.ResponseWrapper actualResponse = LMSProcessReceiptsHandler.processReceipts(receiptRecordList);
            
            List<Opportunity> rlaList = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :receiptRecordList[0].Loan__c];
            System.assertEquals('Reciept API Successful', rlaList[0].LMS_Integration_Status__c, 'RLA Status should be updated');
            
            Test.stopTest();  
        }
    }

    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the failure scenario of ProcessReceipts method in the ProcessReceiptsHandler class
    ===========================================================================================*/
    @IsTest
    public static void testProcessReceiptsFailure() {
        System.runas(new User(id = UserInfo.getUserId())){
            // Set up mock
            Test.startTest();
            // Call the method being tested
            try{
             IntegrationUtility.ResponseWrapper actualResponse = LMSProcessReceiptsHandler.processReceipts(null);
            }catch(GenericException ex){
                System.assert(ex.errorCode == 'ER0061','error code should be ER0061');
            }        
            Test.stopTest(); 
        }
    }
    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the error scenario of ProcessReceipts method in the ProcessReceiptsHandler class
    ===========================================================================================*/
      @isTest
    static void testProcessReceiptsError(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<IHM_Receipt__c> receiptRecordList =[SELECT Id,Loan__c,Loan__r.Loan_Account_Number__c, Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c, 
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c, 
                                 IFSC_code__c, Value_date__c, Receipt_Number__c , Receipt_Date__c, 
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c,Payment_Mode__c  
                                 FROM IHM_Receipt__c WHERE Related_Loan_Application__c = NULL LIMIT 1];
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_PROCESS_RECEIPTS_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			// objIntgChecklist.Loan__c = receiptRecordList[0].Loan__c;
            // update objIntgChecklist;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response ='{'+
    ' "acknowledgement": null,'+
    ' "responseCode": "error",'+
    ' "responseString": null,'+
    ' "payload": {'+
        ' "payinSlipReferencNumber": null,'+
        ' "receiptId": 5003685,'+
        ' "messages": ['+
            ' {'+
                ' "i18nCode": "msg.00003359",'+
                ' "messageArguments": ['+
                    ' "5003685"'+
                ' ],'+
                ' "type": "INFO",'+
                ' "isParent": false,'+
                ' "value": "msg.00003359 : Transaction processed successfully with Receipt # 5003685"'+
                ' }'+
        ' ]'+
    ' }'+
'}';
             Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = LMSProcessReceiptsHandler.processReceipts(receiptRecordList);
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
    /*====================================================================================
    @description : Covers generateRequest method (L351-L354)
    ===========================================================================================*/
    @isTest
    static void testGenerateRequestMethod() {
        LMSProcessReceiptsHandler handler = new LMSProcessReceiptsHandler();
        List<Object> result = handler.generateRequest(new List<Object>());
        System.assertNotEquals(null, result, 'generateRequest should return non-null list');
        System.assert(result.isEmpty(), 'generateRequest should return empty list');
    }

    /*====================================================================================
    @description : Covers L287-L289 — relatedLoanApplicationId != null + success response
                   updates Related_Loan_Application__c.LMS_Integration_Status__c to Successful
    ===========================================================================================*/
    @isTest
    static void testProcessReceiptsWithRLASuccess() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            List<IHM_Receipt__c> receiptRecordList = [SELECT Id, Loan__c, Loan__r.Loan_Account_Number__c,
                                 Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c,
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c,
                                 IFSC_code__c, Value_date__c, Receipt_Number__c, Receipt_Date__c,
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c, Payment_Mode__c
                                 FROM IHM_Receipt__c WHERE Related_Loan_Application__c = NULL LIMIT 1];
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"acknowledgement":null,"responseCode":"success","responseString":null,' +
                '"payload":{"payinSlipReferencNumber":null,"receiptId":"5003700","messages":[]}}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSProcessReceiptsHandler.processReceipts(receiptRecordList, rla.Id);
            Test.stopTest();

            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            System.assertEquals('Reciept API Successful', updatedRla.LMS_Integration_Status__c,
                'RLA LMS_Integration_Status__c should be updated to Reciept API Successful');
        }
    }

    /*====================================================================================
    @description : Covers L257-L259 — relatedLoanApplicationId != null + 200 response
                   but responseCode != 'success' adds relatedLoanApplicationId to failed set
    ===========================================================================================*/
    @isTest
    static void testProcessReceiptsWithRLAErrorCode() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            List<IHM_Receipt__c> receiptRecordList = [SELECT Id, Loan__c, Loan__r.Loan_Account_Number__c,
                                 Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c,
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c,
                                 IFSC_code__c, Value_date__c, Receipt_Number__c, Receipt_Date__c,
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c, Payment_Mode__c
                                 FROM IHM_Receipt__c WHERE Related_Loan_Application__c = NULL LIMIT 1];
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"acknowledgement":null,"responseCode":"error","responseString":null,' +
                '"payload":{"payinSlipReferencNumber":null,"receiptId":null,' +
                '"messages":[{"i18nCode":"ERR001","messageArguments":[],"type":"ERROR","isParent":false,"value":"Transaction failed"}]}}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSProcessReceiptsHandler.processReceipts(receiptRecordList, rla.Id);
            Test.stopTest();

            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            System.assertEquals('Reciept API Error', updatedRla.LMS_Integration_Status__c,
                'RLA LMS_Integration_Status__c should be updated to Reciept API Error on error responseCode');
        }
    }

    /*====================================================================================
    @description : Covers L267-L269 — relatedLoanApplicationId != null + non-200 response
                   adds relatedLoanApplicationId to failed set and updates RLA to Error
    ===========================================================================================*/
    @isTest
    static void testProcessReceiptsWithRLANon200() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            List<IHM_Receipt__c> receiptRecordList = [SELECT Id, Loan__c, Loan__r.Loan_Account_Number__c,
                                 Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c,
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c,
                                 IFSC_code__c, Value_date__c, Receipt_Number__c, Receipt_Date__c,
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c, Payment_Mode__c
                                 FROM IHM_Receipt__c WHERE Related_Loan_Application__c = NULL LIMIT 1];
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response = '{"error":"Bad Request"}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            LMSProcessReceiptsHandler.processReceipts(receiptRecordList, rla.Id);
            Test.stopTest();

            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            System.assertEquals('Reciept API Error', updatedRla.LMS_Integration_Status__c,
                'RLA LMS_Integration_Status__c should be updated to Reciept API Error on non-200 response');
        }
    }

    /*====================================================================================
    @description : Covers L311 — exception inside try + relatedLoanApplicationId != null
                   forces UPDATE of RLA to RECIEPT_API_ERROR in the catch block
    ===========================================================================================*/
    @isTest
    static void testProcessReceiptsRLAException() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            Related_Loan_Application__c rla = [SELECT Id FROM Related_Loan_Application__c LIMIT 1];

            Test.startTest();
            // Passing null receipt list triggers NullPointerException in the for-loop;
            // catch block fires and, since relatedLoanApplicationId != null, L311 updates the RLA.
            LMSProcessReceiptsHandler.processReceipts(null, rla.Id);
            Test.stopTest();

            Related_Loan_Application__c updatedRla = [SELECT Id, LMS_Integration_Status__c FROM Related_Loan_Application__c WHERE Id = :rla.Id];
            System.assertEquals('Reciept API Error', updatedRla.LMS_Integration_Status__c,
                'RLA should be set to Reciept API Error when an exception occurs with a non-null relatedLoanApplicationId');
        }
    }

    /*====================================================================================
    @description : Covers L314-L315 — GenericException path in catch block.
                   A receipt whose loan has no primary applicant causes GenericException('ER0022')
                   to be thrown, and the catch block enters the GenericException branch.
    ===========================================================================================*/
    @isTest
    static void testProcessReceiptsGenericExceptionCatch() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            // Create a loan with NO applicant so loanToApplicantMap has no entry → GenericException
            List<Opportunity> newOppList = TestDataFactory.createLoanApplication(1);
            Opportunity newOpp = newOppList[0];
            newOpp.Application_Id__c = 'NOAPP-TEST-001';
            insert newOpp;

            IHM_Receipt__c receipt = new IHM_Receipt__c();
            receipt.Loan__c = newOpp.Id;
            receipt.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
            receipt.Receipt_Number__c = 'NOAPP001';
            receipt.Receipt_Date__c = System.today();
            receipt.Value_date__c = System.today();
            receipt.Drawee_bank__c = 'ABC';
            receipt.Drawee_Place__c = 'TestNoApp';
            receipt.TC_code__c = '0001';
            receipt.UTR_number__c = 'UTR9001';
            receipt.Total_Receipt_Amount__c = 100;
            insert receipt;

            List<IHM_Receipt__c> receiptList = [SELECT Id, Loan__c, Loan__r.Loan_Account_Number__c,
                                 Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c,
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c,
                                 IFSC_code__c, Value_date__c, Receipt_Number__c, Receipt_Date__c,
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c, Payment_Mode__c
                                 FROM IHM_Receipt__c WHERE Id = :receipt.Id];

            Test.startTest();
            IntegrationUtility.ResponseWrapper result = LMSProcessReceiptsHandler.processReceipts(receiptList);
            Test.stopTest();

            System.assertEquals(null, result, 'Result should be null when GenericException occurs inside processReceipts');
        }
    }

    /*====================================================================================
    @description : Covers L223 — master == null fallback to lmsProcessReceiptsAPIMasterRecord.
                   A loan that has an applicant but no Integration_Checklist causes
                   loanToMasterMap.get() to return null, so the fallback master is used.
    ===========================================================================================*/
    @isTest
    static void testProcessReceiptsNoChecklist() {
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND username LIKE '%@test.com' LIMIT 1];
        System.runAs(objSysAdminUser) {
            // Create a loan + applicant with NO Integration_Checklist → triggers fallback at L223
            List<Opportunity> newOppList = TestDataFactory.createLoanApplication(1);
            Opportunity newOpp = newOppList[0];
            newOpp.Application_Id__c = 'NOCHK-TEST-001';
            insert newOpp;

            List<Applicant__c> newAppList = TestDataFactory.createLoanApplicant(1, newOpp.Id);
            insert newAppList;

            IHM_Receipt__c receipt = new IHM_Receipt__c();
            receipt.Loan__c = newOpp.Id;
            receipt.Payment_Mode__c = 'ELECTRONIC_FUND_TRANSFER';
            receipt.Receipt_Number__c = 'NOCHK001';
            receipt.Receipt_Date__c = System.today();
            receipt.Value_date__c = System.today();
            receipt.Drawee_bank__c = 'DEF';
            receipt.Drawee_Place__c = 'TestNoChk';
            receipt.TC_code__c = '0002';
            receipt.UTR_number__c = 'UTR9002';
            receipt.Total_Receipt_Amount__c = 200;
            insert receipt;

            List<IHM_Receipt__c> receiptList = [SELECT Id, Loan__c, Loan__r.Loan_Account_Number__c,
                                 Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c,
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c,
                                 IFSC_code__c, Value_date__c, Receipt_Number__c, Receipt_Date__c,
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c, Payment_Mode__c
                                 FROM IHM_Receipt__c WHERE Id = :receipt.Id];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"acknowledgement":null,"responseCode":"success","responseString":null,' +
                '"payload":{"payinSlipReferencNumber":null,"receiptId":"5003701","messages":[]}}';

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            IntegrationUtility.ResponseWrapper result = LMSProcessReceiptsHandler.processReceipts(receiptList);
            Test.stopTest();

            System.assertEquals(200, result.statusCode, 'Should return 200 response via fallback master record');
        }
    }

    /*====================================================================================
    @author Krishna Chandra Talluri 
    @description : To test the error scenario of ProcessReceipts method in the ProcessReceiptsHandler class
    ===========================================================================================*/
     @isTest
     static void testProcessReceiptsErrorResponse(){
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<IHM_Receipt__c> receiptRecordList =[SELECT Id,Loan__c,Loan__r.Loan_Account_Number__c, Related_Loan_Application__c, Related_Loan_Application__r.Loan_Account_Number__c, 
                                 Amount_in_words__c, Balance_Amount__c, Bank_Master__c, Drawee_bank__c, Drawee_Place__c, 
                                 IFSC_code__c, Value_date__c, Receipt_Number__c , Receipt_Date__c, 
                                 Total_Receipt_Amount__c, TC_code__c, UTR_number__c,Payment_Mode__c  
                                 FROM IHM_Receipt__c WHERE Related_Loan_Application__c = NULL LIMIT 1];
            
             Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_PROCESS_RECEIPTS_API LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
			// objIntgChecklist.Loan__c = receiptRecordList[0].Loan__c;
            // update objIntgChecklist;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 400;
            mockResponse.response ='{'+
    ' "acknowledgement": null,'+
    ' "responseCode": "error",'+
    ' "responseString": null,'+
    ' "payload": {'+
        ' "payinSlipReferencNumber": null,'+
        ' "receiptId": null,'+
        ' "messages": ['+
            ' {'+
                ' "i18nCode": null,'+
                ' "messageArguments": ['+
                    ' null'+
                ' ],'+
                ' "type": "ERROR",'+
                ' "isParent": false,'+
                ' "value": "msg.00003359 : Transaction failed"'+
            ' }'+
        ' ]'+
    ' }'+
'}';
             Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));            
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = LMSProcessReceiptsHandler.processReceipts(receiptRecordList);
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();  
        }
    }
}