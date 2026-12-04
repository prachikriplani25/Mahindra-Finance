/**========================================================================================
* @author        : NotifyMissingDMSIntegrationHandler
* @description   : Integration handler to notify FOS about Document Checklist records
*                  that have a GCP Identifier but are missing a DMS Identifier.
* Created Date   : [19/03/2026]
* Integration    : FOSNotification (Integration_Master__c)
*
* Date Modified          Modified By             Description of the update
* 19/03/2026                                     Initial Version
===========================================================================================*/
public without sharing class NotifyMissingDMSIntegrationHandler extends IntegrationHandler {

    private static Boolean skipDML = false;
    private static IntegrationUtility utilityInstance;

    /**
    * @description Skip DML – defers persistence until performDML() is called explicitly.
    **/
    public static void deferDML() {
        skipDML = true;
    }

    /**
    * @description Converts the first element of recordList into the serialised JSON request body.
    * @param recordList List containing the pre-serialised request JSON string
    * @return List<Object> with the request string as the single element
    **/
    public List<Object> generateRequest(List<Object> recordList) {
        if (recordList == null || recordList.isEmpty()) {
            return null;
        }
        for (Object objParam : recordList) {
            if (objParam instanceof String) {
                return new List<Object>{ objParam };
            }
        }
        return null;
    }

    /**
    * @description Sends a notification to FOS listing Document Checklist records that
    *              have a GCP Identifier but are missing a DMS Identifier.
    * @param loanApplicationId  Salesforce Id of the Opportunity / Loan Application
    * @param requestPayload     NotifyMissingDMSRequest wrapper carrying GCP IDs and Checklist IDs
    * @return IntegrationUtility.ResponseWrapper containing HTTP status, raw response and isSuccess flag
    **/
    public static IntegrationUtility.ResponseWrapper sendNotification(
        Id loanApplicationId,
        NotifyMissingDMSRequest requestPayload
    ) {
        IntegrationUtility.ResponseWrapper response;

        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(
            GlobalConstants.FOS_FAILED_DMS_NOTIFICATION_API
        );

        if (!masterList.isEmpty()) {
            Integration_Master__c masterRecord = masterList[0];

            Uuid uuId = new Uuid();
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                Loan__c                = loanApplicationId,
                Integration_Master__c  = masterRecord.Id,
                Is_Latest__c           = true,
                Reference_ID__c        = uuId.getValue()
            );

            NotifyMissingDMSIntegrationHandler handler = new NotifyMissingDMSIntegrationHandler();
            utilityInstance = new IntegrationUtility(masterRecord);

            utilityInstance.requestInstance.request = (String) handler.generateRequest(
                new List<Object>{ JSON.serialize(requestPayload) }
            ).get(0);
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;

            if (skipDML) {
                utilityInstance.deferDML();
            }

            response = utilityInstance.initiateCallout();

            if (response != null && response.statusCode == 200) {
                NotifyMissingDMSResponse parsedResponse = (NotifyMissingDMSResponse) JSON.deserialize(
                    response.response, NotifyMissingDMSResponse.class
                );
                if (parsedResponse != null && 'success'.equalsIgnoreCase(parsedResponse.status)) {
                    response.isSuccess = true;
                }
            }
        }

        return response;
    }

    /**
    * @description Performs deferred DML when skipDML mode was used.
    **/
    public static void performDML() {
        if (utilityInstance != null) {
            utilityInstance.save();
        }
    }

    // ─── Request Wrappers ────────────────────────────────────────────────────

    /**
    * @description Top-level request body sent to the FOSNotification API.
    *              Contains the Loan Application ID and the list of documents missing DMS.
    */
    public class NotifyMissingDMSRequest {
        public String loanApplicationId;
        public String leadId;
        public String customerId;
        public List<DocumentDetail> documents;

        public NotifyMissingDMSRequest(String loanApplicationId, String leadId, String customerId, List<DocumentDetail> documents) {
            this.loanApplicationId = loanApplicationId;
            this.leadId = leadId;
            this.customerId = customerId;
            this.documents         = documents;
        }
    }

    /**
    * @description Represents one Document Checklist entry in the request payload.
    */
    public class DocumentDetail {
        public String gcpIdentifier;
        public String checklistId;

        public DocumentDetail(String gcpIdentifier, String checklistId) {
            this.gcpIdentifier = gcpIdentifier;
            this.checklistId   = checklistId;
        }
    }

    // ─── Response Wrapper ────────────────────────────────────────────────────

    /**
    * @description Parsed representation of the FOSNotification API response.
    *              status  – 'success' or 'failure'
    *              message – human-readable outcome message from the external system
    */
    public class NotifyMissingDMSResponse {
        public String status;
        public String message;
    }
}