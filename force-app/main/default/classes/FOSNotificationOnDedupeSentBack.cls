/**
** @author        Snehil Jaiswal
** @date          11/03/2025
** @description   This class is used to notify FOS after task completion
** Test class : FOSNotificationTaskCompletionHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**
*/
public class FOSNotificationOnDedupeSentBack {
    /** @description wrapper for input variable from flow */
    public class InputVariables{
        @InvocableVariable public Sobject newRecord;
    }
	@InvocableMethod(label='FOS Notification On Dedupe SendBack' description='To notify FOS when dedupe sentback'  category='Notifications')
    /**
    * @description To Check the Tasks status and Send Notification
    * @param inputVariables  List of InputVariables
    */
    public static void sendNotificationToFOS(List<InputVariables> inputVariables) {
        try{
            for(InputVariables invars : inputVariables){
                Opportunity newRecord = (Opportunity) invars.newRecord;
                List<String> dedupeTaskType = new List<String>();
                if(newRecord.CPC_Post_Sanction_Task_Status__c == GlobalConstants.COMPLETED ){
                    List<Case> postSanctionCases = CaseService.getApplicationRelatedCaseStageWise(newRecord.Id, GlobalConstants.POST_SANCTION_STAGE,newRecord);                                           
                    FOSNotificationOnTaskCompletionHandler.PostSanctionNotificationToFOS(newRecord,dedupeTaskType, false,postSanctionCases);
                }
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
}