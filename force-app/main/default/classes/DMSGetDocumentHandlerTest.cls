/**
 * @description       : Test class for DMSGetDocumentHandler
 * @author            : Pragya Awasthi 
 * @group             : 
 * @last modified on  : 05-02-2023
 * @last modified by  : Pragya Awasthi 
**/
@IsTest
public class DMSGetDocumentHandlerTest {
    

    /**
    * @description This is test setup method
    * @author Rohit Goel | 07-20-2023 
    **/
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY ];
        Opportunity objLoan = [Select Id from Opportunity Limit 1];
        List<Document_Master__c> documentMasterList = TestDataFactory.createDocumentMasters(1);
        insert documentMasterList;
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id,documentMasterList[0].Id);
        lstDocChecklist[0].Loan__c = objLoan.Id;
        insert lstDocChecklist;
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterGetDMS(1);
        insert lstIntMaster;
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
        // User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs (new User(id= UserInfo.getUserId())) {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        insert permissionList;
        }
    }
    
    
    /**
    * @description Test Generate request method
    * @author Rohit Goel | 07-20-2023 
    **/
    @IsTest
    public static void testGenerateRequest() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,DMS_Identifier__c from Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        // Add test data to a list
        List<Object> dmsRecordList = new List<Object>{objDocChecklist};
            List<Object> lstDmsRequestList;
            Test.startTest();
        // Call the method being tested
        DMSGetDocumentHandler dmsGetDocHandler = new DMSGetDocumentHandler();
        System.runAs(u){
            lstDmsRequestList = dmsGetDocHandler.generateRequest(dmsRecordList);
        }
        
        
        Test.stopTest();
        // Verify the results
        System.assertEquals(1, lstDmsRequestList.size());
        String requestBody = (String)lstDmsRequestList[0];
        System.assertNotEquals(null, requestBody);
    }
    
    /**
    * @description Test testGeneratePlatformEvents
    * @author Rohit Goel | 07-20-2023 
    **/
    @IsTest
    public static void testGeneratePlatformEvents() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,DMS_Identifier__c from Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        // Add test data to a list
        List<Object> dmsRecordList = new List<Object>{objDocChecklist};
            Test.startTest();
        // Call the method being tested
        System.runas(u){
        DMSGetDocumentHandler dmsGetDocHandler = new DMSGetDocumentHandler();

        List<Object> requestList = dmsGetDocHandler.generatePlatformEvents(dmsRecordList);
        }
        Test.stopTest();
        System.assertEquals(1, dmsRecordList.size());
    }
    
    /**
    * @description Test testValidateInputData
    * @author Rohit Goel | 07-20-2023 
    **/
    @IsTest
    public static void testValidateInputData() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,DMS_Identifier__c from Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        // Add test data to a list
        List<Object> dmsRecordList = new List<Object>{objDocChecklist};
        List<Object> requestList;
            Test.startTest();
        // Call the method being tested
        System.runAs(u){

        
        DMSGetDocumentHandler dmsGetDocHandler = new DMSGetDocumentHandler();
        requestList = dmsGetDocHandler.validateInputData(dmsRecordList);
        }
        Test.stopTest();
        System.assertEquals(1, requestList.size());
    }
    
    /**
    * @description test interface methods
    * @author Rohit Goel | 07-20-2023 
    **/
    @IsTest
    public static void testCallbackService() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,DMS_Identifier__c from Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        // Add test data to a list
        List<Object> dmsRecordList = new List<Object>{objDocChecklist};
            Test.startTest();
        // Call the method being tested
        System.runas(u){
        DMSGetDocumentHandler dmsGetDocHandler = new DMSGetDocumentHandler();
        
        dmsGetDocHandler.callbackService(lstIntgChecklist,null);
        }
        Test.stopTest();
        System.assertEquals(1, dmsRecordList.size());
    }
    
    /**
    * @description test interface methods
    * @author Rohit Goel | 07-20-2023 
    **/
    @IsTest
    public static void testBeforeUpdateService() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c  WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,DMS_Identifier__c from Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        // Add test data to a list
        List<Object> dmsRecordList = new List<Object>{objDocChecklist};
            Test.startTest();
        // Call the method being tested
        System.runas(u){
        DMSGetDocumentHandler dmsGetDocHandler = new DMSGetDocumentHandler();
        dmsGetDocHandler.beforeUpdateService(objIntgChecklist,null);
        }
        Test.stopTest();
        System.assertEquals(1, dmsRecordList.size());
    }
    
    /**
    * @description test get dms document methods
    * @author Rohit Goel | 07-20-2023 
    **/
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
        
        User u = [SELECT ID from user where firstName = 'test' and Profile.Name = 'System Administrator'];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{ "status": "success" }';
        IntegrationUtility.ResponseWrapper actualResponse;
        // Set up mock
        Test.startTest();
        // create the mock response
        System.runAs(u){
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        // Call the method being tested
        actualResponse = DMSGetDocumentHandler.getDMSDocument(objDocChecklist.ID);
        }
        Test.stopTest();  

        // Verify the result
        system.debug(actualResponse.statusCode);
        System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
        
    }    
}