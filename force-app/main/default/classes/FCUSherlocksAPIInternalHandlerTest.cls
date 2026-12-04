/**
** @author        Kavithanbabu
** @date          23/04/2024
** @description   Test class for FCUSherlocksAPIInternalHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Kavithanbabu          23/04/2024      UDBTEY-11127      Initial Version
**
*/
@isTest
public class FCUSherlocksAPIInternalHandlerTest {

    /**
    * @description To setup data
    */  
    @testSetup
    public static void testSetup(){
    
    	List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        
        Id recordTypeId = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('FCU_Applicant').getRecordTypeId();
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        loanapplicant[0].RecordTypeId = recordTypeId;
        Insert loanapplicant;
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAddress(1,loanapplicant[0].Id);
        insert lstAddress;
       
        List<Integration_Master__c> integMasterlist = TestDataFactory.createICLSherlockInternal(1);
        insert integMasterlist;
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Sherlock Printable Response';
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c='Others';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
       
    }

    /*
	* @description To test CallSherLocksInternalAPI method
	*/    
    @isTest
    static void testCallSherLocksInternalAPI(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "RESPONSE": { "INQUIRY-STATUS": { "INQUIRY": { "APPLN-ID": "ONEAPP22042024NEW05", "DATE-OF-REQUEST": "22-04-2024" } }, "SHERLOCK-REPORT": { "HEADER": { "REQUEST-TYPE": "SHERLOCK", "CUSTOMER-ID": "NBF0003347", "CASE-ID": 38751850630, "SHERLOCK-DECISION": "APPROVED", "REQUEST-STATUS": "SUCCESS", "DATE-OF-REQUEST": "22-04-2024", "RESPONSE-FORMAT": "XML" }, "SHERLOCK-DETAILS": { "APPLICANT": { "APPLICANT-TYPE": "O01", "APPLICANT-ID": "APPID-00008643", "STATUS": "APPROVED", "SCORE": "", "RULES": { "RULE-TYPE-FRiDAI": "", "RULE-TYPE-FULLBASE": { "RULE-FULLBASE": [ { "RULE-ID": "ID_PAN_VA63", "DESCRIPTION": "PAN submitted by the applicant is deleted/deactivated or does not exist as per NSDL", "SEVERITY": "HIGH" }, { "RULE-ID": "ID_PAN_MA71", "DESCRIPTION": "PAN PROVIDED WITH THE APPLICATION IS ASSOCIATED WITH MORE THAN ONE APPLICANTS IN THE LAST 2 YEARS", "SEVERITY": "HIGH" }, { "RULE-ID": "BORR_APPL_NE14", "DESCRIPTION": "SAME APPLICANT AS APPLICANT ON A DUBIOUS APPLICATION REPORTED AS SYNDICATE FRAUD in the last two years", "SEVERITY": "HIGH" }, { "RULE-ID": "BORR_APPL_NE13", "DESCRIPTION": "SAME APPLICANT AS APPLICANT ON A DUBIOUS APPLICATION DUE TO SUBMISSION OF SUSPICIOUS FINANCIAL DOCUMENTS IN THE LAST TWO YEARS", "SEVERITY": "HIGH" }, { "RULE-ID": "BORR_APPL_NE17", "DESCRIPTION": "Similar Individual as Applicant on dubious Application in the last two years", "SEVERITY": "HIGH" }, { "RULE-ID": "BORR_APPL_NE4", "DESCRIPTION": "Same Applicant as Applicant on a dubious Application in the last two years", "SEVERITY": "HIGH" } ] } }, "VERIFICATION-SUMMARY": { "ID-VERIFICATION-SUMMARY": "", "LITIGATION-VERIFICATION-SUMMARY": "", "AML-VERIFICATION-SUMMARY": "" }, "PRINTABLE-RPRT": "" } } } } }';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        List<String> result = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        
        Id recordTypeId = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('FCU_Applicant').getRecordTypeId();
        List<Applicant__c> loanApplicant = [Select Id, Gender__c, RecordTypeId, POI_Type__c From Applicant__c where Loan__c=:loanApplication[0].Id LIMIT 1];
        loanApplicant[0].Gender__c = 'FEMALE';
        loanApplicant[0].POI_Type__c = 'PASSPORT_No';
        loanapplicant[0].RecordTypeId = recordTypeId;
        update loanApplicant;
        
        List<String> result1 = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        
        loanApplicant[0].POI_Type__c = 'AAdhar_No';
        update loanApplicant;
        List<String> result2 = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        
        loanApplicant[0].POI_Type__c = 'PAN';
        update loanApplicant;
        List<String> result3 = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        
        loanApplicant[0].POI_Type__c = 'Driving_Licence';
        loanApplicant[0].Date_of_Birth__c = null;
        loanapplicant[0].POI_ID__c = null;
        update loanApplicant;
        List<String> result4 = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        
        loanApplicant[0].POI_Type__c = 'NPR';
        update loanApplicant;
        List<String> result6 = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        
        Test.stopTest();
        
        System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCKS_INTERNAL_API].size() > 0);
    }
    
    /*
	* @description To test CallSherLocksInternalAPI method - Failure Scenario
	*/    
    @isTest
    static void testCallSherLocksInternalAPIFail(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"ERROR-FILE":{"INQUIRY-STATUS":{"INQUIRY":{"INQUIRY-ID":"ONEAPP22042024NEW04","DATE-OF-REQUEST":"22-04-2024","RESPONSE-DT":"22-04-2024","RESPONSE-TYPE":"ERROR","ERRORS":{"ERROR":[{"CODE":"ERR_APPLN_DT_INVALID","DESCRIPTION":" APPLN_DT is either empty or invalid. Format should be dd-MM-yyyy"},{"CODE":"ERR_INV_ID_TYP","DESCRIPTION":"Invalid value in Id Type"}]}}}}}';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        FCUSherlocksAPIInternalHandler obj = new FCUSherlocksAPIInternalHandler(loanApplication[0].Id);
        List <Object> dataRes = obj.generateRequest(null);
        
        List<String> result = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        Test.stopTest();
        
        System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCKS_INTERNAL_API].size() > 0);
    }
    
    /*
	* @description To test CallSherLocksInternalAPI method - Failure Scenario - 500 error
	*/    
    @isTest
    static void testCallSherLocksInternalAPIFail500(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response = '{"ERROR-FILE":{"INQUIRY-STATUS":{"INQUIRY":{"INQUIRY-ID":"ONEAPP22042024NEW01","DATE-OF-REQUEST":"22-04-2024","RESPONSE-DT":"22-04-2024","RESPONSE-TYPE":"ERROR","ERRORS":{"ERROR":{"CODE":"ERR_INV_ID_TYP","DESCRIPTION":"Invalid value in Id Type"}}}}}}';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        List<String> result = FCUSherlocksAPIInternalHandler.callSherLocksInternalAPI(loanApplication);
        Test.stopTest();
        
        System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCKS_INTERNAL_API].size() > 0);
    }
}