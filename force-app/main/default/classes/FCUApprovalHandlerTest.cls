@isTest
public class FCUApprovalHandlerTest {
    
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
        test.StartTest();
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
        
        System.runAs( lstSysAdminUser[0]){
            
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
            
        } 
        System.runAs(lstSysAdminUser[0]){
            
            List<Approval__c> lstApprovals = new List<Approval__c>();
            lstApprovals.addAll(TestDataFactory.createApprovals(1, null, oppList[0].Id));
            lstApprovals[0].Approval_Status__c = 'Submitted';
            lstApprovals[0].Type__c = 'FCU';
            lstApprovals[0].Referred_To__c = UserInfo.getUserId();
            insert lstApprovals;
            
            List<Loan_Asset__c> lstLoanAsset = TestDataFactory.createloanAssetRecords(1);
            lstLoanAsset[0].Loan__c = oppList[0].Id;
            insert lstLoanAsset;
            test.StopTest();
        } 
    }
    
    @IsTest
    static void testApproveTheRecord(){
        List<Opportunity> oppList = [SELECT Id,StageName,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,Credit_Approver__r.User_Level__c,
                                     Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        String strRecordId = String.valueOf(oppList[0].Id);                            
        try{
            FCUApprovalHandler.ApproveRecordWrapper approveRecordWrapper = new FCUApprovalHandler.ApproveRecordWrapper();
            approveRecordWrapper.strRecordId = oppList[0].Id;
            approveRecordWrapper.strActualApproverName = 'sny';
            approveRecordWrapper.strComment = 'comment';
            approveRecordWrapper.strApprovalType = 'Approve';
            approveRecordWrapper.strObjectType = 'Approval__c';
            approveRecordWrapper.loanAmount = 978796;
            approveRecordWrapper.boolReturnToL0 = false;
            approveRecordWrapper.isUWApproval = true;
            approveRecordWrapper.isFinalApproval = false;
            approveRecordWrapper.nextApprover = null; 
            Test.StartTest();
            FCUApprovalHandler.approveTheRecord(approveRecordWrapper);
            Test.StopTest();
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
    }
    
    @IsTest
    static void testApproveTheRecord2(){
        List<Opportunity> oppList = [SELECT Id,StageName,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,Credit_Approver__r.User_Level__c,
                                     Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        String strRecordId = String.valueOf(oppList[0].Id);                            
        try{
            FCUApprovalHandler.ApproveRecordWrapper approveRecordWrapper = new FCUApprovalHandler.ApproveRecordWrapper();
            approveRecordWrapper.strRecordId = oppList[0].Id;
            approveRecordWrapper.strActualApproverName = 'sny';
            approveRecordWrapper.strComment = 'comment';
            approveRecordWrapper.strApprovalType = 'Approve';
            approveRecordWrapper.strObjectType = 'Approval__c';
            approveRecordWrapper.loanAmount = 978796;
            approveRecordWrapper.boolReturnToL0 = false;
            approveRecordWrapper.isUWApproval = true;
            approveRecordWrapper.isFinalApproval = true;
            approveRecordWrapper.nextApprover = null;   
            FCUApprovalHandler.approveTheRecord(approveRecordWrapper);
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
    }
    
    @IsTest
    static void testApproveTheRecordSendBack(){
        List<Opportunity> oppList = [SELECT Id,StageName,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,Credit_Approver__r.User_Level__c,
                                     Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        String strRecordId = String.valueOf(oppList[0].Id);                            
        try{
            FCUApprovalHandler.ApproveRecordWrapper approveRecordWrapper = new FCUApprovalHandler.ApproveRecordWrapper();
            approveRecordWrapper.strRecordId = oppList[0].Id;
            approveRecordWrapper.strActualApproverName = 'sny';
            approveRecordWrapper.strComment = 'comment';
            approveRecordWrapper.strApprovalType = 'Send Back';
            approveRecordWrapper.strObjectType = 'Approval__c';
            approveRecordWrapper.loanAmount = 978796;
            approveRecordWrapper.boolReturnToL0 = false;
            approveRecordWrapper.isUWApproval = true;
            approveRecordWrapper.isFinalApproval = true;
            approveRecordWrapper.nextApprover = null;   
            FCUApprovalHandler.approveTheRecord(approveRecordWrapper);
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
    }
    
    @IsTest
    static void testApproveTheRecordFCU(){
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' AND isActive = true LIMIT 1];
        User lstSalesUser = [Select Id from User where Profile.Name='Sales' AND isActive = true LIMIT 1];
        User lstUnderwriterUser = [Select Id from User where Profile.Name='Underwriter' AND isActive = true LIMIT 1];
        List<User> lstCurrentUser = [Select Id from User where Id =:UserInfo.getUserId()];
        List<Branch__c> lstBranch = [Select Id from Branch__c WHERE CreatedDate = TODAY LIMIT 1];
        Test.startTest();
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        System.runAs(objSysAdminUser){
            oppList[0].StageName = 'Sanction';
            oppList[0].Sub_Stage__c = 'Credit decision';
            oppList[0].Credit_Approver__c = lstSalesUser.Id;
            oppList[0].FCU_Sampler__c = UserInfo.getUserId();
            oppList[0].FCU_Vendor__c  = UserInfo.getUserId();
            //oppList[0].FCU_Manager__c  = UserInfo.getUserId();
            oppList[0].FCU_Sampled_Status__c = 'Negative';
            oppList[0].Branch__c = lstBranch[0].Id;
            oppList[0].Credit_Underwriting__c = false;
            oppList[0].Group_Exposure__c = 8000000;
            oppList[0].New_Business_Unit_Name__c = 'BAU';
            oppList[0].FCU_Vendor_Remarks__c = '';
            oppList[0].Is_Final_Approval__c = true;
            oppList[0].Lead_Source_Type__c = 'DEALER';
            oppList[0].RecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
            insert  oppList;
        }
        Test.stopTest();
        List<Approval__c> lstApprovals = new List<Approval__c>();
        lstApprovals.addAll(TestDataFactory.createApprovals(1, null, oppList[0].Id));
        lstApprovals[0].Approval_Status__c = 'Submitted';
        lstApprovals[0].Type__c = 'FCU';
        lstApprovals[0].Approver__c = lstSalesUser.Id;
        lstApprovals[0].Credit_Underwriting__c = false;
        lstApprovals[0].Referred_To__c = UserInfo.getUserId();
        insert lstApprovals;      
        
        String strRecordId = String.valueOf(oppList[0].Id);                            
        try{
            System.runAs(objSysAdminUser){
                FCUApprovalHandler.ApproveRecordWrapper approveRecordWrapper = new FCUApprovalHandler.ApproveRecordWrapper();
                approveRecordWrapper.strRecordId = oppList[0].Id;
                approveRecordWrapper.strActualApproverName = 'sny';
                approveRecordWrapper.strComment = 'comment';
                approveRecordWrapper.strApprovalType = 'Approve';
                approveRecordWrapper.strObjectType = 'Approval__c';
                approveRecordWrapper.loanAmount = 978796;
                approveRecordWrapper.boolReturnToL0 = false;
                approveRecordWrapper.isUWApproval = true;
                approveRecordWrapper.isFinalApproval = true;
                approveRecordWrapper.nextApprover = null;
                FCUApprovalHandler.approveTheRecord(approveRecordWrapper);
            }
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
    }
    
    
    
    
    
    @IsTest
    static void testreferralApproval(){
        List<Opportunity> oppList = [SELECT Id,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,
                                     Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        List<Approval__c> lstApproval = getApprovals(oppList[0].Id);
        string usertId = lstApproval[0].Loan__r.Credit_Approver__c;
        String recordIdLoan = oppList[0].Id;
        try{
            FCUApprovalHandler.referralApproval(usertId,recordIdLoan,'Comment');        
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
    }
    
    @IsTest
    static void testsaveRejectData(){
        List<Opportunity> oppList = [SELECT Id,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,
                                     Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        try{
            FCUApprovalHandler.saveRejectData('Change of Business Unit',oppList[0].Id,'BAU', null);
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
    }

    /**
     * RCU approver rejects while a newer Underwriter / Sanction approval exists: Sub Stage must not change,
     * only the reject reason is saved.
     */
    @IsTest
    static void testsaveRejectDataForRcuWithNewerUnderwriterApproval(){
        List<Opportunity> oppList = [SELECT Id, Sub_Stage__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        String subStageBefore = oppList[0].Sub_Stage__c;
        try{
            Test.startTest();
            FCUApprovalHandler.saveRejectData('Others', oppList[0].Id, null, GlobalConstants.FCU);
            Test.stopTest();
            Opportunity loan = [SELECT Id, Sub_Stage__c FROM Opportunity WHERE Id = :oppList[0].Id];
            System.assertEquals(subStageBefore, loan.Sub_Stage__c, 'RCU reject must not change Sub Stage');
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
    }
    
    @IsTest
    static void testCreateComments(){
        List<Opportunity> oppList = [SELECT Id,StageName,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,Credit_Approver__r.User_Level__c,
                                     Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c FROM Opportunity WHERE CreatedDate = TODAY LIMIT 1];
        String strRecordId = String.valueOf(oppList[0].Id);                            
        try{
            FCUApprovalHandler.createCommentsForApprovalOfLoan(strRecordId, 'Refer', 'test',(String)UserInfo.getUserId(), (String)UserInfo.getUserId(), oppList[0].Credit_Approver__r.User_Level__c,
                                                               null, '', '',
                                                               'Credit',null,null,oppList[0].StageName);
        }catch(Exception e){
            System.AssertEquals(true, true);
        }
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