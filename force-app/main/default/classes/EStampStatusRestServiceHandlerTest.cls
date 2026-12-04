/**
** @author        Sayalee
** @date          07/07/2023
** @description   Test class for EStampStatusRestServiceHandler 
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               		Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni           07/07/2023      UDBTEY-1533      Initial Version
**
*/
@isTest
public class EStampStatusRestServiceHandlerTest {
      /*****************************
      * @description Method to to setup data 
      */
	@testSetup
	public static void testSetup(){
    
    List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        Insert loanapplicant;
        
        List<Document_Master__c> documentMaster = TestDataFactory.createDocumentMasters(1);
        Insert documentMaster;

        List<Document_Checklist__c> documentChecklistRecords = TestDataFactory.createDocumentChecklist(1,loanapplicant[0].Id,documentMaster[0].Id );
        documentChecklistRecords[0].Loan__c = loanApplication[0].Id;
        Insert documentChecklistRecords;
       
    }
    
    /*****************************
    * @description : Testing the Positive Scenario where we are getting correct response and eStamp Status 
    */
    @isTest
    static void testEStampStatusCheck(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c,eStamp_Status__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = documentChecklistRecord.Checklist_Id__c;//Setting up valid Checklist id in Request Body
        documentChecklistRecord.eStamp_Status__c = 'Completed'; //Setting up valid eStamp Status in Request Body
        update documentChecklistRecord;
      
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/estampstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        
         System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
           		EStampStatusRestServiceHandler estampStatusCheck = new EStampStatusRestServiceHandler();
             	estampStatusCheck.execute(request, response, NULL);
             	String responseString = response.responseBody.toString();
             	Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseString);
             	Map<String, Object> responseDataMap = (Map<String, Object>)responseMap.get('data');
             Map<String, Object> requestObj = (Map<String, Object>)responseDataMap.get('request');
             
             	//System.assert(requestObj.get('action') == 'estampstatuscheck','Action should be estampstatuscheck');
                Map<String, Object> responseFieldsMap = (Map<String, Object>)((List<Object>)responseDataMap.get('records'))[0];
                System.assert(responseFieldsMap.get('Checklist_ID__c') == documentChecklistId,'Checklist_ID__c from response should match with Checklist_ID__c of DocumentChecklist Record');
                System.assert(responseFieldsMap.get('eStamp_Status__c') == 'Completed','eStamp_Status__c from response should match with eStamp_Status__c of DocumentChecklist Record');
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Negative Scenario where we are getting exception as Checklist Id is Blank 
    */
    @isTest
    static void testEStampStatusCheckWithBlankChecklistid(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c,eStamp_Status__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = '';  //Setting Blank CheckList Id in Request Body
        documentChecklistRecord.eStamp_Status__c = 'Completed';
        update documentChecklistRecord;
      
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/estampstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        
         System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
             try{ 
                 EStampStatusRestServiceHandler estampStatusCheck = new EStampStatusRestServiceHandler();
             	 estampStatusCheck.execute(request, response, NULL);
             }catch(Exception e){
                 System.assert(e.getMessage() == 'documentChecklistId is required', 'When Checklist_ID__c is Blank, Exception will be thrown');
             }
            
            Test.stopTest();
        }
    }
    
    /*****************************
    * @description : Testing the Negative Scenario where we are getting exception as Document Checklist Record is not found.
    */
    @isTest
    static void testEStampStatusCheckWithInvalidChecklistid(){
        
        Document_Checklist__c documentChecklistRecord = [SELECT Checklist_Id__c,eStamp_Status__c FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1 ];
        String documentChecklistId = 'invalid'; //Setting invalid CheckList Id in Request Body
        documentChecklistRecord.eStamp_Status__c = 'Completed';
        update documentChecklistRecord;
      
        //Setting Up Rest Request
        RestRequest request = new RestRequest();
        request.requestURI = '/action/estampstatuscheck';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');
        String requestBody = '{"documentChecklistId":"'+documentChecklistId+'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        
        
         System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
             try{
                 EStampStatusRestServiceHandler estampStatusCheck = new EStampStatusRestServiceHandler();
             	 estampStatusCheck.execute(request, response, NULL);
             }catch(Exception e){
                 System.assert(e.getMessage() == 'Document checklist record not found','Exception will be thrown when Document Checklist Record is not found');
             }
            
            Test.stopTest();
        }
    }

}