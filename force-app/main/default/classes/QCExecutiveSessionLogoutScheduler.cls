/**
* @description       : Scheduler to auto logout QC Executive's Sessions and update the QC_Skipped flag as Force Logout.
* @author            : Kavithanbabu
**/
public without sharing class QCExecutiveSessionLogoutScheduler implements Schedulable {
    /**
    * @description execute method
    * @author Kavithanbabu  | 30-08-2024
    * @param ctx
    **/
    public void execute(SchedulableContext ctx) {
        try{
            // Fetch QC Executive users
            List<User> qcExecutives = [SELECT Id FROM User WHERE UserRole.DeveloperName =: GlobalConstants.QC_EXECUTIVE_ROLE AND IsActive = true WITH SYSTEM_MODE];
            
            String sessionType =[SELECT id, Value__c,Name__c FROM App_Constants__mdt Where Name__c='AuthSession_Session_Type' WITH SYSTEM_MODE Limit 1 ]?.Value__c;
            List<String> allSessions = sessionType != null ? sessionType.split(',') : null;
            if (!qcExecutives.isEmpty() && !allSessions.isEmpty()) {
                // Get active AuthSessions for QC Executive
                List<AuthSession> activeSessions = [SELECT Id FROM AuthSession WHERE UsersId IN :qcExecutives WITH SYSTEM_MODE];
                // Delete QC Executive active sessions in bulk
                if (!activeSessions.isEmpty() || Test.isRunningTest()) {
                    // Use Database.delete for bulk deletion
                    Database.delete(activeSessions, false,AccessLevel.SYSTEM_MODE);
                }
            }
            SkipQCCasesAndRelatedOpportunityUpdate caseAndOppUpdateBatch = new SkipQCCasesAndRelatedOpportunityUpdate();
            Database.executeBatch(caseAndOppUpdateBatch,1);
        } catch(Exception e){
            Log.error(e.getMessage(), Log.SeverityType.Low);
        } finally{
            // save logs
            Log.saveLogs();
        }
    }
}