/**
 * @description       : Schedulable class for DataMarkBatchJob / DataDeleteBatchJob
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 07-20-2023
 * @last modified by  : Rohit Goel
**/
public without sharing class DataDeleteMasterClass implements Schedulable{
    @testVisible static List<DeleteJobDetail__mdt> delJobDetailsRecListTestData=new List<DeleteJobDetail__mdt>();
    
    /**
    * @description execute method of schedulable interface
    * @author Rohit Goel | 07-20-2023 
    * @param sc 
    **/
    public void execute(SchedulableContext sc){
        list<DeleteJobDetail__mdt> deleteJobDetailRecordList = [SELECT Id, Query__c, SequenceNumber__c,Type__c,BatchSize__c,MasterLabel,SubmittedById__c,EmptyRecycleBin__c  FROM DeleteJobDetail__mdt WHERE Active__c=true WITH SYSTEM_MODE  ORDER BY SequenceNumber__c ASC LIMIT 1 ];        	                
        if(test.isRunningTest()) 
        {
            deleteJobDetailRecordList=DataDeleteMasterClass.delJobDetailsRecListTestData;
        }
        if(!deleteJobDetailRecordList.isEmpty()){
            if(deleteJobDetailRecordList[0].Type__c=='Identify') 
            {
                runMarkJobs(deleteJobDetailRecordList[0]);
            }
            else if(deleteJobDetailRecordList[0].Type__c=='Delete' || deleteJobDetailRecordList[0].Type__c=='Delete Marked') 
            {
                runDeleteJobs(deleteJobDetailRecordList[0]);
            }
        }        
    }

    /**
    * @description  // This method is invoked from the batch class to run the batches sequentially using the sequence number
    * @author Rohit Goel | 07-20-2023 
    * @param sNumber 
    **/
    public static void prepareNextJob(Integer sNumber){
        list<DeleteJobDetail__mdt> deleteJobDetailRecordList = [SELECT Id, Query__c,Type__c, SequenceNumber__c,BatchSize__c,MasterLabel,SubmittedById__c,EmptyRecycleBin__c  FROM DeleteJobDetail__mdt WHERE Active__c=true AND SequenceNumber__c>:sNumber WITH SECURITY_ENFORCED  ORDER BY SequenceNumber__c ASC LIMIT 1];        	
        if(test.isRunningTest()) 
        {
            deleteJobDetailRecordList=delJobDetailsRecListTestData;
        }
        if(!deleteJobDetailRecordList.isEmpty()){
            if(deleteJobDetailRecordList[0].Type__c=='Identify') 
            {
                runMarkJobs(deleteJobDetailRecordList[0]);

            }
            else if(deleteJobDetailRecordList[0].Type__c=='Delete' || deleteJobDetailRecordList[0].Type__c=='Delete Marked') 
            {
                runDeleteJobs(deleteJobDetailRecordList[0]);
            }
        }
    }   
    
    
    
    /**
    * @description // This method contains the logic to invoke the batch job for delete
    * @author Rohit Goel | 07-20-2023 
    * @param deleteJobDetailRecord 
    **/
    public static void runDeleteJobs(DeleteJobDetail__mdt deleteJobDetailRecord){    
            DataDeleteBatchJob obj = new DataDeleteBatchJob(deleteJobDetailRecord);
            Database.executeBatch(obj,Integer.ValueOf(deleteJobDetailRecord.BatchSize__c));             
    }

    /**
    * @description  //This method contains the logic to invoke the batch jobs to mark the records for review
    * @author Rohit Goel | 07-20-2023 
    * @param deleteJobDetailRecord 
    **/
    public static void runMarkJobs(DeleteJobDetail__mdt deleteJobDetailRecord){ 
            System.debug(LoggingLevel.INFO,'SVK deleteJobDetailRecord : '+deleteJobDetailRecord.Query__c);
            DataMarkBatchJob obj = new DataMarkBatchJob(deleteJobDetailRecord);
            Database.executeBatch(obj,Integer.ValueOf(deleteJobDetailRecord.BatchSize__c));
    }
}