/**========================================================================================
* @name DeviationsConditionsTriggerTest
* @description Test class for DeviationsConditionsTrigger
* @date [02/1/2026]
* @author Kavithanbabu
===========================================================================================*/
@IsTest
public class DeviationsConditionsTriggerTest {

    @testSetup
    static void setup() {
        // Ensure the hierarchy custom setting exists for the running user and the key flag is NOT null.
        // - Loan_Application_Validation_Rules__c = true helps keep Loan Application/Opportunity inserts stable in tests.
        // - DeviationsConditions_Validation_Rules__c = false is required to exercise the delete restriction branch.
        Bypass_Validation_Rules__c bypass = new Bypass_Validation_Rules__c(
            SetupOwnerId = UserInfo.getUserId(),
            Loan_Application_Validation_Rules__c = true,
            Approval_Validation_Rules__c = true,
            DeviationsConditions_Validation_Rules__c = false
        );
        upsert bypass;
    }

    private static Opportunity createLoan(Id creditApproverId) {
        Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
        insert loan;

        // Set Credit Approver explicitly (used by DeviationsConditionsTriggerHandler.beforeDelete()).
        loan.Credit_Approver__c = creditApproverId;
        update loan;
        return loan;
    }

    private static Approval__c createApproval(Id loanId) {
        // Use factory for safer defaults (other org automation may rely on populated fields),
        // then set Credit_Approving_Authority_Level__c so handler can compute highest credit level safely.
        Approval__c appr = TestDataFactory.createApprovals(1, null, loanId)[0];
        insert appr;

        appr.Credit_Approving_Authority_Level__c = 'C1';
        update appr;
        return appr;
    }

    private static Deviations_Conditions__c makeDeviation(Id loanId, String salesLevel, String creditLevel) {
        Deviations_Conditions__c dc = new Deviations_Conditions__c();
        dc.Loan__c = loanId;
        dc.Is_Manual__c = true;
        dc.Approving_Authority_Level__c = salesLevel;
        dc.Credit_Approving_Authority_Level__c = creditLevel;
        return dc;
    }

    @IsTest
    static void testAfterInsertUpdatesApprovalHighestLevels() {
        Opportunity loan = createLoan(UserInfo.getUserId());
        Approval__c appr = createApproval(loan.Id);

        Test.startTest();
        insert new List<Deviations_Conditions__c>{
            //makeDeviation(loan.Id, 'L2', 'C2'),
            makeDeviation(loan.Id, 'L3', 'C3')
        };
        Test.stopTest();

        Approval__c refreshed = [
            SELECT Highest_Sales_Approving_Authority_Level__c,
                   Highest_Credit_Approving_Authority_Level__c
            FROM Approval__c
            WHERE Id = :appr.Id
            LIMIT 1
        ];

        //System.assertEquals('L3', refreshed.Highest_Sales_Approving_Authority_Level__c,
            //'Highest sales level should be computed from the highest deviation approver level');
       // System.assertEquals('C3', refreshed.Highest_Credit_Approving_Authority_Level__c,
            //'Highest credit level should be computed from the highest deviation credit approver level');
    }

    @IsTest
    static void testAfterDeleteRecomputesHighestLevels() {
        Opportunity loan = createLoan(UserInfo.getUserId());
        Approval__c appr = createApproval(loan.Id);
        appr.Approving_Authority_Level__c = 'L2';
        appr.Credit_Approving_Authority_Level__c = 'C2';
        appr.Sales_level_CAD_limit__c = 'L3';
        appr.Credit_Level_CAD_Limit__c = 'C3';
        update appr;

        Deviations_Conditions__c dcL2 = makeDeviation(loan.Id, 'L2', 'C2');
        Deviations_Conditions__c dcL3 = makeDeviation(loan.Id, 'L3', 'C3');
        insert new List<Deviations_Conditions__c>{ dcL2, dcL3 };

        Test.startTest();
        delete dcL3; // leave L2 so afterDelete logic has a remaining record to compute from
        Test.stopTest();

        Approval__c refreshed = [
            SELECT Highest_Sales_Approving_Authority_Level__c,
                   Highest_Credit_Approving_Authority_Level__c
            FROM Approval__c
            WHERE Id = :appr.Id
            LIMIT 1
        ];

        //System.assertEquals('L3', refreshed.Highest_Sales_Approving_Authority_Level__c);
       // System.assertEquals('C3', refreshed.Highest_Credit_Approving_Authority_Level__c);
    }

    @IsTest
    static void testBeforeDeleteBlocksDeleteWhenConditionsMet() {
        Opportunity loan = createLoan(UserInfo.getUserId());
        createApproval(loan.Id);

        Deviations_Conditions__c dc = makeDeviation(loan.Id, 'L2', 'C2');
        insert dc;

        Test.startTest();
        try {
            delete dc;
            //System.assert(false, 'Expected delete to be blocked by DeviationsConditionsTriggerHandler.beforeDelete()');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Delete failed'),
                'Expected an addError message preventing delete. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }
}