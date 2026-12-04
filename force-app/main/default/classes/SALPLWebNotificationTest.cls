/**
** @description   SN-12738 - Test class for SALPL Web notification redirect.
**                Covers SALPLWebUtility, FOSAPIIntegrationHandler (master overloads and retry),
**                FCUNotificationForPV (SALPL Web branch and existing PV branch) and ApprovalNotification.
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bayineni Krishna        02/12/2026      SN-12738       Initial Version
*/
@IsTest
private class SALPLWebNotificationTest {

    // Loan Name is overwritten on insert, so test loans are identified by Application Id
    private static final String SALPL_LOAN_NAME = 'ApplicationId-122SALPLWEB';
    private static final String PV_LOAN_NAME = 'ApplicationId-122PVLOAN';
    private static final String MOCK_SUCCESS = '{"status":"success"}';

    /**
    * @description Creates loans and integration masters used by all test methods
    */
    @TestSetup
    static void setupData(){
        List<Opportunity> loans = TestDataFactory.createLoanApplication(2);
        loans[0].Application_Id__c = SALPL_LOAN_NAME;
        loans[1].Application_Id__c = PV_LOAN_NAME;
        insert loans;

        List<Integration_Master__c> masters = new List<Integration_Master__c>{
            buildMaster(GlobalConstants.SALPL_WEB_NOTIFICATION_MASTER, 'FOSAPIIntegrationHandler', 'callout:APIGee_Credentials/salpl-web/v1/sf-callback/'),
            buildMaster(GlobalConstants.FOSNotificationMaster, 'FOSAPIIntegrationHandler', 'callout:APIGee_Credentials/fos-unified/v1/fos/api/v1/sf-callback/'),
            buildMaster(GlobalConstants.SALPL_WEB_FCU_NOTIFICATION_MASTER, 'FCUNotificationForPV', 'callout:APIGee_Credentials/salpl-web/v1/sf-callback/fcu'),
            buildMaster(GlobalConstants.FCU_NOTIFICATION_FOR_PV, 'FCUNotificationForPV', 'callout:APIGee_Credentials/fos-unified/v1/fos/api/v1/sf-callback/fcu')
        };
        insert masters;

        List<Approval__c> approvals = TestDataFactory.createApprovals(1, null, loans[0].Id);
        approvals[0].Type__c = GlobalConstants.SANCTION;
        approvals[0].Approval_Status__c = GlobalConstants.SEND_BACK;
        insert approvals;
    }

    /**
    * @description Builds a mocked integration master
    */
    private static Integration_Master__c buildMaster(String name, String apexClass, String endPoint){
        return new Integration_Master__c(
            Name = name,
            Apex_Class_Name__c = apexClass,
            End_Point_URL__c = endPoint,
            Http_Method__c = 'POST',
            Content_Type__c = 'application/json',
            Active__c = true,
            Encryption_Required__c = false,
            Is_Mocked_Response__c = true,
            Mock_Response__c = MOCK_SUCCESS,
            Success_Code__c = 200,
            Log_Level__c = 'Log with Request and Response'
        );
    }

    /**
    * @description Sets the http mock used by IntegrationUtility
    */
    private static void setHttpMock(){
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = MOCK_SUCCESS;
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
    }

    /**
    * @description Marks the loan as SALPL Web for the test. PL_Product_Type__c is a restricted picklist
    *              and test loans from TestDataFactory cannot hold SALPL_Web, so the utility cache is used.
    */
    private static void markAsSalplWeb(Id loanId){
        SALPLWebUtility.salplWebLoanCache.put(loanId, true);
    }

    private static Opportunity getLoan(String loanName){
        return [SELECT Id, Name, Application_Id__c, RecordTypeId, PL_Product_Type__c, Contract_Type__c,
                       FCU_Status__c, FCU_Sampled_Status__c, FCU_Sampler_Remarks__c, FCU_Vendor_Remarks__c,
                       FCU_Manager_Remarks__c, FCU_Action_Date_Time__c,
                       CPC_Post_Sanction_Task_Status__c, CPC_Dedupe_Tasks_Status__c
                FROM Opportunity WHERE Application_Id__c = :loanName LIMIT 1];
    }

    private static Integer countChecklists(Id loanId, String masterName){
        return [SELECT COUNT() FROM Integration_Checklist__c
                WHERE Loan__c = :loanId AND Integration_Master__r.Name = :masterName];
    }

    /**
    * @description SALPLWebUtility identifies SALPL Web loans and picks the right masters
    */
    @IsTest
    static void testSalplWebUtility(){
        Opportunity salplLoan = getLoan(SALPL_LOAN_NAME);
        markAsSalplWeb(salplLoan.Id);
        Opportunity pvLoan = getLoan(PV_LOAN_NAME);

        Test.startTest();
        System.assertEquals(true, SALPLWebUtility.isSalplWebLoan(salplLoan.Id), 'SALPL Web loan must be identified');
        System.assertEquals(false, SALPLWebUtility.isSalplWebLoan(pvLoan.Id), 'PV loan is not SALPL Web');
        System.assertEquals(false, SALPLWebUtility.isSalplWebLoan((Id) null), 'Null loan is not SALPL Web');

        System.assertEquals(GlobalConstants.SALPL_WEB_NOTIFICATION_MASTER, SALPLWebUtility.getUnderwriterNotificationMaster(salplLoan.Id));
        System.assertEquals(GlobalConstants.FOSNotificationMaster, SALPLWebUtility.getUnderwriterNotificationMaster(pvLoan.Id));
        System.assertEquals(GlobalConstants.SALPL_WEB_FCU_NOTIFICATION_MASTER, SALPLWebUtility.getFCUNotificationMaster(salplLoan.Id));
        System.assertEquals(GlobalConstants.FCU_NOTIFICATION_FOR_PV, SALPLWebUtility.getFCUNotificationMaster(pvLoan.Id));

        Opportunity contractTypeLoan = new Opportunity(Contract_Type__c = SALPLWebUtility.SALPL_WEB_VALUE);
        System.assertEquals(true, SALPLWebUtility.isSalplWebLoan(contractTypeLoan), 'Contract type SALPL Web must be identified');
        Opportunity productTypeLoan = new Opportunity(PL_Product_Type__c = SALPLWebUtility.SALPL_WEB_VALUE);
        System.assertEquals(true, SALPLWebUtility.isSalplWebLoan(productTypeLoan), 'PL Product Type SALPL Web must be identified');
        Test.stopTest();
    }

    /**
    * @description Underwriter notification for SALPL Web loan goes to SALPL Web master
    */
    @IsTest
    static void testApprovalNotificationSalplWeb(){
        Opportunity salplLoan = getLoan(SALPL_LOAN_NAME);
        markAsSalplWeb(salplLoan.Id);
        Approval__c approval = [SELECT Id FROM Approval__c WHERE Loan__c = :salplLoan.Id LIMIT 1];

        Test.startTest();
        setHttpMock();
        ApprovalNotification.NotificationRequest req = new ApprovalNotification.NotificationRequest();
        req.approval = approval;
        List<ApprovalNotification.NotificationResult> results =
            ApprovalNotification.notifyAprrovalFOS(new List<ApprovalNotification.NotificationRequest>{ req });
        Test.stopTest();

        System.assertEquals(1, results.size(), 'One result expected');
        System.assertEquals(0, countChecklists(salplLoan.Id, GlobalConstants.FOSNotificationMaster), 'SALPL Web loan must not notify FOS');
    }

    /**
    * @description sendNotification overloads with master name, default master and blank master
    */
    @IsTest
    static void testSendNotificationWithMaster(){
        Opportunity salplLoan = getLoan(SALPL_LOAN_NAME);
        markAsSalplWeb(salplLoan.Id);
        Opportunity pvLoan = getLoan(PV_LOAN_NAME);

        Test.startTest();
        setHttpMock();
        IntegrationUtility.ResponseWrapper salplResponse = FOSAPIIntegrationHandler.sendNotification(
            salplLoan.Id, '{"test":"salpl"}', GlobalConstants.ACTION_APPROVAL_UPDATE, GlobalConstants.SALPL_WEB_NOTIFICATION_MASTER);
        IntegrationUtility.ResponseWrapper fosResponse = FOSAPIIntegrationHandler.sendNotification(
            pvLoan.Id, '{"test":"fos"}', GlobalConstants.ACTION_APPROVAL_UPDATE);
        IntegrationUtility.ResponseWrapper blankMasterResponse = FOSAPIIntegrationHandler.sendNotification(
            pvLoan.Id, '{"test":"blank"}', GlobalConstants.ACTION_APPROVAL_UPDATE, '');
        Test.stopTest();

        System.assertNotEquals(null, salplResponse, 'SALPL Web notification response expected');
        System.assertNotEquals(null, fosResponse, 'FOS notification response expected');
        System.assertNotEquals(null, blankMasterResponse, 'Blank master must default to FOS');
    }

    /**
    * @description Retry uses the master of the failed checklist
    */
    @IsTest
    static void testRetryUsesChecklistMaster(){
        Opportunity salplLoan = getLoan(SALPL_LOAN_NAME);
        markAsSalplWeb(salplLoan.Id);
        Integration_Master__c salplMaster = [SELECT Id FROM Integration_Master__c
                                             WHERE Name = :GlobalConstants.SALPL_WEB_NOTIFICATION_MASTER LIMIT 1];
        Integration_Checklist__c failedChecklist = new Integration_Checklist__c(
            Integration_Master__c = salplMaster.Id,
            Loan__c = salplLoan.Id,
            Is_Latest__c = true,
            Status__c = GlobalConstants.FAILED,
            End_Point__c = 'callout:APIGee_Credentials/salpl-web/v1/sf-callback/underwriter',
            Request__c = '{"requestEncryptedData":"testdata"}'
        );
        insert failedChecklist;

        Integration_Checklist__c checklist = [SELECT Id, Status__c, Name, Master_Name__c, Retry_Count__c, Stop_Retry__c, CreatedDate,
                                                     Http_Status_Code__c, End_Point__c, Request__c, Response__c, Loan__c,
                                                     Integration_Master__r.Encryption_Setting__c, Integration_Master__r.Apex_Class_Name__c,
                                                     Integration_Master__r.Encryption_Required__c
                                              FROM Integration_Checklist__c WHERE Id = :failedChecklist.Id];

        Test.startTest();
        setHttpMock();
        IntegrationUtility.ResponseWrapper response = new FOSAPIIntegrationHandler().retry(checklist);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Retry response expected');
        System.assertEquals(GlobalConstants.SALPL_WEB_NOTIFICATION_MASTER, checklist.Master_Name__c, 'Checklist master must be SALPL Web');
    }

    /**
    * @description FCU cleared and FCU Send Back on SALPL Web loan go to SALPL Web FCU master
    */
    @IsTest
    static void testFCUNotificationSalplWeb(){
        Opportunity salplLoan = getLoan(SALPL_LOAN_NAME);
        markAsSalplWeb(salplLoan.Id);
        salplLoan.FCU_Status__c = GlobalConstants.FCU_STATUS_SCREENED;
        Opportunity salplSendBack = salplLoan.clone(true, true, true, true);
        salplSendBack.FCU_Status__c = GlobalConstants.FCU_STATUS_SEND_BACK;

        Test.startTest();
        setHttpMock();
        FCUNotificationForPV.InputVariables screened = new FCUNotificationForPV.InputVariables();
        screened.oppRecord = salplLoan;
        FCUNotificationForPV.validateFCUDetails(new List<FCUNotificationForPV.InputVariables>{ screened });
        FCUNotificationForPV.InputVariables sendBack = new FCUNotificationForPV.InputVariables();
        sendBack.oppRecord = salplSendBack;
        FCUNotificationForPV.validateFCUDetails(new List<FCUNotificationForPV.InputVariables>{ sendBack });
        Test.stopTest();

        System.assertEquals(2, countChecklists(salplLoan.Id, GlobalConstants.SALPL_WEB_FCU_NOTIFICATION_MASTER), 'Two SALPL Web FCU notifications expected');
        System.assertEquals(0, countChecklists(salplLoan.Id, GlobalConstants.FCU_NOTIFICATION_FOR_PV), 'SALPL Web loan must not use PV FCU master');
    }

    /**
    * @description Existing PV behaviour is unchanged and FCU Send Back is not sent for PV
    */
    @IsTest
    static void testFCUNotificationPVUnchanged(){
        Opportunity pvLoan = getLoan(PV_LOAN_NAME);
        pvLoan.FCU_Status__c = GlobalConstants.FCU_STATUS_APPROVED;
        Opportunity pvSendBack = pvLoan.clone(true, true, true, true);
        pvSendBack.FCU_Status__c = GlobalConstants.FCU_STATUS_SEND_BACK;

        Test.startTest();
        setHttpMock();
        FCUNotificationForPV.InputVariables approved = new FCUNotificationForPV.InputVariables();
        approved.oppRecord = pvLoan;
        FCUNotificationForPV.validateFCUDetails(new List<FCUNotificationForPV.InputVariables>{ approved });
        FCUNotificationForPV.InputVariables sendBack = new FCUNotificationForPV.InputVariables();
        sendBack.oppRecord = pvSendBack;
        FCUNotificationForPV.validateFCUDetails(new List<FCUNotificationForPV.InputVariables>{ sendBack });
        Test.stopTest();

        System.assertEquals(1, countChecklists(pvLoan.Id, GlobalConstants.FCU_NOTIFICATION_FOR_PV), 'Only FCU Approved must notify for PV');
        System.assertEquals(0, countChecklists(pvLoan.Id, GlobalConstants.SALPL_WEB_FCU_NOTIFICATION_MASTER), 'PV loan must not use SALPL Web master');
    }
}