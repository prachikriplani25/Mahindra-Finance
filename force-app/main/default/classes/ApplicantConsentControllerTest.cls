/**
* ----------------------------------------------------------------
* Class Name      : ApplicantConsentControllerTest
* Author          : Ashwin
* Created Date    : Nov 26, 2026
* Last Modified By: Ashwin
* Last Modified On: Nov 26, 2026
* Description     : Test Class for ApplicantConsentController
*
* Change History  :
* Date          | Author | Change
* ----------------------------------------------------------------
* Nov 26, 2026  | Ashwin | Initial version
* ----------------------------------------------------------------
* Story: PL-2191/PL-2184
*/

@isTest
public class ApplicantConsentControllerTest {
    
    /**
* @description To setup test data
*/
    @testSetup
    public static void testSetup() {
        
        User testUser = TestDataFactory.createTestUser(
            'System Administrator',
            'test@mmfsl.com'
        );
        
        testUser.TimeZoneSidKey = UserInfo.getTimeZone().getId();
        testUser.IsActive = true;
        
        Insert as system testUser;
        
        List<PermissionSetAssignment> permissionList =
            new List<PermissionSetAssignment>();
        
        permissionList.add(
            TestDataFactory.assignPermissionSet(
                'All_Objects_Fields_Write_Access',
                testUser.Id
            )
        );
        
        Insert as system permissionList;
        
        System.runAs(testUser) {
            
            List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
            
            loanApplication[0].Application_Id__c = 'APPLOS2026';
            
            Insert as system loanApplication;
            
            Id recordTypeId = Schema.SObjectType.Applicant__c
                .getRecordTypeInfosByDeveloperName()
                .get('FCU_Applicant')
                .getRecordTypeId();
            
            List<Applicant__c> loanApplicant =
                TestDataFactory.createLoanApplicant(
                    1,
                    loanApplication[0].Id
                );
            
            loanApplicant[0].Loan__c = loanApplication[0].Id;
            loanApplicant[0].RecordTypeId = recordTypeId;
            loanApplicant[0].Applicant_Type__c = 'Applicant';
            
            loanApplicant[0].Onboarding_consent__c = true;
            loanApplicant[0].Marketing_Message_C1__c = true;
            loanApplicant[0].Marketing_Message_C2__c = false;
            loanApplicant[0].Marketing_Message_C3__c = true;
            loanApplicant[0].Personal_Data_Consent__c = true;
            
            Insert as system loanApplicant;
        }
    }
    
    /**
* @description To test getConsentMessages method
*/
    @isTest
    static void testGetConsentMessages() {
        
        Test.startTest();
        
        Map<String, String> result = ApplicantConsentController.getConsentMessages();
        System.assertNotEquals(null, result, 'Consent messages should not be null.');
        
        Test.stopTest();
    }
    
    /**
* @description To test getConsentDetails method - Success Scenario
*/
    @isTest
    static void testGetConsentDetails() {
        
        Opportunity loanApplication = [ SELECT Id FROM Opportunity LIMIT 1 ];
        
        Test.startTest();
        
        List<Applicant__c> result = ApplicantConsentController.getConsentDetails( loanApplication.Id );
        System.assertNotEquals(null, result, 'Applicant consent details should not be null.');
        
        
        Test.stopTest();
    }
    
    /**
* @description To test getConsentDetails method - No Applicant Scenario
*/
    @isTest
    static void testGetConsentDetailsNoApplicant() {
        
        Opportunity loanApplication =
            TestDataFactory.createLoanApplication(1)[0];
        
        loanApplication.Application_Id__c = 'APPLOS2027';
        
        Insert as system loanApplication;
        
        Test.startTest();
        
        List<Applicant__c> result =
            ApplicantConsentController.getConsentDetails(
                loanApplication.Id
            );
        System.assertEquals(0, result.size(), 'No applicants should be returned.'); 
        
        Test.stopTest();
    }
}