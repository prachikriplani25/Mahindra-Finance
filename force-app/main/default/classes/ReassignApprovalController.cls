/**
* @author Deepesh
* @date 05/10/2024
* @description Class written to control the logic for Approval Reassign process
* @testClass ReassignApprovalControllerTest
**/
public without sharing class ReassignApprovalController {

    /**
    * @description used to get eligible reassign users
    * @return String
    */
    @AuraEnabled(cacheable=true)
    public static String getUsersFilter(String recordId) 
    {   
        Set<String> eligibleUsers =new Set<String>();
        String filterString = '';
        try{    
                Opportunity loanApplication = [SELECT Id, Sector__c FROM Opportunity WHERE Id =: recordId WITH SYSTEM_MODE LIMIT 1];
                for(User_Branch__c userMapping : [SELECT User__c FROM User_Branch__c WHERE Vertical__c =: loanApplication.Sector__c WITH SYSTEM_MODE]){
                    eligibleUsers.add(userMapping.User__c);
                }
                if(!eligibleUsers.isEmpty() && eligibleUsers.size() == 1 && eligibleUsers.contains(UserInfo.getUserId())){
                    return 'No User Found';
                }
                else if(!eligibleUsers.isEmpty()){
                    filterString = 'Id IN (\'' + String.join(eligibleUsers, '\',\'') + '\') AND Id != \'' + UserInfo.getUserId() +'\'';
                } else{
                    filterString = '';
                }
            return filterString;
        }catch(Exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
    * @description used to reassign the approver
    * @param strRecordId - Opportunity record Id
    * @param reassignedApprover - User Id choosen for reassignment
    * @return Approval__c
    */
    @AuraEnabled
    public static string reassignApprover(String strRecordId, String reassignedApprover){
        try {
            List <Opportunity> lstOpportunity = ApprovalUtility.getOpportunityList(strRecordId);
            List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(strRecordId);
            User newUserRecord = [SELECT Id, Name FROM User WHERE Id =: reassignedApprover WITH SYSTEM_MODE];
            List <ProcessInstanceWorkitem> workItems = [SELECT ProcessInstanceId, ActorId, Actor.Name, OriginalActorId
                        FROM ProcessInstanceWorkitem 
                        where ProcessInstance.Status =: GlobalConstants.PENDING 
                        and ProcessInstance.TargetObjectId =: strRecordId 
                        WITH SYSTEM_MODE];

            //Check for Delegation 
            DelegateApprovalController.DelegateApprovalWrapper daw = DelegateApprovalController.checkDelegateApproval(reassignedApprover, System.now(), strRecordId);
            if(daw.delegateApproverPresent == true){
                reassignedApprover = daw.delegatedApprover;
                lstApproval[0].Event__c = GlobalConstants.FORWARDED_FOR_DELEGATION;
                }else{
                    lstApproval[0].Event__c = '';
                }
            
            if(!lstOpportunity.isEmpty()){
                Opportunity opp = lstOpportunity[0];
                opp.Credit_Approver__c = reassignedApprover;
                update as system opp;
            } 
            if(!lstApproval.isEmpty()){
                Approval__c  app = lstApproval[0];
                app.Approver__c = reassignedApprover;
                app.Event__c = 'Reassigned';
                update as system app;
            }
            if(!workItems.isEmpty()){
                DelegateReturnOriginalController.CommentsWrapper cwrapper = new DelegateReturnOriginalController.CommentsWrapper();
                cwrapper.loanId = strRecordId;
                cwrapper.workItems = workItems;
                cwrapper.oldApproverId = workItems[0].ActorId;
                cwrapper.oldApproverName = workItems[0].Actor.Name;
                cwrapper.newApproverId = reassignedApprover;
                cwrapper.newAapproverName = newUserRecord.Name;
                cwrapper.comments = '';
                cwrapper.buttonName = 'Reassign Button';
                cwrapper.action = 'Reassigned';

                //Updating the Approval Process
                ProcessInstanceWorkitem workItem = workItems[0];
                workItem.ActorId = reassignedApprover;
                update as system workItem;
                
                //Adding Loan Comments
                DelegateReturnOriginalController.addDelegationComments(cwrapper);
            }
            return 'Success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
    * @description used to check if Current User have permission to delegate the approval to other user. 
    * @return boolean
    */
    @AuraEnabled(cacheable=true)
    public static boolean checkAdminDelegatePermission(String recordId){
        try {
            List<Opportunity> loanApplication = [SELECT Id, Sector__c FROM Opportunity WHERE Id =: recordId WITH SYSTEM_MODE LIMIT 1];
            List <ProcessInstanceWorkitem> lstProcessInstanceWorkItem = [SELECT ProcessInstanceId, ActorId,OriginalActorId
                                                                        FROM ProcessInstanceWorkitem 
                                                                        where ProcessInstance.Status =: GlobalConstants.PENDING 
                                                                        and ProcessInstance.TargetObjectId =: recordId 
                                                                        WITH SYSTEM_MODE];
            List<PermissionSetAssignment> lstcurrentUserPerSet = [SELECT Id, PermissionSet.Name,AssigneeId
                                                                FROM PermissionSetAssignment
                                                                WHERE AssigneeId =: UserInfo.getUserId() AND PermissionSet.Name =: GlobalConstants.DELEGATE_ADMIN WITH SYSTEM_MODE];

            if(loanApplication.size() > 0 && loanApplication.isEmpty() == false && 
                lstProcessInstanceWorkItem.size() > 0 && lstProcessInstanceWorkItem.isEmpty() == false &&
                lstcurrentUserPerSet.size() > 0 && lstcurrentUserPerSet.isEmpty() == false
                ){
                return true;
            }
            return false;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

}