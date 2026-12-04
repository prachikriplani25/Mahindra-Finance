/*******************************************************************************************
* @Name         TATCalculationHandler
* @author       Kavithanbabu
* @description  This class used as handler for TAT Calculation
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date             Story                  Description
*-------------------------------------------------------------------------------------------
*  1.0            Kavithanbabu         03/06/2025      UDBTEY-10949          Initial Creation                                                      
*******************************************************************************************/
public without sharing class TATCalculationHandler {
	/**
    * @description TAT Calculation Invocable method
    * @author Kavithanbabu | 03/06/2025 
    * @param inputVariables
    **/
    @InvocableMethod(label='TAT Calculation' description='We are invoking this function for TAT Calsulation')
    public static void tatCalculation(List<InputVariables> inputVariables){
        List<Loan_TAT__c> tatRecordList = new List<Loan_TAT__c>();
        List<Loan_TAT__c> tatRecordsInserted = new List<Loan_TAT__c>();
        Map<Id,List<Loan_TAT__c>> oppLoanTATMap = new Map<Id,List<Loan_TAT__c>>();
        List<Opportunity> loanApplicationList =  new List<Opportunity>();
        Set<Id> loanIdSet = new Set<Id>();
        BusinessHours samplerBH = [SELECT Id FROM BusinessHours WHERE Name = 'SamplerBusinessHours' WITH SYSTEM_MODE LIMIT 1];
        String fromStage, toStage;
        Datetime startDate;
        for(InputVariables invars : inputVariables){
            startDate = invars.startTime;
            fromStage = invars.oldOppRecord.FCU_Status__c;
            toStage = invars.newOppStage;
            if(invars.timeTakenBy == 'FCU Queue'){
                fromStage = 'Queue';
                toStage = 'Sampler Assignment';
                string recordtypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Vehicle_Loan').getRecordTypeId();
    			if( recordtypeId == invars.oldOppRecord.RecordTypeId){
                    // OpportunityFieldHistory recHistoryManager = [SELECT Id, CreatedDate FROM OpportunityFieldHistory 
                    //                                              WHERE Field='FCU_Manager__c' AND OpportunityId = :invars.oldOppRecord.Id 
                    //                                              WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1 ];
                    // startDate = recHistoryManager.CreatedDate;
                    List<OpportunityFieldHistory> recHistoryManager = [SELECT CreatedDate FROM OpportunityFieldHistory 
                                                             WHERE Field = 'FCU_Manager__c' AND OpportunityId = :invars.oldOppRecord.Id
                                                             WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1];
                    if (!recHistoryManager.isEmpty()) {
                        startDate = recHistoryManager[0].CreatedDate;
                    }
                }
            } else if(invars.timeTakenBy == 'FCU Sampler'){
                if (invars.oldOppRecord.FCU_Resubmission_Flag__c) {
                    startDate = invars.oldOppRecord.FCU_Resubmission_Date_Time__c;
                } else {
                    OpportunityFieldHistory recHistorySampler = [SELECT Id, CreatedDate FROM OpportunityFieldHistory 
                                                                 WHERE Field='FCU_Sampler__c' AND OpportunityId = :invars.oldOppRecord.Id 
                                                                 WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1 ];
                    startDate = recHistorySampler.CreatedDate;
                    fromStage = 'Sampler Assignment';
                }
            } else if(invars.timeTakenBy == 'FCU Vendor'){
                if (invars.oldOppRecord.FCU_Resubmission_Flag__c) {
                    startDate = invars.oldOppRecord.FCU_Resubmission_Date_Time__c;
                } else {
                    OpportunityFieldHistory recHistoryVendor = [SELECT Id, CreatedDate FROM OpportunityFieldHistory 
                                                                WHERE Field='FCU_Vendor__c' AND OpportunityId = :invars.oldOppRecord.Id 
                                                                WITH SYSTEM_MODE ORDER BY CreatedDate DESC LIMIT 1 ];
                    startDate = recHistoryVendor.CreatedDate;
                }
            }
            Decimal businessHoursDifferenceMinutes = 0;
            if(startDate != NULL && invars.endTime != NULL) {
                Long businessHoursDifferenceMilliseconds = BusinessHours.diff(samplerBH.Id, startDate, invars.endTime);
                businessHoursDifferenceMinutes = businessHoursDifferenceMilliseconds / 60000;
            }

            Loan_TAT__c tatRecord = new Loan_TAT__c (
                From__c = startDate,
                To__c = invars.endTime,
                Time_Taken_By__c = invars.timeTakenBy,
                Loan__c = invars.oldOppRecord.Id,
                From_Stage__c = fromStage,
                To_Stage__c = toStage,
                Duration_In_Business_Minutes__c = businessHoursDifferenceMinutes
            );
            tatRecordList.add(tatRecord);
            loanIdSet.add(invars.oldOppRecord.Id);
        }
        if(!tatRecordList.isEmpty()){
            INSERT as SYSTEM tatRecordList;
        }
        //Fetching the Loan TAT records by passing the Set of Loan Id
        tatRecordsInserted = getFCULoanTATRecords(loanIdSet);
        if(!tatRecordsInserted.isEmpty()){
            //Iterating the TAT records to create a map<Id,List<Loan_TAT__c> 
            for(Loan_TAT__c loanTATrec : tatRecordsInserted){
                if(!oppLoanTATMap.containskey(loanTATrec.Loan__c)){
                    oppLoanTATMap.put(loanTATrec.Loan__c,new List<Loan_TAT__c>());
                }
                oppLoanTATMap.get(loanTATrec.Loan__c).add(loanTATrec);
            }
            //Iterating the input variables and passing the Loan Id to oppLoanTATMap to get the TAT reocrds
            for(InputVariables invars : inputVariables){
                Opportunity opptoUpdate =new Opportunity();
                List<Loan_TAT__c> loanTATRecords = new List<Loan_TAT__c>();
                loanTATRecords = oppLoanTATMap.containsKey(invars.oldOppRecord.Id) ? oppLoanTATMap.get(invars.oldOppRecord.Id) : null;
                if(loanTATRecords != null || !loanTATRecords.isEmpty()){
                    Decimal sampledDuration = 0;
                    Decimal sampledBHDuration = 0;
                    Decimal screenedDuration = 0;
                    Decimal screenedBHDuration = 0;
                    for(Loan_TAT__c loanTAT : loanTATRecords){
                        if(loanTAT.Time_Taken_By__c =='FCU Queue' || loanTAT.Time_Taken_By__c == 'FCU Sampler'){
                            system.debug('TAT'+ loanTAT.Duration_in_Minutes__c);
                            screenedDuration = loanTAT.Duration_in_Minutes__c != null ? screenedDuration + loanTAT.Duration_in_Minutes__c : screenedDuration;
                            screenedBHDuration = loanTAT.Duration_In_Business_Minutes__c != null ? screenedBHDuration + loanTAT.Duration_In_Business_Minutes__c : screenedBHDuration;
                        }
                        else if(loanTAT.Time_Taken_By__c =='FCU Vendor' || loanTAT.Time_Taken_By__c =='FCU Manager' || loanTAT.Time_Taken_By__c =='FCU Approver'){
                            sampledDuration = loanTAT.Duration_in_Minutes__c != null ? sampledDuration + loanTAT.Duration_in_Minutes__c : sampledDuration;
                            sampledBHDuration = loanTAT.Duration_In_Business_Minutes__c != null ? sampledBHDuration + loanTAT.Duration_In_Business_Minutes__c : sampledBHDuration;
                        }
                    }
                    opptoUpdate.Id = invars.oldOppRecord.Id;
                    opptoUpdate.Screened_FCU_TAT_In_Mins__c = screenedDuration;
                    opptoUpdate.Screened_FCU_TAT_In_Mins_BH__c = screenedBHDuration;
                    opptoUpdate.Sampled_FCU_TAT_In_Mins__c  = sampledDuration;
                    opptoUpdate.Sampled_FCU_TAT_In_Mins_BH__c = sampledBHDuration;
                    loanApplicationList.add(opptoUpdate);
                    
                }
            }
            if(!loanApplicationList.isEmpty()){
                UPDATE as SYSTEM loanApplicationList;
            }
        }
    }
    /**
     * @description This method is uesd to get the Loan TAT recorda .
     * @author Krishna Chandra Talluri | 22-08-2025
     * @return List<Loan_TAT__c>
     * @param loanIdSet
     **/
    public Static List<Loan_TAT__c> getFCULoanTATRecords(Set<Id> loanIdSet){
        List<Loan_TAT__c>loanTATRecords =new List<Loan_TAT__c>();
        loanTATRecords =[SELECT Id,Loan__c, Time_Taken_By__c, Duration_In_Business_Minutes__c,
                          Duration_in_Minutes__c FROM Loan_TAT__c
                          WHERE Loan__c IN :loanIdSet];
        return loanTATRecords;  
    }
    
    public class InputVariables{
        
        @InvocableVariable(label='Prior Opportunity')
        public Opportunity oldOppRecord;
          
        @InvocableVariable(label='New Stage')
        public String newOppStage;
        
        @InvocableVariable(label='Start Time')
        public Datetime startTime;

        @InvocableVariable(label='End Time')
        public Datetime endTime;

        @InvocableVariable(label='Time Taken By' required=true)
        public String timeTakenBy;
    }
}