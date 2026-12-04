/**
* @description       : Testclass for FCUAddVendorController
* @author            : Mukund Mundada
* @createdDate       : 14-12-2023
**/
@isTest
public class FCUAddVendorControllerTest {
     /**
    * @description : execute method
    */ 
     @testSetup
    public static void testSetup(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        branchList[0].Branch_City__c = 'Pune';
        branchList[0].Branch_Code__c = '087';
        branchList[0].Branch_Pincode__c  = '444303';
        branchList[0].Branch_ID__c = '2345';
        branchList[0].Name = 'XYZ';
        insert branchList;
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.Sector__c = 'BAU';
        opp.MMFSL_Executive_Name__c = 'PQR';
        opp.BE_Code__c = '123';
        opp.EMI_Frequency__c = '2';
        opp.Repayment_Mode__c = 'Cash'; 
        opp.DateTimeCreated__c = System.today();
        opp.Loan_Sanction_Date__c = Date.today();
        opp.Margin_Amount__c = 233.49;
        opp.Application_Number__c = '2345'; 
        opp.FCU_Vendor__c=UserInfo.getUserId();
        insert opp;
        
    }
    @isTest
    static void testFCUAddVendorControllerTest() { 
        Opportunity opp=[SELECT id FROM Opportunity WHERE CreatedDate = TODAY limit 1];
        Test.startTest();
        List<User> userList=FCUAddVendorController.getVendorUsers('Maharashtra',opp.Id);
        string errormsg=FCUAddVendorController.updateVendorUsers('selectedVendor','recordId');
        string msg=FCUAddVendorController.updateVendorUsers(Userinfo.getUserId(),opp.Id);
        List<Map<String, String>> fcuApprovers = FCUAddVendorController.getFCUApproverUsers('FCU_Roles_Risk_Alert');
        Test.stopTest();
        System.assertNotEquals(null, userList);
        System.assertNotEquals('Success', errormsg);
        System.assertEquals('Success', msg);
    }

    @IsTest
    static void testPdfFiles() {
        Opportunity opp=[SELECT id FROM Opportunity WHERE CreatedDate = TODAY limit 1];
        Test.startTest();
        List<ContentDocumentLink> pdfFiles = FCUAddVendorController.getPdfFiles(opp.Id);
        Test.stopTest();
        System.assertNotEquals(null, pdfFiles);
    }

}