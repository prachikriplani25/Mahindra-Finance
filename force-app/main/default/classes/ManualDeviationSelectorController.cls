/**
 * @description Apex Controller for Deviation Selector LWC Component
 */
public without sharing class ManualDeviationSelectorController {

    // ─────────────────────────────────────────────────────────────────────────
    // GET
    // ─────────────────────────────────────────────────────────────────────────

    @AuraEnabled(cacheable=true)
    public static List<DeviationWrapper> getDeviationsByOpportunityVertical(Id opportunityId) {
        try {
            Opportunity opp = [
                SELECT Id, Name, Vertical__c, Sector__c
                FROM Opportunity
                WHERE Id = :opportunityId
                WITH SYSTEM_MODE
                LIMIT 1
            ];

            if (opp.Vertical__c == null) {
                throw new AuraHandledException('The Opportunity does not have a Vertical assigned. Please update the Opportunity and try again.');
            }
            Set<String> validVerticals = new Set<String>{ opp.Vertical__c };
            if(opp.Vertical__c == 'BDM'){
                validVerticals.add(opp.Sector__c);
            }
            if (opp.Vertical__c != 'BCV') {
                validVerticals.add('All');
            }

            List<Deviation_Master__c> deviations = [
                SELECT Id, Name, Vertical__c, Deviation_Description__c, Deviation_Code__c, Is_Active__c,
                       Credit_Approving_Authority_Level__c, Sales_Approving_Authority_Level__c
                FROM Deviation_Master__c
                WHERE Vertical__c IN :validVerticals
                AND Is_Active__c = true
                WITH SYSTEM_MODE
                ORDER BY Vertical__c DESC
            ];

            // Fetch existing conditions WITH BE_Remarks__c so we can pre-populate
            // the Remarks cell for already-added deviations in the datatable
            List<Deviations_Conditions__c> existingConditions = [
                SELECT Id, Deviation_Master__c, BE_Remarks__c
                FROM Deviations_Conditions__c
                WHERE Loan__c = :opportunityId
                AND Is_Active__c = true
                WITH SYSTEM_MODE
            ];

            // Build two maps: one for already-linked Ids, one for their saved Remarks
            Set<Id> alreadyLinkedIds = new Set<Id>();
            Map<Id, String> existingRemarksMap = new Map<Id, String>();
            for (Deviations_Conditions__c dc : existingConditions) {
                alreadyLinkedIds.add(dc.Deviation_Master__c);
                // Store the saved remark against the master Id
                if (String.isNotBlank(dc.BE_Remarks__c)) {
                    existingRemarksMap.put(dc.Deviation_Master__c, dc.BE_Remarks__c);
                }
            }

            List<DeviationWrapper> wrappers = new List<DeviationWrapper>();
            for (Deviation_Master__c d : deviations) {
                DeviationWrapper w = new DeviationWrapper();
                w.id = d.Id;
                w.name = d.Name;
                w.vertical = d.Vertical__c;
                w.description = d.Deviation_Description__c;
                w.code = d.Deviation_Code__c;
                w.creditAuthLevel = d.Credit_Approving_Authority_Level__c;
                w.salesAuthLevel = d.Sales_Approving_Authority_Level__c;
                w.isActive = d.Is_Active__c;
                w.alreadyAdded = alreadyLinkedIds.contains(d.Id);
                // For already-added deviations, show the saved remark from
                // Deviations_Conditions__c so the user sees what was entered
                // when the deviation was originally added.
                // For new deviations the remarks cell starts blank (editable).
                w.remarks = w.alreadyAdded ? existingRemarksMap.get(d.Id) : null;
                wrappers.add(w);
            }

            return wrappers;

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching deviations: ' + e.getMessage());
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // INSERT
    // ─────────────────────────────────────────────────────────────────────────

    @AuraEnabled
    public static SaveResultWrapper insertDeviationConditions(Id opportunityId, String selectedDeviationsJSON) {
        SaveResultWrapper result = new SaveResultWrapper();
        result.successCount      = 0;
        result.duplicatesSkipped = 0;   // must be initialised; null++ throws NPE in Apex
        result.errors            = new List<String>();

        try {
            if (String.isBlank(selectedDeviationsJSON)) {
                throw new AuraHandledException('No deviations selected. Please select at least one deviation.');
            }

            List<DeviationInput> inputs = (List<DeviationInput>) JSON.deserialize(selectedDeviationsJSON, List<DeviationInput>.class);
            if (inputs.isEmpty()) {
                throw new AuraHandledException('No deviations selected. Please select at least one deviation.');
            }

            List<Id> selectedDeviationIds = new List<Id>();
            Map<Id, String> remarksMap = new Map<Id, String>();
            for (DeviationInput input : inputs) {
                selectedDeviationIds.add(input.devId);
                remarksMap.put(input.devId, input.remarks);
            }

            // ── FIX 1: Include Approving_Authority_Level__c and Credit_Approving_Authority_Level__c
            //           so getHighestLevelFromMap() can read them without throwing
            //           "SObject row retrieved without querying requested field"
            List<Deviations_Conditions__c> existingConditions = [
                SELECT Id, Deviation_Master__c, Is_Active__c, BE_Remarks__c,
                       Approving_Authority_Level__c, Credit_Approving_Authority_Level__c
                FROM Deviations_Conditions__c
                WHERE Loan__c = :opportunityId
                AND Deviation_Master__c IN :selectedDeviationIds
                WITH SYSTEM_MODE
            ];

            Map<Id, Deviations_Conditions__c> existingRecordsMap = new Map<Id, Deviations_Conditions__c>();
            for (Deviations_Conditions__c dc : existingConditions) {
                existingRecordsMap.put(dc.Deviation_Master__c, dc);
            }

            Map<Id, Deviation_Master__c> selectedDeviationsMap = new Map<Id, Deviation_Master__c>([
                SELECT Id, Credit_Approving_Authority_Level__c, Sales_Approving_Authority_Level__c,
                       Deviation_Description__c, Deviation_Code__c
                FROM Deviation_Master__c
                WHERE Id IN :selectedDeviationIds
                WITH SYSTEM_MODE
            ]);

            // ── Fetch the latest Approval__c for this Opportunity ─────────────────
            // Done once before the loop so every new/reactivated condition record
            // is linked to the correct Approval at insert time.
            Id latestApprovalId = null;
            List<Approval__c> approvalList = ApprovalUtility.getApprovalData(opportunityId);
            if (approvalList != null && !approvalList.isEmpty()) {
                latestApprovalId = approvalList[0].Id;
            }

            List<Deviations_Conditions__c> toInsert = new List<Deviations_Conditions__c>();
            List<Deviations_Conditions__c> toUpdate = new List<Deviations_Conditions__c>();

            for (Id devId : selectedDeviationIds) {
                if (!selectedDeviationsMap.containsKey(devId)) {
                    continue;
                }

                Deviation_Master__c sourceDev = selectedDeviationsMap.get(devId);
                String newRemark = remarksMap.get(devId);

                if (existingRecordsMap.containsKey(devId)) {
                    Deviations_Conditions__c existingDc = existingRecordsMap.get(devId);
                    Boolean needsUpdate = false;

                    if (existingDc.Is_Active__c == false) {
                        existingDc.Is_Active__c = true;
                        // Re-stamp authority levels in case they changed on the master
                        existingDc.Approving_Authority_Level__c        = sourceDev.Sales_Approving_Authority_Level__c;
                        existingDc.Credit_Approving_Authority_Level__c = sourceDev.Credit_Approving_Authority_Level__c;
                        // Re-link to the latest Approval record on reactivation
                        if (latestApprovalId != null) {
                            existingDc.Approval__c = latestApprovalId;
                        }
                        needsUpdate = true;
                    }

                    if (String.isNotBlank(newRemark)) {
                        existingDc.BE_Remarks__c = newRemark;
                        needsUpdate = true;
                    } else if (existingDc.Is_Active__c == false) {
                        // Reactivating with no remark — explicitly clear any default
                        existingDc.BE_Remarks__c = null;
                        needsUpdate = true;
                    }

                    if (needsUpdate) {
                        toUpdate.add(existingDc);
                    } else {
                        result.duplicatesSkipped++;
                    }

                } else {
                    Deviations_Conditions__c dc = new Deviations_Conditions__c();
                    dc.Loan__c                             = opportunityId;
                    dc.Deviation_Master__c                 = devId;
                    dc.Deviation_Code__c                   = sourceDev.Deviation_Code__c;
                    dc.Description__c                      = sourceDev.Deviation_Description__c;
                    dc.Is_Manual__c                        = true;
                    dc.Is_Active__c                        = true;
                    dc.Type__c                             = 'Deviation';
                    dc.Type_of_Deviation__c                = 'Manual Deviation';
                    dc.Approving_Authority_Level__c        = sourceDev.Sales_Approving_Authority_Level__c;
                    dc.Credit_Approving_Authority_Level__c = sourceDev.Credit_Approving_Authority_Level__c;
                    // Always explicitly set BE_Remarks__c — even to null — so any org-level
                    // default value on the field does not get applied when no remark is entered.
                    dc.BE_Remarks__c = String.isNotBlank(newRemark) ? newRemark : null;
                    // Link to the latest Approval record for this Opportunity
                    if (latestApprovalId != null) {
                        dc.Approval__c = latestApprovalId;
                    }
                    toInsert.add(dc);
                }
            }

            if (toInsert.isEmpty() && toUpdate.isEmpty()) {
                result.message = 'All selected deviations are already active on this Opportunity.';
                return result;
            }

            if (!toInsert.isEmpty()) {
                Database.SaveResult[] insertResults = Database.insert(toInsert, false, AccessLevel.SYSTEM_MODE);
                for (Database.SaveResult sr : insertResults) {
                    if (sr.isSuccess()) {
                        result.successCount++;
                    } else {
                        for (Database.Error err : sr.getErrors()) {
                            result.errors.add(err.getMessage());
                        }
                    }
                }
            }

            if (!toUpdate.isEmpty()) {
                Database.SaveResult[] updateResults = Database.update(toUpdate, false, AccessLevel.SYSTEM_MODE);
                for (Database.SaveResult sr : updateResults) {
                    if (sr.isSuccess()) {
                        result.successCount++;
                    } else {
                        for (Database.Error err : sr.getErrors()) {
                            result.errors.add(err.getMessage());
                        }
                    }
                }
            }

            if (result.successCount > 0) {
                result.message = result.successCount + ' deviation(s) successfully added/updated.';
                if (result.duplicatesSkipped > 0) {
                    result.message += ' ' + result.duplicatesSkipped + ' already existed and were skipped.';
                }

                Map<Id, SObject> changedDeviations = new Map<Id, SObject>();
                for (Deviations_Conditions__c dc : toInsert) { changedDeviations.put(dc.Id, dc); }
                for (Deviations_Conditions__c dc : toUpdate) { changedDeviations.put(dc.Id, dc); }
                if (!changedDeviations.isEmpty()) {
                    recalculateHighestApprovingAuthorityLevels(opportunityId, changedDeviations, 'INSERT');
                }
            } else {
                result.message = 'No new deviations were added or updated.';
            }

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error inserting deviations: ' + e.getMessage() + e.getLineNumber() + e.getStackTraceString());
            throw new AuraHandledException('Error inserting deviations: ' + e.getMessage());
        }

        return result;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // UPDATE REMARKS
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Updates BE_Remarks__c on Deviations_Conditions__c records
     *              for already-added deviations when the user saves the
     *              Remarks modal for a deviation that is already on the Opportunity.
     *
     *              JSON payload shape (same as insertDeviationConditions):
     *              [ { "devId": "a01...", "remarks": "updated note" }, ... ]
     *
     * @param opportunityId  Id of the current Opportunity
     * @param remarksJSON    JSON array of { devId, remarks }
     * @return               SaveResultWrapper with message + errors
     */
    @AuraEnabled
    public static SaveResultWrapper updateDeviationRemarks(Id opportunityId, String remarksJSON) {
        SaveResultWrapper result = new SaveResultWrapper();
        result.successCount = 0;
        result.errors       = new List<String>();

        try {
            if (String.isBlank(remarksJSON)) {
                throw new AuraHandledException('No remarks data provided.');
            }

            List<DeviationInput> inputs = (List<DeviationInput>) JSON.deserialize(
                remarksJSON, List<DeviationInput>.class
            );

            if (inputs == null || inputs.isEmpty()) {
                throw new AuraHandledException('No remarks data provided.');
            }

            // Build MasterId → new remarks text
            Map<Id, String> remarksMap = new Map<Id, String>();
            for (DeviationInput inp : inputs) {
                remarksMap.put(inp.devId, inp.remarks);
            }

            // Fetch the matching active condition records
            List<Deviations_Conditions__c> conditions = [
                SELECT Id, Deviation_Master__c, BE_Remarks__c
                FROM   Deviations_Conditions__c
                WHERE  Loan__c             = :opportunityId
                AND    Deviation_Master__c IN :remarksMap.keySet()
                AND    Is_Active__c        = true
                WITH SYSTEM_MODE
            ];

            if (conditions.isEmpty()) {
                result.message = 'No matching active deviation conditions found to update.';
                return result;
            }

            // Stamp new remarks
            for (Deviations_Conditions__c dc : conditions) {
                dc.BE_Remarks__c = remarksMap.get(dc.Deviation_Master__c);
            }

            Database.SaveResult[] saveResults = Database.update(conditions, false, AccessLevel.SYSTEM_MODE);
            for (Database.SaveResult sr : saveResults) {
                if (sr.isSuccess()) {
                    result.successCount++;
                } else {
                    for (Database.Error err : sr.getErrors()) {
                        result.errors.add(err.getMessage());
                    }
                }
            }

            result.message = result.successCount > 0
                ? result.successCount + ' remark(s) successfully updated.'
                : 'No remarks were updated.' + (result.errors.isEmpty() ? '' : ' Errors: ' + String.join(result.errors, ', '));

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error updating remarks: ' + e.getMessage());
        }

        return result;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // REMOVE
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Marks selected Deviations as Inactive
     * @param opportunityId - The Opportunity Id linked to the deviations
     * @param selectedDeviationIds - List of Deviation_Master__c Ids to remove
     * @return SaveResult wrapper with success/failure info
     */
    @AuraEnabled
    public static SaveResultWrapper removeDeviationConditions(Id opportunityId, List<Id> selectedDeviationIds) {
        SaveResultWrapper result = new SaveResultWrapper();
        result.successCount = 0;
        result.errors = new List<String>();

        try {
            System.debug('--- removeDeviationConditions Start ---');
            System.debug('opportunityId: ' + opportunityId);
            System.debug('selectedDeviationIds: ' + selectedDeviationIds);

            if (selectedDeviationIds == null || selectedDeviationIds.isEmpty()) {
                throw new AuraHandledException('No deviations selected to remove.');
            }

            // ── FIX 2: Include Approving_Authority_Level__c and Credit_Approving_Authority_Level__c
            //           so getHighestLevelFromMap() can read them on the DELETE path
            List<Deviations_Conditions__c> existingConditions = [
                SELECT Id, Status__c, Deviation_Master__c,
                       Approving_Authority_Level__c, Credit_Approving_Authority_Level__c
                FROM Deviations_Conditions__c
                WHERE Loan__c = :opportunityId
                AND Deviation_Master__c IN :selectedDeviationIds
                AND Is_Manual__c = true
                WITH SYSTEM_MODE
            ];

            System.debug('Found existingConditions to remove. Size: ' + existingConditions.size());
            System.debug('existingConditions: ' + existingConditions);

            if (existingConditions.isEmpty()) {
                result.message = 'No active manual deviations found for the selected items.';
                return result;
            }

            for (Deviations_Conditions__c dc : existingConditions) {
                dc.Is_Active__c = false;
            }

            Database.SaveResult[] saveResults = Database.update(existingConditions, false, AccessLevel.SYSTEM_MODE);
            for (Database.SaveResult sr : saveResults) {
                if (sr.isSuccess()) {
                    result.successCount++;
                } else {
                    for (Database.Error err : sr.getErrors()) {
                        result.errors.add(err.getMessage());
                    }
                }
            }

            if (result.successCount > 0) {
                result.message = result.successCount + ' deviation(s) successfully removed.';

                Map<Id, SObject> changedDeviations = new Map<Id, SObject>();
                for (Deviations_Conditions__c dc : existingConditions) {
                    changedDeviations.put(dc.Id, dc);
                }
                if (!changedDeviations.isEmpty()) {
                    recalculateHighestApprovingAuthorityLevels(opportunityId, changedDeviations, 'DELETE');
                }
            } else {
                result.message = 'Failed to remove deviations.';
                if (!result.errors.isEmpty()) {
                    result.message += ' Errors: ' + String.join(result.errors, ', ');
                }
            }

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error removing deviations: ' + e.getMessage());
        }

        return result;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // PRIVATE HELPERS
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Recalculates the Highest_Sales_Approving_Authority_Level__c and
     *              Highest_Credit_Approving_Authority_Level__c on Approval__c
     * @param loanId            The Opportunity Id
     * @param relatedDeviations Map of Deviations_Conditions__c that were just inserted or removed
     * @param action            'INSERT' or 'DELETE'
     */
    
    public static void recalculateHighestApprovingAuthorityLevels(
        Id loanId,
        Map<Id, SObject> relatedDeviations,
        String action
    ) {
        // ── Guard: nothing to process ──────────────────────────────────────────
        if (loanId == null || String.isBlank(action) || relatedDeviations == null || relatedDeviations.isEmpty()) {
            return;
        }

        // ── Fetch Approval record ──────────────────────────────────────────────
        List<Approval__c> approvals = ApprovalUtility.getApprovalData(loanId);
        if (approvals == null || approvals.isEmpty()) {
            return;
        }

        Approval__c approvalRec = approvals[0];

        String finalSalesLevel;
        String finalCreditLevel;

        if (action == 'INSERT') {
            // ── INSERT: compare inserted deviations against current Highest fields ──
            //    Find the highest sales/credit level among the just-inserted deviations
            String highestSalesFromInserted  = getHighestLevelFromMap(relatedDeviations, 'Approving_Authority_Level__c');
            String highestCreditFromInserted = getHighestLevelFromMap(relatedDeviations, 'Credit_Approving_Authority_Level__c');

            // Compare against whatever is already stamped on the Approval record
            finalSalesLevel = getHighest(
                safeLevel(approvalRec.Highest_Sales_Approving_Authority_Level__c),
                highestSalesFromInserted
            );

            finalCreditLevel = getHighest(
                safeLevel(approvalRec.Highest_Credit_Approving_Authority_Level__c),
                highestCreditFromInserted
            );

        } else if (action == 'DELETE') {
            // ── DELETE: full recalc — re-query remaining deviations from DB ────────
            //    The deleted rows are already gone, so DB reflects the true remaining state.
            //    3-way comparison: remaining deviations  vs  CAD limit  vs  current Highest
            String highestSalesFromDB  = getHighestDeviationLevel(loanId, 'Approving_Authority_Level__c');
            String highestCreditFromDB = getHighestDeviationLevel(loanId, 'Credit_Approving_Authority_Level__c');
            System.debug('highestSalesFromDB: ' + highestSalesFromDB);
            System.debug('highestCreditFromDB: ' + highestCreditFromDB);

            if (highestSalesFromDB == '' && highestCreditFromDB == '') {
                finalSalesLevel  = getHighest(safeLevel(approvalRec.Sales_level_CAD_limit__c),  safeLevel(approvalRec.Approving_Authority_Level__c));
                finalCreditLevel = getHighest(safeLevel(approvalRec.Credit_Level_CAD_Limit__c), safeLevel(approvalRec.Credit_Approving_Authority_Level__c));
            } else {
                String salesAfterCAD  = getHighest(highestSalesFromDB,  safeLevel(approvalRec.Sales_level_CAD_limit__c));
                String creditAfterCAD = getHighest(highestCreditFromDB, safeLevel(approvalRec.Credit_Level_CAD_Limit__c));
                System.debug('salesAfterCAD: ' + salesAfterCAD);
                System.debug('creditAfterCAD: ' + creditAfterCAD);
                finalSalesLevel  = getHighest(salesAfterCAD,  safeLevel(approvalRec.Approving_Authority_Level__c));
                finalCreditLevel = getHighest(creditAfterCAD, safeLevel(approvalRec.Credit_Approving_Authority_Level__c));
                System.debug('finalSalesLevel: ' + finalSalesLevel);
                System.debug('finalCreditLevel: ' + finalCreditLevel);
            }

        } else {
            // Unrecognised action — do nothing to avoid stamping incorrect data
            System.debug(LoggingLevel.WARN, 'recalculateHighestApprovingAuthorityLevels: unrecognised action → ' + action);
            return;
        }

        // ── Stamp and persist ──────────────────────────────────────────────
        approvalRec.Highest_Sales_Approving_Authority_Level__c  = finalSalesLevel;
        approvalRec.Highest_Credit_Approving_Authority_Level__c = finalCreditLevel;

        update as system approvalRec;
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // Helper: Iterates the in-memory map of inserted/deleted deviations and returns
    //         the highest value for the given field. Used for INSERT path.
    //         Returns '' (0th level) if the map is empty or all values are blank.
    // ─────────────────────────────────────────────────────────────────────────────
    private static String getHighestLevelFromMap(Map<Id, SObject> deviationsMap, String fieldName) {
        String highest = '';
        for (SObject deviation : deviationsMap.values()) {
            String level = safeLevel((String) deviation.get(fieldName));
            highest = getHighest(highest, level);
        }
        return highest;
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // Helper: Queries the DB for remaining deviations and returns the highest value
    //         for the given field. Used for DELETE path.
    //         Returns '' (0th level) if no deviations remain or all values are blank.
    // ─────────────────────────────────────────────────────────────────────────────
    private static String getHighestDeviationLevel(Id loanId, String fieldName) {
        List<Deviations_Conditions__c> deviations =
            ApprovalUtility.getHighestApproverLevelFromDeviations(loanId, fieldName);

        if (deviations == null || deviations.isEmpty()) {
            return '';  // No deviations remain — treat as 0th level
        }
        return safeLevel((String) deviations[0].get(fieldName));
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // Helper: Converts null or blank to '' so getHighest() treats it as 0th level
    //         and never throws a null-dereference or TypeException.
    // ─────────────────────────────────────────────────────────────────────────────
    private static String safeLevel(String level) {
        return String.isBlank(level) ? '' : level.trim();
    }

    /**
     * @description Returns the higher of two approver level strings (e.g. 'L1', 'L2', 'L10').
     *              Null or blank values are treated as level 0 (lowest).
     *              If both are null/blank, returns null.
     */
    public static String getHighest(String param1, String param2) {
        Integer level1 = extractLevel(param1);
        Integer level2 = extractLevel(param2);

        if (level1 == null && level2 == null) { return null; }
        if (level1 == null) { return param2; }
        if (level2 == null) { return param1; }

        // Both present → return the higher one
        return level1 >= level2 ? param1 : param2;
    }

    /**
     * @description Extracts the numeric portion of a level string.
     *              Returns null if the input is blank or contains no digits.
     *              Blank/null is intentionally NOT defaulted to 0 here so the
     *              caller can distinguish "absent" from "explicitly zero".
     */
    private static Integer extractLevel(String level) {
        if (String.isBlank(level)) { return null; }
        String digits = level.replaceAll('[^0-9]', '');
        if (String.isBlank(digits)) { return null; }
        return Integer.valueOf(digits);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // INNER CLASSES
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Wrapper class for Deviation_Master__c fields
     */
    public class DeviationWrapper {
        @AuraEnabled public Id      id;
        @AuraEnabled public String  name;
        @AuraEnabled public String  vertical;
        @AuraEnabled public String  description;
        @AuraEnabled public String  remarks;       // populated from Deviations_Conditions__c for already-added rows
        @AuraEnabled public String  code;
        @AuraEnabled public String  creditAuthLevel;
        @AuraEnabled public String  salesAuthLevel;
        @AuraEnabled public Boolean isActive;
        @AuraEnabled public Boolean alreadyAdded;
    }

    /**
     * @description Wrapper class for DML result feedback
     */
    public class SaveResultWrapper {
        @AuraEnabled public Integer      successCount;
        @AuraEnabled public Integer      duplicatesSkipped;
        @AuraEnabled public String       message;
        @AuraEnabled public List<String> errors;
    }

    /**
     * @description Inner class to parse incoming Dev IDs and Remarks
     */
    public class DeviationInput {
        public Id     devId;
        public String remarks;
    }
}