/**========================================================================================
* @author : FCUFailedIntegrationReportTest
* @description Test Class for FCUFailedIntegrationReport
* Created Date: [24/07/2024]
* Created By: Yashwanth 
* 
* Date Modified                Modified By                  Description of the update
*  24/07/2024                  Gutha Yashwanth                Initial Version
===========================================================================================*/
@IsTest
public class FCUFailedIntegrationReportTest {
	/**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        
        Insert testUser;
        System.runAs(testUser){
            
            List<Opportunity> lstLoan = TestDataFactory.createLoanApplication(1);
            lstLoan[0].Name = 'Opp with Different RT 2';
            lstLoan[0].StageName = 'Login';
            lstLoan[0].Sub_Stage__c = 'Consent Received';
            lstLoan[0].Contract_Type__c = null;
            lstLoan[0].RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
            lstLoan[0].Lead_Source_Type__c = null;
            lstLoan[0].FCu_Sampler__c = UserInfo.getUserId();
            lstLoan[0].FCu_Vendor__c = UserInfo.getUserId();
            //lstLoan[0].FCu_Manager__c = UserInfo.getUserId();
            lstLoan[0].FCU_Status__c = 'FCU Sampled';
            lstLoan[0].EMI_Frequency__c = '1';
            Insert lstLoan;
            
            Integration_Master__c master = TestDataFactory.createIntegrationMasterOneAppNotification();
        	insert master;        
            
            List<Integration_Checklist__c> checkList = TestDataFactory.createIntegrationChecklistTAEnquiry(1, master.Id);
            checkList[0].Loan__c = lstLoan[0].Id;
            checkList[0].Http_Status_Code__c = '500';
            insert checkList;
        }
    }
    /**
    * @description To test testFailedIntegrationCheckList
    **/
    @IsTest
    public static void testFailedIntegrationCheckList()
    {
        Test.startTest();
        FCUFailedIntegrationReport scheduler = new FCUFailedIntegrationReport();
        String jobId = System.schedule('FCUFailedIntegrationReport', '0 0 * * * ?', scheduler);
        Test.stopTest();
        // Assert that the job has been scheduled
        System.assertEquals(1, [SELECT count() FROM CronTrigger WHERE Id = :jobId]);
    }
}