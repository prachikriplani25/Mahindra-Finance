/**
* @author Salesforce.com Foundation
* @date 24/07/2023
*
* @description Action Event Platform Event Trigger
*/
trigger ActionEventTrigger on Action_Event__e (after insert) {

	new ActionEventTriggerHandler().run('Action_Event__e','Action_Event_Trigger__c');
}