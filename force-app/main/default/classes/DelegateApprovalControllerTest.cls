@isTest
public class DelegateApprovalControllerTest {
    @TestSetup
    public static void testSetup(){
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Test.startTest();
        Branch__c branch = [Select Id From Branch__c  WHERE CreatedDate = TODAY Limit 1];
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
        oppys[0].Credit_Approver__c = UserInfo.getUserId();
        oppys[0].StageName = 'Sanction';
        oppys[0].Credit_Underwriting__c  = true;
        oppys[0].Branch__c = branch.Id;
        Update oppys;
        test.stoptest();
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, objApplicant.Id, objApplicant.Loan__c);
        insert approvals;
        
        List<Integration_Master__c> masters = TestDataFactory.createIntegrationMaster(1);
        masters[0].Name = GlobalConstants.FOSNotificationMaster;
        insert masters;

        UserRole role = [SELECT Id FROM UserRole WHERE Name = 'Business Head' LIMIT 1];
        System.runAs (new User(id= UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            testUser.IsActive = true;
            testUser.FirstName = 'TestFirstName';
            testUser.UserRoleId = role.Id;
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            insert permissionList;

            User testUser1 = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            testUser1.IsActive = true;
            testUser1.FirstName = 'TestSecondName';
            testUser1.UserRoleId = role.Id;
            Insert testUser1;
            List<PermissionSetAssignment> permissionList1 = new List<PermissionSetAssignment>();
            permissionList1.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser1.Id));
            permissionList1.add(TestDataFactory.assignPermissionSet('Delegate_Admin',testUser1.Id));
            insert permissionList1;
        }
        
        User usr = [SELECT Id FROM User WHERE FirstName = 'TestFirstName' Order By Createddate Desc LIMIT 1];
        User usr2 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        
        User_Branch__c abmUserBranch1 = new User_Branch__c();
        abmUserBranch1.name = 'ABM User';
        abmUserBranch1.Event__c = 'test';
        abmUserBranch1.SAP_ID__c = 'TestAdmin';
        abmUserBranch1.User__c = usr.Id;
        abmUserBranch1.Work_Contract__c = 'BHOAS';
        insert abmUserBranch1;
        
        User_Branch__c abmUserBranch = new User_Branch__c();
        abmUserBranch.name = 'ABM User1';
        abmUserBranch.Event__c = 'test';
        abmUserBranch.SAP_ID__c = 'TestAdmin1';
        abmUserBranch.User__c = usr2.Id;
        abmUserBranch.Work_Contract__c = 'ELMV';
        insert abmUserBranch;
        System.runAs(usr2){
            Delegate_Approval__c da = new Delegate_Approval__c();
            da.Vertical__c = 'BLM';
            da.To_User__c = usr.Id;
            da.From_User__c = usr2.Id;
            da.From_Date_Time__c = System.now().addHours(1); //changed by arvind
            da.To_Date_Time__c = Datetime.newInstance(Date.today().addDays(10), Time.newInstance(0,0,0,0)); //changed by arvind
            insert da;
        }
    }

    @IsTest
    public static void testCheckDelegateApproval(){
        
        User usr = new User();
		User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        test.startTest();
        
        DelegateApprovalController.DelegateApprovalWrapper daw = new DelegateApprovalController.DelegateApprovalWrapper();
        
        System.runAs(usr1){
            Opportunity opp = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
            daw = DelegateApprovalController.checkDelegateApproval(usr1.Id, System.now().addHours(2), opp.Id);   //changed by arvind
            usr = [SELECT Id FROM User WHERE FirstName = 'TestFirstName' Order By Createddate Desc LIMIT 1];
        }
        
        test.stopTest();
        
        System.Assert.areEqual(daw.delegateApproverPresent, true);
        System.Assert.areEqual(daw.delegatedApprover, usr.Id);
    }
    
    @IsTest
    public static void testCheckDelegateApprovalNegative(){
        User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        User usr = new User();
        DelegateApprovalController.DelegateApprovalWrapper daw = new DelegateApprovalController.DelegateApprovalWrapper();
        System.runAs(usr1){
            Opportunity opp = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
            
        	Delegate_Approval__c da = [SELECT Id, To_Date_Time__c FROM Delegate_Approval__c  WHERE CreatedDate = TODAY LIMIT 1];
        	da.To_Date_Time__c = Datetime.newInstance(Date.today().addDays(4), Time.newInstance(0,0,0,0));
            update da;
            test.startTest();
            daw = DelegateApprovalController.checkDelegateApproval(UserInfo.getUserId(), Datetime.newInstance(Date.today().addDays(13), Time.newInstance(0,0,0,0)), opp.Id); //changed by arvind
            usr = [SELECT Id FROM User WHERE FirstName = 'TestFirstName' Order By Createddate Desc LIMIT 1];
            test.stopTest();
        }
        
        System.Assert.areEqual(daw.delegateApproverPresent, false);
        System.Assert.areNotEqual(daw.delegatedApprover, usr.Id);
    }
}