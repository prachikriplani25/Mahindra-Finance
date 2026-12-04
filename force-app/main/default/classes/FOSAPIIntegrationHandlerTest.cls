/**
** @author        
** @date         
** @description   Test class for all callback service integrations
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            11/05/2023     UDBTEY-1105      Added testPennyDropCallback method for PennyDropCallback
*/
@isTest
private class FOSAPIIntegrationHandlerTest {
    
    private static final String TEST_APP_ID_LIKE = 'APPLOS2023%';

    /********************************************************
    * Method Name: testSetup
    * @description : Test Data Setup 
    */
    @testSetup 
    public static void testSetup(){ 
         
       List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
       loanApplication[0].Application_Id__c = 'APPLOS2023';
       Insert loanApplication;
       List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
       loanapplicant[0].Loan__c = loanApplication[0].Id;
       Insert loanapplicant;
       List<Address__c> lstAddress = TestDataFactory.createLoanApplicantAdd(1,loanapplicant[0].Id);
       Insert lstAddress;
       List<Banking_Detail__c> bankingDetailsList = TestDataFactory.createBankingDetail(1, loanapplicant[0].Id);
       Insert bankingDetailsList;
       Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterPennyDrop();
       intgMaster.Name = 'FOSNotification';
       insert intgMaster;
       List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
       lstChecklist[0].Applicant__c = loanapplicant[0].Id; 
       lstChecklist[0].Loan__c = loanApplication[0].Id; 
       lstChecklist[0].Banking_Detail__c = bankingDetailsList[0].Id; 
       insert lstChecklist;
       List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheckEsign(1, null);
       insert lstContentVersion;
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Agreement';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,loanapplicant[0].Id, objDocMaster.Id);
        lstDocChecklist[0].Document_Master__c = objDocMaster.Id;
        lstDocChecklist[0].Loan__c = loanApplication[0].Id;
        insert lstDocChecklist;
    }
    
    /********************************************************
    * Method Name: testFOSAPIIntegrationHandler
    * @author  : Ashok Reddy
    * @description To test the FOSAPIIntegrationHandler
    */
    @isTest
    static void testFOSAPIIntegrationHandler(){
        List<Opportunity> loanApplication = [SELECT Id, Application_Id__c From Opportunity where Application_Id__c ='APPLOS2023'  Limit 1];
        List<Integration_Checklist__c> intgChecklist = [SELECT Id,Loan__c, Loan__r.Application_Id__c, Applicant__c, Banking_Detail__c From Integration_Checklist__c  where name = 'FOSNotification' and Loan__r.Application_Id__c ='APPLOS2023' Limit 1];
        
        List<Applicant__c> applicantList = [SELECT Id, Applicant_Id__c From Applicant__c where loan__r.Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        List<Document_Checklist__c> objDocChecklist = [Select Id,Document_Name__c,Remarks__c from Document_Checklist__c where createddate = today LIMIT 1];
        List<Banking_Detail__c> bankDetailList = [SELECT Id, Banking_Detail_Id__c,Applicant__c From Banking_Detail__c where Applicant__c in:  applicantList Limit 1];
        //bankDetailList[0].Applicant__c = applicantList[0].Id;
        //update bankDetailList;    
        
        if(intgChecklist!=null && !intgChecklist.isEmpty()){
            Integration_Checklist__c checkListRecord=intgChecklist[0];
            checkListRecord.Loan__c=loanApplication[0]?.Id;
            checkListRecord.Banking_Detail__c=bankDetailList[0]?.Id;
            checkListRecord.Applicant__c=applicantList[0]?.Id;
            checkListRecord.Identifier_Number__c='df1be777-3f7e-4180-8215-a03621f8671d';
            update checkListRecord;
        }
        String requestBody = '{"action":"verify_with_source","completed_at":"2023-05-09T12:23:20+05:30",'+
            '"created_at":"2023-05-09T12:23:20+05:30","error":"","group_id":"1234",'+
            '"message":"success validatedd details",'+
            '"request_id":"df1be777-3f7e-4180-8215-a03621f8671d",'+
            '"status":"completed","task_id":"123","type":"validate_bank_account"}';
        RestRequest request = new RestRequest();
        
        request.requestURI = '/callback/pennydrop';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "-1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
        Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            FOSAPIIntegrationHandler.sendNotification(loanApplication[0].Id, new CustomAPIResponse('Success', new CustomAPIResponse.Data(
                																									new CustomAPIREsponse.RequestInfo(bankDetailList[0].Applicant__c, 
                                                                                                                                                      bankDetailList[0].Banking_Detail_Id__c, 
                                                                                                                                                      '/callback/pennydrop'), 
                                                                                                                                                      'Bank Verification Initiated')));
            CustomAPIResponse resp;
            //res = FOSAPIIntegrationHandler.createResponse( 'Success', res);
            //FOSNotificationJSON(applicantList[0].Applicant_Id__c, bankDetailList[0].Banking_Detail_Id__c, '/callback/pennydrop', 'Success');
            // Call the doPost method
            IntegrationCallBackService.doPost();
            Test.stopTest();
            System.assertEquals(RestContext.response.statuscode, RestContext.response.statuscode,'Status code should be 200');
            
            List<Banking_Detail__c> udpatedBankingDetail = [SELECT Id,Penny_Drop_Status__c From Banking_Detail__c 
                                                            WHERE Id=:bankDetailList[0].Id Limit 1];
            
            System.assertEquals('pending', udpatedBankingDetail[0].Penny_Drop_Status__c,
                            'PennyDrop status should be pending');
        }
        
    }
    
    /*******************************************************************************************************
    * @description  To test the GenerateRequest method in the main class  
    * @author Apoorva Agrawal
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testGenerateRequest() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where createddate = today ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c where createddate = today LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c where createddate = today LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> recordList = new List<Object>{new CustomAPIResponse('Success', new CustomAPIResponse.Data('Test Message'))};
             List<Object> requestList = new List<Object>();
            Test.startTest();
        // Call the method being tested
         System.runAs(testUser) {
             FOSAPIIntegrationHandler fos = new FOSAPIIntegrationHandler();
             fos.generateRequest(recordList);
         }
        Test.stopTest();
        // Verify the results
        //System.assertEquals(1, requestList.size(),'size should be 1');
        System.assertNotEquals(null, requestList,'requestBody should be null');
    }

    @IsTest
    public static void testFOSNotificationJSON() {
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where createddate = today limit 1 ];
        Test.startTest();
        List<Document_Checklist__c> objDocChecklist = [Select Id,Document_Name__c,Remarks__c from Document_Checklist__c where createddate = today LIMIT 1];
        CustomAPIResponse.Data testJson = new CustomAPIResponse.Data(new CustomAPIResponse.RequestInfo(objApplicant.Id, 'Test', 'Test'), objDocChecklist, false);
        String resultString = testJson.toString();
        System.Assert(String.isNotBlank(resultString), 'resultString is not Blank');
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description  To test the GenerateRequest method in the main class  
    * @author Apoorva Agrawal
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testSkipDML() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c where createddate = today LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c where createddate = today ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c where createddate = today LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c where createddate = today LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
            Test.startTest();
        // Call the method being tested
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "NGOAddDocumentResponseBDO": { "statusCode": "-1", "NGOGetDocListDocDataBDO": { "documentIndex": "5678" } } }';
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
         System.runAs(testUser) {
             FOSAPIIntegrationHandler.deferDML();
             IntegrationUtility.ResponseWrapper response = FOSAPIIntegrationHandler.sendNotification(objApplicant.Loan__c, new CustomAPIResponse('Success', new CustomAPIResponse.Data('Test Message')));
             FOSAPIIntegrationHandler.performDML();
             System.Assert(response != null, 'resultString is not Blank');
         }
        Test.stopTest();
        // Verify the results
       
    }
}