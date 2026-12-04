/**
 * @description       : This Batch Class is used to mark record for review
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 07-20-2023
 * @last modified by  : Rohit Goel
**/
public class DataMarkBatchJob implements Database.Batchable<sObject>,Database.Stateful {
    
    DeleteJobDetail__mdt deleteJobRecord;
    String markForReview;
    Integer failureCount=0;
    Integer recordsCount=0;
    
    
    /**
    * @description Parametrized constructor
    * @author Rohit Goel | 07-20-2023 
    * @param delJobRec 
    **/
    public DataMarkBatchJob(DeleteJobDetail__mdt delJobRec){
        deleteJobRecord = delJobRec;
        DeleteJobSettings__c deleteSettings = DeleteJobSettings__c.getOrgDefaults();
        markForReview = deleteSettings.MarkForReviewField__c;

    }
    
    /**
    * @description start method of batchable interface
    * @author Rohit Goel | 07-20-2023 
    * @param bc 
    * @return Database.QueryLocator 
    **/
    public Database.QueryLocator start(Database.BatchableContext bc){
        return Database.getQueryLocator(deleteJobRecord.query__c);
    }
    
    /**
    * @description execute method of batchable interface
    * @author Rohit Goel | 07-20-2023 
    * @param bc 
    * @param scope 
    **/
    public void execute(Database.BatchableContext bc,list<sObject> scope){              
        list<sObject> listSobjectToUpdate = new list<sObject>();
        for(sObject sObjectRecord : scope){
            sObjectRecord.put(markForReview, true);  
            listSobjectToUpdate.add(sObjectRecord);
        }
        if(!listSobjectToUpdate.isEmpty()){
            list<Database.SaveResult> saveResult =  Database.update(listSobjectToUpdate,false);
            for(Database.SaveResult res : saveResult){
                recordsCount++;
                if(!res.isSuccess()){
                    failureCount++;
                }
            }
        } 
    }
    
    /**
    * @description finish method of batchable interface
    * @author Rohit Goel | 07-20-2023 
    * @param bc 
    **/
    public void finish(Database.BatchableContext bc){
        DeleteJobsHistory__c  obj = new DeleteJobsHistory__c(Name=deleteJobRecord.MasterLabel,JobId__c=bc.getJobId(),Batch_Size__c=deleteJobRecord.BatchSize__c,ownerId=deleteJobRecord.SubmittedById__c, Failed_Records_Count__c=failureCount,Total_Records_Count__c=recordsCount);
        try{
            Insert obj; 
        }catch(System.DmlException dmlex){//send email to admin
            System.debug(LoggingLevel.INFO,'Exception is ' + dmlex.getMessage());
        }
        if(deleteJobRecord.SequenceNumber__c !=null) 
        {
            DataDeleteMasterClass.prepareNextJob(Integer.valueOf(deleteJobRecord.SequenceNumber__c));
        }
		
    }
    
}