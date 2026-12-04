/**
** @author        Abdul
** @date          05/10/2025
** @description   This class is used to enqueue notification call  using finalizer
** Test class : FOSNotificationTaskCompletionHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain           05/10/2025     UDBTEY-3209      Initial Version
**
*/
public class FOSNotificationQueueable implements Queueable,Database.AllowsCallouts{
    
    Id applicationId;
    CustomAPIResponse customAPIresp;
    Map<Id,CustomAPIResponse> customAPIrespMap;
    List<Id> applicationIds;
    boolean flag = false;
    
    /**
     * @description constructor
     * @param applicationId
     * @param customAPIresp
     */
    public FOSNotificationQueueable(Id applicationId, CustomAPIResponse customAPIresp){
        this.applicationId = applicationId;
        this.customAPIresp = customAPIresp;
    }

    /**
     * @description constructor
     * @param applicationIds
     * @param customAPIresp
     */
    public FOSNotificationQueueable(List<Id> applicationIds, Map<Id,CustomAPIResponse> customAPIresp){
        this.applicationIds = applicationIds;
        this.customAPIrespMap = customAPIresp;
        this.flag = true;
    }
    
    
  /********************************************************
    *  Method Name: execute
    *  Author Name: Abdul Hussain
    * @description To notify FOS 
    * @param qtx FinalizerContext
    */
    public void execute(QueueableContext qtx) {
        try{
            //Api Call
            if(this.flag && !this.applicationIds.isEmpty()){
                Id appIdToProcess =  this.applicationIds.remove(0);
                CustomAPIResponse customAPIresponse =  this.customAPIrespMap.get(appIdToProcess);
                IntegrationUtility.ResponseWrapper responseWrap = FOSAPIIntegrationHandler.sendNotification(appIdToProcess,customAPIresponse);
                this.customAPIrespMap.remove(appIdToProcess);
                // Chain next job if list exists and index is not last
                if( !this.applicationIds.isEmpty()){
                    System.enqueueJob(new FOSNotificationQueueable(this.applicationIds, customAPIrespMap));
                }
            }else{
                IntegrationUtility.ResponseWrapper responseWrap = FOSAPIIntegrationHandler.sendNotification(applicationId,customAPIresp);
            }
        }
        catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
}