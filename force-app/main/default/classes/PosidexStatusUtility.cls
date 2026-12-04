public with sharing class PosidexStatusUtility {
    /**
    * @description isValidCaseStatus - To check whether case status is valid to performt the action
    * @param currentLoanApplicationId
    * @return Boolean
    */
    public static Map<String, StatusWrapper> getApplicationStatusAndRemark(List<String> applicationIdList){
        String FCU_STATUS = 'FCU_STATUS';
        String LOAN_APPROVAL_COMMENT = 'LOAN_APPROVAL_COMMENT';
        Map<String, StatusWrapper> applicationStatusMap = new Map<String, StatusWrapper>();
        Map<String, Posidex_App_Status_Mapping__mdt> posidexMdtMap = new Map<String, Posidex_App_Status_Mapping__mdt>();
        Map<String, Posidex_App_Status_Update_Field_Mapping__mdt> posidexStatusMappingMdt =new Map<String, Posidex_App_Status_Update_Field_Mapping__mdt>();
        List<Posidex_App_Status_Mapping__mdt> posidexMDTList = [SELECT Stage__c, Sub_Stage__c, Acceptance_Status__c,Remarks_Source__c
            FROM   Posidex_App_Status_Mapping__mdt
            WHERE  Is_Active__c = true];

        if(!applicationIdList.isEmpty() && !posidexMDTList.isEmpty()){
            List<Opportunity> oppList = WithoutSharingService.getOpportunityDetails(applicationIdList);
            for(Opportunity opp : oppList){
                if(!applicationStatusMap.containsKey(opp.Application_Id__c)){
                    applicationStatusMap.put(opp.Application_Id__c, new StatusWrapper());
                    applicationStatusMap.get(opp.Application_Id__c).loanApplication = opp;
                    applicationStatusMap.get(opp.Application_Id__c).statusList = new List<String>();
                }
            }
            for(Posidex_App_Status_Mapping__mdt mdt : posidexMDTList){
                String key = (mdt.Stage__c != null ? mdt.Stage__c : '') + (mdt.Sub_Stage__c != null ? '-'+mdt.Sub_Stage__c : '');
                if(!posidexMdtMap.containsKey(key)){
                    posidexMdtMap.put(key, mdt);
                }
            }
            for(Posidex_App_Status_Update_Field_Mapping__mdt mdtFCU : [ SELECT FCU_Status__c, Reference_Field_API_Name__c FROM Posidex_App_Status_Update_Field_Mapping__mdt  WHERE Is_Active__c = true ]){
                if(!posidexStatusMappingMdt.containsKey(mdtFCU.FCU_Status__c)){
                    posidexStatusMappingMdt.put(mdtFCU.FCU_Status__c, mdtFCU);
                }
            }
            for(String application: applicationIdList){
                Opportunity loanApp = applicationStatusMap.get(application).loanApplication;
                Posidex_App_Status_Mapping__mdt posidexStatusMapping = posidexMdtMap.get((loanApp.StageName != null ? loanApp.StageName : '') + (loanApp.Sub_Stage__c != null ? '-'+loanApp.Sub_Stage__c : ''));
                if(posidexStatusMapping != null){
                    List<String> remarkSources = posidexStatusMapping?.Remarks_Source__c != null ? posidexStatusMapping?.Remarks_Source__c?.split(',') : new List<String>();
                    Map<String, Schema.SObjectField> oppFields = Schema.SObjectType.Opportunity.fields.getMap();
                    String acceptanceStatus = posidexStatusMapping.Acceptance_Status__c;
                    if (posidexStatusMapping.Remarks_Source__c != null && String.isNotBlank(posidexStatusMapping.Remarks_Source__c)
                        && posidexStatusMapping.Remarks_Source__c.contains(FCU_STATUS)
                        && String.isNotBlank(loanApp.FCU_Status__c)) {
                        applicationStatusMap.get(application).stage = acceptanceStatus + '_' + loanApp.FCU_Status__c;
                    } else{
                        applicationStatusMap.get(application).stage = acceptanceStatus;
                    }
                    for(String remarkSource : remarkSources){
                        remarkSource = remarkSource.trim();
                        if(remarkSource == FCU_STATUS){
                            if(loanApp.FCU_Status__c != null && loanApp.FCU_Status__c != '' && posidexStatusMappingMdt.containsKey(loanApp.FCU_Status__c)){
                                String remarksField = posidexStatusMappingMdt.get(loanApp.FCU_Status__c).Reference_Field_API_Name__c;
                                String remarkFcu = '';
                                if(remarksField == LOAN_APPROVAL_COMMENT){
                                    remarkFcu = resolveLatestApprovalComment(loanApp.Id, 'FCU');
                                } 
                                if(String.isNotEmpty(remarksField) && String.isEmpty(remarkFcu)){
                                    Object val = loanApp.get(remarksField);
                                    remarkFcu = val != null ? String.valueOf(val) : '';
                                }
                                if(String.isNotBlank(remarkFcu)) {
                                    applicationStatusMap.get(application).fcuRemark = remarkFcu;
                                    applicationStatusMap.get(application).statusList.add(remarkFcu);
                                }
                            }
                        } 
                        if(remarkSource == LOAN_APPROVAL_COMMENT){
                            String remarkUW = resolveLatestApprovalComment(loanApp.Id, 'Sanction');
                            if(String.isNotBlank(remarkUW)) {
                                applicationStatusMap.get(application).uwRemark = remarkUW;
                                applicationStatusMap.get(application).statusList.add(remarkUW);
                            }
                        }
                        if(oppFields.containsKey(remarkSource)){
                            Object val = loanApp.get(remarkSource);
                            if(val != null) {
                                applicationStatusMap.get(application).statusList.add(String.valueOf(val));
                            }
                        }
                    }
                    
                }
            }
        }
        return applicationStatusMap;
    }

    /**
     * @description Queries the most recent Loan_Approval_Comments__c record of Type 'FCU'
     *              for the given Opportunity and returns its Comments__c value.
     * @param oppId  Opportunity (Loan Application) Id
     * @return       Latest FCU comment text, or empty string if none found
     */
    private static String resolveLatestApprovalComment(Id oppId, string type) {
        List<Loan_Approval_Comments__c> comments = [
            SELECT Comments__c
            FROM   Loan_Approval_Comments__c
            WHERE  Loan__c  = :oppId
              AND  Approval__r.Type__c =:type
            WITH   SYSTEM_MODE
            ORDER BY CreatedDate DESC
            LIMIT  1
        ];
        return (!comments.isEmpty() && String.isNotBlank(comments[0].Comments__c))
               ? comments[0].Comments__c
               : '';
    }

    public class StatusWrapper{
        public Opportunity loanApplication;
        public String fcuRemark;
        public String uwRemark;
        public String stage;
        public List<String> statusList;
    }

}