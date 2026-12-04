/**
 * @description Test class for UserBranchMappingInvocable
 * @author Abdul Hussain
 * @date 30/05/2025
 */
@isTest
public with sharing class UserBranchMappingInvocableTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    private static final String TEST_APP_ID = 'ApplicationId-122';

        /**
* @description isAssignmentDone default set to false
**/
    static boolean isAssignmentDone = false;
    
    /**
* @description Test setup for test methods
**/
    @testSetup
    public static void testSetup(){
        // Create test data
        List<Branch__c> lstBranch = TestDataFactory.createBranch(1);
                 
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        
        List<User> lstContractUser = TestDataFactory.createTestUsers('Contract Manager', 1);
        lstContractUser[0].IsActive = true;
        lstContractUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        insert lstContractUser;
        User objCurrentUser = [Select Id from User where Id=:UserInfo.getUserId()];
        
        // Create users in bulk
        List<User> lstUnderwriterUser = TestDataFactory.createTestUsers('Underwriter', 3);
        List<User> lstSalesUser = TestDataFactory.createTestUsers('Sales', 4);
        List<User> lstCurrentUser = [Select Id from User where Id =:UserInfo.getUserId()];
        
        for (User user : lstUnderwriterUser) {
            user.IsActive = true;
        }
        for (User user : lstSalesUser) {
            user.IsActive = true;
        }
        insert lstUnderwriterUser;
        insert lstSalesUser;
        
        
        // Permission Set Assignment data
        List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
        List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
        // Check and assign missing permission sets to users
        List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
            SELECT AssigneeId FROM PermissionSetAssignment 
            WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions','All_Objects_Fields_Read_Access','FCU_OneApp_Permission') 
        ) and (ID =:lstSalesUser OR ID=:lstUnderwriterUser OR ID =:lstSysAdminUser OR ID =:lstContractUser or ID =:UserInfo.getUserId())];
        
        System.runAs( lstSysAdminUser[0]){
            UserRole testRole = new UserRole(
                Name = 'Test Role'
            );
            insert testRole;
        	lstSysAdminUser[0].UserRoleId = testRole.Id;
            lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
            update lstSysAdminUser[0];
            List<PermissionSet> permissionSets = [Select Id from PermissionSet where Name in ('All_Objects_Fields_Write_Access',
                                                                                                 'Master_Data_Write_Permission',
                                                                                                 'Admin_Permissions',
                                                                                                 'Apex_Metadata_Permission_Set','FCU_OneApp_Permission')];
                
              
                
            for (User user : usersWithoutPermissionSets) {
                for(PermissionSet pSet: permissionSets){
                    PermissionSetAssignment assignment = new PermissionSetAssignment();
                    assignment.AssigneeId = user.Id;
                    assignment.PermissionSetId = pSet.Id;
                    permAssignList.add(assignment);
                }
            }
            Database.SaveResult[] srList = Database.insert(permAssignList, false);
            
      

        insert lstBranch;
        
        User_Branch__c testUserBranch = new User_Branch__c(Name='userBranch',Work_Contract__c = 'ALMVNM',SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000))));
        insert testUserBranch;
            
            List<Account> accRec = TestDataFactory.createAccountRecords(1);
            accRec[0].Type = 'Sampler';
            Insert accRec;
            
            // Create a test contact related to the account
           Contact  testContact = new Contact(
                FirstName = 'John',
                LastName = 'Doe',
                AccountId = accRec[0].Id
            );
            insert testContact;
            
          /*  List<User> lstPortalUser = TestDataFactory.createTestUsers('FCU Portal User', 1);
            lstPortalUser[0].IsActive = true;
            lstPortalUser[0].ContactId = testContact.Id;
            insert lstPortalUser;*/
        
        }        
        List<Opportunity> oppList;
        System.runAs(lstSysAdminUser[0]){
            oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].Application_Id__c = TEST_APP_ID;
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Credit decision';
        oppList[0].Credit_Approver__c = lstSalesUser[0].Id;
        oppList[0].Branch__c = lstBranch[0].Id;
        oppList[0].Credit_Underwriting__c = true;
        oppList[0].Group_Exposure__c = 8000000;
        oppList[0].New_Business_Unit_Name__c = 'BAU';
       // oppList[0].FCU_Vendor_Remarks__c = '';
        oppList[0].BE_Code__c = '30210';
        insert  oppList;  
        List<BRE_Output__c> breList =  TestDataFactory.createBREOutputRecords(1, oppList[0].Id);
		insert breList;

        List<Approval_Matrix__c> lstApprovalMatrixAbm = TestDataFactory.createApprovalMatrix(1,lstSalesUser[0].Id,lstBranch[0].Id,'Sales Underwriting','L1','BAU',null,null);
        insert lstApprovalMatrixAbm;   
         List<Approval_Matrix__c> lstApprovalMatrixAbmFCU = TestDataFactory.createApprovalMatrix(1,lstSalesUser[0].Id,lstBranch[0].Id,'FCU','L1','BAU',null,null);
        insert lstApprovalMatrixAbmFCU; 
        List<Approval_Matrix__c> lstApprovalMatrixSales = TestDataFactory.createApprovalMatrix(1,lstSalesUser[1].Id,lstBranch[0].Id,'Sales Underwriting','L2','BAU',2000000,4900000);
        insert lstApprovalMatrixSales;
        List<Approval_Matrix__c> lstApprovalMatrixSalesHead = TestDataFactory.createApprovalMatrix(1,lstSalesUser[2].Id,lstBranch[0].Id,'Sales Underwriting','L3','BAU',2000000,4900000);
        insert lstApprovalMatrixSalesHead;
        List<Approval_Matrix__c> lstApprovalMatrixSalesHead1 = TestDataFactory.createApprovalMatrix(1,lstSalesUser[3].Id,lstBranch[0].Id,'Sales Underwriting','L4','BAU',5000000,100000000);
        insert lstApprovalMatrixSalesHead1;
        
        List<Approval_Matrix__c> lstApprovalMatrixUnderwritingL1 = TestDataFactory.createApprovalMatrix(1,lstUnderwriterUser[0].Id,lstBranch[0].Id,'Credit Underwriting','L1','BAU',5000000,100000000);
        insert lstApprovalMatrixUnderwritingL1;
        
        List<Approval_Matrix__c> lstApprovalMatrixUnderwritingL2 = TestDataFactory.createApprovalMatrix(1,lstUnderwriterUser[1].Id,lstBranch[0].Id,'Credit Underwriting','L2','BAU',5000000,100000000);
        insert lstApprovalMatrixUnderwritingL2;
        
        List<Approval_Matrix__c> lstApprovalMatrixUnderwritingL6 = TestDataFactory.createApprovalMatrix(1,lstUnderwriterUser[2].Id,lstBranch[0].Id,'Credit Underwriting','L6','BAU',5000000,100000000);
        insert lstApprovalMatrixUnderwritingL6;
        
        List<Approval_Matrix__c> lstApprovalMatrixUnderwritingL11 = TestDataFactory.createApprovalMatrix(1,UserInfo.getUserId(),lstBranch[0].Id,'Credit Underwriting','L1','BAU',5000000,100000000);
        insert lstApprovalMatrixUnderwritingL11;
       
        List<Approval_Matrix__c> lstApprovalMatrixEscalation = TestDataFactory.createApprovalMatrix(1,UserInfo.getUserId(),lstBranch[0].Id,'Escalation','L1','BAU',5000000,100000000);
        insert lstApprovalMatrixEscalation;
        } 
        List<Approval_Matrix__c> approvalMatrixList = [Select Id, RecordType.Name, Approving_Authority_Level__c, User__r.Name, Vertical_Sector__c, Product__c, Branch__r.Name from Approval_Matrix__c WHERE CreatedDate = TODAY];
        System.runAs(lstSysAdminUser[0]){
            
            List<Approval__c> lstApprovals = new List<Approval__c>();
            
            lstApprovals.addAll(TestDataFactory.createApprovals(1, null, oppList[0].Id));
            lstApprovals[0].Approval_Status__c = 'Submitted';
            lstApprovals[0].Referred_To__c = UserInfo.getUserId();
            insert lstApprovals;
        
        
        List<Loan_Asset__c> lstLoanAsset = TestDataFactory.createloanAssetRecords(1);
        lstLoanAsset[0].Loan__c = oppList[0].Id;
        insert lstLoanAsset;
        } 
    }

    @IsTest
    static void testgetUserMappingRecords(){
        List<Opportunity> oppList = [SELECT Id,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,Branch__c,
                                    Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User objSalesUser = [Select Id from User where Profile.Name='Sales' AND isActive = true  LIMIT 1];
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];

        System.runAs(objSysAdminUser){
            User_Branch_Mapping__c sobj = new User_Branch_Mapping__c();
            sobj.Role__c = 'C1';
            sobj.Branch__c = oppList[0].Branch__c;
            sobj.User__c = objSalesUser.Id;
            sobj.Approval_Assigned_On__c = system.now();
            sobj.Type__c = 'Credit Manager';
            sobj.Is_Active__c = true;
            insert sobj;
        }
        List<UserBranchMappingInvocable.UserBrancMappingRequestInput> inputs = new List<UserBranchMappingInvocable.UserBrancMappingRequestInput>();
        UserBranchMappingInvocable.UserBrancMappingRequestInput input = new UserBranchMappingInvocable.UserBrancMappingRequestInput();
        input.roles = new List<String>{'C1'};
        input.type = 'Credit Manager';
        inputs.add(input);
        List<UserBranchMappingInvocable.UserBrancMappingOutput> outputList = UserBranchMappingInvocable.getUserMappingRecords(inputs);
        System.assertNotEquals(null, outputList[0].userBranchMappings, 'User branch mappings should not be null');
        System.assertEquals(1, outputList[0].userBranchMappings.size(), 'User branch mappings size should be 1');          
      
    }    
}