@isTest
public class ObjectDetailSectionCmpCtrlTest {
    private static final String TEST_APP_ID = 'OBJECTDETAIL-001';
    private static final String TEST_APP_ID_LIKE = 'OBJECTDETAIL-001%';

	
    @testSetup
    public static void testSetup(){
        
        
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        
        List<User> lstSalesUser = TestDataFactory.createTestUsers('Sales', 1);
        lstSalesUser[0].isActive = true;
        insert lstSalesUser;
        
        List<Opportunity> oppList;
        System.runAs(lstSysAdminUser[0]){
        List<Branch__c> lstBranch = TestDataFactory.createBranch(1);
        insert lstBranch;
            
        oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Post Sanction';
        oppList[0].recordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Vehicle_Loan').getRecordTypeId();
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].Credit_Approver__c = lstSalesUser[0].Id;
        oppList[0].Branch__c = lstBranch[0].Id;
        oppList[0].Credit_Underwriting__c = true;
        oppList[0].Group_Exposure__c = 8000000;
        oppList[0].New_Business_Unit_Name__c = 'BAU';
        oppList[0].FCU_Vendor_Remarks__c = '';
        oppList[0].BE_Code__c = '30210';
        oppList[0].Application_Id__c = TEST_APP_ID;
        insert  oppList; 
        
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        Insert applicants;
            
        }
    }
    @isTest
   	static void testgetFieldsetMappingsMdt(){
         Test.startTest();
        try{
        	ObjectDetailSectionComponentController.getFieldsetMappingsMdt('Applicant__c','Applicant');
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
    @isTest
   	static void testgetObjectDetailsSectionMdt(){
         Test.startTest();
        try{
        	ObjectDetailSectionComponentController.getObjectDetailsSectionMdt('opportunity','ApplicantDetail');
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
    @isTest
   	static void testgetRelatedListRecords(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.getRelatedListRecords('opportunity', oppoList[0].Id , 'Applicants__r', 'Name', false);
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
    @isTest
   	static void testgetRelatedListRecords1(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.getRelatedListRecords('opportunity', oppoList[0].Id , 'test', 'Name', true);
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
     @isTest
   	static void testupdateRecords(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.updateRecords(oppoList);
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
     @isTest
   	static void testupdateRecordsException(){
        Opportunity loanInstance = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        list<Applicant__c> appList = [Select id from Applicant__c WHERE Loan__c = :loanInstance.Id LIMIT 1];
        appList[0].	Applicant_Type__c ='';
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.updateRecords(appList);
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
     @isTest
   	static void testgetFieldSetData(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.getFieldSetData('Viability_SendBack_fields', 'Viability_Template__c');
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
    @isTest
   	static void testgetFieldSetData2(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.getFieldSetData('Viability_SendBack_fields', 'Viability_Template');
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
    @isTest
   	static void testgetFieldSetDataWithStageNamePreDO(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.getFieldSetDataWithStageName(oppoList[0].Id,'Pre-DO','StageName','Loan_Asset_Send_Back_fields', 'Loan_Asset__c','Opportunity');
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    @isTest
   	static void testgetFieldSetDataWithStageNamePostSanction(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.getFieldSetDataWithStageName(oppoList[0].Id,'Post Sanction','StageName','Loan_Asset_Send_Back_fields', 'Loan_Asset__c','Opportunity');
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
    
    @isTest
   	static void testhasEditAccess(){
        list<opportunity> oppoList = [Select id from opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        Type t = Type.forName('opportunity');
            SObject sobj = (SObject)t.newInstance();
            Schema.SObjectType SObjectTypeObj = sobj.getSObjectType();
            Schema.DescribeSObjectResult DescribeSObjectResultObj = SObjectTypeObj.getDescribe();
         Test.startTest();
        try{
            ObjectDetailSectionComponentController.hasEditAccess('Viability_SendBack_fields', DescribeSObjectResultObj);
        }catch(Exception e){
             System.AssertEquals(e.getMessage(), 'Script-thrown exception');
        }
         Test.stopTest();
    }
}