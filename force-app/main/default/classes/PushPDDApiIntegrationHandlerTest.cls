/**
 * @author        Abinash Moharana
 * @date          13/08/2026
 * @description   This is a test class for PushPDDApiIntegrationHandler
 * Modification Log:
 * --------------------------------------------------------------------------------------------
 * Developer               Date            Description
 * --------------------------------------------------------------------------------------------
 * Abinash Moharana       13/08/2026      Initial Version
 * Krishna                27/11/2026      MT-18032 - Aligned asset query with handler (VAHAN fields)
 */
@isTest
public class PushPDDApiIntegrationHandlerTest {

    /**
     * @description : Setup method creating a test user and test data within runAs
     */
    @testSetup
    public static void testSetup() {
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        testUser.timezonesidkey  = UserInfo.getTimeZone().getId();
        testUser.isActive = true;
        insert testUser;

        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', testUser.Id));
        insert permissionList;

        System.runAs(testUser) {
            Integration_Master__c intMaster = new Integration_Master__c();
            intMaster.Name = 'PDD_DETAILS_API';
            intMaster.Http_Method__c = 'POST';
            intMaster.End_Point_URL__c = 'callout:APIGee_Credentials_UAT/communication/v1/sendEmail/';
            intMaster.Content_Type__c = 'application/json';
            intMaster.Is_Mocked_Response__c = false;
            intMaster.Active__c = true;
            intMaster.Success_Code__c = 200;
            insert intMaster;

            List<Branch__c> lstBranch = TestDataFactory.createBranch(1);
            insert lstBranch;

            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(10);
            loanApplication[0].Application_Id__c = 'SanctionApplication';
            loanApplication[0].StageName = 'Sanction';
            loanApplication[0].Sub_Stage__c = 'Credit decision';
            loanApplication[0].Credit_Approver__c = UserInfo.getUserId();
            loanApplication[0].Branch__c = lstBranch[0].Id;
            loanApplication[0].Contract_Type__c = 'New'; // Added to ensure map logic is covered
            insert loanApplication;

            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, loanApplication[0].Id);
            applicants[0].Applicant_Type__c = GlobalConstants.APPLICANT;
            applicants[0].Is_Active__c = true;
            insert applicants;

            List<Loan_Asset__c> loanAsset = TestDataFactory.createloanAssetRecords(1);
            loanAsset[0].Loan__c = loanApplication[0].Id;
            loanAsset[0].Engine_No__c = 'ENG99999';
            loanAsset[0].Chassis_No__c = 'CHAS99999';
            loanAsset[0].Registration_No__c = 'OD02XY1234';
            loanAsset[0].Asset_Cost__c = 500000;
            loanAsset[0].Fuel_Type__c = 'Petrol';
            loanAsset[0].Colour__c = 'Red';
            loanAsset[0].Manufacturing_Year__c = '2025';
            loanAsset[0].Number_of_Owners__c = 1;
            //MT-18032 - VAHAN RC details
            loanAsset[0].VAHAN_Registration_Authority__c = 'RTO PUNE';
            insert loanAsset;

            Valuation_Insurance__c valIns = new Valuation_Insurance__c(
                Loan_Asset__c = loanAsset[0].Id,
                Is_Active__c = true,
                Insurance_Company_Name__c = 'Test Insurance Co',
                Policy_End_date__c = Date.today().addYears(1),
                Insurance_Policy_Number__c = 'POL12345ABC'
            );
            insert valIns;
        }
    }

    /**
     * @description : Mock class for HTTP Callout
     */
    public class PDDCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "success", "data": "PDD details pushed successfully"}');
            res.setStatusCode(200);
            return res;
        }
    }

    @isTest
    static void testInitiatePDDDetailsCallout_Success() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];

        System.runAs(sysAdmin) {
            Opportunity testOpp = [SELECT Id FROM Opportunity WHERE Application_Id__c = 'SanctionApplication' LIMIT 1];
            Test.setMock(HttpCalloutMock.class, new PDDCalloutMock());

            Test.startTest();
            PushPDDApiIntegrationHandler handler = new PushPDDApiIntegrationHandler(testOpp.Id);
            IntegrationUtility.ResponseWrapper response = handler.initiatePDDDetailsCallout();
            Test.stopTest();

            System.assertNotEquals(null, response, 'ResponseWrapper should not be null on successful callout.');
        }
    }

    @isTest
    static void testInitiatePDDDetailsCallout_NoRelatedRecords() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];

        System.runAs(sysAdmin) {
            List<Opportunity> emptyOppList = TestDataFactory.createLoanApplication(1);
            insert emptyOppList;

            Test.setMock(HttpCalloutMock.class, new PDDCalloutMock());

            Test.startTest();
            PushPDDApiIntegrationHandler handler = new PushPDDApiIntegrationHandler(emptyOppList[0].Id);

            Boolean exceptionThrown = false;
            try {
                IntegrationUtility.ResponseWrapper response = handler.initiatePDDDetailsCallout();
            } catch (CalloutException e) {
                exceptionThrown = true;
                System.assertEquals('Loan details not available for PDD API callout.', e.getMessage(), 'The exception message should match exactly.');
            }
            Test.stopTest();

            System.assert(exceptionThrown, 'A CalloutException should be thrown when required related records are missing.');
        }
    }

    @isTest
    static void testGenerateRequest_DirectExecution() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];

        System.runAs(sysAdmin) {
            Opportunity testOpp = [SELECT Id, Loan_Account_Number__c, Sector__c, Contract_Type__c, DO_Issuance_Date__c, Application_Id__c, BE_Code__c FROM Opportunity WHERE Application_Id__c = 'SanctionApplication' LIMIT 1];
            Applicant__c testApp = [SELECT Id, Applicant_Full_Name__c FROM Applicant__c LIMIT 1];
            Integration_Master__c intMaster = [SELECT Id, Name FROM Integration_Master__c LIMIT 1];

            // Aligned with PushPDDApiIntegrationHandler.fetchRelatedRecords (incl. MT-18032 VAHAN fields)
            Loan_Asset__c testAsset = [
                SELECT Id, Name, Asset_Cost__c,
                       Engine_No__c, Chassis_No__c, Registration_No__c, Number_of_Owners__c,
                       Fuel_Type__c, Colour__c, Manufacturing_Month_Year__c, Manufacturing_Year__c,
                       Owners_Name_as_per_VAHAN__c,
                       VAHAN_Registration_Authority__c, VAHAN_Registration_Place__c,
                       VAHAN_Registration_Date__c, VAHAN_Registration_Expiry_Date__c,
                       VAHAN_Fitness_Upto__c, VAHAN_Financer_Name__c, VAHAN_Purchase_Date__c,
                       VAHAN_Owner_Father_Name__c, VAHAN_Present_Address__c, VAHAN_Permanent_Address__c,
                       VAHAN_Seating_Capacity__c, VAHAN_Standing_Capacity__c, VAHAN_Cubic_Capacity__c,
                       VAHAN_Wheel_Base__c, VAHAN_No_of_Cylinders__c,
                       VAHAN_Unladen_Weight__c, VAHAN_Gross_Vehicle_Weight__c,
                       VAHAN_RTO__c, VAHAN_State__c, VAHAN_City__c,
                       Variant__r.Name, Variant__r.Variant_Code__c,
                       Variant__r.Asset_Type__c, Variant__r.Manufacturer_Name__c, Variant__r.Variant_Name__c,
                       Variant__r.Body_Type__c,
                       Dealer_Location__r.Dealer_Location_Code__c, Dealer_Broker_Name__r.Name,
                       Dealer_Location__r.Branch__r.Branch_City__c, Dealer_Location__r.Branch__r.Branch_State__c,
                       (SELECT Id, Insuarance_Available__c, Insurance_Company_Name__c, Insurance_CompanyName__c,
                               Policy_End_date__c, Insurance_Policy_Number__c,
                               Insurance_Company__r.Insurance_Company_Name__c, Insurance_Company__r.End_Date__c
                        FROM Valuations_Insurances__r
                        WHERE Is_Active__c = true
                        ORDER BY CreatedDate DESC
                        LIMIT 1)
                FROM Loan_Asset__c
                LIMIT 1
            ];

            PushPDDApiIntegrationHandler handler = new PushPDDApiIntegrationHandler(testOpp.Id);
            List<Object> recordList = new List<Object>{ intMaster, testOpp, testApp, testAsset };

            Test.startTest();
            List<Object> jsonList = handler.generateRequest(recordList);
            List<Object> emptyJsonList = handler.generateRequest(new List<Object>());
            Test.stopTest();

            System.assertNotEquals(null, jsonList, 'JSON list should be successfully generated.');
            System.assertEquals(1, jsonList.size(), 'Generated JSON list should contain exactly one element.');

            String jsonPayload = (String) jsonList[0];
            System.assert(jsonPayload.contains('contractNumber'), 'Payload string must contain the mapped key contractNumber.');
            System.assert(jsonPayload.contains('RTO PUNE'), 'Payload should carry the VAHAN registration authority (MT-18032).');
            System.assertEquals(null, emptyJsonList, 'Empty record list input should safely return null.');
        }
    }
}