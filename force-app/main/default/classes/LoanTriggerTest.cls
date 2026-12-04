/**
* @author Salesforce.com Foundation
* @date 2023
*
* @description LoanTriggerTest Test class for LoanTrigger
*/
@IsTest
public class LoanTriggerTest {
    
    /*******************************************************************************************************
* @description testSetup 
*/
    @testSetup
    public static void testSetup(){
        
        List<Document_Master__c> listDMs =  TestDataFactory.createDocumentMasters(3);
        List<TVR_Sampling_Logic__c> samplingLogicCustomSettingList = new List<TVR_Sampling_Logic__c>();
        listDMs[0].Active__c = true;
        listDMs[0].PDD__c = true;
        listDMs[1].Active__c = true;
        listDMs[1].PDD__c = true;
        listDMs[2].Active__c = true;
        listDMs[2].PDD__c = true;
        insert listDMs;
        
        Rule_Driver__c newRuleDriver = new Rule_Driver__c(
            Target_Value__c = 'DM_0000',
            Object_Name__c = 'Opportunity',
            Logical_Expression__c = '1 AND 2',
            Effective_From__c  = Date.today(),
            Effective_To__c = Date.today() + 10,
            Match_Criteria__c  = 'All Match',
            Configuring_For__c  = 'Document Checklist'
        );
        Insert newRuleDriver;
        
        Rule_Driver__c newRuleDriver2 = new Rule_Driver__c(
            Target_Value__c = 'DM_0001',
            Object_Name__c = 'Applicant__c',
            Logical_Expression__c = '1 AND 2',
            Effective_From__c  = Date.today(),
            Effective_To__c = Date.today() + 10,
            Match_Criteria__c  = 'All Match',
            Configuring_For__c  = 'Document Checklist'
        );
        Insert newRuleDriver2;
        
        Rule_Driver__c newRuleDriver3 = new Rule_Driver__c(
            Target_Value__c = 'DM_0002',
            Object_Name__c = 'Loan_Asset__c',
            Logical_Expression__c = '1 AND 2',
            Effective_From__c  = Date.today(),
            Effective_To__c = Date.today() + 10,
            Match_Criteria__c  = 'All Match',
            Configuring_For__c  = 'Document Checklist'
        );
        Insert newRuleDriver3;
        
        Rule_Definition__c  newRuleDef3 = new Rule_Definition__c (
            Rule_Name__c = 'Loan__r.StageName Rule',
            Sequence__c  = 1,
            Subject_Field__c  = 'Loan__r.StageName',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'Login'
        );
        Insert newRuleDef3;
        
        Rule_Definition__c  newRuleDef4 = new Rule_Definition__c (
            Rule_Name__c = 'Loan__r.Sub_Stage__c Rule',
            Sequence__c  = 2,
            Subject_Field__c  = 'Loan__r.Sub_Stage__c',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'Consent Triggered'
        );
        Insert newRuleDef4;
        
        Rule_Definition__c  newRuleDef6 = new Rule_Definition__c (
            Rule_Name__c = 'Loan__r.StageName Rule',
            Sequence__c  = 1,
            Subject_Field__c  = 'Loan__r.StageName',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'DO Issuance'
        );
        Insert newRuleDef6;
        
        Rule_Definition__c  newRuleDef5 = new Rule_Definition__c (
            Rule_Name__c = 'Loan__r.Sub_Stage__c Rule',
            Sequence__c  = 2,
            Subject_Field__c  = 'Loan__r.Sub_Stage__c',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'DO Generation'
        );
        Insert newRuleDef5;
        
        Rule_Definition__c  newRuleDef = new Rule_Definition__c (
            Rule_Name__c = 'StageName Rule',
            Sequence__c  = 1,
            Subject_Field__c  = 'StageName',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'Login'
        );
        Insert newRuleDef;
        
        Rule_Definition__c  newRuleDef2 = new Rule_Definition__c (
            Rule_Name__c = 'Sub_Stage__c Rule',
            Sequence__c  = 2,
            Subject_Field__c  = 'Sub_Stage__c',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'Consent Received'
        );
        Insert newRuleDef2;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap1 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver.Id,
            Rule_ID__c  = newRuleDef.Id
        );
        Insert newRuleMap1;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap2 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver.Id,
            Rule_ID__c  = newRuleDef2.Id
        );
        Insert newRuleMap2;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap3 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver2.Id,
            Rule_ID__c  = newRuleDef3.Id
        );
        Insert newRuleMap3;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap4 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver2.Id,
            Rule_ID__c  = newRuleDef4.Id
        );
        Insert newRuleMap4;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap5 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver3.Id,
            Rule_ID__c  = newRuleDef5.Id
        );
        Insert newRuleMap5;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap6 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver3.Id,
            Rule_ID__c  = newRuleDef6.Id
        );
        Insert newRuleMap6;
        
        
        samplingLogicCustomSettingList.add(new TVR_Sampling_Logic__c(Name = 'BAU-PV', Current_Counter__c = 0, Cut_Off_Counter__c = 11, Product__c = 'PV', Start_Count__c = 0, Vertical__c = 'BAU', Sampling_Type__c = 'CPC'));
        samplingLogicCustomSettingList.add(new TVR_Sampling_Logic__c(Name = 'BLM-PV', Current_Counter__c = 0, Cut_Off_Counter__c = 11, Product__c = 'PV', Start_Count__c = 0, Vertical__c = 'BLM', Sampling_Type__c = 'CPC'));
        samplingLogicCustomSettingList.add(new TVR_Sampling_Logic__c(Name = 'SOT-PV', Current_Counter__c = 0, Cut_Off_Counter__c = 11, Product__c = 'PV', Start_Count__c = 0, Vertical__c = 'SOT', Sampling_Type__c = 'CPC'));
        samplingLogicCustomSettingList.add(new TVR_Sampling_Logic__c(Name = 'PV-BAU-1-NEW', Current_Counter__c = 0, Cut_Off_Counter__c = 1, Product__c = 'PV', 
                                                                     Contract_Type__c = 'New', Sampling_Type__c = 'QC' ,Start_Count__c = 0, Vertical__c = 'BAU', StageName__c = 'Pre-DO'));
        insert samplingLogicCustomSettingList;
    }
    
    @IsTest
    public static void testTriggerAfterInsertTest()
    {
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            loans[0].StageName = 'Login';
            loans[0].Sub_Stage__c = 'Consent Received';
            Insert loans;
            Test.stopTest();
            List<Document_CheckList__c> dockChecklist= [Select Id, Name From Document_Checklist__c ];
            //System.Assert(dockChecklist.size() > 0, 'List must have atleast 1 record');
        }
    }
    
    @IsTest
    public static void testTriggerAfterUpdateTest()
    {
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            loans[0].StageName = 'Login';
            loans[0].Sub_Stage__c = 'Consent Received';
            Insert loans;
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1,loans[0].Id);
            Insert applicants;
            loans[0].StageName = 'Login';
            loans[0].Sub_Stage__c = 'Consent Triggered';
            update loans;
            Test.stopTest();
            List<Document_CheckList__c> dockChecklist= [Select Id, Name From Document_Checklist__c ];
            //System.Assert(dockChecklist.size() > 0, 'List must have atleast 1 record');
        }
    }
    
    @IsTest
    public static void testTriggerAfterUpdateDOTest()
    {
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            Document_Master__c deliveryMaster = TestDataFactory.createDocumentMasters(1)[0];
            deliveryMaster.Document_Name__c = 'Delivery Order';
            deliveryMaster.Document_ID__c = 'Delivery Order';
            deliveryMaster.Active__c = true;
            insert deliveryMaster;
            List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            loans[0].StageName = 'DO Issuance';
            loans[0].Sub_Stage__c = 'Do Generation';
            Insert loans;
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1,loans[0].Id);
            Insert applicants;
            List<Loan_Asset__c> assets = TestDataFactory.createloanAssetRecords(1);
            assets[0].Loan__c = loans[0].Id;
            Insert assets;
            loans[0].DO_Issuance_Date__c = Date.today();
            update loans;
            Test.stopTest();
            List<Document_CheckList__c> dockChecklist= [Select Id, Name From Document_Checklist__c ];
            System.Assert(dockChecklist.size() > 0, 'List must have atleast 1 record');
        }
    }
    
    @IsTest
    public static void testTriggerHandlerWithAplicant()
    {
        System.runas(new User(id = UserInfo.getUserId())){
            List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            loans[0].StageName = 'Login';
            loans[0].Sub_Stage__c = 'Consent Received';
            Insert loans;
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1,loans[0].Id);
            Insert applicants;
            loans[0].StageName = 'KYC';
            loans[0].Sub_Stage__c = 'eKYC';
            update loans;
            Test.startTest();
            LoanTriggerHandler loanHandler = new LoanTriggerHandler();
            Map<Id,Id> loanIdByApplicantId = new Map<Id,Id>();
            for(Applicant__c applicant : applicants){
                loanIdByApplicantId.put(applicant.Id, applicant.Loan__c);
            }

            Test.stopTest();
            List<Document_CheckList__c> dockChecklist= [Select Id, Name From Document_Checklist__c ];
            //System.Assert(dockChecklist.size() > 0, 'List must have atleast 1 record');
        }
    }

    @IsTest
    public static void testTriggerHandlerWithAPllicantDoIssuance()
    {
        System.runas(new User(id = UserInfo.getUserId())){
            List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            loans[0].Application_Id__c = 'testloan';
            loans[0].StageName = 'Login';
            loans[0].Sub_Stage__c = 'Consent Received';
            Insert loans;
            List<Applicant__c> oldApplicants = [Select Id From Applicant__c];
            delete oldApplicants;
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1,loans[0].Id);
            Insert applicants;
			List<Opportunity> oldLoans = [Select Id From Opportunity];  
            loans[0].StageName = 'DO Issuance';
            loans[0].DO_Issuance_Date__c = Date.today();
            update loans;
            Test.startTest();
            LoanTriggerHandler loanHandler = new LoanTriggerHandler();
            Map<Id,Id> loanIdByApplicantId = new Map<Id,Id>();
            for(Applicant__c applicant : applicants){
                loanIdByApplicantId.put(applicant.Id, applicant.Loan__c);
            }

            Test.stopTest();
            List<Document_CheckList__c> dockChecklist= [Select Id, Name From Document_Checklist__c ];
            //System.Assert(dockChecklist.size() > 0, 'List must have atleast 1 record');
        }
    }
    
	/**
    Method Name: testTriggerAfterInsertTVRTaskTest
    Author Name: Pragya Awasthi
    Description: To test the createTVRTask method in the handler class for insert
    */   
    @IsTest
    public static void testTriggerAfterInsertTVRTaskTest()
    {
        System.runas(new User(id = UserInfo.getUserId())){
            Map<Id, Opportunity> oldMap = new Map<Id, Opportunity>();
            Map<Id, Opportunity> newMap = new Map<Id, Opportunity>();

            List<TVR_Sampling_Logic__c> samplingLogicRecordsList = [SELECT Id, Name, Current_Counter__c, Cut_Off_Counter__c, Product__c, Start_Count__c, Vertical__c,Sampling_Type__c FROM TVR_Sampling_Logic__c];
            RecordType pvRecordType = [Select Id,Name FROM RecordType WHERE DeveloperName = 'Vehicle_Loan'];
            Test.startTest();
            List<Opportunity> loans = TestDataFactory.createLoanApplication(11);
            for(Opportunity testOppty : loans){
                  testOppty.StageName = 'Pre-DO';
                  testOppty.Sub_Stage__c = 'CPC Verification';
                  testOppty.Manual_TVR__c = true;
                  testOppty.CPC_TVR_Task_Status__c = NULL;
                  testOppty.Sector__c = 'BAU';
                  testOppty.RecordTypeId = pvRecordType.Id;
                  testOppty.Is_PreDO_Resubmitted__c = FALSE;
            }
            Insert loans;
     
            Test.stopTest();
            
            List<Case> caseList = [SELECT Id FROM Case WHERE Type ='TVR'];
            System.Assert(caseList.size() == 1, '1 task should be created');
        }
    }

	/**
    Method Name: testTriggerAfterUpdateTVRTaskTest
    Author Name: Pragya Awasthi
    Description: To test the createTVRTask method in the handler class for update
    */      
    @IsTest
    public static void testTriggerAfterUpdateTVRTaskTest(){
    System.runas(new User(id = UserInfo.getUserId())){
            Map<Id, Opportunity> oldMap = new Map<Id, Opportunity>();
            Map<Id, Opportunity> newMap = new Map<Id, Opportunity>();
			
        	
            List<TVR_Sampling_Logic__c> samplingLogicRecordsList = [SELECT Id, Name, Current_Counter__c, Cut_Off_Counter__c, Product__c, Start_Count__c, Vertical__c FROM TVR_Sampling_Logic__c];
            RecordType pvRecordType = [Select Id,Name FROM RecordType WHERE DeveloperName = 'Vehicle_Loan'];
    
        
           List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            for(Opportunity testOppty : loans){
                testOppty.StageName = 'Pre-DO';
                testOppty.Sub_Stage__c = 'CPC Verification';
                testOppty.Manual_TVR__c = true;
                testOppty.CPC_TVR_Task_Status__c = '';
                testOppty.Sector__c = 'BAU';
                testOppty.RecordTypeId = pvRecordType.Id;
                testOppty.Is_PreDO_Resubmitted__c = FALSE;
                
            }
            Insert loans;
        
        	for(Opportunity testOppty : loans){
                testOppty.StageName = 'Pre-DO';
                testOppty.Sub_Stage__c = 'CPC Verification';
            }
            //update loans;
           // updating existing cases as send back
            List<Case> caseList = [SELECT Id,RecordTypeId,Status FROM Case WHERE Type ='TVR'];
            for(Case cs : caseList){
                cs.Status = 'Send Back';
            }
            update caseList;
        
        Test.startTest();
        	// updating TVR Status as send back to create new case
     		for(Opportunity testOppty : loans){
                testOppty.StageName = 'Pre-DO';
                testOppty.Sub_Stage__c = 'CPC Verification';
                testOppty.Is_PreDO_Resubmitted__c = TRUE;
                testOppty.CPC_TVR_Task_Status__c = 'Send Back';
            }
            update loans;
        test.StopTest();
            
        
         	caseList = [SELECT Id,RecordTypeId FROM Case WHERE Type ='TVR' and Status='In Queue'];
            System.Assert(caseList.size() == 1, '1 cases should be createdas Resubmitted flag is true and marked TVR status as SendBack');
            System.Assert(caseList[0].RecordTypeId == Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId(), 'Validating Record Type Id');
    	}
    }
}