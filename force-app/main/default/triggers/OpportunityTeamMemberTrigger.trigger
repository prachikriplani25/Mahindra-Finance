/**
** @author        Abdul
** @date          21/09/2023
** @description   Trigger on OpportunityTeamMember
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date             Description
** --------------------------------------------------------------------------------------------
** Abdul           	    21/09/2023          Initial Version
**
*/
trigger OpportunityTeamMemberTrigger on OpportunityTeamMember (after insert,after delete) {
    new OpportunityTeamMemberTriggerHandler().run('OpportunityTeamMember','Opportunity_Team_Member_Trigger__c');
}