/**
** @author        Mukund Mundada
** @date          07/07/2023
** @description   This is a test class for DealerLoanApprovalLetterController
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Mukund           	07/07/2023      Initial Version
**
*/
@isTest
public class DealerLoanApprovalLetterControllerTest {
  /**
* @description : Setup method
*/ 
    @testSetup
    public static void testSetup(){
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '9001';
        insert accList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        insert loanApplication;
        List<Approval__c> approval= TestDataFactory.createApprovals(1, null, loanApplication[0].Id);
        approval[0].Approval_Status__c='Approved';
        approval[0].Approved_Date__c=system.now();
        insert approval;
        List<Loan_Asset__c> loanAsset= TestDataFactory.createloanAssetRecords(1);
        LoanAsset[0].Loan__c=loanApplication[0].Id;
        LoanAsset[0].Asset_Finance_Amount__c=15654;
        LoanAsset[0].Dealer_Broker_Name__c=accList[0].Id;
        Insert LoanAsset;
        List<Add_On_Product__c> addOnProduct= TestDataFactory.createAddOnRecords(4,loanApplication[0].Id,null);
        addOnProduct[0].Name='Accessories/Implements';
        addOnProduct[0].Loan_Asset__c=LoanAsset[0].Id;
        addOnProduct[0].Add_On_Asset_Cost__c=123456;
        addOnProduct[1].Name='Mahindra Loan Suraksha';
        addOnProduct[1].Loan_Asset__c=LoanAsset[0].Id;
        addOnProduct[1].Add_On_Asset_Cost__c=123456;
        addOnProduct[2].Name='Registration Charges';
        addOnProduct[2].Loan_Asset__c=LoanAsset[0].Id;
        addOnProduct[2].Add_On_Asset_Cost__c=123456;
        addOnProduct[3].Name='Others';
        addOnProduct[3].Loan_Asset__c=LoanAsset[0].Id;
        addOnProduct[3].Add_On_Asset_Cost__c=123456;
    }
     @isTest
    static void testGetWrapperData() {
        System.runas(new User(id = UserInfo.getUserId())){
            Opportunity objOpportunity = [SELECT Id FROM Opportunity LIMIT 1];
            // Set the parameters
            ApexPages.currentPage().getParameters().put('id', objOpportunity.Id);
            // Instantiate the controller
            DealerLoanApprovalLetterController controller = new DealerLoanApprovalLetterController();
            
            // Call the method to be tested
            Test.startTest();
            controller.getWrapperData();
            Test.stopTest();
        }
    }
}