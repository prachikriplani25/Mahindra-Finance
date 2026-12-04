/**
* @author Gutha Yashwanth
* @date 20/08/2024
* @description Test class for RCLimitUpdateAPIHandler
*/
@IsTest
public class RCLimitUpdateAPIHandlerTest {

    private static final String TEST_APP_ID = 'ApplicationId-122%';

	/*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Applicant__c tmpApplicant = [SELECT Id, Loan__c FROM Applicant__c WHERE Id = :lstAddress[0].Applicant__c LIMIT 1];
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,
                                            Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c
                                        from Addresses__r) from Applicant__c Where Createddate = today LIMIT 1];
        
        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c like :TEST_APP_ID LIMIT 1];
        opprt.DO_Issuance_Date__c = system.today();
        update opprt;
        
        List<Loan_Asset__c> loanAsset = TestDataFactory.createloanAssetRecords(1);
        loanAsset[0].Loan__c = opprt.Id;
        insert loanAsset;
        
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterUpdatRCLimit(1);
        insert lstIntMaster;
        
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
    }
    
    /*******************************************************************************************************
    * @description To test the callRCLimitUpdateAPI method in the main class
    */
    @IsTest
    public static void testRCLimitUpdate() {

        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c like :TEST_APP_ID LIMIT 1];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        lstIntgChecklist[0].Loan__c = opprt.Id;
        update lstIntgChecklist[0];
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "Success","message": "Updated Successfully"}';
        
              
        // Set up mock
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            Opportunity  actualResponse = RCLimitUpdateAPIHandler.callRCLimitUpdateAPI(opprt.ID);
            
            Test.stopTest();  
        } 
    }
    /*******************************************************************************************************
    * @description To test getMetadataValue, getContractType and generateRequest utility methods
    */
    @IsTest
    public static void testHelperMethods() {
        RCLimitUpdateAPIHandler handler = new RCLimitUpdateAPIHandler();

        // getMetadataValue - covers lines 112-117
        String val1 = RCLimitUpdateAPIHandler.getMetadataValue('SomeInstance');
        String val2 = RCLimitUpdateAPIHandler.getMetadataValue('Test/Value&-() With Spaces');
        String val3 = RCLimitUpdateAPIHandler.getMetadataValue('A very long instance name that exceeds forty characters in length');

        // getContractType - covers line 102
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c like :TEST_APP_ID LIMIT 1];
        String contractType = handler.getContractType(opprt.Id);
        System.assertEquals('', contractType);

        // generateRequest - covers line 127
        List<Object> result = handler.generateRequest(new List<Object>());
        System.assertEquals(null, result);

        // getUserId with no Disbursement case - covers lines 89-93, 97-98
        String userId = RCLimitUpdateAPIHandler.getUserId(opprt.Id);
        System.assertEquals(null, userId);
    }

    /*******************************************************************************************************
    * @description To test getUserId when a Disbursement Case exists
    */
    @IsTest
    public static void testGetUserIdWithDisbursementCase() {
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c like :TEST_APP_ID LIMIT 1];
        // Query running user's SAP_Id__c upfront so assertion is not hardcoded
        User runningUser = [SELECT SAP_Id__c FROM User WHERE Id = :UserInfo.getUserId()];

        String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
            .get('CPC_Activity').getRecordTypeId();
        Case disbCase = new Case();
        disbCase.Subject = String.valueOf(opprt.Id) + ' - Disbursement_case';
        disbCase.Status = 'Assigned';
        disbCase.Loan_Application__c = opprt.Id;
        disbCase.Type = 'Disbursement';
        disbCase.RecordTypeId = caseRecordTypeId;
        disbCase.OwnerId = UserInfo.getUserId();
        disbCase.Run_Assignment_Logic__c = false; // prevent auto-reassignment to queue
        insert disbCase;

        // Determine expected value based on who actually owns the case after insert
        // (org triggers may reassign it to a Queue regardless of Run_Assignment_Logic__c)
        Case insertedCase = [SELECT Owner.Type FROM Case WHERE Id = :disbCase.Id];
        String expectedUserId = (insertedCase.Owner.Type == 'User') ? runningUser.SAP_Id__c : null;

        Test.startTest();
        // Covers lines 92-97: case exists, Owner instanceof User check, SAP_Id__c retrieval
        String userId = RCLimitUpdateAPIHandler.getUserId(opprt.Id);
        Test.stopTest();

        System.assertEquals(expectedUserId, userId);
    }

    /*******************************************************************************************************
    * @description To test the callRCLimitUpdateAPI method in the main class
    */
    @IsTest
    public static void testRCLimitUpdateFailure() {
        
        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c like :TEST_APP_ID LIMIT 1];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        lstIntgChecklist[0].Loan__c = opprt.Id;
        update lstIntgChecklist[0];
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '';
        
        
        // Set up mock
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            Opportunity  actualResponse = RCLimitUpdateAPIHandler.callRCLimitUpdateAPI(opprt.ID);
            
            Test.stopTest();  
        } 
    }
}