/**========================================================================================
* @author : AssetInspectionControllerTest
* @description Test Class for AssetInspectionController
* Created Date: [01/04/2024]
* Created By: Gutha Yashwanth
===========================================================================================*/
@IsTest
public class AssetInspectionControllerTest {
	/**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        // Create test data
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        List<Address__c> lstAddress;
        System.runAs(testUser){
            lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            lstAddress[0].Address_Type__c ='Permanent';
            insert lstAddress;
        }
       
        Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c, Branch__c, Sector__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%']; 
        objOpportunity.Application_Number__c ='FINAPP0001';
        update objOpportunity;
        
        List<Loan_Asset__c> loanAssetList = TestDataFactory.createloanAssetRecords(1);
        loanAssetList[0].Loan__c =  objOpportunity.Id;
        insert loanAssetList;        
                
        Query_Verification__c qv = New Query_Verification__c();
        qv.Asset_Name__c = loanAssetList[0].Id;
        qv.FI_Remarks__c = 'Testing';
        insert qv;
    }
    @isTest
    static void testGetWrapperData() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c, Application_Id__c, Loan_Sanction_Date__c, 
                                          Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
            
            // Call the method to be tested
            Test.startTest();
            AssetInspectionController.AssetInspectionWrapper wrapper = AssetInspectionController.getAssetDetails(objOpportunity.Id);
            Test.stopTest();
            
            // Verify the results
            System.debug('wrapper'+ JSON.serialize(wrapper));
            System.assert(wrapper !=null ,'Asset should not be null');
            
        }       
    }
}