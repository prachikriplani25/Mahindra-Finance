/**
* @author Deepesh
* @date 24/01/2025
* @description Class written to control the logic for Original - Delegate Approval
* @testClass ReassignApprovalControllerTest
**/
public without sharing class DelegateReturnOriginalController {

    /**
    * @description used to get eligible for Return to Original Button
    * @param applicationId
    * @return String
    */
    @AuraEnabled(cacheable=true)
    public static Boolean showDeleagteOriginalApproverButton(String applicationId) 
    {   
        try{
            List <ProcessInstanceWorkitem> lstProcessInstanceWorkItem = [SELECT ProcessInstanceId, ActorId,OriginalActorId
                                                                        FROM ProcessInstanceWorkitem 
                                                                        where ProcessInstance.Status =: GlobalConstants.PENDING 
                                                                        and ProcessInstance.TargetObjectId =: applicationId 
                                                                        WITH SYSTEM_MODE];
            List<Loan_Approval_Comments__c> loanApprovalCommentsRecord = [SELECT Id, To_User__c, From_User__c FROM Loan_Approval_Comments__c WHERE  Loan__c =: applicationId AND Action__c =: GlobalConstants.FORWARDED_FOR_DELEGATION AND To_User__c =: UserInfo.getUserId() WITH SYSTEM_MODE ORDER BY CreatedDate desc  LIMIT 1];
            List<Delegate_Approval__c> delegateApprovalRecord = new List<Delegate_Approval__c>();
            if(loanApprovalCommentsRecord.size() > 0 && loanApprovalCommentsRecord.isEmpty() == false){
                delegateApprovalRecord = [SELECT Id, From_User__c FROM Delegate_Approval__c WHERE To_User__c =: UserInfo.getUserId() AND To_Date_Time__c >=: System.now() AND Status__c =: GlobalConstants.ACTIVE AND From_User__c =: loanApprovalCommentsRecord[0].From_User__c WITH SYSTEM_MODE ORDER BY CreatedDate desc];
            }
            
            if(lstProcessInstanceWorkItem.size() > 0 && lstProcessInstanceWorkItem.isEmpty() == false && 
            loanApprovalCommentsRecord.size() > 0 && loanApprovalCommentsRecord.isEmpty() == false && 
            (delegateApprovalRecord.size() == 0 || delegateApprovalRecord.isEmpty() == true) && 
            (lstProcessInstanceWorkItem.size() > 0 || lstProcessInstanceWorkItem.isEmpty() == false) &&
            loanApprovalCommentsRecord[0].To_User__c == lstProcessInstanceWorkItem[0].ActorId){
                return true;
            }
            return false;
        }catch(Exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
    * @description used to get eligible for Return to Original Button
    * @param applicationId
    * @return String
    */
    @AuraEnabled(cacheable=true)
    public static OriginalApproverDetailsWrapper getOriginalApprovalDetails(String applicationId) 
    {   
        OriginalApproverDetailsWrapper oaWrapper = new OriginalApproverDetailsWrapper();
        try{
            List<Loan_Approval_Comments__c> loanApprovalCommentsRecord = [SELECT Id, To_User__c, From_User__r.SAP_ID__c, To_User__r.Name, From_User__c, From_User__r.Name FROM Loan_Approval_Comments__c WHERE  Loan__c =: applicationId AND Action__c =: GlobalConstants.FORWARDED_FOR_DELEGATION AND To_User__c =: UserInfo.getUserId() WITH SYSTEM_MODE ORDER BY CreatedDate desc  LIMIT 1];
            if(loanApprovalCommentsRecord.size() > 0 && loanApprovalCommentsRecord.isEmpty() == false){
                oaWrapper.originalApproverName = loanApprovalCommentsRecord[0].From_User__r.Name;
                oaWrapper.delegatedApproverName = loanApprovalCommentsRecord[0].To_User__r.Name;
                oaWrapper.originalApproverId = loanApprovalCommentsRecord[0].From_User__r.SAP_ID__c;
                oaWrapper.delegatedApproverId = loanApprovalCommentsRecord[0].To_User__c;
                oaWrapper.status = GlobalConstants.SUCCESS;
            } else{
                oaWrapper.status = GlobalConstants.FAILED;
            }
            return oaWrapper;
        }catch(Exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
    * @description used to get eligible for Return to Original Button
    * @param applicationId
    * @return String
    */
    @AuraEnabled
    public static Boolean updateApproverToOriginal(String applicationId, String comments) 
    {   
        List <ProcessInstanceWorkitem> lstProcessInstanceWorkItem = [SELECT ProcessInstanceId, ActorId,OriginalActorId
                                                                    FROM ProcessInstanceWorkitem 
                                                                    where ProcessInstance.Status =: GlobalConstants.PENDING 
                                                                    and ProcessInstance.TargetObjectId =: applicationId 
                                                                    WITH SYSTEM_MODE];
        List<Loan_Approval_Comments__c> loanApprovalCommentsRecord = [SELECT Id, To_User__c, To_User__r.Name, From_User__c, From_User__r.Name FROM Loan_Approval_Comments__c WHERE  Loan__c =: applicationId AND Action__c =: GlobalConstants.FORWARDED_FOR_DELEGATION AND To_User__c =: UserInfo.getUserId()  WITH SYSTEM_MODE ORDER BY CreatedDate desc  LIMIT 1];
        List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(applicationId);

        if(!loanApprovalCommentsRecord.isEmpty()){
            Opportunity opp = new Opportunity();
            opp.Id = applicationId;
            opp.Credit_Approver__c = loanApprovalCommentsRecord[0].From_User__c;
            update as system opp;
            if(!lstApproval.isEmpty()){
                Approval__c  app = lstApproval[0];
                app.Approver__c = loanApprovalCommentsRecord[0].From_User__c;
                app.Event__c = '';
                update as system app;
            }
            if(!lstProcessInstanceWorkItem.isEmpty()){
                ProcessInstanceWorkitem workItem = lstProcessInstanceWorkItem[0];
                workItem.ActorId = loanApprovalCommentsRecord[0].From_User__c;
                update as system workItem;
                CommentsWrapper cwrapper = new CommentsWrapper();
                cwrapper.loanId = applicationId;
                cwrapper.workItems = lstProcessInstanceWorkItem;
                cwrapper.oldApproverId = loanApprovalCommentsRecord[0].To_User__c;
                cwrapper.oldApproverName = loanApprovalCommentsRecord[0].To_User__r.Name;
                cwrapper.newApproverId = loanApprovalCommentsRecord[0].From_User__c;
                cwrapper.newAapproverName = loanApprovalCommentsRecord[0].From_User__r.Name;
                cwrapper.comments = comments;
                cwrapper.buttonName = 'Returned to Original Approver Button';
                cwrapper.action = 'Returned to Original Approver';
                addDelegationComments(cwrapper);
                return true;
            }
        } 
        return false;
    }

    /**
    * @description delegationApprovalComments
    * @author Deepesh | 20/01/2025
    * @param loanId
    **/
    public static void addDelegationComments(commentsWrapper comWrapper){
        String strAction = comWrapper.action;
        String autoComments = comWrapper.action + ' ' + comWrapper.oldApproverName + ' To ' + comWrapper.newAapproverName + ' Via ' + comWrapper.buttonName;
        String strComments = comWrapper.comments != null && comWrapper.comments != '' ? comWrapper.comments + '\n' + autoComments : autoComments;
        String strFromUserId = comWrapper.oldApproverId;
        String strToUserId = comWrapper.newApproverId;
        String strFromUserLevel = '';
        String strToUserLevel = '';
        String strProcessInstanceId = '';
        List<String> userIds = new List<String>();
        userIds.add(strToUserId);
        userIds.add(strFromUserId);
        Map<Id, User_Branch__c> userBranchMap = new Map<Id, User_Branch__c>();

        for (ProcessInstanceWorkitem workItem: comWrapper.workItems) {
            strProcessInstanceId = workItem.ProcessInstanceId;
        }

        List<User_Branch__c> userList = [SELECT Id, Role_By_Job_Contract__c,Sales_User_Level__c, User__c, 
                                                SAP_ID__c,Event_Reason__c,Event_Date__c,Event__c,
                                                Manager__r.User__c,Manager__r.Role_By_Job_Contract__c
                                                FROM User_Branch__c 
                                                WHERe User__c IN:userIds 
                                                WITH SYSTEM_MODE];

        if(userList.size() > 0 && userList.isEmpty() == false){
            for(User_Branch__c userBranch : userList){
                if(!userBranchMap.containsKey(userBranch.User__c)){
                    userBranchMap.put(userBranch.User__c, userBranch);
                }
            }
            strFromUserLevel = ApprovalUtility.getLevelFromRole(userBranchMap.get(strFromUserId)?.Sales_User_Level__c);
            strToUserLevel = ApprovalUtility.getLevelFromRole(userBranchMap.get(strToUserId)?.Sales_User_Level__c);  
        }
        
        ApprovalUtility.createCommentsForApprovalOfLoan(comWrapper.loanId, strAction, strComments, strFromUserId, strToUserId, strFromUserLevel, strToUserLevel, null, strProcessInstanceId, null, null, null, null,null, null, null,null);
    }

    public class OriginalApproverDetailsWrapper{
        @AuraEnabled
        public String originalApproverName {get; set;}
        @AuraEnabled
        public String delegatedApproverName {get; set;}
        @AuraEnabled
        public String originalApproverId {get; set;}
        @AuraEnabled
        public String delegatedApproverId {get; set;}
        @AuraEnabled
        public String status {get; set;}
    }

    public class CommentsWrapper{
        public String loanId {get; set;}
        public List<ProcessInstanceWorkitem> workItems {get; set;}
        public String oldApproverId {get; set;}
        public String oldApproverName {get; set;}
        public String newApproverId {get; set;}
        public String newAapproverName {get; set;}
        public String comments {get; set;}
        public String buttonName {get; set;}
        public String action {get; set;}
    }
}