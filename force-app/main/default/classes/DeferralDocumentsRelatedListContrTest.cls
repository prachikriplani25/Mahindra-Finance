/**
** @author        
** @date         
** @description   Test class for DeferralDocumentsRelatedListController class
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         08/11/2023    UDBTEY-3940       Initial version
*/
@isTest
public  class DeferralDocumentsRelatedListContrTest {
    
    /***
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        List<User> lstSysAdminUser;
        System.runas(new User(Id = Userinfo.getUserId())){
            lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
            lstSysAdminUser[0].IsActive = true;
            insert lstSysAdminUser;
        }
        Applicant__c objApplicant;
        Branch__c branch;
        System.runAs(lstSysAdminUser[0]){
            TestDataFactory.assignPermission();
            List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            insert lstAddress;
            branch = [Select Id From Branch__c  WHERE CreatedDate = TODAY Limit 1];
            objApplicant = [Select Id,Name,Loan__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c ]; 
        	
            List<Approval_Matrix__c> lstApprovalMatrixSalesL1 = TestDataFactory.createApprovalMatrix(1,UserInfo.getUserId(),branch.Id,'Sales Underwriting','L1','BAU',2000000,4900000);
        
            List<Approval_Matrix__c> lstApprovalMatrixSalesL2 = TestDataFactory.createApprovalMatrix(1,UserInfo.getUserId(),branch.Id,'Sales Underwriting','L2','BAU',2000000,4900000);
            
            lstApprovalMatrixSalesL1.addAll(lstApprovalMatrixSalesL2);
            insert lstApprovalMatrixSalesL1;
            
             List<Opportunity> oppys = [Select Id From Opportunity Where Id = :objApplicant.Loan__c ];
                oppys[0].Credit_Approver__c = UserInfo.getUserId();
                oppys[0].StageName = 'Post Sanction'; 
                oppys[0].Sub_Stage__c = 'CPC Verification';
                oppys[0].Sector__c = 'BAU'; 
            	oppys[0].ABM_Code__c = 'abmID10';
                Update oppys;
        }
    
       
        List<Approval__c> approvals = TestDataFactory.createApprovals(1, objApplicant.Id, objApplicant.Loan__c);
        approvals[0].Type__c ='Sanction';
        approvals[0].Credit_Underwriting__c  = false;
        approvals[0].Approving_Authority_Level__c ='L2';
        approvals[0].Approval_Status__c ='Submitted';
        insert approvals; 
        
        List<Document_Master__c> documentMasters= TestDataFactory.createDocumentMasters(1);
        Insert documentMasters;
        
        List<Document_Checklist__c> documentChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id,documentMasters[0].Id);
        documentChecklist[0].Deferred__c  = true;
        documentChecklist[0].Loan__c =  objApplicant.Loan__c;
        documentChecklist[0].Approval__c = approvals[0].Id;
        Insert documentChecklist;          
        
    }
    /**
    * @description To test getDocumentChecklistRecords
    **/
    @isTest
    private static void testgetDocumentChecklistRecords(){
        User systemAdminUser = [SELECT Id From User Where Profile.Name='System Administrator' 
                                and UserName Like 'test@test%' AND IsActive = TRUE LIMIT 1 ];
         System.runas(new user(Id=systemAdminUser.Id)){
        		Test.startTest();
                Opportunity loanApplication = [SELECT Id FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
             	String result = DeferralDocumentsRelatedListController.getDocumentChecklistRecords(loanApplication.Id);
             	Map<String,Object> resultMap = (Map<String,Object>)JSON.deserializeUnTyped(result);
                Test.stopTest(); 
               //System.AssertEquals((Boolean)resultMap.get('enableEdit'), true,'should be true');
             
               List<Document_Checklist__c> documentChecklist = (List<Document_Checklist__c>)JSON.deserialize(JSON.serialize(resultMap.get('records')), List<Document_Checklist__c>.class);
             
               List<Object> fieldList = (List<Object>)resultMap.get('fieldList');
               System.assert(documentChecklist.size() >0,'size should be greater than 0');
               System.assert(fieldList.size() >0,'size should be greater than 0');
         }
    }
    
    
}