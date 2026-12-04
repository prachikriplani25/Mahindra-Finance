/**
** @author        Deepesh Bansal
** @date          26/05/2026
** @description   This class is used to Auto Validate the Predo Validation Process
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story                  Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal        26/05/2026      MT-16494            Initial Version
** 
*/
public with sharing class PredoAutoValidationAIInvocable {
    
   /**
    * @description : get approver id from Role of user
    * @param inputVariables
    * @return List<string>
    */
    @InvocableMethod(label='Validation Predo' 
                    description='Validate Predo on AI Validation'
                    category='Predo Validation')
    public static list<OutputVariables> validatePredo(List<InputVariables> inputVariables) {
        List<OutputVariables> validationOutput = new List<OutputVariables>();
        try{
            Id loanId = inputVariables[0]?.loanApplication?.Id;
            Opportunity loanApplication = inputVariables[0]?.loanApplication;
            if(loanId != Null){
                //IntegrationUtility.ResponseWrapper response = IHMReceiptIntegrationHandler.getIHMReceipts(loanId); // Commenting for MT-17101
                List<IHM_Receipt__c> zeroReceipts = getZeroIHMReceipts(loanId);
                if(zeroReceipts != null && loanApplication.Total_IHM__c == loanApplication.Total_IHM_Amount__c){
                    InvocableValidateReceipt.InputVariables validateIHMInputVariable = new InvocableValidateReceipt.InputVariables();
                    validateIHMInputVariable.loanId = loanId;
                    List<InvocableValidateReceipt.OutputVariables> validateIHMOutputVariable = InvocableValidateReceipt.enqueueJob(new List<InvocableValidateReceipt.InputVariables>{validateIHMInputVariable});
                    if(!validateIHMOutputVariable.isEmpty() && validateIHMOutputVariable.size() > 0 && !validateIHMOutputVariable[0].isError){
                        OutputVariables outVar = new OutputVariables();
                        outVar.successful = true;
                        outVar.status = GlobalConstants.SUCCESS;
                        validationOutput.add(outVar);
                        return validationOutput;
                    } else if (!validateIHMOutputVariable.isEmpty() && validateIHMOutputVariable.size() > 0 && validateIHMOutputVariable[0].isError){
                        throw new GenericException(validateIHMOutputVariable[0].errorMessage, true);
                    } else{
                        throw new GenericException('Unknown error in IHM receipt validation', true);
                    }
                } else{
                    throw new GenericException(System.Label.IHM_Receipt_Balance_Error_Flow_MSG_on_CPC_Proceed, true);
                }
            } else{
                throw new GenericException('Loan Id is not valid or is not present.', true);
            }
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
            OutputVariables outVar = new OutputVariables();
            outVar.successful = false;
            outVar.status = GlobalConstants.FAILURE;
            outVar.remark = ex.getMessage();
            validationOutput.add(outVar);
            return validationOutput;
        }   	
    }

    /**
    * @description : get approver id from Role of user
    * @param loanId
    * @return List<string>
    */
    public static list<IHM_Receipt__c> getZeroIHMReceipts(Id loanId) {
        List<IHM_Receipt__c> zeroReceipts = new List<IHM_Receipt__c>();
        try{
            zeroReceipts = [SELECT Id FROM IHM_Receipt__c WHERE Loan__c =: loanId AND Balance_Amount__c = 0 WITH SYSTEM_MODE];
        } catch(Exception ex){
            throw new GenericException('Zero IHM Receipt not Available', true);
        }   	
        return zeroReceipts;
    }
    
     /**
* @description wrapper class for invocable method 
*/
    public class InputVariables{
        @InvocableVariable
        public Opportunity loanApplication;
    }

    /**
    * @description wrapper class for invocable method 
    */
    public class OutputVariables{
        @InvocableVariable
        public string remark;
        @InvocableVariable
        public string status;
        @InvocableVariable
        public boolean successful;
    }

}