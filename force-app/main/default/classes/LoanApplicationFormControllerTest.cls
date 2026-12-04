/**
** @author        Abdul
** @date          15/06/2023
** @description   This is a test class for LoanApplicationFormController
** Modification Log:
** Test class : LoanApplicationFormControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Abdul           	16/06/2023      Initial Version
**
*/
@isTest
private class LoanApplicationFormControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';

    /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        // Create test data
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        lstAddress[0].Address_Type__c ='Permanent';
        // lstAddress[0].Landmark__c = 'Near Hospital';  RG 1107 US1799 Commented as field removed
        insert lstAddress;
       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity 
                                        WHERE Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1]; 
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
        
        List<Applicant__c> appList3 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
        appList3[0].Applicant_Type__c = 'Reference';
        appList3[0].Middle_Name__c = null;
        //appList3[0].Party_Relationship__c = 'DIRECTOR';
        appList3[0].Consider_for_Financial_Eligibility__c = false;
        applicantsList.add(appList3[0]);
        
        List<Applicant__c> appList4 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
        appList4[0].Applicant_Type__c = 'Reference';
        appList4[0].Middle_Name__c = null;
        //appList4[0].Party_Relationship__c = 'DIRECTOR';
        appList4[0].Consider_for_Financial_Eligibility__c = false;
        applicantsList.add(appList4[0]);
        Insert applicantsList;
        
        List<Viability_Template__c> viabilityTempList = TestDataFactory.createAgrViabilityTemplate(1,primaryApplicant.Id);
        Insert viabilityTempList;
        
        List<Loan_Asset__c> loanAsstList =  TestDataFactory.createloanAssetRecords(1);
        loanAsstList[0].Loan__c = objOpportunity.Id;
        insert loanAsstList;
        List<BRE_Output__c> breOutputList = [SELECT Id, Sanctioned_Loan_Amount__c, Tenure__c, Rate__c, Processing_Fee__c, Stamp_Duty__c, Documentation_Charge__c FROM BRE_Output__c 
                                            where createddate = today];
        insert breOutputList;
        //List<Repayment_Detail__c> repaymentDetailList = [SELECT Id, Repayment_Frequency__c, Installment_Type__c FROM Repayment_Detail__c];
        List<Repayment_Detail__c> repaymentDetailList = TestDataFactory.createRepaymentDetailRecords(1, objOpportunity.Id);
        insert repaymentDetailList;
        List<Repayment_Schedule__c> repaymentScheduleList = [SELECT Id, Amount__c, Installment_Number__c  FROM Repayment_Schedule__c where createddate = today];
        insert repaymentScheduleList;
        List<Add_On_Product__c> addOnProductList = [SELECT Id, Name, Premium__c FROM Add_On_Product__c where createddate = today    ];
        insert addOnProductList;
    }
    
     @isTest
    static void testGetWrapperData() {
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity WHERE Application_Id__c like: TEST_APP_ID_LIKE  LIMIT 1];
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            
            // Instantiate the controller
            LoanApplicationFormController controller = new LoanApplicationFormController();
            
            // Call the method to be tested
            Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
            
            // Verify the results
            LoanApplicationFormController.LoanApplicationFormWrapper wrapper = controller.loanAppFormDetails;
            System.assert(wrapper.loanApplication.Application_Id__c!=null ,'Application Id should not be null');
        }       
    }  
    
    @isTest
    static void testGetWrapperDataWithNoLandHolding() {
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity WHERE Application_Id__c like: TEST_APP_ID_LIKE  LIMIT 1];
            
            Applicant__c testApplicant = [Select Id, PSL_Category__c From Applicant__c Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];
            testApplicant.PSL_Category__c = 'Agriculture - With No Land Holding';
            update testApplicant;
			System.debug(JSON.serialize([Select Id, PSL_Category__c From Applicant__c Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant']));
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            
            // Instantiate the controller
            LoanApplicationFormController controller = new LoanApplicationFormController();
            
            // Call the method to be tested
            Test.startTest();
           
            controller.getWrapperData();
            Test.stopTest();
            
            // Verify the results
            LoanApplicationFormController.LoanApplicationFormWrapper wrapper = controller.loanAppFormDetails;
            System.assert(wrapper.loanApplication.Application_Id__c!=null ,'Application Id should not be null');
        }       
    }  
    
    @isTest
    static void testGetWrapperDataWithDistressPerson() {
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity WHERE Application_Id__c like: TEST_APP_ID_LIKE  LIMIT 1];
            Applicant__c testApplicant = [Select Id From Applicant__c Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];
            testApplicant.PSL_Category__c = 'Loan for Distress person up to Rs 1 lac';
            testApplicant.Agriculture_Category__c= 'Farmer (Own Land)'; // RG : Changed as part of UDBTEY-4111
            update testApplicant;
            
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            // Call the method to be tested
            Test.startTest();
            LoanApplicationFormController controller = new LoanApplicationFormController();
            controller.getWrapperData();
            Test.stopTest();
            
            // Verify the results
            LoanApplicationFormController.LoanApplicationFormWrapper wrapper = controller.loanAppFormDetails;
            System.assert(wrapper.loanApplication.Application_Id__c!=null ,'Application Id should not be null');
        }       
    }  
}