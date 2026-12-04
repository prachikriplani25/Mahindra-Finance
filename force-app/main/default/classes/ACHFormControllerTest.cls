/**========================================================================================
* @author : ACHFormControllerTest
* @description Test Class for ACHFormController
* Created Date: [27/10/2023]
* Created By: Yogesh 
===========================================================================================*/
@IsTest
public class ACHFormControllerTest {
    private static final String TEST_APP_ID = 'ACH-FORM-TEST-001';
    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        // Create test data
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        lstAddress[0].Address_Type__c ='Current';
        // lstAddress[0].Landmark__c = 'Near Hospital';  RG 1107 US1799 Commented as field removed
        insert lstAddress;
       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c, Branch__c, Sector__c FROM Opportunity 
                                        WHERE Application_Id__c like: TEST_APP_ID_LIKE
                                        LIMIT 1]; 
        objOpportunity.Application_Number__c ='FINAPP0001';
        objOpportunity.EMI_Start_Date__c = System.Today();
        update objOpportunity;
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
        
        List<Banking_Detail__c> bankDetailList = TestDataFactory.createBankingDetail(1,appList[0].Id);
        bankDetailList[0].Mandate_Status__c = 'Success';
        insert bankDetailList;
       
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
        
        Bureau_Response__c bureauResponse = TestDataFactory.createBureauResponse(applicantsList[0].Id);
        insert bureauResponse;
        
        Payout__c payout = TestDataFactory.createPayout(objOpportunity.Id);
        insert payout;
        
        List<Applicant_Financials__c> applicantFinancials = TestDataFactory.createApplicantFinancials(1,appList4[0].Id);
        applicantFinancials.addAll(TestDataFactory.createApplicantFinancials(1,appList3[0].Id));
        
        Insert applicantFinancials;
        
        List<Viability_Template__c> viabilityTempList = TestDataFactory.createAgrViabilityTemplate(1,primaryApplicant.Id);
        Insert viabilityTempList;
        
        List<Loan_Asset__c> loanAsstList =  TestDataFactory.createloanAssetRecords(1);
        loanAsstList[0].Loan__c = objOpportunity.Id;
        insert loanAsstList;
        List<BRE_Output__c> breOutputList = TestDataFactory.createBREOutputRecords(1,objOpportunity.Id);
        breOutputList[0].Final_BRE_Output__c = true;
        Insert breOutputList;
       
        List<Add_On_Product__c> insuranceProducts = TestDataFactory.createAddOnRecords(2,objOpportunity.Id,primaryApplicant.Id);
        insuranceProducts[0].Name = 'MLS';
        Insert insuranceProducts;
        
        List<Add_On_Product__c> addonProducts = TestDataFactory.createAddOnRecords(1,objOpportunity.Id,primaryApplicant.Id);
        addonProducts[0].Add_On_Product_Type__c = 'Other';
        addonProducts[0].Loan_Asset__c  = loanAsstList[0].Id;
        addonProducts[0].Add_On_Asset_Cost__c = 1000;
        Insert addonProducts;

        List<Approval__c> approvals = TestDataFactory.createApprovals(1,objOpportunity.Id,objOpportunity.Id);
        
        Loan_Approval_Comments__c loanComments = TestDataFactory.createLoanApprovalComments(objOpportunity.Id,approvals[0].Id);
        loanComments.Approval__c = approvals[0].Id;
        //insert loanComments;
        
        Division__c division = TestDataFactory.createDivision(objOpportunity.Branch__c,objOpportunity.Sector__c);
        division.External_Id__c ='DIV0001';
        insert division;
        
        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, objOpportunity.Id);
        insert repaymentDetails;
        System.debug(LoggingLevel.INFO,'repaymentDetails : ' + repaymentDetails[0].Installment_End_Date__c);
        Repayment_Schedule__c repaymentSchedule = TestDataFactory.createRepaymentScheduleRecords(1, repaymentDetails[0].Id)[0];
        repaymentSchedule.Repayment_Detail__c = repaymentDetails[0].Id;
        insert repaymentSchedule;
        

    }

	/**
    * @description Test setup for test methods
    **/
    @isTest
    static void testGetWrapperData() {
        Test.startTest();
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity 
                                          WHERE Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
            Applicant__c primaryApplicant = [Select Id From Applicant__c 
                                             Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];
            objOpportunity.Repayment_Account_From__c=primaryApplicant.Id;
            update objOpportunity;
            
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            
            // Instantiate the controller
            ACHFormController controller = new ACHFormController();
            
            // Call the method to be tested
            
            controller.getWrapperData();
            Test.stopTest();
            
            // Verify the results
            ACHFormController.ACHFormWrapper wrapper = controller.achDetails;
            System.assert(wrapper.applicationNumber != null ,'Application Number should not be null');
        }       
    }   

	/**
    * @description Test setup for test methods
    **/
    @isTest
    static void testGetWrapper() {
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
            
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            
            // Instantiate the controller
            ACHFormController controller = new ACHFormController();
            
            // Call the method to be tested
            Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
            
            // Verify the results
            ACHFormController.ACHFormWrapper wrapper = controller.achDetails;
            System.assert(wrapper.applicationNumber != null ,'Application Number should not be null');
        }       
    }    
     
}