@isTest
public class PAIBTPreDOAdditionalValidationsTest {

    private static final String ECC_EMPTY = '{"data":[]}';
    private static final String PCL_OK = '[{"accountType":"Parent","eligibility":"YES","chargeTypes":[]}]';

    @testSetup
    static void setup() {
        User u = TestDataFactory.createTestUser('System Administrator', 'paibt' + DateTime.now().getTime() + '@testpaibt.com');
        u.timezonesidkey = UserInfo.getTimeZone().getId();
        insert u;
        try {
            insert new List<PermissionSetAssignment>{
                TestDataFactory.assignPermissionSet('CPC_Permissions', u.Id),
                TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', u.Id),
                TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', u.Id)
            };
        } catch (Exception e) {}

        System.runAs(u) {
            List<Opportunity> opps = TestDataFactory.createLoanApplication(2);
            // [0] New contract, [1] IBT
            opps[0].StageName = 'Pre-DO';
            opps[0].Sub_Stage__c = 'CPC Verification';
            opps[0].Contract_Type__c = GlobalConstants.LOAN_CONTRACT_TYPE_NEW;
            opps[0].BE_Code__c = 'PAT01';
            opps[0].Sanctioned_Loan_Amount__c = 500000;
            opps[0].Loan_Sanction_Date__c = DateTime.now();
            opps[0].DateTimeCreated__c = DateTime.now().addDays(-400); // exceeds max gap
            opps[0].FCU_Sampled_Status__c = 'Risk Alert';
            opps[0].FCU_Status__c = GlobalConstants.FCU_STATUS_REJECTED;
            opps[1].StageName = 'Pre-DO';
            opps[1].Sub_Stage__c = 'CPC Verification';
            opps[1].Contract_Type__c = GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE;
            opps[1].BE_Code__c = 'PAT02';
            opps[1].Parent_Contract_Number__c = '99991';
            opps[1].Sanctioned_Loan_Amount__c = 500000;
            opps[1].Loan_Sanction_Date__c = DateTime.now();
            opps[1].DateTimeCreated__c = DateTime.now();
            insert opps;

            List<Repayment_Detail__c> rds = TestDataFactory.createRepaymentDetailRecords(1, opps[0].Id);
            rds[0].Rate__c = 10;
            insert rds;
            List<Repayment_Schedule__c> sch = TestDataFactory.createRepaymentScheduleRecords(1, rds[0].Id);
            sch[0].Date__c = Date.today().addDays(-2);
            insert sch;
            List<BRE_Output__c> bre = TestDataFactory.createBREOutputRecords(1, opps[0].Id);
            bre[0].Rate__c = 15;
            bre[0].Final_BRE_Output__c = true;
            insert bre;
            insert TestDataFactory.createLoanApplicant(1, opps[0].Id);
        }
    }

    // ── Helpers ────────────────────────────────────────────────────────────
    private static final List<String> FLAGS = new List<String>{
        'Disable_Repayment_Details_Validation__c','Disable_Group_Exposure_API_Validation__c',
        'Disable_Asset_Dedupe_Validation__c','Disable_App_To_App_Dedupe_Validation__c',
        'Disable_NOC_Status_API__c','Disable_Created_Date_Validation__c',
        'Disable_Rate_Mismatch_Validation__c','Disable_RCU_Risk_Alert__c',
        'Disable_Custodian_Code_Validation__c','Disable_Hold_Disbursement_Validation__c',
        'Disable_DMS_Id_Check__c','Disable_Loan_Discovery_API__c'
    };

    /** Disables every validation except those in enableOnly. */
    private static void configure(Set<String> enableOnly) {
        Disable_Additional_Validations__c d = Disable_Additional_Validations__c.getInstance();
        d.Disable_Pre_DO_Additional_Validation__c = false;
        for (String f : FLAGS) {
            d.put(f, !enableOnly.contains(f));
        }
        upsert d;
    }

    private static Opportunity getOpp(String code) {
        return [SELECT Id FROM Opportunity WHERE BE_Code__c = :code LIMIT 1];
    }

    private static PAIBTPreDOAdditionalValidations.OutputVariables run(Id oppId) {
        PAIBTPreDOAdditionalValidations.InputVariables i = new PAIBTPreDOAdditionalValidations.InputVariables();
        i.opportunityId = oppId;
        return PAIBTPreDOAdditionalValidations.runValidations(
            new List<PAIBTPreDOAdditionalValidations.InputVariables>{ i })[0];
    }

    // ── Tests ──────────────────────────────────────────────────────────────
    @isTest
    static void testMasterSwitchDisabled() {
        Disable_Additional_Validations__c d = Disable_Additional_Validations__c.getInstance();
        d.Disable_Pre_DO_Additional_Validation__c = true;
        upsert d;
        Id oppId = getOpp('PAT01').Id;
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(oppId);
        Test.stopTest();
        System.assertEquals(true, o.isValidationPassed);
        System.assertEquals('No Send Back', o.failureRemarks);
        System.assertEquals(null, o.sendBackValues);
    }

    @isTest
    static void testException_InvalidOpportunityId() {
        configure(new Set<String>());
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(Id.valueOf('006000000000000AAA'));
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed, 'Missing opp → exception path');
        System.assertNotEquals(null, o.failureRemarks);
        System.assertEquals(null, o.sendBackValues);
    }

    @isTest
    static void testAllDisabled_NoSendBack() {
        configure(new Set<String>());
        Id oppId = getOpp('PAT01').Id;
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(oppId);
        Test.stopTest();
        System.assertEquals(true, o.isValidationPassed);
        System.assertEquals('No Send Back', o.failureRemarks);
    }

    @isTest
    static void testRepaymentFirstEMIDate() {
        configure(new Set<String>{'Disable_Repayment_Details_Validation__c'});
        Id oppId = getOpp('PAT01').Id;
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(oppId);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed);
        System.assert(o.failureRemarks.startsWith('Few Additional Validations Failed'));
    }

    @isTest
    static void testRateMismatch() {
        configure(new Set<String>{'Disable_Rate_Mismatch_Validation__c'});
        Id oppId = getOpp('PAT01').Id;
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(oppId);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed, 'RD=10 vs BRE=15');
    }

    @isTest
    static void testCreatedDateValidation() {
        Opportunity opp = getOpp('PAT01');
        configure(new Set<String>{'Disable_Created_Date_Validation__c'});
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(opp.Id);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed);
    }

    @isTest
    static void testFCURiskAlert() {
        Opportunity opp = getOpp('PAT01');
        configure(new Set<String>{'Disable_RCU_Risk_Alert__c'});
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(opp.Id);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed);
    }

    @isTest
    static void testCustodianCodeMissing() {
        Opportunity opp = getOpp('PAT01');
        Applicant__c app = [SELECT Id FROM Applicant__c WHERE Loan__c = :opp.Id LIMIT 1];
        opp.Repayment_Account_From__c = app.Id;
        update opp;
        configure(new Set<String>{'Disable_Custodian_Code_Validation__c'});
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(opp.Id);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed, 'No banking detail → custodian blank');
    }

    @isTest
    static void testHoldDisbursementFail() {
        Opportunity opp = getOpp('PAT01');
        opp.Hold_Disbursement__c = GlobalConstants.YES;
        opp.Cash_Flow_Collectible__c = GlobalConstants.NO;
        opp.Sanctioned_Loan_Amount__c = 500000;
        opp.Hold_Disbursement_Amount__c = 490000;
        opp.Dealer_Subvention__c = 20000;
        update opp;
        configure(new Set<String>{'Disable_Hold_Disbursement_Validation__c'});
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(opp.Id);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed);
    }

    @isTest
    static void testDMSIdentifierMissing() {
        Opportunity opp = getOpp('PAT01');
        Document_Master__c dm = new Document_Master__c();
        insert dm;
        insert new Document_Checklist__c(Loan__c = opp.Id, Active__c = true, Document_Master__c = dm.Id);
        configure(new Set<String>{'Disable_DMS_Id_Check__c'});
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(opp.Id);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed);
        System.assert(o.failureRemarks.contains('DMS Identifier'));
    }

    @isTest
    static void testDMSIdentifierPresent() {
        Opportunity opp = getOpp('PAT01');
        configure(new Set<String>{'Disable_DMS_Id_Check__c'});
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(opp.Id);
        Test.stopTest();
        System.assertEquals(true, o.isValidationPassed, 'No checklist without DMS id');
    }

    @isTest
    static void testMultipleFailures_JoinedRemarks() {
        Opportunity opp = getOpp('PAT01');
        configure(new Set<String>{'Disable_Created_Date_Validation__c','Disable_Rate_Mismatch_Validation__c',
                                  'Disable_Repayment_Details_Validation__c'});
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(opp.Id);
        Test.stopTest();
        System.assertEquals(false, o.isValidationPassed);
        System.assert(o.failureRemarks.contains(';'), 'Multiple descriptions joined with ;');
    }

    @isTest
    static void testIBTContract_ECCAndPCLMocked() {
        Integration_Master__c ecc = new Integration_Master__c(
            Name = GlobalConstants.CUSTOMER_SEARCH_API, Http_Method__c = 'POST',
            End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/get_data',
            Content_Type__c = 'application/json', Is_Mocked_Response__c = true,
            Mock_Response__c = ECC_EMPTY, Active__c = true, Success_Code__c = 200);
        Integration_Master__c pcl = new Integration_Master__c(
            Name = 'PCLAPI', Http_Method__c = 'POST',
            End_Point_URL__c = 'callout:APIGee_Credentials/mfservices/v1/pcl/topup',
            Content_Type__c = 'application/json', Is_Mocked_Response__c = true,
            Mock_Response__c = PCL_OK, Active__c = true, Success_Code__c = 200);
        insert new List<Integration_Master__c>{ ecc, pcl };
        configure(new Set<String>());
        Id oppId = getOpp('PAT02').Id;
        Test.startTest();
        PAIBTPreDOAdditionalValidations.OutputVariables o = run(oppId);
        Test.stopTest();
        System.assertNotEquals(null, o, 'IBT path executed (ECC empty data → validation or handled error)');
        System.assertNotEquals(null, o.isValidationPassed);
    }

    @isTest
    static void testOutputVariablesDefaults() {
        PAIBTPreDOAdditionalValidations.OutputVariables o = new PAIBTPreDOAdditionalValidations.OutputVariables();
        System.assertEquals(null, o.isValidationPassed);
        System.assertEquals(null, o.sendBackValues);
    }
}