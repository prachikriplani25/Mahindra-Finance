/**
** @author        Sayalee
** @date          22/09/2023
** @description   If Stage = Pre-DO, Substage = CPC Verification, Disbursement Type = TA adjustment, and Dissbursement Validation = Matched then making a callout to TA system to get Balance Summary.
** Test Class : TAIntegrationHandlerFlowActionTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee                23/08/2023      UDBTEY-2800      Initial Version
** 
*/ 
public class TAIntegrationHandlerFlowAction {
    
        @InvocableMethod(label='Get Balance Summary From TA System' 
                         description='If Stage = Pre-DO, Substage = CPC Verification, Disbursement Type = TA adjustment, and Dissbursement Validation = Matched then making a callout to TA system to get Balance Summary.' category='Notifications')
        /**
        * @description Get Balance Summary From TA System
        * @param inputVariables  List of InputVariables
        * @return List<String>
        */
    public static List<OutputVariables> getBalanceSummaryFromTASystem(List<InputVariables> inputVariables) {
        
        OutputVariables flowResult = new OutputVariables();
        try{
            TAIntegrationHandler.deferDML();
            //Calling TAIntegrationHandler's getBalanceSummaryFromTASystem() to get Balance Summary. 
            flowResult.returnMessage = TAIntegrationHandler.getBalanceSummaryFromTASystem(inputVariables[0].currentLoanApplicationId);
            
        }catch(Exception e){
            flowResult.returnMessage = e.getMessage(); 
            Log.error(e, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
            TAIntegrationHandler.performDML();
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