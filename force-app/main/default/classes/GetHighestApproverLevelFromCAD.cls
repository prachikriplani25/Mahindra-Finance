/**
** @author       		Nikhil kulkarni
** @date          		11/11/2024
** @description   		This class is used to Approver Levels from CAD limit and Store on Approval record.
** Test class : 		GetHighestApproverLevelFromCADTest	
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Nikhil kulkarni       11/11/2024              			Initial Version
**
*/
public without sharing class GetHighestApproverLevelFromCAD {
     /**
    * @description To Get Highest apporover from CAD limit metadata in Sampled Case.
    * @author Nikhil kulkarni | 11-11-2024 
    * @param inputVariables
    * @return List<string>
    **/
    @InvocableMethod(label='Get Highest apporover from CAD' 
                    description='To Get Highest apporover from CAD limit metadata in Sampled Case' 
                    category='Approval Record')
    public static void getCADLimits(List<InputVariables> inputVariables) {
    	InputVariables inputVar = new InputVariables();
        inputVar = inputVariables[0];
        Approval__c apprRecord = inputVar.approvalRecord;
        if(apprRecord.Type__c == GlobalConstants.SANCTION_APPROVAL){
            //cadLimit for sales underwriters
            if(apprRecord.Approving_Authority_Level__c != null && apprRecord.Approving_Authority_Level__c != ''){
            CAD_Limit__mdt salesCadLimit =	ApprovalUtility.getCadMetaData(inputVar.vertical, inputVar.groupExposure, false);
            apprRecord.Sales_level_CAD_limit__c = salesCadLimit.Level__c;
            apprRecord.Highest_Sales_Approving_Authority_Level__c = getHighest(apprRecord.Approving_Authority_Level__c,salesCadLimit.Level__c);
            }
            //cadLimit for credit underwriters
            if(apprRecord.Credit_Approving_Authority_Level__c != null && apprRecord.Credit_Approving_Authority_Level__c != ''){
                CAD_Limit__mdt creditCadLimit = ApprovalUtility.getCadMetaData(inputVar.vertical, inputVar.groupExposure, true);
                apprRecord.Credit_Level_CAD_Limit__c = creditCadLimit.Level__c;
                apprRecord.Highest_Credit_Approving_Authority_Level__c = getHighest(apprRecord.Credit_Approving_Authority_Level__c,creditCadLimit.Level__c);
            }

            //get previous approval record if present.
            //get Highest Approving authority levels from previous records,
            //only if the Manual deviations are presnet.
            List<Deviations_Conditions__c> listmanualDeviations = ApprovalUtility.getManualDeviations(apprRecord.Loan__c);
            if(listmanualDeviations.size() > 0){
                try{
                //new logic 
                        string HighestSales = getHighestDeviationLevel(apprRecord.Loan__c, 'Approving_Authority_Level__c');
                            if(apprRecord.Highest_Sales_Approving_Authority_Level__c != null && HighestSales != null && HighestSales != '') {
                                apprRecord.Highest_Sales_Approving_Authority_Level__c = getHighest(apprRecord.Highest_Sales_Approving_Authority_Level__c,HighestSales);
                            }
                            string HighestCredit = getHighestDeviationLevel(apprRecord.Loan__c, 'Credit_Approving_Authority_Level__c');
                            if(apprRecord.Highest_Credit_Approving_Authority_Level__c != null && HighestCredit != null && HighestCredit != ''){
                                apprRecord.Highest_Credit_Approving_Authority_Level__c = getHighest(apprRecord.Highest_Credit_Approving_Authority_Level__c,HighestCredit);
                            }
                        
                    }catch(Exception ex){
                        Log.error(ex, Log.SeverityType.High);
                    }finally{
                        Log.saveLogs();
                    }
                }
            }else{
                //Skip cadLimit for Pre-Do Approval 
                //Assign the Values getting from FOS directly to Highest Approval Level
                // Credit Authority Level
                if (!String.isBlank(apprRecord.Credit_Approving_Authority_Level__c)) {
                apprRecord.Highest_Credit_Approving_Authority_Level__c = apprRecord.Credit_Approving_Authority_Level__c;
                }

                // Sales Authority Level
                if (!String.isBlank(apprRecord.Approving_Authority_Level__c)) {
                apprRecord.Highest_Sales_Approving_Authority_Level__c = apprRecord.Approving_Authority_Level__c;
                }
            }   
        
        update as system apprRecord;
    }
    
    
         /**
    * @description To Get Highest of 2 levels
    * @author Nikhil kulkarni | 11-11-2024 
    * @param Param1
    * @param param2
    * @return string
    **/
    public static string getHighest(string param1,string param2){
        if(param1 == null || param2 == null){
            return null;
        }
        integer number1 = Integer.valueOf(param1.replaceAll('[^0-9]', ''));
        integer number2 = Integer.valueOf(param2.replaceAll('[^0-9]', ''));
        return number1 >= number2 ? param1 : param2;
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // Helper: Queries the DB for remaining deviations and returns the highest value
    //         for the given field. Used for DELETE path.
    //         Returns '' (0th level) if no deviations remain or all values are blank.
    // ─────────────────────────────────────────────────────────────────────────────
    private static String getHighestDeviationLevel(Id loanId, String fieldName) {
        List<Deviations_Conditions__c> deviations =
            ApprovalUtility.getHighestApproverLevelFromDeviations(loanId, fieldName);

        if (deviations == null || deviations.isEmpty()) {
            return '';  // No deviations remain — treat as 0th level
        }
        return (String) deviations[0].get(fieldName);
    }
     

    /**
    * @description wrapper class for invocable method 
    */
    public class InputVariables{
        @InvocableVariable
        public Approval__c approvalRecord;
        @InvocableVariable
        public string vertical;
        @InvocableVariable
        public decimal groupExposure;
    }
}