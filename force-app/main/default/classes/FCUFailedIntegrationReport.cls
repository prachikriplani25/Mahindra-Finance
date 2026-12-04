/**========================================================================================
* @author : FCUFailedIntegrationReport
* @description Batch Class of send OneApp Failed Integration Report.
* Created Date: [23/07/2024]
* Created By: Yashwanth 
* 
* Date Modified                Modified By                  Description of the update
*  23/07/2024                  Gutha Yashwanth                 Created Test Class
===========================================================================================*/
public without sharing class FCUFailedIntegrationReport implements Schedulable,Database.Batchable<sObject>,Database.Stateful
{
    string body = '<table style="border-collapse: collapse;border-spacing: 0;width: 100%;border: 1px solid #ddd;" border="1"><tr style="background-color: #f2f2f2;"><th>Integration Checklist: Integration Reference #</th><th>Loan Application Id</th><th>Loan Branch</th><th>FCU Manager</th><th>FCU Status</th><th>Http Status Code</th><th>Response</th><th>Created Date</th></tr>';
    boolean failedRecords = false;
    Set<Id> checkIds = new Set<Id>();
    integer currentDateRecords = 0;
    /**
    * @description start method
    * @param bc batchablecontext
    * @return query locator
    **/
    public Database.QueryLocator start(Database.BatchableContext bc)
    {
        Date lastMonthDate = System.today() - integer.valueOf(label.Last_N_days);
        return Database.getQueryLocator([SELECT Id,Name,Http_Status_Code__c,Response__c,CreatedDate,Loan__c
                                         FROM Integration_Checklist__c 
                                         WHERE Integration_Master__r.Name =:GlobalConstants.ONE_APP_NOTIFICATION 
                                         AND Loan__r.FCU_Status__c !=''
                                         AND DAY_ONLY(CreatedDate) > :lastMonthDate
                                         AND Loan__r.RecordType.Name =:GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_ONEAPP_LABEL with SYSTEM_MODE order By CreatedDate Desc]);
    }
    
    /**
    * @description execute method
    * @param bc batchablecontext
    * @param scope list of sobject
    **/
    public void execute(Database.BatchableContext bc, List<Integration_Checklist__c> integrationCheckList)
    {
        set<Id> loanIds = new set<Id>();
        for(Integration_Checklist__c checkRecord : integrationCheckList){
            loanIds.add(checkRecord.Loan__c);
        }
        Map<Id,Opportunity> opportunityMap = new Map<Id,Opportunity>();
        if(!loanIds.isEmpty()){
            for(Opportunity loanRecord : [SELECT Id,Name,Branch__r.Name,FCU_Manager__r.Name,FCU_Status__c,LastModifiedDate,(SELECT Id,Name,Http_Status_Code__c,Response__c,CreatedDate FROM Integration_Checklists__r WHERE Integration_Master__r.Name =: GlobalConstants.ONE_APP_NOTIFICATION order By CreatedDate Desc LIMIT 1) 
                                          FROM Opportunity 
                                          WHERE FCU_Status__c !='' 
                                          AND RecordType.Name =:GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_ONEAPP_LABEL
                                          AND Id =:loanIds with SYSTEM_MODE order By LastModifiedDate Desc]){
                if(!loanRecord.Integration_Checklists__r.isEmpty() && !checkIds.contains(loanRecord.Integration_Checklists__r[0].Id) && loanRecord.Integration_Checklists__r[0].Http_Status_Code__c !='200'){
                    opportunityMap.put(loanRecord.Integration_Checklists__r[0].Id,loanRecord);
                    checkIds.add(loanRecord.Integration_Checklists__r[0].Id);
                }
            }
            for(Integration_Checklist__c checkRecord : integrationCheckList){
                if(opportunityMap.containskey(checkRecord.Id)){
                    body = body+'<tr><td>'+checkRecord.Name+'</td><td>'+opportunityMap.get(checkRecord.Id).Name+'</td><td>'+opportunityMap.get(checkRecord.Id).Branch__r.Name+'</td><td>'+opportunityMap.get(checkRecord.Id).FCU_Manager__r.Name+'</td><td>'+opportunityMap.get(checkRecord.Id).FCU_Status__c+'</td><td>'+checkRecord.Http_Status_Code__c+'</td><td>'+checkRecord.Response__c+'</td><td>'+checkRecord.CreatedDate.format('d/MM/y')+'&nbsp;'+checkRecord.CreatedDate.format('K:mm:s a')+'</td></tr>';
                    failedRecords = true;
                    if(checkRecord.CreatedDate.date() == system.today())
                    {
                        currentDateRecords = currentDateRecords+1;
                    }
                }
            }
        }
    }
    
    /**
    * @description finish method
    * @param bc batchablecontext
    **/
    public void finish(Database.BatchableContext bc) {
        if(failedRecords == true){
            body = '<br/>Total todays Record: &nbsp;'+currentDateRecords+'<br/><br/>'+body;
            body = body+'</table>';
            String toemail = label.OneApp_Failed_Report_EmailId;
			List<String> sentToEmails = toemail.split(',');
            Set<String> emailSet = new Set<String>();
            emailSet.addAll(sentToEmails);
            List<String> toEmails = new List<String>();
            for(User objUser : [SELECT Id,Email FROM User WHERE Email =:sentToEmails with SYSTEM_MODE]){
                toEmails.add(objUser.Id);
                if(emailSet.contains(objUser.Email)){
                    emailSet.remove(objUser.Email);
                }
            }
            toEmails.addall(emailSet);
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setOrgWideEmailAddressId(Utility.getOrgWideEmailId()); 
            email.setToAddresses(toEmails);
            email.setSubject(label.One_App_Failed_Integrations_Email_Subject);
            
            email.setHtmlBody(body);
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email });
        }
    }
    
    /**
    * @description execute method
    * @param sc SchedulableContext
    **/
    public void execute(SchedulableContext sc) {
        FCUFailedIntegrationReport batch = new FCUFailedIntegrationReport(); 
        database.executebatch(batch);
    }
}