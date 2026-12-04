@isTest
public class ReportControllerTest {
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
        
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Credit decision';
        oppList[0].Credit_Approver__c = lstSalesUser[0].Id;
        oppList[0].Branch__c = lstBranch[0].Id;
        oppList[0].Credit_Underwriting__c = true;
        oppList[0].Group_Exposure__c = 8000000;
        oppList[0].New_Business_Unit_Name__c = 'BAU';
        oppList[0].FCU_Vendor_Remarks__c = '';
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
    static void testgenerateCamReport() {
        
        List<Opportunity> oppList = [Select Id,Name,Branch__c,Sector__c from Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Approval__c> lstApproval = getApprovals(oppList[0].Id);
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        
        String strRecordId = String.valueOf(oppList[0].Id);
        Test.startTest();
        System.runAs(objSysAdminUser){
            try{
                Blob camPDF = Blob.valueOf('Test PDF content');  
                ContentVersion conVer = new ContentVersion();
                conVer.PathOnClient = 'CamReport.pdf';
                conVer.Title = 'CamReport';
                conVer.FirstPublishLocationId = oppList[0].Id;
                conVer.VersionData = camPDF;
                insert conVer;
                
                ReportController.generateCamReport(oppList[0].Id,'Sales','Personal_Loan');
            }catch(Exception e){
                System.AssertEquals(e.getMessage(), 'Methods defined as TestMethod do not support getContent call');
            }
        }
        Test.stopTest();
    }
    @IsTest
    static void testgenerateCamReport2() {
        
        List<Opportunity> oppList = [Select Id,Name,Branch__c,Sector__c from Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Approval__c> lstApproval = getApprovals(oppList[0].Id);
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        
        String strRecordId = String.valueOf(oppList[0].Id);
        Test.startTest();
        System.runAs(objSysAdminUser){
            try{
                ReportController.generateCamReport(oppList[0].Id,'Sales','Vehicle_Loan');
            }catch(Exception e){
                System.AssertEquals(e.getMessage(), 'Methods defined as TestMethod do not support getContent call');
            }
        }
        Test.stopTest();
    }
    @IsTest
    static void testgetReportDetails() {
         Test.startTest();
        List<Opportunity> oppList = [Select Id,Name,Branch__c,Sector__c from Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        oppList[0].Sector__c = 'BFE';
        oppList[0].Contract_Type__c = 'Sale_Purchase';
        update oppList;
        List<Approval__c> lstApproval = getApprovals(oppList[0].Id);
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        List<Applicant__c> appl = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        insert appl;

        List<Document_Master__c> docMaster = TestDataFactory.createDocumentMasters(2);
        docMaster[0].Document_Name__c = 'Bureau Report';
        docMaster[1].Document_Name__c = 'Valuation Report';
        insert docMaster;
        List<Document_Checklist__c> docChecklist =  TestDataFactory.createDocumentChecklist(2,Appl[0].Id, docMaster[0].Id);
        docChecklist[0].Loan__c = oppList[0].Id;
        docChecklist[0].Document_Name__c = 'Bureau Report';
        docChecklist[1].Loan__c = oppList[0].Id;
        docChecklist[1].Document_Name__c = 'Valuation Report';
        insert docChecklist;
        
        
        String strRecordId = String.valueOf(oppList[0].Id);
       
        System.runAs(objSysAdminUser){
            try{
                ReportController.getReportDetails(oppList[0].Id,'Sales');
            }catch(Exception e){
                System.AssertEquals(e.getMessage(), 'Methods defined as TestMethod do not support getContent call');
            }
        }
        Test.stopTest();
    }
    @IsTest
    static void testgetReportDetails2() {
        Test.startTest();
        List<Opportunity> oppList = [Select Id,Name,Branch__c,Sector__c from Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        oppList[0].Sector__c = 'BFE';
        oppList[0].Contract_Type__c = 'New';
        update oppList;

        

        List<Approval__c> lstApproval = getApprovals(oppList[0].Id);
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        List<Applicant__c> appl = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        insert appl;

        List<Document_Master__c> docMaster = TestDataFactory.createDocumentMasters(2);
        docMaster[0].Document_Name__c = 'Bureau Report';
        docMaster[1].Document_Name__c = 'Valuation Report';
        insert docMaster;
        List<Document_Checklist__c> docChecklist =  TestDataFactory.createDocumentChecklist(2,Appl[0].Id, docMaster[0].Id);
        docChecklist[0].Loan__c = oppList[0].Id;
        docChecklist[0].Document_Name__c = 'Bureau Report';
        docChecklist[1].Loan__c = oppList[0].Id;
        docChecklist[1].Document_Name__c = 'Valuation Report';
        insert docChecklist;
        
        
        String strRecordId = String.valueOf(oppList[0].Id);
        
        System.runAs(objSysAdminUser){
            try{
                ReportController.getReportDetails(oppList[0].Id,'Sales');
            }catch(Exception e){
                System.AssertEquals(e.getMessage(), 'Methods defined as TestMethod do not support getContent call');
            }
        }
        Test.stopTest();
    }

    private static List<Approval__c> getApprovals(Id opportunityId){
        return [SELECT Id,BE_Sanction_Remarks__c,Approver__c ,Type__c,Loan__r.StageName,Loan__r.Disbursement_Type__c,Loan__r.TA_Ref_Balance__c,Loan__r.TA_Ageing__c,Disbursement_Resubmission_Flag__c,Credit_Underwriting__c,Referred_To__c,Loan__r.Credit_Approver__c,Approval_Status__c, Approved_Annual_Interest_Rate__c, Approved_LTV__c, Approved_Processing_Charges__c,
                Approved_Tenure__c, Approving_Authority_Level__c, Comments__c, Offered_Annual_Interest_Rate__c ,Credit_Approving_Authority_Level__c,Loan__r.Sanctioned_Loan_Amount__c,
                Offered_LTV__c, Offered_Processing_Charges__c, Offered_Tenure__c, Requested_Annual_Interest_Rate__c,
                Requested_LTV__c, Requested_Processing_Charges__c, Requested_Tenure__c, Tag__c,Escalate_To__c,Approval_Escalation_Trigger_Time__c,
                Require_Approver_Action__c
                FROM Approval__c
                WHERE Loan__c = :opportunityId WITH SYSTEM_MODE];
    }
}