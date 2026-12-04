@isTest
public class CPCFieldPopulationOnAIOutcomeTest {

    // Test Data Setup
    @testSetup
    static void setupData() {
        
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        
        List<PermissionSetAssignment> psa = new List<PermissionSetAssignment>();

        psa.add(TestDataFactory.assignPermissionSet('CPC_Permissions',lstSysAdminUser[0].Id));
        psa.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set',lstSysAdminUser[0].Id));
        psa.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',lstSysAdminUser[0].Id));
        psa.add(TestDataFactory.assignPermissionSet('MF_AI_Integration_User',lstSysAdminUser[0].Id));
        insert psa;
        
        System.runAs (lstSysAdminUser[0]) {
        // Create Opportunity
        // Create test data
            List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
            //loan 2
            oppList[0].StageName = 'Post Sanction';
            oppList[0].Post_Sanction_AI_Outcome__c = 'Red';
            oppList[0].Sub_Stage__c = 'CPC Verification';
            oppList[0].Application_Processed_By_AI__c = true;
            oppList[0].sector__c = 'BFE';
            oppList[0].Loan_Account_Number__c = '123432';
            oppList[0].BE_Code__c = 'SAP001';
            oppList[0].Credit_Approver__c = UserInfo.getUserId();
            oppList[0].Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            oppList[0].SOH_Stock_on_Hand__c = 0;
            oppList[0].Parent_Contract_Number__c = '12345';
            oppList[0].DO_Number__c = 1002024112;
            oppList[0].Margin_Amount_Details_AI_SendBack__c = 'Margin_Amount__c';
            oppList[0].Margin_Amount_Details_AI_Remarks__c = 'AI Remarks';
            oppList[0].Cash_Flow_Details_AI_SendBack__c = 'Processing Charges';
            oppList[0].Cash_Flow_Details_AI_Remarks__c = 'AI Remarks';
            oppList[0].Documents_AI_SendBack__c = 'Bureau Report';
            oppList[0].Documents_AI_Remarks__c = 'AI Doc Remarks';
            oppList[0].Disbursement_Details_AI_SendBack__c = 'Bank branch name';
            oppList[0].Disbursement_Details_AI_Remarks__c = 'AI Disb Remarks';
            oppList[0].Post_Sanction_Validation_CPC_Remarks__c = 'Post Sanction AI Remark';
        
        insert oppList;

        // Applicant
        List<Applicant__c> appl = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
            appl[0].Documents_AI_SendBack__c = 'Physical consent';
            appl[0].Documents_AI_Remarks__c = 'Doc AI Remark';
            appl[0].BasicCustomer_Profile_AI_SendBack__c = 'Customer_Segment__c';
            appl[0].BasicCustomer_Profile_AI_Remarks__c = 'Profile AI Remark';
            appl[0].KYC_Details_AI_SendBack__c = 'KYC_Mode__c';
            appl[0].KYC_Details_AI_Remarks__c = 'KYC AI Remark';
            appl[0].Personal_Details_AI_SendBack__c = 'Age__c';
            appl[0].Personal_Details_AI_Remarks__c = 'Personal AI Remark';
            appl[0].Priority_Sector_AI_SendBack__c = 'Agriculture_Category__c';
            appl[0].Priority_Sector_AI_Remarks__c = 'Priority AI Remark';
            appl[0].Address_Details_AI_SendBack__c = 'Current';
            appl[0].Address_Details_AI_Remarks__c = 'Address AI Remark';
            appl[0].Nature_of_Employment__c = 'Manufacturing';
            appl[0].Loan__c = oppList[0].Id;

        insert appl;

        
        // Create Bank Branch Master
        Bank_Branch_Master__c bbm = new Bank_Branch_Master__c(
            Bank_Name__c = 'HDFC Bank',
            Branch_Name__c = 'M G Road',
            IFSC_Code__c = 'HDFC0000001',
            Branch_Code__c = 'abc'
        );
        insert bbm;

        // Banking Detail
        Banking_Detail__c bd = new Banking_Detail__c(
            Applicant__c = appl[0].Id,
            Banking_Details_AI_SendBack__c = 'Account_Holders_Name__c',
            Banking_Details_AI_Remarks__c = 'Bank AI Remark',
            Account_Holders_Name__c = 'Nikhil Kulkarni',
            Account_Number__c = '1234567890',
            Bank_Details_for__c = 'Borrower',
            Account_Type__c = 'Savings',
            Bank_Name__c = 'HDFC Bank',
            IFSC_Code__c = 'HDFC0000001',
            Bank_Branch_Master__c = bbm.Id,
            Is_Active__c = true
        );
        insert bd;

        // Viability Template
        Viability_Template__c vt = new Viability_Template__c(
            Applicant__c = appl[0].Id,
            Employment_Income_AI_SendBack__c = 'Land_Holding_In_Applicant_Name__c',
            Employment_Income_AI_Remarks__c = 'Income AI Remark',
            Is_Active__c = true
        );
        insert vt;

        // Applicant Financials
        Applicant_Financials__c af = new Applicant_Financials__c(
            Applicant__c = appl[0].Id,
            Banking_Details_AI_SendBack_AF__c = 'Amount_of_Credit__c',
            Banking_Details_AI_Remarks_AF__c = 'AF AI Remark',
            Is_Active__c = true
        );
        insert af;

        // Loan Asset
        List<Loan_Asset__c> la = TestDataFactory.createloanAssetRecords(1);
        
        la[0].Loan__c = oppList[0].Id;
        la[0].LoanAsset_Details_AI_SendBack__c = 'Add_on_Asset_Requirement__c';
        la[0].LoanAsset_Details_AI_Remarks__c = 'Loan AI Remark';

        insert la;

        // Query Verification
        Query_Verification__c qv = new Query_Verification__c(
            Asset_Name__c = la[0].Id,
            Asset_Inspection_AI_SendBack__c = 'Chassis_Number__c',
            Asset_Inspection_AI_Remarks__c = 'Inspection AI Remark',
            Is_Active__c = true,
            FI_Remarks__c = 'Recieved Positive outcome'
        );
        insert qv;

        // Valuation Insurance
        Valuation_Insurance__c vi = new Valuation_Insurance__c(
            Loan_Asset__c = la[0].Id,
            Valuation_Insurance_AI_SendBack__c = 'Add_on_funding__c',
            Valuation_Insurance_AI_Remarks__c = 'Valuation AI Remark',
            Valuation_Insurance_CPCRemarks__c = 'Valuation Remark',
            Is_Active__c = true
        );
        insert vi;

        // Deviation Condition
        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c = oppList[0].Id,
            Sanctioned_Conditions_AI_SendBack__c = 'Sanctioned Conditions',
            Sanctioned_Conditions_AI_Remarks__c = 'Sanction Remark',
            Is_Active__c = true
        );
        insert dc;

        // Add-On Product
        Add_On_Product__c ap = new Add_On_Product__c(
            Loan__c = oppList[0].Id,
            AddOn_Product_AI_SendBack__c = 'Add_On_Asset_Cost__c',
            AddOn_Product_AI_Remarks__c = 'Addon Remark',
            Is_Active__c = true,
            Nominee_Name__c = 'Name',
            Relation_with_Applicant__c = 'Son',
            Add_On_Product_Type__c = 'Insurance'
        );
        insert ap;
        }
    }

    // Actual Test
    @isTest
    static void testPopulateCPCFields() {

        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];

        System.runAs(objSysAdminUser){
        // Create records
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Createddate = TODAY LIMIT 1];

        CPCFieldPopulationOnAIOutcome.InputVariables inputVar = new CPCFieldPopulationOnAIOutcome.InputVariables();
        inputVar.oppId = opp.Id;

        Test.startTest();
        CPCFieldPopulationOnAIOutcome.populateCPCFields(new List<CPCFieldPopulationOnAIOutcome.InputVariables>{ inputVar });
        Test.stopTest();

        // Requery records and assert CPC fields got updated
        Opportunity updatedOpp = [
            SELECT Margin_Amount_Details_SendBack__c, Margin_Amount_Details_CPCRemarks__c,
                   Cash_Flow_Details_SendBack__c, Cash_Flow_Details_CPCRemarks__c,
                   Documents_SendBack__c, Documents_CPCRemarks__c,
                   Disbursement_Details_Send_Back__c, Disbursement_Details_CPC_Remarks__c,
                   Post_Sanction_Additional_Send_Back__c
            FROM Opportunity WHERE Id = :opp.Id
        ];

        system.assertEquals('Margin_Amount__c', updatedOpp.Margin_Amount_Details_SendBack__c);
       
        }
    }
    
    @isTest
    static void testPopulateCPCFieldsException() {
         User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Createddate = TODAY LIMIT 1];
        System.runAs(objSysAdminUser){
           Test.startTest();
           // Passing null to trigger exception
           CPCFieldPopulationOnAIOutcome.populateCPCFields(null);
           Test.stopTest();
           
           // If no unhandled exception occurred, test passes.
           // You could potentially query logs if that object captures them verifiable in test, 
           // but generic "no crash" is usually sufficient for coverage of catch block.
           Opportunity updatedOpp = [
            SELECT Margin_Amount_Details_SendBack__c, Margin_Amount_Details_CPCRemarks__c,
                   Cash_Flow_Details_SendBack__c, Cash_Flow_Details_CPCRemarks__c,
                   Documents_SendBack__c, Documents_CPCRemarks__c,
                   Disbursement_Details_Send_Back__c, Disbursement_Details_CPC_Remarks__c,
                   Post_Sanction_Additional_Send_Back__c
            FROM Opportunity WHERE Id = :opp.Id
        ];
           system.assertEquals(null, updatedOpp.Margin_Amount_Details_SendBack__c);
        }
    }
}