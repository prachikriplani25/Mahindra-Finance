/**
** @date          11/12/2023
** @description  
*/
public without sharing class LoanApplicationService {
	
    public static final string USED_CONTRACT_TYPE = 'Used';
    
    /**====================================================================================
    Method Name: generateOpportunityQuery
    Author Name: Yogesh Aidasani
    * @description  This method returns generated quary with all the fields of Opportunity object
    * @return String
    * ===========================================================================================
    */  
	public static String generateOpportunityQuery(){
        List<String> fields = Utility.getFields(Opportunity.SobjectType);
        fields.add('Branch__r.Branch_Code__c');
        fields.add('CreatedBy.Id');
        fields.add('Credit_Approver__r.SAP_ID__c');
        return 'SELECT '+ String.join(fields, ',');

    }
    
    /**====================================================================================
    Method Name: getLoanApplication
    Author Name: Yogesh Aidasani
    * @description  This method returns a list of Opportunity records
    * @param loanApplicationId
    * @return List<Opportunity>
    * ===========================================================================================
    */  
    public static List<Opportunity> getLoanApplication(Id loanApplicationId){
        String queryTemplate = '{0} '+
                               'FROM Opportunity WHERE Id = :loanApplicationId '+
                               'WITH SYSTEM_MODE';
        SYSTEM.debug(LoggingLevel.INFO,String.format(queryTemplate,new List<String>{generateOpportunityQuery()} ));
        return Database.query(String.format(queryTemplate,
                                            new List<String>{generateOpportunityQuery()}
                              ));
    }
    
    /**====================================================================================
    * @description  This method returns opportunity vertical and contract
    * @param loanApplicationId
    * @return List<Opportunity>
    * ===========================================================================================
    */ 
    public static Opportunity getOpportunity(Id loanApplicationId){
        List<Opportunity> oppList = [Select Id, Sector__c, Contract_Type__c,RecordType.DeveloperName 
                                     from Opportunity 
                                     Where id =: loanApplicationId
                                     WITH SYSTEM_MODE];
        if(!oppList.isEmpty()){
            return oppList[0];
        }
        return null;
    }
    /**
     * @description Checks if RCU Continuation has ended based on the latest Opportunity Field History.
     *              Optimized for a single record input. PMD compliant. MT-17947 Neha
     * @param loanApplicationIds List containing exactly 1 Opportunity Id from Flow.
     * @return List<Boolean> True if (Withdrawn Date + Continuation Days <= Today), else False.
     */
    @InvocableMethod(label='Check RCU Continuation Ended' description='Returns True if Continuation Date <= Today')
    public static List<Boolean> checkRcuContinuationEndDate(List<Id> loanApplicationIds) {
        Boolean isEnded = false;
        
        if (loanApplicationIds == null || loanApplicationIds.isEmpty()) return new List<Boolean>{isEnded};

        Integer daysToAdd = String.isNotBlank(System.Label.RCU_Continuation_Days) ? Integer.valueOf(System.Label.RCU_Continuation_Days.trim()) : 0;
        for (OpportunityFieldHistory history : [
            SELECT NewValue, CreatedDate FROM OpportunityFieldHistory 
            WHERE OpportunityId = :loanApplicationIds[0] 
            AND Field = 'StageName'
            WITH SECURITY_ENFORCED ORDER BY CreatedDate DESC LIMIT 1
        ]) {
            if (String.valueOf(history.NewValue) == GlobalConstants.WITHDRAWN) {
                isEnded = history.CreatedDate.addDays(daysToAdd) <= System.now();
            }
            break; 
        }
        return new List<Boolean>{isEnded};
    }
    /**
     * @description Wrapper method for LWC to check if the RCU Continuation end date has passed. 
     *              Calls the invocable method logic. Added for MT-17947.
     * @param loanApplicationId The Id of the Loan Application (Opportunity) to check.
     * @return Boolean Returns true if the RCU continuation date has passed, false otherwise.
     */
    @AuraEnabled(cacheable=true)
    public static Boolean checkRcuContinuationEndDateForLwc(Id loanApplicationId) {
        if (loanApplicationId == null) {
            return false;
        }
        return checkRcuContinuationEndDate(new List<Id>{loanApplicationId})[0];
    }
}