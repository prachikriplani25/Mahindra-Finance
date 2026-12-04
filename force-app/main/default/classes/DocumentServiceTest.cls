/**
** @author		  Abdul Hussain        
** @date          29/08/2023
** @description   Test class for DocumentService class
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain          29/08/2023           				Initial Version
*/
@isTest
public class DocumentServiceTest {

    /*******************************************************************************************************
    * @description test method for data setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, null);
        lstChecklist[0].Reference_Id__c ='2837862d-53a7-4090-a0e0-6e2fec2078ff';
        insert lstChecklist;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY ];
        
        Opportunity opprt = [SELECT Id,Sanctioned_Loan_Amount__c From Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        opprt.Sanctioned_Loan_Amount__c = 1200000;
        update opprt;
        
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Test File';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
        
        List<Document_Checklist__c> docChecklistRecords = new List<Document_Checklist__c>();
		
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Name__c = 'Test File';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Loan__c = opprt.Id;
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Stage__c = 'eStamp Initiated';
        objDocChecklist.Content_Type__c = 'application/pdf';
        objDocChecklist.Is_System_Generated__c = true;
        objDocChecklist.Document_Generation_Status__c = 'Initiated';
        
        docChecklistRecords.add(objDocChecklist);
        
         Document_Checklist__c objDocChecklist1 = new Document_Checklist__c();
        objDocChecklist1.Document_Name__c = 'Test File';
        objDocChecklist1.Remarks__c = 'DMS';
        objDocChecklist1.Document_Master__c = objDocMaster.Id;
        objDocChecklist1.Loan__c = opprt.Id;
        objDocChecklist1.Applicant__c = objApplicant.Id;
        objDocChecklist1.Stage__c = 'eStamp Initiated';
        objDocChecklist1.Content_Type__c = 'application/pdf';
        objDocChecklist1.Is_System_Generated__c = true;
        objDocChecklist1.Document_Generation_Status__c = 'Initiated';
        
        docChecklistRecords.add(objDocChecklist1);
        
        Insert docChecklistRecords;       
      
    }
     /*******************************************************************************************************
    * @description to test documentservice methods
    */
    @isTest
    public static void testDocumentServiceMethods(){
       String query ;
       List<Document_Checklist__c> docChecklistRecords;
       Document_Checklist__c docChecklist = [SELECT Id,CheckList_Id__c,Loan__c From Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
       Test.startTest();
       System.runAs(new User(ID = Userinfo.getUserId())){
           query = DocumentService.generateDocumentChecklistQuery();
           docChecklistRecords = DocumentService.getDocumentChecklist(docChecklist.Loan__c,docChecklist.CheckList_Id__c);
        
       }
       Test.stopTest();
      System.assert(String.isNotBlank(query),'Result should not be blank');
      System.assert(docChecklistRecords != null && docChecklistRecords.size() > 0,'Result should not be blank');
        
    }
     /*******************************************************************************************************
    * @description to test documentservice methods
    */
    @isTest
    public static void testDocumentServiceMethods1(){
       
       List<Document_Checklist__c> docChecklistRecords;
       List<Document_Checklist__c> systemDocChecklistRecords;
       List<Document_Checklist__c> initiatedDocChecklistRecords;
       List<Document_Master__c> docMasterRecords;
       Document_Checklist__c docChecklist = [SELECT Id,CheckList_Id__c,Loan__c From Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
       Test.startTest();
       System.runAs(new User(ID = Userinfo.getUserId())){
         
           docChecklistRecords = DocumentService.getDocumentChecklistByExtId(docChecklist.CheckList_Id__c);
           systemDocChecklistRecords = DocumentService.getDocumentChecklistByAction(docChecklist.Loan__c,'Is_System_Generated__c');
           initiatedDocChecklistRecords = DocumentService.getInitiatedDocumentChecklist(docChecklist.Loan__c,'Document_Generation_Status__c');
           docMasterRecords = DocumentService.getDocumentMasters();
        
       }
       Test.stopTest();
      System.assert(docChecklistRecords != null && docChecklistRecords.size() > 0,'Result should not be blank');
      System.assert(systemDocChecklistRecords != null && systemDocChecklistRecords.size() > 0,'Result should not be blank');
      System.assert(initiatedDocChecklistRecords != null && initiatedDocChecklistRecords.size() > 0,'Result should not be blank');
      System.assert(docMasterRecords != null && docMasterRecords.size() > 0,'docMasterRecords Result should not be blank');
        
    }
    /*******************************************************************************************************
    * @description to test documentservice methods
    */
    @isTest
    public static void testDocumentServiceMethods2(){
       
       List<Document_Checklist__c> docChecklistRecords;
       String statusField;
       String fieldSetName;
       String isRequiredField;
      
       List<Document_Checklist__c> docChecklistRecordsByFieldSet;
       Document_Checklist__c docChecklist = [SELECT Id,CheckList_Id__c,Loan__c From Document_Checklist__c  WHERE CreatedDate = TODAY LIMIT 1];
       Test.startTest();
       System.runAs(new User(ID = Userinfo.getUserId())){
         
           docChecklistRecords = DocumentService.getDocumentCheckList(docChecklist.Loan__c,'Is_System_Generated__c = true',true);
           statusField =DocumentService.getStatusFieldByAction(GlobalConstants.ACTION_GENERATE_DOCUMENTS);
           statusField =DocumentService.getStatusFieldByAction(GlobalConstants.ACTION_INITIATE_ESTAMP);
           statusField =DocumentService.getStatusFieldByAction(GlobalConstants.ACTION_INITIATE_ESIGN);
           fieldSetName = DocumentService.getFieldSetByAction(GlobalConstants.ACTION_GENERATE_DOCUMENTS);
           fieldSetName = DocumentService.getFieldSetByAction(GlobalConstants.ACTION_INITIATE_ESTAMP);
           fieldSetName = DocumentService.getFieldSetByAction(GlobalConstants.ACTION_INITIATE_ESIGN);  
           isRequiredField = DocumentService.getIsRequiredFieldByAction(GlobalConstants.ACTION_GENERATE_DOCUMENTS);
           isRequiredField = DocumentService.getIsRequiredFieldByAction(GlobalConstants.ACTION_INITIATE_ESTAMP);
           isRequiredField = DocumentService.getIsRequiredFieldByAction(GlobalConstants.ACTION_INITIATE_ESIGN);
           docChecklistRecordsByFieldSet = DocumentService.getDocCheckListRecordByFieldSetName(fieldSetName,new Set<Id>{docChecklist.Id});
           
        
       }
       Test.stopTest();
      System.assert(docChecklistRecords != null && docChecklistRecords.size() > 0,'Result should not be blank');
      System.assert(docChecklistRecordsByFieldSet != null && docChecklistRecordsByFieldSet.size() > 0,'docChecklistRecordsByFieldSet should not be blank');
      System.assert(String.isNotBlank(statusField),'statusField should not be blank');
      System.assert(String.isNotBlank(fieldSetName),'fieldSetName should not be blank');
      System.assert(String.isNotBlank(isRequiredField),'isRequiredField should not be blank');
     
    }
    
    /*******************************************************************************************************
    * @description to test documentservice methods
    */
    @isTest
    public static void testDocumentServiceMethods3(){
     
       String completionStatus;
       String completionStatus2;
       List<Document_Checklist__c> docChecklistRecordsByFieldSet;
       List<Document_Checklist__c> docChecklistRecords = [SELECT Id,CheckList_Id__c,Loan__c,Document_Generation_Status__c,Document_Master__c
                                             From Document_Checklist__c WHERE CreatedDate = TODAY ];
       docChecklistRecords[0].Document_Generation_Status__c = 'Completed';
       docChecklistRecords[1].Document_Generation_Status__c = 'Completed';
       update docChecklistRecords;
        
       
        
       Test.startTest();
       System.runAs(new User(ID = Userinfo.getUserId())){
         completionStatus = DocumentService.getDocCheckListStatusByActionFOS(docChecklistRecords,
                                                                             	GlobalConstants.ACTION_GENERATE_DOCUMENTS);
         completionStatus2 = DocumentService.getDocCheckListStatusByAction(docChecklistRecords,
                                                                             	'Document_Generation_Status__c');
           
        docChecklistRecords[0].Document_Generation_Status__c = 'Document Generation - Failed';
        docChecklistRecords[1].Document_Generation_Status__c = 'Document Generation - Failed';          
        update docChecklistRecords;
           
        completionStatus = DocumentService.getDocCheckListStatusByActionFOS(docChecklistRecords,
                                                                             	GlobalConstants.ACTION_GENERATE_DOCUMENTS);
         completionStatus2 = DocumentService.getDocCheckListStatusByAction(docChecklistRecords,
                                                                             	'Document_Generation_Status__c');
           
        docChecklistRecords[1].Document_Generation_Status__c = 'Completed';          
        update docChecklistRecords;
        
        completionStatus = DocumentService.getDocCheckListStatusByActionFOS(docChecklistRecords,
                                                                             	GlobalConstants.ACTION_GENERATE_DOCUMENTS);
         completionStatus2 = DocumentService.getDocCheckListStatusByAction(docChecklistRecords,
                                                                             	'Document_Generation_Status__c');  
           
        docChecklistRecords[1].Document_Generation_Status__c = 'Initiated';          
        update docChecklistRecords;
        completionStatus2 = DocumentService.getDocCheckListStatusByAction(docChecklistRecords,
                                                                             	'Document_Generation_Status__c');  
           
        DocumentService.getDocCheckListStatusByActionFOS(null,null);
        DocumentService.getDocCheckListStatusByAction(null,null);  
       }
       Test.stopTest();
        System.assert(String.isNotBlank(completionStatus),'completionStatus should not be blank');
        System.assert(String.isNotBlank(completionStatus2),'completionStatus2 should not be blank');
     
    } 
    
    
    
    
    

}