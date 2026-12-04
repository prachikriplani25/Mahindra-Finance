/**========================================================================================
* @author : CamReportControllerTest
* @description Test Class for CamReportController
* Created Date: [15/09/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  08/06/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
@IsTest
public class CamReportControllerTest {
    /**
* @description Test setup for test methods
**/
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        
        Insert testUser;
        System.runAs(testUser){
            Test.startTest();
            Id addressRecordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
            List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            lstAddress[0].Address_Type__c ='Current';
            lstAddress[0].RecordTypeId =addressRecordTypeId;
            insert lstAddress;
            
            list<User> userList = [SELECT Id, Username FROM User limit 10];
            List<User_Branch__c> userBranchManagerList = new List<User_Branch__c>();
            for (Integer i = 0; i < 3; i++) {
                User_Branch__c testUserBranch = new User_Branch__c(
                    Name = 'TestUserBranch_' + i,  // Provide a unique Name value
                    SAP_ID__c = 'abmID1'+i,
                    Work_Contract__c = 'ELMV'
                );
                userBranchManagerList.add(testUserBranch);
            }
            insert userBranchManagerList;
            userBranchManagerList[0].Manager__c = userBranchManagerList[2].id ;
            userBranchManagerList[1].Manager__c = userBranchManagerList[0].id ;
            userBranchManagerList[2].Manager__c = userBranchManagerList[1].id ;
            userBranchManagerList[0].User__c = userList[0].id ;
            userBranchManagerList[1].User__c = userList[1].id ;
            userBranchManagerList[2].User__c = userList[2].id ;
            update userBranchManagerList;
            
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c, Branch__c, Sector__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%']; 
            objOpportunity.Application_Number__c ='FINAPP0001';
            objOpportunity.ABM_Code__c = 'abmID10';
            objOpportunity.StageName = 'Sanction';
            objOpportunity.Sub_Stage__c = 'Deviation';
            objOpportunity.Contract_Type__c = 'Sale_Purchase';
            objOpportunity.Sanctioned_Loan_Amount__c = 100000;
            objOpportunity.Assets_to_be_Disbursed__c = 2;
            update objOpportunity;
            Test.stopTest();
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
            appList1[0].Party_Relationship__c = 'Brother';
            applicantsList.add(appList1[0]);
            
            List<Applicant__c> appList2 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
            appList2[0].Applicant_Type__c = 'Guarantor';
            appList2[0].Father_Name__c = 'Mr. Ramesh Kumar';
            appList2[0].Spouse_Name__c = 'Mrs. Ramya';
            appList2[0].Middle_Name__c = null;
            appList2[0].Party_Relationship__c = 'Employee';
            appList2[0].Consider_for_Financial_Eligibility__c = false;
            applicantsList.add(appList2[0]);
            
            List<Applicant__c> appList3 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
            appList3[0].Applicant_Type__c = 'Reference';
            appList3[0].Middle_Name__c = null;
            appList3[0].Party_Relationship__c = '';
            appList3[0].Consider_for_Financial_Eligibility__c = false;
            applicantsList.add(appList3[0]);
            
            List<Applicant__c> appList4 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
            appList4[0].Applicant_Type__c = 'Reference';
            appList4[0].Middle_Name__c = null;
            appList4[0].Party_Relationship__c = '';
            appList4[0].Consider_for_Financial_Eligibility__c = false;
            applicantsList.add(appList4[0]);
            Insert applicantsList;
            
            lstAddress[0].FI_Waiver__c = true;
            update lstAddress;

            Query_Verification__c  queryVerificationRec = new Query_Verification__c();
            queryVerificationRec.FI_Outcome__c ='Positive';
            queryVerificationRec.Applicant__c =appList1[0].Id;
            queryVerificationRec.Address__c =lstAddress[0].Id;
            queryVerificationRec.FI_Remarks__c ='TestRemark';
            Insert queryVerificationRec;
            
            Bureau_Response__c bureauResponse = TestDataFactory.createBureauResponse(applicantsList[0].Id);
            insert bureauResponse;
            
            Payout__c payout = TestDataFactory.createPayout(objOpportunity.Id);
            insert payout;
            
            List<Applicant_Financials__c> applicantFinancials = TestDataFactory.createApplicantFinancials(1,appList[0].Id);
            applicantFinancials[0].Average_Salary__c = 60000;
            applicantFinancials[0].Annual_Income__c = 2500000;
            applicantFinancials[0].Avg_Bank_Balance__c = 450000;
            applicantFinancials.addAll(TestDataFactory.createApplicantFinancials(1,appList1[0].Id));
            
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
            insuranceProducts[0].Name = GlobalConstants.MAHINDRA_AROGYA_SURAKSHA;
            insuranceProducts[0].Premium__c = 100;
            insuranceProducts[1].Name = GlobalConstants.MAHINDRA_LOAN_SURAKSHA;
            insuranceProducts[1].Premium__c = 100;
           
            Insert insuranceProducts;
            
            List<Add_On_Product__c> addonProducts = TestDataFactory.createAddOnRecords(1,objOpportunity.Id,primaryApplicant.Id);
            addonProducts[0].Add_On_Product_Type__c = 'Other';
            addonProducts[0].Loan_Asset__c  = loanAsstList[0].Id;
            addonProducts[0].Add_On_Asset_Cost__c = 1000;
            addonProducts[0].Is_Active__c =true; 
            addonProducts[0].Add_to_Loan__c ='Yes';
            addonProducts[0].Premium__c = 100;
            addonProducts[0].Name =GlobalConstants.MAHINDRA_LOAN_SURAKSHA;
            Insert addonProducts;

            Division__c division = TestDataFactory.createDivision(objOpportunity.Branch__c,objOpportunity.Sector__c);
            division.External_Id__c='DIV001CAM';
            insert division;
            
            List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, objOpportunity.Id);
            repaymentDetails[0].Installment_Mode__c = 'Advance';
            insert repaymentDetails;
            
            List<Repayment_Schedule__c> repaymentSchedules = TestDataFactory.createRepaymentScheduleRecords(4,repaymentDetails[0].Id);
            Insert repaymentSchedules;
            
           
            List<Approval__c> approvalsRecord = TestDataFactory.createApprovals(1,appList[0].Id,objOpportunity.Id);
            approvalsRecord[0].Type__c = GlobalConstants.SANCTION;
            approvalsRecord[0].Credit_Underwriting__c = false;
            insert approvalsRecord;
            
            
            Loan_Approval_Comments__c approvalCommentRecord = TestDataFactory.createLoanApprovalComments(approvalsRecord[0].Loan__c);
            approvalCommentRecord.Approval__c = approvalsRecord[0].Id;
            Insert approvalCommentRecord;
            
            List<Deviations_Conditions__c> listOfDeviatinCondtions = TestDataFactory.createDeviationConditions(6,objOpportunity.Id);
            listOfDeviatinCondtions[0].Applicant__c = appList[0].Id;
            listOfDeviatinCondtions[0].Approval__c = approvalsRecord[0].Id;
            listOfDeviatinCondtions[0].Type__c = 'Deviation';
            listOfDeviatinCondtions[0].Type_of_Deviation__c = 'BRE_DEVIATION';
            listOfDeviatinCondtions[0].Credit_Approving_Authority_Level__c = 'C1';
            listOfDeviatinCondtions[0].Approving_Authority_Level__c = 'L1';
            
            listOfDeviatinCondtions[1].Applicant__c = appList[0].Id;
            listOfDeviatinCondtions[1].Approval__c = approvalsRecord[0].Id;
            listOfDeviatinCondtions[1].Type__c = 'Deviation';
            listOfDeviatinCondtions[1].Type_of_Deviation__c = 'BRE_DEVIATION';
            listOfDeviatinCondtions[1].Credit_Approving_Authority_Level__c = '';
            listOfDeviatinCondtions[1].Approving_Authority_Level__c = 'L2';
            
            listOfDeviatinCondtions[2].Approval__c = approvalsRecord[0].Id;
            listOfDeviatinCondtions[2].Type__c = 'Deviation';
            listOfDeviatinCondtions[2].Type_of_Deviation__c = 'BRE_DEVIATION';
            listOfDeviatinCondtions[2].Credit_Approving_Authority_Level__c = 'C2';
            listOfDeviatinCondtions[2].Approving_Authority_Level__c = '';
            
            listOfDeviatinCondtions[3].Approval__c = approvalsRecord[0].Id;
            listOfDeviatinCondtions[3].Type__c = 'Deviation';
            listOfDeviatinCondtions[3].Type_of_Deviation__c = 'BRE_DEVIATION';
            listOfDeviatinCondtions[3].Credit_Approving_Authority_Level__c = '';
            listOfDeviatinCondtions[3].Approving_Authority_Level__c = '';

            listOfDeviatinCondtions[4].Approval__c = approvalsRecord[0].Id;
            listOfDeviatinCondtions[4].Type__c = 'Deviation';
            listOfDeviatinCondtions[4].Type_of_Deviation__c = 'BRE_DEVIATION';
            listOfDeviatinCondtions[4].Credit_Approving_Authority_Level__c = 'C2';
            listOfDeviatinCondtions[4].Approving_Authority_Level__c = 'L2';

            listOfDeviatinCondtions[5].Approval__c = approvalsRecord[0].Id;
            listOfDeviatinCondtions[5].Type__c = 'Deviation';
            listOfDeviatinCondtions[5].Type_of_Deviation__c = 'BRE_DEVIATION';
            listOfDeviatinCondtions[5].Credit_Approving_Authority_Level__c = 'C1';
            listOfDeviatinCondtions[5].Approving_Authority_Level__c = 'L2';

            Insert listOfDeviatinCondtions;
            
            List<Valuation_Insurance__c> lstInsuranceValuations = TestDataFactory.createInsuranceValuations(2,loanAsstList[0].Id);
            lstInsuranceValuations[0].Insuarance_Available__c = 'Yes';
            //lstInsuranceValuations[0].Policy_Expiring_Renewal_Option__c = 'Policy with MIBL Insurance';
            lstInsuranceValuations[0].Insurance_declared_value__c = 100000;
            insert lstInsuranceValuations;
            
            List<Document_Master__c> documentMasters= TestDataFactory.createDocumentMasters(1);
            Insert documentMasters;
            
            List<Document_Checklist__c> documentChecklist = TestDataFactory.createDocumentChecklist(3,appList4[0].Id,documentMasters[0].Id);
            documentChecklist[0].Deferred__c  = true;
            documentChecklist[0].Loan__c = objOpportunity.Id;
            documentChecklist[0].Applicant__c = null;
            documentChecklist[1].Deferred__c  = true;
            documentChecklist[1].Loan__c = objOpportunity.Id;
            documentChecklist[2].Deferred__c  = true;
            documentChecklist[2].Loan__c = objOpportunity.Id;
            Insert documentChecklist;

            List<Parent_Child_Contract_Detail__c> parentChildDetails = new List<Parent_Child_Contract_Detail__c>();
            parentChildDetails.add(new Parent_Child_Contract_Detail__c(
                Loan_Application__c = objOpportunity.Id,
                Is_Child__c = false,
                Vertical__c = objOpportunity.Sector__c,
                //Contract_Status__c = 'Active',
                Sanctioned_Loan_Amount__c = 100000,
                Loan_Tenure__c = 12,
                Frequency__c = 'M',
                No_of_Pending_Installments__c = 6,
                EMI__c = 1000,
                SOH_Paid__c = 5000,
                Customer_Segmentation__c = 'A',
                Closure_Last_Repayment_Date__c = Date.today(),
                Customer_AIR__c = 10
            ));
            parentChildDetails.add(new Parent_Child_Contract_Detail__c(
                Loan_Application__c = objOpportunity.Id,
                Is_Child__c = true,
                Sanctioned_Loan_Amount__c = 50000,
                //Contract_Status__c = 'Active',
                SOH_Paid__c = 2000,
                EMI__c = 500
            ));
            insert parentChildDetails;

            List<Dedupe_Contract_Detail__c> dedupeList = new List<Dedupe_Contract_Detail__c>();
            dedupeList.add(new Dedupe_Contract_Detail__c(
                Applicant__c = appList[0].Id,
                Vertical__c = objOpportunity.Sector__c,
                Contract_Status__c = 'L',
                Finance_Amount__c = 10000,
                POS_Principle_o_s__c = 5000,
                Total_Receivable__c = 1000,
                Outstanding_Amount__c = 2000
            ));
            insert dedupeList;
        }
    }
    
    /**
* @description Test setup for test methods
**/
    @isTest
    static void testGetWrapperData() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c,BRE_Trigger__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
            objOpportunity.BRE_Trigger__c = GlobalConstants.BRE_3;
            
            List<Applicant__c> appList = [SELECT Id,Loan__c FROM Applicant__c WHERE Applicant_Type__c = 'Co-Applicant' and Loan__c =: objOpportunity.Id];
            
            objOpportunity.Primary_Applicant__c = appList[0].Id;
            update objOpportunity;
                
            List<Approval__c> approvalsRecord = TestDataFactory.createApprovals(1,null,objOpportunity.Id);
            approvalsRecord[0].Type__c = GlobalConstants.SANCTION;
            approvalsRecord[0].Credit_Underwriting__c = true;
            insert approvalsRecord;
            
            Loan_Approval_Comments__c loanComments = TestDataFactory.createLoanApprovalComments(objOpportunity.Id);
            loanComments.Approval__c =approvalsRecord[0].Id;
            insert loanComments;
            
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            
            // Instantiate the controller
            CamReportController controller = new CamReportController();
            
            // Call the method to be tested
            Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
            
            // Verify the results
            CamReportController.CamReportWrapper wrapper = controller.camReportDetails;
            System.assert(wrapper.loanApplication.Application_Number__c != null ,'Application Number should not be null');
        }       
    } 
    /**
* @description To Test GetWrapperData methods
**/
    @isTest
    static void testGetWrapperData2() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c,BRE_Trigger__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
            
            List<Applicant__c> appList = [SELECT Id FROM Applicant__c WHERE Applicant_Type__c = 'Applicant' and Loan__c =: objOpportunity.Id];
            
            objOpportunity.BRE_Trigger__c = GlobalConstants.BRE_2;
            objOpportunity.Primary_Applicant__c = appList[0].Id;
            objOpportunity.Lead_Date__c = system.today();
            objOpportunity.Sector__c = 'BLM';
            update objOpportunity;
            
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            ApexPages.currentPage().getParameters().put('approvalFlow','Sales');
            
            // Instantiate the controller
            CamReportController controller = new CamReportController();
            
            // Call the method to be tested
            Test.startTest();
            controller.getWrapperData();
            Double offsetNumber = controller.offset;
            Test.stopTest();
            
            // Verify the results
            CamReportController.CamReportWrapper wrapper = controller.camReportDetails;
            System.assert(wrapper.loanApplication.Application_Number__c != null ,'Application Number should not be null');
            System.assert(offsetNumber != null ,'offset should not be null');

        }       
    } 
}