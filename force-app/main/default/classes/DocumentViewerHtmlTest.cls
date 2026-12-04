/*******************************************************************************************
* @Name         DocumentViewerHtmlController
* @Author       Snehil Jaiswal
* @description  The main DocumentViewerHtmlTest class contains test methods to get document.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Snehil Jaiswal      11/07/2024          Initial Creation                                                      
*******************************************************************************************/
@isTest
public class DocumentViewerHtmlTest {
    /** 
    * @description test data setup
    */
    @testSetup
    public static void testSetup(){ 
        List<Document_Master__c> lstDocCheckMasters = TestDataFactory.createDocumentMasters(1);
        insert lstDocCheckMasters;
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        lstContentVersion[0].Title = 'Test Document';
        lstContentVersion[0].PathOnClient = 'TestDoc.html';
        //lstContentVersion[0].VersionData = Blob.valueOf('<html><body>Test Content</body></html>');
        insert lstContentVersion;
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY ];
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id, lstDocCheckMasters[0].Id);
        lstDocChecklist[0].Loan__c = objApplicant.Loan__c;
        lstDocChecklist[0].Content_Type__c = 'text/html';
        insert lstDocChecklist;
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterGetDMS(1);
        insert lstIntMaster;
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
    }
    @IsTest
    public static void testGetDMSDocument() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c, Remarks__c, DMS_Identifier__c from Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        
        // Setting the response wrapper
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"' + EncodingUtil.base64Encode(Blob.valueOf(EncodingUtil.base64Encode(Blob.valueOf('<html><body>Test Content</body></html>')))) + '","documentName":"eStampedLoan.html","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        system.runas(new User(Id = Userinfo.getUserid())){
            // Set up mock
            Test.startTest();
            // Sending response wrapper in constructor of mock response class.
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // Called remoted action method
            // Step 3: Instantiate the controller and invoke its methods
            ApexPages.StandardController standardController = new ApexPages.StandardController(new Document_Checklist__c(Id = objDocChecklist.Id));
            DocumentViewerHtmlController controller = new DocumentViewerHtmlController(standardController);
            
            
            controller.getDocument();
            System.assertNotEquals(null, controller.htmlContent);
            System.assert(controller.htmlContent.contains('Test Content'));
            Test.stopTest();  
            // asserting that doc Content which is returned in pdf variable is not null
            //System.assertNotEquals(null, pdf);
        }
    }
}