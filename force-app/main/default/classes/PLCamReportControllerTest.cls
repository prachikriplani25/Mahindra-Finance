/**========================================================================================
* @author : PLCamReportControllerTest
* @description Test Class for PLCamReportController
* Created Date: [22/05/2026]
* Created By: Mukund 
* 
* Date Modified                Modified By                  Description of the update
*  08/06/2023                  Mukund                       Created Test Class
===========================================================================================*/
@isTest
public class PLCamReportControllerTest {

    @testSetup
    static void setupTestData() {
        List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
        
        List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE ID =:UserInfo.getUserId()];
        
        List<PermissionSet> permissionSets = [Select Id from PermissionSet where Name in ('All_Objects_Fields_Write_Access','All_Objects_Fields_Read_Access',
                                                                                          'Master_Data_Write_Permission','Admin_Permissions',
                                                                                          'Apex_Metadata_Permission_Set','FCU_OneApp_Permission')];
        
        
        
        for (User user : usersWithoutPermissionSets) {
            for(PermissionSet pSet: permissionSets){
                PermissionSetAssignment assignment = new PermissionSetAssignment();
                assignment.AssigneeId = user.Id;
                assignment.PermissionSetId = pSet.Id;
                permAssignList.add(assignment);
            }
        }
        Database.SaveResult[] srList = Database.insert(permAssignList, false);
        
        System.runAs(usersWithoutPermissionSets[0]) {
            // Create Branch
            Branch__c testBranch = new Branch__c(
                Name = 'Test Branch',
                Branch_Code__c = 'TB001',
                Branch_Flat__c = '101',
                Branch_Address_Line_2__c = 'Line 2',
                Branch_Address_Line_3__c = 'Line 3',
                Branch_City__c = 'Test City',
                Branch_Pincode__c = '123456'
            );
            insert testBranch;
            
            // Create Opportunity
            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
            Opportunity testOpp= loanApplication[0];
            testOpp.Application_Number__c ='FINAPP0001';
            testOpp.ABM_Code__c = 'abmID10';
            testOpp.StageName = 'Sanction';
            testOpp.Sub_Stage__c = 'Deviation';
            testOpp.Contract_Type__c = 'Sale_Purchase';
            testOpp.Sanctioned_Loan_Amount__c = 100000;
            testOpp.Assets_to_be_Disbursed__c = 2;
            testOpp.Branch__c=testBranch.Id;
            insert testOpp;
            
            User_Branch_Mapping__c sobj = new User_Branch_Mapping__c();
            sobj.Role__c = 'C1';
            sobj.Branch__c = loanApplication[0].Branch__c;
            sobj.User__c = UserInfo.getUserId();
            sobj.Approval_Assigned_On__c = system.now();
            sobj.Type__c = 'Credit Manager';
            insert sobj;
            
            // Create Division
            Division__c division = TestDataFactory.createDivision(testOpp.Branch__c,testOpp.Sector__c);
            division.External_Id__c ='DIV0001';
            insert division;
            
            
            // Create Applicant
            List<Applicant__c> applicantsList = new List<Applicant__c>();
            List<Applicant__c> appList1 =  TestDataFactory.createLoanApplicant(1, testOpp.Id);
            appList1[0].Applicant_Type__c = 'Applicant';
            appList1[0].Father_Name__c = null;
            appList1[0].Spouse_Name__c = 'Mrs. Ramya';
            appList1[0].Party_Relationship__c = 'Self';
            appList1[0].Posidex_Output__c = 'Probable Match';
            applicantsList.add(appList1[0]);
            
            List<Applicant__c> appList2 =  TestDataFactory.createLoanApplicant(1, testOpp.Id);
            appList2[0].Applicant_Type__c = 'Co-Applicant';
            appList2[0].Father_Name__c = 'Mr. Ramesh Kumar';
            appList2[0].Spouse_Name__c = 'Mrs. Ramya';
            appList2[0].Middle_Name__c = null;
            appList2[0].Party_Relationship__c = 'Self';
            appList2[0].Consider_for_Financial_Eligibility__c = false;
            applicantsList.add(appList2[0]);
            
            insert applicantsList;
            
            testOpp.Primary_Applicant__c = applicantsList[0].Id;
            update testOpp;
            
            // Create Personal Discussion
            Personal_Discussion__c pd = new Personal_Discussion__c(
                Loan_Application__c = testOpp.Id,
                Applicant__c = applicantsList[0].Id,
                End_Use_of_Loan__c = 'Personal'
            );
            insert pd;
            
                  // Create Approval for Sanction
            Approval__c sanctionApproval = new Approval__c(
                Loan__c = testOpp.Id,
                Stage__c = 'Sanction',
                Sub_Stage__c = 'Deviation',
                Requested_Tenure__c = 12,
                Type__c = 'Sanction', // GlobalConstants.SANCTION
                Approver__c = UserInfo.getUserId(),
                Approval_Status__c = 'Submitted',
                Credit_Approving_Authority_Level__c = 'C1'
            );
            insert sanctionApproval;
            
            
            // Applicant Financials
            Applicant_Financials__c fin = new Applicant_Financials__c(
                Applicant__c = applicantsList[0].Id,
                Is_Active__c = true,
                Bank_Name__c = 'Test Bank',
                Applicant_Account_Holder_Name__c = 'John Doe',
                Account_Number__c = '1234567890',
                Account_Type__c = 'Savings',
                Average_Salary__c = 40000,
                Latest_Month_salary__c = 40000,
                Salary_2nd_month__c = 40000,
                Salary_3rd_month__c = 40000,
                Salary_4th_month__c = 40000,
                Salary_5th_month__c = 40000,
                Salary_6th_month__c = 40000,
                Annual_Income__c = 480000,
                Avg_Bank_Balance__c = 10000,
                Net_Monthly_Salary__c = 38000
            );
            insert fin;
            
            // Periodic Banking Summary
            Periodic_Banking_Summary__c pbs = new Periodic_Banking_Summary__c(
                Applicant_Financials__c = fin.Id,
                Month__c = 5,
                Year__c = '2026'
            );
            insert pbs;
            
            // Bureau Response
            Bureau_Response__c bureau = new Bureau_Response__c(
                Applicant__c = applicantsList[0].Id,
                Total_current_balance__c=123,
                Credit_Score__c = 750
            );
            insert bureau;
            
            // Address (Current)
            List<Address__c> currentAddress =  TestDataFactory.createLoanApplicantAdd(1,applicantsList[0].Id);
            currentAddress[0].Address_Type__c ='Current';
            currentAddress[0].recordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
            insert currentAddress;
            
            // Address (Permanent)
            List<Address__c> permAddress =  TestDataFactory.createLoanApplicantAdd(1,applicantsList[0].Id);
            permAddress[0].Address_Type__c ='Permanent';
            permAddress[0].recordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
            insert permAddress;
            
            // Query Verification
            Query_Verification__c qv = new Query_Verification__c(
                Applicant__c = applicantsList[0].Id,
                Address__c = currentAddress[0].Id,
                FI_Outcome__c = 'Positive',
                FI_Remarks__c = 'All good'
            );
            insert qv;
            
            // BRE Output
            List<BRE_Output__c> breOutputList = TestDataFactory.createBREOutputRecords(1,testOpp.Id);
            breOutputList[0].Final_BRE_Output__c = true;
            Insert breOutputList;
            
            // Loan Charge
            Loan_Charge__c lc = new Loan_Charge__c(
                Loan__c = testOpp.Id,
                Name = 'Cash Handling Charge', // GlobalConstants.CASH_HANDLING
                Is_Active__c = true,
                Charge_Amount__c = 100
            );
            insert lc;
            
            // Repayment Detail
            List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, testOpp.Id);
            insert repaymentDetails;
            
            // Repayment Schedule
            Repayment_Schedule__c repaymentSchedule = TestDataFactory.createRepaymentScheduleRecords(1, repaymentDetails[0].Id)[0];
            repaymentSchedule.Repayment_Detail__c = repaymentDetails[0].Id;
            insert repaymentSchedule;
            
            // Deviation Condition (Applicant)
            Deviations_Conditions__c dc1 = new Deviations_Conditions__c(
                Loan__c = testOpp.Id,
                Applicant__c = applicantsList[0].Id,
                Approval__c = sanctionApproval.Id,
                Type_of_Deviation__c = 'BRE Deviation',
                Type__c = 'Deviation',
                Is_Active__c = true,
                Credit_Approving_Authority_Level__c = 'C1',
                Approving_Authority_Level__c = 'L1'
            );
            
            // Deviation Condition (Non-Applicant)
            Deviations_Conditions__c dc2 = new Deviations_Conditions__c(
                Loan__c = testOpp.Id,
                Approval__c = sanctionApproval.Id,
                Type_of_Deviation__c = 'BRE Deviation',
                Type__c = 'Deviation',
                Is_Active__c = true,
                Credit_Approving_Authority_Level__c = 'C2',
                Approving_Authority_Level__c = 'L1'
            );
            insert new List<Deviations_Conditions__c>{dc1, dc2};
                
                // Document Checklist (Deferred)
                Document_Master__c objDocMaster = new Document_Master__c();
            objDocMaster.Document_Name__c = 'Loan Agreement';
            objDocMaster.Document_Id__c = 'DM-00000052';
            objDocMaster.VF_PageName__c='TestDoc';
            Insert objDocMaster;
            List<Document_Checklist__c> docChecklistrecords = new List<Document_Checklist__c>();
            Document_Checklist__c objDocChecklist = new Document_Checklist__c();
            objDocChecklist.Document_Name__c = 'Aadhar Card';
            objDocChecklist.Remarks__c = 'DMS';
            objDocChecklist.Document_Master__c = objDocMaster.Id;
            objDocChecklist.Loan__c = testOpp.Id;
            objDocChecklist.Applicant__c = applicantsList[0].Id;
            objDocChecklist.Document_Generation_Status__c = 'Initiated';
            objDocChecklist.Content_Type__c = 'application/pdf';
            docChecklistrecords.add(objDocChecklist);
            
            Document_Checklist__c objDocChecklist2 = new Document_Checklist__c();
            objDocChecklist2.Document_Name__c = 'Pan Card';
            objDocChecklist2.Remarks__c = 'DMS';
            objDocChecklist2.Document_Master__c = objDocMaster.Id;
            objDocChecklist2.Loan__c = testOpp.Id;
            objDocChecklist.Applicant__c = applicantsList[0].Id;
            objDocChecklist2.Document_Generation_Status__c = 'Initiated';
            objDocChecklist2.Content_Type__c = 'application/pdf';
            docChecklistrecords.add(objDocChecklist2);
            
            Insert docChecklistrecords;
            
            
            // Dedupe Contract Detail
            Dedupe_Contract_Detail__c dedupe = new Dedupe_Contract_Detail__c(
                Applicant__c = applicantsList[0].Id,
                Vertical__c = 'PL',
                Contract_Status__c = 'L',
                Finance_Amount__c = 50000,
                POS_Principle_o_s__c = 40000,
                Total_Receivable__c = 10000,
                Outstanding_Amount__c = 30000
            );
            insert dedupe;
        }
    }

    @isTest
    static void testGetWrapperData() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
       
        PageReference pageRef = Page.PLCamReport;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', opp.Id);
        PLCamReportController controller = new PLCamReportController();
        System.runAs(new User(Id = Userinfo.getUserid())){
            Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
        }
        System.assertNotEquals(null, controller.camReportDetails, 'camReportDetails should be populated');
        System.assertEquals('Yes', controller.camReportDetails.dedupe, 'Dedupe should be Yes based on Posidex Output');
        System.assertNotEquals(null, controller.camReportDetails.numberOfEMI, 'Number of EMI should be populated');
        
        // Coverage for DeviationWrapper compareTo logic
        PLCamReportController.DeviationWrapper dw1 = new PLCamReportController.DeviationWrapper('1', 'Sanction', 'Type', 'L2', 'L1');
        PLCamReportController.DeviationWrapper dw2 = new PLCamReportController.DeviationWrapper('2', 'Sanction', 'Type', 'L1', 'L2');
        dw1.compareTo(dw2);
        dw2.compareTo(dw1);
        
        PLCamReportController.DeviationWrapper dw3 = new PLCamReportController.DeviationWrapper('3', 'Sanction', 'Type', '', 'L1');
        PLCamReportController.DeviationWrapper dw4 = new PLCamReportController.DeviationWrapper('4', 'Sanction', 'Type', 'L1', '');
        dw3.compareTo(dw4);
        dw4.compareTo(dw3);
        
        PLCamReportController.DeviationWrapper dw5 = new PLCamReportController.DeviationWrapper('5', 'Sanction', 'Type', '', '');
        PLCamReportController.DeviationWrapper dw6 = new PLCamReportController.DeviationWrapper('6', 'Sanction', 'Type', '', '');
        dw5.compareTo(dw6);

        PLCamReportController.DeviationWrapper dw7 = new PLCamReportController.DeviationWrapper('7', 'Sanction', 'Type', '', 'L2');
        dw5.compareTo(dw7);
        dw7.compareTo(dw5);
        
        dw3.compareTo(dw7);
        dw7.compareTo(dw3);

        PLCamReportController.DeviationWrapper dw8 = new PLCamReportController.DeviationWrapper('8', 'Other', 'Type', 'L1', 'L1');
        dw1.compareTo(dw8);
    }
    
    @isTest
    static void testGetWrapperData_AlternatePaths() {
        // Testing some alternate paths like Installment_Mode != Advance, Dedupe='No', etc.
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        // Modify Repayment Detail
        Repayment_Detail__c rd = [SELECT Id FROM Repayment_Detail__c LIMIT 1];
        rd.Installment_Mode__c = 'Arrear';
        update rd;
        

        PageReference pageRef = Page.PLCamReport;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', opp.Id);
        PLCamReportController controller = new PLCamReportController();
        System.runAs(new User(Id = Userinfo.getUserid())){
                    // Modify Applicant to hit dedupe='No' and psl='No'
                Applicant__c app = [SELECT Id FROM Applicant__c LIMIT 1];
                app.Posidex_Output__c = 'No Match';
                app.PSL_Category__c = 'Non PSL';
                update app;
        	Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
        }
        System.assertEquals('No', controller.camReportDetails.dedupe, 'Dedupe should be No');
        System.assertEquals('No', controller.camReportDetails.psl, 'PSL should be No');
    }

    /**
    * @description Covers the PSL "Yes" branch, which testSetup's default data never exercises.
    * Only updates a field on the Applicant__c record testSetup already created - no new records
    * are inserted, matching the pattern of testGetWrapperData_AlternatePaths.
    */
    @isTest
    static void testGetWrapperData_PSLYesBranch() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        Applicant__c primaryApplicant = [SELECT Id FROM Applicant__c WHERE Applicant_Type__c = 'Applicant' LIMIT 1];

        // PSL "Yes" branch. Note: 'Agriculture - With Land Holding' triggers extra validation
        // rules requiring Agriculture_Category__c and Landholding__c to be populated, so
        // 'Agriculture - With No Land Holding' is used instead to avoid that dependency chain.
        primaryApplicant.PSL_Category__c = GlobalConstants.PSL_CATEGORY_AGRICULTURE_WITHOUT_LANDHOLDING;
        update primaryApplicant;

        PageReference pageRef = Page.PLCamReport;
        Test.setCurrentPage(pageRef);
        ApexPages.currentPage().getParameters().put('id', opp.Id);
        PLCamReportController controller = new PLCamReportController();
        System.runAs(new User(Id = Userinfo.getUserId())){
            Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
        }

        System.assertEquals('Yes', controller.camReportDetails.psl, 'PSL should be Yes for a valid PSL category');
        System.assertEquals(GlobalConstants.PSL_CATEGORY_AGRICULTURE_WITHOUT_LANDHOLDING, controller.camReportDetails.pslCategory, 'PSL category should be populated');
    }

    /**
    * @description Directly exercises calculateNoOfEmiPaid, a pure static helper (no SOQL/DML) that
    * is otherwise only reachable via the CIBIL Bureau_URL__c callout path, which testSetup does not
    * populate. Covers the blank-date short circuit, the future-date short circuit, the unparseable
    * date catch block, and every payment-frequency switch branch.
    */
    @isTest
    static void testCalculateNoOfEmiPaid() {
        System.assertEquals(0, PLCamReportController.calculateNoOfEmiPaid(null, '03'), 'Blank date should return 0');
        System.assertEquals(0, PLCamReportController.calculateNoOfEmiPaid('notadate', '03'), 'Unparseable date should return 0 via the catch block');

        String futureDate = formatDdMmYyyy(Date.today().addYears(1));
        System.assertEquals(0, PLCamReportController.calculateNoOfEmiPaid(futureDate, '03'), 'A future date should return 0');

        String sixMonthsAgo = formatDdMmYyyy(Date.today().addMonths(-6));
        System.assertEquals(6, PLCamReportController.calculateNoOfEmiPaid(sixMonthsAgo, '03'), 'Monthly frequency should return elapsed months');

        String eightWeeksAgo = formatDdMmYyyy(Date.today().addDays(-56));
        System.assertEquals(8, PLCamReportController.calculateNoOfEmiPaid(eightWeeksAgo, '01'), 'Weekly frequency should return elapsed days / 7');
        System.assertEquals(4, PLCamReportController.calculateNoOfEmiPaid(eightWeeksAgo, '02'), 'Fortnightly frequency should return elapsed days / 14');
        System.assertEquals(56, PLCamReportController.calculateNoOfEmiPaid(eightWeeksAgo, '06'), 'Daily frequency should return elapsed days');

        String oneYearAgo = formatDdMmYyyy(Date.today().addMonths(-12));
        System.assertEquals(4, PLCamReportController.calculateNoOfEmiPaid(oneYearAgo, '04'), 'Quarterly frequency should return elapsed months / 3');
        System.assertEquals(2, PLCamReportController.calculateNoOfEmiPaid(oneYearAgo, '07'), 'Half yearly frequency should return elapsed months / 6');
        System.assertEquals(1, PLCamReportController.calculateNoOfEmiPaid(oneYearAgo, '08'), 'Yearly frequency should return elapsed months / 12');

        System.assertEquals(0, PLCamReportController.calculateNoOfEmiPaid(sixMonthsAgo, '05'), 'Frequency code 05 should return 0');
        System.assertEquals(0, PLCamReportController.calculateNoOfEmiPaid(sixMonthsAgo, '09'), 'Frequency code 09 should return 0');
        System.assertEquals(0, PLCamReportController.calculateNoOfEmiPaid(sixMonthsAgo, null), 'A blank frequency should fall back to code 00 and return 0');
        System.assertEquals(0, PLCamReportController.calculateNoOfEmiPaid(sixMonthsAgo, '99'), 'An unrecognised frequency should return 0');
    }

    private static String formatDdMmYyyy(Date d) {
        String day = String.valueOf(d.day()).leftPad(2, '0');
        String month = String.valueOf(d.month()).leftPad(2, '0');
        return day + month + String.valueOf(d.year());
    }
}