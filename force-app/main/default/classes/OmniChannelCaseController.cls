/**
** @author        Mukund
** @date          06/03/2024
** @description   This class is used to check the availablity of QC omni Channel
** Test class :   OmniChannelCaseControllerTest
**
*/
public without sharing class OmniChannelCaseController {
    /*
    * @description updateQCSkippedFields
    * @param  caseList
    */
	@InvocableMethod(callout=true label='Check the Omni Channel Queue Cases' description='Update the QC Skipped Reasons')
    public static void updateQCSkippedFields(List<Case> caseList){
        try {
            // Return early if nothing to process
            if (caseList == null || caseList.isEmpty()) {
                return;
            }

            // Collect Case Ids
            Set<Id> caseIds = new Set<Id>();
            for (Case c : caseList) {
                if (c != null && c.Id != null) {
                    caseIds.add(c.Id);
                }
            }
            if (caseIds.isEmpty()) {
                return;
            }

            // Load all required Case data in one query
            Map<Id, Case> casesById = new Map<Id, Case>([
                SELECT Id, Loan_Application__c, Loan_Application__r.StageName, Status, OwnerId, Type
                FROM Case
                WHERE Id IN :caseIds
                WITH SYSTEM_MODE
            ]);

            // Gather all queue (Group) OwnerIds from the cases that are in the relevant stages
            Set<Id> queueOwnerIds = new Set<Id>();
            for (Case c : casesById.values()) {
                if (c.OwnerId != null
                    && String.valueOf(c.OwnerId).startsWith('00G')
                    && (c.Loan_Application__r != null)
                    && (c.Loan_Application__r.StageName == GlobalConstants.STAGE_POST_SANCTION
                        || c.Loan_Application__r.StageName == GlobalConstants.STAGE_PRE_DO)) {
                    queueOwnerIds.add(c.OwnerId);
                }
            }
            if (queueOwnerIds.isEmpty()) {
                return;
            }

            // Fetch members for all relevant queues
            List<GroupMember> queueUserGroup = [
                SELECT UserOrGroupId, GroupId
                FROM GroupMember
                WHERE GroupId IN :queueOwnerIds
                WITH SYSTEM_MODE
            ];

            // Build queueId -> member userIds map (only users are considered for presence/capacity)
            Map<Id, Set<Id>> queueIdToUserIds = new Map<Id, Set<Id>>();
            Set<Id> allQueueUserIds = new Set<Id>();
            for (GroupMember gm : queueUserGroup) {
                // Filter only User Ids (starts with 005)
                if (gm != null && gm.UserOrGroupId != null && String.valueOf(gm.UserOrGroupId).startsWith('005')) {
                    if (!queueIdToUserIds.containsKey(gm.GroupId)) {
                        queueIdToUserIds.put(gm.GroupId, new Set<Id>());
                    }
                    queueIdToUserIds.get(gm.GroupId).add(gm.UserOrGroupId);
                    allQueueUserIds.add(gm.UserOrGroupId);
                }
            }

            // Query presence and configured capacity for all available users across all queues
            Map<Id, Integer> userConfiguredCapacity = new Map<Id, Integer>();
            if (!allQueueUserIds.isEmpty()) {
                List<UserServicePresence> uspList = [
                    SELECT Id, ConfiguredCapacity, UserId
                    FROM UserServicePresence
                    WHERE IsCurrentState = true
                    AND ServicePresenceStatus.MasterLabel = 'Available'
                    AND UserId IN :allQueueUserIds
                    WITH SYSTEM_MODE
                ];
                for (UserServicePresence usp : uspList) {
                    userConfiguredCapacity.put(usp.UserId, usp.ConfiguredCapacity);
                }
            }

            // Current capacity (active AgentWork) for all relevant users
            Map<Id, Integer> userCurrentCapacity = new Map<Id, Integer>();
            if (!allQueueUserIds.isEmpty()) {
                for (AggregateResult ar : [
                    SELECT UserId, COUNT(Id) currentCapacity
                    FROM AgentWork
                    WHERE Status = 'Opened' AND UserId IN :allQueueUserIds
                    GROUP BY UserId
                ]) {
                    userCurrentCapacity.put((Id)ar.get('UserId'), (Integer)ar.get('currentCapacity'));
                }
            }

            // Prepare updates
            List<Opportunity> loanAppsToUpdate = new List<Opportunity>();
            List<Case> casesToUpdate = new List<Case>();

            // For each case, determine if QC should be skipped and stage updates accordingly
            for (Case c : casesById.values()) {
                // Only for queue-owned cases in required stages
                if (!(c.OwnerId != null
                      && String.valueOf(c.OwnerId).startsWith('00G')
                      && c.Loan_Application__c != null
                      && c.Loan_Application__r != null
                      && (c.Loan_Application__r.StageName == GlobalConstants.STAGE_POST_SANCTION
                           || c.Loan_Application__r.StageName == GlobalConstants.STAGE_PRE_DO))) {
                    continue;
                }

                // Users in this queue
                Set<Id> queueUsers = queueIdToUserIds.get(c.OwnerId);
                Boolean qcSkipped = true;

                // If we have at least one available user in presence list, compute capacity comparison
                if (queueUsers != null && !queueUsers.isEmpty()) {
                    // Determine if any user has remaining capacity
                    Boolean anyUserHasRemainingCapacity = false;
                    for (Id uid : queueUsers) {
                        Integer configured = userConfiguredCapacity.containsKey(uid) ? userConfiguredCapacity.get(uid) : null;
                        if (configured != null) {
                            Integer current = userCurrentCapacity.containsKey(uid) ? userCurrentCapacity.get(uid) : 0;
                            if (current < configured) {
                                anyUserHasRemainingCapacity = true;
                                break;
                            }
                        }
                    }
                    // If at least one has remaining capacity, then do not skip QC
                    if (anyUserHasRemainingCapacity) {
                        qcSkipped = false;
                    }
                }

                // If no available users (presence list empty for this queue) OR qcSkipped remained true, then update loan app and case
                Boolean noAvailableUsersForQueue = true;
                if (queueUsers != null && !queueUsers.isEmpty()) {
                    // If none of the queue users is present in userConfiguredCapacity map, then no users are "Available"
                    for (Id uid : queueUsers) {
                        if (userConfiguredCapacity.containsKey(uid)) {
                            noAvailableUsersForQueue = false;
                            break;
                        }
                    }
                }

                if (noAvailableUsersForQueue || qcSkipped) {
                    Opportunity loanApp = new Opportunity();
                    loanApp.Id = c.Loan_Application__c;
                    loanApp.QC_Skipped__c = true;
                    loanApp.QC_Status__c = 'QC Skipped';
                    loanApp.ByPassValidationRule__c = true;
                    loanApp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
                    loanApp.QC_Skipped_Reason__c = (qcSkipped) ? 'Capacity Not Available' : 'User Not Available';
                    loanAppsToUpdate.add(loanApp);

                    Case caseToUpdate = new Case(Id = c.Id);
                    caseToUpdate.Status = 'Skipped';
                    casesToUpdate.add(caseToUpdate);
                }
            }

            // Perform DML in bulk using Database methods in system mode as in original code
            if (!loanAppsToUpdate.isEmpty()) {
                update as system loanAppsToUpdate;
            }
            if (!casesToUpdate.isEmpty()) {
                update as system casesToUpdate;
            }

            // Remove bypass after first update
            for (Opportunity opp : loanAppsToUpdate) {
                opp.ByPassValidationRule__c = false;
            }
            if (!loanAppsToUpdate.isEmpty()) {
                update as system loanAppsToUpdate;
            }
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
        } finally{
            // save logs
            Log.saveLogs();
        }
    }
}