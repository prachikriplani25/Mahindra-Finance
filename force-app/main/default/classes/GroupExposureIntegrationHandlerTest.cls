/**
** @author        Snehil Jaiswal
** @date          21/11/2024
** @description   Test class for GroupExposureIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Snehil Jaiswal         21/11/2024       MT-3533         Initial Version
**
*/
@isTest
public class GroupExposureIntegrationHandlerTest {
	/**
    * @description To setup data
    */  
    @testSetup
    public static void testSetup(){
    
    	List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2024';
        loanApplication[0].Sherlock_Customer_ID__c = 'CUST2024';
        loanApplication[0].Sherlock_Case_Id__c = 'CASE2024';
        Insert loanApplication;
       
        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.GROUP_EXPOSURE_API;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/analytics/v1/group_exposure_api';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Active__c = TRUE;
        objIntMaster.Success_Code__c = 200;
        insert objIntMaster;
       
    }
    @isTest
    static void testCallCustomerSearchAPI() {
        List<Opportunity> loanApplication = [Select Id,Loan_Sanction_Date__c,DateTimeCreated__c From Opportunity];
        String opptyId = loanApplication[0].Id;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '[{"current_dpd" : 8, "cluster_id": "678918", "bad_debt_flag": "N","tradeline_level_fields":[{"npa":"N"},{"npa":null}]}]';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        List<Object> dmsRecordList = new List<Object>{};
            
        IntegrationUtility.ResponseWrapper result = GroupExposureIntegrationHandler.getGroupExposure('12345', opptyId);
        
        Test.stopTest();
        
        System.assertNotEquals(null, result);
    }
}