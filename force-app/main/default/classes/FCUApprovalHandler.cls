/**
 * @author Nikhil Kulakrni
 * @date 15/10/2024
 * @testclass
 * @description Class written to control the logic for FCU and OneApp Underwriter Approval process.
 **/
public without sharing class FCUApprovalHandler {
    private static Boolean isFinalApproval;
    private static String approvalStatus;
    private static Opportunity loanApplication;
    private static Approval__c approvalIns;
    private static String strApprovalType;
    private static ApproveRecordWrapper approveRecordWrapperIns;
    private static Approval.ProcessResult processResults;
    private static Approval.ProcessWorkitemRequest req;
    private static List<ProcessInstanceWorkitem> workItems;
    private static Double loanDelegationAmount = 0;
    private static Id loanDelegationfor = null;
    private static String strSchemeId = '';
    

    /**
     * @description Used to send a notification to the Referrer
     * @param userId
     * @param recordId
     * @param referComments
     */
    @AuraEnabled
    public static void referralApproval(String userId, String recordId, String referComments){
        ApprovalUtility.handlereferralApproval(userId, recordId, referComments);
    }

    /**
     * @description : To save Reject reason data
     * @param strRejectReason
     * @param strRecordId
     * @param strBusinessUnit
     * @param strApprovalType Type__c of the approval being rejected on the screen (for example FCU). The latest
     *                        Approval__c of the loan can be a newer Underwriter / Sanction approval, so the screen
     *                        passes the type of the approval the user actually rejected.
     */
    @AuraEnabled
    public static void saveRejectData(String strRejectReason, String strRecordId, String strBusinessUnit, String strApprovalType){
        // MT-17850-Starts
        List<Opportunity> applications = ApprovalUtility.getOpportunityList(strRecordId);
        if (applications != null && !applications.isEmpty()) {
            validateFinalRejectedApplication(applications[0]);
        }
        // MT-17850-Ends
        ApprovalUtility.saveRejectDataForApprovalType(strRejectReason, strRecordId, strBusinessUnit, strApprovalType);
    }

    /**
     * @description : this method is for submitting final approval.
     * @return string
     */
    private static void updateFinalApproval(){
        approvalIns.Approver__c = loanApplication.FCU_Approver__c;
        approvalIns.Approved_Date__c = System.now();
        loanApplication.Is_Final_Approval__c = false;
    }

    /**
     * @description Used to approve the record
     * @param strRecordId
     * @param strActualApproverName
     * @param strComment
     * @param strApprovalType
     * @param strObjectType
     * @param LoanAmount
     * @param boolReturnToL0
     * @return String
     */
    @AuraEnabled
    public static String approveTheRecord(ApproveRecordWrapper approveRecordWrapper){

        Savepoint sp = Database.setSavepoint();
        try{
            approveRecordWrapperIns = approveRecordWrapper;
            string strRecordId = approveRecordWrapperIns.strRecordId;
            String strApprovalType = approveRecordWrapperIns.strApprovalType;
            List<Opportunity> lstOpportunity = ApprovalUtility.getOpportunityList(strRecordId);
            // MT-17850-Starts
            if (lstOpportunity != null && !lstOpportunity.isEmpty()){
                loanApplication = lstOpportunity[0];
                validateFinalRejectedApplication(loanApplication);
            }
            // MT-17850-Ends
            List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(strRecordId);
            // RCU approval without ProcessInstance (Option 1) - Starts
            // An RCU approval started on the custom path (Approval__c.Is_Custom_RCU_Approval__c = true) has no work item.
            // It is actioned on Approval__c and the loan only, so it can never land on a Sanction / Pre-DO / Underwriter
            // work item of the same loan. Approvals started on the old path (flag false) continue below as before.
            Approval__c customRcuApproval = RCUApprovalService.getPendingCustomRcuApproval(strRecordId);
            if (customRcuApproval != null && loanApplication != null
                && (RCUApprovalService.isRcuApprover(customRcuApproval, UserInfo.getUserId())
                    || (lstApproval != null && !lstApproval.isEmpty() && lstApproval[0].Id == customRcuApproval.Id))) {
                return approveCustomRcuApproval(customRcuApproval, strApprovalType);
            }
            // RCU approval without ProcessInstance (Option 1) - Ends
            workItems = [SELECT Id, ProcessInstanceId
                         FROM ProcessInstanceWorkitem
                         WHERE ProcessInstance.TargetObjectId = :strRecordId
                         WITH USER_MODE];
            // MT-17850-Starts
            // if(lstOpportunity != null){
            //         loanApplication = lstOpportunity[0];
            // }
            // MT-17850-Ends
            if (lstApproval != null && !lstApproval.isEmpty()){
                approvalIns = lstApproval[0];
            }
            req = new Approval.ProcessWorkitemRequest();
            String strProcessInstanceId = '';
            boolean isFinalApproval = false;
            for (ProcessInstanceWorkitem workItem : workItems){
                strProcessInstanceId = workItem.ProcessInstanceId;
                req.setWorkitemId(workItem.Id);
                if (strApprovalType == GlobalConstants.REFER){
                    req.setAction(GlobalConstants.APPROVE);
                } else if (strApprovalType == GlobalConstants.SEND_BACK_ACTION){
                    req.setAction(GlobalConstants.REJECT);
                } else{
                    req.setAction(strApprovalType);
                }
            }
            approvalStatus = ApprovalUtility.getApprovalStatusByApprovalType(strApprovalType);
            //Logic for Approval
            if (approvalStatus == GlobalConstants.APPROVED){
                approvalIns.Approved_Date__c = System.now();
                if (approveRecordWrapperIns.isFinalApproval == true){
                    isFinalApproval = true;
                    approvalIns.Approval_Status__c = approvalStatus;
                    updateFinalApproval();
                } else{
                    Id nextApprover = approveRecordWrapperIns.nextApprover;
                    approvalIns.Approval_Status__c = GlobalConstants.APPROVED_SALES_L1;
                    approvalIns.Approver__c = nextApprover;
                    if (approvalIns.Type__c == 'FCU'){
                        loanApplication.FCU_Approver__c = nextApprover;
                    } else{
                        loanApplication.Credit_Approver__c = nextApprover;
                    }
                    ApprovalUtility.reAssignApprover(workItems, nextApprover);
                    ApprovalUtility.AddUserToOpportunityTeam(loanApplication.Id, nextApprover, GlobalConstants.Edit);

                    if (approvalIns.Type__c != 'FCU'){
                        ApprovalUtility.insertApprovalRecord(approvalIns.Id, loanApplication.Credit_Approver__c);
                    } else{
                        ApprovalUtility.insertApprovalRecord(approvalIns.Id, loanApplication.FCU_Approver__c);
                    }
                }
            }
            // If user take other than approve action
            else{
                if (strApprovalType == GlobalConstants.SEND_BACK_ACTION){
                    loanApplication.Credit_Approver__c = null;
                }
                approvalIns.Approval_Status__c = approvalStatus;
            }

            update as system loanApplication;
            update as system approvalIns;

            // get Approval Action for Comments.
            String strApprovalTypeForComment = (strApprovalType == GlobalConstants.REMOVED) ? GlobalConstants.RECALL : (strApprovalType == GlobalConstants.APPROVE) ? GlobalConstants.APPROVE : strApprovalType == GlobalConstants.REJECT ? GlobalConstants.REJECTED : (strApprovalType == GlobalConstants.SEND_BACK_ACTION) ? GlobalConstants.SEND_BACK_ACTION : '';
            //get Approver for Comments.
            string nextApproverForComments = approvalIns.Type__c == 'FCU' ? loanApplication.FCU_Approver__c == Userinfo.getUserId() ? null : loanApplication.FCU_Approver__c : loanApplication.Credit_Approver__c == Userinfo.getUserId() ? null : loanApplication.Credit_Approver__c;
            //Create Approval Commensts.
            createCommentsForApprovalOfLoan(strRecordId, strApprovalTypeForComment, approveRecordWrapperIns.strComment, Userinfo.getUserId(), nextApproverForComments, approvalIns.Approving_Authority_Level__c, null, strSchemeId, strProcessInstanceId, GlobalConstants.CREDIT, loanDelegationAmount, loanDelegationfor, loanApplication.stageName);
            //submit the Approval Process.
            if (approvalIns.Approval_Status__c == GlobalConstants.APPROVED || approvalIns.Approval_Status__c == GlobalConstants.REJECTED){
                processResults = Approval.process(req);
            }

            return strApprovalType;
        } catch (Exception ex){
            system.debug(LoggingLevel.info, 'Exception : ' + ex.getMessage() + '' + ex.getLineNumber());
            Database.rollback(sp);
            Database.releaseSavepoint(sp);
            Log.error(ex, Log.SeverityType.High);
            throw new AuraHandledException(ex.getMessage());
        } finally{
            Log.saveLogs();
        }
    }

    /**
     * @description RCU approval without ProcessInstance (Option 1). Same outcome as approveTheRecord, but done on
     *              Approval__c and the loan only: no ProcessInstanceWorkitem query, no work item reassignment and no
     *              Approval.process call. The final field updates of the FCU_Approval approval process are done in code
     *              (RCUApprovalService.applyFinalApproval / applyFinalRejection).
     * @param rcuApproval pending custom RCU approval of the loan
     * @param strApprovalType Approve, Reject, Refer or Send Back
     * @return String the approval type, or an error text the approval screen already shows as a toast
     */
    private static String approveCustomRcuApproval(Approval__c rcuApproval, String strApprovalType){
        Id currentUserId = UserInfo.getUserId();
        // Guard against double action: the approval must still be pending and the current user must be the RCU approver.
        if (!RCUApprovalService.isOpenCustomApproval(rcuApproval) || !RCUApprovalService.isRcuApprover(rcuApproval, currentUserId)){
            return RCUApprovalService.NOT_ALLOWED_MESSAGE;
        }
        approvalIns = rcuApproval;
        approvalStatus = ApprovalUtility.getApprovalStatusByApprovalType(strApprovalType);
        Boolean isFinalAction = false;
        if (approvalStatus == GlobalConstants.APPROVED){
            approvalIns.Approved_Date__c = System.now();
            if (approveRecordWrapperIns.isFinalApproval == true){
                approvalIns.Approval_Status__c = approvalStatus;
                updateFinalApproval();
                isFinalAction = true;
            } else{
                Id nextApprover = String.isNotBlank(approveRecordWrapperIns.nextApprover) ? Id.valueOf(approveRecordWrapperIns.nextApprover) : null;
                if (nextApprover == null){
                    return 'Unable to find Approver';
                }
                approvalIns.Approval_Status__c = GlobalConstants.APPROVED_SALES_L1;
                approvalIns.Approver__c = nextApprover;
                loanApplication.FCU_Approver__c = nextApprover;
                // No work item to reassign on the custom path (was ApprovalUtility.reAssignApprover(workItems, nextApprover)).
                ApprovalUtility.AddUserToOpportunityTeam(loanApplication.Id, nextApprover, GlobalConstants.Edit);
                ApprovalUtility.insertApprovalRecord(approvalIns.Id, nextApprover);
                RCUApprovalService.notifyUser(nextApprover, loanApplication.Id, 'RCU approval pending',
                                              'RCU approval for ' + loanApplication.Name + ' is pending with you.');
            }
        } else{
            if (strApprovalType == GlobalConstants.SEND_BACK_ACTION){
                loanApplication.Credit_Approver__c = null;
            }
            approvalIns.Approval_Status__c = approvalStatus;
            if (approvalStatus == GlobalConstants.REJECTED){
                isFinalAction = true;
            }
        }

        update as system loanApplication;
        update as system approvalIns;

        // Final approval / rejection actions of the FCU_Approval approval process, done in code
        // (replaces processResults = Approval.process(req) for RCU on the custom path).
        if (approvalIns.Approval_Status__c == GlobalConstants.APPROVED){
            RCUApprovalService.applyFinalApproval(loanApplication.Id);
        } else if (approvalIns.Approval_Status__c == GlobalConstants.REJECTED){
            RCUApprovalService.applyFinalRejection(loanApplication.Id);
        }

        String strApprovalTypeForComment = (strApprovalType == GlobalConstants.REMOVED) ? GlobalConstants.RECALL : (strApprovalType == GlobalConstants.APPROVE) ? GlobalConstants.APPROVE : strApprovalType == GlobalConstants.REJECT ? GlobalConstants.REJECTED : (strApprovalType == GlobalConstants.SEND_BACK_ACTION) ? GlobalConstants.SEND_BACK_ACTION : '';
        String nextApproverForComments = loanApplication.FCU_Approver__c == currentUserId ? null : loanApplication.FCU_Approver__c;
        // No ProcessInstance on the custom path, so the process instance id is blank.
        createCommentsForApprovalOfLoan(loanApplication.Id, strApprovalTypeForComment, approveRecordWrapperIns.strComment, currentUserId, nextApproverForComments, approvalIns.Approving_Authority_Level__c, null, strSchemeId, '', GlobalConstants.CREDIT, loanDelegationAmount, loanDelegationfor, loanApplication.StageName);

        // Replaces the standard approval email to the submitter (RCU manager) on the final action.
        if (isFinalAction){
            RCUApprovalService.notifyUser(loanApplication.FCU_Manager__c, loanApplication.Id, 'RCU approval ' + approvalIns.Approval_Status__c,
                                          'RCU approval for ' + loanApplication.Name + ' is ' + approvalIns.Approval_Status__c + '.');
        }
        return strApprovalType;
    }

    private static void validateFinalRejectedApplication(Opportunity application){
        if (application != null && application.Sub_Stage__c == GlobalConstants.UNDERWRITER_REJECTED){
            throw new AuraHandledException(System.Label.FCU_Withdrawn_Rejected_Error_Message);
        }
    }

    /**
     * @description Used to create comments
     * @param strLoanId
     * @param strAction
     * @param strComments
     * @param strFromUserId
     * @param strToUserId
     * @param strFromUserLevel
     * @param strToUserLevel
     * @param strScheme
     * @param strProcessInstanceId
     * @param strType
     * @param delegationLoanAmount
     * @param idDelegationFor
     * @param strStage
     */
    @AuraEnabled
    public static void createCommentsForApprovalOfLoan(String strLoanId, String strAction, String strComments, String strFromUserId, String strToUserId, String strFromUserLevel, String strToUserLevel, String strScheme, String strProcessInstanceId, String strType, Double delegationLoanAmount, Id idDelegationFor, String strStage){
        ApprovalUtility.createCommentsForApprovalOfLoan(strLoanId, strAction, strComments, strFromUserId, strToUserId, strFromUserLevel, strToUserLevel, strScheme, strProcessInstanceId, strType, delegationLoanAmount, idDelegationFor, strStage, null, null, null, null);
    }

    /**
     * @description wrapper class for Approvethe record method
     */
    public class ApproveRecordWrapper{
        /** @description variable to store recordid*/
        @AuraEnabled
        public String strRecordId{ get; set; }
        /** @description variable to store ActualApproverName*/
        @AuraEnabled
        public String strActualApproverName{ get; set; }
        /** @description variable to store Comment*/
        @AuraEnabled
        public String strComment{ get; set; }
        /** @description variable to store ApprovalType*/
        @AuraEnabled
        public String strApprovalType{ get; set; }
        /** @description variable to store ObjectType*/
        @AuraEnabled
        public String strObjectType{ get; set; }
        /** @description variable to store LoanAmount*/
        @AuraEnabled
        public Double loanAmount{ get; set; }
        /** @description variable to store ReturnToL0*/
        @AuraEnabled
        public Boolean boolReturnToL0{ get; set; }
        /** @description variable to store UW Approval*/
        @AuraEnabled
        public Boolean isUWApproval{ get; set; }
        /** @description variable to store isFinalApproval*/
        @AuraEnabled
        public Boolean isFinalApproval{ get; set; }
        /** @description variable to store nextApprover*/
        @AuraEnabled
        public string nextApprover{ get; set; }

    }

}