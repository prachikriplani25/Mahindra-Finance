/**
** @author        Joshna
** @date          08/08/2022
** @description   Controller for integration container component on loan and applicant
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Description
** --------------------------------------------------------------------------------------------
** Joshna Palla            08/08/2022      Original Version
*/
public with sharing class IntegrationContainerController {

    /** 
    * @description  Method to fetch integration status records for a loan/applicant. Depending on the parameter object name a dynamic query is created to
    * initiate status query. Related mapper fields are also part of the query as these are used for display on integration container component.
    * Before returning the integration status records, this method also removes the status records which aren't relevant for the stage.
    * Display only on Applicable Stages field on mapper indicates if a status record is relevant to any stage. For loan related integrations, the
    * stage name is derived by opportunity stage field. For applicants, stage is derived from all related loan applicants 
    * @param recordIdList
    * @param objectName
    * @return Map<String, List<Integration_Checklist__c>>
    */
    @AuraEnabled
    public static Map<String, List<Integration_Checklist__c>> fetchIntegrationStatusDetails(List<String> recordIdList, String objectName) {
        Set<String> loanStages = new Set<String>();
        List<Integration_Checklist__c> applicableRecords = new List<Integration_Checklist__c>();
        Map<String, List<Integration_Checklist__c>> recIdstoIntStatusMap = new Map<String, List<Integration_Checklist__c>>();
        String inbound = 'inbound';
        String queryString = 'SELECT Id, Response_Received_At__c, Status__c, Applicant__c, Loan__c, Integration_Master__r.Allow_Manual_Initiate_After__c, Integration_Master__r.Display_Level__c, '
            + 'Integration_Master__r.Allow_Refresh_After__c, Integration_Master__r.Component_Reference__c, Integration_Master__r.Is_Mandatory__c, '
            + 'Integration_Master__r.Dependent_Integration__c, CreatedDate, Integration_Master__r.Allow_User_to_Print_Results__c, Integration_Master__r.Is_Fintech_API__c, '
            + 'Integration_Master__r.User_Friendly_Label__c, Loan__r.StageName, LastModifiedBy.Name, Missing_Pre_requisites__c, Request_Initiated_At__c, Is_Auto__c, Integration_Master__r.Allow_PE_Retry__c,'+
            + 'Direction__c,Document_Checklist__r.Name, Applicant__r.Name,Action_Name__c '+
            + 'FROM Integration_Checklist__c '
            + 'WHERE ((Is_Latest__c = true AND Integration_Master__r.User_Friendly_Label__c != NULL)OR (Direction__c=: inbound and Action_Name__c != NULL)) AND ';
         // Commented by Swati: 20/04/3023
           // + 'Integration_Master__r.Component_Reference__c != NULL AND ';
        if (objectName == 'Opportunity') {
            queryString += 'Loan__c IN: recordIdList';
        } else {
            queryString += 'Applicant__c IN:recordIdList ';
            for (Applicant__c each : [SELECT Id, Loan__r.StageName FROM Applicant__c WHERE Id IN :recordIdList WITH SECURITY_ENFORCED]) {
                loanStages.add(each.Loan__r.StageName);
            }
        }
		queryString += ' Order by Response_Received_At__c desc';
        List<Integration_Checklist__c> statusRecords = Database.query(String.escapeSingleQuotes(queryString));
        for (Integration_Checklist__c each : statusRecords) {
                if (objectName == 'Opportunity') {
                    System.debug(LoggingLevel.INFO, 'recIdstoIntStatusMap : ' +  recIdstoIntStatusMap.get(each.Loan__c));
                    if(recIdstoIntStatusMap.get(each.Loan__c) == null){
                        recIdstoIntStatusMap.put(each.Loan__c,new List<Integration_Checklist__c>{each});
                    }else{
                        recIdstoIntStatusMap.get(each.Loan__c).add(each); 
                    }
                } else{
                    if(recIdstoIntStatusMap.get(each.Applicant__c) == null){
                        recIdstoIntStatusMap.put(each.Applicant__c,new List<Integration_Checklist__c>{each});
                    }else{
                        recIdstoIntStatusMap.get(each.Applicant__c).add(each); 
                    }
                }
            //}              
        }
        return recIdstoIntStatusMap;
    }

    /**
    * @description  To fetchIntegrationStatusRecord
    * @param recordId
    * @return Integration_Checklist__c
    */
    @AuraEnabled
    public static Integration_Checklist__c fetchIntegrationStatusRecord(String recordId) {
        for (Integration_Checklist__c each : [SELECT Id, Response_Received_At__c, Status__c, Applicant__c, Loan__c, Integration_Master__r.Allow_Manual_Initiate_After__c,
                                           Integration_Master__r.Allow_Refresh_After__c, Integration_Master__r.Component_Reference__c,
                                           Integration_Master__r.Dependent_Integration__c, Integration_Master__r.Display_only_on_Applicable_Stages__c, CreatedDate,
                                           Integration_Master__r.User_Friendly_Label__c, Loan__r.StageName, LastModifiedBy.Name, Missing_Pre_requisites__c, Request_Initiated_At__c, Is_Auto__c,
                                           Integration_Master__r.Allow_PE_Retry__c,
                                           Action_Name__c,Direction__c,Document_Checklist__r.Name, Applicant__r.Name
                                           FROM Integration_Checklist__c WHERE Id = :recordId WITH SYSTEM_MODE]) {
            return each;
        }
        return null;
    }
    /**
    * @description  To fetchIntegrationStatusRecords
    * @param recordId
    * @param objectName
    * @return ResponseWrapper
    */
    @AuraEnabled
    public static ResponseWrapper fetchIntegrationStatusRecords(String recordId, String objectName) {
        ResponseWrapper responseWrapper = new ResponseWrapper();
        responseWrapper.commonStatusRecords = new List<Integration_Checklist__c>();
        responseWrapper.individualStatusRecords = new List<StatusWrapper>();
        Map<String, List<Integration_Checklist__c>> recIdstoIntStatusMap = new Map<String, List<Integration_Checklist__c>>();
        List<StatusWrapper> statusWrapperList = new List<StatusWrapper>();
        Map<String,String> recIdtoNameMap = new Map<String,String>();
        List<String> recIdsList = new List<String>();
        Boolean showIntegrationSplit = false;
        Id parentLoanId;
		
        // Added by Swati - 20/04/2023
        
        recIdsList.add(recordId);
        if (objectName == 'Opportunity') {
            Opportunity loan = [Select Id, Name, Requested_Loan_Amount__c, OwnerId from Opportunity 
                                    where id = :recordId
                                    WITH SYSTEM_MODE];
            responseWrapper.isOwner = UserInfo.getUserId() == loan.OwnerId;
        } else {
            for (Applicant__c each : [SELECT Id, Loan__r.OwnerId
                                         FROM Applicant__c 
                                        WHERE Id = :recordId WITH SYSTEM_MODE]) {
                if (each.Loan__r.OwnerId == UserInfo.getUserId()) {
                    responseWrapper.isOwner = true;
                    break;
                }
            }
        }

        for (User each : [SELECT Id, Profile.Name FROM User WHERE Id = :UserInfo.getUserId() WITH SYSTEM_MODE]) {
            if (each.Profile.Name == 'System Administrator' || each.Profile.Name == 'Integration Admin') {
                responseWrapper.isOwner = true;
            }
        }

        recIdstoIntStatusMap = fetchIntegrationStatusDetails(recIdsList, objectName);
        if (recIdstoIntStatusMap.isEmpty()) {
            responseWrapper.noRecords = true;
            return responseWrapper;
        }

        for(String recId : recIdstoIntStatusMap.keySet()){
            StatusWrapper statusWrap = new StatusWrapper();
            statusWrap.recordId = recId;
            statusWrap.statusRecords = new List<Integration_Checklist__c>();
            for (Integration_Checklist__c each : recIdstoIntStatusMap.get(recId)) {
                if (showIntegrationSplit && each.Integration_Master__r.Display_Level__c == 'Common') {
                    if (parentLoanId == recId) {
                        responseWrapper.commonStatusRecords.add(each);
                    }
                } else {
                    statusWrap.statusRecords.add(each);
                }
            }
            statusWrap.objectName = objectName;
            statusWrap.recordName = recIdtoNameMap.get(recId);
            responseWrapper.individualStatusRecords.add(statusWrap);
        }
        return responseWrapper;
    }
    
    /**
    * @description  StatusWrapper
    */
    public class StatusWrapper{
        @AuraEnabled public String recordId;
        @AuraEnabled public List<Integration_Checklist__c> statusRecords;
        @AuraEnabled public String recordName;
        @AuraEnabled public String objectName;
    }
    /**
    * @description  ResponseWrapper
    */
    public class ResponseWrapper {
        @AuraEnabled public List<Integration_Checklist__c> commonStatusRecords;
        @AuraEnabled public List<StatusWrapper> individualStatusRecords;
        @AuraEnabled public Boolean noRecords = false;
        @AuraEnabled public Boolean isOwner = false;
    }
}