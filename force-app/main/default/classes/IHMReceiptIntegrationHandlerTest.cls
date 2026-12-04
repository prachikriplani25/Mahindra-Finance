/**
* @author Bhavesh Sharma
* @date 13/12/2023
* @description Test class for IHMReceiptIntegrationHandlerTest
*/
@isTest
public class IHMReceiptIntegrationHandlerTest {
    /*******************************************************************************************************
* @description Test Data Setup
*/
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        System.runAs(testUser){
            Opportunity loan = TestDataFactory.createLoanApplication(1)[0];
            insert loan;
            List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            insert lstAddress;
            //Opportunity loan = [Select id, Application_Id__c, Application_Number__c From Opportunity Limit 1];
            
            system.debug('IN--testSetup '+loan.Id);

            // List<Charge_Master__c> chargMasters = TestDataFactory.createChargemasterRecords(1);
            // chargMasters[0].Charge_Code_Id__c = '111';
            // //chargMasters[0].Charge_Id__c = '5200382';
            // chargMasters[0].Charge_Id__c = '5200360';
            // insert chargMasters;

            List<Charge_Master__c> chargMasters = TestDataFactory.createChargemasterRecords(3);
            chargMasters[0].Charge_Code_Id__c = '111';
            chargMasters[1].Charge_Code_Id__c = '111';
            chargMasters[2].Charge_Code_Id__c = '111';
            chargMasters[0].Charge_Id__c = '5200360';
            chargMasters[1].Charge_Id__c = '5200382';
            chargMasters[2].Charge_Id__c = '5200380';
            insert chargMasters;
            
            List<Loan_Charge__c> charges = TestDataFactory.createLoanCharRecords(3, loan.Id, chargMasters[0].Id);
            insert charges;
            charges[1].Loan_Charge_Master__c = chargMasters[1].Id;
            charges[2].Loan_Charge_Master__c = chargMasters[2].Id;
            update charges;
            
            Bank_Branch_Master__c testRecord1 = new Bank_Branch_Master__c();
            testRecord1.IFSC_Code__c = 'ICIC0000968';
            testRecord1.Branch_Name__c = 'AHMEDGARH';
            testRecord1.Bank_Name__c = 'ICICI BANK LTD';
            testRecord1.Branch_Code__c = 'Delhi';
            insert testRecord1;
            
            Bank_Branch_Master__c testRecord2 = new Bank_Branch_Master__c();
            testRecord2.IFSC_Code__c = 'SBIN0000876';
            testRecord2.Branch_Name__c = 'MADIKERI';
            testRecord2.Bank_Name__c = 'STATE BANK OF INDIA';
            testRecord2.Branch_Code__c = 'Delhi';
            insert testRecord2;

            List<Related_Loan_Application__c> rlas = new List<Related_Loan_Application__c>();
        
            Related_Loan_Application__c rla1 = new Related_Loan_Application__c();
            rla1.Parent_Loan_Application__c = loan.Id;
            rla1.Loan_Account_Number__c = '12345AB';
            rla1.Do_Generation_Status__c = 'Do Number Generation Failed';
            rla1.Retry_Count__c = 0; 
            rlas.add(rla1);
            
            insert rlas;
            
           Integration_Master__c integMaster = TestDataFactory.createIntegrationMaster(1)[0];
            integMaster.Name = GlobalConstants.IHM_RECEIPT_MASTER;
            integMaster.Is_Mocked_Response__c = true;
			integMaster.Mock_Response__c = '{"status":"success","applicatonNumber":"'+loan.Application_Id__c+'","data":[{"loanApplicationNumber":"12345AB","receiptsDetails":[{"receiptNumber":"1000000050953","receiptDate":"2024-11-05T16:07:25.163135","voucherNumber":"JVR/Y24HT/1","type":"Reversal","totalAmount":34600.0,"instrumentType":"ELECTRONIC_FUND_TRANSFER","instrumentNumber":"32598U2430U4532B","instrumentDate":"2024-11-05T00:00:00","ifscCode":"ICIC0000968","bankName":"ICICI BANK LTD","bankBranch":"AHMEDGARH","referenceType":"Application Number","tcCode":"JVR","valueDate":"2024-11-05T16:07:24.818073","pisDate":"2024-11-05T00:00:00","pisNumber":"23580u54235","totalIhmAmount":434600.0,"amountInWords":"Rupees Four Lakh Thirty Four Thousand Six Hundred Only","balanceAmount":34600.0,"allocationBreakupDetails":[{"transactionCode":"5200360","transactionDescription":"SERVICE CHARGES","paidAmount":1000.0,"loanApplicationNumber":"12345AB"},{"transactionCode":"5200382","transactionDescription":"STAMP DUTY CHARGES","paidAmount":100.0,"loanApplicationNumber":"APP-12345"}]},{"receiptNumber":"1000000050960","receiptDate":"2024-11-06T16:09:34.834004","voucherNumber":"CAS/R24HT/5","type":"Credit","totalAmount":200.0,"instrumentType":"ELECTRONIC_FUND_TRANSFER","instrumentNumber":"23958Y2345HHU","instrumentDate":"2024-11-06T16:09:34.833991","ifscCode":"SBIN0000876","bankName":"STATE BANK OF INDIA","bankBranch":"MADIKERI","referenceType":"Application Number","tcCode":"CAS","valueDate":"2024-11-06T16:09:34.835058","pisDate":"2024-11-06T16:09:34.835193","pisNumber":"29548y4235hh","totalIhmAmount":434600.0,"amountInWords":"Rupees Four Lakh Thirty Four Thousand Six Hundred Only","balanceAmount":34400.0,"allocationBreakupDetails":[{"transactionCode":"5200380","transactionDescription":"MARGIN AMOUNT","paidAmount":200.0,"loanApplicationNumber":"12345AB"}]}]}]}';
            insert integMaster;
        }
        
        Insert TestDataFactory.createIntegrationMasterAddDMS(1);
    }
    
    /*******************************************************************************************************
* @description To test the GetIHMReceipts method in the main class
*/
    @IsTest
    public static void testGetIHMReceipts() {
        // Create test data
        Opportunity loan = [Select Id, Application_Number__c FROM Opportunity WHERE Application_Number__c = null ORDER BY CreatedDate ASC Limit 1];
        loan.Application_Number__c = '12345AB'; 
        update loan;
         
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE UserName = 'test@mmfsl.com'];
 
        // Set up mock
        Test.startTest();
        System.runAs(testUser) {
            // Call the method being tested
            List<IHMFlowAction.input> input = new List<IHMFlowAction.input>();
            input.add(new IHMFlowAction.input());
            input[0].loanId = loan.Id;
            IHMFlowAction.getIHMReceipts(input);
            IHMReceiptIntegrationHandler instence = new IHMReceiptIntegrationHandler();
            IHMReceiptIntegrationHandler.deferDML();
            instence.generateRequest(null);
            instence.dataGenerator();
            Test.stopTest();  
            
            // Verify the result
            IHM_Receipt__c receipt = [Select Id From IHM_Receipt__c WHERE Loan__c = :loan.Id Limit 1];
            System.assert(receipt != Null);
        } 
    }
}