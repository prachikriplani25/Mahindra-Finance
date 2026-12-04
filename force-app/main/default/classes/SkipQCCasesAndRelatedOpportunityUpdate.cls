/**
** @author        Sayalee Kulkarni
** @date          27/06/2023
** @description   This class is used to ma
** Test class : OpportunitySLACalculatorBatchTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul           25/05/2023          UDBTEY-1894      added logic to calculate business hours
**/
public class SkipQCCasesAndRelatedOpportunityUpdate implements Database.Batchable<SObject>, Database.Stateful {
    
    // Count variables
    Integer caseCount = 0;
    Integer opportunityCount = 0;
    
    /**
    * @description start method to get the records
    * @param context
    * @return Database.QueryLocator
    */
    public Database.QueryLocator start(Database.BatchableContext context) {
        
       
        // Query the Opportunities that need SLA calculation
        String query = 'SELECT Id, Loan_Application__c, Status FROM Case where Type = \''+GlobalConstants.QUALITY_CONTROL_CASE_TYPE+'\' and Status NOT IN (\''+GlobalConstants.SKIPPED+'\', \''+GlobalConstants.COMPLETED+'\', \''+GlobalConstants.SENT_BACK+'\') and Loan_Application__r.StageName IN (\''+GlobalConstants.STAGE_PRE_DO+'\', \''+GlobalConstants.STAGE_POST_SANCTION+'\') WITH SYSTEM_MODE';
        return Database.getQueryLocator(query);

    }
      
     /**
    * @description execute method to process the records
    * @param context
    * @param opportunityList
    */
    public void execute(Database.BatchableContext context, List<Case> pendingQCCases) {
        
        List<Opportunity> loanAppsToBeUpdated = new List<Opportunity>();
        if(pendingQCCases.size() > 0){
            for(Case pendingCase: pendingQCCases){
                caseCount++;
                Opportunity loanApp = new Opportunity();
                loanApp.Id =  pendingCase.Loan_Application__c;
                loanApp.QC_Skipped__c =  true;
                loanApp.QC_Status__c =  GlobalConstants.QC_SKIPPED;
                loanApp.ByPassValidationRule__c = true;
                loanApp.Sub_Stage__c =  GlobalConstants.STAGE_CPC_VERIFICATION;
                loanApp.QC_Skipped_Reason__c = GlobalCOnstants.FORCED_LOGOUT;
                opportunityCount++;
                loanAppsToBeUpdated.add(loanApp);
                pendingCase.Status = GlobalConstants.SKIPPED;
            }
        }
        
        update as system loanAppsToBeUpdated;
        update as system pendingQCCases;
        
        for(Opportunity loanApp: loanAppsToBeUpdated){
            loanApp.ByPassValidationRule__c = false;
        }
        update as system loanAppsToBeUpdated;
    }
    
        /**
    * @description finish method
    * @param context
    */
    public void finish(Database.BatchableContext context) {
        // Do any post-processing or cleanup tasks
        System.debug(LoggingLevel.INFO,'Number of Cases Updated by Batch : '+ caseCount);
        System.debug(LoggingLevel.INFO,'Number of Opportunity by Batch : '+ opportunityCount);
    }

}