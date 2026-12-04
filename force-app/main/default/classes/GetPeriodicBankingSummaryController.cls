public class GetPeriodicBankingSummaryController {
    
     /**
     * @description Static method to parse the raw JSON and return the flattened wrapper.
     */
    public static FinancialDataSummary parse(String jsonBody) {
        FinancialDataSummary summary = new FinancialDataSummary();
        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
        
        // --- 1. Extraction from "account" Array ---
        List<Object> accountList = (List<Object>) root.get('account');
        if (accountList != null && !accountList.isEmpty()) {
            Map<String, Object> acc = (Map<String, Object>) accountList[0];
            summary.fipName = (String) acc.get('fipName');
            summary.accountType = (String) acc.get('accountType');
            summary.maskedAccountNumber = (String) acc.get('maskedAccountNumber');
            
            // Navigate to Profile for Name
            Map<String, Object> dataNode = (Map<String, Object>) acc.get('data');
            Map<String, Object> profile = (Map<String, Object>) dataNode.get('Profile');
            Map<String, Object> holders = (Map<String, Object>) profile.get('Holders');
            Map<String, Object> holder = (Map<String, Object>) holders.get('Holder');
            summary.name = (String) holder.get('name');
            
            // Navigate to Summary for Current Balance
            Map<String, Object> summaryNode = (Map<String, Object>) dataNode.get('Summary');
            summary.totalAmount = (Decimal) summaryNode.get('currentBalance');
        }
        
        // --- 2. Extraction from "analytics" Object ---
        Map<String, Object> analytics = (Map<String, Object>) root.get('analytics');
        if (analytics != null) {
            // Overall Analysis
            Map<String, Object> overall = (Map<String, Object>) analytics.get('overallAnalysis');
            summary.totalNoOfCredits = (Integer) overall.get('totalNoofNetCreditTransactions');
            summary.totalCreditAmount = (Decimal) overall.get('totalNetCreditTransactionAmount');
            summary.totalNoOfDebits = (Integer) overall.get('totalNoofNetDebitTransactions');
            summary.avgEodBalance = (Decimal) overall.get('avgEodBalance');
            
            // Bounce Analysis
            Map<String, Object> bounce = (Map<String, Object>) analytics.get('bounceAnalysis');
            summary.totalIWBounceTxns = (Integer) bounce.get('totalInwardBounceTxns');
            summary.totalOWBounceTxns = (Integer) bounce.get('totalOutwardBounceTxns');
            
            // EMI Analytics
            Map<String, Object> emi = (Map<String, Object>) analytics.get('overallEmiAnalytics');
            summary.totalEmiBounceTxn = (Integer) emi.get('totalEmiBounceCount');
            
            // --- 3. Last 6 Months Calculation ---
            List<Object> monthlyValues = (List<Object>) overall.get('monthlyValuesAverage');
            summary.totalCreditAmountLast6Months = 0;
            summary.totalDebitAmountLast6Months = 0;
            
            if (monthlyValues != null && !monthlyValues.isEmpty()) {
                // Iterate backwards to get the most recent 6 months
                Integer count = 0;
                for (Integer i = monthlyValues.size() - 1; i >= 0 && count < 6; i--) {
                    Map<String, Object> month = (Map<String, Object>) monthlyValues[i];
                    summary.totalCreditAmountLast6Months += (Decimal) month.get('totalCreditAmount');
                    summary.totalDebitAmountLast6Months += (Decimal) month.get('totalDebitAmount');
                    count++;
                }
            }
        }
        
        return summary;
    }
    
    /**
     * @description Wrapper class to store specific Financial Analysis data from AA JSON.
     * Optimized for Salesforce Education Cloud / OmniStudio integration.
     */
    public class FinancialDataSummary {
        
        // Identity & Account Info
        @AuraEnabled public String fipName;
        @AuraEnabled public String name;
        @AuraEnabled public String accountType;
        @AuraEnabled public String maskedAccountNumber;
        
        // Transaction Volumes (Overall)
        @AuraEnabled public Integer totalNoOfCredits;
        @AuraEnabled public Decimal totalCreditAmount; // Amt of Credit (In Rs)
        @AuraEnabled public Integer totalNoOfDebits;
        
        // 6-Month Rolling Data
        @AuraEnabled public Decimal totalCreditAmountLast6Months;
        @AuraEnabled public Decimal totalDebitAmountLast6Months;
        
        // Bounce & Risk Metrics
        @AuraEnabled public Integer totalIWBounceTxns;
        @AuraEnabled public Integer totalOWBounceTxns;
        @AuraEnabled public Integer totalEmiBounceTxn;
        
        // Balance Metrics
        @AuraEnabled public Decimal avgEodBalance;
        @AuraEnabled public Decimal totalAmount; // currentBalance 
    }
}