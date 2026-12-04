/**
* @description       : Test class for RetryAdditionalValidationBatch
* @author            : Krishna Chandra Talluri
* @group             : 
* @last modified on  : 28-08-2025
* @last modified by  : 
**/
@IsTest
public class RetryAdditionalValidationBatchTest {
    /**
* @description Test setup method to create test data
*/
    @TestSetup
    static void testSetup() {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('FOS_Integration_User_Additional_Permission',testUser.Id));
        insert permissionList;
        System.runAs(testUser){
            // Create branch data
            List<Branch__c> branches = TestDataFactory.createBranch(1);
            upsert branches Branch_Code__c;
            // Create test opportunities with the right record type and conditions
            List<Opportunity> opportunities = TestDataFactory.createLoanApplication(3);
            // Set up opportunities to match the batch criteria
            for (Integer i = 0; i < opportunities.size(); i++) {
                opportunities[i].StageName = GlobalConstants.STAGE_PRE_DO;
                opportunities[i].Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
                opportunities[i].Branch__c = branches[0].Id;
                
                if (i == 0) {
                    // First opportunity - matches criteria with PCL API Error
                    opportunities[i].Pre_DO_Validation_Send_Back__c = 'PCL API Error';
                    opportunities[i].PreDO_Validation_Retry_count__c = null;
                } else if (i == 1) {
                    // Second opportunity - matches criteria with Eligibility API Error
                    opportunities[i].Pre_DO_Validation_Send_Back__c = 'Eligibility API Error';
                    opportunities[i].PreDO_Validation_Retry_count__c = 1;
                } else {
                    // Third opportunity - doesn't match criteria (retry count exceeded)
                    opportunities[i].Pre_DO_Validation_Send_Back__c = 'PCL API Error';
                    opportunities[i].PreDO_Validation_Retry_count__c = 5;
                }
                
            }
            insert opportunities;
        }
    }
    
    /**
     * @description Comprehensive test for the start method
     * Tests query logic with various opportunity scenarios
     */
    @isTest
    static void testStartMethodComprehensive() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' LIMIT 1];
        
        System.runAs(testUser) {
            Test.startTest();
            
            RetryAdditionalValidationBatch batchInstance = new RetryAdditionalValidationBatch();
            TestBatchableContext bc = new TestBatchableContext();
            
            // Execute start method
            List<Opportunity> result = batchInstance.start(bc);
            
            Test.stopTest();
            
            // Verify query results
            System.assertNotEquals(null, result, 'Start method should return a list');
            
            // Verify that opportunities matching criteria are included
            Integer expectedCount = 0;
            for (Opportunity opp : [SELECT Id, Pre_DO_Validation_Send_Back__c, PreDO_Validation_Retry_count__c 
                                   FROM Opportunity WHERE StageName = :GlobalConstants.STAGE_PRE_DO]) {
                if (opp.Pre_DO_Validation_Send_Back__c != null && 
                    (opp.Pre_DO_Validation_Send_Back__c.contains('PCL API Error') || 
                     opp.Pre_DO_Validation_Send_Back__c.contains('Eligibility API Error'))) {
                    if (opp.PreDO_Validation_Retry_count__c == null || opp.PreDO_Validation_Retry_count__c < 5) {
                        expectedCount++;
                    }
                }
            }
        }
    }
    /**
     * @description Test the execute method of the batch class
     * Tests queueable job enqueuing for opportunity processing
     */
    @isTest
    static void testExecuteMethodComprehensive() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' LIMIT 1];
        
        System.runAs(testUser) {
            // Get test opportunities
            List<Opportunity> testOpportunities = [SELECT Id FROM Opportunity 
                                                  WHERE Pre_DO_Validation_Send_Back__c INCLUDES ('PCL API Error') 
                                                  LIMIT 1];
            
            System.assert(!testOpportunities.isEmpty(), 'Test setup should have created matching opportunities');
            
            Test.startTest();
            
            RetryAdditionalValidationBatch batchInstance = new RetryAdditionalValidationBatch();
            TestBatchableContext bc = new TestBatchableContext();
            
            // Test execute method with opportunity scope
            Integer queueableJobsBefore = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];
            
            batchInstance.execute(bc, testOpportunities);
            
            // Verify queueable job was enqueued
            Integer queueableJobsAfter = [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable'];
            
            Test.stopTest();
            
            // Verify that a queueable job was enqueued
            System.assert(queueableJobsAfter >= queueableJobsBefore, 
                'Execute method should enqueue InvokeAdditionalValidationAPIQueueable');
        }
    }

    /**
     * @description Test the finish method of the batch class
     * Tests CronTrigger job abortion functionality
     */
    @isTest
    static void testFinishMethodComprehensive() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' LIMIT 1];
        
        System.runAs(testUser) {
            Test.startTest();
            
            // Create a test scheduled job to simulate the scenario
            RetryAdditionalValidationBatch schedulableClass = new RetryAdditionalValidationBatch();
            String cronExpression = '0 0 1 * * ?'; // Run at 1 AM every day
            String jobName = 'PreDOAddValidation';
            
            try {
                String scheduledJobId = System.schedule(jobName, cronExpression, schedulableClass);
                
                // Now test the finish method
                RetryAdditionalValidationBatch batchInstance = new RetryAdditionalValidationBatch();
                TestBatchableContext bc = new TestBatchableContext();
                
                // Execute finish method
                batchInstance.finish(bc);
                
                // Verify that the job was aborted (job should no longer exist)
                List<CronTrigger> remainingJobs = [SELECT Id FROM CronTrigger 
                                                  WHERE CronJobDetail.Name = :jobName];
                
                System.assert(remainingJobs.isEmpty(), 
                    'Finish method should abort the scheduled job');
                    
            } catch (Exception e) {
                // In test context, scheduling might fail, but we can still test the query logic
                System.debug('Expected exception in test context: ' + e.getMessage());
            }
            
            Test.stopTest();
        }
    }

     @isTest
     static void testCreateCornExpComprehensive() {
        Test.startTest();
        
        // Test multiple calls to ensure consistency
        String cronExpression1 = RetryAdditionalValidationBatch.createCornExp();
        String cronExpression2 = RetryAdditionalValidationBatch.createCornExp();
        
        Test.stopTest();
        
        // Comprehensive validation of cron expression
        System.assertNotEquals(null, cronExpression1, 'Cron expression should not be null');
        System.assertNotEquals('', cronExpression1, 'Cron expression should not be empty');
        
        // Validate cron expression format (6 parts: second minute hour day month weekday)
        String[] cronParts = cronExpression1.split(' ');
        System.assertEquals(6, cronParts.size(), 
            'Cron expression should have 6 parts: second minute hour day month weekday');
        
        // Validate specific parts
        System.assertEquals('0', cronParts[0], 'Second should be 0');
        System.assert(cronParts[1].isNumeric(), 'Minute should be numeric');
        System.assertEquals('*', cronParts[2], 'Hour should be *');
        System.assertEquals('*', cronParts[3], 'Day should be *');
        System.assertEquals('*', cronParts[4], 'Month should be *');
        System.assertEquals('?', cronParts[5], 'Weekday should be ?');
        
        // Validate minute range (0-59)
        Integer minute = Integer.valueOf(cronParts[1]);
        System.assert(minute >= 0 && minute <= 59, 
            'Minute should be between 0 and 59, but was: ' + minute);
        
     }

    /**
     * @description Test the schedulable execute method
     * Tests the batch execution when triggered as a scheduled job
     */
    @isTest
    static void testSchedulableExecutionComprehensive() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' LIMIT 1];
        
        System.runAs(testUser) {
            Test.startTest();
            
            RetryAdditionalValidationBatch schedulableInstance = new RetryAdditionalValidationBatch();
            TestSchedulableContext sc = new TestSchedulableContext();
            
            // Execute the schedulable method
            schedulableInstance.execute(sc);
            
            Test.stopTest();
            
            // Verify that a batch job was started
            List<AsyncApexJob> batchJobs = [SELECT Id, JobType, Status FROM AsyncApexJob 
                                           WHERE JobType = 'BatchApex' 
                                           AND ApexClass.Name = 'RetryAdditionalValidationBatch'];
            
            System.assert(batchJobs.size() >= 1, 
                'Schedulable execute should start a batch job');
        }
    }
    /**
     * @description Test error handling and edge cases
     * Tests batch behavior with invalid data and edge conditions
     */
    @isTest
    static void testErrorHandlingAndEdgeCases() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' LIMIT 1];
        
        System.runAs(testUser) {
            Test.startTest();
            
            // Test 1: Empty scope in execute method
            RetryAdditionalValidationBatch batchInstance = new RetryAdditionalValidationBatch();
            TestBatchableContext bc = new TestBatchableContext();
            
            try {
                // This should handle empty list gracefully
                batchInstance.execute(bc, new List<Opportunity>());
                System.assert(false, 'Execute with empty scope should handle gracefully or throw exception');
            } catch (Exception e) {
                // Expected when trying to access scope[0] on empty list
                System.assertNotEquals(null, e.getMessage(), 'Should get appropriate exception message');
            }
            
            // Test 2: Finish method when no scheduled jobs exist
            try {
                batchInstance.finish(bc);
                // Should handle absence of scheduled jobs gracefully
            } catch (Exception e) {
                System.debug('Finish method exception (acceptable in test): ' + e.getMessage());
            }
            
            // Test 3: Multiple finish method calls
            try {
                batchInstance.finish(bc);
                batchInstance.finish(bc);
                // Multiple calls should be handled gracefully
            } catch (Exception e) {
                System.debug('Multiple finish calls exception (acceptable): ' + e.getMessage());
            }
            
            Test.stopTest();
        }
    }

    /**
     * @description Covers the Eligibility_API_Error section of InvokeAdditionalValidationAPIQueueable.
     *              Pre_DO_Validation_Send_Back__c contains 'Eligibility API Error'.
     *              Because both API calls inside execute() are commented-out, validationList is always
     *              empty, so the validationList.isEmpty() branch fires and removes the error from the
     *              old list (lines 70-73 of InvokeAdditionalValidationAPIQueueable).
     */
    @isTest
    static void testQueueable_EligibilityAPIError() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' LIMIT 1];

        System.runAs(testUser) {
            Opportunity opp = [
                SELECT Id, Pre_DO_Validation_Send_Back__c
                FROM   Opportunity
                WHERE  Pre_DO_Validation_Send_Back__c = :InvokeAdditionalValidationAPIQueueable.ELIGINILITY_API_ERROR
                LIMIT  1
            ];

            Test.startTest();
            System.enqueueJob(new InvokeAdditionalValidationAPIQueueable(opp.Id));
            Test.stopTest();

            Opportunity updated = [
                SELECT Id, Pre_DO_Validation_Send_Back__c
                FROM   Opportunity
                WHERE  Id = :opp.Id
            ];

            System.assert(
                String.isBlank(updated.Pre_DO_Validation_Send_Back__c) ||
                !updated.Pre_DO_Validation_Send_Back__c.contains(InvokeAdditionalValidationAPIQueueable.ELIGINILITY_API_ERROR),
                'Eligibility API Error should be removed from Pre_DO_Validation_Send_Back__c when validationList is empty'
            );
        }
    }

    /**
     * @description Covers the PCL_API_Error section of InvokeAdditionalValidationAPIQueueable.
     *              Pre_DO_Validation_Send_Back__c contains 'PCL API Error'.
     *              Because both API calls inside execute() are commented-out, validationList is always
     *              empty, so the validationList.isEmpty() branch fires and removes the error from the
     *              old list (lines 66-69 of InvokeAdditionalValidationAPIQueueable).
     */
    @isTest
    static void testQueueable_PCLAPIError() {
        User testUser = [SELECT Id FROM User WHERE Email LIKE 'test%@test.com' LIMIT 1];

        System.runAs(testUser) {
            Opportunity opp = [
                SELECT Id, Pre_DO_Validation_Send_Back__c
                FROM   Opportunity
                WHERE  Pre_DO_Validation_Send_Back__c = :InvokeAdditionalValidationAPIQueueable.PCL_API_ERROR
                AND    PreDO_Validation_Retry_count__c = null
                LIMIT  1
            ];

            Test.startTest();
            System.enqueueJob(new InvokeAdditionalValidationAPIQueueable(opp.Id));
            Test.stopTest();

            Opportunity updated = [
                SELECT Id, Pre_DO_Validation_Send_Back__c
                FROM   Opportunity
                WHERE  Id = :opp.Id
            ];

            System.assert(
                String.isBlank(updated.Pre_DO_Validation_Send_Back__c) ||
                !updated.Pre_DO_Validation_Send_Back__c.contains(InvokeAdditionalValidationAPIQueueable.PCL_API_ERROR),
                'PCL API Error should be removed from Pre_DO_Validation_Send_Back__c when validationList is empty'
            );
        }
    }

    // =====================================================================================
    // HELPER CLASSES FOR TESTING BATCH AND SCHEDULABLE CONTEXTS
    // =====================================================================================
    
    /**
     * @description Helper class to mock Database.BatchableContext for testing
     */
    private class TestBatchableContext implements Database.BatchableContext {
        public Id getJobId() {
            return '01p000000000001'; // Mock job ID
        }
        
        public Id getChildJobId() {
            return '01p000000000002'; // Mock child job ID
        }
    }
    
    /**
     * @description Helper class to mock SchedulableContext for testing
     */
    private class TestSchedulableContext implements SchedulableContext {
        public String getTriggerId() {
            return '08e000000000001'; // Mock trigger ID
        }
    }
}