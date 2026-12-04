/**
 * @description       : Test Class for Applicant Service
**/
@IsTest
public class ApplicantServiceTest {
    private static final String APPLICANT_CUSTOMER_EXT_1 = 'CUST-APP-1';
    private static final String APPLICANT_CUSTOMER_EXT_2 = 'CUST-COAPP-1';
    private static final String OTHERS_CUSTOMER_EXT = 'CUST-OTH-1';
    private static final String TEST_APPLICATION_ID_LIKE = 'ApplicationId-122%';
    
    @TestSetup
    static void makeData(){
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        insert loans;
        opportunity loan = loans[0];
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(2, loan.Id);
        applicants[0].Applicant_Type__c = GlobalConstants.APPLICANT;
        applicants[0].External_Customer_Id__c = APPLICANT_CUSTOMER_EXT_1;
        applicants[0].Is_Active__c = true;

        applicants[1].Applicant_Type__c = GlobalConstants.CO_APPLICANT;
        applicants[1].External_Customer_Id__c = APPLICANT_CUSTOMER_EXT_2;
        applicants[1].Is_Active__c = true;
        insert applicants;

        List<Applicant__c> othersApplicant = TestDataFactory.createLoanApplicant(1, loan.Id);
        othersApplicant[0].Applicant_Type__c = GlobalConstants.OTHERS;
        othersApplicant[0].External_Customer_Id__c = OTHERS_CUSTOMER_EXT;
        othersApplicant[0].Is_Active__c = true;
        insert othersApplicant;

        List<Address__c> currentAddress = TestDataFactory.createLoanApplicantAdd(1, applicants[0].Id);
        currentAddress[0].Address_Type__c = GlobalConstants.CURRENT_ADDRESS_TYPE;
        insert currentAddress;

        List<Address__c> businessAddress = TestDataFactory.createLoanApplicantAdd(1, othersApplicant[0].Id);
        businessAddress[0].Address_Type__c = GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE;
        insert businessAddress;

        Document_Master__c docMaster = new Document_Master__c(
            Document_Name__c = 'Loan Agreement',
            Document_Id__c = 'DM-APPLICANT-SVC-001',
            VF_PageName__c = 'TestDoc'
        );
        insert docMaster;

        List<Document_Checklist__c> documentChecklist = TestDataFactory.createDocumentChecklist(1, applicants[0].Id, docMaster.Id);
        documentChecklist[0].Loan__c = loan.Id;
        documentChecklist[0].Esign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        insert documentChecklist;

        Signer_Status__c signerStatus = new Signer_Status__c();
        signerStatus.Applicant__c = applicants[0].Id;
        signerStatus.Document_Checklist__c = documentChecklist[0].Id;
        signerStatus.Signer_Id__c = 'APPLICANT-SVC-SIGNER-001';
        signerStatus.eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        insert signerStatus;

        Party_Relationship__c partyRelationship = new Party_Relationship__c(
            Applicant__c = applicants[1].Id,
            Related_Party__c = othersApplicant[0].Id,
            Type__c = GlobalConstants.AUTHORISED_SIGNATORY,
            Relationship_with_Entity__c = 'DIRECTOR',
            Is_Active__c = true,
            Is_Primary__c = true,
            Loan_Application__c = loan.Id
        );
        insert partyRelationship;
    }

    @isTest
    static void testGetApplicantsByIds() {
        Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE External_Customer_Id__c = :APPLICANT_CUSTOMER_EXT_1 LIMIT 1];

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicants(new Set<Id>{ applicant.Id });
        Test.stopTest();

        System.assertEquals(1, response.size(), 'Expected one applicant by id');
        System.assertEquals(applicant.Id, response[0].Id, 'Returned applicant id should match');
    }

    @isTest
    static void testGetApplicantsWithIncomeDetails() {
        Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE External_Customer_Id__c = :APPLICANT_CUSTOMER_EXT_1 LIMIT 1];

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicantsWithIncomeDetails(new Set<Id>{ applicant.Id });
        Test.stopTest();

        System.assertEquals(1, response.size(), 'Expected one applicant with income details');
        System.assertEquals(applicant.Id, response[0].Id, 'Returned applicant id should match');
    }

    @isTest
    static void testGetApplicantByLoanAndType() {
        Applicant__c applicant = [SELECT Id, Loan__c,Applicant_Full_Name__c FROM Applicant__c WHERE External_Customer_Id__c = :APPLICANT_CUSTOMER_EXT_1 LIMIT 1];

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicant(applicant.Loan__c, GlobalConstants.APPLICANT);
        Test.stopTest();

        System.assert(!response.isEmpty(), 'Expected applicant records for loan and type');
        for (Applicant__c row : response) {
            System.assertEquals(applicant.Applicant_Full_Name__c, row.Applicant_Full_Name__c, 'Only applicant type should be returned');
        }
    }

    @isTest
    static void testGetApplicantsByLoanAndTypes() {
        Opportunity loan = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APPLICATION_ID_LIKE LIMIT 1];
        List<String> applicantTypes = new List<String>{ GlobalConstants.APPLICANT, GlobalConstants.CO_APPLICANT };

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicants(loan.Id, applicantTypes);
        Test.stopTest();

        System.assert(response.size() >= 2, 'Expected applicant and co-applicant records');
    }

    @isTest
    static void testGetApplicantsByIdForSelectiveEsign() {
        Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE External_Customer_Id__c = :APPLICANT_CUSTOMER_EXT_1 LIMIT 1];

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicantsByIdForSelectiveEsign(applicant.Id);
        Test.stopTest();

        System.assertEquals(1, response.size(), 'Expected one selective eSign applicant record');
        System.assertEquals(applicant.Id, response[0].Id, 'Returned applicant id should match');
    }

    @isTest
    static void testGetApplicantsForResendEsign() {
        Document_Checklist__c documentChecklist = [SELECT Id FROM Document_Checklist__c WHERE Loan__r.Application_Id__c LIKE :TEST_APPLICATION_ID_LIKE LIMIT 1];

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicantsForResendEsign(String.valueOf(documentChecklist.Id));
        Test.stopTest();

        System.assertEquals(1, response.size(), 'Expected one applicant for resend eSign');
    }

    @isTest
    static void testGetApplicantLMS() {
        Opportunity loan = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicantLMS(loan.Id);
        Test.stopTest();

        System.assert(response.size() >= 3, 'Expected active applicants for LMS integration');
    }

    @isTest
    static void testGetApplicantsByExternalIds() {
        List<Applicant__c> applicantsWithExternalIds = [
            SELECT Applicant_Id__c
            FROM Applicant__c
            WHERE External_Customer_Id__c IN :new Set<String>{ APPLICANT_CUSTOMER_EXT_1, APPLICANT_CUSTOMER_EXT_2 }
            AND Applicant_Id__c != null
            LIMIT 2
        ];
        Set<String> externalApplicantIds = new Set<String>();
        for (Applicant__c row : applicantsWithExternalIds) {
            externalApplicantIds.add(row.Applicant_Id__c);
        }

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicantsbyExtIds(externalApplicantIds);
        Test.stopTest();

        System.assert(!externalApplicantIds.isEmpty(), 'Test data should have non-null Applicant_Id__c values');
        System.assertEquals(externalApplicantIds.size(), response.size(), 'Expected applicants by Applicant_Id__c');
    }

    @isTest
    static void testGetApplicantsByLoanId() {
        Opportunity loan = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APPLICATION_ID_LIKE LIMIT 1];

        Test.startTest();
        List<Applicant__c> response = ApplicantService.getApplicants(loan.Id);
        Test.stopTest();

        System.assert(response.size() >= 3, 'Expected active applicants by loan id');
    }

    @isTest
    static void testGetApplicantsAndPartyRelationships() {
        Opportunity loan = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APPLICATION_ID_LIKE LIMIT 1];

        Test.startTest();
        Map<String, List<Party_Relationship__c>> response = ApplicantService.getApplicantsAndPartyRelationships(loan.Id);
        Test.stopTest();

        System.assert(response.containsKey(OTHERS_CUSTOMER_EXT), 'Map should contain Others applicant external customer id');
        System.assertEquals(1, response.get(OTHERS_CUSTOMER_EXT).size(), 'Expected one active party relationship');
    }
}