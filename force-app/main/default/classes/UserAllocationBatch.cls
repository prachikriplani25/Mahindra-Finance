/**
 * @description       : This batch is created to add/remove users from the queue as per the record created in custom Object User_Allocation_Mapping__c
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 06-12-2023
 * @last modified by  : Rohit Goel
**/
public without sharing class UserAllocationBatch implements  Database.Batchable<sObject>,System.Schedulable,Database.Stateful {
    Map<String,Id> queueMap = new Map<String,Id>();
    List<Id> processedId = new List<Id>(); // store the user id which are processed or added in the queue
    List<User_Allocation_Mapping__c> processedRecords = new List<User_Allocation_Mapping__c>();
    List<User_Allocation_Mapping__c> deleteRecords = new List<User_Allocation_Mapping__c>();
    public UserAllocationBatch(){
        for(Group g : [SELECT Id,Name,DeveloperName from Group where Type = 'Queue' WITH SYSTEM_MODE ]){
            queueMap.put(g.DeveloperName,g.Id);
        }
    }
    /**
    * @description Start method to gather all the data on which processing needs to be done.
    * @author Rohit Goel | 01-12-2023 
    * @param bc 
    * @return Database.QueryLocator 
    **/
    public Database.QueryLocator start(Database.BatchableContext bc){
        // Queue_Name__c
        String query = 'SELECT Id,End_Date__c,Start_Date__c,User__c,Status__c,Queue_Name__c FROM User_Allocation_Mapping__c where End_Date__c = YESTERDAY OR Start_Date__c = YESTERDAY or Status__c = \'In-Active\' ' ;
        return Database.getQueryLocator(query);
}
    public void execute(Database.BatchableContext bc,List<User_Allocation_Mapping__c> scope){   
        List<GroupMember> addMembers = new List<GroupMember>();
        List<Id> userId = new List<Id>(); // to be removed
        try{
            for(User_Allocation_Mapping__c ua : scope){
                GroupMember g = new GroupMember();
                if(!processedId.contains(ua.user__c) && queueMap.containsKey(ua.Queue_Name__c) && ua.Start_Date__c.daysBetween(System.today())==1  && ua.Status__c == GlobalConstants.ACTIVE){
                    g.UserOrGroupId = ua.user__c;
                    g.GroupId = queueMap.get(ua.Queue_Name__c);
                    addMembers.add(g);
                    processedId.add(ua.user__c);
                    ua.Processed__c =true;
                    processedRecords.add(ua);
                }
                else if(queueMap.containsKey(ua.Queue_Name__c) && (ua.End_Date__c.daysBetween(System.today())==1 || ua.Status__c == GlobalConstants.INACTIVE)){
                    userId.add(ua.User__c); 
                    deleteRecords.add(ua); // Deleting the record as soon as its inactive or end date has passed.
                }
            }
            System.debug(LoggingLevel.DEBUG,'@@3' + userId);
            System.debug(LoggingLevel.DEBUG,'@@4' + processedId);
            System.debug(LoggingLevel.DEBUG,'@@4' + addMembers);
            List<Sobject> combinedDelete = new List<Sobject>();
            if(!userId.isEmpty()){
                DELETE as system [SELECT ID from GROUPMEMBER where UserorGroupId =: userID];
            }
            if(!addMembers.isEmpty()){
                INSERT as system addMembers;
            }
        }
        catch(Exception ex){
            Log.error(ex, Log.SeverityType.High); Log.saveLogs();
        }
    }
    /**
    * @description Finish method
    * @author Rohit Goel | 04-12-2023 
    * @param bc 
    **/
    public void finish(Database.BatchableContext bc){
        if(!deleteRecords.isEmpty()){
            System.debug(LoggingLevel.DEBUG,'Deleting records ' + deleteRecords);
            DELETE as System deleteRecords;
        }
        if(!processedRecords.isEmpty()){
            UPDATE AS SYSTEM processedRecords;
        }
    }
    /**
    * @description Execute method of schedulable class
    * @author Rohit Goel | 24-11-2023 
    * @param sc 
    **/
    public void execute(SchedulableContext sc){
        Database.executeBatch(new UserAllocationBatch(),200);
    }
}