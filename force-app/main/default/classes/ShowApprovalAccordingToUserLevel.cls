/**
* @author Salesforce.com Foundation
* @date 23/07/2023
* @testclass ShowApprovalAccordingToUserLevel
* @description Class written to control the logic for Approval process
**/
public without sharing class ShowApprovalAccordingToUserLevel {
    private static final String PAXPL_PRODUCT_TYPE = 'PQXPL';
    private static final String XPL_PRODUCT_TYPE = 'XPL';
    private static final String DEFAULT_PAXPL_REJECT_REASON = 'FI negative';
    private static Boolean isFinalApproval;
    private static Opportunity loanApplication;
    private static Applicant__c Applicant;
    private static Approval_Matrix__c apprMatrix;
    private static Approval__c approvalIns;
    private static Approval__c approvalOld;
    private static ApproveRecordWrapper approveRecordWrapperIns;
    private static String approvalStatus;
    private static String strApprovalType;
    private static Approval.ProcessWorkitemRequest req;
    private static List<ProcessInstanceWorkitem> workItems;
    private static Approval.ProcessResult processResults;
    private static List<User_Branch__c> userBranchList = new  List<User_Branch__c>();
    private static Double loanDelegationAmount=0;
    private static Id loanDelegationfor=null;
    private static String strSchemeId = '';
    private static String NxtApprover = '';
    private static Boolean proceedApproval = true;
    private static string currentApproverId;
    private static Boolean isCreditApproval = false;
    private static List<Deviations_Conditions__c> listmanualDeviations;
    private static List<Loan_Asset__c> loanAsset;
    
     /**
    * @description Return the wrapper for Approval record
    * @param strUserLevel 
    * @param strRecordId 
    * @return String 
    */  
    @AuraEnabled(Cacheable=true)
    public static String getTheApprovalRecordsAccordingToUserLevel(String strUserLevel, String strRecordId) {
        try{
String currentUserRoleName = '';
            List <ApprovalHistoryWrapper> lstApprovalHistoryOfWrapper = new List <ApprovalHistoryWrapper> ();
            Map <Id, UserApprovalLevelWrapper> mapOfUserApprovals = new Map <Id, UserApprovalLevelWrapper> ();
            List <UserApprovalLevelWrapper> lstApprovelLevelWrapper = new List <UserApprovalLevelWrapper> ();
            List <UserApprovalLevelWrapper> lstApprovelLevelWrapperOthers = new List <UserApprovalLevelWrapper> ();
            List <Id> lstIdForOpportunity = new List <Id> ();
            List <ProcessInstanceWorkitem> lstApprovalHistory = new List <ProcessInstanceWorkitem> ();
            
            Id userId = UserInfo.getUserId();
            
            List<UserRole> currentUserRole = [SELECT Id, Name FROM UserRole WHERE Id=:UserInfo.getUserRoleId()];
            if(!currentUserRole.isEmpty()){
                currentUserRoleName = currentUserRole[0].Name;
            }
            List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(strRecordId);
            if(!lstApproval.isEmpty()){
                approvalIns = lstApproval[0];
            }
            // RCU approval runs in parallel with the underwriter approval. When the latest approval is the RCU (FCU)
            // approval, the underwriter must still get the underwriter approval, not the RCU approval and its
            // Approve / Reject / Refer / FCU Send Back buttons.
            useUnderwriterApprovalForUnderwriter(strRecordId, userId);
            List <ProcessInstance> lstProcessInstance = [SELECT Id, Status, TargetObject.name, TargetObjectId, SubmittedById,
                                                        SubmittedBy.Name, ProcessDefinition.DeveloperName,
                                                        (SELECT Id, StepStatus, ActorId, OriginalActorId, ProcessInstanceId, 
                                                        Actor.Name, IsPending,OriginalActor.Name, ElapsedTimeInDays, ElapsedTimeInMinutes, 
                                                        CreatedDate, ProcessNodeId ,ProcessNode.Name, Comments, createdbyId, createdby.Name 
                                                        FROM StepsAndWorkitems order by CreatedDate desc) 
                                                        FROM ProcessInstance where TargetObjectId =:strRecordId 
                                                        WITH USER_MODE ];
            if (!lstProcessInstance.isEmpty()) 
            {
                for (ProcessInstance objProcessInstance: lstProcessInstance)
                {
                    // RCU (FCU_Approval) work items are only for the RCU approver; every other work item
                    // (Sanction / Pre-DO / underwriter) is only for the underwriter (Credit Approver).
                    // Without this an RCU user could get the underwriter's work item and its
                    // Refer / Approve / Send Back / Reject / Recommend Approval buttons.
                    Boolean isRcuWorkItem = objProcessInstance.ProcessDefinition?.DeveloperName == RCUApprovalService.LEGACY_APPROVAL_PROCESS;
                    Boolean isRoleApprover = isRcuWorkItem
                        ? approvalIns.Loan__r.FCU_Approver__c == userId
                        : approvalIns.Loan__r.Credit_Approver__c == userId;
                    for (ProcessInstanceHistory objProcessInstanceWorkItem: objProcessInstance.StepsAndWorkitems)
                    {
                            UserApprovalLevelWrapper objUserForApproval = new UserApprovalLevelWrapper();
                            
                            // If current user is referred
                            objUserForApproval.boolReferral = (approvalIns.Referred_To__c == userId) ? true : false;
								// If actor and createdby of workitem is current user and current user is the approver
                                if( objProcessInstanceWorkItem.ActorId != null &&
                                    (objProcessInstanceWorkItem.ActorId == userId || objProcessInstanceWorkItem.CreatedbyId == userId) && 
                                    objProcessInstanceWorkItem.StepStatus == GlobalConstants.PENDING && 
                                    objProcessInstanceWorkItem.IsPending  == true &&
                                    isRoleApprover)
                                {
                                   objUserForApproval.strApprovalDate=objProcessInstanceWorkItem.CreatedDate.format('dd/MM/yyyy hh:mm:ss');
                                   objUserForApproval.strApproverName = objProcessInstanceWorkItem.Actor.Name;
                                   objUserForApproval.strSubmitterName = objProcessInstance.SubmittedBy.Name;
                                   objUserForApproval.strAuthorityLevel = approvalIns.Approving_Authority_Level__c;
                                   objUserForApproval.strBERemarks = approvalIns.BE_Sanction_Remarks__c ;
                                   objUserForApproval.boolOpportunity = true;
                                   objUserForApproval.recIdForSubmitter = objProcessInstance.SubmittedById;
                                   objUserForApproval.boolSubmitter = (objUserForApproval.recIdForSubmitter == userId) ? true : false;
                                   objUserForApproval.boolReferral = (approvalIns.Referred_To__c == userId) ? true : false;
                                   objUserForApproval.recIdForApprover = objProcessInstanceWorkItem.ActorId;
                                   objUserForApproval.recIdForObject = objProcessInstance.TargetObjectId;
                                   objUserForApproval.recIdForObjectBackEnd = objProcessInstance.TargetObjectId;
                                   objUserForApproval.strNameForObject = objProcessInstance.TargetObject.name;
                                   objUserForApproval.strObjectName = GlobalConstants.LOAN;
                                   objUserForApproval.strUserLevel = strUserLevel;
                                   objUserForApproval.strOnBehalfUserName = UserInfo.getName();
                                   objUserForApproval.strOnBehalfUserNameId = userId;
                                   mapOfUserApprovals.put(objProcessInstance.TargetObjectId, objUserForApproval);
                                   lstIdForOpportunity.add(objProcessInstance.TargetObjectId);
                               }
                    	}
                }
                List <Opportunity> lstOpportunity = [SELECT Id, Name, Credit_Approver__c,
                                                            Credit_Approver__r.User_Level__c, 
                                                            StageName, OwnerId 
                                                     FROM Opportunity 
                                                     WHERE id in: lstIdForOpportunity
                                                     WITH USER_MODE ];

                for (Opportunity ObjOpp: lstOpportunity) 
                {

                    String strApprovalAuthority = '';
                    String strCreditApprovalLevel = '';
                    String strCreditApproverUserLevel = '';
                    String strCreditApproverUser = '';
                    UserApprovalLevelWrapper oppWrp = mapOfUserApprovals.get(ObjOpp.Id);
                    oppWrp.isCurrentUserCreditApprover = currentUserRoleName.contains('Credit') ? TRUE : FALSE;
                    oppWrp.strNameForObject += ' -';
                    oppWrp.loanAmount = null;
                    oppWrp.boolManualUnderWriting = true;
                    oppWrp.boolReferral = (approvalIns.Referred_To__c == userId) ? true : false;
                    oppWrp.boolEnableForward = true;
                    if(ObjOpp.Credit_Approver__c == userId)
                    {
                        oppWrp.boolReferral = (approvalIns.Referred_To__c == userId) ? true : false;
                        oppWrp.boolEnableForward = false;
                    }
                    oppWrp.boolReturn = (ObjOpp.Credit_Approver__c != null 
                                            && ObjOpp.Credit_Approver__r.User_Level__c != null 
                                            && ObjOpp.Credit_Approver__r.User_Level__c != 'L0') ? true : false;

                    if ((oppWrp.recIdForSubmitter == ObjOpp.Credit_Approver__c) && ObjOpp.Credit_Approver__c == UserInfo.getUserId()) {
                            oppWrp.boolSubmitterReturn = true;
                        } else if (approvalIns.Referred_To__c == Userinfo.getUserId()) {
                            oppWrp.boolReferral = true;
                        } else {
                            oppWrp.boolSubmitterReturn = false;
                        }
                        mapOfUserApprovals.put(ObjOpp.Id,oppWrp);
                }
            }
            // RCU approval without ProcessInstance (Option 1) - Starts
            // A custom-path RCU approval has no ProcessInstance work item, so the block above never shows it.
            // Show it to the RCU approver from Approval__c, and use that approval for the screen even when a newer
            // Sanction / Pre-DO approval exists on the same loan (so both can run in parallel).
            addCustomRcuApprovalForUser(strRecordId, strUserLevel, userId, mapOfUserApprovals, lstIdForOpportunity);
            // RCU approval without ProcessInstance (Option 1) - Ends
            if (mapOfUserApprovals.size()> 0) {
                lstApprovelLevelWrapperOthers.addAll(mapOfUserApprovals.values());
            }

            if (!lstApprovelLevelWrapperOthers.isEmpty()) {
                for (UserApprovalLevelWrapper objUSer: lstApprovelLevelWrapperOthers) {
                    if((strRecordId == null || strRecordId == '')){
                        lstApprovelLevelWrapper.add(objUSer);
                    }
                    else {
                        if (objUSer.recIdForObject == strRecordId){
                            lstApprovelLevelWrapper.add(objUSer); 
                        }
                    }
                }
            }

            ApprovalHistoryWrapperForUI objUIWrapper = new ApprovalHistoryWrapperForUI();
            if (lstApprovelLevelWrapper.size() != 0) {
                objUIWrapper.lstApprovelLevelWrapper = lstApprovelLevelWrapper;
            }
            LIst <Loan_Approval_Comments__c> lstLoanApprovalComments = ApprovalUtility.getApprovalComments(strRecordId);
            for (Loan_Approval_Comments__c objApproval: lstLoanApprovalComments) {
                ApprovalHistoryWrapper objApprovalHistoryWrapper = new ApprovalHistoryWrapper();
                objApprovalHistoryWrapper.strNewRecodId = strRecordId;
                objApprovalHistoryWrapper.createdDate = objApproval.CreatedDate;
                objApprovalHistoryWrapper.strNodeId = objApproval.Process_Instance_ID__c;
                objApprovalHistoryWrapper.strCreatedDate = objApproval.CreatedDate.format();
                objApprovalHistoryWrapper.strStatus = objApproval.Action__c;
                objApprovalHistoryWrapper.strType = objApproval.Approval__r.Type__c;
                objApprovalHistoryWrapper.strAssignedToName = objApproval.To_User__c != null ? objApproval.To_User__r.Name  : '';
                objApprovalHistoryWrapper.strAssignedToId = objApproval.To_User__c != null ? objApproval.To_User__c : null;
                objApprovalHistoryWrapper.strActualApproverId = objApproval.From_User__c != null ? objApproval.From_User__c : null;
                objApprovalHistoryWrapper.strActualApproverName = objApproval.From_User__c != null ? objApproval.From_User__r.Name : '';
                objApprovalHistoryWrapper.strSendBackReason = objApproval.Send_Back_Reason__c != null ? objApproval.Send_Back_Reason__c : '';
                objApprovalHistoryWrapper.strFromUserLevel = objApproval.From_User_Level__c != null ? objApproval.From_User_Level__c : 'NA';
                
                
                if(String.isBlank(objApproval.Loan_Parameters__c)){
                    objApprovalHistoryWrapper.strComments = objApproval.Comments__c;
                }else{
                    objApprovalHistoryWrapper.strComments = objApproval.Comments__c + ' | ' + objApproval.Loan_Parameters__c  ;
                }
                lstApprovalHistoryOfWrapper.add(objApprovalHistoryWrapper);
            }
            lstApprovalHistoryOfWrapper.sort();
            for (Integer i = 0; i <lstApprovalHistoryOfWrapper.size(); i++) {
                if (lstApprovalHistoryOfWrapper[i].strNodeName == GlobalConstants.APPROVAL_SUBMITTED &&
                    lstApprovalHistoryOfWrapper.size()> i + 1 &&
                    lstApprovalHistoryOfWrapper[i + 1].strStatus == GlobalConstants.SUBMITTED) 
                    {
                        lstApprovalHistoryOfWrapper[i].strAssignedToName = lstApprovalHistoryOfWrapper[i + 1].strAssignedToName;
                        lstApprovalHistoryOfWrapper[i].strAssignedToId = lstApprovalHistoryOfWrapper[i + 1].strAssignedToId;
                        lstApprovalHistoryOfWrapper.remove(i + 1);
                    }
            }
            objUIWrapper.lstApprovalHistoryOfWrapper = lstApprovalHistoryOfWrapper;
            objUIWrapper.blnShowReportButtons =  ApprovalService.CheckPVOpportutyAndSantionAprovalRecord(strRecordId);
            objUIWrapper.blnShowOASApprovalButtons =  ApprovalService.checkOASApprovalIsAvailable(strRecordId);
            objUIWrapper.lstApprovalRecord = approvalIns;
            if(lstApproval.size() > 1){
                objUIWrapper.oldApprovalRecord = lstApproval[1];
                if(lstApproval[1].Approval_Status__c == 'Send Back' && lstApproval[1].Type__c == approvalIns.Type__c){
                    objUIWrapper.isResubmission = true;
                }
            }if(lstApproval[0].Loan__r.Sector__c != GlobalConstants.BPL_SECTOR){
                objUIWrapper.loanAssetRecord = ApprovalUtility.getLoanAssetData(strRecordId);
            }
            objUIWrapper.loanApplicantRecord = ApprovalUtility.getApplicantDetails(strRecordId);
            List<BRE_Output__c> breOutput = ApprovalUtility.getBreOutputData(strRecordId);
            if(!breOutput.isEmpty()){
                objUIWrapper.breOutputRecord = breOutput[0];
            }
            objUIWrapper.addonProducts = ApprovalUtility.getAddonProducts(strRecordId);
            objUIWrapper.manualDeviations = ApprovalUtility.getManualDeviations(strRecordId);
            
            
            return JSON.serialize(objUIWrapper);
        }catch(Exception ex){
            system.debug(ex.getMessage()+ex.getLineNumber());
            Log.error(ex, Log.SeverityType.High);
            throw new AuraHandledException(ex.getMessage()+ex.getLineNumber());
        }
        finally{
            Log.saveLogs();
        }
    }
    /**
* @description Used to send a notification to the Referrer
* @param userId 
* @param recordId 
* @param referComments 
*/
    @AuraEnabled
    public static string  referralApproval(String userId,String recordId, String referComments){
       string ApprovalStatus = ApprovalUtility.handlereferralApproval(userId,recordId,referComments);
       return ApprovalStatus;
    }

//---------------------------Commented for Future scope. not in Use As of now.----------------------------------

   /* private static String creditUnderwriterApprovalReturntoL0(){
        string returnString = '';
        Approval_Matrix__c apprMatrix = ApprovalUtility.getApproverDetails(loanApplication.Credit_Approver__c);
        Id userId = Userinfo.getUserId();
        if(apprMatrix.RecordType.Name == GlobalConstants.CREDIT_UNDERWRITING && apprMatrix.Approving_Authority_Level__c!=GlobalConstants.L1)
        {
            String approverId = ApprovalUtility.getApproverId(GlobalConstants.CREDIT_UNDERWRITING, GlobalConstants.L1, null, loanApplication.Branch__c,loanApplication.Sector__c,GlobalConstants.PASS_VEHICLE);
            ApprovalUtility.insertApprovalRecord(approvalIns.id, (Id)approverId);
            createCommentsForApprovalOfLoan(approveRecordWrapperIns.strRecordId, GlobalConstants.SEND_BACK,approveRecordWrapperIns.strComment,
                                            apprMatrix.User__c, null, apprMatrix?.Approving_Authority_Level__c,
                                            '', null, workItems[0].ProcessInstanceId,
                                            GlobalConstants.CREDIT,null,null,loanApplication.stageName);
            returnString = GlobalConstants.SEND_BACK;
            if(approverId !=null && loanApplication != null && approvalIns != null){
                loanApplication.Credit_Approver__c = approverId;
                approvalIns.Approval_Status__c = GlobalConstants.SEND_BACK_CREDIT;
                approvalIns.Approver__c = approverId;
                ApprovalUtility.reAssignApprover(workItems,approverId);
            }
            update as system loanApplication;
            
        }
        else
        {
            returnString = ApprovalUtility.updateTheRequestToReturnToL0Queue(approveRecordWrapperIns.strRecordId, approveRecordWrapperIns.strComment);
            approvalIns.Approval_Status__c = GlobalConstants.SEND_BACK;
            approvalIns.Approver__c = userId;
        }
        return returnString;
    }*/
    
    //---------------------------Commented for Future scope. not in Use As of now.----------------------------------
    /*
        private static void creditUnderwriterApproval(){
        
            Integer maxExposure = 0;
            Id approverId = null;
            if(loanApplication.Sector__c == GlobalConstants.BAU_SECTOR || loanApplication.Sector__c == GlobalConstants.BLM_SECTOR )
            {
                AggregateResult result = [Select MAX(Minimum_Exposure__c) Exposure from Approval_Matrix__c where Vertical_Sector__c =: loanApplication.Sector__c WITH SYSTEM_MODE];
                maxExposure = (result!=null) ? Integer.valueOf(result.get('Exposure')) : 0;
                if(loanApplication.Is_Final_Approval__c == true)
                {
                    approvalIns.Approval_Status__c = approvalStatus; // added part of UDBTEY-7546
                    approvalIns.Approver__c =  loanApplication.Credit_Approver__c;
                    processResults = Approval.process(req);
                }
                // Approval Matrix RecordType = Sales Underwriting
                else if(apprMatrix.RecordType.Name == GlobalConstants.SALES_UNDERWRITING)
                {
                    // Authority level L1 for Sales Underwriting
                    if(apprMatrix.Approving_Authority_Level__c==GlobalConstants.L1)
                    {
                        approvalIns.Approver__c =  loanApplication.Credit_Approver__c;
                        if(approvalStatus == GlobalConstants.APPROVED)
                        {
                            approvalIns.Approval_Status__c = GlobalConstants.APPROVED_SALES_L1;

                            approverId = ApprovalUtility.getApproverId(apprMatrix.RecordType.Name,apprMatrix.Approving_Authority_Level__c,null,loanApplication.Branch__c,loanApplication.Sector__c,GlobalConstants.PASS_VEHICLE);
                            
                            if(approverId != null){
                                loanApplication.Credit_Approver__c = approverId;
                                ApprovalUtility.reAssignApprover(workItems,approverId);
                            }
                        }
                        else
                        {
                            processResults = Approval.process(req);  
                        }
                    }
                    // Authority level L2 for Sales Underwriting
                    if(apprMatrix.Approving_Authority_Level__c==GlobalConstants.L2)
                    {
                        approvalIns.Approver__c =  loanApplication.Credit_Approver__c;
                        if(approvalStatus == GlobalConstants.APPROVED)
                        {
                            approvalIns.Approval_Status__c = GlobalConstants.APPROVED_SALES_L2;
                            approverId = ApprovalUtility.getApproverId(apprMatrix.RecordType.Name,GlobalConstants.L3,null,loanApplication.Branch__c,loanApplication.Sector__c,GlobalConstants.PASS_VEHICLE);
                            if(approverId!=null){
                                loanApplication.Credit_Approver__c = approverId;
                            ApprovalUtility.reAssignApprover(workItems,approverId);
                            }
                        }
                        else{
                            processResults = Approval.process(req);
                        }
                    }
                    // Authority level L3 for Sales Underwriting
                    if(apprMatrix.Approving_Authority_Level__c==GlobalConstants.L3)
                    {
                        approvalIns.Approver__c =  loanApplication.Credit_Approver__c;
                        if(approvalStatus == GlobalConstants.APPROVED)
                        {
                            approverId = ApprovalUtility.getApproverId(GlobalConstants.CREDIT_UNDERWRITING,GlobalConstants.L1,null,loanApplication.Branch__c,loanApplication.Sector__c,GlobalConstants.PASS_VEHICLE);
                            if(approverId!=null){
                                loanApplication.Credit_Approver__c = approverId;
                                ApprovalUtility.reAssignApprover(workItems,approverId);
                            }
                        }   
                        else{
                            processResults = Approval.process(req);
                        }
                    }
                    if(loanApplication.Group_Exposure__c > maxExposure)
                    {
                        approvalIns.Approver__c =  loanApplication.Credit_Approver__c;
                        if(approvalStatus == GlobalConstants.APPROVED)
                        {   
                            approvalIns.Approval_Status__c = GlobalConstants.APPROVED_SUPERIOR_SALES;
                            approverId = ApprovalUtility.getApproverId(GlobalConstants.CREDIT_UNDERWRITING,GlobalConstants.L6,null,loanApplication.Branch__c,loanApplication.Sector__c,GlobalConstants.PASS_VEHICLE);
                            if(approverId!=null){
                                if(approverId!=null){
                                loanApplication.Credit_Approver__c = approverId;
                                loanApplication.Is_Final_Approval__c = true;
                            ApprovalUtility.reAssignApprover(workItems,approverId);
                            }
                            else{
                                processResults = Approval.process(req);
                            }
                        }
                    }
                }
                else if(apprMatrix.RecordType.Name == GlobalConstants.CREDIT_UNDERWRITING)
                {

                    if(apprMatrix.Approving_Authority_Level__c == GlobalConstants.L1)
                    {
                        approvalIns.Approver__c =  loanApplication.Credit_Approver__c;
                        if(approvalStatus == GlobalConstants.APPROVED){
                            //Logic to Assign the Superior Credit Manager
                            approvalIns.Approval_Status__c =GlobalConstants.APPROVED_CREDIT_L1;
                            approverId = ApprovalUtility.getApproverId(GlobalConstants.CREDIT_UNDERWRITING,'',loanApplication.Group_Exposure__c,loanApplication.Branch__c,loanApplication.Sector__c,GlobalConstants.PASS_VEHICLE);
                            if(approverId!=null){
                                loanApplication.Credit_Approver__c = approverId;
                                ApprovalUtility.reAssignApprover(workItems,approverId);
                            }
                        }else{
                            processResults = Approval.process(req);
                        }
                    }
                    if(apprMatrix.Approving_Authority_Level__c != GlobalConstants.L1)
                    {
                        approvalIns.Approver__c =  loanApplication.Credit_Approver__c;
                        if(approvalStatus == GlobalConstants.APPROVED){
                            //Logic to Assign the Superior Credit Manager
                            approvalIns.Approval_Status__c =GlobalConstants.APPROVED_SUPERIOR_CREDIT;
                            approverId = ApprovalUtility.getApproverId(GlobalConstants.SALES_UNDERWRITING,'',loanApplication.Group_Exposure__c,loanApplication.Branch__c,loanApplication.Sector__c,GlobalConstants.PASS_VEHICLE);
                            if(approverId!=null){
                                loanApplication.Credit_Approver__c = approverId;
                                if(loanApplication.Group_Exposure__c <=maxExposure ){
                                    loanApplication.Is_Final_Approval__c = true;                                
                                }
                                ApprovalUtility.reAssignApprover(workItems,approverId);
                            }
                        }else{
                            processResults = Approval.process(req);
                        }
                    }
                }
            }

            if (processResults!=null && processResults.isSuccess())
            {
                String strApprovalTypeForComment = (approveRecordWrapperIns.strApprovalType == GlobalConstants.REMOVED) ? GlobalConstants.RECALL : (approveRecordWrapperIns.strApprovalType == GlobalConstants.APPROVE) ? GlobalConstants.APPROVE  : approveRecordWrapperIns.strApprovalType == GlobalConstants.REJECT ? approveRecordWrapperIns.strApprovalType : '';
                createCommentsForApprovalOfLoan(approveRecordWrapperIns.strRecordId, strApprovalTypeForComment, approveRecordWrapperIns.strComment,
                                                Userinfo.getUserId(), null, apprMatrix?.Approving_Authority_Level__c,
                                                null, strSchemeId, workItems[0].ProcessInstanceId,
                                                GlobalConstants.CREDIT,loanDelegationAmount,loanDelegationfor,loanApplication.stageName);
            }
        }
    }*/


/**
* @description : this method is to get Next Approval Status.
* @return string
*/
@testVisible
private static String getNextApprovalStatus(){
    String nextApproalStatus = '';

    if(approvalIns.Approval_Status__c == GlobalConstants.REFERRED_COMMENTS){
       approvalIns.Approval_Status__c = approvalIns.Old_Approval_Status__c;
    }

    if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED_SALES_L1){
        nextApproalStatus = GlobalConstants.APPROVED_CREDIT_L1;
    } else if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED_CREDIT_L1){
        nextApproalStatus = GlobalConstants.APPROVED_SUPERIOR_CREDIT;
    } else if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED_SUPERIOR_CREDIT){
        nextApproalStatus = GlobalConstants.APPROVED;
    } else if(approvalIns.Approval_Status__c == GlobalConstants.SUBMITTED){
        nextApproalStatus = GlobalConstants.APPROVED_SALES_L1;
    }
    return nextApproalStatus;
}
/**
* @description : this method is for updating user on Opportunity and ressign user.
* @param nextApprover 
* @return string
*/

private static void updateApprover(Id nextApprover){
    approvalIns.Approver__c = nextApprover;
    loanApplication.Credit_Approver__c = nextApprover;
    ApprovalUtility.reAssignApprover(workItems, nextApprover);
}
/**
* @description : this method is for submitting final approval.
* @return string
*/
private static void updateFinalApproval(){
    isFinalApproval = true;
    approvalIns.Event__c = '';  
    approvalIns.Event_Reason__c = '';
    approvalIns.Approved_Date__c = System.now();
    loanApplication.Is_Final_Approval__c = false;
    
}

/**
* @description : if current user is Next approver skip the Approval set.
* @param currentUser
* @param nextApprover
*/ 
public static boolean skipApproval(String currentUser, String nextApprover) {
    Boolean skipApproval = false;

    Map<String, User_Branch_Mapping__c> ubmMap = ApprovalUtility.checkLevelForForward(currentUser);

    String targetLevel = approvalIns.Highest_Credit_Approving_Authority_Level__c;

    // Safety check
    if (String.isNotBlank(targetLevel)) {

        Integer targetNum = Integer.valueOf(targetLevel.replaceAll('[^0-9]', ''));

        for (String key : ubmMap.keySet()) {

            // Skip invalid keys
            if (String.isBlank(key)) continue;

            String numericPart = key.replaceAll('[^0-9]', '');

            if (numericPart == '') continue;

            Integer keyNum = Integer.valueOf(numericPart);

            if (keyNum >= targetNum) {
                skipApproval = true;
                break;
            }
        }
    }

    // Existing condition
    if (currentUser == nextApprover) {
        skipApproval = true;
    }

    return skipApproval;
}

/**
* @description : if current user is Next approver skip the Approval set.
* @param currentApproverId
* @param assignedhighestCredit
*/ 
public static boolean checkHighestCreditApprover(String currentApproverId, String assignedhighestCredit){
    if(String.isBlank(assignedhighestCredit)){
        return true;
    }
    if(String.isNotBlank(currentApproverId) && String.isNotBlank(assignedhighestCredit) && currentApproverId == assignedhighestCredit){
        return true;
    }
    
    String currentApproverLevel = ApprovalUtility.getUserLevelforcomments(loanApplication, currentApproverId);
    String assignedApproverLevel = ApprovalUtility.getUserLevelforcomments(loanApplication, assignedhighestCredit);
    
    if(String.isNotBlank(currentApproverLevel) && String.isNotBlank(assignedApproverLevel)){
        String currentNumPart = currentApproverLevel.replaceAll('[^0-9]', '');
        String assignedNumPart = assignedApproverLevel.replaceAll('[^0-9]', '');
        
        if(String.isNotBlank(currentNumPart) && String.isNotBlank(assignedNumPart)){
            Integer currentNum = Integer.valueOf(currentNumPart);
            Integer assignedNum = Integer.valueOf(assignedNumPart);
            
            if(currentNum >= assignedNum){
                return true;
            }
        }
    }
    
    return false;
}

/**
* @description : To get Approver Id based on recordType and group Exposure
* @param userId
*/ 
public static void updateApprovalAssignedDate(String userId){
    if(userId != null && userId != ''){
    List<User_Branch_Mapping__c> lstCreditUsers = [SELECT Id, User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c  
                                                        FROM User_Branch_Mapping__c 
                                                        WHERE User__c =:userId
                                                        AND Type__c = :GlobalConstants.CREDIT_MANAGER
                                                        WITH SYSTEM_MODE];
        if(!lstCreditUsers.isEmpty()){
            lstCreditUsers[0].Approval_Assigned_On__c = System.now();
        }
        UPDATE AS SYSTEM lstCreditUsers;
    }
}

private static Boolean isPaxplProductType(String productType){
    if(String.isBlank(productType)){
        return false;
    }
    String normalizedProductType = productType.trim().toUpperCase();
    return normalizedProductType == PAXPL_PRODUCT_TYPE;
}

/**
* @description : this method is for Sampled Case Approval.
* @return string
*/
private static string sampledCaseApproved(){
    Set<String> intermediateStatus = new Set<String>{GlobalConstants.APPROVED_SALES_L1, GlobalConstants.APPROVED_CREDIT_L1, GlobalConstants.APPROVED_SUPERIOR_CREDIT};
    string nextApprover = approveRecordWrapperIns.nextApprover;
    approvalIns.Approval_Status__c = getNextApprovalStatus();
    List<User_Branch__c> creditUserList;
    //This condition is for BPL to skip Sales L1 Approval and set Apprvoal status to Approved by Credit L1 after C1 Apprvoal.
    if(loanApplication.Sector__c == GlobalConstants.BPL_SECTOR && (approvalIns.Approval_Status__c == GlobalConstants.APPROVED_SALES_L1 || (approvalIns.Approval_Status__c == GlobalConstants.REFERRED_COMMENTS && approvalIns.Old_Approval_Status__c == GlobalConstants.SUBMITTED))){
        approvalIns.Approval_Status__c = getNextApprovalStatus();
    }
    // this block runs when the ABM Apprves the loan Application
    if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED_SALES_L1){
        //
        if(nextApprover != null && nextApprover != ''){
            approvalIns.L1_Credit_Underwriter__c = nextApprover;
            User_Branch__c empMstrNSm = ApprovalUtility.getEmployeeMaster(nextApprover);
            if(empMstrNSm != null){
                empMstrNSm.Approval_Assigned_On__c = System.now();
                userBranchList.add(empMstrNSm);
            }

        }else{
            if(approvalOld != null && approvalOld.L1_Credit_Underwriter__c != null && (approvalOld.Approval_Status__c == GlobalConstants.APPROVED || approvalOld.Approval_Status__c == GlobalConstants.SEND_BACK || approvalOld.Approval_Status__c == GlobalConstants.REJECTED) && approvalOld.Type__c == approvalIns.Type__c){
                nextApprover = approvalOld.L1_Credit_Underwriter__c;
            	approvalIns.L1_Credit_Underwriter__c = nextApprover;
            }else{
                Boolean isFESRoundRobin = false;
                system.debug('loanApplication.Sector__c : '+loanApplication.Sector__c);
                system.debug('loanApplication.Contract_Type__c : '+loanApplication.Contract_Type__c);
                App_Constants__mdt multiAssetThreshold = App_Constants__mdt.getInstance('Multi_Asset_Threshold_for_C1');
                decimal thresholdValue = Decimal.ValueOf(multiAssetThreshold.Value__c);
                if(loanApplication.Sector__c == GlobalConstants.VERTICAL_BRE && loanApplication.Contract_Type__c == GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
                    List<User_Branch__c> ubmList = ApprovalUtility.getCreditUserForRoundRobin('C1', loanApplication.Sector__c, loanApplication.Contract_Type__c,'',false);
                    if(!ubmList.isEmpty()){
                        isFESRoundRobin = true;
                        nextApprover = ubmList[0].User__c;
                        ubmList[0].Approval_Assigned_On__c = System.now();
                        userBranchList.add(ubmList[0]);
                        approvalIns.L1_Credit_Underwriter__c = nextApprover;
                    }
                }else if(loanApplication.Sector__c == GlobalConstants.BLM_SECTOR && loanAsset[0].Asset_Usage__c == GlobalConstants.LOAN_ASSET_DEMO_VEHICLE){
                    List<User_Branch__c> ubmList = ApprovalUtility.getCreditUserForRoundRobin('C1', loanApplication.Sector__c,'',GlobalConstants.LOAN_ASSET_DEMO_VEHICLE ,false);
                    if(!ubmList.isEmpty()){
                        isFESRoundRobin = true;
                        nextApprover = ubmList[0].User__c;
                        ubmList[0].Approval_Assigned_On__c = System.now();
                        userBranchList.add(ubmList[0]);
                        approvalIns.L1_Credit_Underwriter__c = nextApprover;
                    }
                }else if(loanApplication.Total_No_of_Units__c >= thresholdValue){
                    List<User_Branch__c> ubmList = ApprovalUtility.getCreditUserForRoundRobin('C1','','','',true);
                    if(!ubmList.isEmpty()){
                        isFESRoundRobin = true;
                        nextApprover = ubmList[0].User__c;
                        ubmList[0].Approval_Assigned_On__c = System.now();
                        userBranchList.add(ubmList[0]);
                        approvalIns.L1_Credit_Underwriter__c = nextApprover;
                    }
                }
                
                if(!isFESRoundRobin){
                    creditUserList = ApprovalUtility.getCreditUser(loanApplication.Branch__c,'C1');
                    if(!creditUserList.isEmpty()){
                        nextApprover = creditUserList[0].User__c;
                        creditUserList[0].Approval_Assigned_On__c = System.now();
                        userBranchList.add(creditUserList[0]);
                        approvalIns.L1_Credit_Underwriter__c = creditUserList[0].User__c;
                    }
                }
            }
            
            if(loanApplication.First_Credit_UW_submission_Timestamp__c == null){
                    loanApplication.First_Credit_UW_submission_Timestamp__c = System.now();
                }
        }
        
    }
    
    if(intermediateStatus.contains(approvalIns.Approval_Status__c)){
        // this block runs when the C1 Apprves the loan Application
        if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED_CREDIT_L1){
            isCreditApproval = true;
            Boolean skipApproval = false;
            if(approvalIns.Highest_Credit_Approving_Authority_Level__c == 'C1' || (loanApplication.Sector__c == GlobalConstants.VERTICAL_BCV && !listmanualDeviations.isEmpty())){
                skipApproval = true;
            }else{
                skipApproval = skipApproval( loanApplication.Credit_Approver__c,nextApprover);
            }
            approvalIns.Approval_Status__c = skipApproval ? getNextApprovalStatus() : approvalIns.Approval_Status__c;

            if(nextApprover != null && nextApprover != ''){
                approvalIns.Assigned_Highest_Credit_User__c = nextApprover;
            }
            
        }
        // this block runs when the Highest credit Approves the loan Application
        if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED_SUPERIOR_CREDIT){
            boolean proceedforward = checkHighestCreditApprover(approvalIns.Approver__c,approvalIns.Assigned_Highest_Credit_User__c);
            if(proceedforward){
                string highestApproverLevel = approvalIns.Highest_Sales_Approving_Authority_Level__c;
            	loanApplication.Is_Final_Approval__c = true;
                approvalIns.Final_Credit_Approved__c = true;
                isCreditApproval = true;
                if(loanApplication.First_Credit_UW_Finish_Timestamp__c == null){
                    loanApplication.First_Credit_UW_Finish_Timestamp__c = System.now();
                    User_Branch__c empMstrNSm = ApprovalUtility.getEmployeeMaster(UserInfo.getUserId());
                    loanApplication.First_Approval_Credit_User_Level__c = empMstrNSm.Sales_User_Level__c;
                    loanApplication.First_Approval_Credit_User__c = UserInfo.getUserId();
                }
                //this is for BCV vertical to handle the highset Credit Approver assignent
                if(loanApplication.Sector__c == GlobalConstants.VERTICAL_BCV){
                    //Manual deviations are Not added then consider the level from BRE skip Final Sles if authority is L1
                    if(listmanualDeviations.isEmpty()){
                        if(approvalIns.Highest_Sales_Approving_Authority_Level__c == 'L1'){
                            approvalIns.Approval_Status__c = GlobalConstants.APPROVED;
                            nextApprover = '';
                        }else{
                            nextApprover = getSalesApprover(highestApproverLevel);
                        }
                    }else{
                        // if manual Deviations are added then the C1 Approval is considered as Final
                        approvalIns.Approval_Status__c = GlobalConstants.APPROVED;
                        nextApprover = '';
                    }
                }else{
                    // for Personal Loan
                    if(loanApplication.Sector__c == GlobalConstants.BPL_SECTOR && ( approvalIns.Highest_Sales_Approving_Authority_Level__c == '' || approvalIns.Highest_Sales_Approving_Authority_Level__c == null)){
                        approvalIns.Approval_Status__c = GlobalConstants.APPROVED;
                        nextApprover = '';
                    }else{
                        // for other verticls
                        nextApprover = getSalesApprover(highestApproverLevel);
                    }
                }
            }else{
                approvalIns.Approval_Status__c = GlobalConstants.APPROVED_CREDIT_L1;
                nextApprover = approvalIns.Assigned_Highest_Credit_User__c;
            }
        }
        if(nextApprover != null && nextApprover != ''){

            //Add the Delegated Approver Details -----
            DelegateApprovalController.DelegateApprovalWrapper daw = DelegateApprovalController.checkDelegateApproval(nextApprover,System.now(), loanApplication.Id);
            if(daw.delegateApproverPresent == true){
                nextApprover = daw.delegatedApprover;
                approvalIns.Event__c = GlobalConstants.FORWARDED_FOR_DELEGATION;
            }else{
                approvalIns.Event__c = '';
            }   

           //check employee master events---------
            if(daw.delegateApproverPresent == false){// skip Checking Events if approver is Deligated.
                CheckEmployeeMasterEvents.UserEventWrapper eventWrapperMain = CheckEmployeeMasterEvents.checkEventsMain(nextApprover,loanApplication,approvalIns);
                if(eventWrapperMain.status){
                    nextApprover = eventWrapperMain.managerId;
                    approvalIns.Event__c = eventWrapperMain.event;
                    approvalIns.Event_Reason__c = eventWrapperMain.reason;
                    
                }else{
                    approvalIns.Event__c = '';
                    approvalIns.Event_Reason__c = '';
                }
            }
           
            if(nextApprover != null && nextApprover != '' && approvalIns.Approval_Status__c == GlobalConstants.APPROVED_CREDIT_L1){
                approvalIns.Assigned_Highest_Credit_User__c = nextApprover;
            }

            updateApprover(nextApprover);
            NxtApprover = nextApprover;
        }
    }
    if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED || loanApplication.Is_Final_Approval__c){
        //MT-17025
        if (approvalIns.Assigned_Highest_Sales_User__c != null && 
            approvalIns.Assigned_Highest_Sales_User__c != approvalIns.Approver__c &&        
            approvalIns.Approver__c == UserInfo.getUserId()){
                approvalIns.Approval_Status__c = GlobalConstants.APPROVED_SUPERIOR_CREDIT;
                nextApprover = getSalesApprover(approvalIns.Highest_Sales_Approving_Authority_Level__c);
                updateApprover(approvalIns.Assigned_Highest_Sales_User__c);
        } else{
            updateFinalApproval();
            nextApprover = 'Approved';
        }
    }
    return nextApprover;
}

// method to get higestSales Approver.
/**
* @description :method to find highest sales Approver..
* @param highestApproverLevel 
* @return string
*/
private static string getSalesApprover(string highestApproverLevel){
    
        string approverId;
        string userlevel;
        string nsmApproverId;
    	system.debug(LoggingLevel.INFO,'highestApproverLevel : '+highestApproverLevel);
        Integer approvingAuthorityLevel = Integer.valueOf(highestApproverLevel.replaceAll('[^0-9]', ''));
        system.debug(LoggingLevel.INFO,'approvingAuthorityLevel : '+approvingAuthorityLevel);
        // If approving authority level greater than and equals to 4 then get NSM from NSM mapping
        if(approvingAuthorityLevel >= 4){
                nsmApproverId = ApprovalUtility.getNSMApprover(loanApplication, approvalIns);// Query to get NSM or L4 user from Approval Matrix..
                system.debug(LoggingLevel.INFO,'nsm Approver Id : '+ nsmApproverId);
        }
        if(nsmApproverId != null && nsmApproverId != ''){
            // If approving authority level is 4 then NSM is the approver
            if(approvingAuthorityLevel == 4){
                    approverId = nsmApproverId;
            }
            // if approving authority level greater than 4 then take NSM hierarchy
            else if(approvingAuthorityLevel > 4 && nsmApproverId != null){
                User_Branch__c empMstrNSm = ApprovalUtility.getEmployeeMaster(nsmApproverId);// Query to get Employee master record if NSM user;
                system.debug(LoggingLevel.INFO,'Sales Approver > L4 : '+ empMstrNSm.SAP_ID__c);
                approverId = ApprovalUtility.getApprover(empMstrNSm.SAP_ID__c ,highestApproverLevel);// query to get Approving_Authority_Level__c user from Employee master.
                system.debug(LoggingLevel.INFO,'Sales Approver > L4 : '+ approverId);
            }
            // If approving authority level less than 4 then take BE hierarchy
            else if(approvingAuthorityLevel < 4){
                system.debug(LoggingLevel.INFO,'Sales Approver < L4 : '+ approverId);
                approverId = ApprovalUtility.getApprover(loanApplication.BE_Code__c,highestApproverLevel);
            }
        }else{
            approverId = ApprovalUtility.getApprover(loanApplication.BE_Code__c,highestApproverLevel);
        }
        system.debug(LoggingLevel.INFO,'Final Approver : '+ approverId);
    return approverId;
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
public static String approveTheRecord(ApproveRecordWrapper approveRecordWrapper) 
{
        Savepoint sp = Database.setSavepoint();
        try{
            String strRecordId = approveRecordWrapper.strRecordId;
            String strActualApproverName = approveRecordWrapper.strActualApproverName;
            String strComment = approveRecordWrapper.strComment;
            String loanParam = approveRecordWrapper.loanParameter;
            String strApprovalType = approveRecordWrapper.strApprovalType;
            String strObjectType = approveRecordWrapper.strObjectType;
            Double loanAmount = approveRecordWrapper.loanAmount;
            Boolean boolReturnToL0 = approveRecordWrapper.boolReturnToL0;
            string nextApprover = approveRecordWrapper.nextApprover;
            string sendBackReason = approveRecordWrapper.sendBackReason;
            string strRejectReason = approveRecordWrapper.rejectReason;
            string strBusinessUnit = approveRecordWrapper.businessUnit;

            approveRecordWrapperIns = approveRecordWrapper;
            Id userId = Userinfo.getUserId();
           
            List <Opportunity> lstOpportunity = ApprovalUtility.getOpportunityList(strRecordId);
            List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(strRecordId);
            loanAsset = ApprovalUtility.getLoanAssetData(strRecordId);
            Applicant = ApprovalUtility.getApplicantDetails(strRecordId);
            listmanualDeviations = ApprovalUtility.getManualDeviations(strRecordId);
            workItems = [SELECT Id, ProcessInstanceId 
                                                        FROM ProcessInstanceWorkitem 
                                                        WHERE ProcessInstance.TargetObjectId =: strRecordId 
                                                        WITH USER_MODE ];
           if(lstOpportunity != null){
                loanApplication = lstOpportunity[0];
           }
           Boolean isPaxplProduct = loanApplication != null && isPaxplProductType(loanApplication.PL_Product_Type__c);
           Boolean isPaxplPreDoSalesApproval = isPaxplProduct && lstApproval != null && !lstApproval.isEmpty() && lstApproval[0].Type__c == GlobalConstants.PRE_DO_APPROVAL && lstApproval[0].Highest_Sales_Approving_Authority_Level__c == 'L1'; //PL-2111
           if(lstApproval != null && !lstApproval.isEmpty()){
                approvalIns = lstApproval[0];
                approvalOld = lstApproval.size() > 1 ? lstApproval[1] : null;
				
               if(approvalOld != null && approvalOld.L1_Credit_Underwriter__c != null  && approvalOld.Type__c == approvalIns.Type__c)
                {
            	approvalIns.L1_Credit_Underwriter__c = approvalIns.L1_Credit_Underwriter__c == null ? approvalOld.L1_Credit_Underwriter__c : approvalIns.L1_Credit_Underwriter__c;
                }
               
                if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED || 
                    approvalIns.Approval_Status__c == GlobalConstants.SEND_BACK || 
                        approvalIns.Approval_Status__c == GlobalConstants.REJECTED)
                {
                    strApprovalType = 'Action blocked : the Application is already '+approvalIns.Approval_Status__c;
                    proceedApproval = false;
                }

                if(approvalIns.Approver__c != userId)
                {
                    strApprovalType = 'Action blocked : the Application is already '+approvalIns.Approval_Status__c;
                    proceedApproval = false;
                }
                List<String> listReferStatus = new List<String>{'Referred to Sales','Referred to Credit','Refer'};
                if(approvalIns.Approval_Status__c != GlobalConstants.REFERRED_COMMENTS && !listReferStatus.contains(approvalIns.Approval_Status__c) && approvalIns.Approval_Status__c != GlobalConstants.SUBMITTED){
                    approvalIns.Old_Approval_Status__c = approvalIns.Approval_Status__c;
                }
           }
            if (boolReturnToL0 && proceedApproval) {
                String returnString = '';
                if(lstOpportunity!=null && lstApproval != null){
                    if(isPaxplProduct && String.isNotBlank(approveRecordWrapper.beSapCode)){
                        approvalIns.BE_SAP_Code__c = approveRecordWrapper.beSapCode.trim();
                    }

                    // For Credit Underwriting
                    if(approvalIns.Credit_Underwriting__c == true && 
                        (loanApplication.Sector__c == GlobalConstants.BAU_SECTOR || loanApplication.Sector__c == GlobalConstants.BLM_SECTOR)){

                            //Commented for Future scope. not in Use As of now.
                            //returnString = creditUnderwriterApprovalReturntoL0();
                    }else{
                        returnString = ApprovalUtility.updateTheRequestToReturnToL0Queue(strRecordId, strComment,approveRecordWrapper.loanParameter,sendBackReason);
                        approvalIns.Approval_Status__c = GlobalConstants.SEND_BACK;
                        approvalIns.Action_Timestamp__c = System.now();
                        approvalIns.Approval_Exit_Timestamp__c  = System.now();
                    }
                }
                update as system approvalIns;
                return returnString; 
            } 
            else{
                req = new Approval.ProcessWorkitemRequest();
                String strProcessInstanceId = '';
                boolean isFinalApproval = false;
                for (ProcessInstanceWorkitem workItem: workItems) {
                    strProcessInstanceId = workItem.ProcessInstanceId;
                    req.setWorkitemId(workItem.Id);
                    req.setAction(strApprovalType);
                }
                String approverId ='';
                
                approvalStatus = ApprovalUtility.getApprovalStatusByApprovalType(strApprovalType);
               
                if(lstApproval != null && !lstApproval.isEmpty() && lstOpportunity!=null && !lstOpportunity.isEmpty())
                {
                    // start nikhil
                     if(proceedApproval){
                    if(strApprovalType == GlobalConstants.REJECT && isPaxplProduct && String.isBlank(strRejectReason)){
                        strRejectReason = DEFAULT_PAXPL_REJECT_REASON;
                    }
                    // Get approval matrix record for the approver
                    apprMatrix = ApprovalUtility.getApproverDetails(loanApplication.Credit_Approver__c);
                    if(apprMatrix != null && approvalIns.Credit_Underwriting__c == true){
                        //Commented for Future scope. not in Use As of now.
                       // creditUnderwriterApproval();
                        
                    }
                    else if(approvalIns.Credit_Underwriting__c == false) {
                            // this logic if for FCU & FCU Underwriter Approveral.
                                    // If approval status is approved 
                                    if(approvalStatus == GlobalConstants.APPROVED){

                                        approvalIns.Approved_Date__c = System.now();
                                        if(isPaxplProduct && !isPaxplPreDoSalesApproval){ //PL-2111
                                            loanApplication.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
                                            if(Schema.SObjectType.Opportunity.fields.getMap().containsKey('CPC2_Not_Required__c')){
                                                loanApplication.put('CPC2_Not_Required__c', true);
                                            }
                                        }
                                        // Logic for Sampled Case start
                                        if(approvalIns.Credit_Approving_Authority_Level__c != null){
                                            string nextApproverId = sampledCaseApproved();
                                            if(nextApproverId == null || nextApproverId == ''){
                                                strApprovalType = 'Unable to find Approver';
                                            }
                                        } 
                                        //Logic for Sampled Case Stop
                                        else {
                                            //Changes Starts as per MT-17025
                                            String currentApproverLevelStr = ApprovalUtility.getUserLevelforcomments(loanApplication, userId);
                                            Integer currentApproverNum = String.isBlank(currentApproverLevelStr) ? 0 : Integer.valueOf(currentApproverLevelStr.replaceAll('[^0-9]', ''));
                                            Integer highestSalesNum = String.isBlank(approvalIns.Highest_Sales_Approving_Authority_Level__c) ? 0 : Integer.valueOf(approvalIns.Highest_Sales_Approving_Authority_Level__c.replaceAll('[^0-9]', ''));
                                            Boolean isCreditInvolved = approvalIns.Credit_Approving_Authority_Level__c != null || approvalIns.Highest_Credit_Approving_Authority_Level__c != null;
                                            //Changes Ends as per MT-17025

                                            // If approved by final approval or L1 is the approving authority level then it is final approval
                                            // This is non-sampled case where only sales approval is needed
                                            // if(loanApplication.Is_Final_Approval__c == true || approvalIns.Highest_Sales_Approving_Authority_Level__c == 'L1')  Added as per MT-17025                                           
                                            if((loanApplication.Is_Final_Approval__c == true && String.isBlank(approvalIns.Assigned_Highest_Sales_User__c))|| approvalIns.Highest_Sales_Approving_Authority_Level__c == 'L1' || (currentApproverNum >= highestSalesNum && !isCreditInvolved)){
                                                isFinalApproval = true;                               
                                                approvalIns.Approval_Status__c = approvalStatus; // added part of UDBTEY-7546
                                                approvalIns.Event__c = '';
                                                approvalIns.Event_Reason__c ='';
                                                updateFinalApproval();
                                            }
                                            else
                                            {
                                                string userlevel;
                                                approvalIns.Approval_Status__c = GlobalConstants.APPROVED_SALES_L1;
                                                approverId = getSalesApprover(approvalIns.Highest_Sales_Approving_Authority_Level__c);
                                                system.debug(LoggingLevel.INFO,'Sales Approver Id : '+ approverId);
                                                if(approverId != null){
                                                    //Add the Delegated Approver Details -----
                                                    DelegateApprovalController.DelegateApprovalWrapper daw = DelegateApprovalController.checkDelegateApproval(approverId, System.now(), loanApplication.Id);
                                                    if(daw.delegateApproverPresent == true){
                                                        approverId = daw.delegatedApprover;
                                                        approvalIns.Event__c = GlobalConstants.FORWARDED_FOR_DELEGATION;
                                                    }else{
                                                        approvalIns.Event__c = '';
                                                    }

                                                    //check employee master events---------
                                                    CheckEmployeeMasterEvents.UserEventWrapper eventWrapperMain = CheckEmployeeMasterEvents.checkEventsMain(approverId,loanApplication,approvalIns);
                                                    if(eventWrapperMain != null && eventWrapperMain.status == true){
                                                        approverId = eventWrapperMain.managerId;
                                                        approvalIns.Event__c = eventWrapperMain.event;
                                                        approvalIns.Event_Reason__c = eventWrapperMain.reason;
                                                    }else{
                                                        approvalIns.Event__c = '';
                                                        approvalIns.Event_Reason__c ='';
                                                    }
                                                    
                                                    approvalIns.Approver__c = approverId;
                                                    loanApplication.Credit_Approver__c = approverId;
                                                        User_Branch__c empMstr = ApprovalUtility.getEmployeeMaster(approverId);// Query to get Employee master record if approver user;
                                                        userlevel = empMstr.Sales_User_Level__c;// Query to get Level form the user role from Custom metadata
                                                        approvalIns.Current_Approver_Level__c = userlevel;
                                                        if(approvalIns.Highest_Sales_Approving_Authority_Level__c == userlevel || approvalIns.Approval_Status__c == GlobalConstants.APPROVED_SALES_L1){
                                                            loanApplication.Is_Final_Approval__c = true;
                                                        }
                                                    ApprovalUtility.reAssignApprover(workItems,approverId);
                                                    NxtApprover =  approverId;
                                                }else{
                                                    strApprovalType = 'Unable to find Approver';
                                                }
                                            }
                                        }
                                        //PL-2111 Move PQXPL Pre-DO ahead only after the required Sales L1 approval.
                                        if(isPaxplPreDoSalesApproval && approvalIns.Approval_Status__c == GlobalConstants.APPROVED){
                                            loanApplication.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
                                            if(Schema.SObjectType.Opportunity.fields.getMap().containsKey('CPC2_Not_Required__c')){
                                                loanApplication.put('CPC2_Not_Required__c', true);
                                            }
                                        }
                                    }
                                    else if(strApprovalType == 'Forword'){ 
                                        //Changes Starts as per MT-17025
                                        String currentUserRoleName = [SELECT UserRole.Name FROM User WHERE Id = :userId].UserRole?.Name;
                                        List<String> creditRoles = System.Label.Credit_Hirarchy_Roles.split(',');
                                        Boolean isCurrentUserSales = !creditRoles.contains(currentUserRoleName);
                                        if(isCurrentUserSales){
                                            system.debug('Sales User In');
                                            String currentLevelStr = ApprovalUtility.getUserLevelforcomments(loanApplication, userId);
                                            String targetLevelStr  = ApprovalUtility.getUserLevelforcomments(loanApplication, nextApprover);
                                            
                                            Integer currentNum = String.isBlank(currentLevelStr) ? 0 : Integer.valueOf(currentLevelStr.replaceAll('[^0-9]', ''));
                                            Integer targetNum  = String.isBlank(targetLevelStr) ? 0 : Integer.valueOf(targetLevelStr.replaceAll('[^0-9]', ''));
                                            Integer highestNum = String.isBlank(approvalIns.Highest_Sales_Approving_Authority_Level__c) ? 0 : Integer.valueOf(approvalIns.Highest_Sales_Approving_Authority_Level__c.replaceAll('[^0-9]', ''));
                                            if(currentNum < highestNum && targetNum >= highestNum){
                                                system.debug('IN 6A');
                                                approvalIns.Assigned_Highest_Sales_User__c = null;
                                            }
                                            else if(currentNum >= highestNum && targetNum < currentNum){
                                                approvalIns.Assigned_Highest_Sales_User__c = userId;
                                            }
                                            else if(currentNum >= highestNum && targetNum >= currentNum){
                                                system.debug('IN 6C');
                                                approvalIns.Assigned_Highest_Sales_User__c = null;
                                            }
                                            //Changes Ends as per MT-17025
                                        }
                                        // If user take other than approve action
                                        //Check for Delegation 
                                        DelegateApprovalController.DelegateApprovalWrapper daw = DelegateApprovalController.checkDelegateApproval(nextApprover, System.now(), loanApplication.Id);
                                            if(daw.delegateApproverPresent == true){
                                                nextApprover = daw.delegatedApprover;
                                                approvalIns.Event__c = GlobalConstants.FORWARDED_FOR_DELEGATION;
                                            }else{
                                                approvalIns.Event__c = '';
                                            }

                                        ApprovalUtility.reAssignApprover(workItems,nextApprover);
                                        loanApplication.Credit_Approver__c = nextApprover;
                                        approvalIns.Approver__c = nextApprover;
                                        List<User_Branch_Mapping__c> CreditUsers;
                                        if(loanApplication.Sector__c == GlobalConstants.VERTICAL_BRE || loanApplication.Sector__c == GlobalConstants.VERTICAL_BCV){
                                            CreditUsers = ApprovalUtility.getCreditUserByVertical(nextApprover,loanApplication.Sector__c);
                                            if(CreditUsers.IsEmpty()){
                                                CreditUsers = ApprovalUtility.getCreditUserLevel(nextApprover,loanApplication.Branch__c);
                                            }
                                        }else{
                                           CreditUsers = ApprovalUtility.getCreditUserLevel(nextApprover,loanApplication.Branch__c);
                                        }
                                        string currentLevel = CreditUsers.IsEmpty() == true ? '' : CreditUsers[0]?.Role__c;
                                        System.debug('current level :'+currentLevel);
                                        if(currentLevel == 'C1'){
                                            approvalIns.L1_Credit_Underwriter__c = nextApprover;
                                        }
                                    }
                                    else{
                                        approvalIns.Approval_Status__c = approvalStatus;
                                    }
                        }
                        if(strApprovalType == GlobalConstants.REMOVED) 
                        {
                            loanApplication.Credit_Approver__c = null;
                        }
                        if(approvalIns.Approval_Status__c != GlobalConstants.SUBMITTED){
                            loanApplication.Credit_Approval_Status__c = approvalIns.Approval_Status__c;
                        }
                         currentApproverId = loanApplication.Credit_Approver__c; 
                        if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED){
                            loanApplication.Credit_Approver__c = null;
                        }
                        if(approvalIns.Approval_Status__c == GlobalConstants.Rejected){
                            loanApplication.Credit_Approver__c = null;
                            if(isPaxplProduct){
                                approvalIns.Loan_Previous_Substage__c = loanApplication.Sub_Stage__c;
                                loanApplication.StageName = GlobalConstants.WITHDRAWN;
                                loanApplication.Sub_Stage__c = GlobalConstants.WITHDRAWN_APPLICATIONS;
                                loanApplication.Withdraw_Rejection_Reason__c = DEFAULT_PAXPL_REJECT_REASON;
                            }else{
                                approvalIns.Loan_Previous_Substage__c = loanApplication.Sub_Stage__c;
                                loanApplication.Sub_Stage__c = GlobalConstants.REJECT_REVIEW_SUBSTAGE;
                                loanApplication.Withdraw_Rejection_Reason__c = strRejectReason;
                                if(!String.isblank(strBusinessUnit)){
                                    loanApplication.New_Business_Unit_Name__c = strBusinessUnit;
                                }
                                loanApplication.Reject_Review_Start_Date__c = System.now();
                                App_Constants__mdt appConfig = App_Constants__mdt.getInstance('Reject_Review_Days');
                                if(appConfig != null && appConfig.value__c != null){
                                    loanApplication.Reject_Review_End_Date__c = System.now().addDays(Integer.valueOf(appConfig.value__c));
                                }else{
                                    loanApplication.Reject_Review_End_Date__c = System.now();
                                }
                            }
                        }
                        

                        if(strApprovalType != 'Unable to find Approver'){
                            if(!userBranchList.isEmpty()){
                                UPDATE AS SYSTEM userBranchList;
                            }
                            update as system loanApplication;//Update loanApplication record
                           
                            if(approvalIns.Approval_Status__c != GlobalConstants.APPROVED && approvalIns.Approval_Status__c != GlobalConstants.Rejected  && NxtApprover != ''){
                                // Shares approval record with the new approver
                                ApprovalUtility.insertApprovalRecord(approvalIns.Id, currentApproverId);

                                // add approver to Opportunity team member for document checklist.
                                if(loanApplication.Is_Final_Approval__c || approvalIns.Approval_Status__c == GlobalConstants.APPROVED_SALES_L1 || approvalIns.Approval_Status__c == GlobalConstants.APPROVED_CREDIT_L1 || (approvalIns.Approval_Status__c == GlobalConstants.SUBMITTED && loanApplication.Sector__c != GlobalConstants.BPL_SECTOR)){
                                    ApprovalUtility.AddUserToOpportunityTeam(loanApplication.Id, NxtApprover, GlobalConstants.Edit, approvalIns.Type__c);
                                } else if(!loanApplication.Is_Final_Approval__c){
                                    ApprovalUtility.AddUserToOpportunityTeam(loanApplication.Id, NxtApprover, GlobalConstants.read, approvalIns.Type__c);
                                }
                            }    

                            //get approverlevel
                            String currentApproverLevel = ApprovalUtility.getUserLevelforcomments(loanApplication,Userinfo.getUserId());
                                          

                            // get Approval Action for Comments.
                            String strApprovalTypeForComment = (strApprovalType == GlobalConstants.REMOVED) ? GlobalConstants.RECALL : 
                                                                (strApprovalType == GlobalConstants.APPROVE) ?  GlobalConstants.APPROVE  : strApprovalType == GlobalConstants.REJECT ? strApprovalType : '' ;
                            strApprovalTypeForComment = (strApprovalType == 'Forword') ? 'Forward' : strApprovalTypeForComment;
                            //get Approver for Comments.
                            string nextApproverForComments = currentApproverId;
                            

                            if(approvalIns.Approval_Status__c == GlobalConstants.APPROVED || approvalIns.Approval_Status__c == GlobalConstants.Rejected ){
                                processResults = Approval.process(req);
                                approvalIns.Approval_Exit_Timestamp__c  = System.now();
                            }
                            approvalIns.Action_Timestamp__c = System.now();
                            if(approvalIns.Approval_Status__c == GlobalConstants.Rejected){
                                approvalIns.Approval_Status__c = GlobalConstants.REJECT_REVIEW;
                            }
                            update as system approvalIns;  

                            //Create Approval Commensts.
                            ApprovalUtility.createCommentsForApprovalOfLoan(strRecordId, strApprovalTypeForComment, strComment,
                                                            Userinfo.getUserId(), nextApproverForComments, currentApproverLevel,
                                                            null, strSchemeId, strProcessInstanceId,
                                                            GlobalConstants.CREDIT,loanDelegationAmount,loanDelegationfor,loanApplication.stageName,
                                                            approvalIns.Submission_Timestamp__c,approvalIns.In_Progress_Timestamp__c,approveRecordWrapper.loanParameter,null);
                        }
                    } 
                return strApprovalType;
                }
                else 
                {
                 return null;
                }
                //end nikhil
            }
        }catch(Exception ex){
            system.debug('593 : '+ex.getMessage()+''+ex.getLineNumber());
            Database.rollback(sp);
            Database.releaseSavepoint(sp);
            Log.error(ex, Log.SeverityType.High);
            throw new AuraHandledException(ex.getMessage());
        }
        finally{
            Log.saveLogs();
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
public static void createCommentsForApprovalOfLoan(String strLoanId, String strAction, String strComments,
                                                   String strFromUserId, String strToUserId, String strFromUserLevel,
                                                   String strToUserLevel, String strScheme, String strProcessInstanceId,
                                                   String strType,Double delegationLoanAmount,Id idDelegationFor,String strStage) 

{
    List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(strLoanId);
    Datetime submissionTimestamp = lstApproval[0].Submission_Timestamp__c;
    Datetime inProgressTimestamp = lstApproval[0].In_Progress_Timestamp__c;

    ApprovalUtility.createCommentsForApprovalOfLoan( strLoanId,  strAction,  strComments,
                                                    strFromUserId,  strToUserId,  strFromUserLevel,
                                                    strToUserLevel,  strScheme,  strProcessInstanceId,
                                                    strType, delegationLoanAmount, idDelegationFor, strStage,submissionTimestamp,inProgressTimestamp,null,null);                                     
}
    

//     /**
// * @description : To save Reject reason data
// * @param strRejectReason
// * @param strRecordId
// * @return boolean
// */ 
//     @AuraEnabled
//     public static void saveRejectData(String strRejectReason , String strRecordId ,String strBusinessUnit){
//        ApprovalUtility.saveRejectData(strRejectReason, strRecordId, strBusinessUnit);
//     }
    
    /**
* @description Used to search records
* @param searchTerm 
* @param myObject 
* @param filter 
* @return List<sObject>
*/
    @AuraEnabled(cacheable = true)
    public static List<sObject> search(String searchTerm, string myObject, String filter) {
       			try{
            String myQuery = null;
            if(filter != null && filter != ''){
                myQuery = 'Select Id, Name, SAP_ID__c  from {0} Where Name Like \'%{1}%\' AND {2} LIMIT  5';
            }
            else {
                if(searchTerm == null || searchTerm == ''){
                    myQuery = 'Select Id, Name,SAP_ID__c from {0} Where LastViewedDate != NULL ORDER BY LastViewedDate DESC LIMIT 5';
                }
                else {
                    myQuery = 'Select Id, Name,SAP_ID__c from {0} Where Name Like \'%{1}%\' LIMIT  5';
                }
            }
            System.debug(String.format(myQuery, new List<String>{myObject,searchTerm,filter}));
            
            List<sObject> lookUpList = database.query(String.format(myQuery, new List<String>{myObject,searchTerm,filter}), AccessLevel.System_Mode);
            return lookUpList;
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            throw new AuraHandledException(ex.getMessage());
        }
         
    }  
   
    /**
* @description used to getcheckValidationCPVOutcome
* @param recId
* @return String
*/
     @Auraenabled
    public Static String checkValidationCPVOutcome(String recId){
    try{
    Bypass_Validation_Rules__c setting = Bypass_Validation_Rules__c.getInstance();
    string recordTypeName=[SELECT RecordType.DeveloperName FROM Opportunity WHERE Id=:recId].RecordType.DeveloperName;
    if( recordTypeName =='Vehicle_Loan'){
        list<Id> applicantIdList=new list<Id>();
        String validationMsg;
        for(Applicant__c applicant:[SELECT Id FROM Applicant__c WHERE Loan__c=:recId]){
            applicantIdList.add(applicant.Id);
        }
        for(Query_Verification__c qv:[SELECT Id,FI_Outcome__c FROM Query_Verification__c WHERE Applicant__c IN:applicantIdList ]){
            if(!string.isBlank(qv.FI_Outcome__c)){
                if(qv.FI_Outcome__c=='Negative'){
                    validationMsg=Label.CPV_Outcome_is_negative;
                }else{
                    return null;
                }
            }else{
                validationMsg=Label.CPV_Outcome_is_Blank;
            }
        }
        return validationMsg;
    }
    return null;
    }catch(exception ex){
        return null;
    }
    }

    /**
    * @description used to checkRateValidation
    * @param recId
    * @return String
    */
    @Auraenabled
    public Static ResponseWrapper checkRateValidation(String recId){
        ResponseWrapper rw = new ResponseWrapper();
        try{
            Opportunity loanApplicationDetails = [SELECT Id,Name, Contract_Type__c, Loan_Sanction_Date__c,DateTimeCreated__c,RecordType.Name,RecordType.DeveloperName, SOH_Stock_on_Hand__c,Loan_Account_Number__c,Parent_Contract_Branch__c,
                                                parent_contract_vertical__c,Parent_Closure_Value__c,Parent_Contract_Number__c, Sector__c, BE_Code__c,Parent_Contract_Status__c,
                                                Loan_Asset__r.Variant__r.Asset_MIS__c, StageName, Sub_Stage__c
                                                FROM Opportunity
                                                WHERE Id =: recId WITH SYSTEM_MODE];
            if(!Disable_Additional_Validations__c.getInstance().Disable_Rate_Mismatch_Validation__c && !AdditionalValidationService.isValidInterestRate(loanApplicationDetails)){
                rw.status = 'Failed';
                rw.message = App_Constants__mdt.getInstance('Rate_Mismatch_Error').Value_Long__c;
                return rw;
            }
            rw.status = 'Success';
            rw.message = '';
            return rw;
        }catch(exception ex){
            rw.status = 'Error';
            rw.message = ex.getMessage();
            return rw;
        }
    }
    

    /**
    * @description   This is a wrapper class for ResponseWrapper
    */

    public class ResponseWrapper{
        /** @description variable to store recordid*/
        @AuraEnabled
        public String status{get;set;}
        /** @description variable to store recordid*/
        @AuraEnabled
        public String message{get;set;}
    }
        
/**
* @description wrapper class for Approvethe record method
*/
public class ApproveRecordWrapper{
    /** @description variable to store recordid*/
    @AuraEnabled
    public String strRecordId{get;set;}
    /** @description variable to store ActualApproverName*/
    @AuraEnabled
    public String strActualApproverName{get;set;}
    /** @description variable to store Comment*/
    @AuraEnabled
    public String strComment{get;set;}
    /** @description variable to store ApprovalType*/
    @AuraEnabled
    public String strApprovalType{get;set;}
    /** @description variable to store ObjectType*/
    @AuraEnabled
    public String strObjectType{get;set;}
    /** @description variable to store LoanAmount*/
    @AuraEnabled
    public Double loanAmount{get;set;}
    /** @description variable to store ReturnToL0*/
    @AuraEnabled
    public Boolean boolReturnToL0{get;set;}
    /** @description variable to store nextApprover*/
    @AuraEnabled
    public string nextApprover{get;set;}
    @AuraEnabled
    public String loanParameter{get;set;}
    @AuraEnabled
    public String sendBackReason{get;set;}

    @AuraEnabled
    public String rejectReason{get;set;}
    @AuraEnabled
    public String businessUnit{get;set;}
    @AuraEnabled
    public String beSapCode{get;set;}
            
}    
    
    /**
* @description : Approval History Wrapper Class
*/ 
    public class ApprovalHistoryWrapperForUI {
        
        @AuraEnabled public List <ApprovalHistoryWrapper> lstApprovalHistoryOfWrapper { get;set;}
        @AuraEnabled public List <UserApprovalLevelWrapper> lstApprovelLevelWrapper { get; set;}
        @auraEnabled public  Approval__c lstApprovalRecord { get; set;}
        @auraEnabled public  List<Loan_Asset__c> loanAssetRecord { get; set;}
        @auraEnabled public  Applicant__c loanApplicantRecord { get; set;}
        @auraEnabled public  Approval__c oldApprovalRecord {get; Set;}
        @auraEnabled public  BRE_Output__c breOutputRecord {get; Set;}
        @auraEnabled public  boolean isResubmission {get; Set;}
        @AuraEnabled public List<Add_on_Product__c> addonProducts {get; set;}
        @auraEnabled public List<Deviations_Conditions__c> manualDeviations {get; set;}
        /**
         * @description : To show report buttons always on the screen
         */
        @AuraEnabled
        public Boolean blnShowReportButtons {get;set;}
        /**
         * @description : To show OAS Approval buttons always on the screen
         */
        @AuraEnabled
        public Boolean blnShowOASApprovalButtons {get;set;}
    }
    
    /**
* @description : Approval History Wrapper Class
*/ 
    public class ApprovalHistoryWrapper implements Comparable {
        
        /**
* @description : compareTo
* @param compareTo
* @return Integer
*/ 
        public Integer compareTo(Object compareTo) {
            if (createdDate.getTime() <((ApprovalHistoryWrapper) compareTo).createdDate.getTime()) {return 1;}
            if (createdDate.getTime()> ((ApprovalHistoryWrapper) compareTo).createdDate.getTime()) {return -1;}
            return 0;
        }
        @AuraEnabled public DateTime createdDate { get; set; }  
        @AuraEnabled public String strNewRecodId { get; set; } 
        @AuraEnabled public String strNodeName { get; set; } 
        @AuraEnabled public String strNodeId { get; set; }  
        @AuraEnabled public String strCreatedDate { get; set; } 
        @AuraEnabled public String strStatus { get; set; } 
        @AuraEnabled public String strType { get; set; } 
        @AuraEnabled public String strAssignedToName { get; set; } 
        @AuraEnabled public String strAssignedToId { get; set; } 
        @AuraEnabled public String strActualApproverName { get; set; } 
        @AuraEnabled public String strActualApproverId { get; set; } 
        @AuraEnabled public String strComments { get; set; }
        @AuraEnabled public String strSendBackReason { get; set; }
        @auraEnabled public string strFromUserLevel { get; set; }
    }

    /**
     * @description When the latest approval of the loan is the RCU (FCU) approval and the current user is the
     *              underwriter (Credit Approver) but not the RCU approver, use the latest non-RCU approval
     *              (Sanction / Pre-DO / ...) for the screen. Otherwise the underwriter gets the RCU approval screen
     *              and its RCU buttons. The RCU approver keeps the RCU approval.
     * @param strRecordId loan id
     * @param userId current user
     */
    private static void useUnderwriterApprovalForUnderwriter(String strRecordId, Id userId) {
        if (String.isBlank(strRecordId) || approvalIns == null || approvalIns.Type__c != GlobalConstants.FCU
            || approvalIns.Loan__r == null || approvalIns.Loan__r.Credit_Approver__c != userId
            || approvalIns.Approver__c == userId || approvalIns.Loan__r.FCU_Approver__c == userId) {
            return;
        }
        List<Approval__c> underwriterApprovals = [SELECT Id FROM Approval__c
                                                  WHERE Loan__c = :strRecordId
                                                  AND Type__c != :GlobalConstants.FCU
                                                  WITH SYSTEM_MODE
                                                  ORDER BY CreatedDate DESC LIMIT 1];
        if (!underwriterApprovals.isEmpty()) {
            Approval__c underwriterApproval = RCUApprovalService.getApprovalForScreen(underwriterApprovals[0].Id);
            if (underwriterApproval != null) {
                approvalIns = underwriterApproval;
            }
        }
    }

    /**
     * @description RCU approval without ProcessInstance (Option 1). Adds the pending custom RCU approval of the loan
     *              for its RCU approver (same wrapper values as a pending work item) and makes it the approval shown
     *              on the screen. Does nothing for other users, other approval types or approvals on the old path.
     * @param strRecordId loan id
     * @param strUserLevel
     * @param userId current user
     * @param mapOfUserApprovals loan id => pending approval wrapper (updated)
     * @param lstIdForOpportunity loan ids with a pending approval (updated)
     */
    private static void addCustomRcuApprovalForUser(String strRecordId, String strUserLevel, Id userId,
                                                    Map<Id, UserApprovalLevelWrapper> mapOfUserApprovals, List<Id> lstIdForOpportunity) {
        if (String.isBlank(strRecordId)) {
            return;
        }
        Approval__c customRcu = RCUApprovalService.getPendingCustomRcuApproval(Id.valueOf(strRecordId));
        if (customRcu == null || mapOfUserApprovals.containsKey(customRcu.Loan__c) || !RCUApprovalService.isRcuApprover(customRcu, userId)) {
            return;
        }
        if (approvalIns == null || approvalIns.Id != customRcu.Id) {
            approvalIns = RCUApprovalService.getApprovalForScreen(customRcu.Id);
        }
        Id approverId = customRcu.Approver__c != null ? customRcu.Approver__c : customRcu.Loan__r.FCU_Approver__c;
        Id submitterId = customRcu.Loan__r.FCU_Manager__c;
        Map<Id, User> users = new Map<Id, User>([SELECT Id, Name FROM User WHERE Id IN :new Set<Id>{ approverId, submitterId } WITH SYSTEM_MODE]);

        UserApprovalLevelWrapper wrp = new UserApprovalLevelWrapper();
        wrp.strApprovalDate = customRcu.CreatedDate.format('dd/MM/yyyy hh:mm:ss');
        wrp.strApproverName = users.containsKey(approverId) ? users.get(approverId).Name : '';
        wrp.strSubmitterName = users.containsKey(submitterId) ? users.get(submitterId).Name : '';
        wrp.strAuthorityLevel = customRcu.Approving_Authority_Level__c;
        wrp.strBERemarks = approvalIns?.BE_Sanction_Remarks__c;
        wrp.boolOpportunity = true;
        wrp.recIdForSubmitter = submitterId;
        wrp.boolSubmitter = (submitterId == userId);
        wrp.boolReferral = (customRcu.Referred_To__c == userId);
        wrp.recIdForApprover = approverId;
        wrp.recIdForObject = customRcu.Loan__c;
        wrp.recIdForObjectBackEnd = customRcu.Loan__c;
        wrp.strNameForObject = customRcu.Loan__r.Name + ' -';
        wrp.strObjectName = GlobalConstants.LOAN;
        wrp.strUserLevel = strUserLevel;
        wrp.strOnBehalfUserName = UserInfo.getName();
        wrp.strOnBehalfUserNameId = userId;
        wrp.loanAmount = null;
        wrp.boolManualUnderWriting = true;
        wrp.boolEnableForward = true;
        wrp.boolSubmitterReturn = false;
        wrp.boolReturn = false;
        wrp.isCurrentUserCreditApprover = false;
        mapOfUserApprovals.put(customRcu.Loan__c, wrp);
        lstIdForOpportunity.add(customRcu.Loan__c);
    }



    /**
* @description : User Approval Level Wrapper Class
*/
    public class UserApprovalLevelWrapper {
        //49468  changes
        @AuraEnabled public String strApprovalDate { get; set; } 
            @AuraEnabled public String strNodeName { get; set; } 
            @AuraEnabled public String strApproverName { get; set; } 
            @AuraEnabled public String strLocation { get; set; } 
            @AuraEnabled public String strSubLocation { get; set; } 
            @AuraEnabled public String strSubmitterName { get; set; } 
            @AuraEnabled public String strBERemarks { get; set; } 
            @AuraEnabled public String strAuthorityLevel { get; set; } 
            @AuraEnabled public Id recIdForSubmitter { get; set; } 
            @AuraEnabled public Id recIdForApprover { get; set; } 
            @AuraEnabled public Id recIdForObject { get; set; } 
            @AuraEnabled public Id recIdForObjectBackEnd { get; set; }  
            @AuraEnabled public String strNameForObject { get; set; } 
            @AuraEnabled public String strObjectName { get; set; } 
            @AuraEnabled public Boolean boolOpportunity { get; set; }  
            @AuraEnabled public Double loanAmount { get; set; }  
            @AuraEnabled public Boolean boolManualUnderWriting { get; set; }  
            @AuraEnabled public Boolean boolSubmitterReturn { get; set; }  
            @AuraEnabled public Boolean boolEnableForward { get; set; } 
            @AuraEnabled public Boolean boolSubmitterAndApprover { get; set; } 
            @AuraEnabled public Boolean boolSubmitter { get; set; } 
            @AuraEnabled public Boolean boolApprover { get; set; } 
            @AuraEnabled public Boolean boolReferral { get; set; } 
            @AuraEnabled public Boolean boolReturn { get; set; } 
            @AuraEnabled public Boolean isCurrentUserCreditApprover { get; set;}
            @AuraEnabled public String strUserLevel { get; set; } 
            @AuraEnabled public String strOnBehalfUserName { get; set; } 
        @AuraEnabled public Id strOnBehalfUserNameId { get; set; }
    }
    
    @AuraEnabled(cacheable=true)
    public static Id getUserIdByBeSapCode(String beSapCode) {
        if (String.isBlank(beSapCode)) {
            return null;
        }
        List<User> users = [
            SELECT Id
            FROM User
            WHERE SAP_ID__c = :beSapCode
            AND IsActive = true
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        return users.isEmpty() ? null : users[0].Id;
    }
}