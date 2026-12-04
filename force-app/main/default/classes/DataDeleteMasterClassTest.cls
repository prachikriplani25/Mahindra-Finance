/**
** @description This is the test class of DataDeleteMasterClass
**
*/
@isTest
public class DataDeleteMasterClassTest {
    
    @testSetUp
    static void insertRecords(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        Insert loanApplication;
        DeleteJobSettings__c deleteSettings = new DeleteJobSettings__c(MarkForReviewField__c='Is_Archived__c');
        insert deleteSettings;
    }

    /**
     * @description Method to generate customMetadata Records
     * @param name
     * @param type
     * @param sequenceNumber
     * @return DeleteJobDetail__mdt
     */
    static DeleteJobDetail__mdt delJobMetadataRecord(String name, String type, Integer sequenceNumber) {
        DeleteJobDetail__mdt testRecord=new DeleteJobDetail__mdt();
        testRecord.DeveloperName = Name;
        testRecord.MasterLabel = Name;
        testRecord.Active__c = true;
        testRecord.BatchSize__c=200;
        testRecord.BypassTrigger__c=true;
        testRecord.Type__c=Type;
        testRecord.Criteria__c='Select Id from Opportunity';
        testRecord.SubmittedBy__c=userInfo.getName();
        testRecord.SubmittedById__c=userInfo.getUserId();
        testRecord.query__c='Select Id from Opportunity';
        testRecord.SubmittedBy__c='';
        testRecord.SubmittedById__c='';
        testRecord.SubmittedBy__c=userInfo.getName();
        testRecord.SubmittedById__c=userInfo.getUserId();
        testRecord.SequenceNumber__c= null;
        testRecord.EmptyRecycleBin__c = TRUE;
        return testRecord;
    }
    
    @isTest
    static void executeMasterClassToIdentify(){
        List<DeleteJobDetail__mdt> testRecordList = new  List<DeleteJobDetail__mdt>();
        DeleteJobDetail__mdt testRecord = delJobMetadataRecord('IdentifyTestClass1','Identify',10);
        testRecord.SequenceNumber__c= null;
        testRecord.SubmittedById__c = null;
        testRecordList.add(testRecord);
		DataDeleteMasterClass.delJobDetailsRecListTestData=testRecordList;
        test.startTest();
        DataDeleteMasterClass dataDelMasCls=new DataDeleteMasterClass();
        Id jobId = system.schedule('TestClassMasterExecute', '0 0 * * * ? *', dataDelMasCls);
        dataDelMasCls.execute(null);
        test.stopTest();
        System.assert(jobId != null);
    }
   
    @isTest
    static void executeMasterClassToDelete(){
        List<DeleteJobDetail__mdt> testRecordList=new  List<DeleteJobDetail__mdt>();
        testRecordList.add(delJobMetadataRecord('DeleteMarkTestClass1','Delete',30));
		DataDeleteMasterClass.delJobDetailsRecListTestData=testRecordList;
        test.startTest();
        DataDeleteMasterClass dataDelMasCls=new DataDeleteMasterClass();
        Id jobId = system.schedule('TestClassMasterExecute2', '0 0 * * * ? *', dataDelMasCls);
        DataDeleteMasterClass.delJobDetailsRecListTestData = testRecordList;
        DataDeleteMasterClass.prepareNextJob(10);
        test.stopTest();
   		System.assert(jobId != null);
    }
    
    @isTest
    static void runDeleteJobsTest(){
        list<DeleteJobDetail__mdt> deleteJobDetailRecordList = [SELECT Id, Query__c,Type__c, SequenceNumber__c,BatchSize__c,MasterLabel,SubmittedById__c,EmptyRecycleBin__c  FROM DeleteJobDetail__mdt WHERE Active__c=true  WITH SECURITY_ENFORCED  ORDER BY SequenceNumber__c ASC LIMIT 1];        	
        deleteJobDetailRecordList[0].Query__c = 'Select Id from Opportunity';
        deleteJobDetailRecordList[0].EmptyRecycleBin__c = true;
         deleteJobDetailRecordList[0].SubmittedById__c = null;
        test.startTest();
        DataDeleteMasterClass.runDeleteJobs(deleteJobDetailRecordList[0]);
        
        test.stopTest();
   		System.assertEquals(0, [Select Id from Opportunity WHERE CreatedDate = TODAY ].size());
    }
    @isTest
    static void runIdentifyJobsTest(){
        List<DeleteJobDetail__mdt> testRecordList = new  List<DeleteJobDetail__mdt>();
        DeleteJobDetail__mdt testRecord = delJobMetadataRecord('IdentifyTestClass1','Identify',10);
        testRecord.EmptyRecycleBin__c = true;
        testRecord.SequenceNumber__c = 1;
        testRecord.SubmittedById__c = null;
        test.startTest();
        DataDeleteMasterClass.runMarkJobs(testRecord);
        
        test.stopTest();
   		System.assertNotEquals(0, [Select Id from Opportunity WHERE CreatedDate = TODAY ].size());
    }
    
    
}