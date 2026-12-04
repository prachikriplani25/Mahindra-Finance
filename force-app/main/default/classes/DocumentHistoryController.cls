/**
* @description       : Controller class for DocumentHistory Component
* @author            : Deepesh Bansal
* @group             : 
* @last modified on  : 11-08-2025
* @last modified by  : Deepesh Bansal
**/
public with sharing class DocumentHistoryController {
    public static List<DocumentWrapper> wrapperRecords = new List<DocumentWrapper>();

    public static String uploadedSourceSystem = 'System';
    public static String uploadedSourceManual = 'Manual';
    public static String latestUploadModifiedDate;
    public static String firstUploadDateTime;
    public static Map<String, String> receivedDateMap;

    /**
    * @description This method is created to retrieve all the audit history data
    * @author Deepesh Bansal | 11-08-2025
    * @param recordId 
    * @return List<DocumentWrapper> 
    **/
    @AuraEnabled(cacheable = true)
    public static List<DocumentWrapper> getDocumentHistory(Id recordId){
        try {
            string finalQueryString = getQueryString(recordId);
            receivedDateMap = new Map<String, String>();
            List<Document_Checklist__c> documentChecklistList = Database.query(finalQueryString, AccessLevel.SYSTEM_MODE);
            if(documentChecklistList.size() > 0 && documentChecklistList.isEmpty() == false){
                for(Document_Checklist__c docChecklist : documentChecklistList){
                    if(docChecklist.Histories != null && docChecklist.Histories.size() > 0){
                        for(Document_Checklist__History history : docChecklist.Histories){
                            if(history.field == 'Document_Received_Date__c' && history.NewValue != history.OldValue){
                                receivedDateMap.put( string.valueOf(history.Createddate), string.valueOf(history.NewValue));
                                firstUploadDateTime = string.valueOf(history.OldValue);
                            }
                        }
                        if(firstUploadDateTime == null && docChecklist.Document_Received_Date__c != null){
                            firstUploadDateTime = string.valueOf(docChecklist.Document_Received_Date__c);
                        }
                        for(Document_Checklist__History history : docChecklist.Histories){
                            wrapperRecords.addAll(getDocumentHistoryDetials(docChecklist,history));
                        }
                    }
                }
            }
        } catch (Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
        }
        return wrapperRecords;
    }

    public static List<DocumentWrapper> getDocumentHistoryDetials(Document_Checklist__c docChecklist,Document_Checklist__History history){
        List<DocumentWrapper> wrapperRecordList = new List<DocumentWrapper>();
        String changeType = getChangeType(history);
        if(changeType != null){
            DocumentWrapper wrapperRecord = new DocumentWrapper();
            wrapperRecord.fieldType = docChecklist?.Document_Master__r?.Document_Name__c != null ? docChecklist?.Document_Master__r?.Document_Name__c : 'Unnamed-'+docChecklist.Id;
            wrapperRecord.id = history.Id;
            wrapperRecord.docCheckId = docChecklist.Id;
            wrapperRecord.documentId = docChecklist.Name;
            wrapperRecord.applicantURL = docChecklist.Applicant__r?.Id != null ? '/'+docChecklist.Applicant__r?.Id : null;
            wrapperRecord.documentURL = '/'+docChecklist.Id;
            wrapperRecord.documentName = docChecklist.Document_Name__c;
            wrapperRecord.uploadSource = docChecklist.OSV__c == true ? uploadedSourceManual : uploadedSourceSystem;
            wrapperRecord.uploadedBy = wrapperRecord.uploadSource == uploadedSourceSystem ? uploadedSourceSystem : wrapperRecord.uploadSource == uploadedSourceManual ? docChecklist?.Loan__r?.MMFSL_Executive_Name__c : '';
            wrapperRecord.changeType = changeType;
            wrapperRecord.applicantName = docChecklist.Applicant__r?.Name != null ? docChecklist.Applicant__r?.Name : '';
            wrapperRecord.applicantId = docChecklist.Applicant__r?.Id != null ? docChecklist.Applicant__r?.Id : null;
            //wrapperRecord.createdModifiedDate = latestUploadModifiedDate == null ? string.valueOf(history.CreatedDate) : latestUploadModifiedDate;
            wrapperRecord.createdModifiedDate = Test.isRunningTest() ? '' : receivedDateMap.containsKey(string.valueOf(history.CreatedDate)) ? receivedDateMap.get(string.valueOf(history.CreatedDate)) : string.valueOf(history.CreatedDate);
            wrapperRecordList.add(wrapperRecord);
        }
        return wrapperRecordList;
    }
    /**
    * @description Function to get the change type
    * @param docHistoryRecord
    * @return String
    **/    
    public static String getChangeType(Document_Checklist__History docHistoryRecord){
        if(docHistoryRecord.field == 'Created' && docHistoryRecord.Parent.GCP_Identifier__c != null){
            if(firstUploadDateTime != null){
                receivedDateMap.put(String.valueOf(docHistoryRecord.Createddate), firstUploadDateTime);
            }
            return 'First Time Upload';
        } else if(docHistoryRecord.field == 'Created' && docHistoryRecord.Parent.DMS_Identifier__c != null){
            if(firstUploadDateTime != null){
                receivedDateMap.put(String.valueOf(docHistoryRecord.Createddate), firstUploadDateTime);
            }
            return 'DMS First Time Upload';
        } else if(docHistoryRecord.field == 'Created' && docHistoryRecord.Parent.GCP_Identifier__c == null){
            return 'Document Created Without GCP Id';
        } else if(docHistoryRecord.field == 'GCP_Identifier__c' && docHistoryRecord.OldValue != docHistoryRecord.NewValue){
            return 'Re-uploaded or Modified';
        } else if(docHistoryRecord.field == 'DMS_Identifier__c' && docHistoryRecord.OldValue != docHistoryRecord.NewValue && docHistoryRecord.OldValue == null){
            return 'DMS First Time Upload';
        } else if(docHistoryRecord.field == 'DMS_Identifier__c' && docHistoryRecord.OldValue != docHistoryRecord.NewValue && docHistoryRecord.OldValue != null){
            return 'DMS Re-uploaded or Modified';
        } else if(docHistoryRecord.field == 'Active__c' && docHistoryRecord.NewValue == false){
            return 'Document Deactivated/Deleted';
        } else if(docHistoryRecord.field == 'Active__c' && docHistoryRecord.NewValue == true){
            return 'Document Re-Activated/Uploaded';
        } else if(docHistoryRecord.field == 'Document_Received_Date__c' && docHistoryRecord.NewValue != docHistoryRecord.OldValue){
            latestUploadModifiedDate = string.valueOf(docHistoryRecord.NewValue);
            return null;
        } else{
            return null;
        }
    }

    /**
    * @description Function to get the dynamic query to place the component on different objects
    * @param recordId
    * @return String
    **/    
    public static String getQueryString(Id recordId){
        SObjectType objectAPIName = recordId.getSObjectType();
        String objectRelationshipName = '';
        if(objectAPIName == Schema.Opportunity.SObjectType){
            objectRelationshipName = 'Loan__c';
        } else if(objectAPIName == Schema.Applicant__c.SObjectType){
            objectRelationshipName = 'Applicant__c';
        } else if(objectAPIName == Schema.Document_Checklist__c.SObjectType){
            objectRelationshipName = 'Id';
        }
        String finalQueryString = 'SELECT Id, Name,Document_Master__r.Document_Name__c, Document_Master__r.Id, Applicant__r.Id, Document_Received_Date__c, OSV__c, '
                                                                +'Applicant__r.Name, Document_Name__c, Upload_Source__c, Loan__r.MMFSL_Executive_Name__c, '
                                                                +'(SELECT Id, Field, NewValue, OldValue, CreatedBy.Name, Parent.DMS_Identifier__c, Parent.GCP_Identifier__c, CreatedDate FROM Histories ORDER BY CreatedDate desc)' 
                                                                +'FROM Document_Checklist__c '
                                                                +'WHERE '+objectRelationshipName +' =:recordId ORDER BY Document_Master__r.Document_Name__c, CreatedDate DESC';

        return finalQueryString;
    }

    /**
    * @description       : Wrapper class for document type
    * @author            : Deepesh Bansal
    **/
    public class DocumentWrapper{
        @AuraEnabled public string fieldType;
        @AuraEnabled public string id;
        @AuraEnabled public string docCheckId;
        @AuraEnabled public string documentName ;
        @AuraEnabled public string documentId ;
        @AuraEnabled public string createdModifiedDate ;
        @AuraEnabled public string applicantURL;
        @AuraEnabled public string documentURL;
        @AuraEnabled public string applicantName;
        @AuraEnabled public string applicantId;
        @AuraEnabled public string changeType ;
        @AuraEnabled public string uploadSource ;
        @AuraEnabled public String uploadedBy;
    }
}