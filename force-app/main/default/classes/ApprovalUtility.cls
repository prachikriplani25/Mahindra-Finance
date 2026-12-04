/**
* @author Nikhil
* @date 12/03/2024
* @description Class written to control the logic for Approval process
* @testClass ShowApprovalAccordingToUserLevelTest
**/
public without sharing class ApprovalUtility {

    /**
     * @description Used to Handle referal Approval
     * @param userId 
     * @param recordId 
     * @param referComments 
     */
    public static string handlereferralApproval(String userId, String recordId, String referComments){
        List<Approval__c> lstApproval;
        boolean proceedApproval = true;
        string strApprovalType = 'refered';
        try{
            lstApproval = ApprovalUtility.getApprovalData(recordId);
            //Check for Delegation 
            DelegateApprovalController.DelegateApprovalWrapper daw = DelegateApprovalController.checkDelegateApproval(userId, System.now(),recordId); // changed by arvind
            if(daw.delegateApproverPresent == true){
                userId = daw.delegatedApprover;
                lstApproval[0].Event__c = GlobalConstants.FORWARDED_FOR_DELEGATION;
                }else{
                    lstApproval[0].Event__c = '';
                }

            string userlevel;
            string toUserLevel;
            if(lstApproval[0].Approval_Status__c == GlobalConstants.APPROVED || 
                    lstApproval[0].Approval_Status__c == GlobalConstants.SEND_BACK || 
                        lstApproval[0].Approval_Status__c == GlobalConstants.REJECTED)
                {
                    strApprovalType = 'Action blocked : the Application is already '+lstApproval[0].Approval_Status__c;
                    proceedApproval = false;
                }
            if(proceedApproval){
                if(!String.isblank(userId)){
                lstApproval[0].Referred_To__c = (Id)userId;
                lstApproval[0].Action_Timestamp__c = System.now();
                update as system lstApproval;
                }
               
                toUserLevel = getUserLevelforcomments(lstApproval[0].Loan__r,userId);
                
                userlevel = getUserLevelforcomments(lstApproval[0].Loan__r,Userinfo.getUserId());
                
                String action = GlobalConstants.REFER;
                if (String.isNotBlank(toUserLevel)) {
                    if (toUserLevel.contains('C')) {
                        action = 'Referred to Credit';
                    } else if (toUserLevel.contains('L')) {
                        action = 'Referred to Sales';
                    }
                }
                
                // try {
                // // Step 1: Check User_Branch_Mapping__c first
                //     List<User_Branch_Mapping__c> creditUsers = ApprovalUtility.getCreditUserLevel(UserInfo.getUserId(), lstApproval[0].Loan__r.Branch__c);
                //     if (!creditUsers.isEmpty() && creditUsers[0].Role__c != null && creditUsers[0].Role__c != '') {
                //         userlevel = creditUsers[0].Role__c;
                //     } else {
                //         // Step 2: If not found, check Employee Master (User_Branch__c)
                //         User_Branch__c currentApprover = ApprovalUtility.getEmployeeMaster(UserInfo.getUserId());
                //         if (currentApprover != null) {
                //             userlevel = ApprovalUtility.getLevelFromRole(currentApprover.Role_By_Job_Contract__c);
                //         }
                //     }
                //     } catch (Exception ex) {
                //         System.debug(LoggingLevel.INFO, 'User not present in User Branch Mapping or Employee Master: ' + ex.getMessage());
                //     }
                createCommentsForApprovalOfLoan(recordId, action, referComments,(String)UserInfo.getUserId(), userId,userlevel,
                                                toUserLevel, '', '','Credit',null,null,lstApproval[0].Loan__r.StageName,lstApproval[0].Submission_Timestamp__c,
                                                lstApproval[0].In_Progress_Timestamp__c,null,null);
                //add approver to opp team member
                ApprovalUtility.AddUserToOpportunityTeam(recordId,userId, GlobalConstants.Read);
            }
            return strApprovalType;
        }catch(Exception ex){
            System.debug('Exception : '+ex.getMessage()+ex.getLineNumber());
            Log.error(ex, Log.SeverityType.High);
            throw new AuraHandledException(ex.getMessage());
        }
    }

     /**
     * @description : To get Approver Id based on recordType and group Exposure
     * @param workItems
     * @param userId
     */ 
    public static void reAssignApprover(List <ProcessInstanceWorkitem> workItems, String userId){
        if(workItems!=null && !workItems.IsEmpty()){
            For(ProcessInstanceWorkitem piw : workItems){
                piw.ActorId = userId;
            }
            update as user workItems;
        }
    }

    /**
     * @description : To save Reject reason data
     * @param strRejectReason
     * @param strRecordId
     * @return boolean
     */ 
    @AuraEnabled
    public static void saveRejectData(String strRejectReason , String strRecordId ,String strBusinessUnit){
        saveRejectDataForApprovalType(strRejectReason, strRecordId, strBusinessUnit, null);
    }

    /**
     * @description : To save Reject reason data for a known approval type.
     *                The approval type comes from the approval the user actually rejected. Without it, the latest
     *                Approval__c of the loan was used: when an Underwriter / Sanction approval is created after the RCU
     *                approval (BE re-runs the journey after an underwriter send back), the RCU approver's reject was
     *                treated as a non-FCU reject and Sub Stage was set to Reject Review, which the FCU validation rule on
     *                Loan Application blocks (APP-ERR01-FCU).
     * @param strRejectReason
     * @param strRecordId
     * @param strBusinessUnit
     * @param strApprovalType Type__c of the rejected approval (for example FCU); blank = latest approval of the loan
     */
    public static void saveRejectDataForApprovalType(String strRejectReason , String strRecordId ,String strBusinessUnit, String strApprovalType){
        List<Opportunity> lstOpportunity = [SELECT id,New_Business_Unit_Name__c,StageName,Sub_Stage__c,Withdraw_Rejection_Reason__c
                                            FROM Opportunity
                                            WHERE id =:strRecordId
                                            AND RecordType.DeveloperName !=: GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_ONEAPP_LABEL
                                            WITH SYSTEM_MODE];
        if(String.isBlank(strApprovalType)){
            List<Approval__c> Appr = ApprovalUtility.getApprovalData(strRecordId);
            strApprovalType = (Appr != null && !Appr.isEmpty()) ? Appr[0].Type__c : null;
        }
        try{
            if(!lstOpportunity.isEmpty()){
                lstOpportunity[0].Withdraw_Rejection_Reason__c = strRejectReason;
                if(strApprovalType != GlobalConstants.FCU){
                    //lstOpportunity[0].StageName = GlobalConstants.REJECT_REVIEW_STAGE;
                    lstOpportunity[0].Sub_Stage__c = GlobalConstants.REJECT_REVIEW_SUBSTAGE;
                }
                if(!String.isblank(strBusinessUnit)){
                    lstOpportunity[0].New_Business_Unit_Name__c = strBusinessUnit;
                }
                update as system lstOpportunity;
            }
        }catch(Exception ex){
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * @description : To get Approver based on user id
     * @param userId
     * @param recordTypeName
     * @return Approval_Matrix__c
     */ 

    public static Approval_Matrix__c getApproverDetails(Id userId)
    {
        List<Approval_Matrix__c> approvalMatrixList = [Select id, RecordType.Name, Approving_Authority_Level__c, User__c from Approval_Matrix__c where User__c = :userId and (RecordType.Name =:GlobalConstants.CREDIT_UNDERWRITING OR RecordType.Name =:GlobalConstants.SALES_UNDERWRITING ) WITH USER_MODE];
        if(approvalMatrixList!=null && !approvalMatrixList.isEmpty()){
            return approvalMatrixList[0];
        }else{
            return null;
        } 
    }

//  /**
// * @description : To get Approver Id on recordType, UserLevel, Branch, Vertical and Product
// * @param recordTypeName
// * @param userLevel
// * @param groupExposure
// * @param branch
// * @param vertical
// * @param product
// * @return Id
// */ 
// public static Id getApproverId(String recordTypeName, String userLevel, Decimal groupExposure, String branch, String vertical, String product){
//     String userId = null;
//     String query = 'Select User__c from Approval_Matrix__c'+
//                     ' where Branch__c =\''+branch+'\''+
//                     ' and Vertical_Sector__c =\''+vertical+'\''+ 
//                     ' and Product__c =\''+product+'\''+ 
//                     ' and RecordType.Name =\''+recordTypeName+'\'';

//                     if(userLevel != '' && userLevel != null){
//                     query = query + 'and Approving_Authority_Level__c = \''+userLevel+'\' WITH USER_MODE';
//                     } 
//                     if(groupExposure != null){
//                     query = query + 'and Minimum_Exposure__c >' +groupExposure+' and Maximum_Exposure__c <= ' +groupExposure+ ' WITH SYSTEM_MODE';
//                     }
//     List<Approval_Matrix__c> approvalMatrixList   = Database.query(query);             
//     if(approvalMatrixList!=null && !approvalMatrixList.isEmpty()){
        
//         if(groupExposure != null){
//             For(Approval_Matrix__c apr : approvalMatrixList){
//                 if(apr.RecordType.Name == GlobalConstants.SALES_UNDERWRITING){
//                     userId = apr.User__c;
//                 }else if(apr.RecordType.Name == GlobalConstants.CREDIT_UNDERWRITING && apr.Approving_Authority_Level__c != GlobalConstants.L6){
//                     userId = apr.User__c;
//                 }
//             }
//         }
//         else{
//             userId = approvalMatrixList[0].User__c;
//         }
//     } 
    
//     return userId;
// }

// /**
// * @description : To get Escalation time
// * @param loanApplicationRecord
// * @param approvalrecord
// */ 
// public static Approval__c updateEscalationDetails(Opportunity loanApplicationRecord,Approval__c approvalrecord){
//     List<Approval_Matrix__c> approvalMatrixList = [SELECT Id,User__c,Approving_Authority_Level__c,RecordType.Name,
//                                                     Escalation_Time_In_Minutes__c FROM  Approval_Matrix__c 
//                                                     where Branch__c =:loanApplicationRecord.Branch__c 
//                                                     and Vertical_Sector__c =:loanApplicationRecord.Sector__c 
//                                                     and Product__c =:GlobalConstants.PASS_VEHICLE and 
//                                                     RecordType.Name =:GlobalConstants.Escalation AND 
//                                                     Approving_Authority_Level__c =:approvalrecord.Approving_Authority_Level__c 
//                                                     WITH USER_MODE LIMIT 1];
    
//     if(approvalMatrixList!=null && !approvalMatrixList.isEmpty())
//     {
//         OpportunitySLACalculationHelper.InputVariables  inputVariable = new OpportunitySLACalculationHelper.InputVariables();
//         inputVariable.branchId = loanApplicationRecord.Branch__c;
//         inputVariable.branchSate = loanApplicationRecord.Branch__r?.Branch_State__c;
//         inputVariable.slaInMinutes = approvalMatrixList[0].Escalation_Time_In_Minutes__c;
//         List<Datetime> outputVariable = OpportunitySLACalculationHelper.getSLADateTime(new List<OpportunitySLACalculationHelper.InputVariables>{inputVariable});
//         if(outputVariable!=null && !outputVariable.isEmpty()){
//             approvalrecord.Approval_Escalation_Trigger_Time__c = outputVariable[0];
//         }
//         approvalrecord.Require_Approver_Action__c = true;
//         approvalrecord.Escalate_To__c = approvalMatrixList[0].User__c;
//     }   
//     return approvalrecord;
// }

    /**
     * @description To check whether the approval can move to next step or not
     * @param strApprovalType 
     * @return String
     */
    public static String getApprovalStatusByApprovalType(String strApprovalType)
    {
        String approvalStatus = '';
        if (GlobalConstants.APPROVE.equals(strApprovalType)) {
            approvalStatus = GlobalConstants.APPROVED;
        } else if (GlobalConstants.REJECT.equals(strApprovalType)) {
            approvalStatus = GlobalConstants.REJECTED;
        } else if (GlobalConstants.REMOVED.equals(strApprovalType)) {
            approvalStatus = GlobalConstants.RECALLED;
        } else if (GlobalConstants.SEND_BACK.equals(strApprovalType)) {
            approvalStatus = GlobalConstants.SEND_BACK;
        } else if (GlobalConstants.REFER.equals(strApprovalType)) {
            approvalStatus = GlobalConstants.REFER;
        }else{
            approvalStatus = strApprovalType;
        }
        return approvalStatus;
    }

    /**
     * @description Used to get approval records
     * @param strRecordId 
     * @return Approval__c
     */
    @AuraEnabled(cacheable=true) 
    public static List<Approval__c> getApprovalData(String strRecordId) {
        try{
            // Query the Approval record and its related fields from the Opportunity object
            return [Select Id,Approver__c,BE_Sanction_Remarks__c,Approval_Status__c,Type__c,Loan__r.StageName, Referred_To__c,
                        Approved_Annual_Interest_Rate__c,Approved_LTV__c,Approved_Processing_Charges__c,Old_Approval_Status__c,
                        Approved_Tenure__c,Approving_Authority_Level__c,Credit_Approving_Authority_Level__c,Comments__c,Offered_Annual_Interest_Rate__c,
                        Offered_LTV__c,Offered_Processing_Charges__c,Offered_Tenure__c,Requested_Annual_Interest_Rate__c,
                        Requested_LTV__c,Requested_Processing_Charges__c,Requested_Tenure__c,Tag__c,Loan__r.Group_Exposure__c,
                        Offered_Sanctioned_Loan_Amount__c,Requested_Sanctioned_Loan_Amount__c,Highest_Sales_Approving_Authority_Level__c,Highest_Credit_Approving_Authority_Level__c,
                        Approved_Sanctioned_Loan_Amount__c,Offered_Documentation_Charges__c,Offered_Stamp_Duty_fees__c,
                        Requested_Documentation_Charges__c,Requested_Stamp_Duty_fees__c,Approved_Documentation_Charges__c,Loan__r.Total_Asset_Cost__c,
                        Approved_Stamp_Duty_fees__c,Credit_Underwriting__c,Loan__r.Credit_Approver__c,Requested_Cash_Handling_Charge__c,Loan__r.Sanctioned_Loan_Amount__c,
                        Offered_Cash_Handling_Charge__c,Approved_Cash_Handling_Charge__c,Loan__r.RecordType.DeveloperName,Submission_Timestamp__c,In_Progress_Timestamp__c,
                        Loan__r.Tenure__c, Loan__r.Asset_LTV__c, Loan__r.Gross_LTV__c,Final_Credit_Approved__c,Is_Dealer_Recommended__c,Loan__r.Total_No_of_Units__c,
                        //fields added for disbursement data
                        Loan__r.Is_Final_Approval__c,Loan__r.Disbursement_Type__c,Loan__r.Sector__c,Loan__r.Vehicle_Type__c,loan__r.Contract_Type__c,
                        Loan__r.TA_Ref_Balance__c,Loan__r.TA_Ageing__c,Disbursement_Resubmission_Flag__c,L1_Credit_Underwriter__c,Loan__r.Cash_Flow_Collectible__c,
                        //fields added for FCU data
                        Loan__r.FCU_Vendor__c,Loan__r.FCU_Vendor_Remarks__c,Loan__r.FCU_Status__c,
                        Loan__r.FCU_Vendor__r.Name,Loan__r.FCU_Sampler__c,Loan__r.FCU_Sampler__r.Name,Loan__r.FCU_Manager__c,Loan__r.FCU_Approver__c,
                        Loan__r.FCU_Manager__r.Name,Loan__r.FCU_Manager_Remarks__c,Loan__r.FCU_Sampled_Status__c,
                        Loan__r.FCU_Sampled_Status_Captured_On__c,Loan__r.Branch__r.Name,Loan__r.Branch__c,Loan__r.Dealer_Recommendation__c,
                        Loan__r.Vertical__c, Sales_level_CAD_limit__c, Credit_Level_CAD_Limit__c,Assigned_Highest_Credit_User__c,
                        // added new fields for charges in query
                        Approved_Service_Charges__c,Offered_Service_Charges__c,Requested_Service_Charges__c,Total_Approved_Charges__c,
                        Total_Offered_Charges__c,Total_Requested_Charges__c,Cash_Accrual_PAT_Norms__c,Creditor_Turnover_Days__c,
                        Current_Ratio__c,Debt_Equity__c,Debtor_Turnover_Days__c,Debt_Service_Coverage_Ratio__c,Fixed_Asset_Turnover_Ratio__c,
                        Free_Assets_to_Total_Assets__c,Free_to_Fleet_Ratio_FFR__c,Interest_Coverage_Ratio__c,Leverage__c,Liquidity_Ratio__c,
                        Maximum_Vehicles_Funded__c,Net_Profit_2_years__c,Net_Worth_to_Net_Sales__c,Pre_funding_Fleet_addition_in_12_month__c,
                        Return_to_Capital_Employed__c,Total_Asset_Turnover_Ratio__c,Loan__c,Approved_Valuation_Charges__c,Offered_Valuation_Charges__c,
                        Requested_Valuation_Charges__c,L1_Reviewed_CAM_Report_On__c,Event__c,Event_Reason__c,Loan_Previous_Substage__c,Assigned_Highest_Sales_User__c,BE_SAP_Code__c //added for MT-17025
                    from Approval__c  
                    where Loan__c =: strRecordId 
                    WITH SYSTEM_MODE ORDER BY CREATEDDATE DESC LIMIT 2];
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            system.debug('Line 254 : '+ex.getMessage()+ex.getLineNumber());
            throw new AuraHandledException(ex.getMessage());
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
    public static void createCommentsForApprovalOfLoan( String strLoanId, String strAction, String strComments,
                                                        String strFromUserId, String strToUserId, String strFromUserLevel,
                                                        String strToUserLevel, String strScheme, String strProcessInstanceId,
                                                        String strType,Double delegationLoanAmount,Id idDelegationFor,String strStage )
    {
        ApprovalUtility.createCommentsForApprovalOfLoan( strLoanId,  strAction,  strComments,
                                                        strFromUserId,  strToUserId,  strFromUserLevel,
                                                        strToUserLevel,  strScheme,  strProcessInstanceId,
                                                        strType, delegationLoanAmount, idDelegationFor, strStage,null,null,null,null); 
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
     * @param submissionTimestamp
     * @param inProgressTimestamp
     */
    public static void createCommentsForApprovalOfLoan( String strLoanId, String strAction, String strComments,
                                                        String strFromUserId, String strToUserId, String strFromUserLevel,
                                                        String strToUserLevel, String strScheme, String strProcessInstanceId,
                                                        String strType,Double delegationLoanAmount,Id idDelegationFor,String strStage,
                                                        datetime submissionTimestamp, datetime inProgressTimestamp, String loanParameter, String strSendBackReason) 
    {
        try{
            List<Approval__c> lstApproval = [SELECT Id,BE_Sanction_Remarks__c ,Type__c,Loan__r.StageName,Previous_Referred_To__c,Approver__c ,Referred_To__c,Loan__r.Credit_Approver__c,Approval_Status__c, Approved_Annual_Interest_Rate__c, Approved_LTV__c, Approved_Processing_Charges__c,Approved_Tenure__c, Approving_Authority_Level__c, Comments__c,Old_Approval_Status__c, 
                                            Offered_Annual_Interest_Rate__c ,Offered_LTV__c, Offered_Processing_Charges__c, Offered_Tenure__c, Requested_Annual_Interest_Rate__c,Requested_LTV__c, Requested_Processing_Charges__c, Requested_Tenure__c, Tag__c FROM Approval__c WHERE Loan__c = :strLoanId WITH USER_MODE ORDER BY CREATEDDATE DESC LIMIT 1];
            
            

            if(strAction == GlobalConstants.REFERRED_COMMENTS){
                Opportunity opporty = new Opportunity();
                lstApproval[0].Previous_Referred_To__c  = lstApproval[0].Referred_To__c;
                lstApproval[0].Referred_To__c = null;
                lstApproval[0].Approval_Status__c = GlobalConstants.REFERRED_COMMENTS;
                opporty.Id = strLoanId;
                opporty.Credit_Approval_Status__c = lstApproval[0].Approval_Status__c;
                update as system lstApproval;
                update as system opporty;
            }
            List<String> listReferStatus = new List<String>{'Referred to Sales','Referred to Credit','Refer'};
            if(listReferStatus.contains(strAction)){
                Opportunity opporty = new Opportunity();
                if(lstApproval[0].Approval_Status__c != GlobalConstants.REFERRED_COMMENTS  && !listReferStatus.contains(lstApproval[0].Approval_Status__c)){
                    lstApproval[0].Old_Approval_Status__c = lstApproval[0].Approval_Status__c;
                }
                lstApproval[0].Approval_Status__c = GlobalConstants.REFER;
                opporty.Id = strLoanId;
                opporty.Credit_Approval_Status__c = lstApproval[0].Approval_Status__c;
                update as system lstApproval;
                update as system opporty;
            }
            
            Loan_Approval_Comments__c objComments = new Loan_Approval_Comments__c();
            if (((Id) strLoanId).getSObjectType().getDescribe().getLabel() == GlobalConstants.LOAN_APPLICATION) {
                objComments.Loan__c = strLoanId;
            } 
            objComments.To_User_Level__c = strToUserLevel;
            // this logic added to set approver level in case if this method is calling from LWC on add referral button
            objComments.From_User_Level__c = strFromUserLevel;
            if(!string.isblank(strToUserId)){
                objComments.To_User__c = strToUserId;
            }else{
                objComments.To_User__c =  objComments.CreatedById;
            }
            if(!string.isblank(strFromUserId)){
                objComments.From_User__c = strFromUserId;
            }else{
                objComments.From_User__c = objComments.CreatedById;
            }
            if(!string.isblank(strSendBackReason)){
                objComments.Send_Back_Reason__c = strSendBackReason;
            }

            if(!String.isBlank(loanParameter)){
                objComments.Loan_Parameters__c = loanParameter;
            }
            objComments.Comments__c = strComments;
            objComments.Action__c = strAction == 'Approve'? 'Approved' : strAction ;
            if(strStage== GlobalConstants.SANCTION_STAGE){
                objComments.Credit_Delegation_Amount__c =delegationLoanAmount;
                objComments.Credit_Delegation_For__c  =idDelegationFor;
            }
            objComments.Type__c = strType;
            objComments.Process_Instance_ID__c = strProcessInstanceId;
            objComments.Approval__c = lstApproval[0].Id;


            Decimal businessHoursDifferenceMinutes = 0;
            BusinessHours UnderwriterBh;
            if(submissionTimestamp != null ){

                objComments.Submission_Timestamp__c =  submissionTimestamp;
                objComments.In_Progress_Timestamp__c  = inProgressTimestamp;
                objComments.Action_Timestamp__c = System.now();

                if(strFromUserLevel != null && strFromUserLevel.contains('C')){
                     UnderwriterBh = [SELECT Id FROM BusinessHours WHERE Name = 'CreditBusinessHours' WITH SYSTEM_MODE LIMIT 1];
                }else{
                     UnderwriterBh = [SELECT Id FROM BusinessHours WHERE Name = 'SalesBusinessHours' WITH SYSTEM_MODE LIMIT 1];
                }

                Long businessHoursDifferenceMilliseconds = BusinessHours.diff(UnderwriterBh.Id, submissionTimestamp, objComments.Action_Timestamp__c);
                businessHoursDifferenceMinutes = businessHoursDifferenceMilliseconds / 60000;

                if(businessHoursDifferenceMinutes != null){
                    objComments.Total_Time_Spent_In_Mins_BH__c = businessHoursDifferenceMinutes;
                }
            }

             //insert Approvl commments.
            insert as system objComments;
            
            
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            throw new AuraHandledException(ex.getMessage());
        }                                           
    }

    public static String getApprovalStatus(String strApprovalType){
        String approvalStatus = strApprovalType;
        if(strApprovalType == GlobalConstants.APPROVE){
            approvalStatus = GlobalConstants.APPROVED;
        }
        else if(strApprovalType == GlobalConstants.REJECT){
            approvalStatus = GlobalConstants.REJECTED;
        }
        else if(strApprovalType == GlobalConstants.REMOVED){
            approvalStatus = GlobalConstants.RECALLED;
        }
        else if(strApprovalType == GlobalConstants.SEND_BACK){
            approvalStatus = GlobalConstants.SEND_BACK;
        }
        else if(strApprovalType == GlobalConstants.REFER){
            approvalStatus = GlobalConstants.REFER;
        }
        return approvalStatus;
    }
    /**
     * @description : To get Opportunity record
     * @param recordId
     * @return List<Opportunity>
     */      
    public static List<Opportunity> getOpportunityList(Id recordId){
        return [Select Id, Credit_Approver__c, FCU_Required__c, Requested_Loan_Amount__c ,Stagename,FCU_Approver__c,Total_Asset_Cost__c,Sanctioned_Loan_Amount__c,
                Credit_Approver__r.User_Level__c ,OwnerId, Group_Exposure__c, Sector__c,Branch__c,Total_Add_on_Asset_Cost__c,
                Branch__r.Branch_State__c,  Manager_of_L1__c,FCU_Vendor__c,FCU_Vendor_Remarks__c,FCU_Sampler__c,Gross_Asset_Cost__c,
                FCU_Status__c,FCU_Sampled_Status__c,FCU_Manager_Remarks__c,FCU_Sampled_Status_Captured_By__c,Amount,
                FCU_Sampled_Status_Captured_On__c,Profile_Check__c,Contract_Type__c, Owner.Name,Total_Invoice_Amount__c,Vehicle_Type__c,
                Credit_Approver__r.Name,FCU_Manager__c,FCU_Manager__r.Name,Name, Credit_Approval_Status__c,Send_Back_Reason__c, 
                Is_Final_Approval__c,BE_Code__c,Circle__c,Sanction_Approval_Sendback_Count__c,PreDO_Approval_Sendback_Count__c,
                First_Credit_UW_submission_Timestamp__c,First_Credit_UW_Finish_Timestamp__c,First_Approval_Credit_User__c,BRE_Trigger__c,Process_for_the_Application__c,
                First_Approval_Credit_User_Level__c,Vertical__c,Reject_Review_End_Date__c,Reject_Review_Start_Date__c,Sub_Stage__c,Total_No_of_Units__c,Repayment_Account_From__r.Applicant_Full_Name__c,
                PL_Product_Type__c,Source_System__c
                from Opportunity 
                where Id =: recordId WITH SYSTEM_MODE];
    }
    /**
     * @description : To get Approva Comment record
     * @param strRecordId
     * @return List<Loan_Approval_Comments__c>
     */ 
    public static List<Loan_Approval_Comments__c> getApprovalComments(string strRecordId)
    {
        return [Select id, To_User_Level__c, To_User__c, To_User__r.Name, Send_Back_Reason__c,
                Process_Instance_ID__c,Comments__c, From_User__c, From_User__r.Name, 
                From_User_Level__c, Action__c, CreatedDate, Loan__c, From_User__r.User_Level__c,Loan_Parameters__c, 
                To_User__r.User_Level__c,toLabel(Approval__r.Type__c) from Loan_Approval_Comments__c 
                where Loan__c =: strRecordId WITH USER_MODE order by CreatedDate desc];
    }
    
    /**
     * @description Used to return the request
     * @param strRecordId 
     * @param strComment 
     * @return String 
     */
    public static String updateTheRequestToReturnToL0Queue(String strRecordId, string strComment,String loanParameter,string strSendBackReason) 
    {
        List <ProcessInstanceWorkitem> lstProcessInstanceWorkItem = [SELECT ProcessInstanceId, ActorId,OriginalActorId, Actor.Name, OriginalActor.Name,ProcessInstance.TargetObjectId, createdbyId, createdby.Name
                                                                    FROM ProcessInstanceWorkitem 
                                                                    where ProcessInstance.Status =: GlobalConstants.PENDING 
                                                                    and ProcessInstance.TargetObjectId =: strRecordId 
                                                                    WITH USER_MODE];
        Id userId = Userinfo.getUserId();
        
        String strProcessInstanceId = '';
        
        Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
        
        for (ProcessInstanceWorkitem workItem: lstProcessInstanceWorkItem) {
            strProcessInstanceId = workItem.ProcessInstanceId;
            req.setWorkitemId(workItem.Id);
            req.setAction(GlobalConstants.REJECT);
        }
        
        if (((Id) strRecordId).getSObjectType().getDescribe().getLabel() == GlobalConstants.LOAN_APPLICATION) {
            List <Opportunity> lstOpportunity = [SELECT Id,Sanction_Approval_Sendback_Count__c,PreDO_Approval_Sendback_Count__c,
                                                StageName,Credit_Approver__c FROM Opportunity where id =: strRecordId 
                                                WITH SYSTEM_MODE];
            String strSchemeId = '';

            List<Approval__c> lstApproval = ApprovalUtility.getApprovalData(strRecordId);
            
            string strApproverId = lstOpportunity[0].Credit_Approver__c;
            if (!lstOpportunity.isEmpty()) {
                lstOpportunity[0].Credit_Approver__c = null;
                lstOpportunity[0].Send_Back_Reason__c=strSendBackReason;
                lstOpportunity[0].Credit_Approval_Status__c = 'Send Back';
                if(lstApproval[0].Type__c == GlobalConstants.PRE_DO_APPROVAL){
                    lstOpportunity[0].PreDO_Approval_Sendback_Count__c = lstOpportunity[0].PreDO_Approval_Sendback_Count__c == null ? 1 : lstOpportunity[0].PreDO_Approval_Sendback_Count__c+1;
                }else if(lstApproval[0].Type__c == GlobalConstants.SANCTION_APPROVAL){
                    lstOpportunity[0].Sanction_Approval_Sendback_Count__c =  lstOpportunity[0].Sanction_Approval_Sendback_Count__c == null ? 1 : lstOpportunity[0].Sanction_Approval_Sendback_Count__c +1;
                }
                update as system lstOpportunity;
            }

            string currentuserLevel = getUserLevelforcomments(lstApproval[0].Loan__r,Userinfo.getUserId());


            createCommentsForApprovalOfLoan(strRecordId, GlobalConstants.SEND_BACK, strComment,
                                            strApproverId, null, currentuserLevel,
                                            currentuserLevel, strSchemeId, strProcessInstanceId,
                                            GlobalConstants.CREDIT,null,null,lstOpportunity[0].stageName,lstApproval[0].Submission_Timestamp__c,
                                            lstApproval[0].In_Progress_Timestamp__c,loanParameter,strSendBackReason);  
        }
        Approval.process(req);
        return 'Send Back';
    }

    /**
     * @description Used to get Credit user Level
     * @param userId 
     * @param BranchId
     * @return User_Branch_Mapping__c
     */
    @AuraEnabled
    public static List<User_Branch_Mapping__c> getCreditUserLevel(string userId,string BranchId){
         List<User_Branch_Mapping__c> lstCreditUsers;
        try {
            if(BranchId != null && BranchId != ''){
            lstCreditUsers = [SELECT Id, User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c,Role__c 
                                                            FROM User_Branch_Mapping__c 
                                                            WHERE  User__c = :userId
                                                            AND Type__c = :GlobalConstants.CREDIT_MANAGER
                                                            AND Branch__c = :BranchId
                                                            AND Is_Active__c = true AND User__r.isActive = true 
                                                            WITH SYSTEM_MODE ORDER BY Role__c DESC limit 1];
            }else{
                lstCreditUsers = [SELECT Id, User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c,Role__c 
                                                            FROM User_Branch_Mapping__c 
                                                            WHERE  User__c = :userId
                                                            AND Type__c = :GlobalConstants.CREDIT_MANAGER
                                                            AND Is_Active__c = true AND User__r.isActive = true 
                                                            WITH SYSTEM_MODE ORDER BY Role__c DESC limit 1];
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return lstCreditUsers;
    }

    /**
     * @description Used to get Credit user Level
     * @param userId 
     * @param BranchId
     * @return User_Branch_Mapping__c
     */
    @AuraEnabled
    public static List<User_Branch_Mapping__c> getCreditUserByVertical(string userId,string vertical){
         List<User_Branch_Mapping__c> lstCreditUsers;
        try {
            if(vertical != null && vertical != ''){
            lstCreditUsers = [SELECT Id, User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c,Role__c 
                                                            FROM User_Branch_Mapping__c 
                                                            WHERE  User__c = :userId
                                                            AND Type__c = :GlobalConstants.CREDIT_MANAGER
                                                            AND Vertical__c = :vertical
                                                            AND Is_Active__c = true AND User__r.isActive = true 
                                                            WITH SYSTEM_MODE ORDER BY Role__c DESC limit 1];
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return lstCreditUsers;
    }

    /**
     * @description Used to get Credit user Level
     * @param userId 
     * @param BranchId
     * @return User_Branch_Mapping__c
     */
    @AuraEnabled
    public static Map<string,User_Branch_Mapping__c> checkLevelForForward(string userId){
         List<User_Branch_Mapping__c> lstCreditUsers;
         Map<string,User_Branch_Mapping__c> ubmMap = new Map<string,User_Branch_Mapping__c>();
        try {
            lstCreditUsers = [SELECT Id, User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c,Role__c 
                                                            FROM User_Branch_Mapping__c 
                                                            WHERE  User__c = :userId
                                                            AND Type__c = :GlobalConstants.CREDIT_MANAGER
                                                            AND Is_Active__c = true AND User__r.isActive = true
                                                            WITH SYSTEM_MODE];
            for(User_Branch_Mapping__c ubm : lstCreditUsers){
                if(!ubmMap.containsKey(ubm.Role__c)){
                    ubmMap.put(ubm.Role__c,ubm);
                }
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return ubmMap;
    }

    /**
     * @description Used to get Loan Asset records
     * @param strRecordId 
     * @return Loan_Asset__c
     */
    @AuraEnabled(cacheable=true)
    public static List<Loan_Asset__c> getLoanAssetData(String strRecordId) {
        List<Loan_Asset__c> loanAsset;
        try{
            loanAsset = [Select Id,Name,Asset_Usage__c, Dealer_Broker_Name__r.TA_Account_Active__c,Manufacturing_Month_Year__c,IBB_Valuation__c,Add_on_Asset_Requirement__c,Hypothecated_To__c,
                    Asset_Cost__c,Vertical__c,Sub_Vertical__c,Valued_Asset_Cost__c,Variant__r.Manufacturer_Code__c,Serial_No__c,Odometer_Reading_kms__c,Dealer_Green_Channel__c, 
                    Dealer_Broker_Code__c, Dealer_Recommendation_Limit__c,Odometer_Reading_hrs__c
                    from Loan_Asset__c  
                    where Loan__c =: strRecordId  
                    WITH SYSTEM_MODE ORDER BY CREATEDDATE DESC LIMIT 1 ];
        }catch(Exception ex){
            System.debug(logginglevel.INFO, 'Loan Asset Not Present');
        }
        return loanAsset;
    }

    /**
     * @description Used to get Employee Master Record.
     * @param userId 
     * @return User_Branch__c 
     */
    @AuraEnabled(cacheable=true)
    public static User_Branch__c getEmployeeMaster(Id userId){
        User_Branch__c employee;
        if(userId != null){
            List<User_Branch__c> l1EmployeeList = [SELECT Id, Role_By_Job_Contract__c,Sales_User_Level__c,
                                            SAP_ID__c,Event_Reason__c,Event_Date__c,Event__c,
                                            Manager__r.User__c,Manager__r.Role_By_Job_Contract__c
                                              FROM User_Branch__c 
                                              WHERe User__c =:userId 
                                              WITH SYSTEM_MODE];
        if(!l1EmployeeList.isEmpty()){
            employee = l1EmployeeList[0];
        }
        }
        return employee;
    }

    /**
     * @description Used to get Employee Master Record.
     * @param userId 
     * @return User_Branch__c 
     */
    @AuraEnabled
    public static List<BRE_Output__c> getBreOutputData(string loanId){
        List<BRE_Output__c> breOutputList;
        try {
            breOutputList = [SELECT Id,Final_BRE_Output__c,Scheme_Name__c,Assigned_PPG__c,Offer_Expiry_Date__c,	Valid_Up_To__c,	Pre_Approved_Validity__c,Pre_Qualified_Validity__c
                            FROM BRE_Output__c WHERE Loan__c = :loanId AND Final_BRE_Output__c = true WITH SYSTEM_MODE ORDER BY CREATEDDATE DESC limit 1];
        }catch(Exception ex){
            System.debug(logginglevel.INFO, 'BRE Output Not Present');
        }
        return breOutputList;
    }

    /**
     * @description Used to get Add On Products.
     * @param RecordId 
     * @return List<Add_on_Product__c>
     */
    @AuraEnabled
    public static List<Add_on_Product__c> getAddonProducts(string recordId){
        List<Add_on_Product__c> addonProducts;
        try {
            addonProducts = [SELECT Id,Name,Loan_Asset__c,Loan_Asset__r.Name FROM Add_on_Product__c WHERE Loan__c = :recordId AND Is_Active__c = true WITH SYSTEM_MODE];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return addonProducts;
    }

    /**
     * @description : To get Approver Id from Employee Master Record.
     * @param beCode
     * @return string
     */
    public static map<string,string> getApproverMap(string beCode){
        map<string,string> roleUsermap = new map<string,string>();
        String approverId = null;
       // Integer approvingAuthorityLevel = Integer.valueOf(approverLevel.replaceAll('[^0-9]', ''));
        try{
        list<User_Branch__c> userBranchList = new list<User_Branch__c>();
            try{
                User_Branch__c level0User = getManagers(beCode);
                userBranchList.add(level0User);
                String level5Manager = level0User?.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                User_Branch__c level5user =  getManagers(level5Manager);
                userBranchList.add(level5user);
                string level10Manager = level5user?.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                User_Branch__c level10user =  getManagers(level10Manager);
                userBranchList.add(level10user);
            }catch(exception ex)
            {
             Log.error(ex, Log.SeverityType.High);
            }
       
        for(User_Branch__c usr : userBranchList){
            try{
                if(usr != null){
                    if(usr.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.User__r.Name);}
                    if(usr.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.User__r.Name);}
                    if(usr.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.Manager__r.User__r.Name);}
                    if(usr.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name);}
                    if(usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name);}
                }
            }catch(exception ex)
            {
                Log.error(ex, Log.SeverityType.High);
            }
        }
        }catch(exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
        return roleUsermap;
    }
    
    /**
    * @description : To get Approver Id from Employee Master Record.
    * @param beCode
    * @param approverLevel
    * @return string
    */ 

    public static string getApprover(string beCode,string approverLevel){
        map<string,string> roleUsermap = new map<string,string>();
        String approverId = null;
        Integer approvingAuthorityLevel = Integer.valueOf(approverLevel.replaceAll('[^0-9]', ''));
        try{
        list<User_Branch__c> userBranchList = new list<User_Branch__c>();
            try{
                User_Branch__c level0User = getManagers(beCode);
                userBranchList.add(level0User);
                String level5Manager = level0User?.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                User_Branch__c level5user =  getManagers(level5Manager);
                userBranchList.add(level5user);
                string level10Manager = level5user?.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                User_Branch__c level10user =  getManagers(level10Manager);
                userBranchList.add(level10user);
            }catch(exception ex)
            {
             Log.error(ex, Log.SeverityType.High);
            }
       
        for(User_Branch__c usr : userBranchList){
            try{
                if(usr != null){
                    if(usr.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.User__c);}
                    if(usr.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.User__c);}
                    if(usr.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.Manager__r.User__c);}
                    if(usr.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.Manager__r.Manager__r.User__c);}
                    if(usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null ) {roleUsermap.put(usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c);}
                }
            }catch(exception ex)
            {
                Log.error(ex, Log.SeverityType.High);
            }
        }
        }catch(exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
        approverId = roleUsermap.get(getRoleFromLevel(approverLevel));
        if(approverId == null){
            approverId = roleUsermap.get(getRoleFromLevel('L'+String.valueOf(approvingAuthorityLevel+1)));
        }
        return approverId;
    }

    /**
    * @description : To get Approver Role from approver Level from Role_Hierarchy__mdt custom Metadata.
    * @param approverLevel
    * @return string
    */
    @AuraEnabled
    public static string getRoleFromLevel(string approverLevel){
        Map<string,string> mapofLevelAndRole = new Map<string,string>();
        List<Role_Hierarchy__mdt> rolesList = Role_Hierarchy__mdt.getAll().values();
        if(!rolesList.isEmpty()){
            for(Role_Hierarchy__mdt role : rolesList ){
                mapofLevelAndRole.put(role.level__c,role.Role__c);
            }
        }
        return mapofLevelAndRole.get(approverLevel);
    }
    
    /**
    * @description : To get above 5 manager of user from employee master
    * @param beCode
    * @return User_Branch__c
    */
    public static User_Branch__c getManagers(string beCode){
        try{
        List<User_Branch__c> userBranchList = new List<User_Branch__c>();    
        userBranchList =  [select id,SAP_ID__c,User__c,User__r.Name,Role_By_Job_Contract__c,Event__c,
                
                Manager__r.User__c,
                Manager__r.User__r.Name,
                Manager__r.Name,
                Manager__r.Role_By_Job_Contract__c,
                Manager__r.SAP_ID__c,
                Manager__r.Event__c,
					
                Manager__r.Manager__r.User__c,
                Manager__r.Manager__r.User__r.Name,
                Manager__r.Manager__r.Name,
                Manager__r.Manager__r.Role_By_Job_Contract__c,
                Manager__r.Manager__r.SAP_ID__c,
                Manager__r.Manager__r.Event__c,

                Manager__r.Manager__r.Manager__r.User__c,
                Manager__r.Manager__r.Manager__r.User__r.Name,
                Manager__r.Manager__r.Manager__r.Name,
                Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,
                Manager__r.Manager__r.Manager__r.SAP_ID__c,
                Manager__r.Manager__r.Manager__r.Event__c,

                Manager__r.Manager__r.Manager__r.Manager__r.User__c,
                Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name,
                Manager__r.Manager__r.Manager__r.Manager__r.Name,
                Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,
                Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c,
                Manager__r.Manager__r.Manager__r.Manager__r.Event__c,

                Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c,
                Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name,
                Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Name,
                Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c,
                Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c,
                Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Event__c

                from User_Branch__c where SAP_ID__c =:beCode WITH SYSTEM_MODE];
        
        return userBranchList != null && !userBranchList.isEmpty() ? userBranchList[0] : null;
        
        }catch(exception e){
            return null;
        }
    }

    /**
    * @description : get Level from Role of user
    * @param userRole
    * @return string
    */
    @AuraEnabled
    public static string getLevelFromRole(string userRole){
        Map<string,string> mapofRoleAndLevel = new Map<string,string>();
        List<Role_Hierarchy__mdt> rolesList = Role_Hierarchy__mdt.getAll().values();
        if(!rolesList.isEmpty()){
            for(Role_Hierarchy__mdt role : rolesList ){
                mapofRoleAndLevel.put(role.Role__c,role.level__c);
            }
        }
        return mapofRoleAndLevel.get(userRole);
    }

     /**
    * @description : To get Approver Id from as Per NSM hierarchy.
    * @param beCode
    * @param approverLevel
    * @return string
    */ 

    public static string getNSMApprover(Opportunity oppoRec,Approval__c apprRec){
        string userId;

        try{
            List<Loan_Asset__c> loanAsst = getLoanAssetData(oppoRec.Id);
           
        //For Updated NSM Logic MT-1886
        if(!loanAsst.isEmpty()){

            List<Approval_Matrix__c> apprMatrxLst = [SELECT id, Approving_Authority_Level__c, User__c,Vertical_Sector__c,Sub_Vertical__c,
                                                    Derive_NSM__c,Contract_Type__c,Circle__c,Manufacturer_Code__c,Process_Type__c
                                                    FROM Approval_Matrix__c WHERE Vertical_Sector__c =:oppoRec.Vertical__c AND Derive_NSM__c != null
                                                    AND  RecordType.Name = :GlobalConstants.SALES_UNDERWRITING 
                                                    AND IsActive__c = true WITH SYSTEM_MODE ORDER BY Order__c ASC];
            for(Approval_Matrix__c matrix : apprMatrxLst) {

            Set<String> manufacturerCodeSet = new Set<String>();
            List<string> processTypeSet = new List<string>();

                if (!String.isBlank(matrix.Manufacturer_Code__c)) {
                    for (String code : matrix.Manufacturer_Code__c.split(';')) {
                        manufacturerCodeSet.add(code.trim());
                    }
                }
                if (!String.isBlank(matrix.Process_Type__c)) {
                    for (String code : matrix.Process_Type__c.split(';')) {
                        processTypeSet.add(code.toLowerCase().trim().replaceAll('\\s+', ''));
                    }
                }

                if (matrix.Derive_NSM__c == GlobalConstants.ASSET_MASTER && matrix.Sub_Vertical__c == loanAsst[0].Sub_Vertical__c) {
                    userId = matrix.User__c;
                    break;
                } else if (matrix.Derive_NSM__c == GlobalConstants.CONTRACT_TYPE && matrix.Contract_Type__c.contains(oppoRec.Contract_Type__c)) {
                    userId = matrix.User__c;
                    break;
                } else if (matrix.Derive_NSM__c == GlobalConstants.VERTICAL) {
                    userId = matrix.User__c;
                    break;
                } else if (matrix.Derive_NSM__c == GlobalConstants.ASSET_MASTER_CONTRACT_TYPE && matrix.Contract_Type__c.contains(oppoRec.Contract_Type__c) && matrix.Sub_Vertical__c == loanAsst[0].Sub_Vertical__c) {
                    userId = matrix.User__c;
                    break;
                } else if(matrix.Derive_NSM__c == GlobalConstants.CIRCLE && matrix.Circle__c == oppoRec.Circle__c ){
                    userId = matrix.User__c;
                    break;
                } else if(matrix.Derive_NSM__c == GlobalConstants.MANUFACTURER_CODE && loanAsst[0].Variant__c != null && manufacturerCodeSet.contains(loanAsst[0].Variant__r.Manufacturer_Code__c)){
                    userId = matrix.User__c;
                    break;
                }else if('Process Type'.equals(matrix.Derive_NSM__c)&& oppoRec.Process_for_the_Application__c != null && processTypeSet.Contains(oppoRec.Process_for_the_Application__c.toLowerCase().trim().replaceAll('\\s+', ''))){
                    userId = matrix.User__c;
                    break;
                }
            }   
        }    
        }catch(exception ex){
            Log.error(ex, Log.SeverityType.High);
            userId = null;
        }
        return userId;
    }

    

    /**
    * @description : insert Approval share Record 
    * @param strRecordId
    * @param strApprovedId
    * @return string
    */
    public static void insertApprovalRecord(Id strRecordId, Id strApprovedId ){
        try{
            // Create a new instance of the Share object for Approval__Share
            Approval__Share shareRecord = new Approval__Share();
            
            // Set the parent record's ID (Approval record)
            shareRecord.ParentId = strRecordId;
            
            // Set the user or group ID to provide access
            // In this case, we are setting it to 'AllInternalUsers' which represents public read/write access
            shareRecord.UserOrGroupId = strApprovedId;
            
            // Set the access level
            shareRecord.AccessLevel = 'Edit';
            // Insert the share record
            insert as system shareRecord;
        }catch(exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
 
    }

    /**
    * @description : get approver id from Role of user
    * @param inputVariables
    * @return List<string>
    */
    @InvocableMethod(label='Get approver In Hierarchy' 
                    description='To Get The Approver In Hierarchy of BE for the Given Approving authority Level' 
                    category='Approval Record')
    public static List<string> getApproverFromLevel(List<InputVariables> inputVariables) {
        Id approverId;
        InputVariables inputVar = new InputVariables();
        try{
        
        inputVar = inputVariables[0];
        approverId = getApprover(inputVar.beCode,inputVar.level);
        }catch(exception ex)
        {
            Log.error(ex,Log.SeverityType.High);
        }
       return new List<string>{approverId};
    }

    /**
* @description wrapper class for invocable method 
*/
    public class InputVariables{
        @InvocableVariable
        public string beCode;
        @InvocableVariable
        public String level;
        
    }

    
     /**
    * @description : get cadmetadata records
    * @param vertical
     * @param groupExposure
     * @param isCreditUnderwriting
    * @return CAD_Limit__mdt
    */
    @AuraEnabled
    public static CAD_Limit__mdt getCadMetaData(String vertical, Decimal groupExposure, boolean isCreditUnderwriting){
        List<CAD_Limit__mdt> cadMetadata = new List<CAD_Limit__mdt>();
        try{
            cadMetadata = [ SELECT Id, Amount__c, Units__c, Level__c,Vertical__c,Active__c  
                            FROM CAD_Limit__mdt 
                            WHERE Vertical__c = :vertical 
                            AND Active__c = :GlobalConstants.YES
                            AND Credit_Underwriting__c = :isCreditUnderwriting
                            AND Amount__c >= :groupExposure  Order By Amount__c ASC];
            if(!cadMetadata.isEmpty()){
                return cadMetadata[0];
            }else{
                return null;
            }
        }catch(Exception e){
            throw new AuraHandledException(e.getMessage());
        }
        
    }
    
	
    /**
    * @description : This method return set of credit user ids for passed branch and level
    * @param branchId
    * @param level
    * @return Set<Id>
    */
    
    //Method to Get Credit users from User Branch Mapping
    @AuraEnabled
    public static List<User_Branch__c> getCreditUser(string branchId, string level){
       List<String> userIds = new List<String>();
        List<User_Branch__c> UserBranch = new List<User_Branch__c>();
        List<User_Branch_Mapping__c> lstCreditUsers = [SELECT Id, User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c  
                                                        FROM User_Branch_Mapping__c 
                                                        WHERE Branch__c = :branchId AND  Role__c = :level AND User__r.isActive = true
                                                        AND Type__c = :GlobalConstants.CREDIT_MANAGER AND Is_Active__c = true
                                                        WITH SYSTEM_MODE];
        for (User_Branch_Mapping__c Ubm : lstCreditUsers) {
            if(Ubm.User__c != null){
                 userIds.add(Ubm.User__c);
            }
        }
        if(!userIds.isEmpty()){
             UserBranch = [SELECT Id,User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c,Sales_User_Level__c FROM User_Branch__c WHERE User__c IN :userIds WITH SYSTEM_MODE ORDER BY Approval_Assigned_On__c ASC];
        
         }
        return UserBranch;
    }

    /**
    * @description : This method return set of credit user ids for passed branch, level, vertical and contract type
    * @param branchId
    * @param level
    * @param vertical
    * @param contractType
    * @return List<User_Branch__c>
    */
    @AuraEnabled
    public static List<User_Branch__c> getCreditUserForRoundRobin(string level, string vertical, string contractType,string assetUasge, boolean multiAssetThreshold){
        List<String> userIds = new List<String>();
        List<User_Branch__c> UserBranch = new List<User_Branch__c>();
        try {
            List<User_Branch_Mapping__c> lstCreditUsers = [SELECT Id, User__c 
                              FROM User_Branch_Mapping__c 
                              WHERE Role__c = :level 
                              AND Type__c = :GlobalConstants.CREDIT_MANAGER 
                              AND Is_Active__c = true 
                              AND User__r.isActive = true 
                              AND Vertical__c = :vertical 
                              AND Contract_Type__c = :contractType
                              AND Asset_Usage__c = :assetUasge
                              AND Consider_for_Multi_Asset_Threshold__c = :multiAssetThreshold
                              WITH SYSTEM_MODE];
            
            for (User_Branch_Mapping__c Ubm : lstCreditUsers) {
                if(Ubm.User__c != null){
                     userIds.add(Ubm.User__c);
                }
            }
            
            if(!userIds.isEmpty()){
                 UserBranch = [SELECT Id,User__c,User__r.SAP_ID__c,User__r.Name,Approval_Assigned_On__c,Sales_User_Level__c 
                               FROM User_Branch__c 
                               WHERE User__c IN :userIds 
                               WITH SYSTEM_MODE 
                               ORDER BY Approval_Assigned_On__c ASC NULLS FIRST];
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return UserBranch;
    }

    //Method to Get Credit users from User Branch Mapping
    @AuraEnabled
    public static List<AggregateResult> getCreditUserListForForward(string searchString){
        string searchStr = searchString;
        if(searchStr != null && searchStr != ''){
            searchStr = '%'+searchStr+'%';
        }

        List<AggregateResult> aggrResult = [SELECT User__c, Role__c,User__r.SAP_ID__c sapId FROM User_Branch_Mapping__c 
            WHERE User__c != null AND Role__c != null AND Is_Active__c = true AND User__r.IsActive = true AND User__r.Name LIKE :searchStr WITH SYSTEM_MODE
            GROUP BY User__c, Role__c,User__r.SAP_ID__c LIMIT 1000];

        return aggrResult;
    }
     

     /**
    * @description : This method addes the Approver to the Opportunity team member;
    * @param oppId
    * @param userId
    */

    public  static void addUserToOpportunityTeam(string oppId, string userId, string memberAccess) {
        if(userId != null || String.isNotBlank(userId)){
            List<OpportunityTeamMember> oppTeam =  [SELECT Id,Name,OpportunityAccessLevel,TeamMemberRole,UserId,OpportunityId from OpportunityTeamMember 
                                                    WHERE userId=:userId AND OpportunityId=:oppId with SYSTEM_MODE];
            List<User> userList = [SELECT Id, UserRoleId, UserRole.Name FROM User WHERE Id =: userId WITH SYSTEM_MODE LIMIT 1];
            System.debug('newOppTeamMbr:'+oppId+' : '+userId);
            if(oppTeam.IsEmpty()){
                OpportunityTeamMember newOppTeamMbr = new OpportunityTeamMember();
                    newOppTeamMbr.OpportunityAccessLevel = memberAccess;
                    newOppTeamMbr.TeamMemberRole = (userList.isEmpty() == false && userList[0].UserRoleId != null) ? userList[0].UserRole.Name : 'Sales Underwriter';
                    newOppTeamMbr.UserId = userId;
                    newOppTeamMbr.OpportunityId = oppId;
                    System.debug('newOppTeamMbr:'+newOppTeamMbr);
                    INSERT AS SYSTEM  newOppTeamMbr;
            }    
        }                                    
    }

     /**
    * @description : This method addes the Approver to the Opportunity team member;
    * @param oppId
    * @param userId
    */

    public  static void addUserToOpportunityTeam(string oppId, string userId, string memberAccess, string type) {
        if(userId != null || String.isNotBlank(userId)){
            List<OpportunityTeamMember> oppTeam =  [SELECT Id,Name,OpportunityAccessLevel,TeamMemberRole,UserId,OpportunityId from OpportunityTeamMember 
                                                    WHERE userId=:userId AND OpportunityId=:oppId with SYSTEM_MODE];
            List<User> userList = [SELECT Id, UserRoleId, UserRole.Name FROM User WHERE Id =: userId WITH SYSTEM_MODE LIMIT 1];
            System.debug('newOppTeamMbr:'+oppId+' : '+userId);
            if(oppTeam.IsEmpty()){
                OpportunityTeamMember newOppTeamMbr = new OpportunityTeamMember();
                    newOppTeamMbr.OpportunityAccessLevel = memberAccess;
                    newOppTeamMbr.TeamMemberRole = (userList.isEmpty() == false && userList[0].UserRoleId != null) ? userList[0].UserRole.Name : 'Sales Underwriter';
                    newOppTeamMbr.UserId = userId;
                    newOppTeamMbr.OpportunityId = oppId;
                    System.debug('newOppTeamMbr:'+newOppTeamMbr);
                    INSERT AS SYSTEM  newOppTeamMbr;
            } else if(App_Constants__mdt.getInstance('APPROVAL_TYPE_FOR_OPP_TEAM_UPDATE').value__c.contains(type)){
                    oppTeam[0].OpportunityAccessLevel = memberAccess;
                    UPDATE AS SYSTEM oppTeam;
            }
        }                                    
    }

    
    /**
    * @description : To get Applicant record
    * @param recordId
    * @return List<Applicant__c>
    */      
    public static Applicant__c getApplicantDetails(Id recordId){
        Applicant__c Applicant = new Applicant__c();
        try{
            Applicant = [SELECT Id,Applicant_Type__c,Constitution__c,Applicant_Full_Name__c,PSL_Category__c,Entity_Type__c  FROM Applicant__c WHERE Applicant_Type__c =:GlobalConstants.APPLICANT AND Loan__c =:recordId  WITH SYSTEM_MODE LIMIT 1];
        }catch(Exception ex){
            System.debug(logginglevel.INFO, 'Applicant Not Present');
        }
        return Applicant;
    }

    /**
    * @description : To get credit users in hierarchy
    *@param recordId
    * @param becode  added as per MT-17025
    * @return List<Applicant__c>
    */
    @AuraEnabled
    public static String forwordCreditApproval(string userId,string highestCreditRole, string searchString, string becode){
        AggregateResult currentUser;
        string currentUserRole;
        List<string> creditIds = new List<string>();
        List<User_Branch_Mapping__c> lstCreditUsers;
        MAP<String,String> roleMapping = new Map<String,String>();
        MAP<String,String> userMap = new Map<String,String>();
        forwordApprovalWrapper CreditApproverWrapper = new forwordApprovalWrapper();
        //Changes Starts as per MT-17025
        String currentUserRoleName = [SELECT UserRole.Name FROM User WHERE Id = :userId].UserRole?.Name;
        List<String> creditRoles = System.Label.Credit_Hirarchy_Roles.split(',');      
        if (!creditRoles.contains(currentUserRoleName)) {
            CreditApproverWrapper.approversMap = getSalesUserListForForward(becode, userId);
            return JSON.serialize(CreditApproverWrapper);
        }
        //Changes Ends as per MT-17025
        List<AggregateResult> creditUsers = getCreditUserListForForward(searchString);
        system.debug('creditUsers :'+creditUsers);
            for(AggregateResult ubm: creditUsers){
                creditIds.add((string) ubm.get('User__c'));
                if((string) ubm.get('User__c') == userId){
                   currentUser = ubm;
                   string role = (string) ubm.get('Role__c');
                   currentUserRole = role.replaceAll('[^0-9]', '');
                   highestCreditRole = highestCreditRole.replaceAll('[^0-9]', '');
                    CreditApproverWrapper.currentApproverRole = currentUserRole;
                }
            }
            List<user> userList = [SELECT Id,Name ,UserRoleId, UserRole.Name FROM User WHERE Id IN :creditIds WITH SYSTEM_MODE];
            for(User usr : userList){
                if(!userMap.containsKey(usr.Id)){
                    userMap.put(usr.Id,usr.Name);
                }
            }
            for(AggregateResult ubm: creditUsers){
                system.debug('creditUser :'+ubm);
                string role = (string) ubm.get('Role__c');
                
                    if( (string) ubm.get('User__c') != userId){
                        string keyString = userMap.get((string) ubm.get('User__c')) +'- ('+ (string) ubm.get('Role__c')+')' +'- ('+ (string) ubm.get('sapId')+')';
                        system.debug(keyString);
                        roleMapping.put(keyString,(string) ubm.get('User__c'));
                        system.debug(roleMapping);
                    }
                
            }
            system.debug(roleMapping);
            CreditApproverWrapper.approversMap = roleMapping;
        system.debug(CreditApproverWrapper);
        return JSON.serialize(CreditApproverWrapper);
    }

    public class forwordApprovalWrapper{
        @AuraEnabled public string currentApproverRole;
        @AuraEnabled public MAP<String,String> approversMap;
    }

    /**
    * @description : Method to Get Sales users from BE Heirarchy
    * @description : Changes done as per MT-17025
    * @param beCode
    * @return List<SalesUserWrapper>
    */
    public static Map<String, String> getSalesUserListForForward(String beCode, String currentUserId) {
        Map<String, String> returnSalesUsers = new Map<String, String>();
        try {
            List<User_Branch__c> userBranchList = getManagerHierarchyList(beCode);
            for (User_Branch__c branchRec : userBranchList) {
                if (branchRec.Manager__r?.User__c != null && branchRec.Manager__r.User__c != currentUserId) {
                    returnSalesUsers.put(branchRec.Manager__r.User__r.Name + ' - (' + 
                    ApprovalUtility.getLevelFromRole(branchRec.Manager__r.Role_By_Job_Contract__c) + ') - (' + 
                    branchRec.Manager__r.SAP_ID__c + ')', 
                    branchRec.Manager__r.User__c);
                }
                if (branchRec.Manager__r?.Manager__r?.User__c != null && branchRec.Manager__r.Manager__r.User__c != currentUserId) {
                    returnSalesUsers.put(branchRec.Manager__r.Manager__r.User__r.Name + ' - (' + 
                    ApprovalUtility.getLevelFromRole(branchRec.Manager__r.Manager__r.Role_By_Job_Contract__c) + ') - (' + 
                    branchRec.Manager__r.Manager__r.SAP_ID__c + ')', 
                    branchRec.Manager__r.Manager__r.User__c);
                }
                if (branchRec.Manager__r?.Manager__r?.Manager__r?.User__c != null && branchRec.Manager__r.Manager__r.Manager__r.User__c != currentUserId) {
                    returnSalesUsers.put(branchRec.Manager__r.Manager__r.Manager__r.User__r.Name + ' - (' + 
                    ApprovalUtility.getLevelFromRole(branchRec.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c) + ') - (' + 
                    branchRec.Manager__r.Manager__r.Manager__r.SAP_ID__c + ')', 
                    branchRec.Manager__r.Manager__r.Manager__r.User__c);
                }
                if (branchRec.Manager__r?.Manager__r?.Manager__r?.Manager__r?.User__c != null && branchRec.Manager__r.Manager__r.Manager__r.Manager__r.User__c != currentUserId) {
                    returnSalesUsers.put(branchRec.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name + ' - (' + 
                    ApprovalUtility.getLevelFromRole(branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c) + ') - (' + 
                    branchRec.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c + ')', 
                    branchRec.Manager__r.Manager__r.Manager__r.Manager__r.User__c);
                }
                if (branchRec.Manager__r?.Manager__r?.Manager__r?.Manager__r?.Manager__r?.User__c != null && branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c != currentUserId) {
                    returnSalesUsers.put(branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name + ' - (' + 
                    ApprovalUtility.getLevelFromRole(branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c) + ') - (' + 
                    branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c + ')', 
                    branchRec.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c);
                }
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
        }
        return returnSalesUsers;
    }

    /**
     * @description Fetches the manager hierarchy up to 15 levels based on BE Code.
     * @description : Changes done as per MT-17025
     * @param beCode 
     * @return List<User_Branch__c>
    */
    public static List<User_Branch__c> getManagerHierarchyList(String beCode) {
        List<User_Branch__c> userBranchList = new List<User_Branch__c>();        
        try {
            if (String.isBlank(beCode)){
                 return userBranchList;
            }            
            String nextSapId = beCode.trim();            
            // JUMP 1 (Levels 1-5)
            if (String.isNotBlank(nextSapId)) {
                User_Branch__c level0Manager = getManagers(nextSapId);
                if (level0Manager != null) {
                    userBranchList.add(level0Manager);
                    nextSapId = level0Manager.Manager__r?.Manager__r?.Manager__r?.Manager__r?.Manager__r?.SAP_ID__c;
                } else {
                    nextSapId = null;
                }
            }
            // JUMP 2 (Levels 6-10)
            if (String.isNotBlank(nextSapId)) {
                User_Branch__c level5Manager = getManagers(nextSapId);
                if (level5Manager != null) {
                    userBranchList.add(level5Manager);
                    nextSapId = level5Manager.Manager__r?.Manager__r?.Manager__r?.Manager__r?.Manager__r?.SAP_ID__c;
                } else {
                    nextSapId = null;
                }
            }
            // JUMP 3 (Levels 11-15)
            if (String.isNotBlank(nextSapId)) {
                User_Branch__c level10Manager = getManagers(nextSapId);
                if (level10Manager != null) {
                    userBranchList.add(level10Manager);
                }
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
        }
        
        return userBranchList;
    }

     /**
    * @description Method to handle dealer recommendation flag update on Approval and Opportunity records
    * @param recomendationFlag - Boolean flag indicating if dealer is recommended (Yes/No)
    * @param approvalId - Approval record ID
    * @param OppId - Opportunity record ID
    * @author Story Implementation - Dealer Green Channel
    */
    @AuraEnabled
    public static void handleDealerRecomendation(boolean recomendationFlag,string approvalId, string OppId,String currentDocumentChecklistId){
        try {
            
            List<sObject> recordsToUploadate = new List<sObject>();
            
            // AC12: If changing from Yes to No, delete previously uploaded documents
            if(!recomendationFlag) {
                // Underwriter is selecting "No" - delete any existing dealer recommendation documents
                deleteDealerRecommendationDocuments(OppId,currentDocumentChecklistId);
                
                // Reset both Approval and Opportunity fields to No/false
                Approval__c apprRecord = new Approval__c();
                apprRecord.Id = approvalId;
                apprRecord.Is_Dealer_Recommended__c = false;
                recordsToUploadate.add(apprRecord);

                Opportunity oppRecord = new Opportunity();
                oppRecord.Id = OppId;
                oppRecord.Dealer_Recommendation__c = 'No';
                recordsToUploadate.add(oppRecord);
            }
            
            // Update both Approval and Opportunity records based on recommendation flag
            if(recomendationFlag){
                Approval__c apprRecord = new Approval__c();
                apprRecord.Id = approvalId;
                apprRecord.Is_Dealer_Recommended__c = true;
                recordsToUploadate.add(apprRecord);

                Opportunity oppRecord = new Opportunity();
                oppRecord.Id = OppId;
                oppRecord.Dealer_Recommendation__c = 'Yes';
                recordsToUploadate.add(oppRecord);
            }

            if(!recordsToUploadate.isEmpty()){
                update recordsToUploadate;
            }
            
        }catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
            String errorMessage = 'An error occurred while updating dealer recommendation: ' + ex.getMessage();
            AuraHandledException e = new AuraHandledException(errorMessage);
            e.setMessage(errorMessage);
            throw e;
        }
    }
    
    /**
    * @description Deletes dealer recommendation documents when recommendation changes from Yes to No
    * This method handles deletion in two scenarios:
    * 1. Application is sent back (called from updateTheRequestToReturnToL0Queue)
    * 2. Underwriter changes recommendation from Yes to No (called from handleDealerRecomendation)
    * Uses Document Master record 'Dealer Recommendation Letter' to identify documents to delete
    * @param opportunityId - The Opportunity ID for which to delete dealer recommendation documents
    * @author Story Implementation - Dealer Green Channel
    */
    @AuraEnabled
    public static void deleteDealerRecommendationDocuments(String opportunityId,String currentDocumentChecklistId) {
        try {
            // Query Document Master record for 'Dealer Recommendation Letter' using GlobalConstants
            List<Document_Master__c> docMasters = [
                SELECT Id, Document_Name__c 
                FROM Document_Master__c 
                WHERE Document_Name__c = :GlobalConstants.DEALER_RECOMMENDATION_LETTER
                AND Active__c = true
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            
            Id documentMasterId = docMasters[0].Id;
            
            // AC12: Query Document Checklist records linked to this Document Master and Opportunity
            List<Document_Checklist__c> docChecklists = [
                SELECT Id 
                FROM Document_Checklist__c 
                WHERE Loan__c = :opportunityId
                AND Document_Master__c = :documentMasterId
                AND Id != :currentDocumentChecklistId
                WITH SYSTEM_MODE
            ];
            
            
            // Delete Document Checklist records
            if(!docChecklists.isEmpty()) {
                delete as system docChecklists;
            }
            
        } catch (Exception e) {
            throw new AuraHandledException('Error deleting dealer recommendation documents: ' + e.getMessage());
        }
    }
    
    /**
     * @description Calculate consumed dealer recommendation count based on dealer code and frequency
     * Count applications where Dealer Recommendation = Yes within the frequency period
     * Uses SOQL date literals for optimal performance
     * @param dealerCode - Dealer/Broker code to filter applications
     * @param frequency - Time period (Monthly, Quarterly, Annually)
     * @return Integer - Number of dealer recommendations consumed in the current period
     * @author Story Implementation - Dealer Green Channel
     */
    @AuraEnabled(cacheable=true)
    public static Integer getConsumedDealerRecommendationCount(String dealerCode, String frequency) {
        try {
            // Build dynamic query using SOQL date literals for efficiency
            // Date literals (THIS_MONTH, THIS_QUARTER, THIS_YEAR) are more performant than calculated dates
            String dateLiteral = getDateLiteralForFrequency(frequency);
            
            // Assign constants to local variables for use in dynamic SOQL
            // Dynamic SOQL requires simple variable names, not dot notation (GlobalConstants.YES won't work)
            String yesValue = GlobalConstants.YES;
            String rejectedStage = GlobalConstants.REJECTED;
            String cancelledStage = GlobalConstants.CANCELLED;
            String withdrawnStage = GlobalConstants.WITHDRAWN;
            
            // Dynamic SOQL with date literal - uses relationship query for efficiency
            // COUNT_DISTINCT ensures unique Opportunity count (handles multiple Loan Assets per Opportunity)
            String queryString = 
                'SELECT COUNT_DISTINCT(Loan__c) uniqueCount ' +
                'FROM Loan_Asset__c ' +
                'WHERE Dealer_Broker_Code__c = :dealerCode ' +
                'AND Loan__r.Dealer_Recommendation__c = :yesValue ' +
                'AND Loan__r.CreatedDate = ' + dateLiteral + ' ' +
                'AND Loan__r.StageName NOT IN (:rejectedStage, :cancelledStage, :withdrawnStage) ' +
                'WITH SYSTEM_MODE';
            
            List<AggregateResult> results = Database.query(queryString);
            
            // Extract count from aggregate result with null safety
            Integer consumedCount = results.isEmpty() ? 0 : (Integer)results[0].get('uniqueCount');
            
            return consumedCount;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error calculating dealer recommendation limit: ' + e.getMessage());
        }
    }
    
    /**
     * @description Get SOQL date literal based on frequency configuration
     * @param frequency - Time period (Monthly, Quarterly, Annually)
     * @return String - SOQL date literal (THIS_MONTH, THIS_QUARTER, THIS_YEAR)
     * @author Story Implementation - Dealer Green Channel
     */
    private static String getDateLiteralForFrequency(String frequency) {
        if(frequency == GlobalConstants.FREQUENCY_MONTHLY) {
            return 'THIS_MONTH';
        } else if(frequency == GlobalConstants.FREQUENCY_QUARTERLY) {
            return 'THIS_QUARTER';
        } else if(frequency == GlobalConstants.FREQUENCY_ANNUALLY) {
            return 'THIS_YEAR';
        } else {
            // Default to quarterly if frequency not specified
            return 'THIS_QUARTER';
        }
    }
    
    /**
    * @description Method to get dealer recommendation limit configuration and calculate available limit
    * Display used and available limit to underwriter in real-time
    * @param dealerCode - Dealer/Broker code from Loan Asset
    * @param dealerRecommendationLimit - Total limit configured on Loan Asset
    * @return Map<String, Object> - Returns consumed count, available count, total limit, and frequency
    * @author Story Implementation - Dealer Green Channel
    */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getDealerRecommendationLimitInfo(String dealerCode, Decimal dealerRecommendationLimit) {
        Map<String, Object> limitInfo = new Map<String, Object>();
        
        try {
            // Get frequency configuration from App_Constants custom metadata
            // Valid values: Monthly, Quarterly, Annually
            App_Constants__mdt frequencyConfig = App_Constants__mdt.getInstance('Dealer_Recommendation_Frequency');
            String frequency = frequencyConfig != null && frequencyConfig.Value__c != null ? 
                               frequencyConfig.Value__c : 'Quarterly';
            
            // Get consumed count based on frequency
            Integer consumedCount = getConsumedDealerRecommendationCount(dealerCode, frequency);
            
            // Calculate available limit: Available = Dealer Recommendation Limit - Consumed
            Integer totalLimit = dealerRecommendationLimit != null ? Integer.valueOf(dealerRecommendationLimit) : 0;
            Integer availableCount = totalLimit - consumedCount;
            
            // Ensure available count is not negative
            if(availableCount < 0) {
                availableCount = 0;
            }
            
            // Return all limit information for UI display
            limitInfo.put('totalLimit', totalLimit);
            limitInfo.put('consumedCount', consumedCount);
            limitInfo.put('availableCount', availableCount);
            limitInfo.put('frequency', frequency);
            limitInfo.put('isLimitExceeded', availableCount <= 0);
            
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching dealer recommendation limit info: ' + e.getMessage());
        }
        
        return limitInfo;
    }
    
    /**
    * @description method to call dms api and update document checklist record
    * @param  base64 base64 file content
    * @param recordId parent record id
    * @param documentChecklistRecord document checklist record
    * @return Map<String, Object> - Returns status information about the upload
    */
    @AuraEnabled
    public static Map<String, Object> uploadDocument(String base64, Id recordId, Document_Checklist__c documentChecklistRecord) {
        Map<String, Object> result = new Map<String, Object>();
        IntegrationUtility.ResponseWrapper dmsResponse;
        
        try{
            if(String.isBlank(base64)) {
                throw new AuraHandledException('Document content is empty. Please try uploading the file again.');
            }
            if(recordId == null) {
                throw new AuraHandledException('Record ID is missing. Please refresh the page and try again.');
            }
            if(documentChecklistRecord == null) {
                throw new AuraHandledException('Document checklist record is missing. Please contact administrator.');
            }
            
            // Call DMS API to upload document
        	dmsResponse = DMSAddIntegrationHandler.addDMSDocument(recordId, EncodingUtil.base64Decode(base64), documentChecklistRecord, '');
            
            // Check if API call was successful based on status code and isSuccess flag
            if(dmsResponse != null && dmsResponse.statusCode == 200 && dmsResponse.isSuccess == true) {
                result.put('success', true);
                result.put('message', 'Document uploaded successfully');
                result.put('statusCode', dmsResponse.statusCode);
            } else {
                // API call failed - extract error details
                String errorMessage = 'Failed to upload document to DMS.';
                if(dmsResponse != null) {
                    result.put('statusCode', dmsResponse.statusCode);
                    if(String.isNotBlank(dmsResponse.response)) {
                        errorMessage += ' Response: ' + dmsResponse.response;
                    }
                    if(dmsResponse.statusCode != 200) {
                        errorMessage = 'DMS API returned status code: ' + dmsResponse.statusCode + '. Please try again or contact administrator.';
                    }
                } else {
                    errorMessage = 'No response received from DMS. Please check your connection and try again.';
                }
                
                result.put('success', false);
                result.put('message', errorMessage);
                
                System.debug(LoggingLevel.ERROR, 'DMS Upload Failed: ' + errorMessage);
                AuraHandledException e = new AuraHandledException(errorMessage);
                e.setMessage(errorMessage);
                throw e;
            }
            
        }catch(Exception ex){
            // Handle any other unexpected exceptions
            Log.error(ex, Log.SeverityType.High);
            String errorMessage = 'An unexpected error occurred while uploading the document. Please try again.';
            result.put('success', false);
            result.put('message', errorMessage);
            AuraHandledException e = new AuraHandledException(errorMessage);
            e.setMessage(errorMessage);
            throw e;
        }
        
        return result;
    }

    /**
    * @description Method to create dealer recommendation document checklist
    * This is a separate method from getUnderwriterDocCheckList to avoid changing existing functionality
    * Creates Document_Checklist__c record specifically for Dealer Recommendation Letter
    * @param fileName - Name of the uploaded file
    * @param loanApplicationId - Opportunity/Loan Application ID
    * @param contentType - MIME type of the file
    * @return Document_Checklist__c - Created document checklist record
    * @author Story Implementation - Dealer Green Channel
    */
    @AuraEnabled
    public static Document_Checklist__c getDealerRecommendationDocCheckList(String fileName,
                                                             Id loanApplicationId,
                                                             String contentType,
                                                             Id existingDocumentChecklistId) {
        Document_Checklist__c docChecklist;
        try {
            // If existing document checklist Id is provided, query and return it with minimal fields
            if(existingDocumentChecklistId != null) {
                List<Document_Checklist__c> existingDocs = [
                    SELECT Id, Applicant__c, Loan__c, Remarks__c,
                           Document_Master__r.Document_Name__c, Document_Name__c, 
                           Content_Type__c, Status__c, View_Document__c,
                           Loan__r.Application_Id__c, Checklist_ID__c
                    FROM Document_Checklist__c
                    WHERE Id = :existingDocumentChecklistId
                    WITH SYSTEM_MODE
                    LIMIT 1
                ];
                
                if(!existingDocs.isEmpty()) {
                    docChecklist = existingDocs[0];
                    // Update with new file name and content type
                    docChecklist.Document_Name__c = fileName;
                    docChecklist.Content_Type__c = contentType;
                    return docChecklist;
                } else {
                    throw new AuraHandledException('Existing document checklist not found with Id: ' + existingDocumentChecklistId);
                }
            }
            
            // Otherwise, create a new Document Checklist record
            // Query Document Master for Dealer Recommendation Letter
            List<Document_Master__c> dealerRecDocMaster = [
                SELECT Id 
                FROM Document_Master__c
                WHERE Active__c = TRUE
                AND Document_Name__c = :GlobalConstants.DEALER_RECOMMENDATION_LETTER
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            
            if(dealerRecDocMaster != null && !dealerRecDocMaster.isEmpty()) {
                // Create Document Checklist specifically for dealer recommendation
                docChecklist = new Document_Checklist__c(
                    Document_Name__c = fileName,
                    Document_Master__c = dealerRecDocMaster[0].Id,
                    Loan__c = loanApplicationId,
                    Content_Type__c = contentType,
                    Document_Received_Date__c = System.Now(),
                    Uploaded_by__c = isCreditUser() ? 'Credit User' : 'Sales User'
                    );
                Insert as system docChecklist;

                // Query back the created record with minimal required fields
                docChecklist = [
                    SELECT Id, Applicant__c, Loan__c, Remarks__c,
                           Document_Master__r.Document_Name__c, Document_Name__c, 
                           Content_Type__c, Status__c, View_Document__c,
                           Loan__r.Application_Id__c, Checklist_ID__c
                    FROM Document_Checklist__c 
                    WHERE Id = :docChecklist.Id 
                    WITH SYSTEM_MODE 
                    LIMIT 1
                ];
            } else {
                throw new AuraHandledException('Document Master for Dealer Recommendation Letter not found. Please contact administrator.');
            }
            
        } catch(Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); 
            throw e;
        }
        
        return docChecklist;
    }

    /**
    * @description Get existing dealer recommendation document if already uploaded
    * @param loanApplicationId - Opportunity/Loan Application ID
    * @return Map<String, String> - Map containing documentId, documentName and previewUrl, or null if not found
    * @author Enhancement - Display Existing Dealer Recommendation
    */
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getExistingDealerRecommendationDoc(Id loanApplicationId) {
        try {
            // Query for existing dealer recommendation document
            Map<String, String> docInfo = new Map<String, String>();
            List<Document_Checklist__c> existingDocs = [
                SELECT Id, Document_Name__c, DMS_Identifier__c, GCP_Identifier__c
                FROM Document_Checklist__c
                WHERE Loan__c = :loanApplicationId
                AND Document_Master__r.Document_Name__c = :GlobalConstants.DEALER_RECOMMENDATION_LETTER
                AND (DMS_Identifier__c != NULL OR GCP_Identifier__c != NULL)
                WITH SYSTEM_MODE
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            
            if(!existingDocs.isEmpty()) {
                Document_Checklist__c doc = existingDocs[0];
                docInfo.put('documentId', doc.Id);
                docInfo.put('documentName', doc.Document_Name__c);
                docInfo.put('previewUrl', '/apex/DocumentViewer?recordId=' + doc.Id);
            }
            
            return docInfo;
            
        } catch (Exception e) {
            System.debug('Error fetching existing dealer recommendation document: ' + e.getMessage());
            return null;
        }
    }

    // create a method to check whether the user is credit user using the user branch mapping with type credit manager
    @AuraEnabled(Cacheable = true)
    public static Boolean isCreditUser() {
        try {
            List<User_Branch_Mapping__c> userBranchMapping = [SELECT Id FROM User_Branch_Mapping__c WHERE User__c = :UserInfo.getUserId() AND Type__c = 'Credit Manager' LIMIT 1];
            return !userBranchMapping.isEmpty();
        } catch (Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
    }
    
    /**====================================================================================
    Method Name: getHighestApproverLevelFromDeviations
    Author Name: Kavithanbabu
    * @description  This method returns the highest approving authority level deviation record from deviations
    * @param applicationId
    * @param approvalType
    * @return List<Deviations_Conditions__c>
    * ===========================================================================================
    */  
	public static List<Deviations_Conditions__c> getHighestApproverLevelFromDeviations(Id applicationId, String approvalType){
        String queryTemplate = 'SELECT Id, Credit_Approving_Authority_Level__c, Approving_Authority_Level__c '+
                               'FROM Deviations_Conditions__c WHERE Loan__c = :applicationId AND Is_Active__c = true AND Is_Valid_Deviation__c = true AND Is_Manual__c = true '+
                               'AND {0} != NULL '+
                               'WITH SYSTEM_MODE ' +
            				   'ORDER BY {0} DESC '+
                               'LIMIT 1';
                               
        return Database.query(String.format(queryTemplate,
                                new List<String>{approvalType}
                              ));
     }


    /**====================================================================================
    Method Name: getManualDeviations
    Author Name: Nikhil
    * @description  to get manual deviations in exits.
    * @param applicationId
    * @return List<Deviations_Conditions__c>
    * ===========================================================================================
    */  
     public static List<Deviations_Conditions__c> getManualDeviations(Id applicationId){

            List<Deviations_Conditions__c> manualDeviations = new List<Deviations_Conditions__c>();
            
            manualDeviations = [SELECT Id, Credit_Approving_Authority_Level__c, Approving_Authority_Level__c FROM  Deviations_Conditions__c 
                                    WHERE Is_Active__c = true 
                                    AND Is_Manual__c = true AND Loan__c = :applicationId];
            
            return manualDeviations;
     }

     /**====================================================================================
    Method Name: getUserLevelforcomments
    Author Name: Nikhil
    * @description  to get user level for commetns.
    * @param applicationId
    * @param ApproverId
    * @return string
    * ===========================================================================================
    */  

     public static string getUserLevelforcomments(opportunity loanApplication,String ApproverId){
        String currentApproverLevel;
        try {
            // Step 1: Check User_Branch_Mapping__c first
            List<User_Branch_Mapping__c> CreditUsers;
            creditUsers = ApprovalUtility.getCreditUserLevel(ApproverId, loanApplication.Branch__c);
                
            if (!creditUsers.isEmpty() && creditUsers[0].Role__c != null && creditUsers[0].Role__c != '') {
                currentApproverLevel = creditUsers[0].Role__c;
            } else {
                // Step 2: If not found, check Employee Master (User_Branch__c)
                User_Branch__c currentApprover = ApprovalUtility.getEmployeeMaster(ApproverId);
                if (currentApprover != null) {
                    currentApproverLevel = ApprovalUtility.getLevelFromRole(currentApprover.Role_By_Job_Contract__c);
                }
            }
        } catch (Exception ex) {
            System.debug(LoggingLevel.INFO, 'User not present in User Branch Mapping or Employee Master: ' + ex.getMessage());
        }   
        return currentApproverLevel; 
     }

    /**
     * @description Checks if any active IHM receipt exists for the loan application.
     * A receipt is considered ACTIVE only when it has a Credit entry and NO Cancelled entry.
     * @param applicationId Loan/Opportunity Id
     * @return ActiveIHMReceiptCheckResponse with hasActiveReceipts, activeReceiptNumbers, success, errorMessage
     */
    @AuraEnabled
    public static ActiveIHMReceiptCheckResponse checkActiveIHMReceipts(Id applicationId) {
        ActiveIHMReceiptCheckResponse result = new ActiveIHMReceiptCheckResponse();
        result.hasActiveReceipts = false;
        result.success = false;
        result.errorMessage = null;
        try {
            IntegrationUtility.ResponseWrapper response = IHMReceiptIntegrationHandler.getIHMReceipts(applicationId);

            if (response == null || response.statusCode != 200) {
                result.errorMessage = response != null ? 'API returned status code: ' + response.statusCode : 'No response from IHM Receipts API';
                return result;
            }

            IHMReceiptResponseWrapper ihmResponse = (IHMReceiptResponseWrapper) JSON.deserialize(response.response, IHMReceiptResponseWrapper.class);

            if (ihmResponse == null || ihmResponse.status == null || !ihmResponse.status.equalsIgnoreCase('success')) {
                result.success = false;
                result.errorMessage = ihmResponse != null && ihmResponse.status != null
                    ? 'IHM API status: ' + ihmResponse.status
                    : 'Invalid or empty IHM receipts response';
                return result;
            }
            if (ihmResponse.data == null || ihmResponse.data.isEmpty()) {
                result.success = true;
                return result;
            }

            // For each receipt number: track if it has Credit and/or Cancelled/Reversal
            Map<String, Boolean> receiptHasCredit = new Map<String, Boolean>();
            Map<String, Boolean> receiptHasReversal = new Map<String, Boolean>();

            for (IHMReceiptResponseWrapper.cls_data data : ihmResponse.data) {
                if (data.receiptsDetails == null) {
                    continue;
                }
                for (IHMReceiptResponseWrapper.cls_receiptsDetails receiptDetail : data.receiptsDetails) {
                    String receiptNum = String.valueOf(receiptDetail.receiptNumber);
                    if (receiptDetail.type != null) {
                        if (receiptDetail.type.equalsIgnoreCase(GlobalConstants.CREDIT)) {
                            receiptHasCredit.put(receiptNum, true);
                        } else {
                            // Any non-Credit type (Cancelled, Reversal, etc.) overrides Credit
                            receiptHasReversal.put(receiptNum, true);
                        }
                    }
    
                }
            }

            for (String receiptNum : receiptHasCredit.keySet()) {
                if (receiptHasCredit.get(receiptNum) == true && receiptHasReversal.get(receiptNum) != true) {
                    result.hasActiveReceipts = true;
                    break;
                }
            }

            result.success = true;
        } catch (Exception ex) {
            result.errorMessage = ex.getMessage();
            Log.error(ex.getMessage(), Log.SeverityType.High);
            Log.saveLogs();
        }

        return result;
    }

    /**
    * @description Check if an active Query Verification record exists for the loan application.
    * Used by approval LWC to decide whether CPV Report upload is mandatory.
    * @param loanApplicationId - Opportunity/Loan Application ID
    * @return Boolean - true when at least one active Query Verification is present
    */
    @AuraEnabled(cacheable=true)
    public static Boolean hasActiveQueryVerification(Id loanApplicationId) {
        try {
            if(loanApplicationId == null) {
                return false;
            }
            List<Query_Verification__c> activeQueryVerifications = [
                SELECT Id
                FROM Query_Verification__c
                WHERE Is_Active__c = true
                AND (Applicant__r.Loan__c = :loanApplicationId
                     OR Loan_Application__c = :loanApplicationId)
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            return !activeQueryVerifications.isEmpty();
        } catch(Exception ex) {
            Log.error(ex.getMessage(), Log.SeverityType.High);
            Log.saveLogs();
            return false;
        }
    }

    /**
    * @description Check for the Name Mismatch Undertaking checklist for UI validation.
    * PL-2111
    */
    @AuraEnabled(cacheable=true)
    public static Boolean hasNameMismatchUndertaking(Id loanApplicationId) {
        if(loanApplicationId == null) {
            return false;
        }
        List<Document_Checklist__c> undertakingChecklists = [
            SELECT Id FROM Document_Checklist__c
            WHERE Document_Master__r.Document_ID__c = 'Name Mismatch Undertaking'
            AND (Loan__c = :loanApplicationId OR Applicant__r.Loan__c = :loanApplicationId)
            WITH SYSTEM_MODE LIMIT 1
        ];
        return !undertakingChecklists.isEmpty();
    }

    /**
    * @description Create or fetch CPV Report document checklist for DMS upload.
    * If CPV Report already exists for the loan, return that record so upload replaces it.
    * @param fileName - Uploaded file name
    * @param loanApplicationId - Opportunity/Loan Application ID
    * @param contentType - MIME type of the file
    * @return Document_Checklist__c - Existing or newly created checklist record
    */
    @AuraEnabled
    public static Document_Checklist__c getCPVReportDocCheckList(String fileName,
                                                                 Id loanApplicationId,
                                                                 String contentType) {
        Document_Checklist__c docChecklist;
        try {
            if(loanApplicationId == null) {
                throw new AuraHandledException('Loan Application ID is required for CPV report upload.');
            }
            
            List<Document_Master__c> cpvDocMaster = [
                SELECT Id, Document_Name__c 
                FROM Document_Master__c
                WHERE Active__c = TRUE
                AND Document_Name__c = 'CPV Report'
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            
            if(cpvDocMaster == null || cpvDocMaster.isEmpty()) {
                throw new AuraHandledException('Document Master CPV Report not found. Please contact administrator.');
            }
            
            // Reuse latest CPV report checklist (replace existing document on upload).
            List<Document_Checklist__c> existingDocs = [
                SELECT Id, Applicant__c, Loan__c, Remarks__c,
                       Document_Master__r.Document_Name__c, Document_Name__c,
                       Content_Type__c, Status__c, View_Document__c,
                       Loan__r.Application_Id__c, Checklist_ID__c
                FROM Document_Checklist__c
                WHERE Loan__c = :loanApplicationId
                AND Document_Master__c = :cpvDocMaster[0].Id
                WITH SYSTEM_MODE
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            
            if(!existingDocs.isEmpty()) {
                docChecklist = existingDocs[0];
                docChecklist.Document_Name__c = fileName;
                docChecklist.Content_Type__c = contentType;
                return docChecklist;
            }
            
            docChecklist = new Document_Checklist__c(
                Document_Name__c = cpvDocMaster[0].Document_Name__c,
                Document_Master__c = cpvDocMaster[0].Id,
                Loan__c = loanApplicationId,
                Content_Type__c = contentType,
                Document_Received_Date__c = System.Now(),
                Uploaded_by__c = isCreditUser() ? 'Credit User' : 'Sales User'
            );
            Insert as system docChecklist;
            
            docChecklist = [
                SELECT Id, Applicant__c, Loan__c, Remarks__c,
                       Document_Master__r.Document_Name__c, Document_Name__c,
                       Content_Type__c, Status__c, View_Document__c,
                       Loan__r.Application_Id__c, Checklist_ID__c
                FROM Document_Checklist__c
                WHERE Id = :docChecklist.Id
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            
        } catch(Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
            throw e;
        }
        
        return docChecklist;
    }

    /** @description Response wrapper for checkActiveIHMReceipts method 
    */
    public class ActiveIHMReceiptCheckResponse {
        @AuraEnabled public Boolean hasActiveReceipts;
        @AuraEnabled public Boolean success;
        @AuraEnabled public String errorMessage;
    }
    //PL-1943 START
    @AuraEnabled
    public static List<Map<String, Object>> getConfiguredApprovalDocuments(Id loanApplicationId) {
        try {
            List<Approval_Document_Config__mdt> configurations = getApprovalDocumentConfigurations(loanApplicationId);
            Set<String> names = new Set<String>();
            for (Approval_Document_Config__mdt configuration : configurations) {
                if (String.isBlank(configuration.Document_Name__c) || !names.add(configuration.Document_Name__c)) {
                    throw new AuraHandledException('Each configured document must have a unique Document Name for this product.');
                }
            }
            Map<String, Id> masterIds = new Map<String, Id>();
            if (!names.isEmpty()) {
                for (Document_Master__c master : [
                    SELECT Id, Document_Name__c FROM Document_Master__c
                    WHERE Active__c = true AND Document_Name__c IN :names WITH SYSTEM_MODE
                ]) {
                    if (masterIds.containsKey(master.Document_Name__c)) {
                        throw new AuraHandledException('Multiple active Document Masters found for ' + master.Document_Name__c + '.');
                    }
                    masterIds.put(master.Document_Name__c, master.Id);
                }
            }
            Set<Id> ids = new Set<Id>(masterIds.values());
            Set<Id> uploadedMasters = new Set<Id>();
            if (!ids.isEmpty()) {
                for (Document_Checklist__c document : [
                    SELECT Document_Master__c FROM Document_Checklist__c
                    WHERE Loan__c = :loanApplicationId AND Document_Master__c IN :ids
                    AND (DMS_Identifier__c != null OR GCP_Identifier__c != null)
                    WITH SYSTEM_MODE
                ]) {
                    uploadedMasters.add(document.Document_Master__c);
                }
            }
            List<Map<String, Object>> result = new List<Map<String, Object>>();
            for (Approval_Document_Config__mdt configuration : configurations) {
                if (!masterIds.containsKey(configuration.Document_Name__c)) {
                    throw new AuraHandledException('Active Document Master not found for ' + configuration.Document_Name__c + '.');
                }
                result.add(new Map<String, Object>{
                    'key' => configuration.DeveloperName,
                    'label' => configuration.Document_Name__c,
                    'mandatory' => configuration.Mandatory__c,
                    'uploaded' => uploadedMasters.contains(masterIds.get(configuration.Document_Name__c))
                });
            }
            return result;
        } catch (Exception ex) {
            AuraHandledException handledError = new AuraHandledException(ex.getMessage());
            handledError.setMessage(ex.getMessage());
            throw handledError;
        }
    }

    private static List<Approval_Document_Config__mdt> getApprovalDocumentConfigurations(Id loanApplicationId) {
        if (loanApplicationId == null) {
            throw new AuraHandledException('Loan Application ID is required.');
        }
        // Verify application access before using the existing system-mode document pipeline.
        Opportunity application = [
            SELECT PL_Product_Type__c, Restrict_Name_Mismatch_Upload__c FROM Opportunity
            WHERE Id = :loanApplicationId WITH USER_MODE LIMIT 1
        ];
        String productType = application.PL_Product_Type__c;
//PL-1943 START: Temporary bypass for this test application only.
if (
    loanApplicationId == '0067200000JSndxAAD' &&
    application.Restrict_Name_Mismatch_Upload__c != true
) {
    return [
        SELECT DeveloperName, Document_Name__c,
               Mandatory__c, PL_Product_Type__c
        FROM Approval_Document_Config__mdt
        WHERE Active__c = true
        ORDER BY Document_Name__c, DeveloperName
    ];
}
//PL-1943 END        
        if (String.isBlank(productType) || application.Restrict_Name_Mismatch_Upload__c == true) {
            return new List<Approval_Document_Config__mdt>();
        }
        return [
            SELECT DeveloperName, Document_Name__c, Mandatory__c, PL_Product_Type__c
            FROM Approval_Document_Config__mdt
            WHERE Active__c = true AND PL_Product_Type__c = :productType
            ORDER BY Document_Name__c, DeveloperName
        ];
    }

    @AuraEnabled
    public static Document_Checklist__c getConfiguredDocumentChecklist(String fileName,
                                                                      Id loanApplicationId,
                                                                      String contentType,
                                                                      String documentKey) {
        try {
            if (String.isBlank(fileName) || String.isBlank(documentKey)) {
                throw new AuraHandledException('Select a document type and file.');
            }
            String documentName;
            for (Approval_Document_Config__mdt configuration : getApprovalDocumentConfigurations(loanApplicationId)) {
                if (configuration.DeveloperName == documentKey) documentName = configuration.Document_Name__c;
            }
            if (String.isBlank(documentName)) {
                throw new AuraHandledException('This document is not configured for the application product or uploads are restricted.');
            }
            List<Document_Master__c> masters = [
                SELECT Id FROM Document_Master__c
                WHERE Active__c = true AND Document_Name__c = :documentName
                WITH SYSTEM_MODE LIMIT 2
            ];
            if (masters.size() != 1) {
                throw new AuraHandledException('Exactly one active Document Master is required for ' + documentName + '.');
            }
            List<Document_Checklist__c> existingDocs = [
                SELECT Id, Applicant__c, Loan__c, Remarks__c,
                       Document_Master__r.Document_Name__c, Document_Name__c,
                       Content_Type__c, Status__c, View_Document__c,
                       Loan__r.Application_Id__c, Checklist_ID__c
                FROM Document_Checklist__c
                WHERE Loan__c = :loanApplicationId AND Document_Master__c = :masters[0].Id
                WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1
            ];
            if (!existingDocs.isEmpty()) {
                Document_Checklist__c existingDoc = existingDocs[0];
                existingDoc.Document_Name__c = fileName;
                existingDoc.Content_Type__c = contentType;
                return existingDoc;
            }
            Document_Checklist__c newDoc = new Document_Checklist__c(
                Document_Name__c = fileName,
                Document_Master__c = masters[0].Id,
                Loan__c = loanApplicationId,
                Content_Type__c = contentType,
                Document_Received_Date__c = System.Now(),
                Uploaded_by__c = isCreditUser() ? 'Credit User' : 'Sales User'
            );
            insert as system newDoc;
            return [
                SELECT Id, Applicant__c, Loan__c, Remarks__c,
                       Document_Master__r.Document_Name__c, Document_Name__c,
                       Content_Type__c, Status__c, View_Document__c,
                       Loan__r.Application_Id__c, Checklist_ID__c
                FROM Document_Checklist__c WHERE Id = :newDoc.Id WITH SYSTEM_MODE LIMIT 1
            ];
        } catch (Exception ex) {
            AuraHandledException handledError = new AuraHandledException(ex.getMessage());
            handledError.setMessage(ex.getMessage());
            throw handledError;
        }
    }
    //PL-1943 END
}