/**========================================================================================
* @name QCExecutiveSessionLogoutSchedulerTest
* @description Test class for QCExecutiveSessionLogoutScheduler
* @date [30/08/2024]
* @author Kavithanbabu
===========================================================================================*/
@isTest
public class QCExecutiveSessionLogoutSchedulerTest {
    
    @TestSetup
    public static void testSetup()
    {   
        User user =TestDataFactory.createTestUser('Quality Control User','qc_usertest@dev.com');
        UserRole objRole = [Select Id from UserRole where DeveloperName ='QC_Executive'];
        user.UserRoleId = objRole.Id;
        insert user;
    }
    @isTest
    static void testUpdateCaseStatus() {
        
        User testUser= [SELECT id , Profile.Name FROM user WHERE userName = 'qc_usertest@dev.com'];
        
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Post Sanction';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].CPC_Dedupe_Tasks_Status__c = 'Open';
        insert oppList;
        Case cs = New Case();
        cs.Status = 'Assigned';
        cs.Loan_Application__c=  oppList[0].Id;
        cs.Type = 'Quality_Control';
        cs.OwnerId = testUser.Id;
        insert cs;
        
        System.runAs(testUser) {
            Test.startTest();
            try{
                QCExecutiveSessionLogoutScheduler scheduler = new QCExecutiveSessionLogoutScheduler();
                String jobId = System.schedule('QCExecutiveSessionLogoutTest', '0 0 * * * ?', scheduler);
                // Assert that the job has been scheduled
                System.assertEquals(1, [SELECT count() FROM CronTrigger WHERE Id = :jobId]);
            }catch(Exception E){
                System.debug('exception e'+E);
            }
            Test.stopTest();            
        }
    }
}