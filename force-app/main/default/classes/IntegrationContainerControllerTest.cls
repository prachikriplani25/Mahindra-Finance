/**========================================================================================
* Name: IntegrationContainerControllerTest
* @description : Test class for IntegrationContainerController
* Created Date: [19/05/2023]
===========================================================================================*/
@isTest
public with sharing class IntegrationContainerControllerTest {

    @testSetup
    static void createTestData(){
        List<Opportunity> loans = TestDataFactory.createLoanApplication(2);
        loans[0].StageName = 'Login';
        loans[0].Sub_Stage__c = 'Consent Received';
        Insert loans;
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(2,loans[0].Id);
        applicants.addAll(TestDataFactory.createLoanApplicant(1,loans[1].Id));
        Insert applicants;
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterGetDMS(1);
        insert lstIntMaster;
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(2, lstIntMaster[0].Id);
        lstIntchecklist[0].Loan__c = loans[0].Id;
        lstIntchecklist[1].Loan__c = loans[0].Id;
        lstIntchecklist[0].Applicant__c = applicants[0].Id;
        lstIntchecklist[1].Applicant__c = applicants[0].Id;
        insert lstIntchecklist;
        
    }

    /**
     * @description This method tests all method for opportunity
     */
    @isTest
    static void fetchIntegrationStatusDetailsTest(){
        
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        Integration_Checklist__c status = [SELECT Id, Status__c FROM Integration_Checklist__c where Loan__c != null LIMIT 1];
		List<String> recordIdList = new  List<String>();
        recordIdList.add(opp.Id);
         System.runas(new User(id = UserInfo.getUserId())){
        Test.startTest();
       	Map<String, List<Integration_Checklist__c>> result = IntegrationContainerController.fetchIntegrationStatusDetails(recordIdList,'Opportunity');
        Integration_Checklist__c result2 = IntegrationContainerController.fetchIntegrationStatusRecord(status.id);
        IntegrationContainerController.ResponseWrapper result3 = IntegrationContainerController.fetchIntegrationStatusRecords(opp.Id,'Opportunity');
        Test.stopTest();
        
        System.assertNotEquals(0, result.size());
        System.assertNotEquals(null, result2);
        System.assertNotEquals(null, result3);
              }
    }
    
    /**
     * @description This method tests all method for opportunity
     */
    @isTest
    static void fetchIntegrationStatusDetailsTestWithoutCheckList(){
        
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        List<Integration_Checklist__c> statuses = [SELECT Id, Status__c FROM Integration_Checklist__c where Loan__c != null];
		List<String> recordIdList = new  List<String>();
        recordIdList.add(opp.Id);
         System.runas(new User(id = UserInfo.getUserId())){
        Test.startTest();
       	Map<String, List<Integration_Checklist__c>> result = IntegrationContainerController.fetchIntegrationStatusDetails(recordIdList,'Opportunity');
        Integration_Checklist__c result2 = IntegrationContainerController.fetchIntegrationStatusRecord(statuses[0].id);
        Delete statuses;
        IntegrationContainerController.ResponseWrapper result3 = IntegrationContainerController.fetchIntegrationStatusRecords(opp.Id,'Opportunity');
        Test.stopTest();
       
        System.assertNotEquals(0, result.size());
        System.assertNotEquals(null, result2);
        System.assertNotEquals(null, result3);
               }
    }
    
    /**
     * @description This method tests all method for applicant
     */
    @isTest
    static void fetchIntegrationStatusDetailsTest1(){
        Applicant__c app = [SELECT Id FROM Applicant__c LIMIT 1];
        Integration_Checklist__c status = [SELECT Id, Status__c FROM Integration_Checklist__c where Applicant__c != null LIMIT 1];
		List<String> recordIdList = new  List<String>();
        recordIdList.add(app.Id);
         System.runas(new User(id = UserInfo.getUserId())){
        Test.startTest();
        Map<String, List<Integration_Checklist__c>> result = IntegrationContainerController.fetchIntegrationStatusDetails(recordIdList,'Applicant__c');
        IntegrationContainerController.ResponseWrapper result2 = IntegrationContainerController.fetchIntegrationStatusRecords(app.Id,'Applicant__c');
        Test.stopTest();
    	System.assertNotEquals(0, result.size());
        System.assertNotEquals(null, result2);
         }
    }  
}