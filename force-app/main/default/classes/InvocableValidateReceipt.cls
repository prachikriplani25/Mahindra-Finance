/**
 * @description       : 
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 26-02-2024
 * @last modified by  : Rohit Goel
**/
public with sharing class InvocableValidateReceipt {
    @InvocableMethod(label='Invoke Validate Receipt' 
    description='Invoking the validate receipt class.' category='Notifications')
    
    /**
    * @description Method to make the callout.
    * @author Rohit Goel | 20-02-2024 
    * @param inputVariables 
    * @return List<String> 
    **/
    public static List<OutputVariables> enqueueJob(List<InputVariables> inputVariables) {
        String response ='Success';
        String jobId ;
        String loanId = inputVariables[0].loanId;
        Double finalAdvanceEMIreceiptAmount = 0.0;
        OutputVariables functionOutput = new OutputVariables();
		functionOutput.isError = false;
        List<String> allErrors = new List<String>();

        try{
            
            List<Repayment_Detail__c> repaymentDetailList = [Select id, Installment_Mode__c  
                                                             from Repayment_Detail__c 
                                                             where loan_application__c =: loanId
                                                             WITH SYSTEM_MODE];
            if(repaymentDetailList.size() > 0 && repaymentDetailList[0].Installment_Mode__c == 'Advance'){
                List<Repayment_Schedule__c> repay = [SELECT Id,Principal_Amount__c 
                                                     from Repayment_Schedule__c 
                                                     where Installment_Number__c = 1 
                                                     and Is_Active__c = true 
                                                     WITH SYSTEM_MODE order by createddate desc limit 1];
                
                List<Loan_Charge_Payment__c> lcp = [SELECT Id,Amount__c,IHM_Receipt__r.Loan__c,Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c 
                                                    FROM Loan_Charge_Payment__c 
                                                    WHERE Loan_Charge__r.Charge_Amount__c > 0 and 
                                                    		IHM_Receipt__r.Loan__c =: loanId and 
                                                    		Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c =: String.valueOf(LMS_Mappings__mdt.getInstance('Advanced_Charge_Id').Value__c)
                                                            and IHM_Receipt__r.Type__c =:GlobalConstants.CREDIT 
                                                    WITH SYSTEM_MODE];
                if(!lcp.isEmpty()){
                    for(Loan_Charge_Payment__c testLoanCharge : lcp){
                        finalAdvanceEMIreceiptAmount = finalAdvanceEMIreceiptAmount + testLoanCharge.Amount__c;
                    }
                }
                if ( lcp == null || lcp.isEmpty() || repay[0].Principal_Amount__c > finalAdvanceEMIreceiptAmount){
                    allErrors.add(GlobalConstants.LMS_ADVANCE_EMI_VALIDATION_ERROR);
                }
            }

            // Validate loan charges
            List<String> loanChargeErrors = validateLoanCharges(loanId);
            if(!loanChargeErrors.isEmpty()){
                allErrors.addAll(loanChargeErrors);
            }
            
            // Format all errors with consistent numbering
            if(!allErrors.isEmpty()){
                functionOutput.isError = true;
                String resultMessage = '';
                for(Integer i = 0; i < allErrors.size(); i++){
                    resultMessage += (i + 1) + '. ' + allErrors[i] + '\n';
                }
                functionOutput.errorMessage = resultMessage;
            }
            
        }catch(Exception ex){
            functionOutput.isError = TRUE;
            functionOutput.errorMessage = ex.getMessage();
        }
        
        
        return new List<OutputVariables>{functionOutput};
    }

    /**
     * @description Validates loan charges against their corresponding charge payment records.
     *              Ensures that all loan charges marked with Is_IHM_Validation_Required__c have 
     *              matching charge payment records with aggregate amounts equal to the charge amount.
     * @author Rohit Goel | 23-09-2025
     * @param applicationId The ID of the loan application to validate charges for
     * @return List<String> Contains list of error messages if validation fails, empty list if successful
     **/
    public  static List<String> validateLoanCharges(String applicationId){
        
        List<String> errorMessages = new List<String>();
        
        // Get all loan charges that require IHM validation
        List<Loan_Charge__c> loanChargesList = [SELECT Id, Name, Charge_Amount__c, GST_Amount__c, Charge_excluding_GST__c,
                                               Loan_Charge_Master__r.Charge_Id__c, Loan__c, Loan__r.Margin_Collectible__c,
                                               Loan_Charge_Master__r.Name, Is_Primary__c, Related_Loan_Application__r.Loan_Account_Number__c,
                                               Loan__r.Loan_Account_Number__c 
                                               FROM Loan_Charge__c
                                               WHERE Loan__c =: applicationId 
                                               AND Loan_Charge_Master__r.Is_IHM_Validation_Required__c = true 
                                               AND Charge_Amount__c > 0
                                               AND Is_Active__c = TRUE];
        
      
        // Get all charge payment records for this loan - updated query to get correct charge relationship
        List<Loan_Charge_Payment__c> loanChargePaymentsList = [SELECT Id, Name, Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c, 
                                                              Amount__c, Loan_Charge__c, Loan_Charge__r.Id,
                                                              IHM_Receipt__r.Loan__c, IHM_Receipt__r.Type__c,
                                                              IHM_Receipt__r.Is_Primary__c, IHM_Receipt__r.Related_Loan_Application__r.Loan_Account_Number__c,
                                                              IHM_Receipt__r.Loan__r.Loan_Account_Number__c  
                                                              FROM Loan_Charge_Payment__c
                                                              WHERE IHM_Receipt__r.Loan__c =:applicationId 
                                                              AND IHM_Receipt__r.Type__c =: GlobalConstants.CREDIT
                                                              AND Loan_Charge__r.Loan_Charge_Master__r.Is_IHM_Validation_Required__c = true];
       
        // Group charge payments by Charge ID and maintain sum of amounts - supports multiple payments per charge
        Map<String, List<Loan_Charge_Payment__c>> chargePaymentMap = new Map<String, List<Loan_Charge_Payment__c>>();
        Map<String, Decimal> chargePaymentAmountMap = new Map<String, Decimal>();
        
        for(Loan_Charge_Payment__c paymentRec : loanChargePaymentsList){
            String chargeId = paymentRec.Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c;
            Decimal paymentAmount = paymentRec.Amount__c != null ? paymentRec.Amount__c : 0;
            String lanChargeMapId = '';
            if(paymentRec.IHM_Receipt__r.Is_Primary__c){
                lanChargeMapId = paymentRec.IHM_Receipt__r.Loan__r.Loan_Account_Number__c +'-'+ chargeId;
            }else{
                lanChargeMapId = paymentRec.IHM_Receipt__r.Related_Loan_Application__r.Loan_Account_Number__c +'-'+ chargeId;
            }
            // Add to charge payment list map
            if(!chargePaymentMap.containsKey(lanChargeMapId)) {
                
                chargePaymentMap.put(lanChargeMapId, new List<Loan_Charge_Payment__c>());
                chargePaymentAmountMap.put(lanChargeMapId, 0);
            }
            chargePaymentMap.get(lanChargeMapId).add(paymentRec);
            
            // Add to amount sum map
            chargePaymentAmountMap.put(lanChargeMapId, chargePaymentAmountMap.get(lanChargeMapId) + paymentAmount);
        }
               
        
        // Validate each loan charge (forward validation)
        for(Loan_Charge__c charge : loanChargesList){
            String chargeId = charge.Loan_Charge_Master__r.Charge_Id__c;
            String lanChargeMapId = '';
            if(charge.Is_Primary__c){
                lanChargeMapId = charge.Loan__r.Loan_Account_Number__c +'-'+ chargeId;
            }else{
                lanChargeMapId = charge.Related_Loan_Application__r.Loan_Account_Number__c +'-'+ chargeId;
            }
            
            // For margin charges, only validate if Margin_Collectible__c = 'YES'
            if(chargeId == getMetadataValue('Margin_Amount_Charge_ID') && 
               charge.Loan__r.Margin_Collectible__c != GlobalConstants.YES) {
                continue; // Skip validation for this charge
            }
            
            
            // Check if charge payment records exist for this charge
            if(!chargePaymentMap.containsKey(lanChargeMapId)) {
                errorMessages.add('Charge payment record is missing for the charge: ' +  charge.Name);
                continue;
            }
            
            // Get total payment amount from the amount map
            Decimal totalPaymentAmount = chargePaymentAmountMap.get(lanChargeMapId);
            
            // Compare total payment amount with charge amount
            if(charge.Charge_Amount__c != totalPaymentAmount) {
                errorMessages.add('Total charge payment amount (' + totalPaymentAmount + 
                              ') does not match charge amount (' + charge.Charge_Amount__c + 
                              ') for charge: ' + charge.Name);
            }
        }
        
        return errorMessages;
    }
    
     /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Rohit Goel | 06-08-2023 
     * @param instanceName 
     * @return String 
     **/
    private static String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }


     /**
        * @description Custom Wrapper for Invocable Class inputs
    */
    public class InputVariables{
        @InvocableVariable
        public Id loanId;
    }
    
     /** @description wrapper for output variable to flow */
    public class OutputVariables{
        @InvocableVariable public String errorMessage;
        @InvocableVariable public Boolean isError;
    }
}