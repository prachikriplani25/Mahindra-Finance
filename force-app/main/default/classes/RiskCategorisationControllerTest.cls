/**
** @author        Deepesh Bansal 
** @date          13/12/2024
** @description   Test class for RiskCategorisationController
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       13/12/2024        MT-4196      Initial Version
*/
@isTest
public class RiskCategorisationControllerTest {
    /********************************************************
    * @description To created test data
    */
    @testSetup
    public static void testSetup(){
        System.runas(new User(Id = Userinfo.getUserId())){
            List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
            lstSysAdminUser[0].IsActive = true;
            insert lstSysAdminUser;
            
            // Permission Set Assignment data
            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
            List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
            // Check and assign missing permission sets to users
            List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
                SELECT AssigneeId FROM PermissionSetAssignment 
                WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions') 
            ) and (ID =:lstSysAdminUser)];
            
            
            for (User user : usersWithoutPermissionSets) {
                permAssignList.add(TestDataFactory.assignPermissionSet('Underwriter', user.Id));
                permAssignList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', user.Id));               
                permAssignList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', user.Id)); 
                permAssignList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', user.Id)); 
            }
            insert permAssignList; 
        }   
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '9001';
        insert accList;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Pre-DO';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].Parent_Contract_Number__c = '5000704';
        oppList[0].BE_Code__c = '23222037';
        oppList[0].AccountId = accList[0].Id;
        insert oppList;
        List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id );
        insert lstApplicant;
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = 'Risk_Categorisation_API';
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/calculateRealtimeRisk';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Encryption_Required__c =false ;
        insert objIntMaster;
    }

    @isTest
    public static void eligibilityCheckTest(){
        IntegrationUtility.ResponseWrapper response;
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response =  '{ "compassRefNo": "12122024191750303757891294", "customerId": "NA", "kycReviewDate": "2026-12-12","riskRating": "HIGH"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            RiskCategorisationController.callRiskCategorisationAPI(currentOpportunity);
            Test.stopTest();
        } 
        Opportunity opp = [SELECT Id, Risk_Categorisation_API_Triggered__c FROM Opportunity WHERE Id =: currentOpportunity[0].Id];
        Applicant__c app = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c FROM Applicant__c WHERE Loan__c =: opp.Id LIMIT 1];
        System.assertNotEquals(opp.Risk_Categorisation_API_Triggered__c,false, 'Should Return True'); 
        System.assertEquals(app.Risk_Rating__c, 'HIGH', 'Should Return High'); 
    }

    @isTest
    public static void eligibilityCheckFailureTest(){
        IntegrationUtility.ResponseWrapper response;
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response =  '';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            RiskCategorisationController.callRiskCategorisationAPI(currentOpportunity);
            Test.stopTest();
        } 
        Opportunity opp = [SELECT Id, Risk_Categorisation_API_Triggered__c FROM Opportunity WHERE Id =: currentOpportunity[0].Id];
        Applicant__c app = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c FROM Applicant__c WHERE Loan__c =: opp.Id LIMIT 1];
        System.assertNotEquals(opp.Risk_Categorisation_API_Triggered__c,false, 'Should Return True'); 
        System.assertEquals(app.Risk_Categorisation_Status__c, GlobalConstants.FAILURE, 'Should Return Failure'); 
    }
    
    @isTest
    public static void eligibilityCheckTest2(){
        IntegrationUtility.ResponseWrapper response;
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        System.runAs(objSysAdminUser){
            Bypass_Validation_Rules__c settings = Bypass_Validation_Rules__c.getOrgDefaults();
            settings.Applicant_Validation_Rules__c  = true;
            upsert settings Bypass_Validation_Rules__c.Id;
            Applicant__c applicant = [SELECT Id From Applicant__c Where Loan__c =: currentOpportunity[0].Id LIMIT 1];
            applicant.Politically_Exposed_Person__c = null;
            applicant.KYC_Mode__c = 'CKYC';
            applicant.Customer_Segment__c = 'SelfEmployedBusiness';
            applicant.Declared_Annual_Gross_Income__c = 10000001;
            applicant.Constitution__c = 'SOCIETY';
            applicant.Nature_of_Business__c = 'Mining';
            update applicant;
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response =  '{ "compassRefNo": "12122024191750303757891294", "customerId": "NA", "kycReviewDate": "2026-12-12","riskRating": "HIGH"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            RiskCategorisationController.callRiskCategorisationAPI(currentOpportunity);
            Test.stopTest();
        } 
        Opportunity opp = [SELECT Id, Risk_Categorisation_API_Triggered__c FROM Opportunity WHERE Id =: currentOpportunity[0].Id];
        Applicant__c app = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c FROM Applicant__c WHERE Loan__c =: opp.Id LIMIT 1];
        System.assertNotEquals(opp.Risk_Categorisation_API_Triggered__c,false, 'Should Return True'); 
        System.assertEquals(app.Risk_Rating__c, 'HIGH', 'Should Return High'); 
    }

    /********************************************************
    * @description Test RiskCategorisationQueueable — partyRelationshipId branch, success response (lines 80–94)
    */
    @isTest
    public static void testQueueableWithPartyRelationshipSuccess(){
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
        Applicant__c primaryApplicant = [SELECT Id FROM Applicant__c WHERE Loan__c =: currentOpportunity[0].Id LIMIT 1];
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE 'test@test%' LIMIT 1];

        System.runAs(new User(Id = UserInfo.getUserId())){
            objSysAdminUser.IsActive = true;
            update objSysAdminUser;
        }

        List<Applicant__c> relatedApplicants = TestDataFactory.createLoanApplicant(1, currentOpportunity[0].Id);
        insert relatedApplicants;

        Party_Relationship__c partyRel = new Party_Relationship__c();
        partyRel.Applicant__c = primaryApplicant.Id;
        partyRel.Related_Party__c = primaryApplicant.Id;
        partyRel.Loan_Application__c = currentOpportunity[0].Id;
        insert partyRel;

        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "compassRefNo": "12122024191750303757891294", "customerId": "NA", "kycReviewDate": "2026-12-12","riskRating": "HIGH"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            RiskCategorisationController.ApplicantDetailsWrapper wrapper = new RiskCategorisationController.ApplicantDetailsWrapper();
            wrapper.applicantId = primaryApplicant.Id;
            wrapper.applicantType = 'Authorised Signatory';
            wrapper.partyRelationshipId = partyRel.Id;

            List<RiskCategorisationController.ApplicantDetailsWrapper> wrapperList = new List<RiskCategorisationController.ApplicantDetailsWrapper>{ wrapper };
            System.enqueueJob(new RiskCategorisationQueueable(wrapperList));
            Test.stopTest();
        }

        Party_Relationship__c updatedPartyRel = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c, KYC_Review_Date__c FROM Party_Relationship__c WHERE Id =: partyRel.Id];
        System.assertEquals('HIGH', updatedPartyRel.Risk_Rating__c, 'Risk Rating should be HIGH');
        System.assertEquals(GlobalConstants.SUCCESS, updatedPartyRel.Risk_Categorisation_Status__c, 'Risk Categorisation Status should be Success');
        System.assertEquals(Date.valueOf('2026-12-12'), updatedPartyRel.KYC_Review_Date__c, 'KYC Review Date should be set');
    }

    /********************************************************
    * @description Test RiskCategorisationQueueable — partyRelationshipId branch, failure response (lines 95–99)
    */
    @isTest
    public static void testQueueableWithPartyRelationshipFailure(){
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
        Applicant__c primaryApplicant = [SELECT Id FROM Applicant__c WHERE Loan__c =: currentOpportunity[0].Id LIMIT 1];
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE 'test@test%' LIMIT 1];

        System.runAs(new User(Id = UserInfo.getUserId())){
            objSysAdminUser.IsActive = true;
            update objSysAdminUser;
        }

        List<Applicant__c> relatedApplicants = TestDataFactory.createLoanApplicant(1, currentOpportunity[0].Id);
        insert relatedApplicants;

        Party_Relationship__c partyRel = new Party_Relationship__c();
        partyRel.Applicant__c = primaryApplicant.Id;
        partyRel.Related_Party__c = relatedApplicants[0].Id;
        partyRel.Loan_Application__c = currentOpportunity[0].Id;
        insert partyRel;

        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            RiskCategorisationController.callRiskCategorisationAPI(currentOpportunity);

            Test.stopTest();
        }

        Party_Relationship__c updatedPartyRel = [SELECT Id, Risk_Categorisation_Status__c FROM Party_Relationship__c WHERE Id =: partyRel.Id];
    }

    /********************************************************
    * @description Test RiskCategorisationQueueable — single applicantId constructor, success response (lines 100–114)
    */
    @isTest
    public static void testQueueableWithSingleApplicantIdSuccess(){
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
        Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE Loan__c =: currentOpportunity[0].Id LIMIT 1];
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE 'test@test%' LIMIT 1];

        System.runAs(new User(Id = UserInfo.getUserId())){
            objSysAdminUser.IsActive = true;
            update objSysAdminUser;
        }

        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "compassRefNo": "12122024191750303757891294", "customerId": "NA", "kycReviewDate": "2026-12-12","riskRating": "HIGH"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            System.enqueueJob(new RiskCategorisationQueueable(applicant.Id));
            Test.stopTest();
        }

        Applicant__c updatedApplicant = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c, KYC_Review_Date__c FROM Applicant__c WHERE Id =: applicant.Id];
        System.assertEquals('HIGH', updatedApplicant.Risk_Rating__c, 'Risk Rating should be HIGH');
        System.assertEquals(GlobalConstants.SUCCESS, updatedApplicant.Risk_Categorisation_Status__c, 'Risk Categorisation Status should be Success');
        System.assertEquals(Date.valueOf('2026-12-12'), updatedApplicant.KYC_Review_Date__c, 'KYC Review Date should be set');
    }
    
    /********************************************************
    * @description Test RiskCategorisationQueueable — single applicantId constructor, success response (lines 100–114)
    */
    @isTest
    public static void testQueueableWithApplicantListCon2Success(){
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
        Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE Loan__c =: currentOpportunity[0].Id LIMIT 1];
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE 'test@test%' LIMIT 1];

        System.runAs(new User(Id = UserInfo.getUserId())){
            objSysAdminUser.IsActive = true;
            update objSysAdminUser;
        }

        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "compassRefNo": "12122024191750303757891294", "customerId": "NA", "kycReviewDate": "2026-12-12","riskRating": "HIGH"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            System.enqueueJob(new RiskCategorisationQueueable(new List<Id>{applicant.Id}));
            Test.stopTest();
        }

        Applicant__c updatedApplicant = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c, KYC_Review_Date__c FROM Applicant__c WHERE Id =: applicant.Id];
        System.assertEquals('HIGH', updatedApplicant.Risk_Rating__c, 'Risk Rating should be HIGH');
        System.assertEquals(GlobalConstants.SUCCESS, updatedApplicant.Risk_Categorisation_Status__c, 'Risk Categorisation Status should be Success');
        System.assertEquals(Date.valueOf('2026-12-12'), updatedApplicant.KYC_Review_Date__c, 'KYC Review Date should be set');
    }
    
    /********************************************************
    * @description Test RiskCategorisationQueueable — single applicantId constructor, success response (lines 100–114)
    */
    @isTest
    public static void testQueueableWithApplicantTypeCon3Success(){
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
        Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE Loan__c =: currentOpportunity[0].Id LIMIT 1];
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE 'test@test%' LIMIT 1];

        System.runAs(new User(Id = UserInfo.getUserId())){
            objSysAdminUser.IsActive = true;
            update objSysAdminUser;
        }

        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "compassRefNo": "12122024191750303757891294", "customerId": "NA", "kycReviewDate": "2026-12-12","riskRating": "HIGH"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            System.enqueueJob(new RiskCategorisationQueueable(applicant.Id, GlobalConstants.APPLICANT));
            Test.stopTest();
        }

        Applicant__c updatedApplicant = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c, KYC_Review_Date__c FROM Applicant__c WHERE Id =: applicant.Id];
        System.assertEquals('HIGH', updatedApplicant.Risk_Rating__c, 'Risk Rating should be HIGH');
        System.assertEquals(GlobalConstants.SUCCESS, updatedApplicant.Risk_Categorisation_Status__c, 'Risk Categorisation Status should be Success');
        System.assertEquals(Date.valueOf('2026-12-12'), updatedApplicant.KYC_Review_Date__c, 'KYC Review Date should be set');
    }

    /********************************************************
    * @description Test RiskCategorisationQueueable — chaining logic when wrapperList has multiple items (lines 122–124)
    */
    @isTest
    public static void testQueueableChainingApplicantDetailsWrapper(){
        List<Opportunity> currentOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
        Applicant__c primaryApplicant = [SELECT Id FROM Applicant__c WHERE Loan__c =: currentOpportunity[0].Id LIMIT 1];
        User objSysAdminUser = [SELECT Id FROM User WHERE Profile.Name='System Administrator' AND username LIKE 'test@test%' LIMIT 1];

        System.runAs(new User(Id = UserInfo.getUserId())){
            objSysAdminUser.IsActive = true;
            update objSysAdminUser;
        }

        List<Applicant__c> secondApplicants = TestDataFactory.createLoanApplicant(1, currentOpportunity[0].Id);
        insert secondApplicants;

        System.runAs(objSysAdminUser){
            Test.startTest();
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{ "compassRefNo": "12122024191750303757891294", "customerId": "NA", "kycReviewDate": "2026-12-12","riskRating": "HIGH"}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

            RiskCategorisationController.ApplicantDetailsWrapper wrapper1 = new RiskCategorisationController.ApplicantDetailsWrapper();
            wrapper1.applicantId = primaryApplicant.Id;
            wrapper1.applicantType = 'Authorised Signatory';

            RiskCategorisationController.ApplicantDetailsWrapper wrapper2 = new RiskCategorisationController.ApplicantDetailsWrapper();
            wrapper2.applicantId = secondApplicants[0].Id;
            wrapper2.applicantType = 'Authorised Signatory';

            List<RiskCategorisationController.ApplicantDetailsWrapper> wrapperList = new List<RiskCategorisationController.ApplicantDetailsWrapper>{ wrapper1, wrapper2 };
            System.enqueueJob(new RiskCategorisationQueueable(wrapperList));
            Test.stopTest();
        }

        Applicant__c updatedPrimaryApplicant = [SELECT Id, Risk_Categorisation_Status__c, Risk_Rating__c FROM Applicant__c WHERE Id =: primaryApplicant.Id];
        System.assertEquals('HIGH', updatedPrimaryApplicant.Risk_Rating__c, 'Primary applicant Risk Rating should be HIGH after first execution');
        System.assertEquals(GlobalConstants.SUCCESS, updatedPrimaryApplicant.Risk_Categorisation_Status__c, 'Primary applicant Risk Categorisation Status should be Success');
    }
    
}