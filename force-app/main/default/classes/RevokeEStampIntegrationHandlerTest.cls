/**
** @author        snehil.jaiswal
** @date          26/03/2026
** @description   Test class for RevokeEstampIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** snehil.jaiswal          26/03/2026      Initial Version
**
*/
@IsTest
public class RevokeEStampIntegrationHandlerTest {

    private static final String SUCCESS_RESPONSE = '{"status":"success","message":"eStamp revoked successfully"}';
    private static final String FAILED_RESPONSE  = '{"status":"failed","message":"Unable to revoke eStamp"}';

    @testSetup
    public static void testSetup() {
        List<Address__c> lstAddress = TestDataFactory.createLoanApplicantAdd(1, null);
        insert lstAddress;

        Applicant__c objApplicant = [SELECT Id, Loan__c FROM Applicant__c LIMIT 1];
        Opportunity opprt = [SELECT Id FROM Opportunity LIMIT 1];

        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Agreement';
        objDocMaster.VF_PageName__c = 'TestDoc';
        insert objDocMaster;

        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1, objApplicant.Id, objDocMaster.Id);
        lstDocChecklist[0].Document_Name__c = 'Loan Agreement';
        lstDocChecklist[0].Loan__c = opprt.Id;
        lstDocChecklist[0].eStamp_Status__c = 'Completed';
        lstDocChecklist[0].Retry_Count__c = 0;
        insert lstDocChecklist;

        List<Integration_Master__c> lstIntgMaster = TestDataFactory.createIntegrationMasterRevokeEStamp(1);
        lstIntgMaster[0].Is_Mocked_Response__c = true;
        lstIntgMaster[0].Mock_Response__c = SUCCESS_RESPONSE;
        lstIntgMaster[0].Success_Code__c = 200;
        insert lstIntgMaster;
    }

    /**
     * @description Tests that generateRequest returns a well-formed JSON body when
     *              called with all required object types in the record list.
     */
    @IsTest
    public static void testGenerateRequest_Success() {
        Opportunity loan = [SELECT Id, Application_Id__c,Loan_Account_Number__c FROM Opportunity LIMIT 1];
        Document_Checklist__c docChecklist = [SELECT Id, Document_Name__c, Loan__c, eStamp_Status__c,Retry_Count__c FROM Document_Checklist__c LIMIT 1];
        Integration_Master__c intgMaster = [SELECT Id, Name FROM Integration_Master__c LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        List<Object> requestList;

        Test.startTest();
        System.runAs(testUser) {
            RevokeEstampIntegrationHandler handler = new RevokeEstampIntegrationHandler();
            requestList = handler.generateRequest(new List<Object>{
                docChecklist,
                new Integration_Checklist__c(),
                intgMaster,
                loan
            });
        }
        Test.stopTest();

        System.assertEquals(1, requestList.size(), 'Request list should have one element');
        String requestBody = (String) requestList.get(0);
        System.assertNotEquals(null, requestBody, 'Request body should not be null');
        System.assert(requestBody.contains('reference_id'), 'Request should contain reference_id field');
        System.assert(requestBody.contains('consent'), 'Request should contain consent field');
    }

    /**
     * @description Tests that generateRequest returns null when passed an empty list.
     */
    @IsTest
    public static void testGenerateRequest_EmptyList() {
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        List<Object> requestList;

        Test.startTest();
        System.runAs(testUser) {
            RevokeEstampIntegrationHandler handler = new RevokeEstampIntegrationHandler();
            requestList = handler.generateRequest(new List<Object>());
        }
        Test.stopTest();

        System.assertEquals(null, requestList, 'Empty record list should return null');
    }

    /**
     * @description Tests the full success path: the queueable fires, receives a success
     *              response from the mocked API, and sets eStamp_Status__c to "eStamp Revoked".
     */
    @IsTest
    public static void testRevokeEStamp_Success() {
        Opportunity loan = [SELECT Id FROM Opportunity LIMIT 1];
        Document_Checklist__c docChecklist = [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c FROM Document_Checklist__c LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = SUCCESS_RESPONSE;

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEstampIntegrationHandler.revokeEStamp(loan.Id, docChecklist, 4, Utility.getRetryErrorCodes());
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc = [SELECT Id, eStamp_Status__c FROM Document_Checklist__c LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_REVOKED, updatedDoc.eStamp_Status__c,
            'eStamp status should be "eStamp Revoked" after a successful API response');
    }

    /**
     * @description Tests that a failed API response (status != "success") marks the
     *              document checklist as "eStamp Revoked - Failed".
     */
    @IsTest
    public static void testRevokeEStamp_FailedResponse() {
        Opportunity loan = [SELECT Id FROM Opportunity LIMIT 1];
        Document_Checklist__c docChecklist = [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c FROM Document_Checklist__c LIMIT 1];

        Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c LIMIT 1];
        intgMaster.Mock_Response__c = FAILED_RESPONSE;
        update intgMaster;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = FAILED_RESPONSE;

        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEstampIntegrationHandler.revokeEStamp(loan.Id, docChecklist, 4, Utility.getRetryErrorCodes());
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc = [SELECT Id, eStamp_Status__c, Integration_Stage_Message__c
                                            FROM Document_Checklist__c LIMIT 1];
        System.assertEquals(GlobalConstants.ESTAMP_REVOKED_FAILED, updatedDoc.eStamp_Status__c,
            'eStamp status should be "eStamp Revoked - Failed" when the API returns a failure status');
    }

    /**
     * @description Tests that a 5xx HTTP response triggers a retry: Retry_Count__c
     *              is incremented and a new queueable job is enqueued.
     */
    @IsTest
    public static void testRevokeEStamp_5xxRetry() {
        Opportunity loan = [SELECT Id FROM Opportunity LIMIT 1];
        Document_Checklist__c docChecklist = [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c,eStamp_Status__c FROM Document_Checklist__c LIMIT 1];

        Integration_Master__c intgMaster = [SELECT Id FROM Integration_Master__c LIMIT 1];
        intgMaster.Is_Mocked_Response__c = false;
        intgMaster.Mock_Response__c = null;
        update intgMaster;

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 503;
        mockResponse.response = '{"error":"Service Unavailable"}';

        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            RevokeEstampIntegrationHandler.revokeEStamp(loan.Id, docChecklist, 4, Utility.getRetryErrorCodes());
        }
        Test.stopTest();

        Document_Checklist__c updatedDoc = [SELECT Id, Retry_Count__c FROM Document_Checklist__c LIMIT 1];
        System.assertEquals(1, (Integer) updatedDoc.Retry_Count__c,
            'Retry_Count__c should be incremented to 1 after the first 5xx response');
    }

    /**
     * @description Tests that revokeEStamp exits gracefully when no Integration_Master__c
     *              record exists for the RevokeEStamp integration name.
     */
    @IsTest
    public static void testRevokeEStamp_NoIntegrationMaster() {
        Opportunity loan = [SELECT Id FROM Opportunity LIMIT 1];
        Document_Checklist__c docChecklist = [SELECT Id, Document_Name__c, Loan__c, Retry_Count__c FROM Document_Checklist__c LIMIT 1];

        delete [SELECT Id FROM Integration_Master__c LIMIT 1];

        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        Test.startTest();
        System.runAs(testUser) {
            RevokeEstampIntegrationHandler.revokeEStamp(loan.Id, docChecklist, 4, Utility.getRetryErrorCodes());
        }
        Test.stopTest();

        Document_Checklist__c unchangedDoc = [SELECT Id, eStamp_Status__c FROM Document_Checklist__c LIMIT 1];
        System.assertEquals('Completed', unchangedDoc.eStamp_Status__c,
            'eStamp status should remain unchanged when no Integration Master is found');
    }
}