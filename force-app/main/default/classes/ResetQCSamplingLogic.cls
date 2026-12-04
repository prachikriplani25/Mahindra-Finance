/**========================================================================================
** @author        Kavithanbabu
** @date          25/03/2024
** @description   Batch class to reset the planned Percentage and cut off counter for QC.
** Test class : 
===========================================================================================*/

public without sharing class ResetQCSamplingLogic implements Schedulable,Database.Batchable<sObject> {
        
    /**
     * @description start method
     * @param bc batchablecontext
     * @return query locator
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Get TVR_Sampling_Logic__c custom setting records for 'QC' Sampling_Type__c
        String query = 'SELECT Id, Planned_Percentage__c, Sampling_Type__c , Cut_Off_Counter__c, Default_Values__c, Current_Counter__c FROM TVR_Sampling_Logic__c where Sampling_Type__c !=\'' + GlobalConstants.Sampling_Type_CPC + '\''; 
        return Database.getQueryLocator(query); 
    }
    
    /**
     * @description execute method
     * @param bc batchablecontext
     * @param scope list of sobject
     */
    public void execute(Database.BatchableContext bc, List<TVR_Sampling_Logic__c> samplingLogicList) {
        // process each batch of records default size is 200
		try {
            for(TVR_Sampling_Logic__c samplingLogic : samplingLogicList) {
                String defValues = samplingLogic.Default_Values__c;
                if(String.isNotBlank(defValues) && defValues.contains(',')){
                    List<String> listDefValues = defValues.split(',');
                    // Update the default Values
                	samplingLogic.Cut_Off_Counter__c = Decimal.ValueOf(listDefValues[0]);
                    samplingLogic.Planned_Percentage__c = Decimal.ValueOf(listDefValues[1]);
                } else if (samplingLogic.Sampling_Type__c == 'QC_ALL' && String.isNotBlank(defValues)){
                    samplingLogic.Current_Counter__c = Decimal.ValueOf(defValues);
                }
            }
		    // Update the Account Record
            update samplingLogicList;
            
       	} catch(Exception e) {
            System.debug(e);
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
        ResetQCSamplingLogic batch = new ResetQCSamplingLogic(); 
        database.executebatch(batch);
    }
}