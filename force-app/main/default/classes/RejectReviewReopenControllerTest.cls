@isTest
private class RejectReviewReopenControllerTest {

    @testSetup
    static void setup() {
        // Create User
       List<User> u = TestDataFactory.createTestUsers('System Administrator', 2);
        u[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        u[0].IsActive = true;
        insert u;
        
        
        List<Opportunity> oppList;
	 System.runAs( u[1]){
        // Create Opportunity
       oppList = TestDataFactory.createLoanApplication(1);
        
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Reject Review';
        oppList[0].Credit_Approver__c = u[1].Id;
        //oppList[0].Branch__c = lstBranch[0].Id;
        oppList[0].Credit_Underwriting__c = true;
        oppList[0].Group_Exposure__c = 8000000;
        oppList[0].New_Business_Unit_Name__c = 'BAU';
        oppList[0].FCU_Vendor_Remarks__c = '';
        oppList[0].BE_Code__c = 'BE-122';
        insert  oppList;  

       
         
         List<Approval__c> lstApprovals = new List<Approval__c>();
            
            lstApprovals.addAll(TestDataFactory.createApprovals(1, null, oppList[0].Id));
            lstApprovals[0].Approval_Status__c ='Reject Review';
         	lstApprovals[0].Approver__c = u[0].Id; 
         	lstApprovals[0].Loan_Previous_Substage__c = 'Deviation';
            //lstApprovals[0].Referred_To__c = UserInfo.getUserId();
            insert lstApprovals;
     }
    }

    @isTest
    static void testGetRejectReopenReasons() {
        Test.startTest();
        List<String> reasons = RejectReviewReopenController.getRejectReopenReasons();
        Test.stopTest();
        // Assertions depend on org metadata, but list shouldn't be null
        System.assertNotEquals(null, reasons);
    }

    @isTest
    static void testReopenOpportunity() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
       User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = true LIMIT 1];
        List<Approval__c> apprList = [Select Id,Approver__c From Approval__c where Loan__c=:opp.Id order by CreatedDate Desc Limit 1];
        if (!apprList.isEmpty()) {
            apprList[0].Approver__c = adminUser.Id;
            update apprList; // FIX: Updating the Approval list, not the User
}
        try{
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('Reject_Review_Permission',adminUser.Id));
            insert permissionList;
        }catch(exception ex){
            System.assert(true);
        }
         system.runAs(adminUser){
        Test.startTest();
       
             RejectReviewReopenController.reopenOpportunity(opp.Id, 'Customer Request');
      
        Test.stopTest();
          }
        
        // Verify updates
        Opportunity updatedOpp = [SELECT Id, Sub_Stage__c, Credit_Approver__c, Reject_Reopen_Reason__c FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals('Deviation', updatedOpp.Sub_Stage__c);
        System.assertEquals('Customer Request', updatedOpp.Reject_Reopen_Reason__c);
        
        Approval__c updatedApp = [SELECT Id, Approval_Status__c, Approver__c FROM Approval__c WHERE Loan__c = :opp.Id];
        System.assertEquals('Submitted', updatedApp.Approval_Status__c);
        System.assertEquals(updatedApp.Approver__c, updatedOpp.Credit_Approver__c);
        
        // Verify Team Member
        List<OpportunityTeamMember> members = [SELECT Id FROM OpportunityTeamMember WHERE OpportunityId = :opp.Id AND UserId = :updatedApp.Approver__c];
        System.assert(!members.isEmpty(), 'Approver should be added to Opportunity Team');
    }
    
    @isTest
    static void testReopenOpportunityError() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        delete [SELECT Id FROM Approval__c WHERE Loan__c = :opp.Id]; // Delete approval to cause error
        
        Test.startTest();
        try {
            RejectReviewReopenController.reopenOpportunity(opp.Id, 'Reason');
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }
}