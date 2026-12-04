/**
** @author        Abdul Hussain
** @date          08/05/2025
** @description   Test class for ValidateBankAccountIntegrationHandler
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            08/05/2023     UDBTEY-467      Initial Version
**
*/
@IsTest
public class ValidateBankAccountIntegHandlerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    /**
     * @description testsetup
     */
    @testSetup
    public static void testSetup(){
        Integration_Master__c intgMaster = TestDataFactory.createIntegrationMasterPennyDrop();
        insert intgMaster;
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        List<Banking_Detail__c> bankingDetails=TestDataFactory.createBankingDetail(1,null);
        insert bankingDetails;
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
    }

    /*====================================================================================
    @author Abdul Hussain
    @description : To test the validateBankDetails method in the ValidateBankAccountIntegrationHandler class
    ===========================================================================================*/
    @IsTest
    public static void testValidateBankingDetails() {
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            // Create test data
            Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c from Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Banking_Detail__c bankingDetail = [Select Id from Banking_Detail__c WHERE Applicant__c =:objApplicant.Id LIMIT 1];
    
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.PENNYDROP_INTEGRATION_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c
                                                        WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            objIntgChecklist.Applicant__c = objApplicant.Id;
            update objIntgChecklist;
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"request_id": "9157c1ea-ae4a-4e25-b8bc-64f75e191390"}';
            
            // Set up mock
            Test.startTest();
            // create the mock response
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            IntegrationUtility.ResponseWrapper actualResponse = ValidateBankAccountIntegrationHandler.validateBankDetails( objApplicant.Id, bankingDetail.Id);
            
            Test.stopTest();  
            
            // Verify the result
            System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
        }
    }
    
    /*====================================================================================
    @author Apoorva
    @description To test the handler methods  in the ValidateBankAccountIntegrationHandler class
    ===========================================================================================*/
    @IsTest
    public static void testHandlerMethods() {
        // Create test data
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c from Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Banking_Detail__c bankingDetail = [Select Id from Banking_Detail__c WHERE Applicant__c =:objApplicant.Id LIMIT 1];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name from Integration_Checklist__c WHERE Is_Latest__c = true LIMIT 1];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE Http_Method__c = 'POST' LIMIT 1];
        
        // Add test data to a list
        List<Object> recordList = new List<Object>{objApplicant,bankingDetail, objIntgChecklist, objIntgMaster};
            Test.startTest();
        // Call the method being tested
        ValidateBankAccountIntegrationHandler handler = new ValidateBankAccountIntegrationHandler();
        // calling handler methods which are not implemented
        List<String> validationResult = handler.validateInputData(recordList);
        List<sObject> requestList = handler.generatePlatformEvents(recordList);
        handler.callbackService(new List<Integration_Checklist__c>{objIntgChecklist},null);
        handler.beforeUpdateService(objIntgChecklist,null);
        List<Object> emptyRequestList = handler.generateRequest(new List<Object>());
        Test.stopTest();
        System.assertEquals(null,requestList);
        System.assertEquals(1,validationResult.size());
    }
     /*====================================================================================
    @author Abdul Hussain
    @description : To test testValidateBankingDetailsFailure
    ===========================================================================================*/
    @IsTest
    public static void testValidateBankingDetailsFailure() {
        System.runas(new User(id = UserInfo.getUserId())){
            // Set up mock
            Test.startTest();
            // Call the method being tested
            try{
             IntegrationUtility.ResponseWrapper actualResponse = ValidateBankAccountIntegrationHandler.validateBankDetails( null,null);
            }catch(GenericException ex){
                System.assert(ex.errorCode == 'ER0007','error code should be ER0007');
            }        
            Test.stopTest(); 
        }
    }

    /*====================================================================================
    @author Abdul Hussain
    @description To test ER0019 when the banking detail Id does not match any record
    ===========================================================================================*/
    @IsTest
    public static void testValidateBankDetailsThrowsER0019WhenBankDetailNotFound() {
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            // Create and delete a banking detail so the Id is valid-format but no longer in DB
            List<Banking_Detail__c> bdList = TestDataFactory.createBankingDetail(1, applicant.Id);
            insert bdList;
            Id ghostBankDetailId = bdList[0].Id;
            delete bdList[0];

            Test.startTest();
            try {
                ValidateBankAccountIntegrationHandler.validateBankDetails(applicant.Id, ghostBankDetailId);
                System.assert(false, 'Expected GenericException ER0019 to be thrown');
            } catch (GenericException ex) {
                System.assertEquals('ER0019', ex.errorCode, 'Error code should be ER0019 when bank detail not found');
            }
            Test.stopTest();
        }
    }

    /*====================================================================================
    @author Abdul Hussain
    @description To test  ER0022 when no Applicant__c record exists for the given Id
    ===========================================================================================*/
    @IsTest
    public static void testValidateBankDetailsThrowsER0022WhenApplicantNotFound() {
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Banking_Detail__c bd = [SELECT Id FROM Banking_Detail__c LIMIT 1];
            // Create and delete an applicant to get a valid-format but non-existent Id
            Applicant__c applicant = [SELECT Id, Loan__c FROM Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            List<Applicant__c> ghostList = TestDataFactory.createLoanApplicant(1, applicant.Loan__c);
            insert ghostList;
            Id ghostApplicantId = ghostList[0].Id;
            delete ghostList[0];

            Test.startTest();
            try {
                ValidateBankAccountIntegrationHandler.validateBankDetails(ghostApplicantId, bd.Id);
                System.assert(false, 'Expected GenericException ER0022 to be thrown');
            } catch (GenericException ex) {
                System.assertEquals('ER0022', ex.errorCode, 'Error code should be ER0022 when applicant not found');
            }
            Test.stopTest();
        }
    }

    /*====================================================================================
    @author Abdul Hussain
    @description To test BankDetailsResponse With No RequestId
    ===========================================================================================*/
    @IsTest
    public static void testValidateBankDetailsResponseWithNoRequestId() {
        User u = [SELECT Id FROM User WHERE firstName LIKE 'test%' ORDER BY CreatedDate DESC LIMIT 1];
        System.runAs(u) {
            Applicant__c applicant = [SELECT Id FROM Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Banking_Detail__c bd = [SELECT Id, Penny_Drop_Status__c FROM Banking_Detail__c WHERE Applicant__c = :applicant.Id LIMIT 1];

            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{}'; // no request_id in response

            Test.startTest();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            ValidateBankAccountIntegrationHandler.validateBankDetails(applicant.Id, bd.Id);
            Test.stopTest();

            Banking_Detail__c refreshed = [SELECT Penny_Drop_Status__c FROM Banking_Detail__c WHERE Id = :bd.Id];
            System.assertNotEquals(GlobalConstants.PENNYDROP_IN_PROGRESS, refreshed.Penny_Drop_Status__c,
                'Penny_Drop_Status__c must not be set to In Progress when response has no request_id');
        }
    }

}