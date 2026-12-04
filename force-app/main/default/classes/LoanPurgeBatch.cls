/**
 * @description Purge of old, non-disbursed Vehicle Loan Applications (Opportunity) and the related records that block
 *              their deletion. The loans are picked by this query (see buildLoanQuery):
 *                  RecordType.Name = 'Vehicle Loan'
 *                  AND DateTimeCreated__c < LAST_N_DAYS:365      (Custom Label Loan_Purge_Created_Before_Days)
 *                  AND LastModifiedDate   < LAST_N_DAYS:60       (Custom Label Loan_Purge_Not_Modified_Days)
 *                  AND Sub_Stage__c != 'DO Issued'
 *              For each batch of loans the related records are deleted first, in this order, and the loans last:
 *                1. Loan_Approval_Comments__c  (Loan__c = loan, or Approval__c of the loan)
 *                2. Query_Verification__c      (Loan_Application__c = loan, or Applicant__c of the loan)
 *                3. Approval__c                (Loan__c = loan)
 *                4. Payout__c                  (Loan__c = loan)
 *                5. Add_On_Product__c          (Loan__c = loan, or Applicant__c of the loan)
 *                6. Opportunity                (the loans returned by the query)
 *              Other children of the loan (Applicants, documents, assets, ...) are deleted by Salesforce cascade.
 *
 *              Mode   : new LoanPurgeBatch()      -> deletes
 *                       new LoanPurgeBatch(true)  -> dry run, only counts what would be deleted
 *              Output : summary and errors in the debug log (filter on '###').
 *
 *              Run (Developer Console > Execute Anonymous):
 *                Database.executeBatch(new LoanPurgeBatch(), 20);       // delete
 *                Database.executeBatch(new LoanPurgeBatch(true), 20);   // dry run
 * @testClass LoanPurgeBatchTest
 **/
global without sharing class LoanPurgeBatch implements Database.Batchable<SObject>, Database.Stateful {

    // ===================== LOANS TO PURGE =====================
    // The day values come from Custom Labels, so they can be changed in Setup without a code change:
    //   Loan_Purge_Created_Before_Days (default 365) -> DateTimeCreated__c < LAST_N_DAYS:<value>
    //   Loan_Purge_Not_Modified_Days   (default 60)  -> LastModifiedDate   < LAST_N_DAYS:<value>
    @TestVisible
    private static String buildLoanQuery() {
        // Read both label values first
        Integer createdBeforeDays = Integer.valueOf(System.Label.Loan_Purge_Created_Before_Days.trim());
        Integer notModifiedDays   = Integer.valueOf(System.Label.Loan_Purge_Not_Modified_Days.trim());

        // Then use them in the query
        return 'SELECT Id, Name, StageName, CreatedDate, LastModifiedDate, DateTimeCreated__c ' +
               'FROM Opportunity ' +
               'WHERE DateTimeCreated__c < LAST_N_DAYS:' + createdBeforeDays + ' ' +
               'AND Sub_Stage__c != \'DO Issued\' ' +
               'AND LastModifiedDate < LAST_N_DAYS:' + notModifiedDays + ' ' +
               'AND RecordType.Name = \'Vehicle Loan\'';
    }
    // ==========================================================

    private static final Integer MAX_ERROR_LINES = 5000;

    /** Lets unit tests pick the loans (test records cannot be made 365 days old / unmodified for 60 days). */
    @TestVisible
    private static Set<Id> testLoanIds;

    private final Boolean dryRun;

    // Stateful totals across all batches
    private Map<String, Integer> foundCount = new Map<String, Integer>();
    private Map<String, Integer> deletedCount = new Map<String, Integer>();
    private Map<String, Integer> failedCount = new Map<String, Integer>();
    private List<String> errorLines = new List<String>();

    /** Deletes. */
    global LoanPurgeBatch() {
        this(false);
    }

    /**
     * @param dryRun true = count only, false = delete
     */
    global LoanPurgeBatch(Boolean dryRun) {
        this.dryRun = dryRun == false;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        System.debug(LoggingLevel.ERROR, '### LoanPurgeBatch start | dryRun=' + dryRun);
        if (Test.isRunningTest() && testLoanIds != null) {
            Set<Id> loanIds = testLoanIds;
            return Database.getQueryLocator('SELECT Id FROM Opportunity WHERE Id IN :loanIds');
        }
        String loanQuery = buildLoanQuery();
        System.debug(LoggingLevel.ERROR, '### Loan query: ' + loanQuery);
        return Database.getQueryLocator(loanQuery);
    }

    global void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        Set<Id> loanIds = new Map<Id, Opportunity>(scope).keySet();

        // 1. Loan approval comments (linked to the loan, or to an approval of the loan)
        process('Loan_Approval_Comments__c', [SELECT Id FROM Loan_Approval_Comments__c
                                              WHERE Loan__c IN :loanIds OR Approval__r.Loan__c IN :loanIds]);
        // 2. Query verifications (linked to the loan, or to an applicant of the loan - the applicant link blocks the delete)
        process('Query_Verification__c', [SELECT Id FROM Query_Verification__c
                                          WHERE Loan_Application__c IN :loanIds OR Applicant__r.Loan__c IN :loanIds]);
        // 3. Approvals
        process('Approval__c', [SELECT Id FROM Approval__c WHERE Loan__c IN :loanIds]);
        // 4. Payouts
        process('Payout__c', [SELECT Id FROM Payout__c WHERE Loan__c IN :loanIds]);
        // 5. Add-on products (linked to the loan, or to an applicant of the loan - the applicant link blocks the delete)
        process('Add_On_Product__c', [SELECT Id FROM Add_On_Product__c
                                      WHERE Loan__c IN :loanIds OR Applicant__r.Loan__c IN :loanIds]);
        // 6. The Loan Applications themselves
        process('Opportunity', [SELECT Id FROM Opportunity WHERE Id IN :loanIds]);
    }

    global void finish(Database.BatchableContext bc) {
        List<String> lines = new List<String>{
            'Loan purge ' + (dryRun ? 'DRY RUN (nothing deleted)' : 'RUN') + ' finished',
            'Object | Found' + (dryRun ? '' : ' | Deleted | Failed')
        };
        for (String objectName : new List<String>{ 'Loan_Approval_Comments__c', 'Query_Verification__c', 'Approval__c',
                                                   'Payout__c', 'Add_On_Product__c', 'Opportunity' }) {
            lines.add(objectName + ' | ' + get(foundCount, objectName)
                      + (dryRun ? '' : ' | ' + get(deletedCount, objectName) + ' | ' + get(failedCount, objectName)));
        }
        for (String line : lines) {
            System.debug(LoggingLevel.ERROR, '### ' + line);
        }
        for (String line : errorLines) {
            System.debug(LoggingLevel.ERROR, '### ERROR ' + line);
        }
    }

    /**
     * @description Counts the records and, when not a dry run, deletes them (partial success) and records errors.
     */
    private void process(String objectName, List<SObject> records) {
        add(foundCount, objectName, records.size());
        if (dryRun || records.isEmpty()) {
            return;
        }
        Database.DeleteResult[] results = Database.delete(records, false);
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                add(deletedCount, objectName, 1);
            } else {
                add(failedCount, objectName, 1);
                if (errorLines.size() < MAX_ERROR_LINES) {
                    Database.Error err = results[i].getErrors()[0];
                    errorLines.add(objectName + ',' + records[i].Id + ',' + err.getStatusCode() + ',' + err.getMessage());
                }
            }
        }
    }

    private static void add(Map<String, Integer> counts, String key, Integer value) {
        counts.put(key, get(counts, key) + value);
    }

    private static Integer get(Map<String, Integer> counts, String key) {
        return counts.containsKey(key) ? counts.get(key) : 0;
    }
}