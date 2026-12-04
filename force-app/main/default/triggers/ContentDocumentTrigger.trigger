/*******************************************************************************************
* @Name         ContentDocumentTrigger
* @Author       Abdul Hussain
* @Date         06/08/2026
* @Description  Apex trigger for ContentDocument records.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Abdul Hussain          06/08/2026           Initial Creation
*******************************************************************************************/
trigger ContentDocumentTrigger on ContentDocument (before delete) {
    new ContentDocumentTriggerHandler().run('ContentDocument', 'Content_Document_Trigger__c');
}