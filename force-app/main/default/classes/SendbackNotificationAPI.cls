/**
** @author        Yogesh Aidasani
** @date          15/12/2023
** @description   This class is used to notify FCU on FCU status update
** Test class : FCUAPIIntegrationHandlerTest
**
*/
public class SendbackNotificationAPI {
    /*******************************************************************************************************
    * @description notifyFCU
    * @param  OpportunityList 
    */
	@InvocableMethod(callout=true label='Send back Notification' description='Notify OneApp on FCU status update')
    public static void notifyFCU(List<Opportunity> OpportunityList){
        Opportunity oppty = OpportunityList[0];
        FCUAPIIntegrationHandler.notifyOneApp(oppty.Id,false);
    }
}