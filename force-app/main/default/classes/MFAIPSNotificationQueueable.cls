/**
** @author        Deepesh Bansal
** @date          03/09/2025
** @description   This class is used to enqueue notification call using finalizer
** Test class : FOSNotificationTaskCompletionHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal           03/09/2025     MT-11339      Initial Version
**
*/

public class MFAIPSNotificationQueueable implements Queueable,Database.AllowsCallouts{
    
    Id applicationId;
    CustomAPIResponse customAPIresp;
    String stage;
    
    /**
     * @description constructor
     * @param applicationId
     * @param customAPIresp
     */
    public MFAIPSNotificationQueueable(Id applicationId, 
                                    CustomAPIResponse customAPIresp, String stage){

        this.applicationId = applicationId;
        this.customAPIresp = customAPIresp;
        this.stage = stage;
    }
    
    
  /********************************************************
    *  Method Name: execute
    *  Author Name: Deepesh Bansal
    * @description To notify FOS 
    * @param qtx FinalizerContext
    */
    public void execute(QueueableContext qtx) {
        try{
            if(stage == GlobalConstants.STAGE_POST_SANCTION){
                String aiNotificationRefID = MahindraAIPSCallbackIntegrationHandler.getLatestAINotificationReferenceID(applicationId);
                if(String.isNotBlank(aiNotificationRefID)){
                    IntegrationUtility.ResponseWrapper responseWrap = MahindraAIPSCallbackIntegrationHandler.sendNotification(applicationId,customAPIresp, GlobalConstants.MF_AI_PS_NOTIFICATION);   
                } else{
                    Log.error('AI Post Sanction Notification Skipped for ' + applicationId + '.Ref Id Not Found', Log.SeverityType.Low);
                }
            }
            if(stage == GlobalConstants.STAGE_PRE_DO){
                IntegrationUtility.ResponseWrapper responseWrap = MahindraAIPSCallbackIntegrationHandler.sendNotification(applicationId,customAPIresp, GlobalConstants.MF_AI_PREDO_NOTIFICATION);
            }
            if(stage == GlobalConstants.DO_ISSUANCE){
                MahindraAIPSCallbackIntegrationHandler.bypassRefIdFilter();
                IntegrationUtility.ResponseWrapper responseWrap = MahindraAIPSCallbackIntegrationHandler.sendNotification(applicationId,customAPIresp, GlobalConstants.MF_AI_DO_NOTIFICATION);
            }
        }
        catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
}