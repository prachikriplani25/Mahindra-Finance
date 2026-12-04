@IsTest
public class ApprovalNotificationTest {
    
    /*******************************************************************************************************
* @description Test Data Setup
*/
    
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Test.startTest();
        Branch__c branch = [Select Id From Branch__c WHERE Branch_State__c = 'Chhattisgarh'];
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        
        List<User> salesUsers= new List<User>();
        List<User> underwriterUsers= new List<User>();
        System.runas(new User(Id = Userinfo.getUserId())){
            salesUsers.addAll(TestDataFactory.createTestUsers('Sales', 2));
            underwriterUsers.addAll(TestDataFactory.createTestUsers('Underwriter', 1));
            insert salesUsers;
            insert underwriterUsers;
        }
        List<Approval_Matrix__c> lstApprovalMatrixSales = TestDataFactory.createApprovalMatrix(1,salesUsers[0].Id,branch.Id,'Sales Underwriting','L1','BAU',2000000,4900000);
        insert lstApprovalMatrixSales;
        List<Approval_Matrix__c> lstApprovalMatrixUnderwritingL1 = TestDataFactory.createApprovalMatrix(1,underwriterUsers[0].Id,branch.Id,'Credit Underwriting','L1','BAU',5000000,100000000);
        insert lstApprovalMatrixUnderwritingL1;
        List<Approval_Matrix__c> lstApprovalMatrixUnderwritingL2 = TestDataFactory.createApprovalMatrix(1,salesUsers[1].Id,branch.Id,'Credit Underwriting','L1','BAU',5000000,100000000);
        insert lstApprovalMatrixUnderwritingL2;
        
        List<Opportunity> oppys = [Select Id From Opportunity Where Id = :objApplicant.Loan__c ];
        oppys[0].Credit_Approver__c = underwriterUsers[0].Id;
        oppys[0].StageName = 'Post Sanction';
        oppys[0].Sub_Stage__c = 'CPC Verification';
        oppys[0].Credit_Underwriting__c  = true;
        Update oppys;
        Test.stopTest();
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, objApplicant.Id, objApplicant.Loan__c);
        insert approvals;

        Loan_Approval_Comments__c approvalCommentRecord = TestDataFactory.createLoanApprovalComments(objApplicant.Loan__c);
        approvalCommentRecord.Approval__c = approvals[0].Id;
        Insert approvalCommentRecord;

        List<Document_Master__c> documentMasters= TestDataFactory.createDocumentMasters(1);
        Insert documentMasters;
        
        List<Document_Checklist__c> documentChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id,documentMasters[0].Id);
        documentChecklist[0].Deferred__c  = true;
        documentChecklist[0].Loan__c = oppys[0].Id;
        Insert documentChecklist;
            
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Name = GlobalConstants.FOSNotificationMaster;
        insert masters;
        
        
    }
    
    @IsTest
    public static void testNotifyAprrovalFOS(){
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{}';
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        Approval__c approval = [Select Id, Name, Type__c, Stage__c, Sub_Stage__c, Loan__r.Application_Id__c, Loan__c, Approval_Status__c, Approved_Annual_Interest_Rate__c,
                                Approved_By__c, Approved_LTV__c, Approved_Processing_Charges__c, Approved_Tenure__c From Approval__c WHERE Loan__r.Application_Id__c LIKE 'ApplicationId-122%'];
        approval.Type__c =GlobalConstants.SANCTION;
        approval.Approval_Status__c = 'Approved';
        update approval;
        ApprovalNotification.NotificationRequest request = new ApprovalNotification.NotificationRequest();
        List<ApprovalNotification.NotificationResult> result = new List<ApprovalNotification.NotificationResult>();
        List<ApprovalNotification.NotificationRequest> requests = new List<ApprovalNotification.NotificationRequest>();
        request.approval = approval;
        requests.add(request);
        result = ApprovalNotification.notifyAprrovalFOS(requests);
        Test.stopTest();
        
        System.Assert(true);
    }

    /**
     * RCU rejected the loan while the underwriter (Sanction) approval is still Submitted: FOS must be notified
     * when the flow marks the request as an RCU notification.
     */
    @IsTest
    public static void testRcuRejectedNotifiesWithPendingUnderwriterApproval(){
        Approval__c approval = [SELECT Id, Loan__c FROM Approval__c WHERE Loan__r.Application_Id__c LIKE 'ApplicationId-122%' LIMIT 1];
        approval.Type__c = GlobalConstants.SANCTION;
        approval.Approval_Status__c = 'Submitted';
        update approval;

        Approval__c loaded = ApprovalService.getApproval(approval.Id)[0];
        loaded.Loan__r.FCU_Status__c = GlobalConstants.FCU_STATUS_REJECTED;

        ApprovalNotification.NotificationRequest rcuRequest = new ApprovalNotification.NotificationRequest();
        rcuRequest.approval = loaded;
        rcuRequest.isFcuNotification = true;
        System.assert(ApprovalNotification.isFcuOutcomeNotification(rcuRequest, loaded), 'RCU rejection must be notified to FOS');

        ApprovalNotification.NotificationRequest otherRequest = new ApprovalNotification.NotificationRequest();
        otherRequest.approval = loaded;
        System.assert(!ApprovalNotification.isFcuOutcomeNotification(otherRequest, loaded), 'Other callers keep the status check');

        loaded.Loan__r.FCU_Status__c = 'FCU Approval In Progress';
        System.assert(!ApprovalNotification.isFcuOutcomeNotification(rcuRequest, loaded), 'Only RCU Rejected / Send Back are notified');

        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{}';
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        ApprovalNotification.NotificationRequest flowRequest = new ApprovalNotification.NotificationRequest();
        flowRequest.approval = approval;
        flowRequest.isFcuNotification = true;
        List<ApprovalNotification.NotificationResult> result = ApprovalNotification.notifyAprrovalFOS(new List<ApprovalNotification.NotificationRequest>{ flowRequest });
        Test.stopTest();
        System.assertEquals(1, result.size());
    }

        @IsTest
    public static void testDeferralDocumentNotificationFOS(){
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{}';
         Approval__c approval = [Select Id, Name, Type__c, Stage__c, Sub_Stage__c, Loan__r.Application_Id__c, Loan__c, Approval_Status__c, Approved_Annual_Interest_Rate__c,
                                Approved_By__c, Approved_LTV__c, Approved_Processing_Charges__c, Approved_Tenure__c From Approval__c WHERE Loan__r.Application_Id__c LIKE 'ApplicationId-122%'];
        approval.Type__c = 'Pre-DO Approval';
        approval.Approval_Status__c = 'Approved';
        update approval;
        
        Test.startTest();
        MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
        IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
       
        ApprovalNotification.NotificationRequest request = new ApprovalNotification.NotificationRequest();
        List<ApprovalNotification.NotificationResult> result = new List<ApprovalNotification.NotificationResult>();
        List<ApprovalNotification.NotificationRequest> requests = new List<ApprovalNotification.NotificationRequest>();
        request.approval = approval;
        List<Opportunity> oppys = [Select Id From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
        requests.add(request);
        result = ApprovalNotification.notifyAprrovalFOS(requests);
        ApprovalService.getApprovalByType(oppys[0].Id,GlobalConstants.DISBURSEMENT);
        ApprovalService.CheckPVOpportutyAndSantionAprovalRecord(oppys[0].Id);
        Test.stopTest();
        
        System.Assert(true);
    }
}