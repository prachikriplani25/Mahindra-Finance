/**
 * @description Test class for TelePdScreenController.
 * Covers Credit Tele PD eligibility, C1/C2 permissions,
 * questionnaire drafts, submission and remarks history.
 */
@IsTest
public class TelePdScreenControllerTest {

    
    /**
     * @description Creates an Applicant test record with
     * the required loan relationship and customer details.
     * @param loanId Related Opportunity Id.
     * @param applicantType Applicant category.
     * @param applicantName Name for test identification.
     * @return Applicant__c record ready for insertion.
     */
    private static Applicant__c createApplicant(
        Id loanId,
        String applicantType,
        String applicantName
    ) {
        Applicant__c applicant = new Applicant__c(
            Loan__c = loanId,
            Applicant_Type__c = applicantType,
            Entity_Type__c = GlobalConstants.ENTITY_TYPE_INDIVIDUAL,
            Mobile_Number__c = '9999999999',
            Consent_Language_Preference__c = 'English',
            Mode_of_Consent__c = 'Link',
            Constitution__c = 'Indiv',
            Party_Relationship__c  = 'Son'
        );

        if (Applicant__c.Name.getDescribe().isCreateable()) {
            applicant.put('Name', applicantName);
        }

        if (Applicant__c.First_Name__c.getDescribe().isCreateable()) {
            applicant.First_Name__c = 'Tele';
        }

        if (Applicant__c.Last_Name__c.getDescribe().isCreateable()) {
            applicant.Last_Name__c = 'PD Test';
        }

        return applicant;
    }


    /**
     * @description Creates common test records including
     * System Administrator User, permissions, Branch,
     * Opportunity, Loan Asset, Applicant records and
     * an active C1 User Branch Mapping.
     */
    @TestSetup
    static void setupTestData() {

        String username =
            'telepd.' + System.now().getTime() + '@mmfsl.com';

        User testUser = TestDataFactory.createTestUser(
            'System Administrator',
            username
        );

        testUser.Alias = 'tpdc1';
        testUser.TimeZoneSidKey = UserInfo.getTimeZone().getId();
        testUser.IsActive = true;
        testUser.SAP_ID__c = 'TPD001';
        insert testUser;

        List<PermissionSetAssignment> psa =
            new List<PermissionSetAssignment>();

        psa.add(TestDataFactory.assignPermissionSet(
            'CPC_Permissions', testUser.Id
        ));
        psa.add(TestDataFactory.assignPermissionSet(
            'Apex_Metadata_Permission_Set', testUser.Id
        ));
        psa.add(TestDataFactory.assignPermissionSet(
            'All_Objects_Fields_Write_Access', testUser.Id
        ));
        psa.add(TestDataFactory.assignPermissionSet(
            'Admin_Permissions', testUser.Id
        ));
        insert psa;

        System.runAs(testUser) {

            Branch__c testBranch = new Branch__c(
                Name = 'Tele PD Test Branch',
                Branch_State_Code__c = '22',
                Branch_Code__c = 'TPD'
            );
            insert testBranch;

            List<Opportunity> oppList =
                TestDataFactory.createLoanApplication(1);

            oppList[0].Branch__c = testBranch.Id;
            oppList[0].Credit_Approver__c = testUser.Id;
            insert oppList;

            List<Account> dealer =
                TestDataFactory.createAccountRecords(1);

            Database.insert(dealer, AccessLevel.SYSTEM_MODE);

            Dealer_Location__c dealerLocation =
                new Dealer_Location__c(
                    Name = 'DL-TELEPD',
                    Dealer__c = dealer[0].Id,
                    Dealer_Location_Code__c = 'DL-TELEPD',
                    Dealer_Point_Email__c = 'telepd@example.com',
                    Branch__c = testBranch.Id
                );
            insert dealerLocation;

            List<Loan_Asset__c> loanAssetList =
                TestDataFactory.createloanAssetRecords(1);

            loanAssetList[0].Loan__c = oppList[0].Id;
            loanAssetList[0].Dealer_Broker_Name__c = dealer[0].Id;
            loanAssetList[0].Dealer_Location__c = dealerLocation.Id;
            loanAssetList[0].Add_on_Asset_Requirement__c = 'Yes';
            insert loanAssetList;

            update as system new Opportunity(
                Id = oppList[0].Id,
                Loan_Asset__c = loanAssetList[0].Id
            );

            User_Branch_Mapping__c mapping =
                new User_Branch_Mapping__c(
                    User__c = testUser.Id,
                    Branch__c = testBranch.Id,
                    Type__c = GlobalConstants.CREDIT_MANAGER,
                    Role__c = 'C1',
                    Is_Active__c = true
                );
            insert mapping;

            List<Applicant__c> applicants =
                new List<Applicant__c>{
                    createApplicant(
                        oppList[0].Id,
                        'Applicant',
                        'Tele PD Applicant'
                    ),
                    createApplicant(
                        oppList[0].Id,
                        'Co-Applicant',
                        'Tele PD CoApplicant'
                    ),
                    createApplicant(
                        oppList[0].Id,
                        'Guarantor',
                        'Tele PD Guarantor'
                    ),
                    createApplicant(
                        oppList[0].Id,
                        'Reference',
                        'Tele PD Reference'
                    )
                };

            insert as system applicants;
        }
    }

    /**
     * @description Retrieves the test user created in @TestSetup.
     * @return User record for System.runAs execution.
     */
    private static User getTestUser() {
        return [
            SELECT Id, Name, SAP_ID__c
            FROM User
            WHERE Alias = 'tpdc1'
            LIMIT 1
        ];
    }

    /**
     * @description Retrieves an Applicant from common test data.
     * @param applicantType Applicant type to retrieve.
     * @return Matching Applicant test record.
     */
    private static Applicant__c getApplicant(String applicantType) {
        return [
            SELECT Id, Loan__c, Tele_PD_Completed__c
            FROM Applicant__c
            WHERE Applicant_Type__c = :applicantType
            LIMIT 1
        ];
    }

    /**
     * @description Verifies the response for a null
     * Applicant Id and a nonexistent Applicant record.
     */
    @IsTest
    static void testGetScreenDataInvalidApplicant() {

        System.runAs(getTestUser()) {

            Test.startTest();

            TelePdScreenController.ScreenData nullResult =
                TelePdScreenController.getScreenData(null);

            TelePdScreenController.ScreenData missingResult =
                TelePdScreenController.getScreenData(
                    UserInfo.getUserId()
                );

            Test.stopTest();

            System.assertEquals(false, nullResult.isEligible);
            System.assertEquals(false, nullResult.canEdit);
            System.assertNotEquals(null, nullResult.message);

            System.assertEquals(false, missingResult.isEligible);
            System.assertNotEquals(null, missingResult.message);
        }
    }

    /**
     * @description Verifies that an assigned C1 can edit
     * an unsubmitted Tele PD questionnaire and receives
     * the expected Applicant and loan details.
     */
    @IsTest
    static void testAssignedC1ScreenData() {

        System.runAs(getTestUser()) {

            Applicant__c applicant = getApplicant('Applicant');

            Test.startTest();
            TelePdScreenController.ScreenData result =
                TelePdScreenController.getScreenData(applicant.Id);
            Test.stopTest();

            System.assertEquals(true, result.isEligible);
            System.assertEquals(true, result.isCreditUser);
            System.assertEquals(true, result.canEdit);
            System.assertEquals(false, result.isCompleted);
            System.assertEquals(applicant.Loan__c, result.loanId);

            System.assertEquals(10, result.autoValues.size());
            System.assertEquals(12, result.formValues.size());

            System.assert(
                result.autoValues.containsKey('Asset'),
                'Asset field should be available.'
            );

            System.assert(
                result.autoValues.containsKey('Loan Amount'),
                'Loan Amount field should be available.'
            );

            System.assertNotEquals(
                null, result.mobileNumber,
                'Applicant mobile number should be populated.'
            );
        }
    }

    /**
     * @description Verifies eligibility for Co-Applicant
     * and Guarantor records.
     */
    @IsTest
    static void testCoApplicantAndGuarantorEligibility() {

        System.runAs(getTestUser()) {

            Applicant__c coApplicant =
                getApplicant('Co-Applicant');

            Applicant__c guarantor =
                getApplicant('Guarantor');

            Test.startTest();

            TelePdScreenController.ScreenData coResult =
                TelePdScreenController.getScreenData(coApplicant.Id);

            TelePdScreenController.ScreenData guarantorResult =
                TelePdScreenController.getScreenData(guarantor.Id);

            Test.stopTest();

            System.assertEquals(true, coResult.isEligible);
            System.assertEquals(true, guarantorResult.isEligible);
            System.assertEquals(true, coResult.canEdit);
            System.assertEquals(true, guarantorResult.canEdit);
        }
    }

    /**
     * @description Verifies that a Reference Applicant
     * without an Authorised Signatory relationship
     * cannot access Tele PD.
     */
    @IsTest
    static void testIneligibleApplicant() {

        System.runAs(getTestUser()) {

            Applicant__c referenceApplicant =
                getApplicant('Reference');

            Test.startTest();

            TelePdScreenController.ScreenData result =
                TelePdScreenController.getScreenData(
                    referenceApplicant.Id
                );

            Test.stopTest();

            System.assertEquals(false, result.isEligible);
            System.assertEquals(false, result.canEdit);
            System.assertNotEquals(null, result.message);
        }
    }

    /**
     * @description Verifies that a Related Party identified
     * as an active Authorised Signatory can access Tele PD.
     */
    @IsTest
    static void testAuthorisedSignatoryEligibility() {

        System.runAs(getTestUser()) {

            Applicant__c primaryApplicant =
                getApplicant('Applicant');

            Applicant__c signatory =
                getApplicant('Reference');

            Party_Relationship__c relationship =
                new Party_Relationship__c(
                    Applicant__c = primaryApplicant.Id,
                    Related_Party__c = signatory.Id,
                    Loan_Application__c = primaryApplicant.Loan__c,
                    Type__c = GlobalConstants.AUTHORISED_SIGNATORY,
                    Is_Active__c = true
                );

            insert relationship;

            Test.startTest();

            TelePdScreenController.ScreenData result =
                TelePdScreenController.getScreenData(signatory.Id);

            Test.stopTest();

            System.assertEquals(true, result.isEligible);
            System.assertEquals(true, result.isCreditUser);
            System.assertEquals(true, result.canEdit);
        }
    }

    /**
     * @description Verifies that a C2 Credit Underwriter
     * can view Tele PD but cannot edit or submit the form.
     */
    @IsTest
    static void testC2ReadOnlyAccess() {

        System.runAs(getTestUser()) {

            User_Branch_Mapping__c mapping = [
                SELECT Id, Role__c
                FROM User_Branch_Mapping__c
                LIMIT 1
            ];

            mapping.Role__c = 'C2';
            update mapping;

            Applicant__c applicant = getApplicant('Applicant');

            Test.startTest();

            TelePdScreenController.ScreenData result =
                TelePdScreenController.getScreenData(applicant.Id);

            Test.stopTest();

            System.assertEquals(true, result.isEligible);
            System.assertEquals(true, result.isCreditUser);
            System.assertEquals(false, result.canEdit);
        }
    }

    /**
     * @description Verifies that an active C1 whose User Id
     * does not match Opportunity.Credit_Approver__c
     * receives read-only access.
     */
    @IsTest
    static void testC1NotAssignedReadOnly() {

        Id otherUserId = UserInfo.getUserId();

        System.runAs(getTestUser()) {

            Opportunity loan = [
                SELECT Id, Credit_Approver__c
                FROM Opportunity
                LIMIT 1
            ];

            loan.Credit_Approver__c = otherUserId;
            update as system loan;

            Applicant__c applicant = getApplicant('Applicant');

            Test.startTest();

            TelePdScreenController.ScreenData result =
                TelePdScreenController.getScreenData(applicant.Id);

            Test.stopTest();

            System.assertEquals(true, result.isEligible);
            System.assertEquals(true, result.isCreditUser);
            System.assertEquals(false, result.canEdit);
        }
    }

    /**
     * @description Verifies that an inactive User Branch
     * Mapping does not grant Credit UW access.
     */
    @IsTest
    static void testInactiveCreditMapping() {

        System.runAs(getTestUser()) {

            User_Branch_Mapping__c mapping = [
                SELECT Id, Is_Active__c
                FROM User_Branch_Mapping__c
                LIMIT 1
            ];

            mapping.Is_Active__c = false;
            update mapping;

            Applicant__c applicant = getApplicant('Applicant');

            Test.startTest();

            TelePdScreenController.ScreenData result =
                TelePdScreenController.getScreenData(applicant.Id);

            Test.stopTest();

            System.assertEquals(true, result.isEligible);
            System.assertEquals(false, result.isCreditUser);
            System.assertEquals(false, result.canEdit);
        }
    }

    /**
     * @description Verifies saving a draft without completing
     * Tele PD, then submitting it and preventing further edits.
     */
    @IsTest
    static void testSaveDraftAndSubmit() {

        System.runAs(getTestUser()) {

            Applicant__c applicant = getApplicant('Applicant');

            Map<String, String> draftValues =
                new Map<String, String>{
                    'Tele_PD_PD_Type_c__c' => 'TELE PD',
                    'Tele_PD_Done_With__c' => 'Applicant',
                    'Tele_PD_Family_Background__c' =>
                        'Customer family details verified.'
                };

            Test.startTest();

            TelePdScreenController.saveForm(
                applicant.Id, draftValues, false
            );

            Applicant__c savedDraft = [
                SELECT Tele_PD_PD_Type_c__c,
                       Tele_PD_Done_With__c,
                       Tele_PD_Family_Background__c,
                       Tele_PD_Completed__c
                FROM Applicant__c
                WHERE Id = :applicant.Id
            ];

            System.assertEquals(
                'TELE PD', savedDraft.Tele_PD_PD_Type_c__c
            );

            System.assertEquals(
                'Applicant', savedDraft.Tele_PD_Done_With__c
            );

            System.assertEquals(
                false, savedDraft.Tele_PD_Completed__c
            );

            TelePdScreenController.saveForm(
                applicant.Id, draftValues, true
            );

            Applicant__c submitted = [
                SELECT Tele_PD_Completed__c
                FROM Applicant__c
                WHERE Id = :applicant.Id
            ];

            System.assertEquals(
                true, submitted.Tele_PD_Completed__c
            );

            TelePdScreenController.ScreenData result =
                TelePdScreenController.getScreenData(applicant.Id);

            System.assertEquals(true, result.isCompleted);
            System.assertEquals(false, result.canEdit);

            Boolean blocked = false;

            try {
                TelePdScreenController.saveForm(
                    applicant.Id, draftValues, false
                );
            } catch (AuraHandledException e) {
                blocked = true;
            }

            System.assertEquals(
                true, blocked,
                'Submitted Tele PD should not be editable.'
            );

            Test.stopTest();
        }
    }

    /**
     * @description Verifies that blank questionnaire values
     * can be cleared and null form input is supported.
     */
    @IsTest
    static void testSaveBlankAndNullValues() {

        System.runAs(getTestUser()) {

            Applicant__c applicant = getApplicant('Applicant');

            Test.startTest();

            TelePdScreenController.saveForm(
                applicant.Id,
                new Map<String, String>{
                    'Tele_PD_Family_Background__c' => 'Initial details'
                },
                false
            );

            TelePdScreenController.saveForm(
                applicant.Id,
                new Map<String, String>{
                    'Tele_PD_Family_Background__c' => '',
                    'Unrelated_Field__c' => 'Ignored'
                },
                false
            );

            TelePdScreenController.saveForm(
                applicant.Id, null, false
            );

            Test.stopTest();

            Applicant__c updatedApplicant = [
                SELECT Tele_PD_Family_Background__c,
                       Tele_PD_Completed__c
                FROM Applicant__c
                WHERE Id = :applicant.Id
            ];

            System.assertEquals(
                null,
                updatedApplicant.Tele_PD_Family_Background__c
            );

            System.assertEquals(
                false,
                updatedApplicant.Tele_PD_Completed__c
            );
        }
    }

    /**
     * @description Verifies that saving Tele PD without
     * an Applicant Id throws an exception.
     */
    @IsTest
    static void testSaveNullApplicant() {

        System.runAs(getTestUser()) {

            Boolean exceptionThrown = false;

            Test.startTest();

            try {
                TelePdScreenController.saveForm(
                    null,
                    new Map<String, String>(),
                    false
                );
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }

            Test.stopTest();

            System.assertEquals(true, exceptionThrown);
        }
    }

    /**
     * @description Verifies that Tele PD remarks append
     * employee information, SAP code and timestamps,
     * while preserving earlier remarks.
     */
    @IsTest
    static void testAddRemarksHistory() {

        User testUser = getTestUser();

        System.runAs(testUser) {

            Applicant__c applicant = getApplicant('Applicant');

            Test.startTest();

            String firstHistory =
                TelePdScreenController.addRemark(
                    applicant.Id,
                    'Customer contacted successfully.'
                );

            String secondHistory =
                TelePdScreenController.addRemark(
                    applicant.Id,
                    'Additional income details verified.'
                );

            Test.stopTest();

            System.assert(
                firstHistory.contains(
                    'Customer contacted successfully.'
                )
            );

            System.assert(
                secondHistory.contains(
                    'Customer contacted successfully.'
                )
            );

            System.assert(
                secondHistory.contains(
                    'Additional income details verified.'
                )
            );

            System.assert(
                secondHistory.contains('Employee: ' + testUser.Name)
            );

            System.assert(
                secondHistory.contains('SAP Code: TPD001')
            );

            System.assert(
                secondHistory.contains('Remark:')
            );

            Applicant__c updated = [
                SELECT Tele_PD_Remarks_History__c
                FROM Applicant__c
                WHERE Id = :applicant.Id
            ];

            System.assertEquals(
                secondHistory,
                updated.Tele_PD_Remarks_History__c
            );
        }
    }

    /**
     * @description Verifies validation of null Applicant Id,
     * null remarks and whitespace-only remarks.
     */
    @IsTest
    static void testInvalidRemarks() {

        System.runAs(getTestUser()) {

            Applicant__c applicant = getApplicant('Applicant');

            Integer errors = 0;

            Test.startTest();

            try {
                TelePdScreenController.addRemark(null, 'Test');
            } catch (AuraHandledException e) {
                errors++;
            }

            try {
                TelePdScreenController.addRemark(
                    applicant.Id, null
                );
            } catch (AuraHandledException e) {
                errors++;
            }

            try {
                TelePdScreenController.addRemark(
                    applicant.Id, '   '
                );
            } catch (AuraHandledException e) {
                errors++;
            }

            Test.stopTest();

            System.assertEquals(
                3, errors,
                'All invalid remark inputs should be rejected.'
            );
        }
    }

    /**
     * @description Verifies that remarks exceeding the
     * Long Text Area limit are rejected without updating
     * the existing history.
     */
    @IsTest
    static void testRemarksMaximumLength() {

        System.runAs(getTestUser()) {

            Applicant__c applicant = getApplicant('Applicant');

            String segment = '0123456789012345678901234567890123456789';
            String longRemark = '';

            for (Integer i = 0; i < 825; i++) {
                longRemark += segment;
            }

            Boolean exceptionThrown = false;

            Test.startTest();

            try {
                TelePdScreenController.addRemark(
                    applicant.Id, longRemark
                );
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }

            Test.stopTest();

            System.assertEquals(
                true, exceptionThrown,
                'Remarks longer than field limit should fail.'
            );
        }
    }
}