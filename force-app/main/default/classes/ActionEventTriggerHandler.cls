/**
* @author Salesforce.com Foundation
* @date 24/07/2023
*
*  @description TriggerHandler Handler class for Action Event Platform Event
** Test class : GenerateDocumentQueueableTest,ActionEventTriggerHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain          29/11/2023     UDBTEY-4570      updated to handle the case reminder logic
**
*/
public without sharing class ActionEventTriggerHandler  extends TriggerHandler {
	
    /**
     * @description This is after insert trigger handler
	 */
    public override void afterInsert() {
        List<Case> caseListToUpdate = new  List<Case>();
        List<PendingServiceRouting> psrToInsert =new List<PendingServiceRouting>();
        Set<Id> caseIds = new Set<Id>();
        Map<Id, Case> caseMap;
        try{
            for(Action_Event__e event : (List<Action_Event__e>)Trigger.New) {
                if(event.Case_Id__c != null && event.Case_Id__c != ''){
                    caseIds.add(event.Case_Id__c);
                }
            }
            if(!caseIds.isEmpty()){
                caseMap = new Map<Id, Case>([SELECT Id, Status FROM Case WHERE Id IN: caseIds]);
            }
            for (Action_Event__e event : (List<Action_Event__e>)Trigger.New) {
                System.debug(LoggingLEVEL.Info, 'Action_Event__e: ' + event);
                if (event.Action__c == GlobalConstants.ACTION_GENERATE_DOCUMENTS) {
                    List<Document_Checklist__c> checklist = DocumentService.getInitiatedDocumentChecklist(event.Application_Id__c, 'Document_Generation_Status__c');
                    if(!checklist.isEmpty()){
                        System.enqueueJob(new GenerateDocumentQueueable(event.Application_Id__c, GlobalConstants.ACTION_GENERATE_DOCUMENTS, checklist[0])); 
                    }
                 }
                 if (event.Action__c == GlobalConstants.CASE_REMINDER_TIME_UPDATE_ACTION) {
                    Case caseRecToUpdate =new Case();
                    caseRecToUpdate.Id= event.Case_Id__c;
                    // caseRecToUpdate.Status = GlobalConstants.ON_HOLD_ACTION;
                    caseRecToUpdate.Next_Unhold_Reminder_Time__c = TVRQuestionairController.getCaseReminderTime(event.Case_Id__c,event.Application_Id__c);
                    caseListToUpdate.add(caseRecToUpdate);
                 }
                if(event.Action__c == GlobalConstants.ACTION_UPDATE_CASE_STATUS){
                    if(caseMap.containsKey(event.Case_Id__c) && caseMap.get(event.Case_Id__c).Status == GlobalConstants.IN_QUEUE){
                        Case caseRecToUpdate =new Case();
                        caseRecToUpdate.Id= event.Case_Id__c;
                        caseRecToUpdate.Status = GlobalConstants.ASSIGNED;
                        caseListToUpdate.add(caseRecToUpdate);   
                    }
                }
            }
            // to update case records
            if(!caseListToUpdate.isEmpty()){
                update as System caseListToUpdate;
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
}