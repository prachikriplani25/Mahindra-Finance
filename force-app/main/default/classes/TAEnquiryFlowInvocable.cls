/**
** @author        Apoorva
** @date          28/09/2023
** @description   Whenever DO Issuance Date is updated , TA Enquiry API should be called
** Test Class : TAEnquiryIntegrationHandlerTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva                09/10/2023      UDBTEY-3241      Initial Version
** 
*/ 
public with sharing class TAEnquiryFlowInvocable{
   
    private static boolean blnSuccess = false;
    private static IntegrationUtility utilityInstance;
    public static List<Integration_Checklist__c> lstIntegChecklist = new List<Integration_Checklist__c>();
    
    
    @InvocableMethod(label='Get TA Enquiry Details' 
                     description='If DO Issuance Date is updated , get TA Enquiry Details' category='Notifications')
    /**
     * @description To Send Applicant's data to FOS
     * @param inputVariables  List of InputVariables
     * @return List<OutputVariables>
    */
    public static List<OutputVariables>  getTAEnquiryDetails(List<InputVariables> inputVariables) {
    
        Integer intCounter = 0;
    
        List<Sobject> lstUpdate = new List<Sobject>();
        List<Integration_Checklist__c> lstIntegChecklist = new List<Integration_Checklist__c>();
        List<Integration_Checklist__c> lstIntegChecklistUpdate = new List<Integration_Checklist__c>();
        OutputVariables flowResult = new OutputVariables();

        Sobject updateRecordResponse;
        try{
            Set<String> setLoanApplication = new Set<String>{inputVariables[0].currentLoanApplicationId};

                updateRecordResponse = TAEnquiryIntegrationHandler.getTAEnquiryDetailsCallout(inputVariables[0].currentLoanApplicationId);          
                
                lstUpdate.add(updateRecordResponse);

            
            if(!lstUpdate.isEmpty()){
                update as user lstUpdate;
                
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