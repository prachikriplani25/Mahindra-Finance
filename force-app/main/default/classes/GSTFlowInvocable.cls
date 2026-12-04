/**
** @author        Apoorva
** @date          28/09/2023
** @description   Whenever Disbursement Type is updated , GST API should be called
** Test Class : GSTIntegrationHandlerTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva                03/10/2023      UDBTEY-3241      Initial Version
** 
*/ 
public without sharing class GSTFlowInvocable{
   
    private static boolean blnSuccess = false;
    private static IntegrationUtility utilityInstance;
    public static List<Integration_Checklist__c> lstIntegChecklist = new List<Integration_Checklist__c>();
    
    
    @InvocableMethod(label='Get GST Details' 
                     description='If Disbursement Type is updated , get GST Details' category='Notifications')
    /**
     * @description To Send Applicant's data to FOS
     * @param inputVariables  List of InputVariables
     * @return List<String>
    */
    public static List<OutputVariables>  getGSTDetails(List<InputVariables> inputVariables) {
        List<Loan_Charge__c> lstLoanChargeUpdate = new List<Loan_Charge__c>();
        Integer intCounter = 0;
        Loan_Charge__c objLoanChargeUpdate = new Loan_Charge__c();
        
        List<Integration_Checklist__c> lstIntegChecklist = new List<Integration_Checklist__c>();
        List<Integration_Checklist__c> lstIntegChecklistUpdate = new List<Integration_Checklist__c>();
        Map<List<Loan_Charge__c>,Integration_Checklist__c> mapCreateChecklist = new Map<List<Loan_Charge__c>,Integration_Checklist__c>();
        OutputVariables flowResult = new OutputVariables();
        try{
            Set<String> setLoanApplication = new Set<String>{inputVariables[0].currentLoanApplicationId};
                
            List<Loan_Charge__c> lstLoanCharge = Utility.getLoanChargeRecords(setLoanApplication);
            
			          
            for(Loan_Charge__c objLoanCharge : lstLoanCharge){
                //This is being done to make sure that after the last Loan charge the integration checklist records are inserted in bulk
                if(lstLoanCharge.size() - 1 == intCounter){
                    
                    objLoanChargeUpdate = GSTIntegrationHandler.getGSTDetailsCallout(objLoanCharge,inputVariables[0].currentLoanApplicationId,true);
                }else{
                    
                    objLoanChargeUpdate = GSTIntegrationHandler.getGSTDetailsCallout(objLoanCharge,inputVariables[0].currentLoanApplicationId,false);
                    intCounter++;
                }
                lstLoanChargeUpdate.add(objLoanChargeUpdate);
            }
            
            if(!lstLoanChargeUpdate.isEmpty()){
                update as system lstLoanChargeUpdate;
                
            }
        }Catch(Exception e){
            flowResult.returnMessage = e.getMessage(); 
            Log.error(e, Log.SeverityType.High);
            Log.saveLogs(); // to insert the logs
        }
        return new List<OutputVariables>{flowResult};
            }
    
    
    
    /**
    * @description wrapper for input variable from flow
    */
    public class InputVariables{
        @InvocableVariable
        public Id currentLoanApplicationId;
    }
    
    /** @description wrapper for output variable to flow */
    public class OutputVariables{
        @InvocableVariable public String returnMessage;
    }
    
    
}