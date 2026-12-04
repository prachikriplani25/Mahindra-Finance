/**
** @author        Pragya Awasthi
** @date          04/10/2023
** @description   This class is used to fetch Tasks related to Loan Application and update Status to Completed
** Test class :   FetchTaskforPostSanctionNotesScreenTest
*/
public with sharing class FetchTaskDataforPostSanctionNotesScreen {
    @AuraEnabled(cacheable=true)
    public static List<Task> getTasks(Id opportunityId) {
        List<Task> tskList  = new List<Task>(); // RG : Initiated single list of task which is returned irrespective of whether we find task in query or not
        tskList = [SELECT Id, Description, Status 
                                  FROM Task 
                                  WHERE RecordType.Name = 'Notes' 
                                  AND Loan__c =: opportunityId 
                                  WITH USER_MODE
                                  Order by CreatedDate ASC ];
        return tskList;
    }
    @AuraEnabled
    public static void updateTask(String tasklist){
        try{
            // RG: Added logic to deserialze the list of task and update it.
            List<Task> tsk = (List<Task>) JSON.deserialize(tasklist, List<Task>.class);
            update AS USER tsk;
        } catch(Exception e){
            log.error(e.getMessage(), Log.SeverityType.Low);
            log.saveLogs();
            // RG : Added below to throw exception on lwc component
            AuraHandledException ex = new AuraHandledException(e.getMessage());
            ex.setMessage(e.getMessage());
            throw ex;
        }
    }
}