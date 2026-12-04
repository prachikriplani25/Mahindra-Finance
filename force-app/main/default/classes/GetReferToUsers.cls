/**
** @author        Nikhil kulkarni 
** @date          3/01/2025
** @description   this class is used to Get users to refer in appoval component.
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Nikhil Kulkarni       3/01/2025       UDBTEY-4560    Initial Version
**
*/
public without sharing class GetReferToUsers {
	
     /**
    * @description : This method returns users for Refer functinality only from bes hirerchy;
    * @param oppId
    */
        @AuraEnabled(cacheable=true)
        public static list<referalWrapper> getAllUsersFromHirerchy(string oppId){
        list<referalWrapper> usersInHirerchyMain = new list<referalWrapper>();
                list<string> lstCreditRoles = new list<string>();
        list<string> UserIdsToRemove = new list<string>();
        string nsmApproverId;
        Opportunity oppoRec;
        Approval__c apprRec;
        string beCode;
        string CurrentuserId = UserInfo.getUserId();
        UserIdsToRemove.add(CurrentuserId);
        string CurrentuserRoleId = UserInfo.getUserRoleId();
        String creditRoles = System.Label.Credit_Hirarchy_Roles;
        try{

            List<Opportunity> lstoppoRec = [Select id,Sector__c,Contract_Type__c,BE_Code__c,Branch__c,Credit_Approver__c from opportunity where id =:oppId];
            string userRole = [Select id,Name from userRole where Id=:CurrentuserRoleId].Name;
            lstCreditRoles = System.Label.Credit_Hirarchy_Roles.split(',');
            if(!lstoppoRec.isEmpty()){
            UserIdsToRemove.add(lstoppoRec[0].Credit_Approver__c);
                list<User_Branch_Mapping__c> creditusers = [SELECT id,User__c,User__r.Name,User__r.SAP_ID__c,Role__c,Branch__c 
                                                            FROM User_Branch_Mapping__c 
                                                            WHERE Branch__c =:lstoppoRec[0].Branch__c 
                                                            AND Role__c != null ORDER BY Role__c ASC];
                if(!creditusers.isEmpty()){
                    for(User_Branch_Mapping__c usr : creditusers){
                        referalWrapper refObj = new referalWrapper();
                        refObj.name = usr.User__r.Name;
                        refObj.role = usr.Role__c;
                        refObj.Level = usr.Role__c;
                        refObj.userId = usr.User__c;
                        refObj.sapId = usr.User__r.SAP_ID__c;
                        usersInHirerchyMain.add(refObj);
                    }
                }
           
                    beCode = lstoppoRec[0].BE_Code__c;
                    oppoRec = lstoppoRec[0];
                    //get Managers till L3
                    usersInHirerchyMain.addAll(getAboveManagers(beCode,false));
                    //Get NSM Approver L4
                    nsmApproverId = ApprovalUtility.getNSMApprover(oppoRec, apprRec);
                    //get users from L4-L8
                    if(nsmApproverId != null){
                    User_Branch__c employee = ApprovalUtility.getEmployeeMaster(nsmApproverId);
                        usersInHirerchyMain.addAll(getAboveManagers(employee.SAP_ID__c,true));
                    }else{
                        referalWrapper lastRecord = usersInHirerchyMain[usersInHirerchyMain.size() - 1];
                        usersInHirerchyMain.addAll(getAboveManagers(lastRecord.sapId,true));
                    }
                    
                    System.debug(LoggingLevel.INFO,'nsmApproverId : '+usersInHirerchyMain);
            
            usersInHirerchyMain = removeUsers(usersInHirerchyMain,UserIdsToRemove);
        }
        } catch(Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return usersInHirerchyMain;
    }

    /**
    * @description : This method returns users from role hirerchy;
    * @param beCOde
    */
    public static list<referalWrapper> getAboveManagers(string beCOde,boolean aboveNsm){
        list<referalWrapper> usersInHirerchy = new list<referalWrapper>();
        list<user_branch__c> userBranchList = new list<user_branch__c>();
        Map<string,string> mapofRoleAndLevel = new Map<string,string>();
       
        if(string.isNotBlank(beCode)){

            List<Role_Hierarchy__mdt> rolesList = Role_Hierarchy__mdt.getAll().values();
            if(!rolesList.isEmpty()){
                for(Role_Hierarchy__mdt role : rolesList ){
                    mapofRoleAndLevel.put(role.Role__c,role.level__c);
                }
            }

            userBranchList.add(ApprovalUtility.getManagers(beCode));
            System.debug(LoggingLevel.INFO,'userBranchList : '+userBranchList);
            for(User_Branch__c usr : userBranchList){
            try{
                if(usr != null){
                    
                     if(usr.Role_By_Job_Contract__c != null && usr.User__c!= null && aboveNsm) 
                    {
                        referalWrapper refObj = new referalWrapper();
                        refObj.name = usr.User__r.Name;
                        refObj.role = usr.Role_By_Job_Contract__c;
                        refObj.userId = usr.User__c;
                        refObj.Level = mapofRoleAndLevel.get(refObj.role);
                        refObj.sapId = usr.SAP_ID__c;
                        refObj.event = usr.Event__c;
                        usersInHirerchy.add(refObj);
                    }

                    if(usr.Manager__r.Role_By_Job_Contract__c != null &&  usr.Manager__r.User__c!= null) 
                    {
                        referalWrapper refObj = new referalWrapper();
                        refObj.name = usr.Manager__r.User__r.Name;
                        refObj.role = usr.Manager__r.Role_By_Job_Contract__c;
                        refObj.userId = usr.Manager__r.User__c;
                        refObj.Level = mapofRoleAndLevel.get(refObj.role);
                        refObj.sapId = usr.Manager__r.SAP_ID__c;
                        refObj.event = usr.Manager__r.Event__c;
                        usersInHirerchy.add(refObj);
                    }

                    if(usr.Manager__r.Manager__r.Role_By_Job_Contract__c != null && usr.Manager__r.Manager__r.User__c != null ) 
                    {
                        referalWrapper refObj = new referalWrapper();
                        refObj.name = usr.Manager__r.Manager__r.User__r.Name;
                        refObj.role = usr.Manager__r.Manager__r.Role_By_Job_Contract__c;
                        refObj.userId = usr.Manager__r.Manager__r.User__c;
                        refObj.Level = mapofRoleAndLevel.get(refObj.role);
                        refObj.sapId = usr.Manager__r.Manager__r.SAP_ID__c;
                        refObj.event = usr.Manager__r.Manager__r.Event__c;
                        usersInHirerchy.add(refObj);
                    }

                    if(usr.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null && usr.Manager__r.Manager__r.Manager__r.User__c != null ) 
                    {
                        referalWrapper refObj = new referalWrapper();
                        refObj.name = usr.Manager__r.Manager__r.Manager__r.User__r.Name;
                        refObj.role = usr.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c;
                        refObj.userId = usr.Manager__r.Manager__r.Manager__r.User__c;
                        refObj.Level = mapofRoleAndLevel.get(refObj.role); 
                        refObj.sapId = usr.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                        refObj.event = usr.Manager__r.Manager__r.Manager__r.Event__c;
                        usersInHirerchy.add(refObj);
                    }
                    
                    if(usr.Manager__r.Role_By_Job_Contract__c == 'SBM' && usr.Manager__r.Role_By_Job_Contract__c != null && usr.Manager__r.User__c != null) 
                    {
                        referalWrapper refObj = new referalWrapper();
                        refObj.name = usr.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name;
                        refObj.role = usr.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c;
                        refObj.userId = usr.Manager__r.Manager__r.Manager__r.Manager__r.User__c;
                        refObj.Level = mapofRoleAndLevel.get(refObj.role);
                        refObj.sapId = usr.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                        refObj.event = usr.Manager__r.Manager__r.Manager__r.Manager__r.Event__c;
                        usersInHirerchy.add(refObj);
                    }

                    if(usr.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null && usr.Manager__r.Manager__r.Manager__r.Manager__r.User__c != null && aboveNsm) 
                    {
                        referalWrapper refObj = new referalWrapper();
                        refObj.name = usr.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name;
                        refObj.role = usr.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c;
                        refObj.userId = usr.Manager__r.Manager__r.Manager__r.Manager__r.User__c;
                        refObj.Level = mapofRoleAndLevel.get(refObj.role);
                        refObj.sapId = usr.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                        refObj.event = usr.Manager__r.Manager__r.Manager__r.Manager__r.Event__c;
                        usersInHirerchy.add(refObj);
                    }

                    if(usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c != null && usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c != null && aboveNsm) 
                    {
                        referalWrapper refObj = new referalWrapper();
                        refObj.userId =  usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c;
                        refObj.name = usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__r.Name;
                        refObj.role = usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Role_By_Job_Contract__c;
                        refObj.sapId = usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.SAP_ID__c;
                        refObj.event = usr.Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.Event__c;
                        refObj.Level = mapofRoleAndLevel.get(refObj.role);
                        usersInHirerchy.add(refObj);
                    }
                }
            }catch(exception ex)
            {
                Log.error(ex, Log.SeverityType.High);
            }
            }
        }
        System.debug(LoggingLevel.INFO,'usersInHirerchy : '+usersInHirerchy);
        return usersInHirerchy;
    }
    
    /**
    * @description : this method is to Remove Current user form List;
    */
    public static list<referalWrapper> removeUsers(list<referalWrapper> listOfReferalUsers,list<string> userIds){
        list<referalWrapper> LstreferalUsers = new list<referalWrapper>();
        Set<String> uniqueIds = new Set<String>();
        Map<string,Events_and_Resaons__mdt> eventsMap = new  Map<string,Events_and_Resaons__mdt>();

        List<Events_and_Resaons__mdt>  eventsMetaData = [SELECT Id,DeveloperName,Label,MasterLabel,Reason__c 
                                                    FROM Events_and_Resaons__mdt WITH SYSTEM_MODE];
        for(Events_and_Resaons__mdt events : eventsMetaData){
            eventsMap.put(events.Label,events);
        }   

        for(referalWrapper usr : listOfReferalUsers){
            if(!userIds.contains(usr.userId) && !eventsMap.containsKey(usr.event)){
                if (!uniqueIds.contains(usr.userId)) {
                    uniqueIds.add(usr.userId);
                    LstreferalUsers.add(usr);
                }
            }
        }
        return LstreferalUsers;

    }
    
    /**
    * @description : wrapper for refer users;
    */
    public class referalWrapper{
        @auraEnabled public String name { get; set; } 
        @auraEnabled public string role {get; set;}
        @auraEnabled public string userId {get; set;}
        @auraEnabled public string Level {get; set;}
        @auraEnabled public string sapId {get; set;}
        @auraEnabled public string event {get; set;}
    }
}