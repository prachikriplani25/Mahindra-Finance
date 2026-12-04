/**
 * @description       : Test class for PushPDDAPIBatchScheduler
 * @author            : Abinash Moharana
 * @group             :
 * @last modified on  : 27-11-2026
 * @last modified by  : Krishna
 * Modification Log:
 * Krishna   27/11/2026   MT-18032 - testBatchExecution calls start/execute/finish directly so the
 *                        result does not depend on org metadata (excluded record/contract types)
**/
@isTest
public class PushPDDAPIBatchSchedulerTest {

    @testSetup
    static void setupTestData() {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        insert permissionList;
        System.runAs(testUser){
            Integration_Master__c intMaster = new Integration_Master__c();
            intMaster.Name = 'PDD_DETAILS_API';
            intMaster.Http_Method__c = 'POST';
            intMaster.End_Point_URL__c = 'callout:APIGee_Credentials_UAT/communication/v1/sendEmail/';
            intMaster.Content_Type__c = 'application/json';
            intMaster.Is_Mocked_Response__c = false;
            intMaster.Active__c = true;
            intMaster.Success_Code__c = 200;
            insert intMaster;

            List<Branch__c> branchList = TestDataFactory.createBranch(1);
            insert branchList;
            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
            Opportunity opp = loanApplication[0];
            opp.Name = 'Test PDD Loan';
            opp.Branch__c = branchList[0].Id;
            opp.Tenure__c =1;
            opp.Requested_Loan_Amount__c = 2000000;
            opp.Retry_Count__c =0;
            opp.Retry_LMS_Integration__c =true;
            opp.Push_PDD_Integration_Status__c = GlobalConstants.PUSH_PDD_API_NOT_STARTED;
            opp.Sector__c ='BRE';
            opp.Contract_Type__c = 'External_Refinance';
            opp.StageName = GlobalConstants.DO_ISSUANCE;
            opp.Sub_Stage__c = GlobalConstants.DO_ISSUED_SUB_STAGE;
            opp.DO_Issuance_Date__c = System.today();
            opp.LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL;
            Insert opp;

            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, opp.Id);
            applicants[0].Applicant_Type__c = GlobalConstants.APPLICANT;
            applicants[0].Is_Active__c = true;
            insert applicants;

            List<Loan_Asset__c> loanAsset = TestDataFactory.createloanAssetRecords(1);
            loanAsset[0].Loan__c = opp.Id;
            loanAsset[0].Engine_No__c = 'ENG99999';
            loanAsset[0].Chassis_No__c = 'CHAS99999';
            loanAsset[0].Registration_No__c = 'OD02XY1234';
            loanAsset[0].Asset_Cost__c = 500000;
            loanAsset[0].Fuel_Type__c = 'Petrol';
            loanAsset[0].Colour__c = 'Red';
            loanAsset[0].Manufacturing_Year__c = '2025';
            loanAsset[0].Number_of_Owners__c = 1;
            insert loanAsset;

            Valuation_Insurance__c valIns = new Valuation_Insurance__c(
                Loan_Asset__c = loanAsset[0].Id,
                Is_Active__c = true,
                Insurance_Company_Name__c = 'Test Insurance Co',
                Policy_End_date__c = Date.today().addYears(1),
                Insurance_Policy_Number__c = 'POL12345ABC'
            );
            insert valIns;
        }
    }

    /**
     * @description Mock class to simulate the external HTTP Callout response
     */
    private class PDDCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "success", "data": "Test Success"}');
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @description Mock class to simulate a failed API response (covers the catch block in execute)
     */
    private class PDDFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "failure", "data": "Test Failure"}');
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @description Tests start, execute and finish directly and verifies the Opportunity update.
     *              Calling the methods directly keeps the result independent of the
     *              Excluded_Rec_Types_PDD_API and Excluded_Contract_Types_PDD_API metadata values.
     */
    @isTest
    static void testBatchExecution() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' AND Profile.Name = 'System Administrator' LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new PDDCalloutMock());

        System.runAs(testUser) {
            List<Opportunity> scope = [SELECT Id FROM Opportunity LIMIT 1];
            PushPDDAPIBatchScheduler batchJob = new PushPDDAPIBatchScheduler();

            Test.startTest();
            Database.QueryLocator ql = batchJob.start(null);
            batchJob.execute(null, scope);
            batchJob.finish(null);
            Test.stopTest();

            System.assertNotEquals(null, ql, 'Start method should return a query locator.');

            Opportunity updatedOpp = [
                SELECT Id, Push_PDD_Integration_Status__c, Retry_Count__c, Retry_LMS_Integration__c
                FROM Opportunity
                WHERE Id = :scope[0].Id
            ];
            System.assertEquals(GlobalConstants.PUSH_PDD_API_SUCCESSFUL, updatedOpp.Push_PDD_Integration_Status__c, 'PDD Status should be updated to successful.');
            System.assertEquals(0, updatedOpp.Retry_Count__c, 'Retry count should be reset to 0.');
            System.assertEquals(false, updatedOpp.Retry_LMS_Integration__c, 'Retry LMS flag should be reset.');
        }
    }

    /**
     * @description Tests that a failed API response is caught and the Opportunity is not marked successful
     */
    @isTest
    static void testBatchExecutionFailure() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' AND Profile.Name = 'System Administrator' LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new PDDFailureMock());

        System.runAs(testUser) {
            List<Opportunity> scope = [SELECT Id FROM Opportunity LIMIT 1];
            PushPDDAPIBatchScheduler batchJob = new PushPDDAPIBatchScheduler();

            Test.startTest();
            batchJob.execute(null, scope);
            Test.stopTest();

            Opportunity updatedOpp = [SELECT Id, Push_PDD_Integration_Status__c FROM Opportunity WHERE Id = :scope[0].Id];
            System.assertNotEquals(GlobalConstants.PUSH_PDD_API_SUCCESSFUL, updatedOpp.Push_PDD_Integration_Status__c, 'PDD Status should not be successful when API fails.');
        }
    }

    /**
     * @description Tests the batch through Database.executeBatch for full async coverage
     */
    @isTest
    static void testBatchAsyncRun() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' AND Profile.Name = 'System Administrator' LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new PDDCalloutMock());

        System.runAs(testUser) {
            Test.startTest();
            Id jobId = Database.executeBatch(new PushPDDAPIBatchScheduler(), 1);
            Test.stopTest();
            System.assertNotEquals(null, jobId, 'Batch job Id should not be null.');
        }
    }

    /**
     * @description Tests the schedulable interface implementation
     */
    @isTest
    static void testSchedulableExecution() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' AND Profile.Name = 'System Administrator' LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new PDDCalloutMock());

        String cronExp = '0 30 5 * * ?'; // 5:30 AM daily
        String jobId;

        System.runAs(testUser) {
            Test.startTest();
            jobId = System.schedule('Test Daily Push PDD', cronExp, new PushPDDAPIBatchScheduler());
            Test.stopTest();
        }
        System.assertNotEquals(null, jobId, 'The scheduled job ID should not be null.');

        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, NextFireTime FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(cronExp, ct.CronExpression, 'The cron expression should match.');
    }
}