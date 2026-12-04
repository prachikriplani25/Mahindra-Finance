/**========================================================================================
* @author : FIReportControllerTest
* @description Test Class for FIReportController
* Created Date: [08/11/2023]
* Created By: Yogesh Aidasani 
===========================================================================================*/
@IsTest
public class FIReportControllerTest {

    /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        // Create test data
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        List<Address__c> lstAddress;
        System.runAs(testUser){
            lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            lstAddress[0].Address_Type__c ='Permanent';
            insert lstAddress;
        }
       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c, Branch__c, Sector__c FROM Opportunity Where createddate = today LIMIT 1]; 
        objOpportunity.Application_Number__c ='FINAPP0001';
        update objOpportunity;
        List<Applicant__c> applicantsList = new List<Applicant__c>();
        
        Applicant__c primaryApplicant = [Select Id From Applicant__c 
                                      Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' and createddate = today Limit 1];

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
        
        //applicantsList.add(appList[0]);
        
        Query_Verification__c qv = TestDataFactory.createQueryVerification(lstAddress[0].Id, appList[0].Id);
        insert qv;
        
        List<Document_Master__c> lstDocCheckMasters = TestDataFactory.createDocumentMasters(1);
        insert lstDocCheckMasters;
        
        List<Document_Checklist__c> documentCheckLists = TestDataFactory.createDocumentChecklistWithQueryVerification(1,qv.Id,lstDocCheckMasters[0].Id);
        documentCheckLists[0].Loan__c = objOpportunity.Id;
        insert documentCheckLists;
        Deviations_Conditions__c devConRecord = new Deviations_Conditions__c();
        devConRecord.Loan__c = objOpportunity.id;
        devConRecord.Applicant__c = appList[0].Id;
        devConRecord.Type_of_Deviation__c = 'CPV_GEO_TAG';
        insert devConRecord;

    }
    
    /**
    * @description Test setup for test methods
    **/
    @isTest
    static void testGetWrapperData() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' and createddate = today Limit 1];
        System.runAs(testUser){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity Where createddate = today LIMIT 1];
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            
            // Call the method to be tested
            Test.startTest();
            List<FIReportController.ApplicantWrapper> wrapperList = FIReportController.getApplicantDetails(objOpportunity.Id);
            Test.stopTest();
            
            // Verify the results
            System.debug('wrapper'+ JSON.serialize(wrapperList));
            System.assert(wrapperList.size()>0 ,'Application Number should not be null');
            
        }       
    }

    /**
    * @description To test verityFIReportDetailsExists
    **/
    @isTest
    static void testverityFIReportDetailsExists() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' and createddate = today Limit 1];
        System.runAs(testUser){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity Where createddate = today LIMIT 1];
            // Call the method to be tested
            Test.startTest();
            List<String> result = FIReportController.verityFIReportDetailsExists(objOpportunity.Id);
            Test.stopTest();
            Assert.isTrue(result.size() == 0 ,'result should be blank');
        }       
    }
    
     /**
    * @description To test verityFIReportDetailsExists
    **/
    @isTest
    static void testverityFIReportDetailsExistsNegative() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' and createddate = today Limit 1];
        System.runAs(testUser){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity Where createddate = today LIMIT 1];
            
            Query_Verification__c qv = [SELECT Id From Query_Verification__c Where createddate = today  LIMIT 1];
            qv.Address__c = null;
            update qv;
            
            // Call the method to be tested
            Test.startTest();
            List<String> result = FIReportController.verityFIReportDetailsExists(objOpportunity.Id);
            Test.stopTest();
            Assert.isTrue(result.size() > 0 ,'result should not be blank');
        }       
    }
}