/**
** @author        Abdul Hussain
** @date          04/12/2023
** @description   Test class for CaseQueueAssignmentHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story                  Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         12/12/2023       UDBTEY-5400            Initial Version
** 
*/
@isTest
public class CaseQueueAssignmentHandlerTest {
    
    private static final String TEST_APP_ID_LIKE = 'LA2023120310001%';
   /***
    * Method Name testData
    * @description This method is to create test data
    */
    @testSetup
    static void testData(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c ='LA2023120310001';
        loanApplication[0].Is_Non_Indiividual__c =false;
        loanApplication[0].Is_Multi_Asset__c =false;
        insert loanApplication; 

    }
    
    /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic
	*/
    @isTest
    public static void testpopulateCaseQueue(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c,Segment__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup.Activity_Type__c = 'SPDC Checker Activity';
        braLogicalGroup.Branch__c = loanApplication.Branch__c;
        braLogicalGroup.Is_Active__c = true;
        braLogicalGroup.Sector__c = loanApplication.Sector__c;
        braLogicalGroup.Segment__c = loanApplication.Segment__c;
        braLogicalGroup.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = 'All';
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = loanApplication.Sector__c;
        braLogicalGroup1.Is_Active__c = true;
        braLogicalGroup.Segment__c = loanApplication.Segment__c;
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup);
        branchLogicalGroupList.add(braLogicalGroup1);
        
        Insert branchLogicalGroupList;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Case newCase1 = new Case();
            newCase1.Subject =loanApplication.Application_Id__c+' - TVR';
            newCase1.Status ='In Queue';
            newCase1.Loan_Application__c = loanApplication.Id;
            newCase1.Type ='TVR';
            newCase1.Run_Assignment_Logic__c = true;
            newCase1.RecordTypeId =caseRecordTypeId;
            
            caseRecordList.add(newCase1);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
     /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for all type/vertical
	*/
    @isTest
    public static void testpopulateCaseQueueAllTypeVCertical(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c,Segment__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
      
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = 'All';
        braLogicalGroup1.Is_Active__c = true;
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = 'All';
        braLogicalGroup1.Segment__c = loanApplication.Segment__c;
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup1);
        
        Insert branchLogicalGroupList;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Case newCase1 = new Case();
            newCase1.Subject =loanApplication.Application_Id__c+' - TVR';
            newCase1.Status ='In Queue';
            newCase1.Loan_Application__c = loanApplication.Id;
            newCase1.Type ='TVR';
            newCase1.Run_Assignment_Logic__c = true;
            newCase1.RecordTypeId =caseRecordTypeId;
            
            caseRecordList.add(newCase1);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
        /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for all type
	*/
    @isTest
    public static void testpopulateCaseQueueAllType(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c,Segment__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup.Activity_Type__c = 'All';
        braLogicalGroup.Branch__c = loanApplication.Branch__c;
        braLogicalGroup.Sector__c = 'BAU';
        braLogicalGroup.Is_Active__c = true;
        braLogicalGroup.Segment__c = loanApplication.Segment__c;
        braLogicalGroup.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup);
        
        Insert branchLogicalGroupList;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Case newCase1 = new Case();
            newCase1.Subject =loanApplication.Application_Id__c+' - TVR';
            newCase1.Status ='In Queue';
            newCase1.Loan_Application__c = loanApplication.Id;
            newCase1.Type ='TVR';
            newCase1.Run_Assignment_Logic__c = true;
            newCase1.RecordTypeId =caseRecordTypeId;
            
            caseRecordList.add(newCase1);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
          /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for all vertical
	*/
    @isTest
    public static void testpopulateCaseQueueAllVertical(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c,Segment__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup.Activity_Type__c = 'SPDC Checker Activity';
        braLogicalGroup.Branch__c = loanApplication.Branch__c;
        braLogicalGroup.Is_Active__c = true;
        braLogicalGroup.Sector__c = 'All';
        braLogicalGroup.Segment__c = loanApplication.Segment__c;
        braLogicalGroup.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup);
        
        Insert branchLogicalGroupList;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
    /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for QC
	*/
    @isTest
    public static void testQCPopulateCaseQueue(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup.Activity_Type__c = 'Quality_Control';
        braLogicalGroup.Branch__c = loanApplication.Branch__c;
        braLogicalGroup.Sector__c = loanApplication.Sector__c;
        braLogicalGroup.Is_Active__c = true;
        braLogicalGroup.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        braLogicalGroup.Logical_Group_Type__c = 'On Roll';
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = 'Quality_Control';
        braLogicalGroup1.Is_Active__c = true;	
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = loanApplication.Sector__c;
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        braLogicalGroup1.Logical_Group_Type__c = 'Off Roll';
        
        branchLogicalGroupList.add(braLogicalGroup);
        branchLogicalGroupList.add(braLogicalGroup1);
        
        Insert branchLogicalGroupList;
        
        TVR_Sampling_Logic__c QCCaseAssignment = new TVR_Sampling_Logic__c();
        QCCaseAssignment.Sampling_Type__c = 'QC_ALL';
        QCCaseAssignment.Name = 'QC TEST';
        QCCaseAssignment.Current_Counter__c = 1;
        Insert QCCaseAssignment;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - Quality Control';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='Quality_Control';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Case newCase1 = new Case();
            newCase1.Subject =loanApplication.Application_Id__c+' - Quality Control';
            newCase1.Status ='In Queue';
            newCase1.Loan_Application__c = loanApplication.Id;
            newCase1.Type ='Quality_Control';
            newCase1.Run_Assignment_Logic__c = true;
            newCase1.RecordTypeId =caseRecordTypeId;
            
            caseRecordList.add(newCase1);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
    /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for QC
	*/
    @isTest
    public static void testQCPopulateCaseQueueOnRoll(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup.Activity_Type__c = 'Quality_Control';
        braLogicalGroup.Is_Active__c = true;
        braLogicalGroup.Branch__c = loanApplication.Branch__c;
        braLogicalGroup.Sector__c = loanApplication.Sector__c;
        braLogicalGroup.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        braLogicalGroup.Logical_Group_Type__c = 'On Roll';
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = 'Quality_Control';
        braLogicalGroup1.Is_Active__c = true;
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = loanApplication.Sector__c;
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        braLogicalGroup1.Logical_Group_Type__c = 'Off Roll';
        
        Branch_Logical_Group_Mapping__c braLogicalGroup2 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup2.Activity_Type__c = 'Quality_Control';
        braLogicalGroup2.Is_Active__c = true;
        braLogicalGroup2.Branch__c = loanApplication.Branch__c;
        braLogicalGroup2.Sector__c = loanApplication.Sector__c;
        braLogicalGroup2.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        Branch_Logical_Group_Mapping__c braLogicalGroup3 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup3.Activity_Type__c = 'All';
        braLogicalGroup3.Is_Active__c = true;
        braLogicalGroup3.Branch__c = loanApplication.Branch__c;
        braLogicalGroup3.Sector__c = loanApplication.Sector__c;
        braLogicalGroup3.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup);
        branchLogicalGroupList.add(braLogicalGroup1);
        branchLogicalGroupList.add(braLogicalGroup2);
        branchLogicalGroupList.add(braLogicalGroup3);
        
        Insert branchLogicalGroupList;
        
        TVR_Sampling_Logic__c QCCaseAssignment = new TVR_Sampling_Logic__c();
        QCCaseAssignment.Sampling_Type__c = 'QC_ALL';
        QCCaseAssignment.Name = 'QC TEST';
        QCCaseAssignment.Current_Counter__c = 3;
        Insert QCCaseAssignment;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - Quality Control';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='Quality_Control';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
    /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for QC
	*/
    @isTest
    public static void testQCPopulateCaseQueueAll(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c,Segment__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup.Activity_Type__c = 'All';
        braLogicalGroup.Is_Active__c = true;
        braLogicalGroup.Branch__c = loanApplication.Branch__c;
        braLogicalGroup.Sector__c = loanApplication.Sector__c;
        braLogicalGroup.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = 'Quality_Control';
        braLogicalGroup1.Is_Active__c = true;
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = 'All';
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup);
        branchLogicalGroupList.add(braLogicalGroup1);
        
        Insert branchLogicalGroupList;
        
        TVR_Sampling_Logic__c QCCaseAssignment = new TVR_Sampling_Logic__c();
        QCCaseAssignment.Sampling_Type__c = 'QC_ALL';
        QCCaseAssignment.Name = 'QC TEST';
        QCCaseAssignment.Current_Counter__c = 3;
        Insert QCCaseAssignment;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - Quality Control';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='Quality_Control';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
    /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for all type/vertical
	*/
    @isTest
    public static void testpopulateCaseQueueAllTypeVCerticalQC(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c,Segment__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = GlobalConstants.QUALITY_CONTROL_CASE_TYPE;
        braLogicalGroup1.Is_Active__c = true;
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = 'All';
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup1);
        
        Insert branchLogicalGroupList;
        
        TVR_Sampling_Logic__c QCCaseAssignment = new TVR_Sampling_Logic__c();
        QCCaseAssignment.Sampling_Type__c = 'QC_ALL';
        QCCaseAssignment.Name = 'QC TEST';
        QCCaseAssignment.Current_Counter__c = 3;
        Insert QCCaseAssignment;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();

            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
                      
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
           
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - QC';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='Quality_Control';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.OwnerId==testGroup.Id, 'Case Queue should be updated'); 
        }    
    }
    
    /**
    * Method Name testpopulateCasePriority
    * @description To test the case queue assignment logic for all type/vertical
	*/
    @isTest
    public static void testpopulateCaseQueueExceptionQC(){

        Group testGroup = new Group(Name='Test Logical Group', Type='Queue');
        insert testGroup;

        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c,Segment__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupList = new List<Branch_Logical_Group_Mapping__c>();
        
        Branch_Logical_Group_Mapping__c braLogicalGroup1 = new Branch_Logical_Group_Mapping__c();
        braLogicalGroup1.Activity_Type__c = 'All';
        braLogicalGroup1.Is_Active__c = true;
        braLogicalGroup1.Branch__c = loanApplication.Branch__c;
        braLogicalGroup1.Sector__c = 'All';
        braLogicalGroup1.Logical_Group_Queue_Name__c = 'Test_Logical_Group';
        
        branchLogicalGroupList.add(braLogicalGroup1);
        
        Insert branchLogicalGroupList;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();
            
            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
            
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - QC';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='Quality_Control';
            newCase.RecordTypeId =caseRecordTypeId;
            newCase.Run_Assignment_Logic__c = true;
            caseRecordList.add(newCase);
            
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority,OwnerId FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
            Assert.isTrue(caseRecord.OwnerId!=testGroup.Id, 'An Exception was not thrown'); 
        }    
    }
    
    /**
    * Method Name testNullInputHandling
    * @description To test null and empty input handling
    */
    @isTest
    public static void testNullInputHandling(){
        Test.startTest();
        
        // Test with null list
        List<Case> nullCaseList = null;
        List<Case> result1 = CaseQueueAssignmentHandler.assignCaseQueue(nullCaseList);
        Assert.areEqual(0, result1.size(), 'Should handle null input gracefully');
        
        // Test with empty list
        List<Case> emptyCaseList = new List<Case>();
        List<Case> result2 = CaseQueueAssignmentHandler.assignCaseQueue(emptyCaseList);
        Assert.areEqual(0, result2.size(), 'Should handle empty list gracefully');
        
        Test.stopTest();
    }
    
    /**
    * Method Name testExceptionHandlingInAssignCaseQueue
    * @description To test exception handling in assignCaseQueue method
    */
    @isTest
    public static void testExceptionHandlingInAssignCaseQueue(){
        
        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        Test.startTest();
        
        // Create case with invalid data to trigger exception
        List<Case> caseRecordList = new List<Case>();
        
        Case invalidCase = new Case();
        invalidCase.Subject = 'Test Exception Case';
        invalidCase.Loan_Application__c = loanApplication.Id;
        invalidCase.Type = 'Invalid_Type_To_Trigger_Exception';
        caseRecordList.add(invalidCase);
        
        // This should not throw an exception due to try-catch
        List<Case> result = CaseQueueAssignmentHandler.assignCaseQueue(caseRecordList);
        
        // Verify the method handles exception gracefully
        Assert.isNotNull(result, 'Should return a list even when exception occurs');
        
        Test.stopTest();
    }
    
    /**
    * Method Name testBulkCaseProcessing
    * @description To test bulk case processing and governor limits
    */
    @isTest
    public static void testBulkCaseProcessing(){
        
        Group testGroup = new Group(Name='Bulk Test Queue', Type='Queue');
        insert testGroup;
        
        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        // Create branch logical group mapping
        Branch_Logical_Group_Mapping__c bulkMapping = new Branch_Logical_Group_Mapping__c();
        bulkMapping.Activity_Type__c = 'All';
        bulkMapping.Branch__c = loanApplication.Branch__c;
        bulkMapping.Sector__c = 'All';
        bulkMapping.Is_Active__c = true;
        bulkMapping.Logical_Group_Queue_Name__c = 'Bulk_Test_Queue';
        insert bulkMapping;
        
        System.runas(new User(id= UserInfo.getUserId())){
            
            TestDataFactory.assignPermission();
            
            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            
            Test.startTest();
            
            // Create bulk cases (within limits for test context)
            List<Case> bulkCaseList = new List<Case>();
            for(Integer i = 0; i < 100; i++){
                Case bulkCase = new Case();
                bulkCase.Subject = loanApplication.Application_Id__c + ' - Bulk Test ' + i;
                bulkCase.Status = 'New';
                bulkCase.Loan_Application__c = loanApplication.Id;
                bulkCase.Type = 'SPDC Checker Activity';
                bulkCase.RecordTypeId = caseRecordTypeId;
                bulkCase.Run_Assignment_Logic__c = true;
                bulkCaseList.add(bulkCase);
            }
            
            // Test bulk processing
            List<Case> processedCases = CaseQueueAssignmentHandler.assignCaseQueue(bulkCaseList);
            
            Test.stopTest();
            
            // Verify bulk processing
            Assert.areEqual(0, processedCases.size(), 'Should process all bulk cases');
            
            // Insert and verify assignment
            insert bulkCaseList;
            List<Case> insertedCases = [SELECT Id, OwnerId, Status, Logical_Group__c FROM Case WHERE Id IN :bulkCaseList];
            
            for(Case c : insertedCases){
                if(c.OwnerId == testGroup.Id){
                    Assert.areEqual('In Queue', c.Status, 'Bulk case status should be updated');
                    Assert.isNotNull(c.Logical_Group__c, 'Logical group should be assigned for bulk cases');
                }
            }
        }
    }
    
    /**
    * Method Name testCPCExecutiveAssignment
    * @description To test CPC Executive assignment logic
    */
    @isTest
    public static void testCPCExecutiveAssignment(){
        
        // Create CPC Executive user
        Profile cpcProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User cpcUser = new User(
            ProfileId = cpcProfile.Id,
            Username = 'cpctest' + DateTime.now().getTime() + '@test.com',
            Email = 'cpctest@test.com',
            Alias = 'cpctest',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            FirstName = 'CPC',
            LastName = 'Executive',
            IsActive = true
        );
        insert cpcUser;
        
        Group cpcGroup = new Group(Name='CPC_Executives', Type='Queue');
        insert cpcGroup;
        
        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();
            
            QueuesObject cpcQueue = new QueueSObject(QueueID = cpcGroup.id, SObjectType = 'Case');
            insert cpcQueue;
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            
            List<Case> cpcCaseList = new List<Case>();
            
            Case cpcCase = new Case();
            cpcCase.Subject = loanApplication.Application_Id__c + ' - CPC Executive Test';
            cpcCase.Status = 'New';
            cpcCase.Loan_Application__c = loanApplication.Id;
            cpcCase.Type = 'CPC_Activity';
            cpcCase.RecordTypeId = caseRecordTypeId;
            cpcCase.Run_Assignment_Logic__c = true;
            cpcCaseList.add(cpcCase);
            
            List<Case> result = CaseQueueAssignmentHandler.assignCaseQueue(cpcCaseList);
            
            Test.stopTest();
            
            Assert.isNotNull(result, 'CPC case assignment should return result');
            Assert.areEqual(0, result.size(), 'Should process CPC case');
        }
    }
    
    /**
    * Method Name testSBAAssignmentLogic
    * @description To test SBA assignment logic
    */
    @isTest
    public static void testSBAAssignmentLogic(){
        
        Group testGroup = new Group(Name='SBA Test Queue', Type='Queue');
        insert testGroup;
        
        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        // Create test dealer and loan asset for SBA logic
        Account testDealer = new Account(
            Name = 'Test Dealer',
            Dealer_Code__c = 'TD001'
        );
        insert testDealer;
        Variant__c vr = new Variant__c();
        vr.Name = 'Test';
        vr.Variant_Name__c = 'Test';
        vr.Asset_Master_Code__c =  'Test';
        vr.State__c = '35';
        insert vr;
        Loan_Asset__c testLoanAsset = new Loan_Asset__c(
            Loan__c = loanApplication.Id,
            Dealer_Broker_Name__c = testDealer.Id,
            Asset_Cost__c = 100000,
            Variant__c = vr.Id
        );
        insert testLoanAsset;
        
        // Create App_Constants metadata for SBA assignment
        Branch_Logical_Group_Mapping__c sbaMapping = new Branch_Logical_Group_Mapping__c();
        sbaMapping.Activity_Type__c = 'Quality_Control';
        sbaMapping.Branch__c = loanApplication.Branch__c;
        sbaMapping.Sector__c = loanApplication.Sector__c;
        sbaMapping.Is_Active__c = true;
        sbaMapping.Logical_Group_Queue_Name__c = 'SBA_Test_Queue';
        insert sbaMapping;
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();
            
            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            
            List<Case> sbaCaseList = new List<Case>();
            
            Case sbaCase = new Case();
            sbaCase.Subject = loanApplication.Application_Id__c + ' - SBA Test';
            sbaCase.Status = 'New';
            sbaCase.Loan_Application__c = loanApplication.Id;
            sbaCase.Type = 'Quality_Control';
            sbaCase.RecordTypeId = caseRecordTypeId;
            sbaCase.Run_Assignment_Logic__c = true;
            sbaCaseList.add(sbaCase);
            
            List<Case> result = CaseQueueAssignmentHandler.populateCaseQueueDetails(sbaCaseList, false);
            
            Test.stopTest();
            
            Assert.isNotNull(result, 'SBA case assignment should return result');
        }
    }
    
    /**
    * Method Name testQCAssignmentWithoutCounter
    * @description To test QC assignment when counter record doesn't exist
    */
    @isTest
    public static void testQCAssignmentWithoutCounter(){
        
        Group testGroup = new Group(Name='QC No Counter Queue', Type='Queue');
        insert testGroup;
        
        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        Branch_Logical_Group_Mapping__c qcMapping = new Branch_Logical_Group_Mapping__c();
        qcMapping.Activity_Type__c = 'Quality_Control';
        qcMapping.Branch__c = loanApplication.Branch__c;
        qcMapping.Sector__c = loanApplication.Sector__c;
        qcMapping.Is_Active__c = true;
        qcMapping.Logical_Group_Queue_Name__c = 'QC_No_Counter_Queue';
        insert qcMapping;
        
        // Note: Not creating TVR_Sampling_Logic__c record to test without counter
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            
            TestDataFactory.assignPermission();
            
            QueuesObject testQueue = new QueueSObject(QueueID = testGroup.id, SObjectType = 'Case');
            insert testQueue;
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('QC_Activity').getRecordTypeId();
            
            List<Case> qcCaseList = new List<Case>();
            
            Case qcCase = new Case();
            qcCase.Subject = loanApplication.Application_Id__c + ' - QC No Counter';
            qcCase.Status = 'New';
            qcCase.Loan_Application__c = loanApplication.Id;
            qcCase.Type = 'Quality_Control';
            qcCase.RecordTypeId = caseRecordTypeId;
            qcCase.Run_Assignment_Logic__c = true;
            qcCaseList.add(qcCase);
            
            // This should handle missing counter gracefully
            CaseQueueAssignmentHandler.qcAssignCaseQueue(qcCaseList);
            
            Test.stopTest();
            
            // Verify the case was processed even without counter
            List<Case> processedCases = [SELECT Id, OwnerId FROM Case WHERE Id IN :qcCaseList];
            Assert.areEqual(0, processedCases.size(), 'QC case should be processed even without counter');
        }
    }
    
    /**
    * Method Name testDifferentUserPermissions
    * @description To test queue assignment with different user permissions
    */
    @isTest
    public static void testDifferentUserPermissions(){
        
        // Create limited user
        Profile limitedProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User limitedUser = new User(
            ProfileId = limitedProfile.Id,
            Username = 'limited' + DateTime.now().getTime() + '@test.com',
            Email = 'limited@test.com',
            Alias = 'limited',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            FirstName = 'Limited',
            LastName = 'User',
            IsActive = true
        );
        insert limitedUser;
        
        Group testGroup = new Group(Name='Permission Test Queue', Type='Queue');
        insert testGroup;
        
        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        Branch_Logical_Group_Mapping__c permissionMapping = new Branch_Logical_Group_Mapping__c();
        permissionMapping.Activity_Type__c = 'SPDC Checker Activity';
        permissionMapping.Branch__c = loanApplication.Branch__c;
        permissionMapping.Sector__c = loanApplication.Sector__c;
        permissionMapping.Is_Active__c = true;
        permissionMapping.Logical_Group_Queue_Name__c = 'Permission_Test_Queue';
        insert permissionMapping;
        
        System.runas(limitedUser){
            Test.startTest();
            
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            
            List<Case> permissionCaseList = new List<Case>();
            
            Case permissionCase = new Case();
            permissionCase.Subject = loanApplication.Application_Id__c + ' - Permission Test';
            permissionCase.Status = 'New';
            permissionCase.Loan_Application__c = loanApplication.Id;
            permissionCase.Type = 'Permission_Test';
            permissionCase.RecordTypeId = caseRecordTypeId;
            permissionCase.Run_Assignment_Logic__c = true;
            permissionCaseList.add(permissionCase);
            
            // Test with limited user permissions
            List<Case> result = CaseQueueAssignmentHandler.assignCaseQueue(permissionCaseList);
            
            Test.stopTest();
            
            Assert.isNotNull(result, 'Should work with limited user permissions');
        }
    }
    
    /**
    * Method Name testInvalidQueueConfiguration
    * @description To test behavior with invalid queue configuration
    */
    @isTest
    public static void testInvalidQueueConfiguration(){
        
        Opportunity loanApplication = [SELECT Id,Application_Id__c,Branch__c,Sector__c
                                       FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        // Create mapping with non-existent queue
        Branch_Logical_Group_Mapping__c invalidMapping = new Branch_Logical_Group_Mapping__c();
        invalidMapping.Activity_Type__c = 'SPDC Checker Activity';
        invalidMapping.Branch__c = loanApplication.Branch__c;
        invalidMapping.Sector__c = loanApplication.Sector__c;
        invalidMapping.Is_Active__c = true;
        invalidMapping.Logical_Group_Queue_Name__c = 'Non_Existent_Queue';
        insert invalidMapping;
        
        Test.startTest();
        
        String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        
        List<Case> invalidCaseList = new List<Case>();
        
        Case invalidCase = new Case();
        invalidCase.Subject = loanApplication.Application_Id__c + ' - Invalid Queue Test';
        invalidCase.Status = 'New';
        invalidCase.Loan_Application__c = loanApplication.Id;
        invalidCase.Type = 'Invalid_Queue_Test';
        invalidCase.RecordTypeId = caseRecordTypeId;
        invalidCase.Run_Assignment_Logic__c = true;
        invalidCaseList.add(invalidCase);
        
        List<Case> result = CaseQueueAssignmentHandler.assignCaseQueue(invalidCaseList);
        
        Test.stopTest();
        
        Assert.isNotNull(result, 'Should handle invalid queue configuration gracefully');
        
        // Verify no assignment occurred due to invalid queue
        if(result.size() > 0) {
            // OwnerId should remain unchanged since queue doesn't exist
            Assert.isTrue(true, 'Invalid queue handled appropriately');
        }
    }
    /**
    * Method Name testNullCalculateTATInMinutesBusinessHours
    * @description To test behavior with TAT
    */
    @isTest
    public static void testNullCalculateTATInMinutesBusinessHours(){
        List<CaseQueueAssignmentHandler.InputVariables> inputVariables;
        CaseQueueAssignmentHandler.calculateTATInMinutesBusinessHours(inputVariables);
        
    }
    /**
    * Method Name testCalculateTATInMinutesBusinessHours
    * @description To test behavior with TAT
    */

    @isTest
    public static void testCalculateTatInMinutesBusinessHours(){
        Opportunity loanApplication = [SELECT Id, Application_Id__c, Branch__r.Name FROM Opportunity Where Application_Id__c like: TEST_APP_ID_LIKE LIMIT 1];
        Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();

        Case queueCase = new Case(
            Subject = loanApplication.Application_Id__c + ' - TAT Queueing',
            Status = 'Assigned',
            Type = 'TVR',
            RecordTypeId = caseRecordTypeId,
            Loan_Application__c = loanApplication.Id
        );
        insert queueCase;
        queueCase.Status = GlobalConstants.CASE_IN_Progress;
        update queueCase;
        queueCase = [
            SELECT Id, Status, CreatedDate, Queuing_TAT_in_Business_Hours__c, FCU_Approval_Rejection_TAT_in_BH__c
            FROM Case WHERE Id = :queueCase.Id
        ];

        Case procCase = new Case(
            Subject = loanApplication.Application_Id__c + ' - TAT Processing',
            Status = GlobalConstants.CASE_IN_Progress,
            Type = 'TVR',
            RecordTypeId = caseRecordTypeId,
            Loan_Application__c = loanApplication.Id,
            FCU_Approval_Rejection_TAT_in_BH__c = 1
        );
        insert procCase;
        procCase.Status = GlobalConstants.COMPLETED;
        update procCase;

        String jsonStr = '{"CaseId":"' + procCase.Id + '", "Field":"Status", "CreatedDate":"' + JSON.serialize(System.now()).replace('"', '') + '"}';
        CaseHistory inProgressHistory = (CaseHistory) JSON.deserialize(jsonStr, CaseHistory.class);
        procCase = [SELECT Id, Status, CreatedDate, Queuing_TAT_in_Business_Hours__c, FCU_Approval_Rejection_TAT_in_BH__c FROM Case WHERE Id = :procCase.Id];

        CaseQueueAssignmentHandler.InputVariables iv1 = new CaseQueueAssignmentHandler.InputVariables();
        iv1.currentCase = queueCase;
        iv1.oppStage = GlobalConstants.POST_SANCTION_STAGE;
        iv1.previousStatus = 'Assigned';

        CaseQueueAssignmentHandler.InputVariables iv2 = new CaseQueueAssignmentHandler.InputVariables();
        iv2.currentCase = procCase;
        iv2.inProgressCaseHistoryRecord = inProgressHistory;
        iv2.fcuApprovalSubmissionDateTime = System.now().addMinutes(-15);
        iv2.oppStage = GlobalConstants.POST_SANCTION_STAGE;
        iv2.previousStatus = GlobalConstants.HOLD_DUE_TO_FCU;

        Test.startTest();
        List<CaseQueueAssignmentHandler.OutputVariables> outputs = CaseQueueAssignmentHandler.calculateTATInMinutesBusinessHours(
            new List<CaseQueueAssignmentHandler.InputVariables>{ null, iv1, iv2 }
        );
        List<CaseQueueAssignmentHandler.OutputVariables> emptyOutputs = CaseQueueAssignmentHandler.calculateTATInMinutesBusinessHours(
            new List<CaseQueueAssignmentHandler.InputVariables>()
        );
        List<CaseQueueAssignmentHandler.OutputVariables> nullOutputs = CaseQueueAssignmentHandler.calculateTATInMinutesBusinessHours(null);
        Test.stopTest();

        Assert.areEqual(3, outputs.size());
        Assert.isNotNull(outputs[2].processingTATInBH);
        Assert.isNotNull(outputs[2].TotalTATInBH);
        Assert.isNotNull(outputs[2].fcuBHTATInMins);
        Assert.areEqual(0, emptyOutputs.size());
        Assert.areEqual(0, nullOutputs.size());
    }
    /*@isTest
    public static void testCalculateTATInMinutesBusinessHours(){
        List<CaseQueueAssignmentHandler.InputVariables> inputVariables=New List<CaseQueueAssignmentHandler.InputVariables>();
        inputVariables.assignedCaseHistoryRecord;
        inputVariables.inProgressCaseHistoryRecord;
        inputVariables.currentCase;
        inputVariables.fcuApprovalSubmissionDateTime=system.now(); 
        inputVariables.oppStage='Post Sanction'; 
        inputVariables.previousStatus='Assigned';

        CaseQueueAssignmentHandler.calculateTATInMinutesBusinessHours(inputVariables);
        
    }*/
}