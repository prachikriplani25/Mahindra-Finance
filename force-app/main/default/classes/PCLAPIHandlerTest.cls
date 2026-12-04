/**
* @author Rajat Bhatt
* @date 15/Oct/2024
* @description Test class for PCLAPIHandler
*/
@IsTest
public class PCLAPIHandlerTest {
	/*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterPCLAPI(1);
        insert lstIntMaster;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Parent_Contract_Number__c = '4257866';
        insert oppList;
        
    }
    
    /*******************************************************************************************************
    * @description To test the callPCLAPI method in the main class
    */
    @IsTest
    public static void testAutofinPCLAPI() {
        
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        List<Opportunity> oppList = [SELECT id,BE_Code__c,Parent_Contract_Number__c,WL_Product_Type__c,Contract_Type__c FROM Opportunity Limit 1]; //MT-18857
        oppList[0].Parent_Contract_Number__c = '4257866';
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '[{"responseMessage":null,"accountType":"Parent","closureAmount":"271243","contract_number":"8115399","eligibility":"YES","chargeTypes":[{"chargeDescription":"Instalment Arrear","chargeAmount":"176600"}]},{"responseMessage":null,"accountType":"child","closureAmount":"-58332","contract_number":"9344307","eligibility":"YES","chargeTypes":[]}]';
        
              
        // Set up mock
        Test.startTest();
        System.runAs(testUser) {
            // Create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
           	
            IntegrationUtility.ResponseWrapper response = PCLAPIHandler.callPCLAPI(oppList[0]);
            List<PCLAPIHandler.SinglePCLResponse> pclResponseList = (List<PCLAPIHandler.SinglePCLResponse>) JSON.deserialize((String)response.response, List<PCLAPIHandler.SinglePCLResponse>.class);
            //Decimal netSettlementAmount = pclResponse.response[0].netSettlementAmount;
            
            System.assert(pclResponseList.size() > 0,'PCL Response should have atleast 1 entry');
            Test.stopTest();  
        } 
    }
    
}