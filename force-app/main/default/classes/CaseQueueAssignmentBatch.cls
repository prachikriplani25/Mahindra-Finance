/**
* @description       : Batch class to update case queue
* @author            : Snehil Jaiswal
* @group             : 
* @last modified on  : 30-01-2025
* @last modified by  : Snehil Jaiswal
**/
public without sharing class CaseQueueAssignmentBatch implements Database.Batchable<sObject>, Schedulable{
    List<String> forceLogoutCaseStatus ;
    Set<String> cpcUserIds;
    List<User> cpcExecutives;
    /**
    * @description Constructor to define initial level variable
    * @param forceLogoutCaseStatus
    * @param cpcExecutives
    */
    public CaseQueueAssignmentBatch(List<String> forceLogoutCaseStatus, List<User> cpcExecutives){
        this.forceLogoutCaseStatus = forceLogoutCaseStatus;
        this.cpcExecutives = cpcExecutives;
        this.cpcUserIds = new Set<String>();
        for(UserServicePresence usp : [SELECT Id,ServicePresenceStatus.MasterLabel,UserId from UserServicePresence 
                                       where UserId in : cpcExecutives and IsCurrentState = true and 
                                       ServicePresenceStatus.MasterLabel = 'Available']){
            this.cpcUserIds.add(usp.UserId);
        }
    }
     /**
    * @description get the data in start context
    * @param batchContext
    * @return List<Case>
    */
    public List<Case> start(Database.BatchableContext batchContext){
        return [SELECT Id, Run_Assignment_Logic__c,Loan_Application__c,Branch_Name__c,Type,Business_vertical__c,OwnerId, Status 
                                   FROM Case 
                                   where OwnerId not in :cpcUserIds and Status in:forceLogoutCaseStatus  
                                   WITH SYSTEM_MODE];
    }
    /**
    * @description to  process and update the case
    * @param batchContext
    * @param scope
    */
    public void execute(Database.BatchableContext batchContext,List<Case> scope){ 
        try{
            List<Case> pendingCases = CaseQueueAssignmentHandler.populateCaseQueueDetails(scope, false);
            List<Database.SaveResult> srList =Database.update(pendingCases,false, AccessLevel.SYSTEM_MODE);
            processErrors(srList, pendingCases);
        }catch(Exception ex) {
            Log.error(ex,Log.SeverityType.High);
        }
        finally{
            Log.saveLogs();
        } 
    }
    /**
    * @description after processing all the data
    * @param batchContext
    */
    public void finish(Database.BatchableContext batchContext){
        System.debug(LoggingLevel.Info,'Finish');
    }
    /**
    * @description after processing the and save error log
    * @param batchContext
    */
    @TestVisible
    private void processErrors(List<Database.SaveResult> srList, List<Sobject> updateSobjects){
            List<String> failedSobjectRecords = new  List<String>();
        Integer index = 0;
        for (Database.SaveResult sr : srList) {
            if(!sr.isSuccess()) {
                String temp = 'Record with ID ' + updateSobjects[index].get('Id')+ ' failed due to error : ';
                index++;
                // Operation failed, so get all errors                
                for(Database.Error err : sr.getErrors()) {
                    temp += err.getMessage()+ ' ';      
                }
                failedSobjectRecords.add(temp);
            }
        }
        if(!failedSobjectRecords.isEmpty()){
            String failedRecords = String.join(failedSobjectRecords,'; ');
            failedRecords = failedRecords.trim();
            // To store the failed record instance, truncating the string upto the field length if its greater
            failedRecords = failedRecords.length() > 131072 ? failedRecords.subString(0,131072) : failedRecords;
            Log.error(failedRecords,Log.SeverityType.HIGH);
        }
    }
    
    /**
    * @description execute method
    * @author Snehil Jaiswal 
    * @param ctx
    **/
    public void execute(SchedulableContext ctx) {
       
            Database.executeBatch(new CaseQueueAssignmentBatch(forceLogoutCaseStatus, cpcExecutives));
       
    }
}