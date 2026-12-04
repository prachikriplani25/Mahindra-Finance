/**
* @author Apoorva Agrawal
* @date 14/02/2025
* @description Test class for FCUApplicantController
*/
@IsTest
private class FCUApplicantControllerTest {
    
    /*******************************************************************************************************
* @description Test Data Setup
*/    
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<Integration_Checklist__c> lstIntegrationChecklist = TestDataFactory.createIntegrationChecklistforFCUPosidexAPI(1, null);
        insert lstIntegrationChecklist;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        
        Opportunity opprt = [SELECT Id From Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        opprt.FCU_Manager__c=UserInfo.getUserId();
        Update opprt;
    }
    /*******************************************************************************************************
* @description To test the getApplicants method in the main class
*/
    @IsTest
    static void testGetApplicants() {
        // Retrieve the test Opportunity
        Opportunity testOpportunity = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        
        Test.startTest();
        List<Applicant__c> applicants = FCUApplicantController.getApplicants(testOpportunity.Id);
        FCUApplicantController.makeCallout(testOpportunity.Id);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(applicants, null, 'Applicants should not be null');
        System.assertEquals(applicants.size(), 1, 'There should be 1 applicants');
        System.assertEquals(applicants[0].Loan__c, testOpportunity.Id, 'Applicants should be linked to the correct Opportunity');
    }
    /*******************************************************************************************************
* @description To test the sendPosidex API method in the main class
*/
    @IsTest
    static void testProcessApplicantsSuccess() {
        Opportunity testOpportunity = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> testApplicants = [SELECT Id, Risk_Alert__c FROM Applicant__c WHERE Loan__c = :testOpportunity.Id];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = testApplicants[0].Id;
        update lstIntgChecklist[0];
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE CreatedDate = TODAY LIMIT 1];
        List<Map<String, Object>> applicantUpdates = new List<Map<String, Object>>();
        for (Applicant__c app : testApplicants) {
            Map<String, Object> appUpdate = new Map<String, Object>{
                'Id' => app.Id,
                    'oldRiskAlert' => app.Risk_Alert__c,
                    'newRiskAlert' => true
                    };
                        applicantUpdates.add(appUpdate);
        }
        
        // Mocking Posidex API Call
        Test.startTest();
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "RequestId": "17638635", "ModuleCode": "MMFSLLOS","UCIC": "60020029540","StatusInfo": {"Status": "E","StatusMessage": "Input data validation failed","ResponseCode": "422","Description": "ucic is already exist" }}';
        
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        String response = FCUApplicantController.processApplicants(testOpportunity.Id, applicantUpdates);
        Test.stopTest();
        
        // Assertions
        System.assertEquals(response, 'Record Updated', 'All applicants should be updated successfully');
        
        // Verify Risk Alert was updated
        List<Applicant__c> updatedApplicants = [SELECT Id, Risk_Alert__c FROM Applicant__c WHERE Loan__c = :testOpportunity.Id];
        for (Applicant__c updatedApp : updatedApplicants) {
            System.assertEquals(updatedApp.Risk_Alert__c, true, 'Risk Alert should be checked');
        }
    }
    /*******************************************************************************************************
* @description To test the locked scenario in the main class
*/
    @IsTest
    static void testProcessApplicantsPreventUnchecking() {
        Opportunity testOpportunity = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> testApplicants = [SELECT Id, Risk_Alert__c FROM Applicant__c WHERE Loan__c = :testOpportunity.Id];
        
        // First, update one applicant to have Risk Alert checked
        testApplicants[0].Risk_Alert__c = true;
        update testApplicants[0];
        
        List<Map<String, Object>> applicantUpdates = new List<Map<String, Object>>{
            new Map<String, Object>{
                'Id' => testApplicants[0].Id,
                    'oldRiskAlert' => true,
                    'newRiskAlert' => false  // Trying to uncheck it
                    }
        };
            
            Test.startTest();
        String response = FCUApplicantController.processApplicants(testOpportunity.Id, applicantUpdates);
        Test.stopTest();
        
        // Assertion: Should not allow unchecking Risk Alert
        System.assertEquals(response, 'Error: You cannot uncheck Risk Alert once it has been checked.', 'Should prevent unchecking Risk Alert');
    }
    @IsTest
    static void testOnlyManagerAllowedPosidexAPI() {
        Opportunity testOpportunity = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> testApplicants = [SELECT Id, Risk_Alert__c FROM Applicant__c WHERE Loan__c = :testOpportunity.Id];
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test123.com');
        testUser.timezonesidkey  = UserInfo.getTimeZone().getId();
        Insert testUser;
        // First, update one applicant to have Risk Alert checked
        testApplicants[0].Risk_Alert__c = true;
        update testApplicants[0];
        
        List<Map<String, Object>> applicantUpdates = new List<Map<String, Object>>();
        Test.startTest();
        String response = FCUApplicantController.processApplicants(testOpportunity.Id, applicantUpdates);
        System.assertEquals(response, System.Label.Posidex_API_No_Application_Data);
        System.runAs (testUser) {
            String response1 = FCUApplicantController.processApplicants(testOpportunity.Id, applicantUpdates);
            System.assertEquals(response1, System.Label.Only_Manager_Allowed_Posidex_API);
        }
        Test.stopTest();
        // Assertion: Should not allow unchecking Risk Alert
    }
    
    @IsTest
    static void testPosidexAPIAlreadyChecked() {
        Opportunity testOpportunity = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> testApplicants = [SELECT Id, Risk_Alert__c FROM Applicant__c WHERE Loan__c = :testOpportunity.Id];
        
        // First, update one applicant to have Risk Alert checked
        testApplicants[0].Risk_Alert__c = true;
        update testApplicants[0];
        
        List<Map<String, Object>> applicantUpdates = new List<Map<String, Object>>{
            new Map<String, Object>{
                'Id' => testApplicants[0].Id,
                    'oldRiskAlert' => true,
                    'newRiskAlert' => true  // Trying to uncheck it
                    }
        };
            
            Test.startTest();
        String response = FCUApplicantController.processApplicants(testOpportunity.Id, applicantUpdates);
        Test.stopTest();
        
        // Assertion: Should not allow unchecking Risk Alert
        System.assertEquals(response, System.Label.Posidex_API_already_Checked);
    }
    
    @IsTest
    static void testProcessApplicantsFailure() {
        Opportunity testOpportunity = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> testApplicants = [SELECT Id, Risk_Alert__c FROM Applicant__c WHERE Loan__c = :testOpportunity.Id];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = testApplicants[0].Id;
        update lstIntgChecklist[0];
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE CreatedDate = TODAY LIMIT 1];
        List<Map<String, Object>> applicantUpdates = new List<Map<String, Object>>();
        for (Applicant__c app : testApplicants) {
            Map<String, Object> appUpdate = new Map<String, Object>{
                'Id' => app.Id,
                    'oldRiskAlert' => app.Risk_Alert__c,
                    'newRiskAlert' => true
                    };
                        applicantUpdates.add(appUpdate);
        }
        
        // Mocking Posidex API Call
        Test.startTest();
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{ "RequestId": "17638635", "ModuleCode": "MMFSLLOS","UCIC": "60020029540","StatusInfo": {"Status": "E","StatusMessage": "Input data validation failed","ResponseCode": "422","Description": "ucic is already exist" }}';
        
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        String response = FCUApplicantController.processApplicants(testOpportunity.Id, applicantUpdates);
        FCUApplicantController.makeCallout(testOpportunity.Id);
        Test.stopTest();
        
        // Assertions
        System.assertEquals(response, 'Record Updated', 'All applicants should be updated successfully');
        
    }
    @IsTest
    static void testFCUApplicantControlerException() {
        Opportunity testOpportunity = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Applicant__c> testApplicants = [SELECT Id, Risk_Alert__c FROM Applicant__c WHERE Loan__c = :testOpportunity.Id];
        
        // First, update one applicant to have Risk Alert checked
        testApplicants[0].Risk_Alert__c = true;
        update testApplicants[0];
        
        List<Map<String, Object>> applicantUpdates = new List<Map<String, Object>>{
            new Map<String, Object>{
                'Id' => 'test',
                    'oldRiskAlert' => 'true',
                    'newRiskAlert' => 123  // Trying to uncheck it
                    }
        };
            
        Test.startTest();
        String response = FCUApplicantController.processApplicants(testOpportunity.Id, applicantUpdates);
        Test.stopTest();
    }
}