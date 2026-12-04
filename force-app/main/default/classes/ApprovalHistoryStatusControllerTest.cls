@isTest
public class ApprovalHistoryStatusControllerTest {

    @isTest
    static void testUpdateApprovalHistoryStatus() {
        // Create users
        User approverUser = createTestUser('System Administrator', 'TheApprover');
        insert approverUser;

        User otherUser = createTestUser('System Administrator', 'OtherUser');
        insert otherUser;
        
        System.runAs(approverUser) {
            // Create Branch once
            Branch__c branch = createBranch();
            insert branch;

            // Create Opportunities (Loans)
            List<Opportunity> loans = new List<Opportunity>();
            List<Approval__c> approvals = new List<Approval__c>();
            
            // Loan 1: No Comments -> Expect F
            Opportunity loan1 = createTestOpportunity(branch.Id, approverUser.Id);
            loans.add(loan1);
            
            // Loan 2: Approve Comment from Approver -> Expect A
            Opportunity loan2 = createTestOpportunity(branch.Id, approverUser.Id);
            loans.add(loan2);
            
            // Loan 3: Send Back Comment from Approver -> Expect Q
            Opportunity loan3 = createTestOpportunity(branch.Id, approverUser.Id);
            loans.add(loan3);
            
            // Loan 4: Comment from Other User (Approver is set to approverUser, but comment from otherUser) -> Expect F
            Opportunity loan4 = createTestOpportunity(branch.Id, approverUser.Id);
            loans.add(loan4);
    
            // Loan 5: Approve (old) then Send Back (new) from Approver -> Expect Q
            Opportunity loan5 = createTestOpportunity(branch.Id, approverUser.Id);
            loans.add(loan5);
            
            // Loan 6: Reject Comment from Approver -> Expect R
            Opportunity loan6 = createTestOpportunity(branch.Id, approverUser.Id);
            loans.add(loan6);

            insert loans;
            
            // Create Approvals for loans that need comments
            Approval__c app2 = createApproval(loan2.Id, approverUser.Id); approvals.add(app2);
            Approval__c app3 = createApproval(loan3.Id, approverUser.Id); approvals.add(app3);
            Approval__c app4 = createApproval(loan4.Id, otherUser.Id); approvals.add(app4);
            Approval__c app5 = createApproval(loan5.Id, approverUser.Id); approvals.add(app5);
            Approval__c app6 = createApproval(loan6.Id, approverUser.Id); approvals.add(app6);
            
            insert approvals;
            
            List<Loan_Approval_Comments__c> comments = new List<Loan_Approval_Comments__c>();
            
            // Loan 2 Comment (Correct Approver, Approve)
            comments.add(new Loan_Approval_Comments__c(
                Loan__c = loan2.Id,
                Approval__c = app2.Id,
                From_User__c = approverUser.Id,
                Action__c = 'Approve', 
                Comments__c = 'Approving'
            ));
            
            // Loan 3 Comment (Correct Approver, Send Back)
            comments.add(new Loan_Approval_Comments__c(
                Loan__c = loan3.Id,
                Approval__c = app3.Id,
                From_User__c = approverUser.Id,
                Action__c = 'Send Back', 
                Comments__c = 'Sending Back'
            ));
            
            // Loan 4 Comment (Wrong User - OtherUser comments, but Approver is approverUser)
            comments.add(new Loan_Approval_Comments__c(
                Loan__c = loan4.Id,
                Approval__c = app4.Id,
                From_User__c = otherUser.Id,
                Action__c = 'Approve',
                Comments__c = 'Approving from wrong user'
            ));
    
            // Loan 6 Comment (Correct Approver, Reject)
            comments.add(new Loan_Approval_Comments__c(
                Loan__c = loan6.Id,
                Approval__c = app6.Id,
                From_User__c = approverUser.Id,
                Action__c = 'Reject', 
                Comments__c = 'Rejecting'
            ));

            insert comments;

            // For Loan 5, manually insert sequence
            Loan_Approval_Comments__c c5_1 = new Loan_Approval_Comments__c(
                Loan__c = loan5.Id,
                Approval__c = app5.Id,
                From_User__c = approverUser.Id,
                Action__c = 'Approve',
                Comments__c = 'Old'
            );
            insert c5_1;
            
            Loan_Approval_Comments__c c5_2 = new Loan_Approval_Comments__c(
                Loan__c = loan5.Id,
                Approval__c = app5.Id,
                From_User__c = approverUser.Id,
                Action__c = 'Send Back',
                Comments__c = 'New'
            );
            insert c5_2;

            List<Id> loanIds = new List<Id>();
            for(Opportunity opp : loans) {
                loanIds.add(opp.Id);
            }
            
            Test.startTest();
            ApprovalHistoryStatusController.updateApprovalHistoryStatus(loanIds);
            Test.stopTest();
            
            Map<Id, Opportunity> resultMap = new Map<Id, Opportunity>([SELECT Id, Approval_History_Status__c FROM Opportunity WHERE Id IN: loanIds]);
            
            // Loan 1: No Comments -> F
            System.assertEquals('F', resultMap.get(loan1.Id).Approval_History_Status__c, 'Loan 1 should be F (No comments)');
            
            // Loan 2: Approve -> A
            System.assertEquals('A', resultMap.get(loan2.Id).Approval_History_Status__c, 'Loan 2 should be A (Approve)');
            
            // Loan 3: Send Back -> Q
            System.assertEquals('Q', resultMap.get(loan3.Id).Approval_History_Status__c, 'Loan 3 should be Q (Send Back)');
            
            // Loan 4: Other user comment -> F (Because comment From_User != Credit_Approver)
            System.assertEquals('F', resultMap.get(loan4.Id).Approval_History_Status__c, 'Loan 4 should be F (Other user comment)');
            
             // Loan 6: Reject -> R
            System.assertEquals('R', resultMap.get(loan6.Id).Approval_History_Status__c, 'Loan 6 should be R (Reject)');
            
             // Loan 5: Send Back is latest -> Q
            System.assertEquals('Q', resultMap.get(loan5.Id).Approval_History_Status__c, 'Loan 5 should be Q (Latest comment is Send Back)');
        }
    }
    
    private static User createTestUser(String profileName, String lastName) {
        Profile p = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        User u = new User(
            Alias = 'standt', 
            Email = 'standarduser@testorg.com', 
            EmailEncodingKey = 'UTF-8', 
            LastName = lastName, 
            LanguageLocaleKey = 'en_US', 
            LocaleSidKey = 'en_US', 
            ProfileId = p.Id, 
            TimeZoneSidKey = 'America/Los_Angeles', 
            UserName = lastName + '@testorg.com' + System.currentTimeMillis(),
            SAP_ID__c = 'SAP' + System.currentTimeMillis() + lastName
        );
        return u;
    }

    private static Branch__c createBranch() {
        Branch__c b = new Branch__c();
        b.Branch_Code__c = 'BR' + String.valueOf(Math.round(Math.random() * 1000));
        b.Name = 'Test Branch';
        return b;
    }
    
    private static Opportunity createTestOpportunity(Id branchId, Id creditApproverId) {
        Opportunity opp = new Opportunity();
        opp.Name = 'Test Opp';
        opp.StageName = 'Login';
        opp.CloseDate = System.today().addDays(30);
        opp.Branch__c = branchId;
        opp.Credit_Approver__c = creditApproverId;
        
        // Required fields population
        opp.Application_Id__c = 'APP' + System.currentTimeMillis() + String.valueOf(Math.random());
        opp.BE_Code__c = 'BE-123';
        opp.Lead_Source_Type__c = '78';
        opp.Sector__c = 'BAU';
        opp.Requested_Loan_Amount__c = 100000;
        opp.Tenure__c = 12;
        opp.EMI_Frequency__c = '2';
        opp.EMI_Dues_Date__c = '05th';
        opp.Dealer_Subvention__c = 0;
        opp.Credit_Days__c = 10;
        opp.Sanctioned_Loan_Amount__c = 100000;
        opp.Lead_Id__c = 'Lead' + String.valueOf(Math.random());
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'Yes';
        opp.Margin_Amount__c = 1000;
        opp.MMFSL_Executive_Name__c = 'Test Exec';
        opp.Sub_Stage__c = 'Consent Triggered';
        opp.DateTimeCreated__c = System.now();
        opp.LastModifiedDate__c = System.now();
        opp.Loan_Sanction_Date__c = System.today();

        return opp;
    }
    
    private static Approval__c createApproval(Id loanId, Id ownerId) {
        Approval__c app = new Approval__c();
        app.Loan__c = loanId;
        app.OwnerId = ownerId;
        app.Type__c = 'Sanction';
        app.Stage__c = 'Login';
        app.Sub_Stage__c = 'Consent Triggered';
        app.Approval_Status__c = 'Submitted';
        return app;
    }
}