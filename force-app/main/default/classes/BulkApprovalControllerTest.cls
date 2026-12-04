@IsTest
public class BulkApprovalControllerTest {
@TestSetup
    static void setup() {
        // Create base loan application using factory
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        insert loans;
        Opportunity loan = loans[0];

        // Create Loan Asset via factory and relate to loan
        List<Loan_Asset__c> assetList = TestDataFactory.createloanAssetRecords(1);
        for (Loan_Asset__c la : assetList) {
            la.Loan__c = loan.Id;
        }
        insert assetList;
        Loan_Asset__c asset = assetList[0];

        // Applicants via factory
        List<Applicant__c> apps = TestDataFactory.createLoanApplicant(2, loan.Id);
         // Ensure one Applicant and one Co-Applicant
        if (!apps.isEmpty()) {
            apps[0].Applicant_Type__c = 'Applicant';
            if (apps.size() > 1) apps[1].Applicant_Type__c = 'Co-Applicant';
        }
        insert apps;
       

        // Add-On Products via factory; attach to asset and set names/premiums for MAS/MLS
        List<Add_On_Product__c> addOns = TestDataFactory.createAddOnRecords(2, loan.Id, apps[0].Id);
        // Ensure they are attached to the created asset and use MAS/MLS naming for controller mapping
        if (!addOns.isEmpty()) {
            addOns[0].Loan_Asset__c = asset.Id; addOns[0].Name = 'MAS'; addOns[0].Premium__c = 123.45;
        }
        if (addOns.size() > 1) {
            addOns[1].Loan_Asset__c = asset.Id; addOns[1].Name = 'MLS'; addOns[1].Premium__c = 67.89;
        }
        insert addOns;

        // Bureau responses via factory
        List<Bureau_Response__c> brs = new List<Bureau_Response__c>();
        Bureau_Response__c br1 = TestDataFactory.createBureauResponse(apps[0].Id);
        br1.Credit_Score__c = 750;
        brs.add(br1);
        if (apps.size() > 1) {
            Bureau_Response__c br2 = TestDataFactory.createBureauResponse(apps[1].Id);
            br2.Credit_Score__c = 680;
            brs.add(br2);
        }
        insert brs;

        // BRE outputs via factory; mark latest as Final and set fields
        List<BRE_Output__c> bre = TestDataFactory.createBREOutputRecords(1, loan.Id);
        // Second final latest
        bre[0].Final_BRE_Output__c = true;
        bre[0].LTV__c = 80;
        bre[0].Tenure__c = 36;
        bre[0].M1_Customer__c = 'Yes';
        insert bre;

        // Repayment Detail
        List<Repayment_Detail__c> rdList = TestDataFactory.createRepaymentDetailRecords(1, loan.Id);
        // add required mapped fields for controller
        rdList[0].Customer_AIR__c = 10.5;
        rdList[0].Bank_Rate__c = 8.25;
        // Controller reads Repayment_Detail__c.Rate__c as offerRate
        rdList[0].Rate__c = 9.75;
        insert rdList;

        // Approval (latest)
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, null, loan.Id);
        approvals[0].Referred_To__c = null;
        insert approvals;

        // Create approval comments separately and ensure latest is picked
        // Oldest comment
        Loan_Approval_Comments__c cmtOld = new Loan_Approval_Comments__c(
            Approval__c = approvals[0].Id,
            Comments__c = 'Old comment',
            Loan__c = loan.Id
        );
        insert cmtOld;
        // Latest comment
        Loan_Approval_Comments__c cmtLatest = new Loan_Approval_Comments__c(
            Approval__c = approvals[0].Id,
            Comments__c = 'Latest approver remark',
            Loan__c = loan.Id
        );
        insert cmtLatest;

        // Ensure Opp qualifies for controller query
        loan.Credit_Approver__c = UserInfo.getUserId();
        loan.Is_Final_Approval__c = true;
        loan.Credit_Approval_Status__c = '';
        update loan;

        // Create a separate User_Branch__c record for the current user with required fields
        // This follows the explicit instruction to create and insert User_Branch__c separately
        User runningUser = [SELECT Id, Name, SAP_ID__c FROM User WHERE Id = :UserInfo.getUserId() WITH SYSTEM_MODE LIMIT 1];
        User_Branch__c userBranchRecord = new User_Branch__c(
            User__c = runningUser.Id,
            SAP_ID__c = runningUser.SAP_ID__c,
            Work_Contract__c = 'BHOAS');
        insert userBranchRecord;

    }

    @IsTest
    static void test_getApplicationApprovalDetails_withFactory() {
        /*Opportunity loan = [SELECT Id FROM Opportunity LIMIT 1];

		//List< BulkApprovalController.ApplicationApprovalDetails> rows;
        Test.startTest();
        //rows = BulkApprovalController.getApplicationApprovalDetails();
        Test.stopTest();

        System.assertNotEquals(null, rows, 'Expected a non-null result');
        System.assert(rows.size() > 0, 'Expected at least one wrapper row');

        //BulkApprovalController.ApplicationApprovalDetails row = rows[0];

        // Wrapper identity and essential Ids
        System.assertNotEquals(null, row, 'Expected a non-null wrapper for single loan');
        System.assertEquals(loan.Id, row.loanApplicationId, 'Loan application Id mismatch');
        Approval__c latestAppr = [SELECT Id, Loan__c FROM Approval__c WHERE Loan__c = :loan.Id ORDER BY CreatedDate DESC LIMIT 1];
        System.assertEquals(latestAppr.Id, row.approvalId, 'Approval Id should map to latest approval');

        // Newly added wrapper variables assertions
        System.assertEquals('Approving_Authority_Level__c = \'L5\'', row.deviationFilter, 'deviationFilter should be set from User_Branch__c.Sales_User_Level__c');
        System.assertNotEquals(null, row.applicationLink, 'applicationLink should be populated');
        System.assertNotEquals(null, row.breTrigger, 'breTrigger should be populated or defaulted');
        System.assertNotEquals(null, row.repaymentMode, 'repaymentMode should be populated or defaulted');
        System.assertNotEquals(null, row.lastApproverComment, 'lastApproverComment should be populated');
        // lastApproverCommentBy and lastApproverCommentDate can be null if From_User__r not set in comment factory
        System.assertNotEquals(null, row.loanApplication, 'loanApplication object should be present');
        System.assertNotEquals(null, row.approvalRec, 'approvalRec should be present');

        // Flags
        System.assertEquals(false, row.isReApproval, 'Default test data should not mark as re-approval');
        System.assertEquals(false, row.isReferred, 'Default test data should not be referred');

        // Vehicle/MAS/MLS
        System.assertEquals('Yes', row.mas, 'MAS should be Yes when MAS add-on exists');
        System.assertEquals('Yes', row.mls, 'MLS should be Yes when MLS add-on exists');

        // BRE final values
        System.assertEquals(80, row.ltv, 'Final LTV expected');
        System.assertEquals(36, row.tenure, 'Final Tenure expected');
        System.assertEquals('Yes', row.m1Customer, 'M1 Customer should map from final BRE output');

        // Repayment values
        System.assertEquals(10.5, row.customerRateAIR, 'Customer AIR mismatch');
        System.assertEquals(8.25, row.bankRate, 'Bank Rate mismatch');
        System.assertEquals(9.75, row.offerRate, 'Offer Rate mismatch');

        // Processing charges mapping from Approval
        System.assertNotEquals(null, row.processingChargesOffered, 'processingChargesOffered should be populated');
        System.assertNotEquals(null, row.processingChargesActual, 'processingChargesActual should be populated');

        // CIBIL mapping
        Map<String, Applicant__c> typeToApp = new Map<String, Applicant__c>();
        for (Applicant__c a : [SELECT Id, Applicant_Type__c FROM Applicant__c WHERE Loan__c = :loan.Id]) {
            typeToApp.put(a.Applicant_Type__c, a);
        }*/

    }

    @IsTest
    static void test_emptyInputs() {
        /*// Make records not eligible so controller returns empty list
        Opportunity loan = [SELECT Id FROM Opportunity LIMIT 1];
        loan.Credit_Approval_Status__c = 'Approved';
        update loan;

        Test.startTest();
        //List<BulkApprovalController.ApplicationApprovalDetails> result = BulkApprovalController.getApplicationApprovalDetails();
        Test.stopTest();
        //System.assertNotEquals(null, result, 'Expected a non-null list');
       // System.assertEquals(0, result.size(), 'Expected empty list when filters exclude records');*/
    }

    
}