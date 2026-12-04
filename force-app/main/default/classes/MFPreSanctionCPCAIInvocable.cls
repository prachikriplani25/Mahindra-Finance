/**========================================================================================
* @author        :
* @description   : Invocable class called by the Loan_Application_Pre_Sanction_CPC_AI flow.
*                  Triggered when Stage = Sanction, Sub Stage = System Verification 1 and
*                  SV1 Resubmission Date/Time is changed.
*
*                  Logic:
*                  a. Triggers the Pre-Sanction CPC AI call via the MFPreSanctionAINotification
*                     Integration Master.
*                  b. If the App_Constants bypass flag (Bypass_Pre_Sanction_CPC_AI) is Active,
*                     the AI call is skipped: Pre_Sanction_AI_Integration_Status__c is set to
*                     'Skipped' and Sub_Stage__c is held at 'System Verification 1'.
*                  c. SV1_Resubmission_Counter__c is set to 0 when blank, incremented by 1
*                     otherwise.
*
* Created Date   : [19/03/2026]
*
* Date Modified          Modified By             Description of the update
* 19/03/2026                                     Initial Version
===========================================================================================*/
public with sharing class MFPreSanctionCPCAIInvocable {

    private static final String BYPASS_FLAG_KEY         = 'Bypass_Pre_Sanction_CPC_AI';

    @InvocableMethod(
        label='Trigger Pre-Sanction CPC AI Notification'
        description='Triggers the CPC AI call for Pre-Sanction SV1 resubmission. Handles bypass flag and SV1 counter increment.'
        category='Notifications'
    )
    public static void triggerPreSanctionCPCAI(List<InputVariables> inputVariables) {
        OutputVariables output = new OutputVariables();
        List<String> responseMessages = new List<String> ();
        List<Sobject> updateRecords = new List<Sobject> ();
        try {
            Id opportunityId = inputVariables[0].opportunityId;

            Opportunity opp = [
                SELECT Id, Sub_Stage__c, Application_Id__c, StageName, 
                       SV1_Re_submission_Counter__c,
                       Pre_Sanction_AI_Integration_Status__c
                FROM Opportunity
                WHERE Id = :opportunityId
                WITH SYSTEM_MODE
            ];

            // Point c: Set counter to 0 if blank, otherwise increment by 1
            if (opp.SV1_Re_submission_Counter__c == null) {
                opp.SV1_Re_submission_Counter__c = 0;
            } else {
                opp.SV1_Re_submission_Counter__c++;
            }

            // Yash - Co-lending: FOS sends the co-lending flag on or before SV1.
            Boolean isCoLending = isCoLendingCase(opportunityId);
            
            // Get configurable SV1 re-submission counter for which AI API should be skipped
            App_Constants__mdt excludedCounterConfig = App_Constants__mdt.getInstance('Pre_Sanction_AI_Excluded_SV1_Counter');
            
            Integer excludedCounter = null;
            
            if (excludedCounterConfig != null &&
                String.isNotBlank(excludedCounterConfig.Value__c)) {
                excludedCounter = Integer.valueOf(excludedCounterConfig.Value__c);
            }
            
            // Yash - Check whether current counter is configured to skip AI
            // Co-lending cases bypass the counter so the AI runs on every SV1 resubmission.
            Boolean isCounterExcluded = !isCoLending && excludedCounter != null && opp.SV1_Re_submission_Counter__c > excludedCounter;


            // Point b: Check bypass CMDT flag
            App_Constants__mdt bypassFlag = App_Constants__mdt.getInstance(BYPASS_FLAG_KEY);
            Boolean isBypassed = bypassFlag != null && 'Active'.equalsIgnoreCase(bypassFlag.Value__c);

            if (isBypassed || isCounterExcluded) {
                // Bypass active: skip AI call, mark Skipped, hold sub-stage at SV1
                opp.Pre_Sanction_AI_Integration_Status__c = GlobalConstants.SKIPPED;
                // Non co-lending cases move to Deviation and release the approval, as before.
                // Co-lending cases stay at SV1; FOS moves them to Deviation later.
                if(!isCoLending){ //yash
                    opp.Sub_Stage__c = GlobalConstants.OPP_SUB_STAGE_DEVIATION;
                    Approval__c approvalRec = getLatestApprovalRecord(opportunityId);
                    if(approvalRec != null){
                        approvalRec.Submit_For_Approval__c = true;
                        updateRecords.add(approvalRec);
                    }
                }
                updateRecords.add(opp);
            } else{
                // Point a/e: Trigger CPC AI call via MFPreSanctionAINotification integration master
                List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(
                    GlobalConstants.MFPreSanctionAINotification
                );

                if (!masterList.isEmpty()) {
                    IntegrationUtility.ResponseWrapper aiResponse = MahindraAIIntegrationHandler.sendLoanDataToAI(opp, false, GlobalConstants.MFPreSanctionAINotification);
                    responseMessages.add(String.valueOf(aiResponse.statusCode));
                    if (aiResponse != null && aiResponse.response != null && aiResponse.statusCode == 200) {
                        if (opp.StageName == 'Sanction') {
                            opp.Pre_Sanction_AI_Integration_Status__c = 'Initiated';
                            opp.Pre_Sanction_AI_Outcome__c = null;
                            opp.Post_Sanction_AI_Outcome__c = null;
                            opp.Application_Processed_By_AI__c = false;
                            updateRecords.add(opp);
                        }
                    } else{
                        // AI call failed: co-lending cases stay at SV1, others move to Deviation
                        opp.Pre_Sanction_AI_Integration_Status__c = 'Failed';
                        if (!isCoLending) { //yash
                            opp.Sub_Stage__c = GlobalConstants.OPP_SUB_STAGE_DEVIATION;
                        }
                        updateRecords.add(opp);
                    }
                } else{
                    opp.Pre_Sanction_AI_Integration_Status__c = 'Failed';
                    if (!isCoLending) { //yash
                        opp.Sub_Stage__c = GlobalConstants.OPP_SUB_STAGE_DEVIATION;
                    }
                    updateRecords.add(opp);
                }
            }

            if (updateRecords.size()> 0) {
                update as system updateRecords;
            }

        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
        }

    }

    /**Yash - MT-19288
    * @description Returns true when the loan application is a co-lending case
    *              (Co_Lending_Flag__c = true on BRE_Output__c).
    * @param oppId Opportunity Id
    * @return Boolean
    */
    public static Boolean isCoLendingCase(Id oppId) {
        List<BRE_Output__c> latestOutput = [
            SELECT Id, Co_Lending_Flag__c
            FROM BRE_Output__c
            WHERE Loan__c = :oppId
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC, Id DESC
            LIMIT 1
        ];
        return !latestOutput.isEmpty() && latestOutput[0].Co_Lending_Flag__c == true;
    }

    /**
    * @description : Get the latest approval record from Opportunity
    * @param oppId 
    * @return Approval__c
    */     
    public static Approval__c getLatestApprovalRecord(Id oppId){       
        List<Approval__c> approvalList = [SELECT Id, Loan__c FROM Approval__c WHERE  Loan__c =: oppId AND Approval_Status__c =: GlobalConstants.SUBMITTED ORDER BY Createddate DESC];
        if(approvalList != null && !approvalList.isEmpty()){
            return approvalList[0];
        } else{
            return null;
        }
    }

    /**
    * @description Input variables received from the flow.
    */
    public class InputVariables {
        @InvocableVariable(label='Opportunity Id' required=true)
        public Id opportunityId;
    }

    /**
    * @description Output variables returned to the flow.
    */
    public class OutputVariables {
        @InvocableVariable public Boolean isSuccess;
        @InvocableVariable public String  returnMessage;
    }
}