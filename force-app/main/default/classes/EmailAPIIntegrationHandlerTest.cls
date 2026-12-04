/**
 * @description Test class for EmailAPIIntegrationHandler. 
 * Covers data setup, success/failure scenarios for email sending, JSON payload generation, and callback service logic.
 */
@IsTest
public class EmailAPIIntegrationHandlerTest {

    /**
     * @description Sets up common test data including Integration Master configurations, 
     * Branch, Opportunity, Account, Dealer Location, Loan Asset, and Integration Checklist records.
     */
    @TestSetup
    static void setupTestData() {
        Integration_Master__c masterRec = new Integration_Master__c();
        masterRec.Name = GlobalConstants.EMAIL_API;
        masterRec.Http_Method__c = 'POST';
        masterRec.End_Point_URL__c = 'callout:APIGee_Credentials_UAT/communication/v1/sendEmail/';
        masterRec.Content_Type__c = 'application/json';
        masterRec.Is_Mocked_Response__c = false;
        masterRec.Active__c = TRUE;
        masterRec.Success_Code__c = 200;
        insert masterRec;
        
        Integration_Master__c dmsMasterRec = new Integration_Master__c();
        dmsMasterRec.Name = 'GetDMSDocument'; 
        dmsMasterRec.Http_Method__c = 'POST';
        dmsMasterRec.End_Point_URL__c = 'callout:APIGee_Credentials_UAT/dms/v1/getDocument';
        dmsMasterRec.Content_Type__c = 'application/xml';
        dmsMasterRec.Is_Mocked_Response__c = false;
        dmsMasterRec.Active__c = TRUE;
        dmsMasterRec.Success_Code__c = 200;
        insert dmsMasterRec;
        
        Branch__c testBranch = new Branch__c();
        testBranch.Name = 'Test Branch';
        testBranch.Branch_State_Code__c = '22';        
        testBranch.Branch_Code__c = 'ABC';
        insert testBranch;
        
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Branch__c = testBranch.Id;
        insert oppList;
        
        List<Account> dealer = TestDataFactory.createAccountRecords(1);
        insert dealer;
        
        Dealer_Location__c dealerLocation = new Dealer_Location__c();
        dealerLocation.Name = 'DL-00000002';
        dealerLocation.Dealer__c = dealer[0].Id;
        dealerLocation.Dealer_Location_Code__c = 'DL-00000002';
        dealerLocation.Dealer_Point_Email__c = 'testdealer@example.com';
        dealerLocation.Branch__c = testBranch.Id;
        insert dealerLocation;

        List<Loan_Asset__c> loanAsstList = TestDataFactory.createloanAssetRecords(1);
        loanAsstList[0].Loan__c = oppList[0].Id;
        loanAsstList[0].Dealer_Broker_Name__c = dealer[0].Id;
        loanAsstList[0].Dealer_Location__c = dealerLocation.Id;
        loanAsstList[0].Add_on_Asset_Requirement__c = 'Yes';
        insert loanAsstList;
        
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = oppList[0].Id,
            Reference_ID__c = 'TEST-UUID-001',
            Is_Latest__c = true
        );
        insert checklist;
    }
   /**
     * @description Tests the successful execution of sendEmailRequest,
     * ensuring the Queueable job is successfully enqueued.
     */
    @IsTest
    static void testSendEmailRequest_Success() {
        Opportunity testLoan = [SELECT Id FROM Opportunity LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(testLoan.Id, 'DummyBase64String');
        Test.startTest();
        IntegrationUtility.ResponseWrapper response = handler.sendEmailRequest();
        Test.stopTest();
        System.assertEquals(null, response, 'sendEmailRequest should return null as per current design.');
        Integer queueableJobs = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];
        System.assert(queueableJobs > 0, 'A Queueable job should have been enqueued.');
    }
    
    /**
     * @description Tests that a GenericException is thrown when the DMS document retrieval fails
     * or returns empty content, halting the email process.
     */
    @IsTest
    static void testSendEmailRequest_DMSFailure() {
        Opportunity testLoan = [SELECT Id FROM Opportunity LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(testLoan.Id, null);
        Test.startTest();
        try {
            handler.sendEmailRequest();
            System.assert(false, 'Expected GenericException was not thrown.');
        } catch (Exception e) {
            System.assertEquals('Failed to retrieve document content from DMS API. Aborting email send.', e.getMessage(), 'Incorrect exception message thrown.');
        }
        Test.stopTest();
    }
    
    /**
     * @description Tests the standard JSON request generation for the Email API when 
     * valid asset data is provided (without attachments).
     */
    @IsTest
    static void testGenerateRequest() {
        Loan_Asset__c testAsset = [SELECT Id, Loan__r.Application_Id__c, 
                                          Dealer_Location__r.Dealer_Point_Email__c,Dealer_Location__r.Name,
                                          Dealer_Broker_Name__r.Name,Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Primary_Email_ID__c
                                   FROM Loan_Asset__c LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(null, null);
        List<Object> requestResult = handler.generateRequest(new List<Object>{ testAsset });
        System.assertNotEquals(null, requestResult, 'Generated request should not be null');
        System.assertEquals(1, requestResult.size(), 'Request list should contain one element');
        String jsonPayload = (String) requestResult[0];
        System.assert(jsonPayload.contains('ApplicationId'), 'JSON payload should contain the Application Id');
        System.assert(jsonPayload.contains('testdealer@example.com'), 'JSON payload should contain the Dealer Email');
    }
    
    /**
     * @description Tests that generateRequest safely handles an empty list by returning null.
     */
    @IsTest
    static void testGenerateRequest_EmptyList() {
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(null, null);
        List<Object> requestResult = handler.generateRequest(new List<Object>());
        System.assertEquals(null, requestResult, 'generateRequest should return null for empty input');
    }

    /**
     * @description Tests the callback service's ability to parse a success response and 
     * update the Integration Checklist status to 'Completed'.
     */
    @IsTest
    static void testCallbackService_SuccessResponse() {
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(null, null);
        List<Integration_Checklist__c> checklists = [SELECT Id, Status__c FROM Integration_Checklist__c LIMIT 1];
        String successJson = '{"statusCode":"200", "requestStatus":"success", "messageId":"MSG-001", "custRef":"APP-123456"}';
        ContentVersion mockFile = new ContentVersion(
            Title = 'EmailAPIResponse',
            PathOnClient = 'EmailAPIResponse.json',
            VersionData = Blob.valueOf(successJson)
        );
        insert mockFile;
        Test.startTest();
        handler.callbackService(checklists, new List<ContentVersion>{ mockFile });
        Test.stopTest();
        Integration_Checklist__c updatedChecklist = [SELECT Id, Status__c FROM Integration_Checklist__c WHERE Id = :checklists[0].Id];
        System.assertEquals('Completed', updatedChecklist.Status__c, 'Checklist status should be updated to Completed on success.');
    }

    /**
     * @description Tests the callback service's ability to parse a failed response and 
     * update the Integration Checklist status to 'Failed'.
     */
    @IsTest
    static void testCallbackService_FailedResponse() {
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(null, null);
        List<Integration_Checklist__c> checklists = [SELECT Id, Status__c FROM Integration_Checklist__c LIMIT 1];
        String failJson = '{"statusCode":"400", "requestStatus":"failed", "statusDesc":"Invalid email address"}';
        ContentVersion mockFile = new ContentVersion(
            Title = 'EmailAPIResponse_Fail',
            PathOnClient = 'EmailAPIResponse_Fail.json',
            VersionData = Blob.valueOf(failJson)
        );
        insert mockFile;
        Test.startTest();
        handler.callbackService(checklists, new List<ContentVersion>{ mockFile });
        Test.stopTest();
        Integration_Checklist__c updatedChecklist = [SELECT Id, Status__c FROM Integration_Checklist__c WHERE Id = :checklists[0].Id];
        System.assertEquals('Failed', updatedChecklist.Status__c, 'Checklist status should be updated to Failed on error response.');
    }
    
    /**
     * @description Verifies that the callback service can safely handle null inputs 
     * without throwing NullPointerExceptions.
     */
    @IsTest
    static void testCallbackService_NullInputs() {
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(null, null);
        Test.startTest();
        handler.callbackService(null, null);
        Test.stopTest();
        System.assert(true, 'Method should safely handle null inputs without throwing exceptions.');
    }

    /**
     * @description Tests the JSON request generation when an attachment is present, 
     * ensuring the attachments array and its properties are written correctly.
     */
    @IsTest
    static void testGenerateRequest_WithAttachment() {
        Loan_Asset__c testAsset = [SELECT Id, Loan__r.Application_Id__c, 
                                          Dealer_Location__r.Dealer_Point_Email__c ,Dealer_Location__r.Name
                                          ,Dealer_Broker_Name__r.Name,Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Primary_Email_ID__c
                                   FROM Loan_Asset__c LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(null, null);
        handler.docRecId = '069000000000000AAA';                  
        handler.base64String = 'VGhpcyBpcyB0ZXN0IGJhc2U2NA=='; 
        handler.docName = 'TestDocument.pdf';
        List<Object> requestResult = handler.generateRequest(new List<Object>{ testAsset });
        System.assertNotEquals(null, requestResult, 'Generated request should not be null');
        System.assertEquals(1, requestResult.size(), 'Request list should contain one element');
        String jsonPayload = (String) requestResult[0];
        System.assert(jsonPayload.contains('attachments'), 'JSON payload should contain the attachments array.');
        System.assert(jsonPayload.contains('TestDocument.pdf'), 'JSON payload should contain the document name.');
        System.assert(jsonPayload.contains('VGhpcyBpcyB0ZXN0IGJhc2U2NA=='), 'JSON payload should contain the base64 string.');
    }
    
    //new
	/**
     * @description Tests the successful execution of the native email sending process.
     * Ensures attachment logic and standard Messaging.SingleEmailMessage limits are respected.
     */
    @IsTest
    static void testSendNativeDealerEmail_Success() {
        Opportunity testLoan = [SELECT Id FROM Opportunity LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(testLoan.Id, '069000000000000AAA');
        handler.docName = 'NativeTestDocument.pdf';
        handler.base64String = 'VGVzdERvY3VtZW50';
        Test.startTest();
        handler.sendNativeDealerEmail(); 
        Test.stopTest();
        System.assert(true, 'sendNativeDealerEmail completed without exceptions.');
    }

    /**
     * @description Tests the parser logic when a user enters multiple emails separated 
     * by commas and semicolons, including some extra whitespaces.
     */
    @IsTest
    static void testMultipleCommaSeparatedEmails() {
        Dealer_Location__c dl = [SELECT Id FROM Dealer_Location__c LIMIT 1];
        dl.Dealer_Point_Email__c = 'valid1@example.com, valid2@example.com ; valid3@example.com';
        update dl;
        Loan_Asset__c testAsset = [SELECT Id, Loan__r.Application_Id__c, 
                                          Dealer_Location__r.Dealer_Point_Email__c,Dealer_Location__r.Name
                                          ,Dealer_Broker_Name__r.Name,Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Primary_Email_ID__c
                                   FROM Loan_Asset__c LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(null, null);
        Test.startTest();
        List<Object> requestResult = handler.generateRequest(new List<Object>{ testAsset });
        Test.stopTest();
        String jsonPayload = (String) requestResult[0];
        System.assert(jsonPayload.contains('valid1@example.com'), 'Payload should contain first parsed email.');
        System.assert(jsonPayload.contains('valid3@example.com'), 'Payload should contain semicolon parsed email.');
    }

    /**
     * @description Tests the negative path where the dealer email field contains 
     * entirely invalid email formats. Ensures the native mail method aborts cleanly.
     */
    @IsTest
    static void testSendNativeDealerEmail_InvalidEmails() {
        Dealer_Location__c dl = [SELECT Id FROM Dealer_Location__c LIMIT 1];
        dl.Dealer_Point_Email__c = 'bademail1, ; , no-domain@ , @missingprefix.com';
        update dl;
        Opportunity testLoan = [SELECT Id FROM Opportunity LIMIT 1];
        testLoan.ABM_E_mail__c = 'noreply@dummy.com';
        update testLoan;
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(testLoan.Id, 'DummyBase64String');
        Test.startTest();
        handler.sendNativeDealerEmail();
        Test.stopTest();
        System.assertEquals(0, Limits.getEmailInvocations(), 'No email should be sent if all parsed addresses are invalid.');
    }

    /**
     * @description Tests the early exit in sendNativeDealerEmail when no Loan Asset 
     * is found for the given Record ID.
     */
    @IsTest
    static void testSendNativeDealerEmail_NoAsset() {
        Id dummyOppId = '006000000000000AAA';
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(dummyOppId, 'DummyBase64String');
        Test.startTest();
        handler.sendNativeDealerEmail();
        Test.stopTest();
        System.assertEquals(0, Limits.getEmailInvocations(), 'No email should be sent if Loan Asset is null.');
    }
    
    /**
     * @description Tests the default path of processEmailNotification. 
     * In a standard test environment, daily Org limits are rarely exceeded, 
     * so this naturally covers the 'canSendNative = true' routing logic.
     */
    @IsTest
    static void testProcessEmailNotification_DefaultNative() {
        Opportunity testLoan = [SELECT Id FROM Opportunity LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(testLoan.Id, '069000000000000AAA');
        handler.docName = 'NativeTestDocument.pdf';
        handler.base64String = 'VGVzdERvY3VtZW50'; 
        Test.startTest();
        IntegrationUtility.ResponseWrapper response = handler.processEmailNotification();
        Test.stopTest();
        System.assertEquals(null, response, 'Method should return null upon completion.');
    }

    /**
     * @description Artificially consumes the transaction email limit to force 
     * the 'hasTransactionCapacity' check to fail. This guarantees test coverage 
     * for the external API fallback block (the 'else' condition).
     */
    @IsTest
    static void testProcessEmailNotification_ForceApiFallback() {
        Opportunity testLoan = [SELECT Id FROM Opportunity LIMIT 1];
        EmailAPIIntegrationHandler handler = new EmailAPIIntegrationHandler(testLoan.Id, 'DummyBase64String');
        Test.startTest();
        Integer emailLimit = Limits.getLimitEmailInvocations();
        for (Integer i = 0; i < emailLimit; i++) {
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] {'limitburn' + i + '@example.com'});
            mail.setSubject('Burn limit');
            mail.setPlainTextBody('Burn limit');
            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail }, false); 
        }
        IntegrationUtility.ResponseWrapper response = handler.processEmailNotification();
        Test.stopTest();
        Integer queueableJobs = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];
        System.assert(queueableJobs > 0, 'API Fallback should have executed and enqueued a Queueable job.');
    }
    
    /**
     * @description Tests the getBase64forAttachment method for null inputs 
     * and gracefully handling failed/mocked callout responses.
     */
    @IsTest
    static void testGetBase64forAttachment() {
        Test.startTest();
        String nullResult = EmailAPIIntegrationHandler.getBase64forAttachment(null);
        System.assertEquals('', nullResult, 'Method should return an empty string when a null Id is provided.');
        Id dummyDocId = '069000000000000AAA'; 
        String dummyResult = EmailAPIIntegrationHandler.getBase64forAttachment(dummyDocId);
        System.assertEquals('', dummyResult, 'Method should return an empty string if the callout response is invalid or missing.');
        Test.stopTest();
    }
}