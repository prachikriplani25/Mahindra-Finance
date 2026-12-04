@isTest
public class CheckForDelegationsandEventTest {
    @TestSetup
    public static void testSetup(){
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        Branch__c branch = [Select Id From Branch__c WHERE CreatedDate = TODAY Limit 1];
        Applicant__c objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ];
        Test.StartTest();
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
        
        List<Opportunity> oppys = [Select Id From Opportunity Where Id = :objApplicant.Loan__c ];
        oppys[0].Credit_Approver__c = UserInfo.getUserId();
        oppys[0].StageName = 'Sanction';
        oppys[0].Credit_Underwriting__c  = true;
        oppys[0].Branch__c = branch.Id;
        Update oppys;
        Test.StopTest();
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, objApplicant.Id, objApplicant.Loan__c);
        approvals[0].Type__c = 'Sanction';
        approvals[0].Credit_Underwriting__c = false;
        approvals[0].Approving_Authority_Level__c = 'L6';
        approvals[0].Highest_Sales_Approving_Authority_Level__c = 'L6';
        approvals[0].Credit_Approving_Authority_Level__c = null;
        approvals[0].Approval_Status__c = 'Submitted';
        approvals[0].Approver__c = oppys[0].Credit_Approver__c ;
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
        User_Branch__c abmUserBranchMan = new User_Branch__c();
        abmUserBranchMan.name = 'ABM User';
        abmUserBranchMan.SAP_ID__c = 'TestAdminManager';
        abmUserBranchMan.User__c = UserInfo.getUserId();
        abmUserBranchMan.Work_Contract__c = 'BHOAS';
        insert abmUserBranchMan;

        User_Branch__c abmUserBranch1 = new User_Branch__c();
        abmUserBranch1.name = 'ABM User';
        abmUserBranch1.SAP_ID__c = 'TestAdmin';
        abmUserBranch1.User__c = usr.Id;
        abmUserBranch1.Manager__c = abmUserBranchMan.Id;
        abmUserBranch1.Work_Contract__c = 'BHOAS';
        insert abmUserBranch1;
        
        User_Branch__c abmUserBranch = new User_Branch__c();
        abmUserBranch.name = 'ABM User1';
        abmUserBranch.SAP_ID__c = 'TestAdmin1';
        abmUserBranch.Event__c ='Demotion';
        abmUserBranch.User__c = usr2.Id;
        abmUserBranch1.Manager__c = abmUserBranch1.Id;
        abmUserBranch.Work_Contract__c = 'ELMV';
        insert abmUserBranch;
        System.runAs(usr2){
            Delegate_Approval__c da = new Delegate_Approval__c();
            da.To_User__c = usr.Id;
            da.From_User__c = usr2.Id;
            da.From_Date_Time__c = System.now().addHours(1); //changed by arvind
            da.To_Date_Time__c = Datetime.newInstance(Date.today().addDays(10), Time.newInstance(0,0,0,0)); // changed by arvind
            insert da;
        }
    }

    @IsTest
    public static void testcheckDeligationsandEvent(){
        Opportunity opp = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<ProcessInstanceWorkitem> workItems = [SELECT Id, ActorId 
                                                                FROM ProcessInstanceWorkitem 
                                                                WHERE ProcessInstance.TargetObjectId =: opp.Id 
                                                                WITH USER_MODE ];
		User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        test.startTest();
        
        CheckForDelegationAndEvents.InputVariables cdeInput = new CheckForDelegationAndEvents.InputVariables();
        List<CheckForDelegationAndEvents.OutputVariables> cdeOutput = new List<CheckForDelegationAndEvents.OutputVariables>();
        cdeInput.ApproverId = usr1.Id;
        cdeInput.loanApplication = opp;
        System.runAs(usr1){
            cdeOutput = CheckForDelegationAndEvents.checkDeligationsandEvent(new List<CheckForDelegationAndEvents.InputVariables>{cdeInput});  
        }
        test.stopTest();
        System.assertEquals('Forwarded For Delegation', cdeOutput[0].Event, 'Event Should not Reflect');
    }
    
    @IsTest
    public static void testcheckDeligationsandEventNA(){
        Opportunity opp = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Delegate_Approval__c> da = [SELECT Id FROM Delegate_Approval__c WHERE To_User__r.FirstName = 'TestFirstName'];
        delete da;
        List<ProcessInstanceWorkitem> workItems = [SELECT Id, ActorId 
                                                                FROM ProcessInstanceWorkitem 
                                                                WHERE ProcessInstance.TargetObjectId =: opp.Id 
                                                                WITH USER_MODE ];
		User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        test.startTest();
        
        CheckForDelegationAndEvents.InputVariables cdeInput = new CheckForDelegationAndEvents.InputVariables();
        List<CheckForDelegationAndEvents.OutputVariables> cdeOutput = new List<CheckForDelegationAndEvents.OutputVariables>();
        cdeInput.ApproverId = usr1.Id;
        cdeInput.loanApplication = opp;
        System.runAs(usr1){
            cdeOutput = CheckForDelegationAndEvents.checkDeligationsandEvent(new List<CheckForDelegationAndEvents.InputVariables>{cdeInput});  
        }
        test.stopTest();
        System.assertEquals('Forwarded For Delegation', cdeOutput[0].Event, 'Event Should not Reflect');
    }

    @IsTest
    public static void testcheckDeligationsandEventNegative(){
        Opportunity opp = [SELECT Id FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<ProcessInstanceWorkitem> workItems = [SELECT Id, ActorId 
                                                                FROM ProcessInstanceWorkitem 
                                                                WHERE ProcessInstance.TargetObjectId =: opp.Id 
                                                                WITH USER_MODE ];
		User usr1 = [SELECT Id FROM User WHERE FirstName = 'TestSecondName' Order By Createddate Desc LIMIT 1];
        List<user_branch__c> empMstr = [SELECT Id,Event__c,Event_Reason__c,Sales_User_Level__c,Role_By_Job_Contract__c,
                                        Manager__r.User__c,Manager__r.Sales_User_Level__c,Manager__r.User__r.Name
                                        FROM User_Branch__c 
                                        WHERE User__r.FirstName = 'TestFirstName'  WITH SYSTEM_MODE ORDER BY createdDate];
        empMstr[0].Event__c = 'Separation';
        update empMstr;
        test.startTest();
        
        CheckForDelegationAndEvents.InputVariables cdeInput = new CheckForDelegationAndEvents.InputVariables();
        List<CheckForDelegationAndEvents.OutputVariables> cdeOutput = new List<CheckForDelegationAndEvents.OutputVariables>();
        cdeInput.ApproverId = usr1.Id;
        cdeInput.loanApplication = opp;
        System.runAs(usr1){
            cdeOutput = CheckForDelegationAndEvents.checkDeligationsandEvent(new List<CheckForDelegationAndEvents.InputVariables>{cdeInput});  
        }
        test.stopTest();
        System.assertEquals('Separation', cdeOutput[0].Event, 'Event Should be Separation');
    }
}