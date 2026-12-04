/**
* @author Yogesh Aidasani
* @date 14/12/2023
* @description Test class for FCUAPIIntegrationHandler
*/
@IsTest
public class FCUAPIIntegrationHandlerTest {
    
    /*******************************************************************************************************
    * @description Test Data Setup
    * @author Yogesh Aidasani
    * @param N/A
    * @param N/A
    */
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Integration_Master__c masterRecord = TestDataFactory.createIntegrationMasterOneAppNotification();
        insert masterRecord;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        
        Opportunity opprt = [SELECT Id,Sanctioned_Loan_Amount__c From Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        opprt.Sanctioned_Loan_Amount__c = 1200000;
        update opprt;
        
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
        objDocChecklist.Category__c = 'FCU';
        Insert objDocChecklist;
        
        
        
        Approval__c approval = TestDataFactory.createFCUApproval(opprt.Id);
        insert approval;
        
        Loan_Approval_Comments__c loanComments = TestDataFactory.createLoanApprovalComments(opprt.Id,approval.Id);
        insert loanComments;
        
    }
    
    /*******************************************************************************************************
    * @description  To test the notifyOneApp method in the main class  
    * @author Apoorva Agrawal
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testnotifyOneApp() { 
        Opportunity loanApplication = [Select Id from Opportunity WHERE CreatedDate = TODAY limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"success":true,"statusCode":"S101","message":"insertion successful","result":{"fcuUniqId":88,"applNo":null},"detail":null}';
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            actualResponse = FCUAPIIntegrationHandler.notifyOneApp(loanApplication.Id,false);
            
            // Verify the result
        	System.assertEquals(mockResponse.statusCode, actualResponse.statusCode,'status code should be '+mockResponse.statusCode);
            
        }
        
        
        Test.stopTest();
    }
    
    /*******************************************************************************************************
    * @description  To Cover FCU Wrapper Class  
    * @author Yogesh Aidasani
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testFCUWrapper() { 
        String testUserId = UserInfo.getUserId();
        String requestString = '{"finalFcuStatus":"FCU Screened","finalFcuRemarks":"","fcuVendorId":"' + testUserId + '","fcuVendorDate":null,"fcuStatusRemarks":null,"fcuStatusReason":"","fcuStatus":"FCU Screened","fcuSamplerId":"' + testUserId + '","fcuSamplerDate":"2023-12-13 10:03:57","fcuInitiatedDate":null,"fcuDocId":"DOC-00006966","fcuApprovedByLevel":"L4","fcuApprovedBy":"Sales L4","fcuApprovalRemarks":null,"fcuApprovalDate":null,"fcuAddlRemarks":"","createdDate":"2023-12-02 13:04:00","createdBy":"Apoorva Agrawal","branch":"Mumbai","applStatus":null,"applRemarks":"Approve the loan application. I am ok with it to proceed ahead","applNo":null,"applDt":"2023-12-02 13:04:00"}';
        test.startTest();
        FCUWrapper wrapper = FCUWrapper.parse(requestString);
        test.stoptest();
        // Verify the result
        System.assertEquals('FCU Screened',wrapper.finalFcuStatus ,'status code should be FCU Screened');
    }
    
    /*******************************************************************************************************
    * @description  To Cover SendbackNotificationAPI  
    * @author Yogesh Aidasani
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testNotifyFCU() { 
        List<Opportunity> loanApplicationList = [Select Id from Opportunity WHERE CreatedDate = TODAY limit 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper actualResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"success":true,"statusCode":"S101","message":"insertion successful","result":{"fcuUniqId":88,"applNo":null},"detail":null}';
        Test.startTest();
        System.runAs(testUser) {
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            //  mockIntegrationUtility.initiateCallout('callout:eStampAPI', new MockHttpResponseGenerator(mockResponse));
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            // Call the method being tested
            SendbackNotificationAPI.notifyFCU(loanApplicationList);            
        }
        
        
        Test.stopTest();
    }
    
    
    /*******************************************************************************************************
    * @description  To Cover Empty Condition  
    * @author Mukund Mundada
    * @param N/A
    * @param N/A
    */
    @IsTest
    public static void testEmpty() {
        List<Object> recordList=new List<Object> ();
        Approval__c approval=null;
        list<Approval__c> approvals=[Select Id from Approval__c WHERE CreatedDate = TODAY];
        Loan_Approval_Comments__c comment= new Loan_Approval_Comments__c ();
        Opportunity loanApplication= [Select Id,Environment__c,Application_Number__c,FCU_Status__c,CreatedBy.Id,DateTimeCreated__c,Branch__r.Branch_Code__c,
                                      CreatedDate,FCU_Manager_Remarks__c,FCU_Vendor__c,FCU_Vendor_Remarks__c,FCU_Sampler__c,FCU_Sampled_Status__c, 
                                      FCU_Sampled_Status_Captured_On__c,FCU_Sampler_Remarks__c,Credit_Approver__r.SAP_ID__c,Credit_Approver__c
                                      from Opportunity WHERE CreatedDate = TODAY limit 1];
        loanApplication.FCU_Sampled_Status_Captured_On__c=system.today();
        loanApplication.Credit_Approver__c=approvals[0].Id;
        List<Document_CheckList__c> document=new List<Document_CheckList__c> ();
        Test.startTest();
        FCUAPIIntegrationHandler FCUAPI=new FCUAPIIntegrationHandler(); 
        list<Object> request=FCUAPI.generateRequest(recordList);
        string jsonData=FCUAPI.dataGenerator(loanApplication, approval,comment , document);
    	Test.stopTest();
        system.assertEquals(null,request);
        system.assertNotEquals(null,jsonData);
        
    }
}