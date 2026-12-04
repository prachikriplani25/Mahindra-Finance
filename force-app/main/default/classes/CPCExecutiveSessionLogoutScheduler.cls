/**
* @description       : Scheduler to auto logout CPC Executive Session.
* @author            : Sachin Badgujar
* @group             : 
* @last modified on  : 06-12-2023
* @last modified by  : Rohit Goel
**/
public without sharing class CPCExecutiveSessionLogoutScheduler implements Schedulable {
    /**
    * @description execute method
    * @author Sachin Badgujar  | 12-04-2023
    * @param ctx
    **/
    public void execute(SchedulableContext ctx) {
        // Fetch CPC Executive users
        List<User> cpcExecutives = [SELECT Id FROM User WHERE UserRole.Name in (:GlobalConstants.CPC_EXECUTIVE_ROLE,:'Smart Branch Accountant') AND IsActive = true WITH SYSTEM_MODE];
        if (!cpcExecutives.isEmpty()) {
            // Get active AuthSessions for CPC Executive
            List<AuthSession> activeSessions = [SELECT Id FROM AuthSession WHERE UsersId IN :cpcExecutives WITH SYSTEM_MODE];
            // Delete CPC Executive active sessions in bulk
            if (!activeSessions.isEmpty()) {
                
                // Use Database.delete for bulk deletion
               
                list<Database.DeleteResult> saveResult =   Database.delete(activeSessions, false,AccessLevel.SYSTEM_MODE);
                for(Database.DeleteResult deleteResult : saveResult){
                  
                    if(!deleteResult.isSuccess()){
                        Log.error('Deletion Of Record - '+deleteResult.getId()+' is failed because of Exception - '+deleteResult.getErrors(), Log.SeverityType.Low);

                    }
                }
            }
			Log.saveLogs();
        }
        
        //Force logout case status
        List<String> forceLogoutCaseStatus = App_Constants__mdt.getInstance('Force_Logout_Case_Status').Value__c.split(',');
       String jobName = 'Reassign Cases ' + Datetime.now();
       system.scheduleBatch(new CaseQueueAssignmentBatch(forceLogoutCaseStatus, cpcExecutives), jobName, 15);
    }
    
    
}