/**
** @author        Nikhil kulkarni 
** @date          7/01/2025
** @description   This class check events in Employee master and Reassign Approver accordingliy.
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Nikhil Kulkarni       3/01/2025       UDBTEY-4684    Initial Version
**
*/
public without sharing class CheckEmployeeMasterEvents {

     /**
    * @description This method check events in hirerchy of users and returns the employee with no events running.
    * @author Nikhil Kulkarni | 07-01-2024 
    * @param userId
    * @return string
    **/
    public static UserEventWrapper checkEventsMain(string userId, Opportunity loanApplication,Approval__c approvalRec){
        string approverId = userId;
        //check employee master events---------
        List<Loan_Approval_Comments__c> objComments = new List<Loan_Approval_Comments__c>();
        UserEventWrapper eventWrapperMain = new UserEventWrapper();
        UserEventWrapper eventWrapperold = new UserEventWrapper();
        Boolean eventStatus;
        do{
            UserEventWrapper empWrappernew = checkEmployeeEvents(approverId);
            eventStatus = empWrappernew.status;
            if(eventStatus){
                approverId = empWrappernew.managerId;
                eventWrapperold = empWrappernew;
                objComments.add(createCommentsRecord(empWrappernew,loanApplication,approvalRec));
            }else{
                if(eventWrapperold.status == null){
                    eventWrapperold.status = false;
                }
                eventWrapperMain = eventWrapperold;
            }
           
        }while (eventStatus);
        insert as System objComments;
        System.debug(LoggingLevel.INFO,'objComments :'+objComments);
        System.debug(LoggingLevel.INFO,'eventWrapperMain :'+eventWrapperMain.status);
        return eventWrapperMain;
    }
	
     /**
    * @description This method check events in Employee master and Reassign Approver accordingliy.
    * @author Nikhil Kulkarni | 07-01-2024 
    * @param userId
    * @return UserEventWrapper
    **/
    public static UserEventWrapper checkEmployeeEvents(string userId){  
        UserEventWrapper event = new UserEventWrapper();
        try{
        //get employee master record for the User..
        List<user_branch__c> empMstr = [SELECT Id,Event__c,Event_Reason__c,Sales_User_Level__c,Role_By_Job_Contract__c,
                                        User__c,User__r.Name,
                                        Manager__r.User__c,Manager__r.Sales_User_Level__c,Manager__r.User__r.Name
                                        FROM User_Branch__c 
                                        WHERE User__c=:userId  WITH SYSTEM_MODE ORDER BY createdDate];
        System.debug(LoggingLevel.INFO, 'EmpMster rec: '+empMstr);                            
        if(!empMstr.isEmpty()){
            User_Branch__c employee = empMstr[0];
            if(employee.Event__c != null){
                List<Events_and_Resaons__mdt> eventsMetaData = [SELECT Id,DeveloperName,Label,MasterLabel,Reason__c 
                                                            FROM Events_and_Resaons__mdt 
                                                            WHERE Label=:employee.Event__c WITH SYSTEM_MODE];
                system.debug('eventsMetaData:'+eventsMetaData+':'+employee.Manager__c);
                if(!eventsMetaData.isEmpty() && employee.Manager__c != null){
                    event.status = true;
                    event.event = eventsMetaData[0].Label;
                    event.reason = eventsMetaData[0].Reason__c;
                    event.managerId = employee.Manager__r.User__c;
                    event.managerLevel = employee.Manager__r.Sales_User_Level__c;
                    event.managerName = employee.Manager__r.User__r.Name;
                    event.approveId = employee.User__c;
                    event.approveLevel = employee.Sales_User_Level__c;
                    event.approveName = employee.User__r.Name;
                    
                }else{
                    event.status = false;
                    event.errorMessage = 'Metadata/Manager not found.';
                }
            }else{
                event.status = false;
            }  
        }else{
            event.status = false;
            event.errorMessage = 'Employee Master not found.';
        }
    }catch(exception ex){
        system.debug('79 : '+ex.getMessage()+''+ex.getLineNumber());
    }
    return event;
    }

    
     /**
    * @description This method returns the Approval Comments record.
    * @author Nikhil Kulkarni | 07-01-2024 
    * @param empMstrWraper
    * @param loanApp
    *  @param approvalRec
    * @return Loan_Approval_Comments__c
    **/
    public static Loan_Approval_Comments__c createCommentsRecord(UserEventWrapper empMstrWraper, Opportunity loanApp, Approval__c approvalRec){
        string strComments = 'Record Forwarded From : '+empMstrWraper.approveName+' To : '+empMstrWraper.managerName+' Due to '+empMstrWraper.event;
        Loan_Approval_Comments__c objComments = new Loan_Approval_Comments__c();

        objComments.To_User_Level__c = empMstrWraper.managerLevel;
        objComments.From_User_Level__c = empMstrWraper.approveLevel;
        objComments.To_User__c = empMstrWraper.managerId;
        objComments.From_User__c = empMstrWraper.approveId;
        objComments.Comments__c = strComments;
        objComments.Action__c = GlobalConstants.FORWARD;
        objComments.Approval__c = approvalRec.Id;
        objComments.Loan__c = loanApp.Id;

        return objComments;

    }


    /**
    * @description : wrapper for employee master events;
    */
    public class UserEventWrapper{
        @auraEnabled public Boolean status { get; set; }
        @auraEnabled public String errorMessage { get; set; }
        @auraEnabled public String event { get; set; }
        @auraEnabled public String reason { get; set; }
        
        @auraEnabled public string managerId {get; set;}
        @auraEnabled public string managerLevel {get; set;}
        @auraEnabled public string managerName {get; set;}

        @auraEnabled public string approveId {get; set;}
        @auraEnabled public string approveLevel {get; set;}
        @auraEnabled public string approveName {get; set;}
    }
    
}