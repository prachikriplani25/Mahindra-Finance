/**
* @author Deepesh Bansal
* @description Test class for MahindraAIPSIntegrationHandler
*/
@IsTest
public class MahindraAIPSIntegrationHandlerTest {
    
    /*******************************************************************************************************
    * @description Test Data Setup
    * @author Deepesh Bansal
    * @param N/A
    * @param N/A
    */
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Integration_Master__c masterRecord = TestDataFactory.createIntegrationMasterOneAppNotification();
        insert masterRecord;
        
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(2);
        masters[0].Name = GlobalConstants.MF_AI_PS_NOTIFICATION;
        masters[1].Name = GlobalConstants.MF_AI_NOTIFICATION;
        insert masters;

    }
    
    /*******************************************************************************************************
    * @description  To test the Mahindra AI method in the main class  
    * @author Deepesh Bansal
    * @param N/A
    * @param N/A
    */
	@IsTest
    public static void testRetry() {
        Integration_Master__c intMaster = [SELECT Id FROM Integration_Master__c WHERE Name =: GlobalConstants.MF_AI_PS_NOTIFICATION];
        // Test data setup
        Integration_Checklist__c checklistRecord = new Integration_Checklist__c();
        checklistRecord.Is_Latest__c = true;
        checklistRecord.Integration_Master__c = intMaster.Id;
        checklistRecord.Request__c = '{"status":"Success","data":{"request":{"applicationId":"MT25082900121961","action":"postsanction"},"records":{"postSanctionVerification":{"status":"Send Back","objectWrapperList":[{"sectionDetails":[{"sectionName":"Employment/Income Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Viability_Template__c"},{"sectionDetails":[{"sectionName":"Valuation & Insurance Details","fieldsList":["Engine_Number__c"],"CPCRemarks":"ENGINE NUMBER MISMATCH WITH SFDC TO INSURANCE DOCUMENT"}],"recordId":"VINS-385977","objectName":"Valuation_Insurance__c"},{"sectionDetails":[{"sectionName":"Asset Details","fieldsList":["No Send Back"]}],"recordId":"LA-00733543","objectName":"Loan_Asset__c"},{"sectionDetails":[{"sectionName":"Post Sanction Additional Validations","fieldsList":["No Send Back"],"CPCRemarks":"No Send Back"},{"sectionName":"Cash Flow Details","fieldsList":["No Send Back"]},{"sectionName":"Margin Amount Details","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["OHP"],"CPCRemarks":",IN SYSTEM INSURANCE DETAIL ENGINE NUMBER MISMATCH WITH INSURANCE"}],"recordId":"MT25082900121961","objectName":"Opportunity"},{"sectionDetails":[{"sectionName":"Banking Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Banking_Detail__c"},{"sectionDetails":[{"sectionName":"Priority Sector Lending Detail","fieldsList":["No Send Back"]},{"sectionName":"Personal & Contact Details","fieldsList":["No Send Back"]},{"sectionName":"KYC Details","fieldsList":["No Send Back"]},{"sectionName":"Basic Customer Profile","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["No Send Back"]},{"sectionName":"Address Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Applicant__c"},{"sectionDetails":[{"sectionName":"Income Details","fieldsList":["No Send Back"]},{"sectionName":"Bank Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Applicant_Financials__c"}],"cpcName":"Atish Kavhale","cpcCode":"4000077231","caseTAT":{"TotalInMins":14,"IdleInMins":1,"ActualInMins":14}},"dedupeVerification":{"caseTAT":{"IdleInMins":63,"ActualInMins":0,"TotalInMins":0},"objectWrapperList":[{"cpcRemarks":"APPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCH","applicantId":"APPID-01135322","recordId":"e38a2162-57d0-11f0-98cd-c3b4a7293389"},{"cpcRemarks":"APPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCH","applicantId":"APPID-01136421","recordId":"61256783-57df-11f0-be8d-7ba914ad2b1c"}]},"loanApplication":{"Application_Id__c":"MT25082900121961","FCU_Action_Date_Time__c":"2025-09-01T00:02:09.257+0530","FCU_Approver_Remarks":null,"FCU_Manager_Remarks__c":null,"FCU_Sampled_Status__c":null,"FCU_Sampler_Remarks__c":null,"FCU_Status__c":"FCU Screened","FCU_Vendor_Remarks__c":null,"Id":"006OW00000QgLqfYAF"},"cpcOverallTAT":{"totalTimeSpentInMins":67,"IdleTimeSpentInMins":53,"CPC1ExitTime":"00:02:09","CPC1EntryTime":"22:55:09","actualTimeSpentInMins":14}}},"custom_parameter":{"appName":""}}';
        insert checklistRecord;
        
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];

        List<Opportunity> loanApplicationList = [Select Id,StageName from Opportunity limit 1];
        loanApplicationList[0].StageName = 'Post Sanction';
        loanApplicationList[0].Sub_Stage__c = 'CPC Verification';
        update loanApplicationList;

        checklistRecord.Loan__c = loanApplicationList[0].Id;
        update checklistRecord;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"message":"successful"}';

        // Test the retry method
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Integration_Checklist__c icRecord = [SELECT Id, Is_Latest__c, End_Point__c, CreatedDate, Integration_Master__r.Encryption_Required__c, Integration_Master__r.Name, Request__c, Loan__c FROM Integration_Checklist__c WHERE Id =: checklistRecord.Id];
            // Call the method being tested
            MahindraAIPSCallbackIntegrationHandler handler = new MahindraAIPSCallbackIntegrationHandler();
        	IntegrationUtility.ResponseWrapper response = handler.retry(icRecord);
            
            // Verify the response
            System.assertNotEquals(null, response, 'Response should not be null');
        	System.assertEquals(200, response.statusCode, 'Status code should be 200');
        }
        Test.stopTest();

        // Verify the checklist record update
        checklistRecord = [SELECT Is_Latest__c FROM Integration_Checklist__c WHERE Id = :checklistRecord.Id];
        System.assertEquals(true, checklistRecord.Is_Latest__c, 'Is_Latest__c should be false');
    }
    
    /*******************************************************************************************************
    * @description  To test the Mahindra AI method in the main class  
    * @author Deepesh Bansal
    * @param N/A
    * @param N/A
    */
	@IsTest
    public static void testRetry1() {
        Integration_Master__c intMaster = [SELECT Id FROM Integration_Master__c WHERE Name =: GlobalConstants.MF_AI_PS_NOTIFICATION];
        // Test data setup
        Integration_Checklist__c checklistRecord = new Integration_Checklist__c();
        checklistRecord.Is_Latest__c = true;
        checklistRecord.Integration_Master__c = intMaster.Id;
        insert checklistRecord;
        ContentVersion contentVersion = new ContentVersion(
                    Title          = 'Request',
                    PathOnClient   = 'Request.txt',
                    VersionData    = Blob.valueOf('{"status":"Success","data":{"request":{"applicationId":"MT25082900121961","action":"postsanction"},"records":{"postSanctionVerification":{"status":"Send Back","objectWrapperList":[{"sectionDetails":[{"sectionName":"Employment/Income Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Viability_Template__c"},{"sectionDetails":[{"sectionName":"Valuation & Insurance Details","fieldsList":["Engine_Number__c"],"CPCRemarks":"ENGINE NUMBER MISMATCH WITH SFDC TO INSURANCE DOCUMENT"}],"recordId":"VINS-385977","objectName":"Valuation_Insurance__c"},{"sectionDetails":[{"sectionName":"Asset Details","fieldsList":["No Send Back"]}],"recordId":"LA-00733543","objectName":"Loan_Asset__c"},{"sectionDetails":[{"sectionName":"Post Sanction Additional Validations","fieldsList":["No Send Back"],"CPCRemarks":"No Send Back"},{"sectionName":"Cash Flow Details","fieldsList":["No Send Back"]},{"sectionName":"Margin Amount Details","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["OHP"],"CPCRemarks":",IN SYSTEM INSURANCE DETAIL ENGINE NUMBER MISMATCH WITH INSURANCE"}],"recordId":"MT25082900121961","objectName":"Opportunity"},{"sectionDetails":[{"sectionName":"Banking Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Banking_Detail__c"},{"sectionDetails":[{"sectionName":"Priority Sector Lending Detail","fieldsList":["No Send Back"]},{"sectionName":"Personal & Contact Details","fieldsList":["No Send Back"]},{"sectionName":"KYC Details","fieldsList":["No Send Back"]},{"sectionName":"Basic Customer Profile","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["No Send Back"]},{"sectionName":"Address Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Applicant__c"},{"sectionDetails":[{"sectionName":"Income Details","fieldsList":["No Send Back"]},{"sectionName":"Bank Details","fieldsList":["No Send Back"]}],"recordId":"9912d050-84d6-11f0-9b76-edfc497970a8","objectName":"Applicant_Financials__c"}],"cpcName":"Atish Kavhale","cpcCode":"4000077231","caseTAT":{"TotalInMins":14,"IdleInMins":1,"ActualInMins":14}},"dedupeVerification":{"caseTAT":{"IdleInMins":63,"ActualInMins":0,"TotalInMins":0},"objectWrapperList":[{"cpcRemarks":"APPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCH","applicantId":"APPID-01135322","recordId":"e38a2162-57d0-11f0-98cd-c3b4a7293389"},{"cpcRemarks":"APPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCH","applicantId":"APPID-01136421","recordId":"61256783-57df-11f0-be8d-7ba914ad2b1c"}]},"loanApplication":{"Application_Id__c":"MT25082900121961","FCU_Action_Date_Time__c":"2025-09-01T00:02:09.257+0530","FCU_Approver_Remarks":null,"FCU_Manager_Remarks__c":null,"FCU_Sampled_Status__c":null,"FCU_Sampler_Remarks__c":null,"FCU_Status__c":"FCU Screened","FCU_Vendor_Remarks__c":null,"Id":"006OW00000QgLqfYAF"},"cpcOverallTAT":{"totalTimeSpentInMins":67,"IdleTimeSpentInMins":53,"CPC1ExitTime":"00:02:09","CPC1EntryTime":"22:55:09","actualTimeSpentInMins":14}}},"custom_parameter":{"appName":""}}'),
                    IsMajorVersion = true,
        			FirstPublishLocationId = checklistRecord.Id);
            insert contentVersion;
        
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];

        List<Opportunity> loanApplicationList = [Select Id,StageName from Opportunity limit 1];
        loanApplicationList[0].StageName = 'Post Sanction';
        loanApplicationList[0].Sub_Stage__c = 'CPC Verification';
        update loanApplicationList;

        checklistRecord.Loan__c = loanApplicationList[0].Id;
        update checklistRecord;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"message":"successful"}';

        // Test the retry method
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            Integration_Checklist__c icRecord = [SELECT Id, Is_Latest__c, End_Point__c, CreatedDate, Integration_Master__r.Encryption_Required__c, Integration_Master__r.Name, Request__c, Loan__c FROM Integration_Checklist__c WHERE Id =: checklistRecord.Id];
            // Call the method being tested
            MahindraAIPSCallbackIntegrationHandler handler = new MahindraAIPSCallbackIntegrationHandler();
        	IntegrationUtility.ResponseWrapper response = handler.retry(icRecord);
            
            // Verify the response
            System.assertNotEquals(null, response, 'Response should not be null');
        	System.assertEquals(200, response.statusCode, 'Status code should be 200');
        }
        Test.stopTest();

        // Verify the checklist record update
        checklistRecord = [SELECT Is_Latest__c FROM Integration_Checklist__c WHERE Id = :checklistRecord.Id];
        System.assertEquals(true, checklistRecord.Is_Latest__c, 'Is_Latest__c should be false');
    }

    /*******************************************************************************************************
    * @description  Tests sendNotification(Id applicationId, CustomAPIResponse request)
    *               and verifies that deferDML / performDML correctly defer and flush DML.
    * @author Deepesh Bansal
    */
    @IsTest
    public static void testSendNotification() {

        // ── Create a loan application ───────────────────────────────────────────
        Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
        insert loan;

        // ── Enable mock response on the MF_AI_PS_NOTIFICATION Integration Master ─
        Integration_Master__c aiPSMaster = [
            SELECT Id FROM Integration_Master__c
            WHERE Name = :GlobalConstants.MF_AI_PS_NOTIFICATION
            WITH SYSTEM_MODE LIMIT 1
        ];
        aiPSMaster.Is_Mocked_Response__c = true;
        aiPSMaster.Mock_Response__c      = '{"message":"successful"}';
        update aiPSMaster;

        // ── Link an Integration Checklist to the loan so the subquery resolves ──
        List<Integration_Checklist__c> checklists =
            TestDataFactory.createIntegrationChecklist(1, aiPSMaster.Id);
        checklists[0].Loan__c      = loan.Id;
        checklists[0].Is_Latest__c = true;
        insert checklists;

        // ── Build the CustomAPIResponse request ────────────────────────────────
        CustomAPIResponse.RequestInfo requestInfo =
            new CustomAPIResponse.RequestInfo(loan.Application_Id__c, 'postsanction');
        CustomAPIResponse.Data data    = new CustomAPIResponse.Data(requestInfo);
        CustomAPIResponse      request = new CustomAPIResponse('Success', data);

        // ── HTTP mock ──────────────────────────────────────────────────────────
        IntegrationUtility.ResponseWrapper mockResponse =
            new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response   = '{"message":"successful"}';

        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            // Invoke deferDML so DML is deferred during the callout (covers skipDML branch)
            MahindraAIPSCallbackIntegrationHandler.deferDML();

            // ── Method under test ──────────────────────────────────────────────
            IntegrationUtility.ResponseWrapper response =
                MahindraAIPSCallbackIntegrationHandler.sendNotification(loan.Id, request, GlobalConstants.MF_AI_PS_NOTIFICATION);

            // Flush deferred DML (covers performDML)
            MahindraAIPSCallbackIntegrationHandler.performDML();

            // ── Assertions ─────────────────────────────────────────────────────
            System.assertNotEquals(null, response,
                'sendNotification should return a non-null ResponseWrapper');
            System.assertEquals(200, response.statusCode,
                'HTTP status code should be 200 for a successful mock callout');
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description  Covers MFAIPSNotificationQueueable execute success path.
    * @author Deepesh Bansal
    */
    @IsTest
    public static void testMFAIPSNotificationQueueableSuccess() {
        Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
        insert loan;
        
        Integration_Master__c aiNotificationMaster = [
            SELECT Id
            FROM Integration_Master__c
            WHERE Name = :GlobalConstants.MF_AI_NOTIFICATION
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        
        Integration_Master__c aiPSMaster = [
            SELECT Id, Is_Mocked_Response__c, Mock_Response__c
            FROM Integration_Master__c
            WHERE Name = :GlobalConstants.MF_AI_PS_NOTIFICATION
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        
        aiPSMaster.Is_Mocked_Response__c = true;
        aiPSMaster.Mock_Response__c = '{"message":"successful"}';
        update aiPSMaster;
        
        Integration_Checklist__c aiChecklist =
            TestDataFactory.createIntegrationChecklist(1, aiNotificationMaster.Id)[0];
        aiChecklist.Loan__c = loan.Id;
        aiChecklist.Http_Status_Code__c = '200';
        aiChecklist.Reference_ID__c = 'AI-REF-SUCCESS';
        aiChecklist.Is_Latest__c = true;
        insert aiChecklist;
        
        Integration_Checklist__c psChecklist =
            TestDataFactory.createIntegrationChecklist(1, aiPSMaster.Id)[0];
        psChecklist.Loan__c = loan.Id;
        psChecklist.Is_Latest__c = true;
        insert psChecklist;
        
        CustomAPIResponse.RequestInfo requestInfo =
            new CustomAPIResponse.RequestInfo(loan.Application_Id__c, 'postsanction');
        CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo);
        CustomAPIResponse request = new CustomAPIResponse('Success', data);
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"message":"successful"}';
        
        Id queueableJobId;
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        queueableJobId = System.enqueueJob(new MFAIPSNotificationQueueable(loan.Id, request, GlobalConstants.STAGE_POST_SANCTION));
        Test.stopTest();
        
        AsyncApexJob queuedJob = [
            SELECT Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE Id = :queueableJobId
        ];
        System.assertEquals('Completed', queuedJob.Status,
            'Queueable should complete successfully.');
        System.assertEquals(0, queuedJob.NumberOfErrors,
            'Queueable should not fail in success scenario.');
    }
    
    /*******************************************************************************************************
    * @description  Covers MFAIPSNotificationQueueable catch block.
    * @author Deepesh Bansal
    */
    @IsTest
    public static void testMFAIPSNotificationQueueableCatchBlock() {
        Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
        insert loan;
        
        Integration_Master__c aiNotificationMaster = [
            SELECT Id
            FROM Integration_Master__c
            WHERE Name = :GlobalConstants.MF_AI_NOTIFICATION
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        
        Integration_Master__c aiPSMaster = [
            SELECT Id
            FROM Integration_Master__c
            WHERE Name = :GlobalConstants.MF_AI_PS_NOTIFICATION
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        
        Integration_Checklist__c aiChecklist =
            TestDataFactory.createIntegrationChecklist(1, aiNotificationMaster.Id)[0];
        aiChecklist.Loan__c = loan.Id;
        aiChecklist.Http_Status_Code__c = '200';
        aiChecklist.Reference_ID__c = 'AI-REF-CATCH';
        aiChecklist.Is_Latest__c = true;
        insert aiChecklist;
        
        Integration_Checklist__c psChecklist =
            TestDataFactory.createIntegrationChecklist(1, aiPSMaster.Id)[0];
        psChecklist.Loan__c = loan.Id;
        psChecklist.Is_Latest__c = true;
        insert psChecklist;
        
        Id queueableJobId;
        Test.startTest();
        // Passing null request triggers exception in queueable flow and covers catch block.
        queueableJobId = System.enqueueJob(new MFAIPSNotificationQueueable(loan.Id, null, GlobalConstants.STAGE_POST_SANCTION));
        Test.stopTest();
        
        AsyncApexJob queuedJob = [
            SELECT Status, NumberOfErrors
            FROM AsyncApexJob
            WHERE Id = :queueableJobId
        ];
        System.assertEquals('Completed', queuedJob.Status,
            'Queueable should complete even when exception is caught.');
    }

}