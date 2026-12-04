/**
* @author Gutha Yashwanth
* @date 23/10/2024
* @description Test class for SOAReportViewerController
*/
@IsTest
public class SOAReportViewerControllerTest {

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
        
        Applicant__c tmpApplicant = [SELECT Id, Loan__c FROM Applicant__c WHERE Id = :lstAddress[0].Applicant__c LIMIT 1];
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Id = :tmpApplicant.Loan__c LIMIT 1];
        opprt.DO_Issuance_Date__c = system.today();
        opprt.Branch__c = branches[0].Id;
        update opprt;
        
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterSOAFinone(2);
        lstIntMaster[1].Name = 'SOAAutoFinAPI';
        insert lstIntMaster;
        
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
        
        // Create Integration Master record used by SOAReportIntegrationHandler (GenerateSOAReportNew)
        Integration_Master__c soaIntMaster = new Integration_Master__c();
        soaIntMaster.Name = 'GenerateSOAReportNew';
        soaIntMaster.Http_Method__c = 'POST';
        soaIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials_UAT/payments/v1/GenerateSOAPDF_New';
        soaIntMaster.Content_Type__c = 'application/json';
        soaIntMaster.User_Friendly_Label__c = 'GenerateSOAReportNew';
        soaIntMaster.Active__c = true;
        soaIntMaster.Success_Code__c = 200;
        soaIntMaster.Apex_Class_Name__c = 'SOAReportIntegrationHandler';
        insert soaIntMaster;
        
        // Ensure there is an Integration_Checklist for the SOA master as well
        List<Integration_Checklist__c> lstSOAChecklist = TestDataFactory.createIntegrationChecklist(1, soaIntMaster.Id);
        insert lstSOAChecklist;
    }
    /*******************************************************************************************************
    * @description To test the callFinoneSOAAPI method in the main class
    */
    @IsTest
    public static void testGetSOADocument() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        Opportunity opprt = [SELECT Id,Branch__r.Branch_ID__c,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"pdfData": "JVBERi0xLjQKJaqrrK0KMSAwIG9iago8PAovQ3JlYXRvciAoQXBhY2hlIEZPUCBWZXJzaW9uIDIuNSkKL1Byb2R1Y2VyIChBcGFjaGUg","errorCode": "","messages": [],"data": null}';
              
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getDocument(opprt.Id,'finone',opprt.Application_Number__c, '30-Sep-2024');
        } 
        Test.stopTest();  
    }
    /*******************************************************************************************************
    * @description To test the callFinoneSOAAPI method in the main class
    */
    @IsTest
    public static void testGetSOADocumentNegetive() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        Opportunity opprt = [SELECT Id,Branch__r.Branch_ID__c,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"error": "ERR03","message": "Policy Failed : Please contact your Administrator"}';
              
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getDocument(opprt.Id,'autoFin',opprt.Application_Number__c, '30-Sep-2024');
        } 
        Test.stopTest();  
    }
    /*******************************************************************************************************
    * @description To test the GenerateSOAReport method in the main class
    */
    @IsTest
    public static void testGenerateSOAReportNegetive() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        Opportunity opprt = [SELECT Id,Application_Number__c,Branch__r.Branch_ID__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        opprt.Application_Number__c = '1233432';
        update opprt;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"error": "ERR03","message": "Policy Failed : Please contact your Administrator"}';
              
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // getSOAFinoneReport does not exist. Call getDocument for finone flow instead
            SOAReportViewerController.getDocument(opprt.Id, 'finone', '0', '30-Sep-2024');
        } 
        Test.stopTest();  
    }
    /*******************************************************************************************************
    * @description To test the GenerateSOAReport method in the main class
    */
    @IsTest
    public static void testGenerategetSOAAutoFinReport() {
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        opprt.Application_Number__c = '1233432';
        update opprt;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"contractNo":"3185977","fromDate":"30-Sep-2024","afcRate":"36","generatedFrom":"Mobile","status":"Success","empcode":"27045986","dateOfGen":"12/6/2024 5:22:43 PM","browser":"","ipAddress":"10.160.15.213","imageurl":"data:application/pdf;filename=generated.pdf;base64SGVsbG8gd29ybGQ=","signature":null,"appn_no":null}';
              
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            SOAReportViewerController.getSOAAutoFinReport(opprt.Id,'123456', '30-Sep-2024');
        } 
        Test.stopTest();  
    }
    
    /*******************************************************************************************************
    * @description To test the constructor and recordId property
    */
    @IsTest
    public static void testConstructor() {
        Test.startTest();
        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        // Set up page parameters
        PageReference pageRef = Page.SOAReportViewer; // Assuming the VF page exists
        pageRef.getParameters().put('recordId', opprt.Id);
        Test.setCurrentPage(pageRef);
        
        // Test constructor
        SOAReportViewerController controller = new SOAReportViewerController();
        
        // Assert recordId is set
        System.assertEquals(opprt.Id, controller.recordId, 'RecordId should be set from page parameters');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test exception handling in getDocument method (lines 36-37)
    */
    @IsTest
    public static void testGetDocumentException() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        // Create mock response that will cause exception in getContentDocument
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"pdfData": "JVBERi0xLjQKJaqrrK0KMSAwIG9iago8PAovQ3JlYXRvciAoQXBhY2hlIEZPUCBWZXJzaW9uIDIuNSkKL1Byb2R1Y2VyIChBcGFjaGUg"}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getDocument(opprt.Id,'finone',opprt.Application_Number__c, '30-Sep-2024');
        
        // Verify result is returned even with exception
        System.assertNotEquals(null, result, 'Result should not be null');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test toolbar configuration when metadata is null (line 74)
    */
    @IsTest
    public static void testDoCalloutWithoutMetadata() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"pdfData": "JVBERi0xLjQK"}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.doCallout(opprt.Id,'finone',opprt.Application_Number__c, '30-Sep-2024');
        
        // Verify showToolBar has default value
        System.assertNotEquals(null, result.showToolBar, 'ShowToolBar should have a value');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test error message handling in getSOAFinoneReport (lines 98-99)
    */
    @IsTest
    public static void testGetSOAFinoneReportErrorMessage() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"message": "Error occurred during processing"}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call getSOAReport (existing method) with contract number string
        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getSOAReport(opprt.Id, 'DUMMY_CONTRACT_NO');
        
        // Verify error message is set when mock returns message
        System.assertEquals('Error occurred during processing', result.errorMessage, 'Error message should be set');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test error handling in getSOAAutoFinReport with empty imageurl (lines 133-143)
    */
    @IsTest
    public static void testGetSOAAutoFinReportEmptyImageUrl() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"imageurl":"","status":"SOA not generated for given contract"}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getSOAAutoFinReport(opprt.Id,'123456', '30-Sep-2024');
        
        // Verify error message contains "Please click on Generate first"
        System.assert(result.errorMessage.contains('Please click on Generate first'), 'Error message should contain generate instruction');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test error handling in getSOAAutoFinReport with other error status (lines 133-143)
    */
    @IsTest
    public static void testGetSOAAutoFinReportOtherError() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"imageurl":"","status":"Some other error occurred"}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getSOAAutoFinReport(opprt.Id,'123456', '30-Sep-2024');
        
        // Verify error message is set correctly
        System.assertEquals('Some other error occurred', result.errorMessage, 'Error message should be set from status');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test error handling in getSOAAutoFinReport with non-200 status (line 190)
    */
    @IsTest
    public static void testGetSOAAutoFinReportNon200Status() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 400;
        mockResponse.response = '{"message":"Bad Request Error"}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getSOAAutoFinReport(opprt.Id,'123456', '30-Sep-2024');
        
        // Verify error message is set
        System.assertEquals('Bad Request Error', result.errorMessage, 'Error message should be set from response');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description To test getContentDocument returning null when base64 is null (line 190)
    */
    @IsTest
    public static void testGetContentDocumentNullBase64() {
        Test.startTest();
        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        
        // Create a result wrapper with null base64
        SOAReportViewerController.ResultWrapper result = new SOAReportViewerController.ResultWrapper();
        result.base64 = null;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"error":"No data"}';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call getDocument which will try to get content document
        SOAReportViewerController.ResultWrapper finalResult = SOAReportViewerController.getDocument(opprt.Id,'finone','123456', '30-Sep-2024');

        Test.stopTest();
    }

    /*******************************************************************************************************
    * @description To test the 'Result' key branch in getSOAReport, which also drives the ContentVersion/
    * ContentDocumentLink creation in getContentDocument (base64 not null)
    */
    @IsTest
    public static void testGetSOAReportResultKeySuccess() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"Result":"SGVsbG8gd29ybGQ="}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        // Use a literal contract number: Application_Number__c is null by default on test data,
        // which would short-circuit the callout in SOAReportIntegrationHandler before it ever runs
        SOAReportViewerController.ResultWrapper finalResult = SOAReportViewerController.getDocument(opprt.Id,'finone','DUMMY_CONTRACT_NO', '30-Sep-2024');

        // Verify base64 content from the 'Result' key was decoded and a ContentVersion was created
        List<ContentVersion> createdVersions = [SELECT Id, Title FROM ContentVersion WHERE Title = 'SOA Finone Report'];
        System.assertEquals(1, createdVersions.size(), 'A ContentVersion should be created when Result key has base64 data');
        Test.stopTest();
    }

    /*******************************************************************************************************
    * @description To test getSOAReport's non-200 status branch when a 'message' key is present
    * (executes without throwing, unlike the missing-message case)
    */
    @IsTest
    public static void testGetSOAReportNon200WithMessagePresent() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 404;
        mockResponse.response = '{"message":"Contract not found"}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.getSOAReport(opprt.Id, 'DUMMY_CONTRACT_NO');

        // Verify error message is set from the non-200 response branch
        System.assertEquals('Contract not found', result.errorMessage, 'Error message should be set from non-200 response');
        Test.stopTest();
    }

    /*******************************************************************************************************
    * @description To test doCallout's catch block, triggered when getSOAReport throws (non-200 status
    * response missing the 'message' key causes a NullPointerException)
    */
    @IsTest
    public static void testDoCalloutCatchException() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 500;
        mockResponse.response = '{"error":"Some error occurred"}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        // Use a literal contract number: Application_Number__c is null by default on test data,
        // which would short-circuit the callout in SOAReportIntegrationHandler before it ever runs
        SOAReportViewerController.ResultWrapper result = SOAReportViewerController.doCallout(opprt.Id,'finone','DUMMY_CONTRACT_NO', '30-Sep-2024');

        // Verify errorMessage is set by the catch block in doCallout
        System.assertEquals('Failed to get document', result.errorMessage, 'Error message should be set by doCallout catch block');
        Test.stopTest();
    }

    /*******************************************************************************************************
    * @description To test getDocument's own catch block, triggered when getContentDocument throws
    * (invalid base64 content causes EncodingUtil.base64Decode to throw)
    */
    @IsTest
    public static void testGetDocumentCatchException() {
        Test.startTest();
        Opportunity opprt = [SELECT Id,Application_Number__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"Result":"!!!not-valid-base64???"}';

        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));

        // Use a literal contract number: Application_Number__c is null by default on test data,
        // which would short-circuit the callout in SOAReportIntegrationHandler before it ever runs
        SOAReportViewerController.ResultWrapper finalResult = SOAReportViewerController.getDocument(opprt.Id,'finone','DUMMY_CONTRACT_NO', '30-Sep-2024');

        // Verify errorMessage is set by getDocument's catch block when base64 decoding fails
        System.assertNotEquals(null, finalResult.errorMessage, 'Error message should be set when getContentDocument throws');
        Test.stopTest();
    }
}