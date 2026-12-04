/**
 * @description       : This is the batch class where we are stamping age on Opportunity, Checklist records and sending emails and bell notification as per the escalation bucket
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 25-12-2023
 * @last modified by  : Rohit Goel
**/
public with sharing class ReminderEscalationBatch implements Database.Batchable<sObject>,Database.Stateful , System.Schedulable {
    @testvisible List<Opportunity> oppBEEmail = new List<Opportunity>(); //Note Stateful It will store the opportunities where we want to send email to BE
    @testvisible Map<String,List<String>> abmMap = new Map<String,List<String>>(); // NOTE stateful  holds the ABM Id for BE and list of Application Number for which reminder needs to go out
    @testvisible Date calculatedDate ;
    @testvisible Id defaultBusinessHourId;
    @testvisible Set<String> branchOpsId = new Set<String>(); // NOTE stateful
    @testvisible public static Integer NOTIFICATION_LIMIT = 10000;
    
    @testvisible Set<String> escalatedUser = new Set<String>(); // NOTE Stateful
    @testvisible Map<String,Map<String,String>> userHierarchyMap = new Map<String,Map<String,String>>(); // Used to hold each user hierarchy till top
    private final Map<String, Object> pageRef = new Map<String, Object>{
        'type' => 'standard__namedPage',
        'attributes' => new Map<String, Object>{
            'pageName' => 'home'
        }
    };
    /**
    * @description Constructor for batch. We are creating pre-requisite maps here.
    * @author Rohit Goel | 23-11-2023 
    **/
    public ReminderEscalationBatch(){
        // We are doing below to restrict no of opportunites we extract. We are taking into account only last 35 days opportunity so that we can stamp age on them and divide them in escalation buckets
        defaultBusinessHourId =  [SELECT Id FROM BusinessHours WHERE  Name =: System.Label.Base_Business_Hour WITH SYSTEM_MODE LIMIT 1]?.Id;
        DateTime dt =BusinessHours.addGMT(defaultBusinessHourId,System.today(),-1134000000); // Today - 35 days except weekends.
        calculatedDate = Date.newInstance(dt.year(), dt.month(), dt.day());  
        // We have only 5 level of hierarchy hence using SOQL only rather than recursive function.
        // BE user are not part of SF hence we will use their SAP ID to identify them individually
        for(User_Branch__c ub : [SELECT Id,Manager__r.User__c,
        Manager__r.Manager__r.User__c,
        Manager__r.Manager__r.Manager__r.User__c,
        Manager__r.Manager__r.Manager__r.Manager__r.User__c,
        Manager__r.Manager__r.Manager__r.Manager__r.Manager__r.User__c,Role__c,User__c,SAP_ID__c from User_Branch__c where Role_By_Job_Contract__c ='BE']){
            Map<String,String> tempMap = new Map<String,String>();
            tempMap.put('abmID',ub.Manager__r?.User__c);
            tempMap.put('dmID',ub.Manager__r?.Manager__r?.User__c);
            tempMap.put('chID',ub.Manager__r?.Manager__r?.Manager__r.User__c);
            tempMap.put('phID',ub.Manager__r?.Manager__r?.Manager__r?.Manager__r.User__c);
            tempMap.put('bhID',ub.Manager__r?.Manager__r?.Manager__r?.Manager__r?.Manager__r.User__c);
            userHierarchyMap.put(ub?.SAP_ID__c,tempMap);
        }
    }
    /**
    * @description Start method to gather all the data on which processing needs to be done.
    * @author Rohit Goel | 23-11-2023 
    * @param bc 
    * @return Database.QueryLocator 
    
    **/
    public Database.QueryLocator start(Database.BatchableContext bc){
        // We are also checking Loan_Account_Number__c should be present on Opportunity, if not then disbursal failed for such Opportunity.
        String query = 'SELECT Id,BE_E_mail__c,Branch__c,Physical_Document_Recieved_Age__c,Branch_Ops_Verification_Status__c,ABM_E_mail__c,DO_Issuance_Date__c,MMFSL_Executive_Name__c,Application_Id__c,BE_Code__c,Loan_Account_Number__c,Branch__r.Branch_State__c,Physical_Verification_Submission_Date__c,Branch_Ops_Personnel__c FROM Opportunity where  DO_Issuance_Date__c >:calculatedDate AND StageName = \'DO Issuance\' AND Loan_Account_Number__c !=null AND DO_Issuance_Date__c < TODAY AND (Branch_Ops_Verification_Status__c = null or Branch_Ops_Verification_Status__c =  \'Completed with Deferred\' or Branch_Ops_Verification_Status__c =\'Received\') WITH SYSTEM_MODE' ;
        return Database.getQueryLocator(query);
    }
    /**
    * @description Execute method which will be called pre-defined batches for data gathered in start method.
    * @author Rohit Goel | 23-11-2023 
    * @param bc 
    * @param scope 
    **/
    public void execute(Database.BatchableContext bc,List<Opportunity> scope){   
        List<Id> oppDeferredID = new List<Id>();
        Map<Id,String> branchStageMapping = new  Map<Id,String>(); // Stores the Branch to its State
        Map<Id,Id> branchBusinessHourMapping = new  Map<Id,Id>();  // Stores the Branch to its corresponding Business Hour
        Set<String> branchStates = new Set<String>();
        List<SObject> updateSobjects = new List<SObject>(); // Will use same list to add both Opportunity and Checklist
        // We are iterating on Opportunities and creating list of deferred opportunities and create branch to its state mapping which will be used to get business hours.
        for(Opportunity o : scope){
            if(o.Branch_Ops_Verification_Status__c == GlobalConstants.COMPLETED_DEFERRED ){
                oppDeferredID.add(o.Id);
            }
            branchStageMapping.put(o.Branch__c,o.Branch__r.Branch_State__c);
        }
        // Branch Id to Business Hour Id map
        branchBusinessHourMapping = Utility.getStateBusinessHoursMapping(branchStageMapping);
        for(Opportunity opp : scope ){
            // Getting business hour id of opportunity as per its state
            String bhourId = branchBusinessHourMapping.containsKey(opp.Branch__c) ? branchBusinessHourMapping.get(opp.Branch__c) : defaultBusinessHourId;
            // Calculating difference between DO Issuance Date and today
            Integer difference = calculateDaysDifference(bhourId,opp.DO_Issuance_Date__c);
            System.debug(LoggingLevel.DEBUG,'@@ Difference' + difference);
            if(opp.Branch_Ops_Verification_Status__c == null){
                // We are checking if no documents are submitted and days difference is 1, we are sending reminder email to BE and bell notification to ABM
                if(difference == 1){
                    oppBEEmail.add(opp); 
                    //  : ABM   This block helps me to create a map of ABM Id -> List of Application number which require reminder notification.
                    String abmId = userHierarchyMap.containsKey(opp?.BE_Code__c) ? userHierarchyMap.get(opp?.BE_Code__c).get('abmID') : '';
                    if(abmMap.containsKey(abmId)){
                        abmMap.get(abmId).add(opp.Loan_Account_Number__c); 
                    }
                    else{
                        abmMap.put(abmId,new List<String>{opp.Loan_Account_Number__c});
                    }
                    //  : ABM End
                }
                //  Adding Escalted User
                addEscalatedUser(difference, opp?.BE_Code__c);
                //  End Escalated User
                // Stamping age on Opportunity only in case no documents are recieved.
                updateSobjects.add(new Opportunity(Id = opp.Id ,Physical_Document_Recieved_Age__c = difference));
            }
            //  Branch Ops
            // We are sending reminder to Branch Ops in case physical file is received but no action has been taken since 1 day.
            else if (opp.Branch_Ops_Verification_Status__c == GlobalConstants.RECEIVED && opp.Physical_Verification_Submission_Date__c !=null ){
                Integer difference2 = calculateDaysDifference(bhourId,opp.Physical_Verification_Submission_Date__c);
                if(difference2 == 1){
                    branchOpsId.add(opp.Branch_Ops_Personnel__c);
                }
                // If physical file is recieved but no action has been taken as per below buckets then escalation notification will be sent
                addEscalatedUser(difference2,opp?.BE_Code__c);
            }
            //  Branch Ops end
        }
         //  Deferred
        for(Document_Checklist__c doc : [SELECT Id,Deferred_Till_Date__c,Loan__c,Loan__r.BE_Code__c,Loan__r.BE_E_mail__c,Loan__r.Branch__c from Document_Checklist__c where Loan__c in :oppDeferredID ]){
            String bhourId = branchBusinessHourMapping.containsKey(doc?.Loan__r?.Branch__c) ? branchBusinessHourMapping.get(doc?.Loan__r?.Branch__c) : null;
            Integer difference = calculateDaysDifference(bhourId,doc.Deferred_Till_Date__c);
            addEscalatedUser(difference,doc?.Loan__r?.BE_Code__c+':'+doc?.Loan__r?.BE_E_mail__c);
            updateSobjects.add(new Document_Checklist__c(Id = doc.Id ,Deferred_Document_Age__c = difference));
        System.debug('@@ Difference--Check--' + difference+ '--bhourId--'+bhourId+'--doc.Deferred_Till_Date__c-'+doc.Deferred_Till_Date__c);
        }
        //  Deferred end
        // First we added all Opporutnities and then Document Checklist records to avoid chunking issues.
      
        if(!updateSobjects.isEmpty()){
            // UPDATE as system  updateSobjects;
            List<Database.SaveResult> srList =Database.update(updateSobjects,false, AccessLevel.SYSTEM_MODE);
            processErrors(srList, updateSobjects);
            
        }
}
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
                Log.saveLogs();
            }
        }
    /**
    * @description Common function to check days difference and put approprite escalated user as per their bucket in the list
    * @author Rohit Goel | 23-11-2023 
    * @param daysDiff 
    * @param key 
    **/
    public void addEscalatedUser(Integer daysDiff, String key){
        // Swith statement works with literal hence we are using if clause.
        // We have added contains key although key will always be present in the map.
              system.debug('daysDiff'+daysDiff+'='+'key-'+key+'--');
        if(daysDiff == Integer.valueOf(System.Label.BH_Bucket) && userHierarchyMap.containsKey(key) & userHierarchyMap.get(key).get('bhID') != null ){
            escalatedUser.add(userHierarchyMap.get(key).get('bhID'));
        }
        else if(daysDiff == Integer.valueOf(System.Label.PH_Bucket) && userHierarchyMap.containsKey(key) && userHierarchyMap.get(key).get('phID') !=null ){
            escalatedUser.add(userHierarchyMap.get(key).get('phID'));
        }
        else if(daysDiff == Integer.valueOf(System.Label.DM_Bucket) && userHierarchyMap.containsKey(key) && userHierarchyMap.get(key).get('dmID') !=null ){
            escalatedUser.add(userHierarchyMap.get(key).get('dmID'));
        }
        else if(daysDiff == Integer.valueOf(System.Label.CH_Bucket) && userHierarchyMap.containsKey(key) && userHierarchyMap.get(key).get('chID') !=null){
            escalatedUser.add(userHierarchyMap.get(key).get('chID'));
        }
        else if(daysDiff == Integer.valueOf(System.Label.ABM_Bucket) && userHierarchyMap.containsKey(key) && userHierarchyMap.get(key).get('abmID') !=null){
            escalatedUser.add(userHierarchyMap.get(key).get('abmID'));
        }
    }
    /**
    * @description This is the finish method we are doing all the processing ie Sending Emails and Notifications here.
    * @author Rohit Goel | 24-11-2023 
    * @param bc 
    **/
    public void finish(Database.BatchableContext bc){
        // Only 5000 mails 
        List<  Messaging.SingleEmailMessage> allMails = new List< Messaging.SingleEmailMessage>(); 
        //  BE Reminder
        for(Opportunity opp : oppBEEmail ){
            allMails.add(beMailFormat(opp));
        }
        if(!allMails.isEmpty() && allMails.size() <= 5000 && System.Label.Enable_Email_Message == 'true'){
            Messaging.SendEmailResult[] results = Messaging.sendEmail(allMails);
        for (Messaging.SendEmailResult result : results) {
            if (result.isSuccess()) {
                System.debug(LoggingLevel.DEBUG,'Email alert sent successfully.');
                }else {
                System.debug(LoggingLevel.DEBUG,'Failed to send email alert: ' + result.getErrors());
                }
                Log.error(JSON.serialize(result.getErrors()),Log.SeverityType.HIGH);
            }
        }
        //  BE Reminder End
        //  ABM 
        for(String abmId : abmMap.keySet() ){
                    sendABMNotification(abmId, String.join(abmMap.get(abmId),', '));
            }
        system.debug('escalatedUser.size()'+escalatedUser.size());
        // We are checking if escalated userlist size is 10000, else splitting it into two lists
        if(escalatedUser.size() <=NOTIFICATION_LIMIT &&  System.Label.Enable_Bell_Notification  == 'true'){
            sendEscalatedNotification(escalatedUser);
        }
        // We are spliting the escalated user set into two different set of 10000 each
        // As max recipient in single notification are limited to 10000
        else{ 
            divideAndSendNotification();
        }
        if(!branchOpsId.isEmpty() && System.Label.Enable_Bell_Notification  == 'true'){
            sendBranchOpsNotification();
        }
        Log.saveLogs();
        }
    @testVisible
    private void divideAndSendNotification(){
		// Set<Set<String>> 
        String str = String.join(escalatedUser,';'); // id1;id2;id3;id4
        List<String> strListStr = str.split(';',NOTIFICATION_LIMIT);
        List<String> tempString  = new List<String>(strListStr);
        tempString.remove(NOTIFICATION_LIMIT-1);
        Set<String> set1 = new Set<String>(tempString);
        Set<String> set2= (Set<String>)JSON.deserialize(JSON.serialize(strListStr[NOTIFICATION_LIMIT-1].split(';')), Set<String>.class);
        if(System.Label.Enable_Bell_Notification  == 'true'){
            sendEscalatedNotification(set1);
            sendEscalatedNotification(set2);
        }        
    }
    /**
    * @description Method to generate email for BE
    * @author Rohit Goel | 24-11-2023 
    * @param opp 
    * @return Messaging.SingleEmailMessage 
    **/
    public Messaging.SingleEmailMessage beMailFormat(Opportunity opp){
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        String[] toAddresses = new String[] {opp?.BE_E_mail__c};
        mail.setOrgWideEmailAddressId(Utility.getOrgWideEmailId());
        mail.setToAddresses(toAddresses);
        mail.setSubject(System.Label.BE_Reminder_Email_Subject + opp.Application_Id__c );
        //Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        String body = 'Dear '+ opp.MMFSL_Executive_Name__c+ ',' +'\n' + System.Label.BE_Reminder_Email_Body1  + opp.Application_Id__c + System.Label.BE_Reminder_Email_Body2;
        mail.setPlainTextBody(body);
        return mail;
    }
    
    /**
    * @description We can only send custom notification one by one ie one notification will be consumed for each ABM
    * @author Rohit Goel | 24-11-2023 
    * @param abmId 
    * @param applicationNumbers 
    **/
    public void sendABMNotification(String abmId, String applicationNumbers){
        CustomNotificationType notificationType = 
            [SELECT Id, DeveloperName 
             FROM CustomNotificationType 
             WHERE DeveloperName=: GlobalConstants.REMINDER_NOTIFICATION]; 
        Messaging.CustomNotification notification = new Messaging.CustomNotification();
        notification.setTitle(System.Label.ABM_Reminder_Notification_Title);
        notification.setBody(System.Label.ABM_Reminder_Notification_Body +  applicationNumbers); //TODO Max Characters 750
        notification.setNotificationTypeId(notificationType.Id);
        notification.setTargetPageRef(JSON.serialize(pageRef)); // pass page ref to component
        try {
            if(System.Label.Enable_Bell_Notification  == 'true'){
                notification.send(new Set<String>{abmId});
            }
        }
        catch (Exception e) {
            Log.error('ABM Notification Error ' + e.getMessage(),Log.SeverityType.HIGH);
        }
    }
    
    /**
    * @description Branchops notification
    * @author Rohit Goel | 24-11-2023 
    **/
    public void sendBranchOpsNotification(){
        CustomNotificationType notificationType = 
            [SELECT Id, DeveloperName 
             FROM CustomNotificationType 
             WHERE DeveloperName=: GlobalConstants.REMINDER_NOTIFICATION]; 
        Messaging.CustomNotification notification = new Messaging.CustomNotification();
        notification.setTitle(System.Label.Reminder_Notification_Title);
        notification.setBody(System.Label.Reminder_Notification_Body); // Max Characters 750
        notification.setNotificationTypeId(notificationType.Id);
        notification.setTargetPageRef(JSON.serialize(pageRef)); // pass page ref to component
        try {
            notification.send(branchOpsId);
        }
        catch (Exception e) {
            Log.error('Branch Ops Notification Error ' + e.getMessage(),Log.SeverityType.HIGH);
        }
    }
    
    /**
    * @description Escalation Notification
    * @author Rohit Goel | 24-11-2023 
    * @param users 
    **/
    public void sendEscalatedNotification(Set<String> users){
        CustomNotificationType notificationType = 
            [SELECT Id, DeveloperName 
             FROM CustomNotificationType 
             WHERE DeveloperName=: GlobalConstants.REMINDER_NOTIFICATION]; 
        Messaging.CustomNotification notification = new Messaging.CustomNotification();
        notification.setTitle(System.Label.Escalation_Notification_Title);
        notification.setBody(System.Label.Escalation_Notification_Body); // Max Characters 750
        notification.setNotificationTypeId(notificationType.Id);
        notification.setTargetPageRef(JSON.serialize(pageRef)); // pass page ref to component
        try {
            notification.send(users);
        }
        catch (Exception e) {
            Log.error('Escalated User Notification Error ' + e.getMessage(),Log.SeverityType.HIGH);
        }
    }
    /**
    * @description Execute method of schedulable class
    * @author Rohit Goel | 24-11-2023 
    * @param sc 
    **/
    public void execute(SchedulableContext sc){
        Database.executeBatch(new ReminderEscalationBatch(),3);
    }
    /**
    * @description Created a function to pass business hour id and date and it will find difference between today and provided date
    * we are assumign 9 hours as working hence dividing with 9*60*60*1000 to convert miliseconds into days.
    * @author Rohit Goel | 22-11-2023 
    * @param bhourId 
    * @param diffDate1 
    * @return Integer 
    **/
    public Integer calculateDaysDifference(String bhourId,Date diffDate1){
        // In case bhourId is not present for branch we are considering difference days as 0
        Integer days = 0;
        if(diffDate1 !=null){
            days = bhourId != null ? (BusinessHours.diff(bhourId,diffDate1,System.today()) / (9*60*60*1000) ).intValue() : 0 ; //TODO can be made dynamic as well
        }
        return days;
    }
}