/**
 * @description       : Provides without sharing context to the user
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 18-06-2026
 * @last modified by  : Deepesh Bansal
**/
public without sharing class WithoutSharingService {
    public static void updateBureauResponseMetrics(Id recordId, String jsonPayload) {
        if (recordId == null || recordId.getSObjectType() != Bureau_Response__c.SObjectType) {
            return;
        }

        ConsumerCreditDataController.BureauMetrics metrics = ConsumerCreditDataController.deriveBureauMetrics(jsonPayload, Date.today());
        
        //PL-2057 - to calculate the values in real-time | Query the existing record to compare current values against new values
        Bureau_Response__c existingRecord = [
            SELECT Max_Loan_AMT_In_PL_Live_Loan_12_MT__c, Peak_DPD_Past_6_Month_Days__c,
                Peak_DPD_Past_12_Month_Days__c, Peak_DPD_Past_24_Months_Days__c,
                PL_Live_Loans_Availed_In_Last_12_Months__c, PL_Live_Loans_Availed_In_Last_90_Days__c,
                Bureau_Generation_Date__c, Max_Loan_AMT_In_PL_Live_Loan_90_Days__c
            FROM Bureau_Response__c
            WHERE Id = :recordId WITH SYSTEM_MODE
            LIMIT 1
        ];

        //PL-2057 | Check if any of the metric values have changed
        Boolean hasChanged = 
            existingRecord.Max_Loan_AMT_In_PL_Live_Loan_12_MT__c != metrics.maxLoanAmountInPlLiveLoan12Months ||
            existingRecord.Peak_DPD_Past_6_Month_Days__c != metrics.peakDpdPast6MonthsDays ||
            existingRecord.Peak_DPD_Past_12_Month_Days__c != metrics.peakDpdPast12MonthsDays ||
            existingRecord.Peak_DPD_Past_24_Months_Days__c != metrics.peakDpdPast24MonthsDays ||
            existingRecord.PL_Live_Loans_Availed_In_Last_12_Months__c != metrics.plLiveLoansAvailedInLast12Months ||
            existingRecord.PL_Live_Loans_Availed_In_Last_90_Days__c != metrics.plLiveLoansAvailedInLast90Days ||
            existingRecord.Bureau_Generation_Date__c != metrics.bureauGenerationDate ||
            existingRecord.Max_Loan_AMT_In_PL_Live_Loan_90_Days__c != metrics.maxLoanAmountInPlLiveLoan90Days;

        //PL-2057 | If nothing changed, exit early without updating
        if (!hasChanged) {
            return;
        }

        Bureau_Response__c bureauResponse = new Bureau_Response__c(
            Id = recordId,
            Max_Loan_AMT_In_PL_Live_Loan_12_MT__c = metrics.maxLoanAmountInPlLiveLoan12Months,
            Peak_DPD_Past_6_Month_Days__c = metrics.peakDpdPast6MonthsDays,
            Peak_DPD_Past_12_Month_Days__c = metrics.peakDpdPast12MonthsDays,
            Peak_DPD_Past_24_Months_Days__c = metrics.peakDpdPast24MonthsDays,
            PL_Live_Loans_Availed_In_Last_12_Months__c = metrics.plLiveLoansAvailedInLast12Months,
            PL_Live_Loans_Availed_In_Last_90_Days__c = metrics.plLiveLoansAvailedInLast90Days,
            Bureau_Generation_Date__c = metrics.bureauGenerationDate,
            Max_Loan_AMT_In_PL_Live_Loan_90_Days__c = metrics.maxLoanAmountInPlLiveLoan90Days
        );
        update as system bureauResponse; 
    }

    /**
     * @description Queries the Opportunity with required fields for Posidex API.
     * @param applicationId Opportunity (Loan Application) Id
     * @return      Opportunity record or null if not found
     */
    public static List<Opportunity> getOpportunityDetails(List<String> applicationIds) {
        List<String> fields = Utility.getFields(Opportunity.SobjectType);
        string query = 'SELECT '+ String.join(fields, ',') + ' FROM Opportunity WHERE Application_Id__c IN :applicationIds WITH SYSTEM_MODE';
        List<Opportunity> opps = Database.query(query);
        return opps;
    }
}