/**
** @author        Sayalee Kulkarni
** @date          12/07/2023
** @description   This class is used to delete Document Checklist and Content Document
** Test class : DocChecklistAndContDocumentDeletionTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      12/07/2023     UDBTEY-1446      Initial Version
**
*/
public without sharing class DocChecklistAndContDocumentDeletionBatch implements Schedulable,Database.Batchable<sObject>{
    
    /**
     * @description start method
     * @param bc batchablecontext
     * @return query locator
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        
        String completedStatus = GlobalConstants.COMPLETED;
        String query = [SELECT Id, Value_Long__c FROM App_Constants__mdt WHERE DeveloperName = 'DocChecklist_ContDocument_DeleteQuery' WITH SYSTEM_MODE].Value_Long__c;
        return Database.getQueryLocator(query); 
    }
    
    /**
     * @description execute method
     * @param bc batchablecontext
     * @param scope list of sobject
     */
    public void execute(Database.BatchableContext bc, List<Document_Checklist__c> scope) {
        
        String errorMessage;
        Set<Id> docChecklistIds = new Set<Id>();
        Set<Id> contentDocumentLinkIds = new Set<Id>();
        List<Document_Checklist__c> documentChecklistsToBeDeleted = new List<Document_Checklist__c>();
    	List<ContentDocument> contentDocumentsToBeDeleted = new List<ContentDocument>();
        try{
            /* Separating out Document checklists which -
            * 1. Needs to be deleted based on following criteria.
            * 2. Document checklists whose related Content Document needs to be Deleted
            */
            for(Document_Checklist__c docCheckList : scope){
                if(docCheckList.Loan__r.StageName == GlobalConstants.DO_ISSUANCE && String.isBlank(docCheckList.DMS_Identifier__c)){
                    documentChecklistsToBeDeleted.add(docCheckList);
                }
                if(docCheckList.Document_Generation_Status__c == GlobalConstants.COMPLETED || docCheckList.eStamp_Status__c == GlobalConstants.COMPLETED || docCheckList.eSign_Status__c == GlobalConstants.COMPLETED){
                    docChecklistIds.add(docCheckList.Id);
                }
            }
            /*In case of Content Document Deletion, getting related ContentDocumentLink, ContentDocument. And deleting relevant ContentDocument */
            if(docChecklistIds != NULL && docChecklistIds.size() > 0){
                for(ContentDocumentLink contentDocLink : [SELECT Id, ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId IN : docChecklistIds WITH SYSTEM_MODE]){
                    contentDocumentLinkIds.add(contentDocLink.ContentDocumentId);
                }
                if(contentDocumentLinkIds != NULL && contentDocumentLinkIds.size() > 0){
                    for(ContentDocument testContentDocument : [SELECT Id FROM ContentDocument WHERE Id IN : contentDocumentLinkIds WITH SYSTEM_MODE]){
                    	contentDocumentsToBeDeleted.add(testContentDocument);
                	} 
                }
            }
            
            //Deleting ContentDocument and Document_Checklist__c
            if(contentDocumentsToBeDeleted != NULL && contentDocumentsToBeDeleted.size() > 0){
                Database.DeleteResult[] contentDocDeleteResult = Database.delete(contentDocumentsToBeDeleted,false);
                //Logging errors if any
                logFailedDeleteOperations(contentDocDeleteResult);
            }
            
            if(documentChecklistsToBeDeleted != NULL && documentChecklistsToBeDeleted.size() > 0){
                Database.DeleteResult[] docChecklistDeleteResult = Database.delete(documentChecklistsToBeDeleted,false);
                //Logging errors if any
                logFailedDeleteOperations(docChecklistDeleteResult);
            }
        }catch(Exception e){Log.error(e.getMessage(), Log.SeverityType.Low);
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
        DocChecklistAndContDocumentDeletionBatch batch = new DocChecklistAndContDocumentDeletionBatch(); 
        database.executebatch(batch);
    }
    
    /**
     * @description logFailedDeleteOperations method
     * @param deleteResults Database.DeleteResult[]
     */
    @TestVisible
    private void logFailedDeleteOperations(Database.DeleteResult[] deleteResults){
        
        String errorMessage;
        //Logging errors if any
        if(deleteResults != NULL && deleteResults.size() > 0){
            for(Database.DeleteResult deleteResult : deleteResults){
                if (!deleteResult.isSuccess()) {
                    // Operation failed, so get all errors    
//                    errorMessage = ;            
                    Log.error('Deletion Of Record - '+deleteResult.getId()+' is failed because of Exception - '+deleteResult.getErrors(), Log.SeverityType.Low);
                }
            }
        }
        
    }
}