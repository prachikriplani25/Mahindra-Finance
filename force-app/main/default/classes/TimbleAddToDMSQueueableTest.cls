/*******************************************************************************************
* @Name         TimbleAddToDMSQueueableTest
* @author       Deepesh Bansal
* @description  This class is Used to cover TimbleAddToDMSQueueable
*******************************************************************************************/
@isTest
public class TimbleAddToDMSQueueableTest {
    private static final String TEST_APP_ID_LIKE = 'APPLOS2023';
    @TestSetup
    static void makeData(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        loanApplication[0].RecordTypeId =Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
        loanApplication[0].Sherlock_Integration_Status__c ='Sherlock Internal API Error';
        loanApplication[0].Lead_Source_Type__c ='78';
        loanApplication[0].Application_Number__c ='1212312';
        Insert loanApplication;
        List<Integration_Master__c> combineMasterList = new List<Integration_Master__c>();
        List<Integration_Master__c> intgMaster = TestDataFactory.createIntegrationMasterAddDMS(1);
        intgMaster[0].Is_Mocked_Response__c = false;
        combineMasterList.addAll(intgMaster);
        intgMaster =  TestDataFactory.createIntegrationMaster(1);
        intgMaster[0].Is_Mocked_Response__c = true;
        intgMaster[0].Mock_Response__c = '{"status": "success","content": "Test content","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": ["STP001","STP002","STP003"]}';
        intgMaster[0].Success_Code__c = 200;
        combineMasterList.addAll(intgMaster);
        Insert combineMasterList; 
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = GlobalConstants.TIMBLE_DOCUMENT;
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c='Others';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
        Document_Checklist__c docChecklist = new Document_Checklist__c();
        docChecklist.Loan__c = loanApplication[0].Id;
        docChecklist.Active__c = true;
        docChecklist.Content_Type__c = 'application/pdf';
        docChecklist.Document_Master__c = objDocMaster.Id;
        docChecklist.Document_Name__c = objDocMaster.Document_Name__c;
        Insert docChecklist;
    }
    /**
    * @description Test Timble Add To DMS Queueable
    * @author Deepesh Bansal | 20-09-2025
    **/
     @isTest
    static void testAddToDMSTimbleAPI(){
        User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and IsActive=true LIMIT 1];
    	List<Opportunity> opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Document_Checklist__c> docChek = [SELECT Id FROM Document_Checklist__c WHERE Loan__c =: opp[0].Id LIMIT 1];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response= '{"NGOAddDocumentResponseBDO":{"message":"Document added successfully.","status":"0","NGOGetDocListDocDataBDO":{"accessDateTime":"2025-09-19 16:09:36","author":"sfdc.dmsuat@mahfin.com","checkOutBy":"","checkoutStatus":"N","comment":"","createdByApp":"0","createdByAppName":"pdf","createdDateTime":"2025-09-19 16:09:36","docOrderNo":"7811685","documentIndex":"8377849","documentLock":"N","documentName":"Timble Document","documentSize":"85886","documentType":"I","documentVersionNo":"1.0","enableLog":"Y","expiryDateTime":"2125-09-19 16:09:36","filedByUser":"","filedDateTime":"","finalizedBy":"","fTSDocumentIndex":"0","iSIndex":"4305906#1","location":"","lockByUser":"","loginUserRights":"1111111111","noOfPages":"6","owner":"sfdc.dmsuat@mahfin.com","ownerIndex":"33429","parentFolderIndex":"168466","referenceFlag":"","revisedDateTime":"2025-09-19 16:09:36","textISIndex":"0","useFulInfo":"null","versionFlag":"N","NGODataDefinitionBDO ":{"comment":"","dataDefIndex":"1866","dataDefName":"UDAAN_OTHER_DOCS","enableLogFlag":"","groupId":"","loginUserRights":"","type":"","NGODataDefFieldBDO":[{"indexAttribute":"4","indexFlag":"","indexId":"5211","indexLength":"50","indexName":"LEAD_ID","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5212","indexLength":"50","indexName":"APPLICATION_NO","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5213","indexLength":"50","indexName":"LAN_NO","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5214","indexLength":"50","indexName":"ENTITY_TYPE","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5215","indexLength":"50","indexName":"UCIC_NO","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"5","indexFlag":"","indexId":"5216","indexLength":"50","indexName":"DOC_TYPE","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5217","indexLength":"50","indexName":"DOC_NO","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5218","indexLength":"50","indexName":"FUTURE_REF1","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5219","indexLength":"50","indexName":"FUTURE_REF2","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5220","indexLength":"50","indexName":"FUTURE_REF3","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5221","indexLength":"50","indexName":"FUTURE_REF4","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""},{"indexAttribute":"4","indexFlag":"","indexId":"5222","indexLength":"50","indexName":"FUTURE_REF5","indexType":"S","indexValue":"","usefulInfoFlag":"","usefulInfoSize":""}]},"NGOGlobalIndexBDO ":""}}}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.runAs(u){
					System.enqueueJob(new TimbleAddToDMSQueueable(opp[0].Id,Blob.valueOf('Hello World'), docChek[0].Id));
            }
            Test.stopTest();
            Assert.areNotEqual(null,[SELECT Id,Timble_Document_Checklist__c From Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1]?.Timble_Document_Checklist__c );
    }
}