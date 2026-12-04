/*******************************************************************************************
    * @Name         CaseTriggerHandler
    * @author       Abdul Hussain
    * @description  This class used as handler for CaseTrigger
    *******************************************************************************************/
    /* MODIFICATION LOG
    * Version          Developer            Date             Story                  Description
    *-------------------------------------------------------------------------------------------
    *  1.0          Abdul Hussain         01/12/2023      UDBTEY-4773                Initial Creation                                                      
    *******************************************************************************************/
    public with sharing class CaseTriggerHandler extends TriggerHandler {
        public static final String CPC_ACTIVITY_RECORD_TYPE_LABEL = GlobalConstants.CPC_ACTIVITY_RECORD_TYPE_LABEL;
        public static final String QC_ACTIVITY_RECORD_TYPE_LABEL = GlobalConstants.QC_ACTIVITY_RECORD_TYPE_LABEL;

        public override void beforeInsert() {
            List<sObject> newRecordListQC = this.getBusinessUnitNewList(QC_ACTIVITY_RECORD_TYPE_LABEL);
            List<sObject> newRecordList = this.getBusinessUnitNewList(CPC_ACTIVITY_RECORD_TYPE_LABEL);
            if (newRecordListQC.size() > 0){
                CaseQueueAssignmentHandler.qcAssignCaseQueue(newRecordListQC);
            }
            List<sObject> eliglibleRecordList = getEligibleCases(newRecordList, 'INSERT');
            if (newRecordList.size() > 0){
                CasePriorityCalculationHelper.populateCasePriority(newRecordList);
                CaseQueueAssignmentHandler.assignCaseQueue(eliglibleRecordList);
            }
        }

        public override void beforeUpdate() {
            List<sObject> newRecordList = this.getBusinessUnitNewList(CPC_ACTIVITY_RECORD_TYPE_LABEL);
            List<sObject> eliglibleRecordList = getEligibleCases(newRecordList, 'UPDATE');
            if (eliglibleRecordList.size() > 0){
                CasePriorityCalculationHelper.populateCasePriority(eliglibleRecordList);
                CaseQueueAssignmentHandler.assignCaseQueue(eliglibleRecordList);
            }
        }

        public List<Case> getEligibleCases(List<Case> caseList, String triggerEvent){
            List<String> aiPostSanctionEnabledBREs = App_Constants__mdt.getInstance('AI_Enabled_BREs').Value__c.split(',');
            List<String> aiPostSanctionEnabledVerticals = App_Constants__mdt.getInstance('AI_Enabled_Verticals').Value__c.split(',');
            List<String> aiPreDoEnabledBREs = App_Constants__mdt.getInstance('AI_PreDo_Enabled_BREs').Value__c.split(',');
            List<String> aiPreDoEnabledVerticals = App_Constants__mdt.getInstance('AI_PreDo_Enabled_Verticals').Value__c.split(',');
            App_Constants__mdt aiEnabledPS = App_Constants__mdt.getInstance('AI_Enabled_for_CPC_Cases');
            App_Constants__mdt aiEnabledPredo = App_Constants__mdt.getInstance('AI_Enabled_for_Predo_CPC_Cases');
            SET<String> listLoanApps = new SET<String>();
            List<String> caseStatusList = new List<String>{GlobalConstants.IN_QUEUE};
            List<String> casePSTypeList = new List<String>{GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE,GlobalConstants.DEDUPE_CASE_TYPE};
            List<String> casePreDoTypeList = new List<String>{GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE,GlobalConstants.TVR_CASE_TYPE,GlobalConstants.DISBURSEMENT_CASE_TYPE};
            Map<Id, Opportunity> loanMap;
            Boolean psAIEnabled = false;
            Boolean predoAIEnabled = false;

            if(aiEnabledPS?.Value__c != null && aiEnabledPS.Value__c.toLowerCase() == 'active'){
                psAIEnabled = true;
            }
            if(aiEnabledPredo?.Value__c != null && aiEnabledPredo.Value__c.toLowerCase() == 'active'){
                predoAIEnabled = true;
            }

            if(triggerEvent == 'INSERT'){
                if(!psAIEnabled && !predoAIEnabled){
                    return caseList;
                }
            }
            if(triggerEvent == 'UPDATE'){
                if(!psAIEnabled && !predoAIEnabled){
                    return new List<Case>();
                }
                for(Case caseRecord : caseList){
                    if(caseStatusList.contains(caseRecord.Status) && caseRecord.Eligible_For_Reassignment__c == true){
                        listLoanApps.add(caseRecord.Loan_Application__c);
                    }
                }
                if(listLoanApps.isEmpty()){
                    return new List<Case>();
                }
            } else {
                for(Case caseRecord : caseList){
                    listLoanApps.add(caseRecord.Loan_Application__c);
                }
            }

            if(listLoanApps.size() > 0 && listLoanApps != null){
                loanMap = new Map<Id, Opportunity>([SELECT Id, Sector__c, BRE_Trigger__c, QC_required__c, StageName FROM Opportunity WHERE Id IN: listLoanApps WITH SYSTEM_MODE]);
            }
            List<Case> eligibleCaseList = new List<Case>();
            if(triggerEvent == 'UPDATE'){
                for(Case caseRecord : caseList){
                    if(caseStatusList.contains(caseRecord.Status) && caseRecord.Eligible_For_Reassignment__c == true
                    && aiPostSanctionEnabledBREs.Contains(loanMap.get(caseRecord.Loan_Application__c)?.BRE_Trigger__c) && casePSTypeList.contains(caseRecord.Type)
                    && aiPostSanctionEnabledVerticals.Contains(loanMap.get(caseRecord.Loan_Application__c)?.Sector__c)){
                        caseRecord.Eligible_For_Reassignment__c  = false;
                        eligibleCaseList.add(caseRecord);
                    }
                    if(caseStatusList.contains(caseRecord.Status) && caseRecord.Eligible_For_Reassignment__c == true
                    && aiPreDoEnabledBREs.Contains(loanMap.get(caseRecord.Loan_Application__c)?.BRE_Trigger__c) && casePreDoTypeList.contains(caseRecord.Type)
                    && aiPreDoEnabledVerticals.Contains(loanMap.get(caseRecord.Loan_Application__c)?.Sector__c)){
                        caseRecord.Eligible_For_Reassignment__c  = false;
                        eligibleCaseList.add(caseRecord);
                    }
                }
            }
            if(triggerEvent == 'INSERT'){
                for(Case caseRecord : caseList){

                    // Removed for MT-16596
                    // system.debug(loanMap.get(caseRecord.Loan_Application__c));
                    // if(casePSTypeList.contains(caseRecord.Type) 
                    //     && !(aiPostSanctionEnabledBREs.Contains(loanMap.get(caseRecord.Loan_Application__c)?.BRE_Trigger__c)
                    //     && aiPostSanctionEnabledVerticals.Contains(loanMap.get(caseRecord.Loan_Application__c)?.Sector__c)) 
                    //     && loanMap.get(caseRecord.Loan_Application__c)?.StageName == GlobalConstants.STAGE_POST_SANCTION){
                    //     eligibleCaseList.add(caseRecord);
                    // } 
                    // if(casePreDoTypeList.contains(caseRecord.Type) 
                    //     && !(aiPreDoEnabledBREs.Contains(loanMap.get(caseRecord.Loan_Application__c)?.BRE_Trigger__c)
                    //     && aiPreDoEnabledVerticals.Contains(loanMap.get(caseRecord.Loan_Application__c)?.Sector__c))
                    //     && loanMap.get(caseRecord.Loan_Application__c)?.StageName == GlobalConstants.STAGE_PRE_DO){
                    //     eligibleCaseList.add(caseRecord);
                    // }
                    // if(!casePreDoTypeList.contains(caseRecord.Type)){
                    //     eligibleCaseList.add(caseRecord);


                    //Added for MT-16596
                    Opportunity loan = loanMap?.get(caseRecord.Loan_Application__c);

                    Boolean psAIEligible = casePSTypeList.contains(caseRecord.Type)
                        && aiPostSanctionEnabledBREs.contains(loan?.BRE_Trigger__c)
                        && aiPostSanctionEnabledVerticals.contains(loan?.Sector__c)
                        && loan?.StageName == GlobalConstants.STAGE_POST_SANCTION;

                    Boolean predoAIEligible = casePreDoTypeList.contains(caseRecord.Type)
                        && aiPreDoEnabledBREs.contains(loan?.BRE_Trigger__c)
                        && aiPreDoEnabledVerticals.contains(loan?.Sector__c)
                        && loan?.StageName == GlobalConstants.STAGE_PRE_DO;

                    // AI-bound: leave with CPC AI Queue owner, skip human queue assignment
                    if(psAIEligible || predoAIEligible){
                        continue;
                    }
                    eligibleCaseList.add(caseRecord);
                    }
                
            }
            return eligibleCaseList;
        }
    }