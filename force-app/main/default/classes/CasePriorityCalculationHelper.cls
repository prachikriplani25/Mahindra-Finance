/**
** @author        Abdul Hussain
** @date          30/11/2023
** @description   This class is used to calaculate the priority for the given case record
** Modification Log:
** Test class : CasePriorityCalculationHelperTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story                  Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         30/11/2023      UDBTEY-4773            Initial Version
** 
*/
public without sharing class CasePriorityCalculationHelper {

    private static Map<String,Integer> fieldValuePriorityMap = new Map<String,Integer>();
    private static Set<String> applicationFieldList = new Set<String>();

    /**
    * @description To define the priority for the given case record
    * @param caseList
    */
    public static void populateCasePriority(List<Case> caseList) {

        try{
            // to populate required details from custom metadata
            populateDetails();
            
            Map<Id,List<Case>> applicationCaseMap = new  Map<Id,List<Case>>();
            for(Case caseRecord : caseList){
                if(applicationCaseMap.containsKey(caseRecord.Loan_Application__c)){
                    applicationCaseMap.get(caseRecord.Loan_Application__c).add(caseRecord);
                }else{
                    applicationCaseMap.put(caseRecord.Loan_Application__c,new List<Case>{caseRecord});
                }
            }
            // to get the loan application reclated to case
            List<Opportunity> loanApplicationList = getApplicationRecords(applicationCaseMap.keySet());
            if(loanApplicationList!=null && !loanApplicationList.isEmpty()){
                for(Opportunity loanApplication :  loanApplicationList){
                    for(Case_Priority_Configuration__mdt casePriorityConfigMtd : cpcCasePriorityConfiguration){
                        String fieldApiName = casePriorityConfigMtd.Field_API_Name__c;
                        Object fieldValue;
                        if(fieldApiName.contains('.')){
                            fieldValue = Utility.getParentFieldValue(loanApplication,fieldApiName);
                        }else{
                            fieldValue = loanApplication.get(fieldApiName);
                        }
                        if(fieldValue!=null 
                                && Utility.isMatch(fieldValue,(Object)casePriorityConfigMtd.Value__c,casePriorityConfigMtd.Field_DataType__c)){
                            Integer priority = (Integer)casePriorityConfigMtd.Priority__c;
                            populateCasePriority(applicationCaseMap.get(loanApplication.Id), String.valueOf(priority));
                        }
                    }
               }
            }
        }catch(Exception ex) {Log.error(ex,Log.SeverityType.High);}
        finally{
            Log.saveLogs();
        } 
    }

     /**
    * @description To populate the case priority details
    * @param caseList
    * @param priority
    */
    private static void populateCasePriority(List<Case> caseList,String priority){
        for(Case caseReccord : caseList){
            caseReccord.Priority = priority;
        }
    }
    
     /**
    * @description To populate the initial values from metadata
    */
    private static void populateDetails(){
        applicationFieldList = new Set<String>
                                    {'Id'
                                    };
        for(Case_Priority_Configuration__mdt casePriorityMtd : cpcCasePriorityConfiguration){

            if(String.isNotBlank(casePriorityMtd.Field_API_Name__c)){
                applicationFieldList.add(casePriorityMtd.Field_API_Name__c);
            }
            // combination of fieldAPIName,value with  - separated
            String key =casePriorityMtd.Field_API_Name__c+'-'+casePriorityMtd.Value__c;
            fieldValuePriorityMap.put(key,(Integer)casePriorityMtd.Priority__c);
        }
    }

    /** @description To get the CasePriority Configuration records */
    public static List<Case_Priority_Configuration__mdt> cpcCasePriorityConfiguration{
        get{
            if(cpcCasePriorityConfiguration == null){
                cpcCasePriorityConfiguration = [SELECT DeveloperName,
                                                  Field_API_Name__c,
                                                  Field_DataType__c,
                                                  Value__c,
                                                  Priority__c
                                         FROM Case_Priority_Configuration__mdt
                                         WHERE IsActive__c = true
                                         WITH SYSTEM_MODE
                                         ORDER BY Priority__c ASC];
            }
            return cpcCasePriorityConfiguration;
        }
        set;
    }

        /** 
    * @description To get the records based on config metadata
    * @param applicationIds
    * @return List<Opportunity>
    */
    private static List<Opportunity> getApplicationRecords(Set<Id> applicationIds){

         String queryTemplate = 'Select {0} '+
            					 'From Opportunity'+
             						' WHERE Id IN :applicationIds '+
                               'WITH SYSTEM_MODE ';
        String query = String.format(queryTemplate,
                                            new List<String> {String.join(applicationFieldList,',')}
                                           );                                               
        System.debug(LoggingLevel.INFO,'query'+ query);
      
        List<Opportunity> applicationList = Database.query(query);

        return applicationList;
    }

}