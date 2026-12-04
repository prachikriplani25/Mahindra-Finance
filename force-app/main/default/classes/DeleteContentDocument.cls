/**
** @author        Swati Gour
**
*/
public without sharing class DeleteContentDocument implements Schedulable,Database.Batchable<sObject>{
    
    /**
     * @description start method
     * @param bc batchablecontext
     * @return query locator
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        
        return Database.getQueryLocator('Select ContentDocumentId from ContentDocumentLink where contentdocument.createddate < Last_N_Days:2 and LinkedEntityId IN ( \'005OW000002mxW5YAI\',\'005C7000000IMLuIAO\',\'005OW000002BEMfYAO\',\'00572000006KdszAAC\',\'005OW000002vRNrYAM\') and (not contentdocument.Title like \'KYC Data%\')'); 
    }
    
    /**
     * @description execute method
     * @param bc batchablecontext
     * @param scope list of sobject
     */
    public void execute(Database.BatchableContext bc, List<ContentDocumentLink> scope) {
        
        List<ContentDocument> contentdocuments = new List<ContentDocument>(); 
        try{
           
            Set<Id> contentdocumentIds = new Set<id>();

            for(ContentDocumentLInk link: scope){
                contentdocumentIds.add(link.contentdocumentid);
            }

            for(Id conId : contentdocumentIds){
                contentdocuments.add(new ContentDocument(id=conId));
            }

             if(contentdocuments != NULL && contentdocuments.size() > 0){
                Database.DeleteResult[] fileDeleteResult = Database.delete(contentdocuments,false);
                //Logging errors if any
                logFailedDeleteOperations(fileDeleteResult);
            }
        }catch(Exception e){Log.error(e.getMessage(), Log.SeverityType.Low);
        }finally{
                // save logs
                //Log.saveLogs();
        }
        
    }
    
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
        DeleteContentDocument batch = new DeleteContentDocument(); 
        database.executebatch(batch);
    }
 
}