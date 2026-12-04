/**
** @author        Ashok
** @date          08/06/2023
** @description   This class is for FOS Notification API
** Modification Log:
** Test class : FOSIntegrationRestServiceTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Ashok           	08/06/2023      Initial Version
** Bayineni Krishna     01/12/2026      SN-12738 - Integration master passed as parameter to redirect notification to SALPL Web
**
*/
public without sharing class FOSAPIIntegrationHandler extends IntegrationHandler{

    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;

    /**
    * @description Skip DML
    **/
    public static void deferDML(){
        skipDML = true;
    }

    /**
    * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param recordList
    * @return list of object
    */
    public List<Object> generateRequest(List<Object> recordList){
        Object notificationRequest;
        if (!recordList.isEmpty()) {
            for (Object objParam : recordList) {
                 notificationRequest = objParam;
            }
        }
        return new List<Object>{notificationRequest.toString()};
     }

     /**
    * @description this methods performs callout to send notification to FOS
    * @param applicationId
    * @param request
    * @param action
    * @return : notification message
    */
    public static IntegrationUtility.ResponseWrapper sendNotification(Id applicationId, String request, String action){
        return sendNotification(applicationId, request, action, true, GlobalConstants.FOSNotificationMaster); //SN-12738
    }

    /**
    * @description SN-12738 - send notification with the given integration master (used by retry)
    * @param applicationId
    * @param request
    * @param action
    * @param masterName
    * @return : notification message
    */
    public static IntegrationUtility.ResponseWrapper sendNotification(Id applicationId, String request, String action, String masterName){ //SN-12738
        return sendNotification(applicationId, request, action, true, masterName); //SN-12738
    } //SN-12738

    /**
    * @description this methods performs callout to send notification to FOS
    * @param applicationId
    * @param  request
    * @return : notification message
    */
    public static IntegrationUtility.ResponseWrapper sendNotification(Id applicationId, CustomAPIResponse request){
		return sendNotification(applicationId, request, GlobalConstants.FOSNotificationMaster); //SN-12738
    }

    /**
    * @description SN-12738 - send notification with the given integration master (FOS or SALPL Web)
    * @param applicationId
    * @param request
    * @param masterName
    * @return : notification message
    */
    public static IntegrationUtility.ResponseWrapper sendNotification(Id applicationId, CustomAPIResponse request, String masterName){ //SN-12738
		return sendNotification(applicationId, request, request?.data?.request?.action?.replace(' ','-').tolowercase(), false, masterName); //SN-12738
    } //SN-12738

    private static IntegrationUtility.ResponseWrapper sendNotification(Id applicationId, Object request, String action, boolean lstParm, String masterName){ //SN-12738
        IntegrationUtility.ResponseWrapper response;
        String integrationMasterName = String.isNotBlank(masterName) ? masterName : GlobalConstants.FOSNotificationMaster; //SN-12738
        List<Opportunity> loanApplicationList = Utility.getLoanApplicationExternalId(applicationId);
        Opportunity loanApplication = loanApplicationList[0];
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null,
                                                                                                      loanApplication.Id,
                                                                                                      integrationMasterName); //SN-12738
        Opportunity opp = [SELECT Id, Disbursement_Details_CPC_Remarks__c from Opportunity where Id=:applicationId WITH SYSTEM_MODE Limit 1];

        if(masterList.size() > 0){
            Integration_Master__c masterRecord = masterList[0];
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Loan__c = loanApplication.Id,
                                                                                       Integration_Master__c = masterRecord.Id,
                                                                                       Is_Latest__c = true,
                                                                                       Reference_ID__c = uuId.getValue());
            newCheckListRecord.Stop_Retry__c = lstParm;
            newCheckListRecord.Is_Duplicate__c = lstParm;

            FOSAPIIntegrationHandler handler = new FOSAPIIntegrationHandler();

            utilityInstance = new IntegrationUtility(masterRecord);

            String newEndPoint = utilityInstance.requestInstance.endpointURL.removeEnd('/');

            utilityInstance.requestInstance.endpointURL = newEndPoint+'/'+ action;
            if(request instanceof CustomAPIResponse){
                CustomAPIResponse notificationRequest = (CustomAPIResponse)request;
                CustomAPIResponse.custom_parameter customPerameter = new CustomAPIResponse.custom_parameter(loanApplication.Environment__c);
                notificationRequest.custom_parameter = customPerameter;
                notificationRequest.refId = String.valueOf(newCheckListRecord?.Reference_ID__c);
                notificationRequest.sector = loanApplication.Sector__c;
                System.debug('###opp.Disbursement_Details_CPC_Remarks__c: '+opp.Disbursement_Details_CPC_Remarks__c);
                if(opp.Disbursement_Details_CPC_Remarks__c != null && opp.Disbursement_Details_CPC_Remarks__c.contains(GlobalConstants.LOAN_DISCOVERY_DEVIATION_WARNING)){ //MT-17364
                    notificationRequest.data.request.Deviation_Details = GlobalConstants.LOAN_DISCOVERY_LDD;
                    System.debug('### notificationRequest: '+notificationRequest);
                }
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

    public override IntegrationUtility.ResponseWrapper retry(Integration_Checklist__c checklistRecord){
        IntegrationUtility.ResponseWrapper respo;
        string requestString;
        string requestDocd;
         string action;
        boolean encrypted;
        String masterName = GlobalConstants.FOSNotificationMaster; //SN-12738
        if(checklistRecord != null){
            checklistRecord.Is_Latest__c = false;
            if(String.isNotBlank(checklistRecord.Master_Name__c)){ //SN-12738
                masterName = checklistRecord.Master_Name__c; //SN-12738
            } //SN-12738
            if(checklistRecord.End_Point__c.contains('sf-callback/')){ //SN-12738
           		action = checklistRecord.End_Point__c.substringAfter('sf-callback/');
            }else{ //SN-12738
                action = checklistRecord.End_Point__c.substringAfterLast('/'); //SN-12738
            } //SN-12738
            encrypted = checklistRecord.Integration_Master__r.Encryption_Required__c;

            List<Integration_Checklist__c> veryRecentRecord = [SELECT Id FROM Integration_Checklist__c WHERE
                                                      End_Point__c =:checklistRecord.End_Point__c and
                                                      Loan__c =:checklistRecord.Loan__c and Status__c = :GlobalConstants.COMPLETED
                                                      and CreatedDate > :checklistRecord.CreatedDate
                                                      WITH SYSTEM_MODE order by CreatedDate DESC LIMIT 1];
            //Before retrying it, checking whether the recent record is success or not
       		if(veryRecentRecord.size() == 0 || veryRecentRecord == NULL) {
                if(checklistRecord.Request__c != null){
                    Map<String, Object> requestMap =  (Map<String, Object>)JSON.deserializeUntyped(checklistRecord.Request__c);
                    requestString = (String)requestMap.get('requestEncryptedData');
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
                            Map<String, Object> requestMap =  (Map<String, Object>)JSON.deserializeUntyped(requestContent[0].VersionData.toString());
                            requestString = (String)requestMap.get('requestEncryptedData');

                        }
                    }
                }
            } else {
                checklistRecord.Stop_Retry__c = true;
                UPDATE as system checklistRecord;
            }
        }
       return FOSAPIIntegrationHandler.sendNotification(checklistRecord.Loan__c,requestString,action,masterName); //SN-12738
    }
}