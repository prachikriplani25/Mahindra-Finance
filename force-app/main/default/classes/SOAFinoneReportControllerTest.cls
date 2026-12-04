/**
* @author Gutha Yashwanth
* @date 23/10/2024
* @description Test class for SOAFinoneReportController
*/
@IsTest
public class SOAFinoneReportControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
	/*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Branch__c> branches = TestDataFactory.createBranch(1);
        branches[0].Branch_ID__c = '112233';
        insert branches;
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE Loan__r.Application_Id__c LIKE 'ApplicationId-122%'];
        
        Applicant__c tmpApplicant2 = [SELECT Id, Loan__c FROM Applicant__c WHERE Id = :lstAddress[0].Applicant__c LIMIT 1];
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Id = :tmpApplicant2.Loan__c LIMIT 1];
     
        opprt.DO_Issuance_Date__c = system.today();
        opprt.Branch__c = branches[0].Id;
        update opprt;
        
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterSOAFinone(1);
        insert lstIntMaster;
        
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
    }
    /*******************************************************************************************************
    * @description To test the callFinoneSOAAPI method in the main class
    */
    @IsTest
    public static void testSOAFinoneAPI() {

        Opportunity opprt = [SELECT Id,Branch__r.Branch_ID__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        lstIntgChecklist[0].Loan__c = opprt.Id;
        update lstIntgChecklist[0];
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
      
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"pdfData": "JVBERi0xLjQKJaqrrK0KMSAwIG9iago8PAovQ3JlYXRvciAoQXBhY2hlIEZPUCBWZXJzaW9uIDIuNSkKL1Byb2R1Y2VyIChBcGFjaGUg","errorCode": "","messages": [],"data": null}';
        
              
        // Set up mock
        Test.startTest();
        System.runAs(testUser) {
            // create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            IntegrationUtility.ResponseWrapper response = SOAFinoneReportController.callFinoneSOAAPI(opprt.ID,'0');
            
            Test.stopTest();  
        } 
    }
}