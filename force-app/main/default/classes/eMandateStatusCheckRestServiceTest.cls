/**
* @name eMandateStatusCheckRestServiceTest
* @description: The handler class to test eMandateStatusCheckRestServiceHandler
* @date [25/09/2023]
*/
@isTest
public class eMandateStatusCheckRestServiceTest {

    /**
    * @description Test Data Setup
    */ 
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY ];
        Opportunity opprt = [SELECT Id From Opportunity LIMIT 1];
        
		List<Banking_Detail__c> bankingDetails = TestDataFactory.createBankingDetail(1, objApplicant.Id);
        bankingDetails[0].Applicant__c = objApplicant.Id;
        bankingDetails[0].Mandate_Status__c = 'Started';
        insert bankingDetails;
    }

    /*******************************************************************************************************
	* @description To test the status check
	*/
    @IsTest
    public static void testStatusCheck() {
        
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c  WHERE CreatedDate = TODAY LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c LIMIT 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"applicantId": "'+applicant.Applicant_Id__c+'","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(200, RestContext.response.statusCode,'status code should be 200');  
        }
    }
    
    /*******************************************************************************************************
	* @description To test the status check
	*/
    @IsTest
    public static void testStatusCheckNegative() {
        
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c  WHERE CreatedDate = TODAY LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c LIMIT 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statusCode,'status code should be 400');  
        }
    }
    
    /*******************************************************************************************************
	* @description To test the status chec. for invalid id 
	*/
    @IsTest
    public static void testStatusCheckNegative2() {
        
        Applicant__c applicant = [SELECT Id, Applicant_Id__c FROM Applicant__c  WHERE CreatedDate = TODAY LIMIT 1];
        Banking_Detail__c bankingDetail = [SELECT Id, Banking_Detail_Id__c FROM Banking_Detail__c LIMIT 1];
        
        RestRequest request = new RestRequest();
        request.requestURI = '/action/enachstatuscheck';
        request.httpMethod = 'PUT';
        request.requestBody = Blob.valueOf('{"applicantId": "'+applicant.Applicant_Id__c+'233","bankDetailId": "'+bankingDetail.Banking_Detail_Id__c+'"}');
        RestContext.request = request;
        
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.doPost();
            Test.stopTest();
            System.assertEquals(400, RestContext.response.statusCode,'status code should be 400');  
        }
    }
}