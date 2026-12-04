/*******************************************************************************************
* @Name         ContentVersionTriggerHandler
* @Author       Ranjith Kumar Kalava 
* @Description  This is the apex trigger handler  for Content Version records.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Ranjith Kumar Kalva      12/06/2023           Initial Creation                                                      
*******************************************************************************************/
public without sharing class ContentVersionTriggerHandler extends TriggerHandler{
    
    /**
  * @description This method handles after insert event
  */
  public override void afterInsert() {
      createDocumentChecklist((List<ContentVersion>)Trigger.New);
  }

    /**
   * @description To create Document Checklist
   * @param contentVersions
   */
  
  public static void createDocumentChecklist(List<ContentVersion> contentVersions) {
     
      Set<Id> oppIds = new Set<Id>();
      for(ContentVersion cv : contentVersions){
          oppIds.add(cv.FirstPublishLocationId);
      }
      Map<Id, Opportunity> opportunityMap = new Map<Id, Opportunity>(
          [SELECT Id, RecordTypeId, (SELECT Id FROM Document_Checklists__r WHERE Category__c = 'FCU') FROM Opportunity WHERE Id IN: oppIds WITH SYSTEM_MODE]
      );
      List<Document_Master__c> otherCategoryDocMaster = [SELECT Id From Document_Master__c
                                                              WHERE Active__c = TRUE
                                                              AND Document_Category__c = 'Others Documents'
                                                              AND Document_Sub_Category__c = 'Others'
                                                              AND Document_Name__c = 'Others'
                                                              WITH SYSTEM_MODE
                                                              LIMIT 1                  
                                                              ];
      if(!opportunityMap.isEmpty() && !otherCategoryDocMaster.isEmpty()){
          List<Document_Checklist__c> dcList = new List<Document_Checklist__c>();
          List<ContentDocumentLink> contentDocumentLinks = new List<ContentDocumentLink>();
          Map<string, Id> cdMap = new Map<string, Id>(); 
          Id oneAppRecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
          for (ContentVersion cv : contentVersions) {
              if(opportunityMap.get(cv.FirstPublishLocationId).RecordTypeId == oneAppRecordTypeId){
                  Document_Checklist__c dc = new Document_Checklist__c(Document_Name__c=cv.Title+' - FCU Report - '+(opportunityMap.get(cv.FirstPublishLocationId).Document_Checklists__r.size()+1),
                                                                       Category__c = 'FCU',
                                                                       Document_Master__c = otherCategoryDocMaster[0].Id,
                                                                       Loan__c =cv.FirstPublishLocationId,
                                                                       Content_Type__c = 'application/pdf',
                                                                       Document_Received_Date__c = System.Now(),
                                                                       Download_Document__c = GlobalConstants.DOWNLOAD_URL+cv.ContentDocumentId
                                                                      );
                  dcList.add(dc);
                  cdMap.put(dc.Document_Name__c, cv.ContentDocumentId);
              }
          }
          
          if(!dcList.isEmpty()){
              Insert as system dcList;
              User us = [SELECT Id, Name FROM User WHERE Id=:UserInfo.getUserId() WITH SYSTEM_MODE];
             
              if(UserInfo.getUserType() != GlobalConstants.USER_TYPE || Test.isRunningTest()){
                  BaseURLSetting__c baseURL = BaseURLSetting__c.getInstance();
                  if(baseURL == null){
                      baseURL = new BaseURLSetting__c();
                  }
                  URL currentUrl = URL.getCurrentRequestUrl();
                  String protocol = currentUrl.getProtocol();
                  String host = currentUrl.getHost();
                  Integer port = currentUrl.getPort();

                  baseURL.CommunityBaseURL__c = protocol + '://' + host + (port != -1 ? ':' + port : '');
                  Upsert as system baseURL;
              }
          }
      }
  }
}