@IsTest
public with sharing class ReassignApprovalControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    
    @TestSetup
    public static void testSetup(){
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;

        Branch__c branch = [Select Id From Branch__c WHERE Branch_Code__c = 'BAN0' LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,
                                     Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c 
                                     WHERE Loan__r.Application_Id__c like: TEST_APP_ID_LIKE];
        
        List<User> salesUsers= new List<User>();
        List<User> underwriterUsers= new List<User>();
        System.runas(new User(Id = Userinfo.getUserId())){
            salesUsers.addAll(TestDataFactory.createTestUsers('Sales', 2));
            underwriterUsers.addAll(TestDataFactory.createTestUsers('Underwriter', 1));
            insert salesUsers;
            insert underwriterUsers;
         }
        List<Approval_Matrix__c> lstApprovalMatrix = new List<Approval_Matrix__c>();
        lstApprovalMatrix.addAll(TestDataFactory.createApprovalMatrix(1,salesUsers[0].Id,branch.Id,'Sales Underwriting','L1','BAU',2000000,4900000));
        lstApprovalMatrix.addAll(TestDataFactory.createApprovalMatrix(1,underwriterUsers[0].Id,branch.Id,'Credit Underwriting','L1','BAU',5000000,100000000));
        lstApprovalMatrix.addAll(TestDataFactory.createApprovalMatrix(1,salesUsers[1].Id,branch.Id,'Credit Underwriting','L1','BAU',5000000,100000000));
        insert lstApprovalMatrix;

        UserRole role = [SELECT Id FROM UserRole WHERE Name = 'Business Head' LIMIT 1];
        System.runAs (new User(id= UserInfo.getUserId())) {
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            testUser.IsActive = true;
            testUser.FirstName = 'TestFirstName';
            testUser.UserRoleId = role.Id;
            Insert testUser;

            User testUser1 = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            testUser1.IsActive = true;
            testUser1.FirstName = 'TestSecondName';
            testUser1.UserRoleId = role.Id;
            Insert testUser1;
            List<PermissionSetAssignment> permissionList1 = new List<PermissionSetAssignment>();
            permissionList1.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList1.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser1.Id));
            permissionList1.add(TestDataFactory.assignPermissionSet('Delegate_Admin',testUser1.Id));
            insert permissionList1;
        }
        
        User usr = [SELECT Id FROM User WHERE FirstName = 'TestFirstName' Order By Createddate Desc LIMIT 1];
        User usr2 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        List<User_Branch__c> userBranch = new List<User_Branch__c>();
        User_Branch__c abmUserBranch1 = new User_Branch__c();
        abmUserBranch1.name = 'ABM User';
        abmUserBranch1.SAP_ID__c = 'TestAdmin';
        abmUserBranch1.User__c = usr.Id;
        abmUserBranch1.Business_Unit__c = '50065853-AUTOMOTIVE LOANS';
        abmUserBranch1.Work_Contract__c = 'BHOAS';
        insert abmUserBranch1;
        
        User_Branch__c abmUserBranch = new User_Branch__c();
        abmUserBranch.name = 'BE-122';
        abmUserBranch.SAP_ID__c = 'BE-122';
        abmUserBranch.User__c = usr2.Id;
        abmUserBranch.Manager__c = abmUserBranch1.Id;
        abmUserBranch.Business_Unit__c = '50065853-AUTOMOTIVE LOANS';
        abmUserBranch.Work_Contract__c = 'ELMV';
        userBranch.add(abmUserBranch);
        insert abmUserBranch;
        test.starttest();
        List<Opportunity> oppys = [Select Id From Opportunity Where Id = :objApplicant.Loan__c ];
        oppys[0].Credit_Approver__c = UserInfo.getUserId();
        oppys[0].StageName = 'Sanction';
        oppys[0].Credit_Underwriting__c  = false;
        oppys[0].Branch__c = branch.Id;
        oppys[0].Sector__c = 'BAU';
        oppys[0].ABM_Code__c = 'TestAdmin';
        Update oppys;
        test.stoptest();
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, objApplicant.Id, objApplicant.Loan__c);
        approvals[0].Type__c = 'Sanction';
        approvals[0].Credit_Underwriting__c = false;
        approvals[0].Submission_Timestamp__c = System.now();
        insert approvals;
        System.runAs(usr2){
            Delegate_Approval__c da = new Delegate_Approval__c();
            da.To_User__c = usr.Id;
            da.From_User__c = usr2.Id;
            da.From_Date_Time__c = System.now().addHours(1); //added by arvind
            da.To_Date_Time__c = Datetime.newInstance(Date.today().addDays(10), Time.newInstance(0,0,0,0)); //added by arvind
            insert da;
        }
    }

    @IsTest
    public static void getUsersFilterTest(){
        String returnStr;
        User usr = new User();
		User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        test.startTest();
        System.runAs(usr1){
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            returnStr = ReassignApprovalController.getUsersFilter(opp.Id);  
        }
        test.stopTest();
        System.Assert.areNotEqual(returnStr, 'No User Found');
    }
    
    @IsTest
    public static void checkAdminDelegatePermissionTest(){
        User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        User usr = new User();
        boolean result = false;
        System.runAs(usr1){
            test.startTest();
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            result = ReassignApprovalController.checkAdminDelegatePermission(opp.Id);
            test.stopTest();
        }
        
        System.Assert.areEqual(result, true);
    }
    
    @IsTest
    public static void reassignApprovernTest(){
        User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        User usr = new User();
        String result;
        System.runAs(usr1){
            test.startTest();
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            result = ReassignApprovalController.reassignApprover(opp.Id, usr1.Id);
            test.stopTest();
        }
        
        System.Assert.areEqual(result, 'Success');
    }
    
    @IsTest
    public static void reassignApprovernExceptionTest(){
        User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        User usr = new User();
        String result;
        System.runAs(usr1){
            try{
            test.startTest();
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            result = ReassignApprovalController.reassignApprover('asdasdasd', usr1.Id);
            boolean checktrue = ReassignApprovalController.checkAdminDelegatePermission('asdasdasd');
            test.stopTest();
             }catch(Exception e){
            System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        	}
        }
        
        System.Assert.areEqual(result, null);
    }
    
    @IsTest
    public static void checkAdminDelegatePermissionExceptionTest(){
        User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        User usr = new User();
        String result;
        System.runAs(usr1){
            try{
            test.startTest();
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            boolean checktrue = ReassignApprovalController.checkAdminDelegatePermission('asdasdasd');
            test.stopTest();
             }catch(Exception e){
            System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        	}
        }
        
        System.Assert.areEqual(result, null);
    }

}