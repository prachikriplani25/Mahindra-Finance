/**
 * @description       : Controller for LWC component deleteJob, deleteJobMainComp
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 07-20-2023
 * @last modified by  : Rohit Goel
**/
public with sharing class DataDeletionUIClass {
    
    
    /**
    * @description //To get all the objects
    * @author Rohit Goel | 07-20-2023 
    * @return map<string, string> 
    **/
	@AuraEnabled(cacheable=true)
    public static map<string, string> getAllObjects(){
        map<string, string> objectMap = new map<string, string>();
        List<String> objectNameList=new List<String>(Schema.getGlobalDescribe().keySet());
        objectNameList.sort();
        //Map<String, Schema.SObjectType> sObjects = Schema.getGlobalDescribe();
        for(String obj:objectNameList){
            //Schema.DescribeSObjectResult objResult = sObjects.get(obj).getDescribe();
            objectMap.put(obj,obj);
        }

        return objectMap;
    } 
    
 
    /**
    * @description    //To get all the fields for the object
    * @author Rohit Goel | 07-20-2023 
    * @param objName 
    * @return map<string, string> 
    **/
	@AuraEnabled(cacheable=true)
    public static map<string, string> getAllFields(String objName){
       	map<string, string> fieldNames=new map<string, string>();
        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe(); // RG renamed global_describe with globalDescribe
		List<String> objectFieldList = new List<String>(globalDescribe.get(objName).getDescribe().fields.getMap().keyset()); // RG renamed object_fields_list with objectFieldList
        objectFieldList.sort();
        for(String fName :objectFieldList){
                fieldNames.put(fName,fName);               
        }
		return fieldNames;
    }
    
    
    /**
    * @description //To validate query
    * @author Rohit Goel | 07-20-2023 
    * @param query 
    * @return String 
    **/
    @AuraEnabled(cacheable=true)
    public static String validateQuery(String query){
        try{
            //system.debug('** query'+query);
            database.query(query);
        return ('Success');
        }
        catch(Exception e){
          return e.getMessage();
        }
    }
    
   
    /**
    * @description  //To fetch the if Job Name is already present or not
    * @author Rohit Goel | 07-20-2023 
    * @param jobName 
    * @return DeleteJobDetail__mdt 
    **/
    @AuraEnabled(cacheable=true)
    public static DeleteJobDetail__mdt getJobName(String jobName){
        List<DeleteJobDetail__mdt> metdataRecordList= [select DeveloperName from DeleteJobDetail__mdt where DeveloperName=:jobName WITH SECURITY_ENFORCED limit 1];
    	return metdataRecordList.isEmpty()?null:metdataRecordList[0];
    }
    
   
    /**
    * @description  //to fetch all jobs 
    * @author Rohit Goel | 07-20-2023 
    * @return List<DeleteJobDetail__mdt> 
    **/
    @AuraEnabled(cacheable=true)
    public static List<DeleteJobDetail__mdt> getAllJobs(){
        List<DeleteJobDetail__mdt> metdataRecordList= [select Id,DeveloperName,MasterLabel,Label,Object__c,Criteria__c,Query__c,BypassTrigger__c,Type__c,EmptyRecycleBin__c,Active__c,BatchSize__c,SequenceNumber__c,SubmittedById__c,SubmittedBy__c from DeleteJobDetail__mdt WITH SECURITY_ENFORCED order by SequenceNumber__c ASC];
    	return metdataRecordList;
    }
    
  
    /**
    * @description   //to reorder the jobs
    * @author Rohit Goel | 07-20-2023 
    * @param newRecList 
    * @return String 
    **/
    @AuraEnabled
    public static String reoderJobs(List<DeleteJobDetail__mdt> newRecList){
         integer sequenceNumber=0;
        Metadata.DeployContainer mdContainer = new Metadata.DeployContainer();
        for(DeleteJobDetail__mdt newRec:newRecList){
            sequenceNumber+=1;
            Metadata.CustomMetadata metadataRec =  new Metadata.CustomMetadata();
            metadataRec.fullName = 'DeleteJobDetail__mdt.'+newRec.DeveloperName;
            metadataRec.label = newRec.MasterLabel;
            Metadata.CustomMetadataValue customField = new Metadata.CustomMetadataValue();
            
            customField.field = 'SequenceNumber__c';
            customField.value = sequenceNumber;
            metadataRec.values.add(customField);
            mdContainer.addMetadata(metadataRec);
        }
        if(!test.isRunningTest())
        {
            Id jobId = Metadata.Operations.enqueueDeployment(mdContainer, null);
        } 
        return 'success';
    }

   
    /**
    * @description  //upsert metadata records using job name(Developername)
    * @author Rohit Goel | 07-20-2023 
    * @param newRecList 
    * @return String 
    **/
    @AuraEnabled
    public static String upsertMetaDataRecord(List<DeleteJobDetail__mdt> newRecList){
        integer sequenceNumber=0;
        list<DeleteJobDetail__mdt> deleteJobDetailRecordList = [SELECT  SequenceNumber__c  FROM DeleteJobDetail__mdt WITH SECURITY_ENFORCED ORDER BY SequenceNumber__c DESC LIMIT 1];     
        if(!deleteJobDetailRecordList.isEmpty())
        {
            sequenceNumber=Integer.valueOf(deleteJobDetailRecordList[0].SequenceNumber__c);
        }
            
        Metadata.DeployContainer mdContainer = new Metadata.DeployContainer();
        for(DeleteJobDetail__mdt newRec:newRecList){
            sequenceNumber+=1;
            Metadata.CustomMetadata metadataRec =  new Metadata.CustomMetadata();
            metadataRec.fullName = 'DeleteJobDetail__mdt.'+newRec.MasterLabel;
            metadataRec.label = newRec.MasterLabel;
            Metadata.CustomMetadataValue customField = new Metadata.CustomMetadataValue();
            
            customField.field = 'Active__c';
            customField.value = newRec.Active__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'BatchSize__c';
            customField.value = newRec.BatchSize__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'BypassTrigger__c';
            customField.value = newRec.BypassTrigger__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'SubmittedById__c';
            customField.value = userInfo.getUserId();
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'SubmittedBy__c';
            customField.value = userInfo.getName();
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'EmptyRecycleBin__c';
            customField.value = (newRec.Type__c=='Identify')?false:newRec.EmptyRecycleBin__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'EmptyRecycleBin__c';
            customField.value = (newRec.Type__c=='Identify')?false:newRec.EmptyRecycleBin__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'Type__c';
            customField.value = newRec.Type__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'Object__c';
            customField.value = newRec.Object__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'Criteria__c';
            customField.value = newRec.Criteria__c;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'SequenceNumber__c';
            customField.value = (newRec.SequenceNumber__c!=null)?newRec.SequenceNumber__c:sequenceNumber;
            metadataRec.values.add(customField);
            
            customField = new Metadata.CustomMetadataValue();
            customField.field = 'Query__c';
            DeleteJobSettings__c deleteSettings = DeleteJobSettings__c.getOrgDefaults();
			if(newRec.Type__c=='Delete'){
                customField.value = newRec.Criteria__c;
                metadataRec.values.add(customField);
            }else if(newRec.Type__c=='Delete Marked'){
                String markForDelete = deleteSettings.MarkForDeleteField__c;                                
                if(newRec.Criteria__c.contains(' where ') )
                    {
                        customField.value = newRec.Criteria__c+ 'and '+markForDelete+'=true';
                    }
                else 
                    {
                        customField.value = newRec.Criteria__c+ ' where '+markForDelete+'=true';
                    }
                metadataRec.values.add(customField);
            }else if(newRec.Type__c=='Identify'){
                if(newRec.Criteria__c.contains(' where ')) 
                {
                    customField.value = newRec.Criteria__c+ 'and '+deleteSettings.MarkForReviewField__c+'=false';
                }
                else 
                {
                    customField.value = newRec.Criteria__c+ ' where '+deleteSettings.MarkForReviewField__c+'=false';
                }
                metadataRec.values.add(customField);
            }
            
            mdContainer.addMetadata(metadataRec);
        }
        if(!test.isRunningTest())
        {
            Id jobId = Metadata.Operations.enqueueDeployment(mdContainer, null);
        }
        return 'success';
    }
    
   
    /**
    * @description  //To execute the job
    * @author Rohit Goel | 07-20-2023 
    * @param deleteJobDetailRecord 
    * @return String 
    **/
    @AuraEnabled
    public static String runJob(DeleteJobDetail__mdt deleteJobDetailRecord){
        System.debug(LoggingLevel.INFO,'deleteJobDetailRecord---->'+deleteJobDetailRecord);
        deleteJobDetailRecord.SequenceNumber__c=null;
        System.debug(LoggingLevel.INFO,'deleteJobDetailRecord.SequenceNumber__c---->'+deleteJobDetailRecord.SequenceNumber__c);
        if(deleteJobDetailRecord!=null && deleteJobDetailRecord.Query__c!=null && deleteJobDetailRecord.Query__c!=''){
            if(deleteJobDetailRecord.Type__c=='Identify'){
                DataDeleteMasterClass.runMarkJobs(deleteJobDetailRecord);
            }else if(deleteJobDetailRecord.Type__c=='Delete' || deleteJobDetailRecord.Type__c=='Delete Marked'){
                DataDeleteMasterClass.runDeleteJobs(deleteJobDetailRecord);
            }
            return 'Batch Job Submitted';
        }
        return 'Please check the Job Details';
    }
}