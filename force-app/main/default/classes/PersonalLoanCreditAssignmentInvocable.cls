/**
** @author       		Nikhil kulkarni
** @date          		29/4/2026
** @description   		this class is used to Assign Credit C1 via roundrobin for Personal Loan Approval.
** Test class : 		PersonalLoanCreditAssignmentInvocableTest	
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Nikhil kulkarni       29/4/2026        MT-16166          Initial Version
**
*/
public class PersonalLoanCreditAssignmentInvocable {

    @InvocableMethod(label='Assign Credit' description='Creates a Credit Assignment record and assigns it to a user')
    public static List<ReturnVariables> AssignCredit(List<InputVariables> inputVariables) {
        List<User_Branch__c> UserBranch = new List<User_Branch__c>();
        List<User_Branch__c> UserBranchToUpdate = new List<User_Branch__c>();
        List<ReturnVariables> returnRecordlist = new List<ReturnVariables>();
        ReturnVariables returnRecord = new ReturnVariables();
        InputVariables inputVar = new InputVariables();
        inputVar = inputVariables[0];
        Opportunity oppRecord = inputVar.opportunityRecord;
        if(oppRecord != null){
            List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(oppRecord.Id);
            Approval__c approvalIns ;
            if(lstApproval.size() > 1){
                approvalIns = lstApproval[1];
            }
            Id prevUserId;
             if(approvalIns != null && approvalIns.L1_Credit_Underwriter__c != null  && approvalIns.Type__c == 'Sanction' && ( approvalIns.Approval_Status__c == GlobalConstants.APPROVED || approvalIns.Approval_Status__c == GlobalConstants.SEND_BACK || approvalIns.Approval_Status__c == GlobalConstants.REJECTED))
            {
                prevUserId = approvalIns.L1_Credit_Underwriter__c;
            }
            
            if(prevUserId != null) {
                UserBranch = [SELECT Id, User__c, User__r.SAP_ID__c, User__r.Name, Approval_Assigned_On__c, Sales_User_Level__c 
                              FROM User_Branch__c 
                              WHERE User__c = :prevUserId 
                              WITH SYSTEM_MODE LIMIT 1];
            }
            
            if(UserBranch.isEmpty()) {
                UserBranch = ApprovalUtility.getCreditUserForRoundRobin('C1', oppRecord.Sector__c,'','',false);
                if(!UserBranch.isEmpty()){
                    UserBranch[0].Approval_Assigned_On__c = System.now();
                    UserBranchToUpdate.add(UserBranch[0]);
                    update as system UserBranchToUpdate;
                }
                   
            }

            if(UserBranch.size() > 0){
                returnRecord.returnUserRecord = UserBranch[0];
                returnRecordlist.add(returnRecord);
            }
        }
        return returnRecordlist;
    }

    /**
    * @description method to get previous approval user
    * @param oppId
    * @return Id
    */
    public static Id getPreviousApprovalUser(String oppId) {
        Id userId = null;
        List<Approval__c> lstApproval = [SELECT Id, Approval_Status__c, L1_Credit_Underwriter__c 
                                         FROM Approval__c 
                                         WHERE Loan__c =: oppId AND Approval_Status__c = 'Send Back' AND L1_Credit_Underwriter__c != null AND  Type__c = 'Sanction'
                                         WITH SYSTEM_MODE 
                                         ORDER BY CreatedDate DESC LIMIT 1];
        if (!lstApproval.isEmpty()) {
            userId = lstApproval[0].L1_Credit_Underwriter__c;
        }
        return userId;
    }
    
    /**
    * @description wrapper class for invocable method 
    */
    public class InputVariables{
        @InvocableVariable
        public opportunity opportunityRecord;
    }

    /**
    * @description wrapper class for invocable method 
    */
    public class ReturnVariables{
        @InvocableVariable
        public User_Branch__c returnUserRecord;
    }

}