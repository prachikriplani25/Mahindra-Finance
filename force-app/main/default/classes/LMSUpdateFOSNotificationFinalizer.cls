/**
** @author        Bayineni Krishna
** @date          24/11/2026
** @description   Sends LMS Update API error to FOS.
**                Runs as a Finalizer so the FOS callout happens in its own transaction
**                (avoids uncommitted work pending and the 1 child queueable limit,
**                because the LMS queueables already enqueue the next related loan job on failure).
** Test class :   LMSUpdateFOSNotificationFinalizerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bayineni Krishna        24/11/2026      MT-19682       Initial Version
*/
public without sharing class LMSUpdateFOSNotificationFinalizer implements Finalizer {

    // Metadata key holding the FOS action (endpoint suffix sf-callback/<action>)
    private static final String FOS_ACTION_MDT_KEY = 'LMS_Update_FOS_Action';
    private static final String DEFAULT_MESSAGE = 'LMS Update API failed, please check integration checklist for more details';

    // Guards against attaching twice in the same queueable (attachFinalizer allows only one)
    private static Boolean isAttached = false;

    private Id loanId;
    private String errorMessage;

    /**
     * @description constructor
     * @param loanId Opportunity (Loan Application) Id
     * @param errorMessage error received from LMS Update API
     */
    public LMSUpdateFOSNotificationFinalizer(Id loanId, String errorMessage) {
        this.loanId = loanId;
        this.errorMessage = String.isNotBlank(errorMessage) ? errorMessage : DEFAULT_MESSAGE;
    }

    /**
     * @description Call this from inside the LMS queueable execute() when LMS Update fails.
     *              Never throws, so it cannot break the existing error handling of the caller.
     * @param loanId Opportunity Id
     * @param errorMessage error message from LMSUpdateHandler
     */
    public static void notifyFOS(Id loanId, String errorMessage) {
        try {
            if (!isAttached && loanId != null) {
                System.attachFinalizer(new LMSUpdateFOSNotificationFinalizer(loanId, errorMessage));
                isAttached = true;
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
        }
    }

    /**
     * @description Finalizer execute - builds the FAILED CustomAPIResponse and sends it to FOS
     * @param ctx FinalizerContext
     */
    public void execute(FinalizerContext ctx) {
        try {
            List<Opportunity> loanApplicationList = Utility.getLoanApplicationExternalId(loanId);
            if (loanApplicationList.isEmpty()) {
                return;
            }
            String action = getFOSAction();
            CustomAPIResponse.RequestInfo requestInfo =
                new CustomAPIResponse.RequestInfo(loanApplicationList[0].Application_Id__c, action);
            CustomAPIResponse.Data data =
                new CustomAPIResponse.Data(requestInfo, errorMessage, new List<Object>(), false);
            CustomAPIResponse fosRequest = new CustomAPIResponse(GlobalConstants.FAILED, data);

            FOSAPIIntegrationHandler.sendNotification(loanApplicationList[0].Id, fosRequest);
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
        } finally {
            Log.saveLogs();
        }
    }

    /**
     * @description Reads the FOS action from LMS_Mappings__mdt; falls back to generatedocuments
     * @return String action
     */
    private static String getFOSAction() {
        LMS_Mappings__mdt mdt = LMS_Mappings__mdt.getInstance(FOS_ACTION_MDT_KEY);
        return (mdt != null && String.isNotBlank(mdt.Value__c)) ? mdt.Value__c : GlobalConstants.ACTION_GENERATE_DOCUMENTS;
    }
}