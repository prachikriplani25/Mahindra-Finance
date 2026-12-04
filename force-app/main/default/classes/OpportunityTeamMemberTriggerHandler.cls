/**
** @author        Abdul
** @date          21/09/2023
** @description   Handler for OpportunityTeamMemberTrigger
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date             Description
** --------------------------------------------------------------------------------------------
** Abdul           	    21/09/2023          Initial Version
**
*/
public without sharing class OpportunityTeamMemberTriggerHandler extends TriggerHandler {
    /**
    * @description This method handles after insert event
	*/
    public override void afterInsert() {
        shareRecordsToOpportunityTeamUsers((List<OpportunityTeamMember>)Trigger.New,false);
    }

    /**
     * @description This method handles after delete event
	 */
    public override void afterDelete() {
        shareRecordsToOpportunityTeamUsers((List<OpportunityTeamMember>)Trigger.old,true);
    }

    /**
     * @description To share the related records with Opportunity team members
     * @param opportunityTeamList
     * @param isDelete
     */
    public void shareRecordsToOpportunityTeamUsers(List<OpportunityTeamMember> opportunityTeamList,Boolean isDelete){
       
        try{
            Map<String,Map<Id,Set<Id>>> roleOpprtUserIdMap = new Map<String,Map<Id,Set<Id>>>();
            Set<Id> opportunityIds = new Set<Id>();
            List<CPC_Sharing_Configuration__mdt> cpcSharingMetadata = OpportunityTeamMemberTriggerHandler.cpcSharingConfiguration;
            Set<String> roleList = getRolesFromConfiguration(cpcSharingMetadata);
            for (OpportunityTeamMember opprtTeamMember : opportunityTeamList) {
                System.debug(LoggingLEVEL.Info, 'opprtTeamMember: ' + opprtTeamMember);
                // check the team member role exists in configured role list
                String teamMemberRole = opprtTeamMember.TeamMemberRole;
                if(roleList.contains(teamMemberRole)){
                    Map<Id,Set<Id>> opprtUserIdMap = new Map<Id,Set<Id>>();
                    Id opprtId = opprtTeamMember.OpportunityId;
                    opportunityIds.add(opprtId);
                    if(roleOpprtUserIdMap.containsKey(teamMemberRole)){
                        opprtUserIdMap = roleOpprtUserIdMap.get(teamMemberRole);
                    }
                    if(!opprtUserIdMap.containsKey(opprtId)){
                        opprtUserIdMap.put(opprtId,new Set<Id>());
                    }
                    opprtUserIdMap.get(opprtId).add(opprtTeamMember.UserId);
                        
                    roleOpprtUserIdMap.put(teamMemberRole,opprtUserIdMap);    
                }
            }
            if(roleOpprtUserIdMap!=null && roleOpprtUserIdMap.size() > 0){
                shareOrDeleteRelatedRecordsAccess(roleOpprtUserIdMap,opportunityIds,isDelete);
            }
        }
        catch(Exception ex){Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }    
    }
     /**
     * @description To share the related records
     * @param roleOpprtUserIdMap
     * @param opportunityIds
     * @param isDelete
	 */
    public void shareOrDeleteRelatedRecordsAccess( Map<String,Map<Id,Set<Id>>> roleOpprtUserIdMap,
                                                   Set<Id> opportunityIds,
                                                    Boolean isDelete){
       
        List<CPC_Sharing_Configuration__mdt> cpcSharingMetadata = OpportunityTeamMemberTriggerHandler.cpcSharingConfiguration;
        List<SObject> sharingObjectList = new List<SObject>();
        for(CPC_Sharing_Configuration__mdt cpcMetadata : cpcSharingMetadata){

            // query to get the sobject records based on configuration meta data. 
            // number of custom metadata records need to be less than 10
            List<SObject> sobjList = getSObjectRecords(cpcMetadata,opportunityIds);

            // To which roles the records to be shared is configured in metadata 
            List<String> teamRoles = cpcMetadata?.Team_Role__c?.trim().split(',');
            if(sobjList!=null && !sobjList.isEmpty() && teamRoles!=null && !teamRoles.isEmpty()){
                Id opportunityId;
                String realtionShipField = cpcMetadata.Application_Relationship_Field_API_Name__c;
                String shareobjectName;
                String objectName;
                objectName = cpcMetadata.Object_API_Name__c;
                shareobjectName = objectName.endsWith('__c') ? objectName.split('__')[0] + '__Share' : objectName+ '__Share';  
                Set<Id> userIds = new Set<Id>();
                // To share each record with the users from opportunity team member
                for(SObject sobj : sobjList){
                    // if relatioship exists then get the Opporunity Id value
                    if(String.isNotBlank(realtionShipField)){
                        if(realtionShipField.contains('.')){
                            opportunityId = (Id)Utility.getParentFieldValue(sobj,realtionShipField);
                        }else{
                            opportunityId = (Id)sobj.get(realtionShipField);
                        }
                    }
                    // for each role get the opportunity Ids and its userIds to be shared
                    for(String role : teamRoles){
                        if(roleOpprtUserIdMap.containsKey(role) && roleOpprtUserIdMap.get(role).containsKey(opportunityId)){
                            Map<Id,Set<Id>> opprtUserIdMap = roleOpprtUserIdMap.get(role);
                                userIds = opprtUserIdMap.get(opportunityId);
                                if(isDelete){
                                    sharingObjectList.addAll(getExistingSharingRelatedRecords(shareobjectName,userIds,(Id)sobj.get('Id')));    
                                }else{
                                    sharingObjectList.addAll(Utility.getSharingRecords(shareobjectName,userIds,(Id)sobj.get('Id'),cpcMetadata.Access_Level__c,null));
                                }
                        }
                    }
                }
            }
        }
        // To create or delete the sharing records
        if(!sharingObjectList.isEmpty()){
            createOrDeleteRelatedRecordsAccess(sharingObjectList,isDelete);
        }
    }

    /**
     * @description To create or delete related records access
     * @param sharingObjectList
     * @param isDelete
     */
    private void createOrDeleteRelatedRecordsAccess(List<SObject> sharingObjectList,
                                                    Boolean isDelete){
        List<SObject> failedSobjectRecords = new  List<SObject>();
            if(isDelete){
                //delete as system sharingObjectList;
                Database.DeleteResult[] deleteResultList = Database.delete(sharingObjectList, false);
                // Iterate through saveResultList based on isSuccess capture the failed records
                Integer index=0;
                for (Database.DeleteResult sr : deleteResultList) {
                     // if record if failed to create
                    if (!sr.isSuccess()) {
                        failedSobjectRecords.add(sharingObjectList[index]);
                    }
                    index++;
                }
            }else{
               // insert as system sharingObjectList;
                Database.SaveResult[] saveResultList = Database.insert(sharingObjectList, false,
                                                                    AccessLevel.SYSTEM_MODE);
                // Iterate through saveResultList based on isSuccess capture the failed records
                Integer index=0;
                 // if record failed to delete
                for (Database.SaveResult sr : saveResultList) {
                    if (!sr.isSuccess()) {
                            failedSobjectRecords.add(sharingObjectList[index]);
                    }
                    index++;
                }
            }
            if(!failedSobjectRecords.isEmpty()){
                String failedRecords = JSON.serialize(failedSobjectRecords);
                failedRecords = failedRecords.trim();
                // To store the failed record instance, truncating the string upto the field length if its greater
                failedRecords = failedRecords.length() > 131072 ? failedRecords.subString(0,131072) : failedRecords;
                Log.error(failedRecords,Log.SeverityType.HIGH);
            }
    }
    /**
     * @description To get the sharing instance records
     * @param sharingObjectName
     * @param userIds
     * @param recordId
     * @return List<SObject>
     */
    public List<SObject> getExistingSharingRelatedRecords(String sharingObjectName,
                                    Set<Id> userIds,
                                    Id recordId){
        List<SObject> sharingObjectRecords = new List<SObject>();
        Set<String> fieldList = new Set<String>{'Id'};
        String queryTemplate = 'Select {0}'+
            					 ' From {1}'+
             						' WHERE  ParentId=:recordId'+
             							'{2} '+
                               'WITH SYSTEM_MODE '; 
        String query = String.format(queryTemplate,
                                            new List<String> {String.join(fieldList,','),sharingObjectName,
                                                 ' AND UserOrGroupId IN:userIds'
                                                }
                                           );
        sharingObjectRecords = Database.query(query);               
        return sharingObjectRecords;
    }

      /** @description To get the configuration records */
      public static List<CPC_Sharing_Configuration__mdt> cpcSharingConfiguration{
        get{
            if(cpcSharingConfiguration == null){
                cpcSharingConfiguration = [SELECT DeveloperName,
                                                  Object_API_Name__c,
                                                  Application_Relationship_Field_API_Name__c,
                                                  Filter_Condition__c,
                                                  Team_Role__c,
                                                  Access_Level__c
                                         FROM CPC_Sharing_Configuration__mdt
                                         WHERE IsActive__c = true
                                         WITH SYSTEM_MODE];
            }
            return cpcSharingConfiguration;
        }
        set;
    }

    /** 
    * @description To get the records based on config metadata
    * @param cpcSharingConfigMetList
    * @return Set<String>
    */
    private static Set<String> getRolesFromConfiguration(List<CPC_Sharing_Configuration__mdt> cpcSharingConfigMetList){
        Set<String> roleList = new Set<String>();
        for(CPC_Sharing_Configuration__mdt cpcMetadata : cpcSharingConfigMetList){
            if(cpcMetadata.Team_Role__c!=null){
                List<String> teamRoles = cpcMetadata.Team_Role__c?.split(',');
                roleList.addAll(teamRoles);
            }
        }
        return roleList;
    }

     /** 
    * @description To get the records based on config metadata
    * @param cpcSharingConfigMet
    * @param opprtunityIds
    * @return List<SObject>
    */
    private static List<SObject> getSObjectRecords(CPC_Sharing_Configuration__mdt cpcSharingConfigMet,
                                                   Set<Id> opprtunityIds){
         Set<String> fieldList = new Set<String>{'Id'};
         if(String.isNotBlank(cpcSharingConfigMet.Application_Relationship_Field_API_Name__c)){
            fieldList.add(cpcSharingConfigMet.Application_Relationship_Field_API_Name__c);
         }
         String queryTemplate = 'Select {0}'+
            					 ' From {1}'+
             						' WHERE  {2} IN :opprtunityIds'+
             							'{3} '+
                               'WITH SYSTEM_MODE '; 
        String query = String.format(queryTemplate,
                                            new List<String> {String.join(fieldList,','),cpcSharingConfigMet.Object_API_Name__c, 
                                                String.isNotBlank(cpcSharingConfigMet.Application_Relationship_Field_API_Name__c) ? cpcSharingConfigMet.Application_Relationship_Field_API_Name__c: 'Id',
                                               String.isNotBlank(cpcSharingConfigMet.Filter_Condition__c) ? ' AND '+cpcSharingConfigMet.Filter_Condition__c : ''}
                                           );                                               
        System.debug(LoggingLevel.INFO,'query'+ query);
        List<SObject> sobjList = Database.query(query);
        return sobjList;
    }
}