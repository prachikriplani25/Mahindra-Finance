/**
** @author        Deepesh Bansal
** @date          03/09/2025
** @description   This class is used to send the details to AI CPC after the post sanction task is completed.
** Test class : MahindraAIPSCallbackIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal         03/09/2025     Initial Version
**
*/
public without sharing class MahindraAIPSCallbackIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static boolean bypassRefIdCheck = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Skip DML
    **/
    public static void deferDML(){
        skipDML = true;
    }

    /**
    * @description Skip DML
    **/
    public static void bypassRefIdFilter(){
        skipDML = true;
    }
    
    /** 
    * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param recordList
    * @return list of object
    */
    public List<Object> generateRequest(List<Object> recordList){
        CustomAPIResponse notificationReq;
        Object notificationRequest;
        // file content
        Blob fileContent;
        
        if (!recordList.isEmpty()) {
            for (Object objParam : recordList) {
               
                if (objParam instanceof CustomAPIResponse) {
                    //notificationReq = (CustomAPIResponse) objParam;
                    notificationRequest = objParam;
                    
                }else{
                    notificationRequest = objParam;
                }
            }
        }
        return new List<Object>{notificationRequest.toString()};
     }
        
    /**
    * @description this methods performs callout to send notification to MF AI
    * @param applicationId loan application id
    * @param  request details which needs to be sent
    * @return : notification message
    */  
    public static IntegrationUtility.ResponseWrapper sendNotification(Id applicationId, CustomAPIResponse request, String integrationMasterName){
		return sendNotification(applicationId, request,false, integrationMasterName);
    }
    private static IntegrationUtility.ResponseWrapper sendNotification(Id applicationId, Object request, boolean lstParm, String integrationMasterName){  
        //App_Constants__mdt apiKey = [SELECT Name__c,Value__c FROM App_Constants__mdt WHERE Name__c='MF_AI_API_Key' WITH SYSTEM_MODE LIMIT 1];
        IntegrationUtility.ResponseWrapper response;
        List<Opportunity> loanApplicationList = Utility.getLoanApplicationExternalId(applicationId);
        Opportunity loanApplication = loanApplicationList[0];
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null, 
                                                                                                      loanApplication.Id, integrationMasterName);

        if(masterList.size() > 0){
            Integration_Master__c masterRecord = masterList[0];

            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                                                                    masterRecord.Integration_Checklists__r[0]: null;

            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Loan__c = loanApplication.Id,
                                                                                       Integration_Master__c = masterRecord.Id,
                                                                                       Is_Latest__c = true,
                                                                                       Reference_ID__c = uuId.getValue());
            newCheckListRecord.Stop_Retry__c = lstParm;
        
            MahindraAIPSCallbackIntegrationHandler handler = new MahindraAIPSCallbackIntegrationHandler();
            
            utilityInstance = new IntegrationUtility(masterRecord);
            Map<String,String> headerMap = new Map<String,String>();
            //headerMap.put('apiKey',apiKey.Value__c);
            utilityInstance.requestInstance.headersMap = headerMap;
            if(request instanceof CustomAPIResponse){
                CustomAPIResponse notificationRequest = (CustomAPIResponse)request;
                CustomAPIResponse.custom_parameter customPerameter = new CustomAPIResponse.custom_parameter(loanApplication.Environment__c);
                notificationRequest.custom_parameter = customPerameter;
                notificationRequest.refId = bypassRefIdCheck == true ? String.valueOf(newCheckListRecord?.Reference_ID__c) : getLatestAINotificationReferenceID(loanApplication.Id);
                utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{notificationRequest}).get(0);
            }else{
                utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{request}).get(0);
            }
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            if(skipDML){
                utilityInstance.deferDML();
            }
            response = utilityInstance.initiateCallout();
        }
        return response;
    }
    
    /**
    * @description Perform DML
    **/
    public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
    }
    
    /**
    * @description this methods performs retry callout to send notification to MF AI
    * @param checklistRecord
    * @return : IntegrationUtility.ResponseWrapper
    */
    public override IntegrationUtility.ResponseWrapper retry(Integration_Checklist__c checklistRecord){
        IntegrationUtility.ResponseWrapper respo;
        string requestString;
        string requestDocd;
        boolean encrypted;
        if(checklistRecord != null){
            checklistRecord.Is_Latest__c = false;
            encrypted = checklistRecord.Integration_Master__r.Encryption_Required__c;
            List<Integration_Checklist__c> veryRecentRecord = [SELECT Id FROM Integration_Checklist__c WHERE 
                                                      End_Point__c =:checklistRecord.End_Point__c and 
                                                      Loan__c =:checklistRecord.Loan__c and Status__c = :GlobalConstants.COMPLETED
                                                      and CreatedDate > :checklistRecord.CreatedDate
                                                      WITH SYSTEM_MODE order by CreatedDate DESC LIMIT 1];
            //Before retrying it, checking whether the recent record is success or not
            if(veryRecentRecord.isEmpty() && veryRecentRecord.size() == 0) {
                if(checklistRecord.Request__c != null){
                    if(encrypted){
                        Map<String, Object> requestMap =  (Map<String, Object>)JSON.deserializeUntyped(checklistRecord.Request__c);
                        requestString = EncryptionUtility.decryptAPIGeePayloadManagedIV((String)requestMap.get('requestEncryptedData'),checklistRecord.Integration_Master__r.Encryption_Setting__c);
                    }else{
                        requestString = checklistRecord.Request__c; 
                    }
                }else{
                    List<ContentDocumentLink> linkedDocumentslst = [Select id,ContentDocument.Title,LinkedEntityId,ContentDocumentId from ContentDocumentLink where LinkedEntityId = :checklistRecord.Id WITH SYSTEM_MODE];
                        for(ContentDocumentLink linkedDocuments : linkedDocumentslst){
                            if(linkedDocuments.ContentDocument.Title == 'Request'){
                                requestDocd = linkedDocuments.ContentDocumentId;
                            }
                        }
                    if(requestDocd != null){
                        list<ContentVersion> requestContent = [Select id,VersionData from ContentVersion WHERE ContentDocumentId = :requestDocd WITH SYSTEM_MODE];
                        if(!requestContent.isEmpty()){
                            if(encrypted){
                                Map<String, Object> requestMap =  (Map<String, Object>)JSON.deserializeUntyped(requestContent[0].VersionData.toString());
                                requestString = EncryptionUtility.decryptAPIGeePayloadManagedIV((String)requestMap.get('requestEncryptedData'),checklistRecord.Integration_Master__r.Encryption_Setting__c);
                            }else{
                            requestString = requestContent[0].VersionData.toString(); 
                            }
                        
                        }
                    }
                }
            }
        } else {
            checklistRecord.Stop_Retry__c = true;
            UPDATE as system checklistRecord;
        }
       return MahindraAIPSCallbackIntegrationHandler.sendNotification(checklistRecord.Loan__c,requestString, true, checklistRecord.Integration_Master__r.Name);
    }
    
    
    /** 
    * @description This method fetch the latest success MFAINotification Reference Id to related the current post sanction notification with it. 
    * @param recordList
    * @return list of object
    */
    public static String getLatestAINotificationReferenceID(String loanApplicationId){
        List<Integration_Checklist__c> notificationChecklistDetails = [SELECT Id, Reference_ID__c, CreatedDate FROM Integration_Checklist__c WHERE Loan__c =: loanApplicationId AND Integration_Master__r.Name =: GlobalConstants.MF_AI_NOTIFICATION AND Http_Status_Code__c = '200' WITH SYSTEM_MODE ORDER BY Createddate Desc LIMIT 1];
        if(notificationChecklistDetails.size() > 0 && notificationChecklistDetails[0]?.Reference_ID__c != null){
            List<Integration_Checklist__c> psNotificationChecklistDetails = [SELECT Id, Request__c, Reference_ID__c FROM Integration_Checklist__c WHERE Loan__c =: loanApplicationId AND (Integration_Master__r.Name =: GlobalConstants.MF_AI_PS_NOTIFICATION OR Integration_Master__r.Name =: GlobalConstants.MF_AI_PREDO_NOTIFICATION ) AND Http_Status_Code__c = '200' AND Createddate >: notificationChecklistDetails[0].CreatedDate WITH SYSTEM_MODE ORDER BY Createddate Desc LIMIT 1];
            if(psNotificationChecklistDetails.size() == 0 || (psNotificationChecklistDetails.size() > 0 && psNotificationChecklistDetails[0]?.Request__c != null && !psNotificationChecklistDetails[0]?.Request__c.contains(notificationChecklistDetails[0].Reference_ID__c))){
                return notificationChecklistDetails[0].Reference_ID__c;   
            }
        } 
        return null;
     }
}