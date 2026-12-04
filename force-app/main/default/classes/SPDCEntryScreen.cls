/**
** @author        Pragya Awasthi
** @date          09/11/2023
** @description   This class is used for SPDC screen to update SPDC fields on SPDC Document Checklist record associated to a Loan Application
** Test class :   SPDCEntryScreenTest
*/
public with sharing class SPDCEntryScreen {
    /** 
    * @description : To get the data requoired for SPDC Create screen
    * @param recordId 
    * @return : DocDetailsWrapper
    */  
    @AuraEnabled
    public static DocDetailsWrapper getData(Id recordId){
       DocDetailsWrapper docDetailsWrap = new DocDetailsWrapper(); 
       List <Document_Checklist__c> docChecklist = [SELECT Id, Document__c, View_Document__c,Loan__c,
                                                    Number_Of_Cheques_Branch_Ops__c,SPDC_Entry_Checker_Status__c,
                                                    SPDC_Entry_Maker__c,SPDC_Entry_Checker__c,
                                                    CPC_Remarks__c, Document_Master__c
                                                    FROM Document_Checklist__c 
                                                    WHERE Document__c =:GlobalConstants.SECURITY_POST_DATED
                                                    AND Loan__c =:recordId 
                                                    AND Related_Document_Checklist__c = Null
                                                    WITH USER_MODE];
       if(docChecklist!=null && !docChecklist.isEmpty()){
        docDetailsWrap.docChecklistRecord = docChecklist[0];
       }
       Id profileId=userInfo.getProfileId();
       String profileName=[Select Id,Name from Profile where Id=:profileId WITH SYSTEM_MODE].Name;
       if(profileName == GlobalConstants.CPC_USER){
        docDetailsWrap.isCPCUser = true;
        // check whether open task exist for the current logged in cpc user
        String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        Id currentUserId = userInfo.getUserId();
        Set<String> caseTypeSet =new Set<String>{'Sent Back', 'Completed', 'Closed'};                    
        List<Case> caseRecList =[SELECT Id FROM Case
                                WHERE Status NOT IN :caseTypeSet
                                AND Type =:GlobalConstants.SPDC_ENTRY_CHECKER_TASK_TYPE 
                                AND Loan_Application__c =:recordId 
                                AND RecordTypeId =:caseRecordTypeId 
                                AND OwnerId =:currentUserId WITH USER_MODE LIMIT 1 ];                    
            if(caseRecList!=null &&!caseRecList.isEmpty()){
                docDetailsWrap.caseRecord =caseRecList[0];
            }
        }else if(profileName == GlobalConstants.BRANCH_OPS_USER){
        docDetailsWrap.isBranchOpsUser = true;
        docDetailsWrap.isCPCUser = false;
        }

       return docDetailsWrap;
    }
     /** 
    * @description : To get BankMasterDetails
    * @param ifscCodeEntered 
    * @return : BankDetailsWrapper
    */ 
    @AuraEnabled(cacheable = true)
    public static BankDetailsWrapper getBankMasterDetails(String ifscCodeEntered){
        BankDetailsWrapper bankDetails = new BankDetailsWrapper();
        List<Bank_Branch_Master__c> bankMaster = [SELECT Id, IFSC_Code__c, Branch_Name__c, Bank_Name__c 
                                                  FROM Bank_Branch_Master__c 
                                                  WHERE IFSC_Code__c != NULL AND IFSC_Code__c =: ifscCodeEntered 
                                                  WITH USER_MODE];
        if(bankMaster.size() ==0){
        bankDetails.bankName = '';
        bankDetails.branch = '';
        }
        else{
          bankDetails.bankName = bankMaster[0].Bank_Name__c;
          bankDetails.branch = bankMaster[0].Branch_Name__c; 
        }
        return bankDetails;
    }

     /** 
    * @description : To get update document checklist and create a case record
    * @param recordId 
    */ 
    @AuraEnabled
    public static void getLoanandCreateCase(Id recordId) {
           try{
            List <Opportunity> oppList = [SELECT Id, Application_Id__c 
                                          FROM Opportunity 
                                          WHERE Id =: recordId WITH USER_MODE];

            List<Document_Checklist__c> docChecklist = [SELECT Id, Loan__c, SPDC_Entry_Checker_Status__c FROM Document_Checklist__c 
                                                		WHERE Document__c =:GlobalConstants.SECURITY_POST_DATED 
                                                		AND Loan__c =: oppList[0].Id AND Related_Document_Checklist__c = Null	
                                                		WITH SYSTEM_MODE];
               if(docChecklist.isEmpty()){
                   throw new GenericException('No SPDC document checklist');
               }
               else{
                    String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
                    Group cpcQueue = [SELECT Id, Type 
                                        FROM Group 
                                        WHERE Name = :GlobalConstants.CPC_EXECUTIVE_QUEUE AND Type = 'Queue' 
                                        WITH USER_MODE];
                    Case newCase = new Case();
                    newCase =CaseService.getEntryCaseRec(oppList[0],docChecklist[0],caseRecordTypeId);
                    insert AS USER newCase;
                    docChecklist[0].SPDC_Entry_Checker_Status__c = 'Open';
                    update AS System docChecklist[0];
               }
        }catch(Exception ex){
            throw new AuraHandledException(ex.getMessage());
        }
    }

     /** 
    * @description : To update  document checklist and case record
    * @param docChecklistRecord 
    * @param caseId 
    * @param action 
    * @param comments 
    */
    @AuraEnabled
    public static void updateCaseAndDocumentChecklist(Document_Checklist__c docChecklistRecord,
                                                      Id caseId,
                                                      String action,
                                                      String comments){
        try{
            List<SObject> sobjectRecords = new List<SObject>();
            String checkerStatus;
            Document_Checklist__c documentChecklist = new Document_Checklist__c(Id=docChecklistRecord.Id);
            Case caseRec =new Case();
            caseRec.Id =caseId;
            if(action == GlobalConstants.PROCEED_ACTION){
                checkerStatus = GlobalConstants.COMPLETED;
                caseRec.Status =GlobalConstants.COMPLETED;
            }
            if(action == GlobalConstants.SEND_BACK_ACTION){
                caseRec.Status =GlobalConstants.SENT_BACK_ACTION;
                checkerStatus = GlobalConstants.SEND_BACK;
                documentChecklist.CPC_Remarks__c = comments;
                sendCustomNotification(docChecklistRecord.Loan__c,Label.SPDC_Sendback_Notification_Title,
                                      Label.SPDC_Sendback_Notification_Body,UserInfo.getUserId(),
                                       new Set<String>{docChecklistRecord.SPDC_Entry_Maker__c}
                                       ,GlobalConstants.CUSTOM_NOTIFICATION_TYPE);
            }
            sobjectRecords.add(caseRec);

            documentChecklist.SPDC_Entry_Checker_Status__c =checkerStatus;
            documentChecklist.SPDC_Entry_Checker__c = UserInfo.getUserId();
            sobjectRecords.add(documentChecklist);

            if(sobjectRecords!=null && !sobjectRecords.isEmpty()){
                Update as System sobjectRecords;
            }
        }catch(Exception ex){
            throw new AuraHandledException(ex.getMessage());
        }
    }

     /** 
    * @description : To send notification
    * @param targetObjectId 
    * @param title 
    * @param body 
    * @param senderId 
    * @param recipientsIds 
    * @param notificationType 
    */

    public static void sendCustomNotification(Id targetObjectId,
                                              String title,
                                              string body,
                                              Id senderId,
                                              Set<String> recipientsIds,
                                              String notificationType
                                              ){
        Messaging.CustomNotification notification = new Messaging.CustomNotification();
        notification.setBody(body);
        notification.setTitle(title);
        notification.setSenderId(senderId);
        CustomNotificationType notificationTypeRecord = [SELECT Id FROM CustomNotificationType 
                                                                WHERE DeveloperName =:notificationType WITH SYSTEM_MODE];
        notification.setNotificationTypeId(notificationTypeRecord.Id);
        notification.setTargetId(targetObjectId); 
        notification.send(recipientsIds);
    }
     /** 
    * @description : wrapper class for bank details
    */
    public class BankDetailsWrapper{
        @AuraEnabled public String bankName;
        @AuraEnabled public String branch;
    }
    
    /** 
    * @description : main wrapper class for sending data
    */
    public class DocDetailsWrapper{
        @AuraEnabled public Document_Checklist__c docChecklistRecord = new Document_Checklist__c();
        @AuraEnabled public Boolean isCPCUser = false;
        @AuraEnabled public Boolean isBranchOpsUser = false;
        @AuraEnabled public Case caseRecord = new Case();
        // @AuraEnabled public Boolean isOpenTasExist;
        // @AuraEnabled public Id openTaskId;
    }

}