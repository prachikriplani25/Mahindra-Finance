/*******************************************************************************************
* @Name         LoanTrigger
* @Author       Bhavesh Sharma 
* @Description  This is the apex trigger  for Opportunity records.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Bhavesh Sharma      05/03/2023           Initial Creation                                                      
*******************************************************************************************/
trigger LoanTrigger on Opportunity (before insert, after insert, after update) {
    new LoanTriggerHandler().run('Opportunity','Opportunity_Trigger__c');
}