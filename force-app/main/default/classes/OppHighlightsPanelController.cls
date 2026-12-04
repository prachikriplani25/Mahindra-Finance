/**========================================================================================
* @author : OppHighlightsPanelController
* @description The Controller class for OppHighlightsPanel LWC Comp
* Test Class DelegateApprovalControllerTest
* Created Date: [21/06/2025]
* Created By: Sayalee 
===========================================================================================*/
public class OppHighlightsPanelController {
    
    /**
   * @description getStageWiseData
   * @author Sayalee | 21/06/2025
   * @param stage
   * @param subStage
   * @param currentRecordId
   * @return String
   **/
    @auraEnabled(cacheable=true)
    public static String getStageWiseData(String stage, String subStage, String currentRecordId){
        
        Map<String,Object> fcuResult = new Map<String,Object>();
        String finalResultString;
        String notificationStatus;
        Opportunity currentOpportunity = Utility.getOpportunityById(currentRecordId)[0];
        String fcuStatus = currentOpportunity.FCU_Status__c;
        Map<String,String> cpcData = getCPCData(stage,subStage,currentRecordId);
        Set<String> validStatuses = new Set<String> { GlobalConstants.FCU_STATUS_SAMPLED,GlobalConstants.FCU_STATUS_APPROVAL_IN_PROGRESS};
            
            if(stage == GlobalConstants.SANCTION_STAGE){
                
                List<Approval__c> currentApproval = getApprovalData(GlobalConstants.SANCTION_STAGE, currentRecordId);
                List<Integration_Checklist__c> underwriterChecklist = getIntegrationChecklist(currentRecordId,'callback/underwriter',currentApproval[0].CreatedDate);
                
                if(!underwriterChecklist.isEmpty()){
                    if(underwriterChecklist[0].Http_Status_Code__c  == '200' || underwriterChecklist[0].Http_Status_Code__c == '201'){
                        notificationStatus = GlobalConstants.SUCCESS;
                    }else{
                        notificationStatus = GlobalConstants.FAILED;
                    }
                }else{
                    notificationStatus = GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED;
                }
                
                if(!currentOpportunity.FCU_Skipped__c && currentOpportunity.FCU_Required__c && !String.isBlank(fcuStatus) && (fcuStatus == GlobalConstants.FCU_STATUS_SEND_BACK || fcuStatus == GlobalConstants.FCU_STATUS_SEND_BACK_BY_APPROVER)){
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        finalResultString = GlobalConstants.FCU_SENDBACK_NOTIFICATION_SUCCESS;
                    }else{
                        finalResultString = GlobalConstants.FCU_SENDBACK_NOTIFICATION_FAILURE;
                    }
                    
                }else if(currentApproval.isEmpty()){
                    
                    finalResultString = GlobalConstants.NO_UNDERWRITER_APPROVAL;
                    
                }else if(currentApproval[0].Approval_Status__c == GlobalConstants.APPROVED){
                    
                    //Added by Yash for MT-19288
                    // Co-lending: the SV1 approval is approved by the system (not an underwriter),so show the SV1 wording. 
                    // The sub stage is checked first, so the BRE query runs only when the application is at SV1.
                    Boolean isCoLendingSV1Approval = subStage == GlobalConstants.SV1_STAGE && MFPreSanctionCPCAIInvocable.isCoLendingCase(currentRecordId);
    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        
                        finalResultString = isCoLendingSV1Approval 
                                            ? GlobalConstants.SV1_APPROVAL_NOTIFICATION_SUCCESS 
                                            : GlobalConstants.UNDERWRITER_APPROVAL_NOTIFICATION_SUCCESS;
                        
                    }else{
                        finalResultString = isCoLendingSV1Approval
                                            ? GlobalConstants.SV1_APPROVAL_NOTIFICATION_FAILURE 
                                            : GlobalConstants.UNDERWRITER_APPROVAL_NOTIFICATION_FAILURE;
                    }
                    
                    }else if(currentApproval[0].Approval_Status__c == GlobalConstants.SEND_BACK || currentApproval[0].Approval_Status__c == GlobalConstants.SYSTEM_VALIDATION_SEND_BACK){//added by Pratik Patil for MT-18715
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        finalResultString = GlobalConstants.UNDERWRITER_SENDBACK_NOTIFICATION_SUCCESS;
                    }else{
                        finalResultString = GlobalConstants.UNDERWRITER_SENDBACK_NOTIFICATION_FAILURE;
                    }
                    
                }else if(subStage == GlobalConstants.REJECT_REVIEW){
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        finalResultString = GlobalConstants.UNDERWRITER_REJECT_REVIEW_NOTIFICATION_SUCCESS;
                    }else{
                        finalResultString = GlobalConstants.UNDERWRITER_REJECT_REVIEW_NOTIFICATION_FAILURE;
                    }
                    
                }else if(subStage == GlobalConstants.UNDERWRITER_REJECTED){
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        finalResultString = GlobalConstants.UNDERWRITER_REJECT_NOTIFICATION_SUCCESS;
                    }else{
                        finalResultString = GlobalConstants.UNDERWRITER_REJECT_NOTIFICATION_FAILURE;
                    }
                    
                }else{
                    finalResultString = GlobalCOnstants.APPLICATION_PENDING_FOR_APPROVAL+ currentApproval[0].Approver__r.Name;
                }
                
                
            }else if(stage == GlobalConstants.POST_SANCTION_STAGE && subStage == GlobalConstants.STAGE_CPC_VERIFICATION){
                
                List<Integration_Checklist__c> postSanctionChecklist = getIntegrationChecklist(currentRecordId,'callback/postsanction',currentOpportunity.CPC1_Entry_TimeStamp__c);
                
                if(!postSanctionChecklist.isEmpty()){
                    if(postSanctionChecklist[0].Http_Status_Code__c  == '200' || postSanctionChecklist[0].Http_Status_Code__c == '201'){
                        notificationStatus = GlobalConstants.SUCCESS;
                    }else{
                        notificationStatus = GlobalConstants.FAILED;
                    }
                }else{
                    notificationStatus = GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED;
                }
                
                if(!currentOpportunity.FCU_Skipped__c && currentOpportunity.FCU_Required__c && !String.isBlank(fcuStatus) && (fcuStatus == GlobalConstants.FCU_STATUS_SEND_BACK || fcuStatus == GlobalConstants.FCU_STATUS_SEND_BACK_BY_APPROVER)){
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        finalResultString = GlobalConstants.FCU_SENDBACK_NOTIFICATION_SUCCESS;
                    }else if(notificationStatus == GlobalConstants.FAILED){
                        finalResultString = GlobalConstants.FCU_SENDBACK_NOTIFICATION_FAILURE;
                    }
                    
                }else if(currentOpportunity.CPC_Post_Sanction_Task_Status__c == GlobalConstants.POSIDEX_TASK_STATUS_OPEN
                         || currentOpportunity.CPC_Dedupe_Tasks_Status__c == GlobalConstants.POSIDEX_TASK_STATUS_OPEN){
                             
                             finalResultString = GlobalConstants.APPLICATION_PENDING_FOR_CPC_APPROVAL+ cpcData.get(GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE);
                             
                         }else if(currentOpportunity.CPC_Post_Sanction_Task_Status__c == GlobalConstants.SEND_BACK_ACTION
                                  || currentOpportunity.CPC_Dedupe_Tasks_Status__c == GlobalConstants.SEND_BACK_ACTION){
                                      if(notificationStatus == GlobalConstants.SUCCESS){
                                          finalResultString = GlobalConstants.CPC_SENDBACK_NOTIFICATION_SUCCESS;
                                      }else if(notificationStatus == GlobalConstants.FAILED){
                                          finalResultString = GlobalConstants.CPC_SENDBACK_NOTIFICATION_FAILURE;
                                      }else if(notificationStatus == GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED 
                                               && (!currentOpportunity.FCU_Skipped__c && currentOpportunity.FCU_Required__c 
                                                   && (String.isBlank(currentOpportunity.FCU_Status__c) 
                                                       || validStatuses.contains(currentOpportunity.FCU_Status__c)))){
                                                           finalResultString = GlobalConstants.PENDING_WITH_FCU;
                                                       }   
                                  }else if(currentOpportunity.CPC_Post_Sanction_Task_Status__c == GlobalConstants.COMPLETED
                                           || currentOpportunity.CPC_Dedupe_Tasks_Status__c == GlobalConstants.COMPLETED){
                                               
                                               if(notificationStatus == GlobalConstants.SUCCESS){
                                                   finalResultString = GlobalConstants.CPC_APPROVAL_FOS_NOTIFICATION_SUCCESS;
                                               }else if(notificationStatus == GlobalConstants.FAILED){
                                                   finalResultString = GlobalConstants.CPC_APPROVAL_FOS_NOTIFICATION_FAILURE;
                                               }else if(notificationStatus == GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED 
                                                        && (!currentOpportunity.FCU_Skipped__c && currentOpportunity.FCU_Required__c 
                                                            && (String.isBlank(currentOpportunity.FCU_Status__c) 
                                                                || validStatuses.contains(currentOpportunity.FCU_Status__c)))){
                                                                    finalResultString = GlobalConstants.PENDING_WITH_FCU;
                                                                }   
                                           }          
                
            }else if(stage == GlobalConstants.POST_SANCTION_STAGE && subStage == GlobalConstants.STAGE_QC_AUDIT){
List<Integration_Checklist__c> postSanctionChecklist = getIntegrationChecklist(currentRecordId,'callback/postsanction',currentOpportunity.CPC1_Entry_TimeStamp__c);
                
                if(!postSanctionChecklist.isEmpty()){
                    if(postSanctionChecklist[0].Http_Status_Code__c  == '200' || postSanctionChecklist[0].Http_Status_Code__c == '201'){
                        notificationStatus = GlobalConstants.SUCCESS;
                    }else{
                        notificationStatus = GlobalConstants.FAILED;
                    }
                }else{
                    notificationStatus = GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED;
                }
                
                if(!currentOpportunity.FCU_Skipped__c && currentOpportunity.FCU_Required__c && !String.isBlank(fcuStatus) && (fcuStatus == GlobalConstants.FCU_STATUS_SEND_BACK || fcuStatus == GlobalConstants.FCU_STATUS_SEND_BACK_BY_APPROVER)){
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        finalResultString = GlobalConstants.FCU_SENDBACK_NOTIFICATION_SUCCESS;
                    }else{
                        finalResultString =  GlobalConstants.FCU_SENDBACK_NOTIFICATION_FAILURE;
                    }
                    
                }else{
                    finalResultString = 'Application is in QC review pending with'+ cpcData.get('Quality_Control');
                }
            }else if(stage == GlobalConstants.STAGE_PRE_DO && subStage == GlobalConstants.STAGE_CPC_VERIFICATION){
                
                List<Integration_Checklist__c> preDOChecklist = getIntegrationChecklist(currentRecordId,'sf-callback/pre-do',currentOpportunity.CPC2_Entry_Timestamp__c);
                
                if(!preDOChecklist.isEmpty()){
                    if(preDOChecklist[0].Http_Status_Code__c  == '200' || preDOChecklist[0].Http_Status_Code__c == '201'){
                        notificationStatus = GlobalConstants.SUCCESS;
                    }else{
                        notificationStatus = GlobalConstants.FAILED;
                    }
                }else{
                    notificationStatus = GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED;
                }
                
                if(currentOpportunity.CPC_Pre_DO_Verification_Task_Status__c == GlobalConstants.POSIDEX_TASK_STATUS_OPEN
                   || currentOpportunity.CPC_TVR_Task_Status__c == GlobalConstants.POSIDEX_TASK_STATUS_OPEN
                   || currentOpportunity.CPC_Disbursement_Task_Status__c == GlobalConstants.POSIDEX_TASK_STATUS_OPEN){
                       
                       finalResultString = GlobalConstants.APPLICATION_PENDING_FOR_CPC_APPROVAL+ cpcData.get(GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE);
                       
                   }else if(currentOpportunity.CPC_Pre_DO_Verification_Task_Status__c == GlobalConstants.SEND_BACK_ACTION
                            || currentOpportunity.CPC_TVR_Task_Status__c == GlobalConstants.SEND_BACK_ACTION
                            || currentOpportunity.CPC_Disbursement_Task_Status__c == GlobalConstants.SEND_BACK_ACTION){
                                if(notificationStatus == GlobalConstants.SUCCESS){
                                    finalResultString = GlobalConstants.CPC_SENDBACK_NOTIFICATION_SUCCESS;
                                }else if(notificationStatus == GlobalConstants.FAILED){
                                    finalResultString = GlobalConstants.CPC_SENDBACK_NOTIFICATION_FAILURE;
                                }else if(notificationStatus == GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED){
                                    finalResultString = GlobalConstants.FOS_NOTIFICATION_NOT_YET_TRIGGERED;
                                }   
                            }else if(currentOpportunity.CPC_Pre_DO_Verification_Task_Status__c == GlobalConstants.COMPLETED
                                     || currentOpportunity.CPC_TVR_Task_Status__c == GlobalConstants.COMPLETED
                                     || currentOpportunity.CPC_Disbursement_Task_Status__c == GlobalConstants.COMPLETED){
                                         
                                         if(notificationStatus == GlobalConstants.SUCCESS){
                                             finalResultString = GlobalConstants.CPC_APPROVAL_FOS_NOTIFICATION_SUCCESS;
                                         }else if(notificationStatus == GlobalConstants.FAILED){
                                             finalResultString = GlobalConstants.CPC_APPROVAL_FOS_NOTIFICATION_FAILURE;
                                         }else if(notificationStatus == GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED){
                                             finalResultString = GlobalConstants.FOS_NOTIFICATION_NOT_YET_TRIGGERED;
                                         }   
                                     }          
                
            }else if(stage == GlobalConstants.STAGE_PRE_DO && subStage == GlobalConstants.SUB_STAGE_VALIDATION){
                
                List<Approval__c> currentPreDOApproval = getApprovalData(GlobalConstants.PRE_DO_APPROVAL, currentRecordId);
                List<Integration_Checklist__c> preDOApprovalChecklist = new List<Integration_Checklist__c>();
                if(!currentPreDOApproval.isEmpty()){
                    preDOApprovalChecklist = getIntegrationChecklist(currentRecordId,'callback/underwriter',currentPreDOApproval[0].CreatedDate);
}
               
                
                if(!preDOApprovalChecklist.isEmpty()){
                    if(preDOApprovalChecklist[0].Http_Status_Code__c  == '200' || preDOApprovalChecklist[0].Http_Status_Code__c == '201'){
                        notificationStatus = GlobalConstants.SUCCESS;
                    }else{
                        notificationStatus = GlobalConstants.FAILED;
                    }
                }else{
                    notificationStatus = GlobalConstants.FOS_NOTIFICATION_NOT_TRIGGERED;
                }
                
                if(currentPreDOApproval.isEmpty()){
                    
                    finalResultString = GlobalConstants.NO_UNDERWRITER_APPROVAL;
                    
                }else if(currentPreDOApproval[0].Approval_Status__c == GlobalConstants.APPROVED){
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        
                        finalResultString = GlobalConstants.UNDERWRITER_APPROVAL_NOTIFICATION_SUCCESS;
                        
                    }else{
                        finalResultString = GlobalConstants.UNDERWRITER_APPROVAL_NOTIFICATION_FAILURE;
                    }
                    
                }else if(currentPreDOApproval[0].Approval_Status__c == GlobalConstants.SEND_BACK){
                    
                    if(notificationStatus == GlobalConstants.SUCCESS){
                        finalResultString = GlobalConstants.UNDERWRITER_SENDBACK_NOTIFICATION_SUCCESS;
                    }else{
                        finalResultString = GlobalConstants.UNDERWRITER_SENDBACK_NOTIFICATION_FAILURE;
                    }
                    
                }else{
                    finalResultString = GlobalCOnstants.APPLICATION_PENDING_FOR_APPROVAL+ currentPreDOApproval[0].Approver__r.Name;
                }
            }else if(stage == GlobalConstants.DO_ISSUANCE){
                     if(subStage == GlobalConstants.DO_ISSUED_SUB_STAGE){
                    finalResultString = GlobalConstants.DO_ISSUED_MESSAGE;
                     }else{
                    finalResultString = GlobalConstants.DO_ISSUANCE_IN_PROGRESS;
                     }
            }else{
                finalResultString = 'Loan Application\'s Current Stage is '+stage+ ' and Sub Stage is '+subStage+ '. No action Pending from SFDC.';
            }
        
        return finalResultString; 
        
    }
    /**
   * @description getApprovalData
   * @author Sayalee | 21/06/2025
   * @param approvalType
   * @param currentRecordId
   * @return List<Approval__c>
   **/
    public static List<Approval__c> getApprovalData(String approvalType, String currentRecordId){
        
        List<Approval__c> approvalList = [SELECT Id, Approval_Status__c , Approver__r.Name,Type__c,CreatedDate
                                          FROM Approval__c 
                                          WHERE Loan__c =: currentRecordId AND Type__c =: approvalType
                                          ORDER BY Createddate desc
                                          LIMIT 1];
        return approvalList;
    }
    
    /**
   * @description getCPCData
   * @author Sayalee | 21/06/2025
   * @param stage
   * @param subStage
   * @param currentRecordId
   * @return Map<String,String>
   **/
    public static Map<String,String> getCPCData(String stage, String subStage, String currentRecordId){
        
        Map<String,String> cpcData = new Map<String,String>();
        for(Case tempCase : [SELECT Id, Type, Status , Owner.Name,OwnerId
                             FROM Case 
                             WHERE Loan_Application__c =: currentRecordId 
                             AND Loan_Application_Stage__c =: stage
                             AND Loan_Application__r.Sub_Stage__c =: subStage
                             ORDER BY Createddate desc 
                            ]){   
                                if(!cpcData.keySet().contains(tempCase.Type)){
                                    cpcData.put(tempCase.Type,tempCase.Owner.Name);              
                                }          
                                
                            }
        
        
        return cpcData;
    }
    /**
   * @description getIntegrationChecklist
   * @author Sayalee | 21/06/2025
   * @param endpoint
   * @param cutOffTime
   * @param currentRecordId
   * @return List<Integration_Checklist__c>
   **/
    public static List<Integration_Checklist__c> getIntegrationChecklist(String currentRecordId,String endpoint,DateTime cutOffTime){
        
        List<Integration_Checklist__c> integrationChecklist = [SELECT Id,Http_Status_Code__c,Createddate 
                                                               FROM Integration_Checklist__c
                                                               WHERE Loan__c =: currentRecordId 
                                                               AND End_Point__c LIKE :('%' + endpoint + '%')
                                                               AND Createddate >=: cutOffTime
                                                               ORDER BY Createddate DESC];
        
        return integrationChecklist;
    }
    
    
  
}