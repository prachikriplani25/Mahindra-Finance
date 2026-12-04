/**
** @description This is the test class of DataDeletionUIClass
**
*/
@isTest
public class DataDeletionUIClassTest {
	
    @testSetUp
    static void insertRecords(){
       	List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        DeleteJobSettings__c deleteSettings = new DeleteJobSettings__c(MarkForReviewField__c='MarkForReview__c',MarkForDeleteField__c ='MarkForDelete__c');
        insert deleteSettings;
    }
    
    //Method to generate customMetadata Records
    static DeleteJobDetail__mdt delJobMetadataRecord(String name,String type) {
        
        DeleteJobDetail__mdt testRecord=new DeleteJobDetail__mdt();
        testRecord.DeveloperName = Name;
        testRecord.MasterLabel = Name;
        testRecord.Active__c = true;
        testRecord.BatchSize__c=200;
        testRecord.BypassTrigger__c=true;
        testRecord.Type__c=Type;
        testRecord.Criteria__c='Select Id from Account';
        testRecord.SubmittedBy__c=userInfo.getName();
        testRecord.SubmittedById__c=userInfo.getUserId();
        testRecord.SequenceNumber__c= 1;
        return testRecord;
    }
    @isTest
    static void upsertdelJobMetadataRecords(){
        List<DeleteJobDetail__mdt> testRecordList=new  List<DeleteJobDetail__mdt>();
        testRecordList.add(delJobMetadataRecord('IdentifyTestClass1','Identify'));
        testRecordList.add(delJobMetadataRecord('DeleteTestClass1','Delete'));
        testRecordList.add(delJobMetadataRecord('DeleteMarkTestClass1','Delete Marked'));
        DeleteJobDetail__mdt delJob=delJobMetadataRecord('DeleteMarkTestClass2','Delete Marked');
        delJob.Criteria__c+=' where isDeleted=false';
        testRecordList.add(delJob);
        
        System.assertEquals('Success', DataDeletionUIClass.validateQuery(testRecordList[0].Criteria__c)); 
        System.assertNotEquals('Success', DataDeletionUIClass.validateQuery('Select If from Account')); 
        
        DataDeletionUIClass.upsertMetaDataRecord(testRecordList); //To Upsert Meta Data records
        DataDeletionUIClass.reoderJobs(testRecordList); //To update sequence Number
        DataDeletionUIClass.runJob(delJob);
    }

    @isTest
    Static void testRunMarkJob(){
        DeleteJobDetail__mdt testRecord=delJobMetadataRecord('IdentifyTestClass2','Identify');
        testRecord.query__c='Select Id from Account';
        testRecord.SubmittedBy__c=userInfo.getName();
        testRecord.SubmittedById__c=userInfo.getUserId();
        String result = DataDeletionUIClass.runJob(testRecord); //To execute the Identify Job
        system.assert(result != null);
    }
    @isTest
    Static void testRunDeleteJob(){
        DeleteJobDetail__mdt testRecord=delJobMetadataRecord('DeleteTestClass2','Delete');
        testRecord.query__c='Select Id from Account';
        testRecord.SubmittedBy__c=userInfo.getName();
        testRecord.SubmittedById__c=userInfo.getUserId();
        String result = DataDeletionUIClass.runJob(testRecord); //To execute the Identify Job
        system.assert(result != null);
    }
    @isTest
    Static void testRunDeleteMarkJob(){
        DeleteJobDetail__mdt testRecord=delJobMetadataRecord('DeleteMarkTestClass3','Delete Marked');
        testRecord.query__c='Select Id from Account ';
        testRecord.SubmittedBy__c=userInfo.getName();
        testRecord.SubmittedById__c=userInfo.getUserId();
        String result = DataDeletionUIClass.runJob(testRecord); //To execute the Identify Job
        system.assert(result != null);
    }

    @isTest 
    static void testUIMethods(){
        DataDeletionUIClass.getAllObjects();
        DataDeletionUIClass.getAllFields('Account');
        DataDeletionUIClass.getJobName('testClassJob1');//Cant use assertequal as we cant deploy data and system will fetch all the actual records in the org
        List<DeleteJobDetail__mdt> result = DataDeletionUIClass.getAllJobs();//Cant use assertequal as we cant deploy data and system will fetch all the actual records in the org
        system.assert(result != null);
    }

}