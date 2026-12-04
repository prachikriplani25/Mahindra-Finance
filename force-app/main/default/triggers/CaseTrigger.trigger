/*******************************************************************************************
* @Name         CaseTrigger
* @author       Abdul Hussain
* @description  This is apex trigger for handling Case object events.
*TestClass : CasePriorityCalculationHelperTest
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date           Story                  Description
*-------------------------------------------------------------------------------------------
*  1.0          Abdul Hussain        01/12/2023       UDBTEY-4773               Initial Creation                                                      
*******************************************************************************************/
trigger CaseTrigger on Case (before insert,before update,after update) {
    // CaseTriggerHandler.beforeInsert(trigger.new);
    new CaseTriggerHandler().run('Case','Case_Trigger__c');
}