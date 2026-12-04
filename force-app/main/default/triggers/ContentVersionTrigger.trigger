/*******************************************************************************************
* @Name         ContentVersiontrigger
* @Author       Ranjith Kumar Kalava 
* @Description  This is the apex trigger  for Content Version records.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Ranjith Kumar Kalva      12/06/2023           Initial Creation                                                      
*******************************************************************************************/
trigger ContentVersionTrigger on ContentVersion (before insert, before update, after insert) {
     new ContentVersionTriggerHandler().run('ContentVersion','Content_Version_Trigger__c');
}