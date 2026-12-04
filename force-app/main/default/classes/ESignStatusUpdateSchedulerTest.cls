/**
 * @description       : Test class for ESignStatusUpdateScheduler
 * @author            : Snehil Jaiswal
 * @created date      : 27-10-2025
 * @last modified on  : 27-10-2025
 * @last modified by  : Snehil Jaiswal
**/
@isTest
public class ESignStatusUpdateSchedulerTest {
    
    /**
     * @description Test scheduling with default batch size
     */
    @isTest
    static void testScheduleWithDefaultBatchSize() {
        // Set mock for callouts
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        
        // Schedule the job
        String cronExp = '0 0 0 * * ?';
        String jobId = System.schedule('Test ESign Status Scheduler', 
                                      cronExp, 
                                      new ESignStatusUpdateScheduler());
        
        // Verify the job was scheduled
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered, NextFireTime
                         FROM CronTrigger 
                         WHERE Id = :jobId];
        
        System.assertEquals(cronExp, ct.CronExpression, 'Cron expression should match');
        System.assertEquals(0, ct.TimesTriggered, 'Job should not have been triggered yet');
        
        Test.stopTest();
    }
    
    /**
     * @description Test scheduling with custom batch size
     */
    @isTest
    static void testScheduleWithCustomBatchSize() {
        // Set mock for callouts
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        
        // Schedule the job with custom batch size
        String cronExp = '0 0 0 * * ?';
        ESignStatusUpdateScheduler scheduler = new ESignStatusUpdateScheduler(20);
        String jobId = System.schedule('Test ESign Status Scheduler Custom', 
                                      cronExp, 
                                      scheduler);
        
        // Verify the job was scheduled
        CronTrigger ct = [SELECT Id, CronExpression, TimesTriggered
                         FROM CronTrigger 
                         WHERE Id = :jobId];
        
        System.assertNotEquals(null, ct, 'Scheduled job should exist');
        System.assertEquals(0, ct.TimesTriggered, 'Job should not have been triggered yet');
        
        Test.stopTest();
    }
    
    /**
     * @description Test execute method directly
     */
    @isTest
    static void testExecuteMethod() {
        // Create test data
        setupTestData();
        
        // Set mock for callouts
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        
        // Execute the scheduler directly
        ESignStatusUpdateScheduler scheduler = new ESignStatusUpdateScheduler();
        String cronExp = '0 0 0 * * ?';
        String jobId = System.schedule('Test Direct Execute', cronExp, scheduler);
        
        // Verify scheduled job exists
        List<CronTrigger> scheduledJobs = [SELECT Id, CronJobDetail.Name 
                                          FROM CronTrigger 
                                          WHERE Id = :jobId];
        
        System.assertEquals(1, scheduledJobs.size(), 'One scheduled job should exist');
        
        Test.stopTest();
    }
    
    /**
     * @description Setup test data
     */
    private static void setupTestData() {
        // Create test loan application
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        insert loanApplication;
        Opportunity loanApp = loanApplication[0];
        
        // Create document master
        // Note: Name field is auto-number, do not set it manually
        Document_Master__c docMaster = new Document_Master__c(
            Document_Name__c = 'Test Doc Master Scheduler',
            Related_To__c = 'Loan Application',
            Active__c = true
        );
        insert docMaster;
        
        // Create document checklist with esign in progress
        Document_Checklist__c docChecklist = new Document_Checklist__c(
            Loan__c = loanApp.Id,
            Document_Master__c = docMaster.Id,
            Document_Name__c = 'Test Scheduler Document',
            eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS,
            Document_Id__c = 'DOC_SCHEDULER_' + System.now().getTime(),
            Docket_Id__c = 'DOCKET_SCHEDULER_' + System.now().getTime()
        );
        insert docChecklist;
    }
    
    /**
     * @description Mock HTTP callout class
     */
    public class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            Map<String, Object> responseMap = new Map<String, Object>{
                'status' => 'success',
                'signer_info' => new List<Object>{
                    new Map<String, Object>{
                        'signer_id' => 'SIGNER_1',
                        'status' => 'signed',
                        'signature_sequence' => '1'
                    }
                }
            };
            
            res.setBody(JSON.serialize(responseMap));
            return res;
        }
    }
}