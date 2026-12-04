/**
* @author Salesforce.com Foundation
* @date 12/07/2023
* @testclass AccountTriggerHandlerTest
* @description Test Class for LoanApprovalController
**/
@IsTest
public class LoanApprovalControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    
    /**
* @description Test data setup
**/
    @TestSetup
    public static void testSetup()
    {
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Test.startTest();
        Branch__c branch = [Select Id From Branch__c Where branch_Code__c = 'BAN0' Limit 1];
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,
                                    Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c 
                                    Where  Loan__r.Application_Id__c like: TEST_APP_ID_LIKE];
         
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
        oppys[0].Credit_Approver__c = UserInfo.getUserId();
        oppys[0].StageName = 'Sanction';
        oppys[0].Credit_Underwriting__c  = true;
        oppys[0].Branch__c = branch.Id;
        Update oppys;
        Test.stopTest();
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, objApplicant.Id, objApplicant.Loan__c);
        insert approvals;
        
        Folder f = [Select Id from Folder where Name = 'Shared Documents' LIMIT 1];
        
        Document objDocument = new Document();
        objDocument.Name = 'Mahindra Finance';
        objDocument.FolderId = f.Id;
        insert objDocument;
        
        Loan_Approval_Comments__c objLoanApprovalComments = new Loan_Approval_Comments__c();
        objLoanApprovalComments.Comments__c = 'Test';
        objLoanApprovalComments.Loan__c = oppys[0].Id;
        objLoanApprovalComments.Approval__c = approvals[0].Id;
        insert objLoanApprovalComments;
        
        List<Loan_Asset__c> lstLoanAsset = TestDataFactory.createloanAssetRecords(1);
        lstLoanAsset[0].Loan__c = oppys[0].Id;
        insert lstLoanAsset;
        
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Name = GlobalConstants.FOSNotificationMaster;
        insert masters;
        
        List<User> lstSysAdminUser;
        System.runas(new User(Id = Userinfo.getUserId())){
            lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
            lstSysAdminUser[0].IsActive = true;
            insert lstSysAdminUser;
         }
        // Permission Set Assignment data
        List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
        List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
        // Check and assign missing permission sets to users
       
        List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
            SELECT AssigneeId FROM PermissionSetAssignment 
            WHERE PermissionSet.Name IN ('Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access') 
        ) and (ID =:lstSysAdminUser[0].Id OR ID =: salesUsers[0].Id OR ID =:underwriterUsers[0].Id)];
        
        System.runAs( lstSysAdminUser[0]){
            
            for (User user : usersWithoutPermissionSets) {
                permAssignList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', user.Id));
                permAssignList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', user.Id)); 
                 
        }
            insert permAssignList;
            
            
        }
      
        
    }
    
    @IsTest
    public static void testGetApprovals()
    {
        List<User> lstSysAdminUser = [Select Id from User where Username LIKE '%test@test%' AND Profile.Name = 'Sales' LIMIT 1];
        lstSysAdminUser[0].IsActive = true;
        update lstSysAdminUser;
        Opportunity loan = [Select Id From Opportunity where  Application_Id__c like: TEST_APP_ID_LIKE Limit 1]; 
        System.runAs(lstSysAdminUser[0]){
            loan.ownerId = lstSysAdminUser[0].Id;
            update loan;        
            Test.startTest();
            LoanApprovalController approvalController = new LoanApprovalController();
            LoanApprovalController.loanId = [Select Id From Opportunity Limit 1].Id;
            List<Approval__c> approvals = LoanApprovalController.getApprovals();
            System.Assert(approvals.size() > 0);
            Test.stopTest();
        }
    }
    
   
    
    /**
    * @description create and approve approval process
    * @param loanId loan application id to generate approval process 
    */
    private static void approveProcess(id loanId)
    {
        ProcessInstance approvalInstence = [SELECT Id, Status FROM ProcessInstance WHERE TargetObjectId = :loanId WITH USER_MODE LIMIT 1];
        List<Approval.ProcessWorkitemRequest> reqs = new list<Approval.ProcessWorkitemRequest>();
        for(ProcessInstanceWorkitem workItem  : [Select Id from ProcessInstanceWorkitem where ProcessInstanceId = :approvalInstence.Id]){
            Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
            req.setComments('Approved');
            req.setAction('Approve');
            req.setWorkitemId(workItem.Id);
            req.setNextApproverIds(new Id[] {UserInfo.getUserId()});
            reqs.add(req);
        }
        
        Approval.ProcessResult[] approveResult =  Approval.process(reqs);
       
    }
}