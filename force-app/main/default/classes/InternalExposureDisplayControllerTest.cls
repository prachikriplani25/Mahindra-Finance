/**
* @description       : Testclass for InternalExposureDisplayController
* @author            : Mukund Mundada
* @createdDate       : 14-12-2023
**/
@isTest
public class InternalExposureDisplayControllerTest {
    /**
    * @description : Setup method
    */ 
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        List<Address__c> lstAddress;
        System.runAs(testUser){
            lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            lstAddress[0].Address_Type__c ='Permanent';
            insert lstAddress;
        }
       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c, Branch__c, Sector__c FROM Opportunity LIMIT 1]; 
        objOpportunity.Application_Number__c ='FINAPP0001';
        update objOpportunity;
        List<Applicant__c> applicantsList = new List<Applicant__c>();
        
        Applicant__c primaryApplicant = [Select Id From Applicant__c 
                                      Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];

        List<Applicant__c> appList =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
        appList[0].Applicant_Type__c = 'Applicant';
        appList[0].Father_Name__c = 'Mr. Ramesh Kumar';
        appList[0].Spouse_Name__c = null;
        appList[0].Consider_for_Financial_Eligibility__c = true;
        appList[0].PSL_Category__c = 'Agriculture - With Land Holding';
		appList[0].Agriculture_Category__c= 'Farmer (Own Land)'; // RG : Changed as part of UDBTEY-4111
        appList[0].Landholding__c = 'Above 5 Acre (2 ha)';
        appList[0].Id =primaryApplicant.Id;
        update appList;
        
        Dedupe_Contract_Detail__c exposureDetail= new Dedupe_Contract_Detail__c();
        exposureDetail.Vertical__c='FES';
        exposureDetail.Applicant__c=appList[0].Id;
        insert exposureDetail;
    }
    
    /**
    * @description Test setup for test methods
    **/
    @isTest
    static void testGetWrapperData() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity objOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
           Test.startTest();
            List<InternalExposureDisplayController.ApplicantWrapper> wrapperList = InternalExposureDisplayController.getApplicantDetails(objOpportunity.Id);
            Test.stopTest();
            
            // Verify the results
            System.assert(wrapperList.size()>0 ,'Application Number should not be null');
            
        }       
    }
}