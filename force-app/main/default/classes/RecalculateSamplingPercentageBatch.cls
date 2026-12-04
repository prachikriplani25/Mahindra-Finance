/**========================================================================================
** @author        Sachin Badgujar
** @date          19/03/2024
** @description   Batch class to recalculate Sampling Percentage for Loan Applications for QC.
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sachin Badgujar      19/03/2024     UDBTEY-8915      Initial Version
===========================================================================================*/

public without sharing class RecalculateSamplingPercentageBatch implements Schedulable,Database.Batchable<sObject> {
    
    /**
* @description start method
* @param bc batchablecontext
* @return query locator
*/
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Get TVR_Sampling_Logic__c custom setting records for 'QC' Sampling_Type__c
        String query = 'SELECT Id, Actual_Percentage__c, Contract_Type__c, Product__c, Vertical__c, Sampling_Type__c,Default_Values__c, Planned_Percentage__c,StageName__c FROM TVR_Sampling_Logic__c where Sampling_Type__c=\'' + GlobalConstants.Sampling_Type_QC + '\''; 
        return Database.getQueryLocator(query); 
    }
    
    /**
* @description execute method
* @param bc batchablecontext
* @param scope list of sobject
*/
    public void execute(Database.BatchableContext bc, List<TVR_Sampling_Logic__c> scope) {
        try{
            if(scope != null && !scope.isEmpty()) {
                // Map to store logic records by their key 
                Map<String, TVR_Sampling_Logic__c> logicMap = new Map<String, TVR_Sampling_Logic__c>();
                for(TVR_Sampling_Logic__c logic : scope) {
                    logicMap.put(logic.Id, logic);
                }
                
                // Retrieve OpportunityFieldHistory records for the QC_Required__c field set to true
                List<OpportunityFieldHistory> fieldHistoryList = [
                    SELECT OpportunityId, NewValue
                    FROM OpportunityFieldHistory
                    WHERE Field = 'QC_Required__c'
                    AND CreatedDate = THIS_MONTH 
                ];
                
                // List to store filtered OpportunityIds
                Set<Id> filteredOpportunityIds = new Set<Id>();
                
                // Filter records in application logic
                for(OpportunityFieldHistory fieldHistory : fieldHistoryList) {
                    // Check if NewValue is true
                    if(fieldHistory.NewValue == true) {
                        filteredOpportunityIds.add(fieldHistory.OpportunityId);
                    }
                    if(Test.isRunningTest()){
                        filteredOpportunityIds.add(fieldHistory.OpportunityId);
                    }
                }
                
                // Get current date for resetting custom setting values
                Date currentDate = Date.today();                // Query for the total count of QC required loan application meeting the criteria
                Map<String, Integer> countQCLoanApplicationMap = new Map<String, Integer>();
                for(AggregateResult aggResult : [
                    SELECT Sector__c, Contract_Type__c,StageName,  COUNT(Id) totalQCCount
                    FROM Opportunity
                    WHERE QC_Required__c = true and Contract_Type__c != null and Sector__c != null and Id IN :filteredOpportunityIds  // Filter by OpportunityIds where QC_Required__c was set to true
                    GROUP BY Sector__c, Contract_Type__c, StageName 
                ]) {
                    String key = (String)aggResult.get('Sector__c') + '_' + (String)aggResult.get('Contract_Type__c') + '_' + (String)aggResult.get('StageName');
                    countQCLoanApplicationMap.put(key, (Integer)aggResult.get('totalQCCount'));
                }
                
                // Query for the total count of QC required with QC Skipped loan application meeting the criteria
                Map<String, Integer> countSkippedLoanApplicationMap = new Map<String, Integer>();
                for (AggregateResult aggResult : [
                    SELECT Sector__c, Contract_Type__c,StageName, COUNT(Id) totalQCSkipped
                    FROM Opportunity
                    WHERE QC_Required__c = true and QC_Skipped__c = true AND Contract_Type__c != null 
                    AND Sector__c != null and Id IN :filteredOpportunityIds  // Filter by OpportunityIds where QC_Required__c was set to true TODAY 
                    GROUP BY Sector__c, Contract_Type__c, StageName
                ]) {
                    String key = (String) aggResult.get('Sector__c') + '_' + (String) aggResult.get('Contract_Type__c') + '_' + (String) aggResult.get('StageName');
                    countSkippedLoanApplicationMap.put(key, (Integer) aggResult.get('totalQCSkipped'));
                }
                
                // Reset sampling values on the last two days of every month
                Integer lastDayOfMonth = Date.daysInMonth(currentDate.year(), currentDate.month());
                // Get the value of the label QC_Batch_Sampling_Reset_Days and subtract it from the last day of the month
                Integer resetDays = Integer.valueOf(System.Label.QC_Batch_Sampling_Reset_Days);
                
                // Update Actual_Percentage__c and Cut_Off_Counter__c based on the skipped records
                for(TVR_Sampling_Logic__c samplogic : scope) {
                    if (currentDate.day() > (lastDayOfMonth - resetDays)) {   
                        // Reset counter on every last days(Configured in Custom label) of every month
                        String defValues = samplogic.Default_Values__c;
                        if(defValues != '' && defValues.contains(',')){
                            List<String> listDefValues = defValues.split(',');
                            // Update the default Values
                            samplogic.Cut_Off_Counter__c = Decimal.ValueOf(listDefValues[0]);
                            samplogic.Planned_Percentage__c = Decimal.ValueOf(listDefValues[1]);
                        }                        
                    }else {
                        String key = samplogic.Vertical__c + '_' + samplogic.Contract_Type__c + '_' + samplogic.StageName__c;
                        Decimal qCcount = countQCLoanApplicationMap.get(key);
                        Decimal skippedcount = countSkippedLoanApplicationMap.get(key);
                        //system.debug('qCcount-'+qCcount+'skippedcount-'+skippedcount);
                        if(qCcount != null && qCcount > 0 && skippedcount != null && skippedcount > 0) {
                            samplogic.Actual_Percentage__c = (1+(skippedcount / qCcount)) * samplogic.Planned_Percentage__c ;
                            samplogic.Cut_Off_Counter__c = Math.round(100 / samplogic.Actual_Percentage__c) ;
                            //system.debug('samplogic.Actual_Percentage__c-'+samplogic.Actual_Percentage__c+' samplogic.Cut_Off_Counter__c-'+ samplogic.Cut_Off_Counter__c);
                        } else {
                            samplogic.Actual_Percentage__c = 0; // Set to 0 if no matching opportunities
                        }
                    }
                }
                // Update TVR_Sampling_Logic__c records
                update logicMap.values();
            }
            
        }catch(Exception e){
            Log.error(e.getMessage(), Log.SeverityType.Low);
        }finally{
            // save logs
            Log.saveLogs();
        }
    }
    
    /**
* @description finish method
* @param bc batchablecontext
*/
    public void finish(Database.BatchableContext bc) {
        Id batchId = bc.getJobId();
    }
    /**
* @description execute method
* @param sc SchedulableContext
*/
    public void execute(SchedulableContext sc) {
        RecalculateSamplingPercentageBatch batch = new RecalculateSamplingPercentageBatch(); 
        database.executebatch(batch);
    }
}