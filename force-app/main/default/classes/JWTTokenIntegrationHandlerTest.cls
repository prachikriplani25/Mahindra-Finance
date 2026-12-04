@isTest
public class JWTTokenIntegrationHandlerTest {
	/**
* @description Method for data setup 
*/
    @testSetup
    
    public static void testSetup(){
        List<Opportunity> lstLoan = TestDataFactory.createLoanApplication(1);
        lstLoan[0].Name = 'Opp with Different RT 2';
        lstLoan[0].StageName = 'Sanction';
        lstLoan[0].Sub_Stage__c = 'RCU and CPV';
        lstLoan[0].Contract_Type__c = null;
        lstLoan[0].RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
        lstLoan[0].Lead_Source_Type__c = null;
        lstLoan[0].FCU_Sampler__c = UserInfo.getUserId();
        lstLoan[0].FCU_Vendor__c = UserInfo.getUserId();
        //lstLoan[0].FCU_Manager__c = UserInfo.getUserId();
        lstLoan[0].EMI_Frequency__c = null;
        Insert lstLoan;
        List<Integration_Master__c> createIntegrationMasterJWDToken = TestDataFactory.createIntegrationMasterLMSLANNumber(1, 'JwtToken');
        createIntegrationMasterJWDToken[0].Name = 'JwtToken';
        insert createIntegrationMasterJWDToken;
        Document_Master__c dm = new Document_Master__c(Active__c = TRUE, Document_Category__c = 'Others Documents',
                                                       Document_Sub_Category__c = 'Others',
                                                       Document_Name__c = 'Others');
        insert dm;
        List<Document_Checklist__c> dcList = TestDataFactory.createDocumentChecklistWithQueryVerification(1, null, dm.Id);
        dcList[0].Loan__c = lstLoan[0].Id;
        insert dcList;
    }
    
    /**
* @description Method for getting GetJWTToken
*/   
    @isTest
    static void testGetJWTToken() {
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        Document_Master__c dm = [Select Id from Document_Master__c where Document_Category__c = 'Others Documents'
                                 AND Document_Sub_Category__c = 'Others'
                                 AND Document_Name__c = 'Others' LIMIT 1];
        List<Document_Checklist__c> dc = [SELECT id FROM Document_Checklist__c
                                   	WHERE Document_Master__c =: dm.Id limit 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Succesfully processed eSign Request with document","document_id" : "1234","docket_id" : "1234"}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        Test.startTest();
        System.runAs(lstSysAdminUser[0]) {
            IntegrationUtility.ResponseWrapper response = JWTTokenIntegrationHandler.getJWTToken(dc[0].Id);
            JWTTokenIntegrationHandler jwtInstance = new JWTTokenIntegrationHandler();
            jwtInstance.generateRequest(dc);
            jwtInstance.dataGenerator();
            System.assertEquals(200, response.statuscode,'status code should be 200');
        }
       Test.stopTest();
    }
}