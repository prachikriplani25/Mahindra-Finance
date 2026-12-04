/**
** @author        Krishna Chandra Talluri
** @date          24/11/2025
** @description   PopulateCreditUnderWriterStatusHandler
** Modification Log:
** Test class     PopulateCreditUnderWriterStatusHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               		Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Taluri      24/11/2025                      Initial Version
**
*/
public without sharing class PopulateCreditUnderWriterStatusHandler {
   
    /*******************************************************************************************************
    * @description Invocable method to be called from Flow
    * @param requests List of FlowRequest containing loan IDs and Approval Comments
    */
    @InvocableMethod(label='Populate Credit UnderWriter Status' 
                     description='Updates Credit Status on Opportunity based on Loan Approval Comments'
                     category='Loan Approval')
    public static void populateCreditStatusFromFlow(List<FlowRequest> requests){
        Set<String> loanIdSet = new Set<String>();
        Map<String, Id> loanIdToCurrentCommentIdMap = new Map<String, Id>();

        // Collect all unique loan IDs and map to current comment ID from the requests
        for(FlowRequest request : requests){
            if(String.isNotBlank(request.loanId)){
                loanIdSet.add(request.loanId);
                // Assuming one request per loan, or taking the latest if multiple for some reason
                if(request.loanApprovalComments != null){
                    loanIdToCurrentCommentIdMap.put(request.loanId, request.loanApprovalComments.Id);
                }
            }
        }
        
        // Call the main method if we have valid loan IDs
        if(!loanIdSet.isEmpty()){
            List<String> loanIdList = new List<String>(loanIdSet);
            PopulateCreditUnderWriterStatusHandler handler = new PopulateCreditUnderWriterStatusHandler();
            handler.getCreditUnderWriterStatus(loanIdList, loanIdToCurrentCommentIdMap);
        }
    }
    
    /**
    * @description Wrapper class for invocable method input
    */
    public class FlowRequest{
        @InvocableVariable(label='Loan ID' description='The Opportunity (Loan) ID' required=true)
        public String loanId;
        
        @InvocableVariable(label='Loan Approval Comments' description='The Loan Approval Comments' required=true)
        public Loan_Approval_Comments__c loanApprovalComments;
    }
    
  	/*******************************************************************************************************
    * @description method to update the Credit Status from the Loan id list
    * @param  loanIdList
    * @param  loanCurrentCommentMap Map of LoanId to Current Approval Comment Id
    */
    public void getCreditUnderWriterStatus(List<String> loanIdList, Map<String, Id> loanCurrentCommentMap){
        List<Opportunity> loanApplicationList = new List<Opportunity>();
        List<Loan_Approval_Comments__c> approvalCmntsList = new List<Loan_Approval_Comments__c>();
        approvalCmntsList = getapprovalCommentRecords(loanIdList);
        
        if(approvalCmntsList!= null && approvalCmntsList.size()>0){
            loanApplicationList = getCreditStatus(approvalCmntsList, loanCurrentCommentMap);
        }
        else{
            // If no history found, we can't process history-based logic, but might need to handle empty list gracefully
            // Throwing exception as per original design if really needed
             throw new GenericException('Not able to find approval history records', true);
        }
        
        if(loanApplicationList != null && loanApplicationList.size()>0){
            Update loanApplicationList;
        }
    }
    
    /*******************************************************************************************************
    * @description method to fetch the loan approval comments record by loan application Id list
    * @param  loanIdList
    * @return List<Loan_Approval_Comments__c>
    */
    public List<Loan_Approval_Comments__c> getapprovalCommentRecords(List<String> loanIdList){
        List<Loan_Approval_Comments__c> apprvlCommentRecords = new List<Loan_Approval_Comments__c>();
        // Added Approval__r.Approval_Status__c to query as it's needed for logic
        apprvlCommentRecords = [SELECT Id, Action__c, Comments__c, Loan__c, Loan__r.Application_Id__c,
                                From_User__r.Name, From_User__r.UserRole.Name, CreatedDate, 
                                From_User_Level__c, Approval__r.Approval_Status__c, Loan__r.Credit_Status__c
                                FROM Loan_Approval_Comments__c 
                                WHERE Loan__c IN : loanIdList WITH SYSTEM_MODE ORDER BY CreatedDate DESC];
        return apprvlCommentRecords;
    }
    
    /*******************************************************************************************************
    * @description method returns the list of opportunities which need to be updated
    * @param  approvalCommentsList
    * @param  loanCurrentCommentMap
    * @return List<Opportunity>
    */
    public List<Opportunity> getCreditStatus(List<Loan_Approval_Comments__c> approvalCommentsList, Map<String, Id> loanCurrentCommentMap){
        Map<String, List<Loan_Approval_Comments__c>> loanIdWithApprvlCmntMap = new Map<String, List<Loan_Approval_Comments__c>>();
        List<Opportunity> oppToUpdateList = new List<Opportunity>();
        
        // Group comments by Loan ID
        for(Loan_Approval_Comments__c approvalCmnt : approvalCommentsList){
            if(!loanIdWithApprvlCmntMap.containsKey(approvalCmnt.Loan__c)){
                loanIdWithApprvlCmntMap.put(approvalCmnt.Loan__c, new List<Loan_Approval_Comments__c>());
            }
            loanIdWithApprvlCmntMap.get(approvalCmnt.Loan__c).add(approvalCmnt);
        }
        
        for(String loanId : loanIdWithApprvlCmntMap.keySet()){
            Id currentCommentId = loanCurrentCommentMap.containsKey(loanId) ? loanCurrentCommentMap.get(loanId) : null;
            String creditStatus = getLoanCreditStatus(loanIdWithApprvlCmntMap.get(loanId), currentCommentId);
            
            if(creditStatus != null){
                Opportunity opp = new Opportunity(Id = loanId, Credit_Status__c = creditStatus);
                oppToUpdateList.add(opp);
            }                                     
        }
        return oppToUpdateList;
    }
    
    /*******************************************************************************************************
    * @description method used to validate and return the credit status
    * @param  approvalCommentsList
    * @param  currentCommentId Logic depends on the specific record that triggered the flow
    * @return String
    */
    public String getLoanCreditStatus(List<Loan_Approval_Comments__c> approvalCommentsList, Id currentCommentId){
        String creditStatus = null;
        if(approvalCommentsList == null || approvalCommentsList.isEmpty()){
            return null;
        }
        
        Loan_Approval_Comments__c currentComment = null;
        
        // Find the current comment object from the list to get all queried fields
        if(currentCommentId != null){
            for(Loan_Approval_Comments__c cmnt : approvalCommentsList){
                if(cmnt.Id == currentCommentId){
                    currentComment = cmnt;
                    break;
                }
            }
        }
        
        // Fallback: if currentCommentId not found or null, take the latest (0 index)
        if(currentComment == null && !approvalCommentsList.isEmpty()){
            currentComment = approvalCommentsList[0];
        }
        
        if(currentComment == null) return null;

        String action = currentComment.Action__c;
        String approvalStatus = currentComment.Approval__r.Approval_Status__c;
        String loanCreditStatus = currentComment.Loan__r.Credit_Status__c;
        String userLevel = currentComment.From_User_Level__c;
        system.debug('Loan Credit Status: ' + currentComment.Loan__r.Credit_Status__c);
        system.debug('Loan Approval Status: ' + currentComment.Approval__r.Approval_Status__c);
         system.debug('Loan Approval Status: ' + action);

        String creditLevels = GlobalConstants.CREDIT_USER_LEVELS; // 'C1,C2,C3,C4,C5,C6,C7'
        List<String> creditLevelList = String.isNotBlank(creditLevels) ? creditLevels.split(',') : new List<String>();

        // Logic Implementation
        
        // 1. Send Back -> 'Q'
        if(loanCreditStatus != 'A' && action == GlobalConstants.SEND_BACK_ACTION){
            system.debug('in send back: ' + action);

            creditStatus = 'Q';
        }
        // 2. Approve Actions
        else if(loanCreditStatus != 'A' && action == GlobalConstants.APPROVED){
            system.debug('in approve: ' + action);            
            // "Approved by L1" (Sales L1) AND Credit Status is Blank -> 'F'
            if(approvalStatus == GlobalConstants.APPROVED_SALES_L1 && String.isBlank(loanCreditStatus)){
                creditStatus = 'F';
            }
            // "Approved by Superior Credit Head" -> 'A'
            else if(approvalStatus == GlobalConstants.APPROVED_SUPERIOR_CREDIT){
                creditStatus = 'A';
            }
            // Special C1 Logic: Check for higher-level (C2..C7) Send Backs
            else if(userLevel == 'C1' && creditLevelList.contains(userLevel)){ 
                Boolean hasHigherExcalationSendBack = false;
                
                // Check history for "Send Back" from level > C1
                // Levels relative to C1: C2, C3, C4, C5, C6, C7
                Set<String> higherLevels = new Set<String>{'C2','C3','C4','C5','C6','C7'};
                
                for(Loan_Approval_Comments__c histComment : approvalCommentsList){
                    if(histComment.Action__c == GlobalConstants.SEND_BACK_ACTION && 
                       String.isNotBlank(histComment.From_User_Level__c) && 
                       higherLevels.contains(histComment.From_User_Level__c)){
                        hasHigherExcalationSendBack = true;
                        break;
                    }
                }
                
                if(hasHigherExcalationSendBack){
                    creditStatus = 'Q';
                } else {
                    creditStatus = 'F';
                }
            }
            
            system.debug('creditStatus: ' + creditStatus);
        }
        
        return creditStatus;
    }
}