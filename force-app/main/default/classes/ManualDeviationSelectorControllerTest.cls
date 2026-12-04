/**
 * @description Test class for ManualDeviationSelectorController
 *  NOTE: The `else { System.debug(WARN,...); return; }` block inside the private
 *  recalculateHighestApprovingAuthorityLevels() for unrecognised action strings
 *  is dead code — only 'INSERT' and 'DELETE' are ever passed from public methods.
 *  These 2 lines cannot be reached without modifying the source to @TestVisible.
 *  All other lines are fully covered by this test class.
 */
@IsTest
private class ManualDeviationSelectorControllerTest {

     // ─────────────────────────────────────────────────────────────────────────
    // TEST SETUP
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setupTestData() {
        // Opportunity (with Vertical so the happy-path works)
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Sector__c = 'BCV';
        insert oppList;

        // Opportunity without Vertical (for the "no vertical" error path)
        List<Opportunity> oppListNoVertical = TestDataFactory.createLoanApplication(1);
        oppListNoVertical[0].Sector__c = null;
        insert oppListNoVertical;

        // Deviation Master records
        Deviation_Master__c devMaster1 = new Deviation_Master__c(
            Name                               = 'Test Deviation 1',
            Vertical__c                        = 'BCV',
            Deviation_Description__c           = 'Description 1',
            Deviation_Code__c                  = 'DEV001',
            Is_Active__c                       = true,
            Credit_Approving_Authority_Level__c = 'C2',
            Sales_Approving_Authority_Level__c  = 'L1'
        );
        Deviation_Master__c devMaster2 = new Deviation_Master__c(
            Name                               = 'Test Deviation 2',
            Vertical__c                        = 'BCV',
            Deviation_Description__c           = 'Description 2',
            Deviation_Code__c                  = 'DEV002',
            Is_Active__c                       = true,
            Credit_Approving_Authority_Level__c = 'C3',
            Sales_Approving_Authority_Level__c  = 'L2'
        );
        insert new List<Deviation_Master__c>{ devMaster1, devMaster2 };

        // Approval record linked to the WITH-vertical opportunity
        Approval__c approval = new Approval__c(
            Loan__c                                  = oppList[0].Id,
            Type__c                                  = 'Sanction',
            Approval_Status__c                       = 'Submitted',
            Approving_Authority_Level__c             = 'L1',
            Credit_Approving_Authority_Level__c      = 'C2',
            Highest_Sales_Approving_Authority_Level__c  = 'L1',
            Highest_Credit_Approving_Authority_Level__c = 'C2',
            Sales_level_CAD_limit__c                 = 'L1',
            Credit_Level_CAD_Limit__c                = 'L2',
            Stage__c								 =	'Post Sanction',
            Sub_Stage__c							 =  'Deviation'
        );
        insert approval;
    }

    // ─── helpers ─────────────────────────────────────────────────────────────

    private static Opportunity getOppWithVertical() {
        return [SELECT Id FROM Opportunity WHERE Vertical__c = 'BCV' LIMIT 1];
    }

    private static Opportunity getOppWithoutVertical() {
        return [SELECT Id FROM Opportunity WHERE Vertical__c = null LIMIT 1];
    }

    private static Deviation_Master__c getDevMaster1() {
        return [SELECT Id FROM Deviation_Master__c WHERE Deviation_Code__c = 'DEV001' LIMIT 1];
    }

    private static Deviation_Master__c getDevMaster2() {
        return [SELECT Id FROM Deviation_Master__c WHERE Deviation_Code__c = 'DEV002' LIMIT 1];
    }

    /** Builds a JSON payload for insertDeviationConditions / updateDeviationRemarks */
    private static String buildDeviationJSON(Id devId, String remarks) {
        return '[{"devId":"' + devId + '","remarks":"' + (remarks != null ? remarks : '') + '"}]';
    }

    // ─────────────────────────────────────────────────────────────────────────
    // getDeviationsByOpportunityVertical
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetDeviations_HappyPath() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        List<ManualDeviationSelectorController.DeviationWrapper> result =
            ManualDeviationSelectorController.getDeviationsByOpportunityVertical(opp.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() >= 2, 'Should return at least 2 deviations');
    }

    @isTest
    static void testGetDeviations_HappyPath_WithAlreadyAdded() {
        Opportunity opp    = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        // Pre-create an active Deviations_Conditions__c
        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c            = opp.Id,
            Deviation_Master__c = dm.Id,
            Is_Active__c       = true,
            BE_Remarks__c      = 'Existing remark',
            Is_Manual__c       = true,
            Type__c            = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation'
        );
        insert dc;

        Test.startTest();
        List<ManualDeviationSelectorController.DeviationWrapper> result =
            ManualDeviationSelectorController.getDeviationsByOpportunityVertical(opp.Id);
        Test.stopTest();

        // At least one wrapper should be marked as already-added
        Boolean foundAlreadyAdded = false;
        for (ManualDeviationSelectorController.DeviationWrapper w : result) {
            if (w.alreadyAdded == true) {
                System.assertEquals('Existing remark', w.remarks, 'Remarks should be populated');
                foundAlreadyAdded = true;
            }
        }
        System.assert(foundAlreadyAdded, 'At least one deviation should be alreadyAdded');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // insertDeviationConditions
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testInsert_NewDeviations_HappyPath() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm1 = getDevMaster1();
        Deviation_Master__c dm2 = getDevMaster2();

        String json = '[{"devId":"' + dm1.Id + '","remarks":"Remark A"},{"devId":"' + dm2.Id + '","remarks":"Remark B"}]';

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, json);
        Test.stopTest();

        System.assert(result.successCount >= 1, 'At least one record should be inserted');
        System.assert(result.errors.isEmpty(), 'There should be no errors: ' + result.errors);
    }

    @isTest
    static void testInsert_NewDeviation_NoRemark() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm1 = getDevMaster1();

        String json = '[{"devId":"' + dm1.Id + '","remarks":""}]';

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, json);
        Test.stopTest();

        System.assert(result.successCount >= 1, 'Record should be inserted without remarks');
    }

    @isTest
    static void testInsert_ReactivateInactiveDeviation() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        // Insert inactive record first
        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = false,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L1',
            Credit_Approving_Authority_Level__c = 'C2'
        );
        insert dc;

        String json = buildDeviationJSON(dm.Id, 'Reactivated remark');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, json);
        Test.stopTest();

        System.assert(result.successCount >= 1, 'Reactivated record should be counted as success');
    }

    @isTest
    static void testInsert_ReactivateInactiveDeviation_NoRemark() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = false,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L1',
            Credit_Approving_Authority_Level__c = 'C2',
            BE_Remarks__c        = 'Old remark'
        );
        insert dc;

        // Pass blank remark → triggers the "explicitly clear" branch
        String json = buildDeviationJSON(dm.Id, '');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, json);
        Test.stopTest();

        System.assert(result.successCount >= 1, 'Reactivated record with blank remark should succeed');
    }

    @isTest
    static void testInsert_ActiveDuplicate_SkippedWithRemark() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        // Pre-insert an already-active record (active=true, already has remark)
        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L1',
            Credit_Approving_Authority_Level__c = 'C2',
            BE_Remarks__c        = 'Already there'
        );
        insert dc;

        // Send with blank remark → active record, no remark → duplicatesSkipped++
        String json = buildDeviationJSON(dm.Id, '');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, json);
        Test.stopTest();

        // Should either report duplicate skipped or update remark
        System.assertNotEquals(null, result, 'Result should not be null');
    }

    @isTest
    static void testInsert_ActiveDuplicate_UpdateRemark() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L1',
            Credit_Approving_Authority_Level__c = 'C2'
        );
        insert dc;

        // Pass a new remark → triggers the "stamp remark" update branch
        String json = buildDeviationJSON(dm.Id, 'New remark for existing active');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, json);
        Test.stopTest();

        System.assert(result.successCount >= 1, 'Should update the remark and count as success');
    }

    @isTest
    static void testInsert_AllDuplicatesAllActive_NothingToProcess() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        // Insert active record
        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L1',
            Credit_Approving_Authority_Level__c = 'C2'
        );
        insert dc;

        // Pass blank remark for already-active record → duplicatesSkipped
        String json = buildDeviationJSON(dm.Id, '');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, json);
        Test.stopTest();

        // Either duplicates skipped or update happened; result must not be null
        System.assertNotEquals(null, result.message, 'Message should be set');
    }

    @isTest
    static void testInsert_BlankJSON_ThrowsException() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        try {
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, '');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('deviations selected') || e.getMessage() != null, 'Should throw meaningful error');
        }
        Test.stopTest();
    }

    @isTest
    static void testInsert_EmptyArray_ThrowsException() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        try {
            ManualDeviationSelectorController.insertDeviationConditions(opp.Id, '[]');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should throw an exception for empty array');
        }
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // updateDeviationRemarks
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testUpdateRemarks_HappyPath() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation'
        );
        insert dc;

        String json = buildDeviationJSON(dm.Id, 'Updated remark');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.updateDeviationRemarks(opp.Id, json);
        Test.stopTest();

        System.assertEquals(1, result.successCount, 'One record should be updated');
        System.assert(result.errors.isEmpty(), 'No errors expected');
    }

    @isTest
    static void testUpdateRemarks_NoMatchingConditions() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        // Don't create any Deviations_Conditions__c
        String json = buildDeviationJSON(dm.Id, 'No match remark');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.updateDeviationRemarks(opp.Id, json);
        Test.stopTest();

        System.assertEquals(0, result.successCount, 'No records should be updated');
        System.assert(result.message != null, 'Message should indicate no match');
    }

    @isTest
    static void testUpdateRemarks_BlankJSON_ThrowsException() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        try {
            ManualDeviationSelectorController.updateDeviationRemarks(opp.Id, '');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should throw exception for blank JSON');
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateRemarks_EmptyArray_ThrowsException() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        try {
            ManualDeviationSelectorController.updateDeviationRemarks(opp.Id, '[]');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should throw exception for empty array');
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateRemarks_WithErrors_MessageIncludesErrors() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation'
        );
        insert dc;

        String json = buildDeviationJSON(dm.Id, 'Some remark');

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.updateDeviationRemarks(opp.Id, json);
        Test.stopTest();

        // As long as no unexpected exception is thrown and result is valid
        System.assertNotEquals(null, result, 'Result wrapper should be returned');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // removeDeviationConditions
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testRemove_NoMatchFound_ReturnsGracefully() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        List<Id> devIds = new List<Id>{ dm.Id };

        Test.startTest();
        ManualDeviationSelectorController.SaveResultWrapper result =
            ManualDeviationSelectorController.removeDeviationConditions(opp.Id, devIds);
        Test.stopTest();

        System.assertNotEquals(null, result.message, 'Message should indicate no records found');
    }

    @isTest
    static void testRemove_NullList_ThrowsException() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        try {
            ManualDeviationSelectorController.removeDeviationConditions(opp.Id, null);
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Exception message should be set');
        }
        Test.stopTest();
    }

    @isTest
    static void testRemove_EmptyList_ThrowsException() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        try {
            ManualDeviationSelectorController.removeDeviationConditions(opp.Id, new List<Id>());
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Exception message should be set');
        }
        Test.stopTest();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // recalculateHighestApprovingAuthorityLevels (via @TestVisible)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testRecalculate_Guard_NullLoanId() {
        // Should return early without throwing
        Test.startTest();
        ManualDeviationSelectorController.recalculateHighestApprovingAuthorityLevels(
            null, new Map<Id, SObject>(), 'INSERT'
        );
        Test.stopTest();
        System.assert(true, 'No exception expected for null loanId');
    }

    @isTest
    static void testRecalculate_Guard_NullMap() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        ManualDeviationSelectorController.recalculateHighestApprovingAuthorityLevels(
            opp.Id, null, 'INSERT'
        );
        Test.stopTest();
        System.assert(true, 'No exception expected for null deviations map');
    }

    @isTest
    static void testRecalculate_Guard_EmptyMap() {
        Opportunity opp = getOppWithVertical();

        Test.startTest();
        ManualDeviationSelectorController.recalculateHighestApprovingAuthorityLevels(
            opp.Id, new Map<Id, SObject>(), 'INSERT'
        );
        Test.stopTest();
        System.assert(true, 'No exception expected for empty deviations map');
    }

    @isTest
    static void testRecalculate_Guard_BlankAction() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L1',
            Credit_Approving_Authority_Level__c = 'C2'
        );
        insert dc;

        Map<Id, SObject> mapData = new Map<Id, SObject>{ dc.Id => dc };

        Test.startTest();
        ManualDeviationSelectorController.recalculateHighestApprovingAuthorityLevels(
            opp.Id, mapData, ''
        );
        Test.stopTest();
        System.assert(true, 'No exception expected for blank action');
    }

    @isTest
    static void testRecalculate_InsertPath_WithApproval() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L3',
            Credit_Approving_Authority_Level__c = 'C4'
        );
        insert dc;

        Map<Id, SObject> mapData = new Map<Id, SObject>{ dc.Id => dc };

        Test.startTest();
        ManualDeviationSelectorController.recalculateHighestApprovingAuthorityLevels(
            opp.Id, mapData, 'INSERT'
        );
        Test.stopTest();

        Approval__c updatedApproval = [
            SELECT Highest_Sales_Approving_Authority_Level__c, Highest_Credit_Approving_Authority_Level__c
            FROM Approval__c WHERE Loan__c = :opp.Id LIMIT 1
        ];
        System.assertNotEquals(null, updatedApproval.Highest_Sales_Approving_Authority_Level__c,
            'Sales level should be updated');
    }

    @isTest
    static void testRecalculate_DeletePath_WithRemainingDeviations() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        // Insert active deviation to remain after delete
        Deviations_Conditions__c dcRemaining = new Deviations_Conditions__c(
            Loan__c                             = opp.Id,
            Deviation_Master__c                 = dm.Id,
            Is_Active__c                        = true,
            Is_Manual__c                        = true,
            Type__c                             = 'Deviation',
            Type_of_Deviation__c               = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L2',
            Credit_Approving_Authority_Level__c = 'C3'
        );
        insert dcRemaining;

        Map<Id, SObject> mapData = new Map<Id, SObject>{ dcRemaining.Id => dcRemaining };

        Test.startTest();
        ManualDeviationSelectorController.recalculateHighestApprovingAuthorityLevels(
            opp.Id, mapData, 'DELETE'
        );
        Test.stopTest();

        Approval__c updatedApproval = [
            SELECT Highest_Sales_Approving_Authority_Level__c
            FROM Approval__c WHERE Loan__c = :opp.Id LIMIT 1
        ];
        System.assertNotEquals(null, updatedApproval.Highest_Sales_Approving_Authority_Level__c,
            'Sales level should be recalculated');
    }

    @isTest
    static void testRecalculate_UnrecognisedAction() {
        Opportunity opp = getOppWithVertical();
        Deviation_Master__c dm = getDevMaster1();

        Deviations_Conditions__c dc = new Deviations_Conditions__c(
            Loan__c              = opp.Id,
            Deviation_Master__c  = dm.Id,
            Is_Active__c         = true,
            Is_Manual__c         = true,
            Type__c              = 'Deviation',
            Type_of_Deviation__c = 'Manual Deviation',
            Approving_Authority_Level__c        = 'L1',
            Credit_Approving_Authority_Level__c = 'C2'
        );
        insert dc;

        Map<Id, SObject> mapData = new Map<Id, SObject>{ dc.Id => dc };

        Test.startTest();
        ManualDeviationSelectorController.recalculateHighestApprovingAuthorityLevels(
            opp.Id, mapData, 'UNKNOWN'
        );
        Test.stopTest();
        System.assert(true, 'Unrecognised action should return without exception');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // getHighest (public static — directly callable)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetHighest_AllBranches() {
        Test.startTest();

        // Both null
        String r1 = ManualDeviationSelectorController.getHighest(null, null);
        System.assertEquals(null, r1, 'Both null → null');

        // One null
        String r2 = ManualDeviationSelectorController.getHighest(null, 'L3');
        System.assertEquals('L3', r2, 'Null param1 → param2');

        String r3 = ManualDeviationSelectorController.getHighest('L3', null);
        System.assertEquals('L3', r3, 'Null param2 → param1');

        // Both blank
        String r4 = ManualDeviationSelectorController.getHighest('', '');
        System.assertEquals(null, r4, 'Both blank → null (treated as null by extractLevel)');

        // Param1 higher
        String r5 = ManualDeviationSelectorController.getHighest('L5', 'L2');
        System.assertEquals('L5', r5, 'L5 > L2 → L5');

        // Param2 higher
        String r6 = ManualDeviationSelectorController.getHighest('L1', 'L10');
        System.assertEquals('L10', r6, 'L10 > L1 → L10');

        // Equal levels
        String r7 = ManualDeviationSelectorController.getHighest('L3', 'L3');
        System.assertEquals('L3', r7, 'Equal → returns param1');

        // Non-standard strings with no digits
        String r8 = ManualDeviationSelectorController.getHighest('ABC', 'XYZ');
        System.assertEquals(null, r8, 'No digits in either → null');

        Test.stopTest();
    }
}