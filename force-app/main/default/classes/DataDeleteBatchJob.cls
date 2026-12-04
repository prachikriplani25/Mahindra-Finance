/**
 * @description       : This is a batch class
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 07-20-2023
 * @last modified by  : Rohit Goel
**/
public class DataDeleteBatchJob implements Database.Batchable<sObject>,Database.Stateful {
    
    DeleteJobDetail__mdt deleteJobRecord;
    Integer failureCount=0;
    Integer recordsCount=0;
    
    /**
    * @description Parameterized constructor
    * @author Rohit Goel | 07-20-2023 
    * @param delJobRec 
    **/
    public DataDeleteBatchJob(DeleteJobDetail__mdt delJobRec){
		deleteJobRecord=delJobRec;
    }
    
    /**
    * @description Batchable interface start method
    * @author Rohit Goel | 07-20-2023 
    * @param bc 
    * @return Database.QueryLocator 
    **/
    public Database.QueryLocator start(Database.BatchableContext bc){
        return Database.getQueryLocator(deleteJobRecord.query__c);
    }
    
    /**
    * @description Batchable execute method
    * @author Rohit Goel | 07-20-2023 
    * @param bc 
    * @param scope 
    **/
    public void execute(Database.BatchableContext bc,list<sObject> scope){
        list<Database.DeleteResult > deleteResult =Database.delete(scope,false);
        for(Database.DeleteResult res : deleteResult){
            recordsCount++;
            if(!res.isSuccess()){
                failureCount++;
            }
        }
        if(deleteJobRecord.EmptyRecycleBin__c){
            DataBase.emptyRecycleBin(scope);
        } 

    }
    
    /**
    * @description Finish method of batchable interface
    * @author Rohit Goel | 07-20-2023 
    * @param bc 
    **/
    public void finish(Database.BatchableContext bc){
       
        DeleteJobsHistory__c  obj = new DeleteJobsHistory__c(Name=deleteJobRecord.MasterLabel,JobId__c=bc.getJobId(),Batch_Size__c=deleteJobRecord.BatchSize__c,ownerId=deleteJobRecord.SubmittedById__c, Failed_Records_Count__c=failureCount,Total_Records_Count__c=recordsCount);
        try{
            
            Insert obj; 
        }catch(Exception dmlex){//send email to admin
            system.debug(LoggingLeveL.INFO,dmlex);
        }
        if(deleteJobRecord.SequenceNumber__c !=null){
            DataDeleteMasterClass.prepareNextJob(Integer.valueOf(deleteJobRecord.SequenceNumber__c));
        } 
    }

}