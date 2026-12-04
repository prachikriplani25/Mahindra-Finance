/**
** @author        Kavithanbabu
** @date          23/04/2024
** @description   Test class for FCUSherlockAPIIssueHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Kavithanbabu          23/04/2024      UDBTEY-11127      Initial Version
**
*/
@isTest
public class FCUSherlockAPIIssueHandlerTest {

    private static final String TEST_APP_ID_LIKE = 'APPLOS2024%';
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
       
        List<Integration_Master__c> integMasterlist = TestDataFactory.createICLSherlockInternal(1);
        integMasterlist[0].Name = GlobalConstants.FCU_SHERLOCK_ISSUE_API;
        integMasterlist[0].End_Point_URL__c = 'callout:Sherlock_Named_Credential/services/v2.1/issue';
        insert integMasterlist;
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Sherlock Printable Response';
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c='Others';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
        
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Sherlock Printable Response';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = loanApplication[0].Id;
        objDocChecklist.Document_Generation_Status__c = 'Initiated';
        objDocChecklist.Content_Type__c = 'text/html';
        Insert objDocChecklist;
       
    }

    /*
	* @description To test CallSherLocksInternalAPI method
	*/    
    @isTest
    static void testCallSherLocksInternalAPI(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"RESPONSE":{"INQUIRY-STATUS":{"INQUIRY":{"APPLN-ID":"ATest0004155","DATE-OF-REQUEST":"27-03-2024","RESPONSE-DATE":"27-03-2024 11:13:26"}},"SHERLOCK-REPORT":{"HEADER":{"REQUEST-TYPE":"SHERLOCK|SHERLOCK-HTML","CUSTOMER-ID":"NBF0003347","CASE-ID":38751837636,"SHERLOCK-DECISION":"REFER","REQUEST-STATUS":"SUCCESS","DATE-OF-REQUEST":"27-03-2024","RESPONSE-FORMAT":"XML"},"SHERLOCK-DETAILS":{"APPLICANT":{"APPLICANT-TYPE":"O01","APPLICANT-ID":"ATest0004155","STATUS":"REFER","SCORE":62,"RULES":{"RULE-TYPE-FRiDAI":"","RULE-TYPE-FULLBASE":{"RULE-FULLBASE":[{"RULE-ID":"BORR_APPL_NE14","DESCRIPTION":"SAME APPLICANT AS APPLICANT ON A DUBIOUS APPLICATION REPORTED AS SYNDICATE FRAUD in the last two years","SEVERITY":"HIGH"},{"RULE-ID":"BORR_APPL_NE13","DESCRIPTION":"SAME APPLICANT AS APPLICANT ON A DUBIOUS APPLICATION DUE TO SUBMISSION OF SUSPICIOUS FINANCIAL DOCUMENTS IN THE LAST TWO YEARS","SEVERITY":"HIGH"},{"RULE-ID":"BORR_APPL_NE4","DESCRIPTION":"Same Applicant as Applicant on a dubious Application in the last two years","SEVERITY":"HIGH"}]}},"VERIFICATION-SUMMARY":{"ID-VERIFICATION-SUMMARY":{"RESPONSE":{"REQ-SERVICE-TYPE":"ADDRESS","STATUS":"BAD_ID","DESCRIPITION":"Technical Error (BI)  Please contact productsupport@crifhighmark.com where the response is blank due to verification is not conducted as identified as BAD ID  (S 124 R K COLONY MULSHI PUNE 411019)"}},"LITIGATION-VERIFICATION-SUMMARY":"","AML-VERIFICATION-SUMMARY":""},"PRINTABLE-RPRT":"TEST"}}}}}}';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        List<String> result = FCUSherlockAPIIssueHandler.callsherlockIssueAPI(loanApplication);
        
        Test.stopTest();
        
        System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCK_ISSUE_API].size() > 0);
    }
    
    /*
	* @description To test CallSherLocksInternalAPI method - Failure Scenario
	*/    
    @isTest
    static void testCallSherLocksInternalAPIFail(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE];
        loanApplication[0].Sherlock_Customer_ID__c = null;
        update loanApplication;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"ERROR-FILE":{"INQUIRY-STATUS":{"INQUIRY":{"INQUIRY-ID":"ONEAPP22042024NEW04","DATE-OF-REQUEST":"22-04-2024","RESPONSE-DT":"22-04-2024","RESPONSE-TYPE":"ERROR","ERRORS":{"ERROR":[{"CODE":"ERR_APPLN_DT_INVALID","DESCRIPTION":" APPLN_DT is either empty or invalid. Format should be dd-MM-yyyy"},{"CODE":"ERR_INV_ID_TYP","DESCRIPTION":"Invalid value in Id Type"}]}}}}}';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        FCUSherlockAPIIssueHandler obj = new FCUSherlockAPIIssueHandler(loanApplication[0].Id);
        List <Object> dataRes = obj.generateRequest(null);
        List<String> result = FCUSherlockAPIIssueHandler.callsherlockIssueAPI(loanApplication);
        Test.stopTest();
        
        System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCK_ISSUE_API].size() > 0);
    }
    
    /*
	* @description To test CallSherLocksInternalAPI method - Failure Scenario - 500 error
	*/    
    @isTest
    static void testCallSherLocksInternalAPIFail500(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response = '{"ERROR-FILE":{"INQUIRY-STATUS":{"INQUIRY":{"INQUIRY-ID":"ONEAPP22042024NEW04","DATE-OF-REQUEST":"22-04-2024","RESPONSE-DT":"22-04-2024","RESPONSE-TYPE":"ERROR","ERRORS":{"ERROR":[{"CODE":"ERR_APPLN_DT_INVALID","DESCRIPTION":" APPLN_DT is either empty or invalid. Format should be dd-MM-yyyy"},{"CODE":"ERR_INV_ID_TYP","DESCRIPTION":"Invalid value in Id Type"}]}}}}}';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        List<String> result = FCUSherlockAPIIssueHandler.callsherlockIssueAPI(loanApplication);
        List<Integration_Master__c> integrationMaster = [Select Id From Integration_Master__c Where createddate = today];
	    Test.stopTest();
        
        System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCK_ISSUE_API].size() > 0);
    }
    
    /*
	* @description To test CallSherLocksInternalAPI method - Failure Scenario - error
	*/    
    @isTest
    static void testCallSherLocksInternalAPIFailError(){
        
        List<Opportunity> loanApplication = [Select Id From Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response = '{"ERROR-FILE":{"INQUIRY-STATUS":{"INQUIRY":{"INQUIRY-ID":"ONEAPP22042024NEW04","DATE-OF-REQUEST":"22-04-2024","RESPONSE-DT":"22-04-2024","RESPONSE-TYPE":"ERROR","ERRORS":{"ERROR":{"CODE":"ERR_APPLN_DT_INVALID","DESCRIPTION":" APPLN_DT is either empty or invalid. Format should be dd-MM-yyyy"}}}}}}';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        List<String> result = FCUSherlockAPIIssueHandler.callsherlockIssueAPI(loanApplication);
        FCUSherlockService fcu=new FCUSherlockService();
        fcu.enqueueJob(loanApplication[0].Id);
        List<Integration_Master__c> integrationMaster = [Select Id From Integration_Master__c Where createddate = today];
	    Test.stopTest();
        
        System.Assert([Select Id From Integration_Checklist__c Where Master_Name__c = :GlobalConstants.FCU_SHERLOCK_ISSUE_API].size() > 0);
    }
}