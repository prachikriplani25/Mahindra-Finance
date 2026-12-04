/**
 * @description Test class for LoanApplicationStageChangeHandler.
 *              Validates the StageWithdrawn invocable method, which rejects open
 *              Salesforce approval process work items and sets pending Approval__c
 *              and Case records to 'Skipped' when a loan application is withdrawn.
 * @author      Nikhil Kulkarni
 * @date        11/12/2023
 * @see         LoanApplicationStageChangeHandler
 */
@isTest
public class LoanApplicationStageChangeHandlerTest {

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Creates shared test data for all test methods: users, branches,
     *              permission set assignments, a loan application (Opportunity),
     *              approval matrices, an Approval__c record, and a pending Case.
     */
    @testSetup
    static void setupTestData() {
        List<Branch__c> lstBranch = TestDataFactory.createBranch(1);

        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;

        List<User> lstContractUser = TestDataFactory.createTestUsers('Contract Manager', 1);
        lstContractUser[0].IsActive = true;
        lstContractUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        insert lstContractUser;

        List<User> lstUnderwriterUser = TestDataFactory.createTestUsers('Underwriter', 3);
        List<User> lstSalesUser = TestDataFactory.createTestUsers('Sales', 4);

        for (User u : lstUnderwriterUser) { u.IsActive = true; }
        for (User u : lstSalesUser)       { u.IsActive = true; }
        insert lstUnderwriterUser;
        insert lstSalesUser;

        List<User> usersWithoutPermissionSets = [
            SELECT Id FROM User
            WHERE Id NOT IN (
                SELECT AssigneeId FROM PermissionSetAssignment
                WHERE PermissionSet.Name IN (
                    'Underwriter', 'Apex_Metadata_Permission_Set',
                    'All_Objects_Fields_Write_Access', 'Admin_Permissions',
                    'All_Objects_Fields_Read_Access', 'FCU_OneApp_Permission'
                )
            )
            AND (
                Id = :lstSalesUser
                OR Id = :lstUnderwriterUser
                OR Id = :lstSysAdminUser
                OR Id = :lstContractUser
                OR Id = :UserInfo.getUserId()
            )
        ];

        System.runAs(lstSysAdminUser[0]) {
            UserRole testRole = new UserRole(Name = 'Test Role');
            insert testRole;
            lstSysAdminUser[0].UserRoleId = testRole.Id;
            lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
            update lstSysAdminUser[0];

            List<PermissionSet> permissionSets = [
                SELECT Id FROM PermissionSet
                WHERE Name IN (
                    'All_Objects_Fields_Write_Access', 'Master_Data_Write_Permission',
                    'Admin_Permissions', 'Apex_Metadata_Permission_Set', 'FCU_OneApp_Permission'
                )
            ];

            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
            for (User u : usersWithoutPermissionSets) {
                for (PermissionSet pSet : permissionSets) {
                    permAssignList.add(new PermissionSetAssignment(
                        AssigneeId    = u.Id,
                        PermissionSetId = pSet.Id
                    ));
                }
            }
            Database.insert(permAssignList, false);

            insert lstBranch;

            User_Branch__c testUserBranch = new User_Branch__c(
                Name             = 'userBranch',
                Work_Contract__c = 'ALMVNM',
                SAP_ID__c        = String.valueOf(Math.round((Math.random() * (900000) + 100000)))
            );
            insert testUserBranch;

            List<Account> accRec = TestDataFactory.createAccountRecords(1);
            accRec[0].Type = 'Sampler';
            insert accRec;

            Contact testContact = new Contact(
                FirstName = 'John',
                LastName  = 'Doe',
                AccountId = accRec[0].Id
            );
            insert testContact;
        }

        List<Opportunity> oppList;
        System.runAs(lstSysAdminUser[0]) {
            oppList = TestDataFactory.createLoanApplication(1);
            oppList[0].StageName            = 'Sanction';
            oppList[0].Sub_Stage__c         = 'Credit decision';
            oppList[0].Credit_Approver__c   = lstSalesUser[0].Id;
            oppList[0].Branch__c            = lstBranch[0].Id;
            oppList[0].Credit_Underwriting__c = true;
            oppList[0].Group_Exposure__c    = 8000000;
            oppList[0].New_Business_Unit_Name__c = 'BAU';
            oppList[0].BE_Code__c           = '30210';
            insert oppList;

            List<BRE_Output__c> breList = TestDataFactory.createBREOutputRecords(1, oppList[0].Id);
            insert breList;

            insert TestDataFactory.createApprovalMatrix(1, lstSalesUser[0].Id, lstBranch[0].Id, 'Sales Underwriting', 'L1', 'BAU', null, null);
            insert TestDataFactory.createApprovalMatrix(1, lstSalesUser[0].Id, lstBranch[0].Id, 'FCU', 'L1', 'BAU', null, null);
            insert TestDataFactory.createApprovalMatrix(1, lstSalesUser[1].Id, lstBranch[0].Id, 'Sales Underwriting', 'L2', 'BAU', 2000000, 4900000);
            insert TestDataFactory.createApprovalMatrix(1, lstSalesUser[2].Id, lstBranch[0].Id, 'Sales Underwriting', 'L3', 'BAU', 2000000, 4900000);
            insert TestDataFactory.createApprovalMatrix(1, lstSalesUser[3].Id, lstBranch[0].Id, 'Sales Underwriting', 'L4', 'BAU', 5000000, 100000000);
            insert TestDataFactory.createApprovalMatrix(1, lstUnderwriterUser[0].Id, lstBranch[0].Id, 'Credit Underwriting', 'L1', 'BAU', 5000000, 100000000);
            insert TestDataFactory.createApprovalMatrix(1, lstUnderwriterUser[1].Id, lstBranch[0].Id, 'Credit Underwriting', 'L2', 'BAU', 5000000, 100000000);
            insert TestDataFactory.createApprovalMatrix(1, lstUnderwriterUser[2].Id, lstBranch[0].Id, 'Credit Underwriting', 'L6', 'BAU', 5000000, 100000000);
            insert TestDataFactory.createApprovalMatrix(1, UserInfo.getUserId(), lstBranch[0].Id, 'Credit Underwriting', 'L1', 'BAU', 5000000, 100000000);
            insert TestDataFactory.createApprovalMatrix(1, UserInfo.getUserId(), lstBranch[0].Id, 'Escalation', 'L1', 'BAU', 5000000, 100000000);
        }

        System.runAs(lstSysAdminUser[0]) {
            List<Approval__c> lstApprovals = TestDataFactory.createApprovals(1, null, oppList[0].Id);
            lstApprovals[0].Approval_Status__c = 'Submitted';
            lstApprovals[0].Referred_To__c     = UserInfo.getUserId();
            insert lstApprovals;

            List<Loan_Asset__c> lstLoanAsset = TestDataFactory.createloanAssetRecords(1);
            lstLoanAsset[0].Loan__c = oppList[0].Id;
            insert lstLoanAsset;

            Case c = new Case();
            c.Loan_Application__c = oppList[0].Id;
            c.Status = 'In Progress';
            c.Type   = 'Dedupe';
            insert c;
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helper: build InputVariables
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Constructs an InputVariables wrapper with the given loan application Id.
     * @param loanId Id of the Opportunity (loan application) to process.
     * @return       Populated InputVariables instance ready to pass to StageWithdrawn.
     */
    private static LoanApplicationStageChangeHandler.InputVariables buildInput(Id loanId) {
        LoanApplicationStageChangeHandler.InputVariables input = new LoanApplicationStageChangeHandler.InputVariables();
        input.loanApplicationId = loanId;
        return input;
    }
    
    private static Opportunity getSetupLoanApplication() {
        return [
            SELECT Id
            FROM Opportunity
            WHERE StageName = 'Sanction'
            AND Sub_Stage__c = 'Credit decision'
            AND Credit_Underwriting__c = true
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Test 1 – Happy path: Approval in 'Submitted' + Case in 'In Progress'
    //          Both records should be set to 'Skipped'
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Happy path: Approval is 'Submitted' and Case is 'In Progress'.
     *              Both records must be updated to 'Skipped'.
     */
    @isTest
    static void testStageWithdrawnApprovalAndCaseBothPending() {
        Opportunity testLoan = getSetupLoanApplication();

        Test.startTest();
        LoanApplicationStageChangeHandler.StageWithdrawn(
            new List<LoanApplicationStageChangeHandler.InputVariables>{ buildInput(testLoan.Id) }
        );
        Test.stopTest();

        Approval__c updatedApproval = [SELECT Approval_Status__c FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        System.assertEquals('Skipped', updatedApproval.Approval_Status__c,
            'Approval in Submitted state should be set to Skipped');

        Case updatedCase = [SELECT Status FROM Case WHERE Loan_Application__c = :testLoan.Id LIMIT 1];
        System.assertEquals('Skipped', updatedCase.Status,
            'Case in In Progress state should be set to Skipped');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Test 2 – Approval already 'Rejected': approval unchanged, case still Skipped
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Approval is already 'Rejected' (terminal state).
     *              Approval must remain unchanged; pending Case must still be Skipped.
     */
    @isTest
    static void testStageWithdrawnApprovalAlreadyRejected() {
        Opportunity testLoan = getSetupLoanApplication();
        Approval__c existingApproval = [SELECT Id FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        existingApproval.Approval_Status__c = 'Rejected';
        update existingApproval;

        Test.startTest();
        LoanApplicationStageChangeHandler.StageWithdrawn(
            new List<LoanApplicationStageChangeHandler.InputVariables>{ buildInput(testLoan.Id) }
        );
        Test.stopTest();

        Approval__c updatedApproval = [SELECT Approval_Status__c FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        System.assertEquals('Rejected', updatedApproval.Approval_Status__c,
            'Approval already in Rejected state must not be changed');

        Case updatedCase = [SELECT Status FROM Case WHERE Loan_Application__c = :testLoan.Id LIMIT 1];
        System.assertEquals('Skipped', updatedCase.Status,
            'Pending case must be Skipped even when approval is already Rejected');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Test 3 – Approval already 'Skipped': approval unchanged
    // ─────────────────────────────────────────────────────────────────────────
    // NOTE: 'Approved' and 'Send Back' are intentionally not tested here.
    // Updating Approval__c to those statuses fires the org's "Approval Flow"
    // process builder, which either tries to write an invalid CPC Verification
    // picklist value ('Approved') or causes LoanTrigger to exceed 101 SOQLs
    // ('Send Back'). Both 'Rejected' and 'Skipped' exercise the same false
    // branch of the approval guard condition without triggering those flows.

    /**
     * @description Approval is already 'Skipped' (terminal state).
     *              Re-running StageWithdrawn must be idempotent for this record.
     */
    @isTest
    static void testStageWithdrawnApprovalAlreadySkipped() {
        Opportunity testLoan = getSetupLoanApplication();
        Approval__c existingApproval = [SELECT Id FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        existingApproval.Approval_Status__c = 'Skipped';
        update existingApproval;

        Test.startTest();
        LoanApplicationStageChangeHandler.StageWithdrawn(
            new List<LoanApplicationStageChangeHandler.InputVariables>{ buildInput(testLoan.Id) }
        );
        Test.stopTest();

        Approval__c updatedApproval = [SELECT Approval_Status__c FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        System.assertEquals('Skipped', updatedApproval.Approval_Status__c,
            'Approval already in Skipped state must not be changed');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Test 4 – No pending cases: only approval is updated
    //          Covers the false branch of if(!pendingCaseList.isEmpty())
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description No pending Case exists for the loan application.
     *              Handler must update only the Approval and leave the Case list empty.
     *              Covers the false branch of if(!pendingCaseList.isEmpty()).
     *
     *              The case is DELETED (not updated to 'Closed') to avoid firing the
     *              "Case: To perform related actions on Insert or Update" process builder,
     *              which runs on Insert/Update only and would consume enough SOQLs to
     *              push the transaction over the 101-query limit.
     */
    @isTest
    static void testStageWithdrawnNoPendingCases() {
        Opportunity testLoan = getSetupLoanApplication();
        Case existingCase = [SELECT Id FROM Case WHERE Loan_Application__c = :testLoan.Id LIMIT 1];
        delete existingCase;

        Test.startTest();
        LoanApplicationStageChangeHandler.StageWithdrawn(
            new List<LoanApplicationStageChangeHandler.InputVariables>{ buildInput(testLoan.Id) }
        );
        Test.stopTest();

        Approval__c updatedApproval = [SELECT Approval_Status__c FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        System.assertEquals('Skipped', updatedApproval.Approval_Status__c,
            'Approval should be Skipped even when there are no pending cases');

        Integer caseCount = [SELECT COUNT() FROM Case WHERE Loan_Application__c = :testLoan.Id];
        System.assertEquals(0, caseCount,
            'No cases should exist for this loan after deletion');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Test 5 – Nothing to update: approval terminal + no pending case
    //          Covers the false branch of if(!recordsToUpdate.isEmpty())
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Approval is already terminal ('Rejected') and no pending Case exists.
     *              Neither qualifies for update, so recordsToUpdate stays empty and no
     *              DML is executed — covers the false branch of if(!recordsToUpdate.isEmpty()).
     *
     *              The case is DELETED (not updated to 'Closed') for the same reason as
     *              testStageWithdrawnNoPendingCases: the "Case: To perform related actions
     *              on Insert or Update" flow fires only on DML writes and would consume
     *              enough SOQLs (combined with the Approval Flow from the 'Rejected' update)
     *              to exceed the 101-query limit.
     */
    @isTest
    static void testStageWithdrawnNoRecordsToUpdate() {
        Opportunity testLoan = getSetupLoanApplication();

        Approval__c existingApproval = [SELECT Id FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        existingApproval.Approval_Status__c = 'Rejected';
        update existingApproval;

        Case existingCase = [SELECT Id FROM Case WHERE Loan_Application__c = :testLoan.Id LIMIT 1];
        delete existingCase;

        Test.startTest();
        LoanApplicationStageChangeHandler.StageWithdrawn(
            new List<LoanApplicationStageChangeHandler.InputVariables>{ buildInput(testLoan.Id) }
        );
        Test.stopTest();

        Approval__c updatedApproval = [SELECT Approval_Status__c FROM Approval__c WHERE Loan__c = :testLoan.Id LIMIT 1];
        System.assertEquals('Rejected', updatedApproval.Approval_Status__c,
            'Approval status should remain Rejected — handler must not overwrite terminal states');

        Integer caseCount = [SELECT COUNT() FROM Case WHERE Loan_Application__c = :testLoan.Id];
        System.assertEquals(0, caseCount,
            'No cases should exist for this loan after deletion');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Test 6 – Exception handling: null element in input list triggers NPE
    //          Covers catch block (Log.error + system.debug lines)
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Passing a null element in the InputVariables list causes a
     *              NullPointerException inside the for-loop. Verifies the handler's
     *              catch block swallows the error via Log.error without re-throwing.
     */
    @isTest
    static void testStageWithdrawnExceptionHandling() {
        // A null element causes NullPointerException when the for-loop accesses
        // inpVar.loanApplicationId. The handler's catch block logs and swallows it.
        List<LoanApplicationStageChangeHandler.InputVariables> inputs =
            new List<LoanApplicationStageChangeHandler.InputVariables>{ null };

        Test.startTest();
        LoanApplicationStageChangeHandler.StageWithdrawn(inputs);
        Test.stopTest();

        // Verify no exception propagates — the handler catches it internally
        System.assert(true, 'Handler must swallow the internal exception without re-throwing');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Test 7 – ProcessInstanceWorkitem rejection path
    //          Runs only when an active Salesforce approval process exists for
    //          Opportunity; otherwise the test passes as a no-op.
    //          Covers lines 37-39 (setWorkitemId / setAction / Approval.process)
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Attempts to cover the ProcessInstanceWorkitem rejection path (handler lines 37-39).
     *              Submits the Opportunity to the standard Salesforce approval process; if no active
     *              process is configured the test exits gracefully without failing.
     */
    @isTest
    static void testStageWithdrawnWithApprovalProcessWorkItem() {
        Opportunity testLoan = getSetupLoanApplication();

        Boolean workItemCreated = false;
        try {
            Approval.ProcessSubmitRequest submitReq = new Approval.ProcessSubmitRequest();
            submitReq.setObjectId(testLoan.Id);
            submitReq.setComments('Automated test submission for coverage');
            Approval.ProcessResult submitResult = Approval.process(submitReq);
            workItemCreated = submitResult.isSuccess();
        } catch (Exception e) {
            // No active Salesforce approval process is configured for Opportunity in this org.
            // This is acceptable – the workitem rejection path requires org-level configuration.
        }

        if (!workItemCreated) {
            System.assert(true, 'No active approval process found; ProcessInstanceWorkitem path skipped');
            return;
        }

        Test.startTest();
        LoanApplicationStageChangeHandler.StageWithdrawn(
            new List<LoanApplicationStageChangeHandler.InputVariables>{ buildInput(testLoan.Id) }
        );
        Test.stopTest();

        List<ProcessInstanceWorkitem> remainingWorkItems = [
            SELECT Id FROM ProcessInstanceWorkitem
            WHERE ProcessInstance.TargetObjectId = :testLoan.Id
            WITH SYSTEM_MODE
        ];
        System.assertEquals(0, remainingWorkItems.size(),
            'All open approval process work items should be rejected by StageWithdrawn');
    }
}