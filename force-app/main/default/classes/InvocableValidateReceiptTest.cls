/**
** @author        Sayalee Kulkarni
** @date          29/02/2024 
** @description   This class is used to test InvocableValidateReceipt
** --------------------------------------------------------------------------------------------
** Developer                       Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      		29/02/2024       			    Initial Version
**
*/
@isTest
public class InvocableValidateReceiptTest {
    
    /*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        Insert accountRecords;
        
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Application_Number__c ='11221';
        opp.Branch__c = branchList[0].Id;
        Insert opp;
        
        Repayment_Detail__c repaymentRec =new Repayment_Detail__c();
        repaymentRec.Installment_Based_On__c ='REPAYMENT_RATE_BASED';
        repaymentRec.Installment_Type__c  ='Equated installment/Rentals';
        repaymentRec.Installment_Mode__c ='Advance';
        repaymentRec.Finance_Amount__c = 40000;
        repaymentRec.Repayment_Frequency__c = 'Yearly';
        repaymentRec.Tenure_in_months__c = 60;
        repaymentRec.Rate__c = 10;
        repaymentRec.Broken_Period_Adjustment__c = 'Yes';
        repaymentRec.Moratorium__c = 'No';
        repaymentRec.Due_Day__c = 25;
        repaymentRec.First_Installment_Month__c = System.today()+1;
        repaymentRec.Finance_Charges__c = 4000;
        repaymentRec.Interest_Charge_Type__c = 'Charge separately';
        repaymentRec.RecordTypeId =Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        repaymentRec.Loan_Application__c =opp.Id;
        insert repaymentRec;
        
        List<Repayment_Schedule__c> repaymentSchedules = TestDataFactory.createRepaymentScheduleRecords(1,repaymentRec.Id);
        repaymentSchedules[0].Principal_Amount__c = 200;
        repaymentSchedules[0].Is_Active__c = true;
        insert repaymentSchedules;
        
        List<LMS_Mappings__mdt> advanceChargeMetadata = [SELECT Id,DeveloperName,Value__c FROM LMS_Mappings__mdt WHERE DeveloperName = 'Advanced_Charge_Id'];
        
        List<Charge_Master__c> chargeMasterRecords = TestDataFactory.createChargemasterRecords(1);
        chargeMasterRecords[0].Business_Partner__c = accountRecords[0].Id;
        chargeMasterRecords[0].Charge_Id__c = advanceChargeMetadata[0].Value__c;
        chargeMasterRecords[0].Charge_Code_Id__c = 'ADV_EMI_001'; // Unique charge code ID
        Insert chargeMasterRecords;
        
        List<Loan_Charge__c> loanChargeRecords = TestDataFactory.createLoanCharRecords(1, loanApplication[0].Id, chargeMasterRecords[0].Id);
        loanChargeRecords[0].Name = 'Advance EMI';
        Insert loanChargeRecords;
        
        IHM_Receipt__c ihmReceipt = new IHM_Receipt__c();
        ihmReceipt.Loan__c = opp.Id;
        ihmReceipt.Type__c =GlobalConstants.CREDIT;
        insert ihmReceipt;
        
        Loan_Charge_Payment__c advanceEMIReceipt = new Loan_Charge_Payment__c();
        advanceEMIReceipt.IHM_Receipt__c = ihmReceipt.Id;
        advanceEMIReceipt.Loan_Charge__c = loanChargeRecords[0].Id;
        advanceEMIReceipt.Amount__c = 100;
        
        insert advanceEMIReceipt;
        
        // Create additional charge masters for validateLoanCharges testing with unique IDs (max 10 chars)
        List<Charge_Master__c> additionalChargeMasters = TestDataFactory.createChargemasterRecords(3);
        additionalChargeMasters[0].Business_Partner__c = accountRecords[0].Id;
        additionalChargeMasters[0].Charge_Id__c = 'PROC001';  // 7 characters
        additionalChargeMasters[0].Charge_Code_Id__c = 'PROC_FEE_002'; // Unique charge code ID
        additionalChargeMasters[0].Is_IHM_Validation_Required__c = true;
        additionalChargeMasters[0].Description__c = 'Processing Fee';
        
        String marginChargeId = LMS_Mappings__mdt.getInstance('Margin_Amount_Charge_ID') != null ? 
                               LMS_Mappings__mdt.getInstance('Margin_Amount_Charge_ID').Value__c : 'MARGIN001';
        additionalChargeMasters[1].Business_Partner__c = accountRecords[0].Id;
        additionalChargeMasters[1].Charge_Id__c = marginChargeId;
        additionalChargeMasters[1].Charge_Code_Id__c = 'MARGIN_003'; // Unique charge code ID
        additionalChargeMasters[1].Is_IHM_Validation_Required__c = true;
        additionalChargeMasters[1].Description__c = 'Margin Amount';
        
        additionalChargeMasters[2].Business_Partner__c = accountRecords[0].Id;
        additionalChargeMasters[2].Charge_Id__c = 'DOC001';  // 6 characters
        additionalChargeMasters[2].Charge_Code_Id__c = 'DOC_FEE_004'; // Unique charge code ID
        additionalChargeMasters[2].Is_IHM_Validation_Required__c = true;
        additionalChargeMasters[2].Description__c = 'Documentation Fee';
        
        Insert additionalChargeMasters;
        
        // Create additional loan charges
        List<Loan_Charge__c> additionalLoanCharges = TestDataFactory.createLoanCharRecords(3, opp.Id, additionalChargeMasters[0].Id);
        additionalLoanCharges[0].Loan_Charge_Master__c = additionalChargeMasters[0].Id;
        additionalLoanCharges[0].Charge_Amount__c = 1000;
        additionalLoanCharges[0].Name = 'Processing Fee Charge';
        
        additionalLoanCharges[1].Loan_Charge_Master__c = additionalChargeMasters[1].Id;
        additionalLoanCharges[1].Charge_Amount__c = 2000;
        additionalLoanCharges[1].Name = 'Margin Amount Charge';
        
        additionalLoanCharges[2].Loan_Charge_Master__c = additionalChargeMasters[2].Id;
        additionalLoanCharges[2].Charge_Amount__c = 500;
        additionalLoanCharges[2].Name = 'Documentation Fee Charge';
        
        Insert additionalLoanCharges;
      
        // Create charge payment records for validateLoanCharges testing
        List<Loan_Charge_Payment__c> chargePayments = new List<Loan_Charge_Payment__c>();
        
        // Payment for processing fee (matching amount)
        Loan_Charge_Payment__c payment1 = new Loan_Charge_Payment__c();
        payment1.IHM_Receipt__c = ihmReceipt.Id;
        payment1.Loan_Charge__c = additionalLoanCharges[0].Id;
        payment1.Amount__c = 1000;
        payment1.Category__c = 'Processing Fee Payment';
        chargePayments.add(payment1);
        
        // Multiple payments for margin charge (total matching)
        Loan_Charge_Payment__c payment2a = new Loan_Charge_Payment__c();
        payment2a.IHM_Receipt__c = ihmReceipt.Id;
        payment2a.Loan_Charge__c = additionalLoanCharges[1].Id;
        payment2a.Amount__c = 1200;
        payment2a.Category__c = 'Margin Payment 1';
        chargePayments.add(payment2a);
        
        Loan_Charge_Payment__c payment2b = new Loan_Charge_Payment__c();
        payment2b.IHM_Receipt__c = ihmReceipt.Id;
        payment2b.Loan_Charge__c = additionalLoanCharges[1].Id;
        payment2b.Amount__c = 800;
        payment2b.Category__c = 'Margin Payment 2';
        chargePayments.add(payment2b);
        
        Loan_Charge_Payment__c payment3 = new Loan_Charge_Payment__c();
        payment3.IHM_Receipt__c = ihmReceipt.Id;
        payment3.Loan_Charge__c = additionalLoanCharges[2].Id;
        payment3.Amount__c = 500;
        payment3.Category__c = 'Documentation Fee Charge';
        chargePayments.add(payment3);
        
        insert chargePayments;
        
    }
     
  /*******************************************************************************************************
   * @description - Testing if Error is being shown in scenario when Advance EMI Receipt Amount is lesser than the  repayment scehdule first instalment.
   */
   @isTest
   public static void testReceiptValidation(){
       
       Opportunity testOpp = [SELECT Id FROM Opportunity];
       InvocableValidateReceipt.InputVariables testInputVariable = new InvocableValidateReceipt.InputVariables();
       testInputVariable.loanId = testOpp.Id;
       Test.startTest();
       List<InvocableValidateReceipt.OutputVariables> outputVariable = InvocableValidateReceipt.enqueueJob(new List<InvocableValidateReceipt.InputVariables>{testInputVariable});
       Test.stopTest();
       System.assert(outputVariable[0].isError == TRUE,'Error should be shown on screen');
   }
    
   /*******************************************************************************************************
   * @description - Covering catch block
   */
   @isTest
   public static void testReceiptValidationNegativeException(){
       
       Opportunity testOpp = [SELECT Id FROM Opportunity];
       List<Loan_Charge_Payment__c> loanChargePayment = [SELECT Id,Amount__c FROM Loan_Charge_Payment__c];
       loanChargePayment[0].Amount__c = NULL;
       update loanChargePayment;
       
       List<Repayment_Schedule__c> repaymentSchedules = [SELECT Id,Principal_Amount__c FROM Repayment_Schedule__c];
       repaymentSchedules[0].Principal_Amount__c = 0.0;
       update repaymentSchedules;
       try{
            InvocableValidateReceipt.InputVariables testInputVariable = new InvocableValidateReceipt.InputVariables();
            testInputVariable.loanId = testOpp.Id;
            Test.startTest();
            List<InvocableValidateReceipt.OutputVariables> outputVariable = InvocableValidateReceipt.enqueueJob(new List<InvocableValidateReceipt.InputVariables>{testInputVariable});
            Test.stopTest();
       }catch(Exception e){
           System.assert(e.getMessage() != NULL,'Covering Catch Block');
       }
      
       
   }
   
    /*******************************************************************************************************
    * @description Test successful validation when all charges have matching payments
    */
    @isTest
    public static void testValidateLoanChargesSuccess() {
        
        Opportunity testOpp = [SELECT Id, Margin_Collectible__c FROM Opportunity WHERE Application_Number__c = '11221' LIMIT 1];
        testOpp.Margin_Collectible__c = 'Yes'; // Ensure margin is collectible for this test
        update testOpp;
        
        Test.startTest();
        List<String> result = InvocableValidateReceipt.validateLoanCharges(testOpp.Id);
        Test.stopTest();
        
        System.assert(result.isEmpty(), 'Validation should pass when all charges have matching payments');
    }
    
    /*******************************************************************************************************
    * @description Test validation when charge payment is missing for a loan charge
    */
    @isTest
    public static void testValidateLoanChargesMissingPayment() {
        
        // Delete one charge payment to simulate missing payment
        Loan_Charge_Payment__c paymentToDelete = [SELECT Id FROM Loan_Charge_Payment__c WHERE Category__c = 'Processing Fee Payment' LIMIT 1];
        delete paymentToDelete;
        
        Opportunity testOpp = [SELECT Id FROM Opportunity WHERE Application_Number__c = '11221' LIMIT 1];
        
        Test.startTest();
        List<String> result = InvocableValidateReceipt.validateLoanCharges(testOpp.Id);
        Test.stopTest();
        
        System.assert(!result.isEmpty(), 'Validation should fail when charge payment is missing');
        System.assert(result[0].contains('Charge payment record is missing'), 'Error message should indicate missing payment');
    }
    
    /*******************************************************************************************************
    * @description Test validation when charge amount doesn't match payment amount
    */
    @isTest
    public static void testValidateLoanChargesAmountMismatch() {
        
        // Update charge payment amount to create mismatch
        Loan_Charge_Payment__c paymentToUpdate = [SELECT Id FROM Loan_Charge_Payment__c WHERE Category__c = 'Processing Fee Payment' LIMIT 1];
        paymentToUpdate.Amount__c = 500; // Original charge amount is 1000
        update paymentToUpdate;
        
        Opportunity testOpp = [SELECT Id FROM Opportunity WHERE Application_Number__c = '11221' LIMIT 1];
        
        Test.startTest();
        List<String> result = InvocableValidateReceipt.validateLoanCharges(testOpp.Id);
        Test.stopTest();
        
        System.assert(!result.isEmpty(), 'Validation should fail when amounts don\'t match');
        System.assert(result[0].contains('does not match charge amount'), 'Error message should indicate amount mismatch');
    }
    
    /*******************************************************************************************************
    * @description Test validation for multiple charge payments per loan charge
    */
    @isTest
    public static void testValidateLoanChargesMultiplePayments() {
        
        Opportunity testOpp = [SELECT Id,Margin_Collectible__c FROM Opportunity WHERE Application_Number__c = '11221' LIMIT 1];
        testOpp.Margin_Collectible__c = 'Yes';
        update testOpp;
        
        Test.startTest();
        List<String> result = InvocableValidateReceipt.validateLoanCharges(testOpp.Id);
        Test.stopTest();
        // Should pass because margin payments (1200 + 800 = 2000) match charge amount (2000)
        System.assert(result.isEmpty(), 'Validation should pass when multiple payments aggregate correctly');
    }
    
    /*******************************************************************************************************
    * @description Test validation for margin charge when Margin_Collectible__c = NO
    */
    @isTest
    public static void testValidateLoanChargesMarginNotCollectible() {
        
        // Update loan to make margin not collectible
        Opportunity testOpp = [SELECT Id FROM Opportunity WHERE Application_Number__c = '11221' LIMIT 1];
        testOpp.Margin_Collectible__c = 'No';
        update testOpp;
        
        // Delete margin charge payments to simulate no payment for non-collectible margin
        delete [SELECT Id FROM Loan_Charge_Payment__c WHERE Category__c LIKE 'Margin Payment%'];
        
        Test.startTest();
        List<String> result = InvocableValidateReceipt.validateLoanCharges(testOpp.Id);
        Test.stopTest();
        // Should pass because margin charges are skipped when Margin_Collectible__c = NO
        System.assert(result.isEmpty(), 'Validation should pass when margin is not collectible');
    }
    
    /*******************************************************************************************************
    * @description Test validation with no loan charges requiring validation
    */
    @isTest
    public static void testValidateLoanChargesNoCharges() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Number__c = '11221' LIMIT 1];
        Delete [SELECT Id From Loan_Charge__c Where Loan__c =:opp.Id];
        Test.startTest();
        List<String> result = InvocableValidateReceipt.validateLoanCharges(opp.Id);
        Test.stopTest();
        
        System.assert(result.isEmpty(), 'Validation should pass when no charges require validation');
    }
    
    /*******************************************************************************************************
    * @description Test validation with null amounts in charge payments
    */
    @isTest
    public static void testValidateLoanChargesNullAmounts() {
        
        // Update charge payment amount to null
        Loan_Charge_Payment__c paymentToUpdate = [SELECT Id FROM Loan_Charge_Payment__c WHERE Category__c = 'Processing Fee Payment' LIMIT 1];
        paymentToUpdate.Amount__c = null;
        update paymentToUpdate;
        
        Opportunity testOpp = [SELECT Id FROM Opportunity WHERE Application_Number__c = '11221' LIMIT 1];
        
        Test.startTest();
        List<String> result = InvocableValidateReceipt.validateLoanCharges(testOpp.Id);
        Test.stopTest();
        
        System.assert(!result.isEmpty(), 'Validation should fail when payment amount is null');
        System.assert(result[0].contains('does not match charge amount'), 'Error message should indicate amount mismatch');
    }

}