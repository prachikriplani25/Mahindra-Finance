/**
** @author        Abdul Hussain
** @date          15/11/2023
** @description   Test class for LoanAgreementController
** Test class :   
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         15/11/2023     UDBTEY-4132      Initial Version
**
*/
@isTest
private class LoanAgreementControllerTest {
    /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        TestDataFactory.assignPermission();
        // Create test data
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        lstAddress[0].Address_Type__c ='Permanent';
        // lstAddress[0].Landmark__c = 'Near Hospital';  RG 1107 US1799 Commented as field removed
        insert lstAddress;
       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1]; 
        List<Applicant__c> applicantsList = new List<Applicant__c>();
        
        Applicant__c primaryApplicant = [Select Id From Applicant__c 
                                      Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];

        List<Applicant__c> appList =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
        appList[0].Applicant_Type__c = 'Applicant';
        appList[0].Father_Name__c = 'Mr. Ramesh Kumar';
        appList[0].Spouse_Name__c = null;
        appList[0].Consider_for_Financial_Eligibility__c = true;
        appList[0].PSL_Category__c = 'Agriculture - With Land Holding';
        appList[0].Agriculture_Category__c= 'Farmer (Own Land)'; // RG : Changed as part of UDBTEY-4111
        appList[0].Landholding__c = 'Above 5 Acre (2 ha)';
        appList[0].Id =primaryApplicant.Id;
        update appList;
        
        //applicantsList.add(appList[0]);
       
        List<Applicant__c> appList1 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
        appList1[0].Applicant_Type__c = 'Co-Applicant';
        appList1[0].Father_Name__c = null;
        appList1[0].Spouse_Name__c = 'Mrs. Ramya';
        appList1[0].Party_Relationship__c = 'Self';
        applicantsList.add(appList1[0]);
        
        List<Applicant__c> appList2 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
        appList2[0].Applicant_Type__c = 'Guarantor';
        appList2[0].Father_Name__c = 'Mr. Ramesh Kumar';
        appList2[0].Spouse_Name__c = 'Mrs. Ramya';
        appList2[0].Middle_Name__c = null;
        appList2[0].Party_Relationship__c = 'Self';
        appList2[0].Consider_for_Financial_Eligibility__c = false;
        applicantsList.add(appList2[0]);
        
        Insert applicantsList;
      
    }
    
    /**
    * @description To test getWrapperData method
    **/
    @isTest
    static void testGetWrapperData() {
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity LIMIT 1];
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            
            // Instantiate the controller
            LoanAgreementController controller = new LoanAgreementController();
            
            // Call the method to be tested
            Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
            
            // Verify the results
            LoanAgreementController.LoanAgreementWrapper wrapper = controller.loanAgreementDetails;
            Assert.isTrue(wrapper.loanApplication.Application_Id__c!=null ,'Application Id should not be null');
        }       
    } 
    
}