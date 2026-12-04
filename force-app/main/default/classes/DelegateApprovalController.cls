/**========================================================================================
* @author : DelegateApprovalController
* @description The handler class for Delegate Approval
* Test Class DelegateApprovalControllerTest
* Created Date: [03/01/2025]
* Created By: Deepesh Bansal 
* 
* Date Modified                Modified By                  Description of the update
*  03/01/2025                  Deepesh Bansal               Initial version
===========================================================================================*/
public WITH SHARING class DelegateApprovalController {
    
    /**
   * @description checkDelegateApproval
   * @author Deepesh | 03/01/2025
   * @param userId
   * @param approvalDate
   * @return Map<String,String>
   **/
   @auraEnabled
   public static DelegateApprovalWrapper checkDelegateApproval(String userId, DateTime approvalDatetime, String loanId){
        DelegateApprovalWrapper daw = new DelegateApprovalWrapper();
        LoanApprovalCommentsWrapper lacw = new LoanApprovalCommentsWrapper();
        Events_and_Resaons__mdt eventMDT = new Events_and_Resaons__mdt();
        try{
            List<Delegate_Approval__c> delegateApprovalList = [SELECT Id, From_User__c, To_User__c, From_User__r.Name, To_User__r.Name,Vertical__c FROM Delegate_Approval__c 
                                                               WHERE From_User__c =: userId AND Status__c  =: GlobalConstants.ACTIVE AND From_Date_Time__c <=: approvalDatetime 
                                                               AND To_Date_Time__c >=: approvalDatetime WITH SYSTEM_MODE Order By Vertical__c Desc];
            Delegate_Approval__c delegateApproval;
            if(delegateApprovalList.size() > 0 && delegateApprovalList.isEmpty() == false){
                Opportunity Loan = [Select id, Sector__c from Opportunity Where id = :loanId Limit 1];
                for(Delegate_Approval__c da : delegateApprovalList){
                    if(da.Vertical__c != NUll && Loan.Sector__c == da.Vertical__c){
                        delegateApproval = da;
                        break;
                    }
                    else if(da.Vertical__c == NUll){
                        delegateApproval = da;
                    }
                }
                if(delegateApproval != null){
                    Map<Id, User_Branch__c> userBranchMap = getUserBranchMap(delegateApproval);
                    lacw.loanId = loanId;
                    lacw.userBranchMap = userBranchMap;
                    if(userBranchMap.containsKey(delegateApproval.To_User__c) && userBranchMap.get(delegateApproval.To_User__c).Event__c != null  && userBranchMap.get(delegateApproval.To_User__c).Event__c != ''){
                        eventMDT = Events_and_Resaons__mdt.getInstance(userBranchMap.get(delegateApproval.To_User__c).Event__c);
                    }
                    if(eventMDT != null && eventMDT.developerName != null){
                    daw.status = eventMDT.Label;
                    daw.delegateApproverPresent = true;
                    daw.eventPresent = true;
                    daw.delegatedApprover = userBranchMap.get(delegateApproval.From_User__c).Manager__r.User__c;
                    daw.approver = null;
                    lacw.action = GlobalConstants.FORWARD;
                    lacw.delegatedApproverId = userBranchMap.get(delegateApproval.From_User__c).Manager__r.User__c;
                    lacw.delegatedApproverName = userBranchMap.get(delegateApproval.From_User__c).Manager__r.User__r.Name;
                    lacw.originalApproverId = delegateApproval.From_User__c;
                    lacw.originalApproverName = delegateApproval.From_User__r.Name;
                    lacw.comments = ' As Delegated User ' + delegateApproval.To_User__r.Name + ' Is having Event : ' + eventMDT.Label;
                    addDelegationComments(lacw);
                } 
                    else{
                    daw.status = 'Found Delegate Approval';
                    daw.eventPresent = false;
                    daw.delegateApproverPresent = true;
                    daw.delegatedApprover = DelegateApproval.To_User__c;
                    daw.approver = DelegateApproval.From_User__c;
                    lacw.action = GlobalConstants.FORWARDED_FOR_DELEGATION;
                    lacw.delegatedApproverId = DelegateApproval.To_User__c;
                    lacw.delegatedApproverName = delegateApproval.To_User__r.Name;
                    lacw.originalApproverId = delegateApproval.From_User__c;
                    lacw.originalApproverName = delegateApproval.From_User__r.Name;
                    lacw.comments = '';
                    addDelegationComments(lacw);
                }
                }
                
            }
            if(delegateApproval == null){
                daw.status = 'Delegate Approval Not Present';
                daw.delegateApproverPresent = false;
                daw.delegatedApprover = '';
                daw.approver = userId;
            }
            return daw;
        } catch(Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
   }

    /**
    * @description delegationApprovalComments
    * @author Deepesh | 20/01/2025
    * @param loanId
    **/
    public static void addDelegationComments(LoanApprovalCommentsWrapper lacw){
        String strAction = lacw.action;
        String strComments = lacw.action + ' From ' + lacw.originalApproverName + ' To ' + lacw.delegatedApproverName + ' Via Automation' + lacw.comments;
        String strFromUserId = lacw.originalApproverId;
        String strToUserId = lacw.delegatedApproverId;
        String strFromUserLevel = '';
        String strToUserLevel = '';
        String strProcessInstanceId = '';

        List<ProcessInstanceWorkitem> workItems = [SELECT Id, ProcessInstanceId 
                                                                FROM ProcessInstanceWorkitem 
                                                                WHERE ProcessInstance.TargetObjectId =: lacw.loanId 
                                                                WITH USER_MODE ];
        for (ProcessInstanceWorkitem workItem: workItems) {
            strProcessInstanceId = workItem.ProcessInstanceId;
        }

        if(lacw.userBranchMap != null && lacw.userBranchMap.isEmpty() == false){
            strFromUserLevel = ApprovalUtility.getLevelFromRole(lacw.userBranchMap.get(strFromUserId)?.Role_By_Job_Contract__c);
            strToUserLevel = ApprovalUtility.getLevelFromRole(lacw.userBranchMap.get(strToUserId)?.Role_By_Job_Contract__c);  
        }
        ApprovalUtility.createCommentsForApprovalOfLoan(lacw.loanId, strAction, strComments, strFromUserId, strToUserId, strFromUserLevel, strToUserLevel, null, strProcessInstanceId, null, null, null, null,null, null, null,null);

    }

    /**
    * @description markDelegateApprovalInactive
    * @author Deepesh | 20/01/2025
    * @param delegateRecords
    **/
    public static List<Database.SaveResult> markDelegateApprovalInactive(List<Delegate_Approval__c> delegateRecords){
        for(Delegate_Approval__c daRecord : delegateRecords){
            daRecord.Status__c = 'Inactive';
        }       
        List<Database.SaveResult> srList = Database.update(delegateRecords, false, AccessLevel.SYSTEM_MODE);
        return srList;
    }

    /**
    * @description Get User Mapping Map
    * @author Deepesh | 20/01/2025
    * @param delegateRecords
    **/
    public static Map<Id, User_Branch__c> getUserBranchMap(Delegate_Approval__c delegateRecord){
        List<Id> userIds = new List<Id>();
        userIds.add(delegateRecord.From_User__c);
        userIds.add(delegateRecord.To_User__c);
        Map<Id, User_Branch__c> userBranchMap = new Map<Id, User_Branch__c>();
        for(User_Branch__c ub : [SELECT Id, User__c, User__r.Name, Event__c, Manager__r.User__r.Name, Manager__r.User__c, Role_By_Job_Contract__c,Sales_User_Level__c,Event_Reason__c FROM User_Branch__c WHERE User__c IN: userIds WITH SYSTEM_MODE ORDER BY CreatedDate desc]){
            if(!userBranchMap.containsKey(ub.User__c)){
                userBranchMap.put(ub.User__c, ub);
            }
        }
        return userBranchMap;
    }



   public class DelegateApprovalWrapper{
        public Boolean delegateApproverPresent { get; set; }
        public String status { get; set; }
        public String delegatedApprover { get; set; }
        public String approver { get; set; }
        public boolean eventPresent { get; set; }
   }

   public class LoanApprovalCommentsWrapper{
        public String loanId { get; set; }
        public String action { get; set; }
        public String delegatedApproverId { get; set; }
        public String delegatedApproverName { get; set; }
        public String originalApproverId { get; set; }
        public String originalApproverName { get; set; }
        public String comments { get; set; }
        public Map<Id, User_Branch__c> userBranchMap { get; set; }
    }

}