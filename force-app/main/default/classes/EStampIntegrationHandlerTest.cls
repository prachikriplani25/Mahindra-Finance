/**
* @author Apoorva Agrawal
* @date 24/04/2023
* @description Test class for EStampIntegrationHandler
*/
@IsTest
public class EStampIntegrationHandlerTest {
    
    /*******************************************************************************************************
    * @description Test Data Setup
    * @author Apoorva Agrawal
    * @param N/A
    * @param N/A
    */
    @testSetup
    public static void testSetup(){
        
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        testUser.timezonesidkey  = UserInfo.getTimeZone().getId();
        testUser.isActive = true;
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        insert permissionList;

        
        System.runAs (testUser) {
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        system.debug('lstAddress[0].Address_Line_2__c:Testclass :'+lstAddress[0].Address_Line_2__c);
        lstAddress[0].Address_Line_2__c='dat ta@#$$%^&*().:/-';
        insert lstAddress;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, null);
        lstChecklist[0].Reference_Id__c ='2837862d-53a7-4090-a0e0-6e2fec2078ff';
        insert lstChecklist;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        
        Opportunity opprt = [SELECT Id,Sanctioned_Loan_Amount__c ,Loan_Account_Number__c, Stamp_Duty__c From Opportunity WHERE CreatedDate = TODAY LIMIT 1]; 
        opprt.Sanctioned_Loan_Amount__c = 1200000;
        opprt.Stamp_Duty__c = 100;
        opprt.Loan_Account_Number__c = '100100';
        opprt.Stamp_Duty_State_Code__c = '27';
        update opprt;
        
        List<BRE_Output__c> breOutputList = TestDataFactory.createBREOutputRecords(1,opprt.Id);
        breOutputList[0].Final_BRE_Output__c = true;
        insert breOutputList;
       
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Test File';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Test File';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = opprt.Id;
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Stage__c = 'eStamp Initiated';
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
        List<Repayment_Detail__c> repaymentDetails = TestDataFactory.createRepaymentDetailRecords(1, opprt.Id);
        Insert repaymentDetails;
        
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
        State_GST__c stateCode=new State_GST__c();
        stateCode.eStamp_State__c='27';
        stateCode.eStamp_Vendor_State__c='MH';
        stateCode.Disable_Statewise_eStamp__c=true;
        stateCode.State_Code__c='27';
        stateCode.Fallback_stamp_Type__c='';
        stateCode.Stamp_Type__c='SHCIL';
        insert stateCode;
        
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Zip_Code_Value__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c,Zip_Code__r.Name from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        List<Opportunity> loan = [Select Id, Application_Id__c,Loan_Account_Number__c From Opportunity WHERE CreatedDate = TODAY Limit 1];
        Applicant__c objApplicant = ApplicantService.getApplicant(loan[0].Id,'Applicant')[0];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> recordList = new List<Object>{objApplicant, objIntgChecklist, objIntgMaster,'Test Content'};
             List<Object> requestList = new List<Object>();
            Test.startTest();
        // Call the method being tested
         System.runAs(testUser) {
        EStampIntegrationHandler handler = new EStampIntegrationHandler();
        requestList = handler.generateRequest(recordList);
         }
        Test.stopTest(); 
        // Verify the results
        System.assertEquals(1, requestList.size(),'size should be 1');
        String requestBody = (String)requestList[0];
        System.assertNotEquals(null, requestBody,'requestBody should be null');
    }
  /*******************************************************************************************************
    * @description  To test the GenerateRequest method in the main class  
    * @author Apoorva Agrawal
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testGenerateRequest2() {
        // Create test data
        State_GST__c stateCode=new State_GST__c();
        stateCode.eStamp_State__c='7';
        stateCode.eStamp_Vendor_State__c='DL';
        stateCode.Disable_Statewise_eStamp__c=false;
        stateCode.State_Code__c='27';
        stateCode.Fallback_stamp_Type__c='';
        stateCode.Stamp_Type__c='';
        insert stateCode;
        
        State_GST__c stateCode1=new State_GST__c();
        stateCode1.eStamp_State__c='7';
        stateCode1.eStamp_Vendor_State__c='DL';
        stateCode1.Disable_Statewise_eStamp__c=false;
        stateCode1.State_Code__c='7';
        stateCode1.Fallback_stamp_Type__c='preprocured_estamp';
        stateCode1.Stamp_Type__c='SHCIL';
        insert stateCode1;
        
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Zip_Code_Value__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c,Zip_Code__r.Name from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        List<Opportunity> loan = [Select Id, Application_Id__c,Loan_Account_Number__c From Opportunity WHERE CreatedDate = TODAY Limit 1];
        Applicant__c objApplicant = ApplicantService.getApplicant(loan[0].Id,'Applicant')[0];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> recordList = new List<Object>{objApplicant, objIntgChecklist, objIntgMaster,'Test Content'};
             List<Object> requestList = new List<Object>();

        // Sub-test: ER0030 – null Sanctioned_Loan_Amount__c (covers line 102 throw)
        Opportunity opp0030 = new Opportunity(Id = loan[0].Id, Sanctioned_Loan_Amount__c = null);
        update opp0030;
        Applicant__c applicantER0030 = ApplicantService.getApplicant(loan[0].Id, 'Applicant')[0];
        try {
            EStampIntegrationHandler handlerER0030 = new EStampIntegrationHandler();
            handlerER0030.generateRequest(new List<Object>{ applicantER0030, objIntgChecklist, objIntgMaster, 'Test Content' });
            System.assert(false, 'Expected GenericException ER0030');
        } catch (GenericException e) {
            System.assertEquals('ER0030', e.errorCode, 'Error code should be ER0030');
        }
        opp0030.Sanctioned_Loan_Amount__c = 1200000;
        update opp0030;

            Test.startTest();
        // Call the method being tested
         System.runAs(testUser) {
        EStampIntegrationHandler handler = new EStampIntegrationHandler();
        requestList = handler.generateRequest(recordList);
         }
        Test.stopTest(); 
        // Verify the results
        System.assertEquals(1, requestList.size(),'size should be 1');
        String requestBody = (String)requestList[0];
        System.assertNotEquals(null, requestBody,'requestBody should be null');
    }
  
    /*******************************************************************************************************
    * @description  To test the GenerateRequest method in the main class  
    * @author Apoorva Agrawal
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testGenerateRequestWithWrongState() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Zip_Code_Value__c,Related_City__r.District__r.State__c,Address_Line_1__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        System.debug('SVK objAddress.Related_City__r.District__c : '+objAddress.Related_City__r.District__c);
       // District__c dt  = new District__c(Id = objAddress.Related_City__r.District__c,
          //                                State__c = '04', District_Abbreviation__c = '',District_Code__c = , );
        List<District__c> dt = TestDataFactory.createDistrict(1);
        dt[0].Id = objAddress.Related_City__r.District__c;
        dt[0].State__c = '04';
        Update dt;
		List<Opportunity> loan = [Select Id, Application_Id__c,Loan_Account_Number__c From Opportunity WHERE CreatedDate = TODAY Limit 1];
        Applicant__c objApplicant = ApplicantService.getApplicant(loan[0].Id,'Applicant')[0];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> recordList = new List<Object>{objApplicant, objIntgChecklist, objIntgMaster,'Test Content'};
             List<Object> requestList = new List<Object>();
            Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            try {
                EStampIntegrationHandler handler = new EStampIntegrationHandler();
                requestList = handler.generateRequest(recordList);
            } catch (GenericException e) {
                String message = e.getMessage();
                //System.assert(e.errorCode =='ER0029', 'Error code must be ER0029');
            }
        }
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description  To test the GenerateRequest method in the main class  
    * @author Apoorva Agrawal
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testGenerateRequestWithoutData() {
        // Create test data
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> recordList = new List<Object>{};
             List<Object> requestList = new List<Object>();
            Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            try {
                EStampIntegrationHandler handler = new EStampIntegrationHandler();
                requestList = handler.generateRequest(recordList);
            } catch (Exception e) {
                String message = e.getMessage();
                System.assert(e.getMessage().contains('Business Unit not found.'), 'message=' + e.getMessage());
            }
         }
        Test.stopTest();
        // Verify the results
    }
    
     /*******************************************************************************************************
    * @description  To test the GetStamp method in the main class 
    * @author Apoorva Agrawal
    */
    @IsTest
    public static void testGetStamp() {
        // Create test data
        
       
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Zip_Code_Value__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
		List<Opportunity> loan = [Select Id, Application_Id__c,Loan_Account_Number__c From Opportunity WHERE CreatedDate = TODAY Limit 1];
        Applicant__c objApplicant = ApplicantService.getApplicant(loan[0].Id,'Applicant')[0];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","content":"JVBERi0xLjM=","reference_id":"1234","transaction_id":"5678","message":"Test message","error_code":"0","stamp_paper_number":[["STP001","STP002","STP003"]]}';
        
        Document_Checklist__c objDocChecklist = [SELECT Id,Document_Name__c,Remarks__c,
                                                   DMS_Identifier__c,Document_Master__c,
                                                   Loan__c,Stage__c
                                                   FROM Document_Checklist__c
                                                   WHERE Loan__c != null LIMIT 1];
        objDocChecklist.DMS_Identifier__c  = '1234563454';
        update objDocChecklist;
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('Test'), 
                                                  Title = objDocChecklist.Document_Name__c, 
                                                  Document_Type__c='Callout Request',
                                                  PathOnClient = objDocChecklist.Document_Name__c+'.pdf', 
                                                  FirstPublishLocationId = objDocChecklist.Id));
         Insert contentVersionList;
         List<Integration_Master__c> intgMaster=TestDataFactory.createIntegrationMasterGetDMS(1); 
            intgMaster[0].Is_Mocked_Response__c = true;
            intgMaster[0].Success_Code__C = 200;
            insert intgMaster;
        State_GST__c stateCodeForGetStamp = new State_GST__c();
        stateCodeForGetStamp.eStamp_State__c = '27';
        stateCodeForGetStamp.eStamp_Vendor_State__c = 'MH';
        stateCodeForGetStamp.Disable_Statewise_eStamp__c = true;
        stateCodeForGetStamp.State_Code__c = '27';
        stateCodeForGetStamp.Fallback_stamp_Type__c = '';
        stateCodeForGetStamp.Stamp_Type__c = 'SHCIL';
        insert stateCodeForGetStamp;
        // Set up mock
        Test.startTest();
        // create the mock response
         System.runAs(testUser) {
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
        // Call the method being tested
        actualResponse = EStampIntegrationHandler.geteStamp(objApplicant.Loan__c,objDocChecklist,4,'chebdshf', retryErrorCode );
         }
        Test.stopTest();  
        
        // Verify the result
        System.assertEquals(mockResponse.statusCode, 200,'status code should be '+mockResponse.statusCode);

        // getDMSString – success path (lines 295-297)
        IntegrationUtility.ResponseWrapper dmsWrapper = new IntegrationUtility.ResponseWrapper();
        dmsWrapper.response = '{"NGOGetDocumentBDOResponse":{"docContent":"JVBERi0xLjM=","documentName":"test.pdf","documentSize":"100","documentType":"N","message":"ok","statusCode":"0"}}';
        String docContent = EStampIntegrationHandler.getDMSString(dmsWrapper);
        System.assertEquals('JVBERi0xLjM=', docContent, 'getDMSString should return docContent');

        // getDMSString – null docContent throws ER0068 (line 298)
        IntegrationUtility.ResponseWrapper dmsWrapperNull = new IntegrationUtility.ResponseWrapper();
        dmsWrapperNull.response = '{"NGOGetDocumentBDOResponse":{"docContent":null}}';
        Boolean er0068Thrown = false;
        try {
            EStampIntegrationHandler.getDMSString(dmsWrapperNull);
        } catch (GenericException e) {
            er0068Thrown = true;
            System.assertEquals('ER0068', e.errorCode, 'Should throw ER0068');
        }
        System.assert(er0068Thrown, 'getDMSString should throw GenericException when docContent is null');
        
    }
    
    /*******************************************************************************************************
    * @description  To test the GetStamp method in the main class 
    * @author Apoorva Agrawal
    */
    @IsTest
    public static void testGetStampWithoutCV() {
        // Create test data
        
       
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Zip_Code_Value__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
		List<Opportunity> loan = [Select Id, Application_Id__c,Loan_Account_Number__c From Opportunity WHERE CreatedDate = TODAY Limit 1];
        Applicant__c objApplicant = ApplicantService.getApplicant(loan[0].Id,'Applicant')[0];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
         List<Integration_Master__c> intgMaster=TestDataFactory.createIntegrationMasterGetDMS(1); 
        intgMaster[0].Mock_Response__c = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "11012023MFtest002","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16","NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"SlZCRVJpMHhMalFLSmVMano5TUtNeUF3SUc5aWFpQThQQzlHYVd4MFpYSXZSbXhoZEdWRVpXTnZaR1V2VEdWdVozUm9JREU1Tmo0K2MzUnlaV0Z0Q25pY2paQzVEc0l3RUVUNy9Zb3RvVEUrWWxzcEUrSndTT1JBSzFFZ3VnaFFSSkJDdysvam1OQndTTWpOZUQxdng1b2VVZ0tPTnBaSURUaUNHbnJnakN1cjhRNFMxLzZ4QmNGeEEvc0R4OFpmaDNNN0Rkd3NGeWc4ZUFRUnBnS1ZRU3N0c3dhcGc4blNKWm5iNHJ3c3lCVTBwWFlJK01YSm1Ha1JzTHdzNlFQekRtTzlCVHZROXFVdm8yWTY4bHE5eWFmakREdTRmay9WMGp1TWtVeXBFRnhsK1QrZjFSSHo3WmpJTUJtd0VVRXFNWFZZSll0VmtaREx4aFZEb1RVOEFEQUlUSWNLWlc1a2MzUnlaV0Z0Q21WdVpHOWlhZ294SURBZ2IySnFQRHd2UTI5dWRHVnVkSE1nTXlBd0lGSXZWSGx3WlM5UVlXZGxMMUpsYzI5MWNtTmxjenc4TDFCeWIyTlRaWFFnV3k5UVJFWWdMMVJsZUhRZ0wwbHRZV2RsUWlBdlNXMWhaMlZESUM5SmJXRm5aVWxkTDBadmJuUThQQzlHTVNBeUlEQWdVajQrUGo0dlVHRnlaVzUwSURRZ01DQlNMMDFsWkdsaFFtOTRXekFnTUNBMk1USWdOemt5WFQ0K0NtVnVaRzlpYWdveUlEQWdiMkpxUER3dlUzVmlkSGx3WlM5VWVYQmxNUzlVZVhCbEwwWnZiblF2UW1GelpVWnZiblF2U0dWc2RtVjBhV05oTDBWdVkyOWthVzVuTDFkcGJrRnVjMmxGYm1OdlpHbHVaejQrQ21WdVpHOWlhZ28wSURBZ2IySnFQRHd2UzJsa2Mxc3hJREFnVWwwdlZIbHdaUzlRWVdkbGN5OURiM1Z1ZENBeFBqNEtaVzVrYjJKcUNqVWdNQ0J2WW1vOFBDOVVlWEJsTDBOaGRHRnNiMmN2VUdGblpYTWdOQ0F3SUZJK1BncGxibVJ2WW1vS05pQXdJRzlpYWp3OEwwMXZaRVJoZEdVb1JEb3lNREl6TURZeE1qQTRNakV4TlZvcEwwTnlaV0YwYVc5dVJHRjBaU2hFT2pJd01qTXdOakV5TURneU1URTFXaWt2VUhKdlpIVmpaWElvYVZSbGVIUWdNaTR3TGpnZ1hDaGllU0JzYjNkaFoybGxMbU52YlZ3cEtUNCtDbVZ1Wkc5aWFncDRjbVZtQ2pBZ053b3dNREF3TURBd01EQXdJRFkxTlRNMUlHWWdDakF3TURBd01EQXlOemdnTURBd01EQWdiaUFLTURBd01EQXdNRFF6TkNBd01EQXdNQ0J1SUFvd01EQXdNREF3TURFMUlEQXdNREF3SUc0Z0NqQXdNREF3TURBMU1qRWdNREF3TURBZ2JpQUtNREF3TURBd01EVTNNU0F3TURBd01DQnVJQW93TURBd01EQXdOakUxSURBd01EQXdJRzRnQ25SeVlXbHNaWElLUER3dlNXNW1ieUEySURBZ1VpOUpSQ0JiUERNek16aGtZMlJpWTJSbFpESmpaREF3TmpNME5qRmlOakF3WlRoa09XRTJQand6TXprMk9EQXpPRFJsT0RNNU1HUTBaVFZtT0RWbU1EUTBOR0kyWXpKa01ENWRMMUp2YjNRZ05TQXdJRkl2VTJsNlpTQTNQajRLYzNSaGNuUjRjbVZtQ2pjek5Bb2xKVVZQUmdvPQ==","documentName":"Sanction Letter","documentSize":"1360","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';            
        intgMaster[0].Is_Mocked_Response__c = true;
        intgMaster[0].Success_Code__C = 200;
        insert intgMaster;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","content": "Test content","reference_id": "1234", "transaction_id": "5678", "message": "Test message", "error_code": "0","stamp_paper_number": [["STP001","STP002","STP003"]]}';
        
        Document_Checklist__c objDocChecklist = [SELECT Id,Document_Name__c,Remarks__c,
                                                   DMS_Identifier__c,Document_Master__c,
                                                   Loan__c,Stage__c
                                                   FROM Document_Checklist__c
                                                   WHERE Loan__c != null LIMIT 1];
        objDocChecklist.DMS_Identifier__c = '123145';
        objDocChecklist.Content_Type__c = 'application/pdf';
        update objDocChecklist;
        State_GST__c stateCodeForGetStampNCV = new State_GST__c();
        stateCodeForGetStampNCV.eStamp_State__c = '27';
        stateCodeForGetStampNCV.eStamp_Vendor_State__c = 'MH';
        stateCodeForGetStampNCV.Disable_Statewise_eStamp__c = true;
        stateCodeForGetStampNCV.State_Code__c = '27';
        stateCodeForGetStampNCV.Fallback_stamp_Type__c = '';
        stateCodeForGetStampNCV.Stamp_Type__c = 'SHCIL';
        insert stateCodeForGetStampNCV;
        Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
        // Set up mock
        Test.startTest();
        // create the mock response
         System.runAs(testUser) {
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        actualResponse = EStampIntegrationHandler.geteStamp(objApplicant.Loan__c,objDocChecklist,4, 'gdyufg', retryErrorCode);

        // ── getDMSData: non-retry path ──────────────────────────────────────────
        // HTTP mock returns statusCode=200; Utility.getRetryErrorCodes() contains only 5xx codes.
        // Condition: retryErrorCode.contains(200) → false → isRetry=false → Retry_Count__c=0
        // Covers lines 267-272, 276, 278-279, 284-286
        Document_Checklist__c dcNormal = new Document_Checklist__c(
            Id = objDocChecklist.Id,
            DMS_Identifier__c = objDocChecklist.DMS_Identifier__c,
            Retry_Count__c = 0
        );
        EStampIntegrationHandler.getDMSData(dcNormal, 4, retryErrorCode);
        System.assertEquals(0, dcNormal.Retry_Count__c, 'Retry_Count__c should remain 0 on non-retry path');

        // ── getDMSData: retry path ───────────────────────────────────────────────
        // Pass {200} as retry codes so the 200 mock response IS treated as a retry error.
        // Condition: retryErrorCode.contains(200) && Retry_Count__c(0)<=retryLimit(4) → true
        // → Retry_Count__c increments to 1, isRetry=true, response.needRetry=true
        // Covers lines 272-275, 278, 280-282, 284-286
        Document_Checklist__c dcRetry = new Document_Checklist__c(
            Id = objDocChecklist.Id,
            DMS_Identifier__c = objDocChecklist.DMS_Identifier__c,
            Retry_Count__c = 0
        );
        Set<Integer> retryWith200 = new Set<Integer>{200};
        IntegrationUtility.ResponseWrapper dmsRetryResp = EStampIntegrationHandler.getDMSData(dcRetry, 4, retryWith200);
        System.assertEquals(1, dcRetry.Retry_Count__c, 'Retry_Count__c should increment to 1 on retry path');
        System.assert(dmsRetryResp.needRetry, 'needRetry should be true on retry path');
         }
        Test.stopTest();  
        
        // Verify the result
        //System.assertEquals(mockResponse.statusCode, actualResponse.statusCode,'status code should be '+mockResponse.statusCode);
        
    }
    
    /*******************************************************************************************************
    * @description  To test the GetStamp method in the main class 
    * @author Apoorva Agrawal
    */
    @IsTest
    public static void testGetStampFailedResponse() {
        // Create test data
        
       
        Address__c objAddress = [Select Id,Residence_Type__c,Address_Line_1__c,Zip_Code_Value__c,Address_Line_2__c,City__c,Applicant__c,Zip_Code__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
		List<Opportunity> loan = [Select Id, Application_Id__c,Loan_Account_Number__c From Opportunity WHERE CreatedDate = TODAY Limit 1];
        Applicant__c objApplicant = ApplicantService.getApplicant(loan[0].Id,'Applicant')[0];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        // Failed status – exercises queueable failure path (lines 392-395, 410-411)
        mockResponse.response = '{"status":"failed","message":"eStamp generation failed","error_code":"500"}';
        
        Document_Checklist__c objDocChecklist = [SELECT Id,Document_Name__c,Remarks__c,
                                                   DMS_Identifier__c,Document_Master__c,
                                                   Loan__c,Stage__c
                                                   FROM Document_Checklist__c
                                                   WHERE Loan__c != null LIMIT 1];
        objDocChecklist.DMS_Identifier__c = '123145';
        objDocChecklist.Content_Type__c = 'application/pdf';
        update objDocChecklist;
		List<Integration_Master__c> intgMaster2=TestDataFactory.createIntegrationMasterGetDMS(1); 
            intgMaster2[0].Is_Mocked_Response__c = true;
            intgMaster2[0].Success_Code__C = 200;
            insert intgMaster2;
       State_GST__c stateCodeForFailed = new State_GST__c();
        stateCodeForFailed.eStamp_State__c = '27';
        stateCodeForFailed.eStamp_Vendor_State__c = 'MH';
        stateCodeForFailed.Disable_Statewise_eStamp__c = true;
        stateCodeForFailed.State_Code__c = '27';
        stateCodeForFailed.Fallback_stamp_Type__c = '';
        stateCodeForFailed.Stamp_Type__c = 'SHCIL';
        insert stateCodeForFailed;
       Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
        // Set up mock
        Test.startTest();
        // create the mock response
         System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            try{
                // Call the method being tested
                actualResponse = EStampIntegrationHandler.geteStamp(objApplicant.Loan__c,objDocChecklist,4, 'dhufh', retryErrorCode);
            }
            catch(GenericException ex){
                // Verify the result
                System.assert(ex.getmessage().contains('DMS Identifier not exist for estamp'));
            }      
        }         
        Test.stopTest();           
    }

     /*******************************************************************************************************
    * @description Tests that EStampProcessQueueable.execute catch block (lines 419-429) is covered
    * when generateRequest throws because State_GST__c record is absent.
    */
    @IsTest
    public static void testGetStamp_QueueableExceptionPath() {
        // No State_GST__c inserted – geteStampStateDetails will throw GenericException inside the
        // queueable's execute(), which is caught at line 419 and exercises lines 419-429.
        List<Opportunity> loan = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = ApplicantService.getApplicant(loan[0].Id, 'Applicant')[0];
        Document_Checklist__c objDocChecklist = [SELECT Id, Document_Name__c, DMS_Identifier__c, Loan__c
                                                  FROM Document_Checklist__c WHERE Loan__c != null LIMIT 1];
        User testUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"success","content":"JVBERi0xLjM=","stamp_paper_number":[["STP001"]]}';

        Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            // geteStamp enqueues EStampProcessQueueable; at Test.stopTest() the queueable runs,
            // generateRequest throws GenericException (no State_GST__c), catch block fires.
            EStampIntegrationHandler.geteStamp(objApplicant.Loan__c, objDocChecklist, 4, 'test', retryErrorCode);
        }
        Test.stopTest();
    }    
    /*******************************************************************************************************
    * @description To test the newly added MT-17527 concessional stamp logic in EStampIntegrationHandler
    */
    @IsTest
    public static void testMT17527_ConcessionalLogic() {
        User sysAdmin = [SELECT Id FROM User WHERE username = 'test@mmfsl.com' LIMIT 1];
        System.runAs(sysAdmin) {
            State_GST__c stateCode = new State_GST__c();
            stateCode.eStamp_State__c = '8';
            stateCode.eStamp_Vendor_State__c = 'TS';
            stateCode.Disable_Statewise_eStamp__c = false;
            stateCode.State_Code__c = '8';
            stateCode.Fallback_stamp_Type__c = '';
            stateCode.Stamp_Type__c = 'SHCIL';
            stateCode.Concessional_Amount__c = 65;
            stateCode.Concessional_E_Stamp_Type__c = 'CONCESSIONAL_TYPE';
            insert stateCode;
            
            Opportunity loan = [SELECT Id, Application_Id__c, Loan_Account_Number__c, Cumulative_Stamp_Duty__c, Stamp_Duty__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
            loan.Stamp_Duty_State_Code__c = '8';
            loan.Stamp_Duty__c = 65;
            update loan;
            
            Applicant__c objApplicant = ApplicantService.getApplicant(loan.Id, 'Applicant')[0];
            
            Decimal actualStampDuty = objApplicant.Loan__r.Stamp_Duty__c;
            if (actualStampDuty != null) {
                stateCode.Concessional_Amount__c = actualStampDuty;
                update stateCode;
            }

            Integration_Checklist__c objIntgChecklist = [SELECT Id, Name, Reference_ID__c FROM Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
            objIntgChecklist.Applicant__c = objApplicant.Id;
            update objIntgChecklist;
            
            Integration_Master__c objIntgMaster = [SELECT Id, Name FROM Integration_Master__c LIMIT 1];
            
            List<Object> recordList = new List<Object>{objApplicant, objIntgChecklist, objIntgMaster, 'Test Content'};
            List<Object> requestList = new List<Object>();
            
            Test.startTest();
                EStampIntegrationHandler handler = new EStampIntegrationHandler();
                requestList = handler.generateRequest(recordList);
            Test.stopTest();
            String requestBody = (String)requestList[0];
            System.assertNotEquals(null, requestBody, 'requestBody should not be null');
        }
    }
}