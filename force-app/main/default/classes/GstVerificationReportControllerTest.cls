/**
** @author        Adarsh Singh
** @date          09/01/2026 
** @description   Test class GstVerificationReportController
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer              			 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Adarsh Singh                     09/01/2026     	        		Test class GstVerificationReportController
*/
@isTest
private class GstVerificationReportControllerTest {

    @TestSetup
    /********************************************************
    * @description To created test data
    */ 
    static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Insert loanApplication;

        List<Applicant__c> applicantsList = new List<Applicant__c>();

        List<Applicant__c> appList1 =  TestDataFactory.createLoanApplicant(1, loanApplication[0].Id);
        appList1[0].Applicant_Type__c = 'Co-Applicant';
        applicantsList.add(appList1[0]);
        
        List<Applicant__c> appList2 =  TestDataFactory.createLoanApplicant(1, loanApplication[0].Id);
        appList2[0].Applicant_Type__c = 'Guarantor';
        appList2[0].Consider_for_Financial_Eligibility__c = false;
        applicantsList.add(appList2[0]);
        
        List<Applicant__c> appList3 =  TestDataFactory.createLoanApplicant(1, loanApplication[0].Id);
        appList3[0].Applicant_Type__c = 'Applicant';
        appList3[0].Entity_Type__c = 'Non-Individual';
        appList3[0].GSTIN_Number__c = '45GD56FGD';
        applicantsList.add(appList3[0]);

        Insert applicantsList;
    }

    @isTest
    /********************************************************
    * @description To test GstVerificationReportController
    */
    static void testGetWrapperData() {
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity loanApplication = [SELECT Id FROM Opportunity LIMIT 1];
            
            // Call the method to be tested
            Test.startTest();
            List<GstVerificationReportController.ApplicantWrapper> wrapper = GstVerificationReportController.getApplicantDetails(loanApplication.Id);
            Test.stopTest();
            
            // Verify the results
            System.assert(wrapper.size()>0 ,'There should be atlease one record');
        }
    }
}