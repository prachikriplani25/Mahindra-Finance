/**
** @author        Deepesh Bansal
** @date          20/07/2026
** @description   Callback handler to store process document payloads
*/
public without sharing class ProcessDocumentsRestService implements IIntegrationCallback {

    private static final Integer MAX_UNIQUE_ID_LENGTH = 40;
    private static final String DEFAULT_FILE_PREFIX = 'ProcessDocuments';

    public Integration_Checklist__c execute(
        RestRequest request,
        RestResponse response,
        Integration_Checklist__c callbackChecklist
    ) {
        ResponseWrapper responseBody = new ResponseWrapper();
        response.headers.put('Content-Type', 'application/json');

        try {
            String requestPayload = request.requestBody == null ? null : request.requestBody.toString();
            RequestWrapper payload = parseRequest(requestPayload);
            validateRequest(payload);

            Opportunity loanApplication = fetchLoanApplication(payload.applicationId);
            callbackChecklist.Loan__c = loanApplication.Id;
            /*
            if (isDocumentAlreadyPresent(payload.requestUniqueId)) {
                setFailureResponse(
                    response,
                    responseBody,
                    'Document is already present with external_id__c: ' + payload.requestUniqueId
                );
                return callbackChecklist;
            }

            insertAsContentVersion(loanApplication.Id, payload.requestUniqueId, requestPayload, payload.type);
            */
            //MT-18881-AML
            if (shouldUseAmlCustomStorage(payload.type)) {
                processAmlResponse(
                    loanApplication.Id,
                    payload,
                    requestPayload
                );
            } else {
                // Existing duplicate check and file storage.
                if (isDocumentAlreadyPresent(payload.requestUniqueId)) {
                    setFailureResponse(
                        response,
                        responseBody,
                        'Document is already present with external_id__c: '
                            + payload.requestUniqueId
                    );
                    return callbackChecklist;
                }

                insertAsContentVersion(
                    loanApplication.Id,
                    payload.requestUniqueId,
                    requestPayload,
                    payload.type
                );
            }
            //MT-18881-AML
            responseBody.Status = GlobalConstants.SUCCESS;
            responseBody.ErrorMessage = '';
            response.statusCode = 200;
        } catch (Exception ex) {
            setFailureResponse(response, responseBody, ex.getMessage());
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
        }

        response.responseBody = Blob.valueOf(JSON.serialize(responseBody));
        return callbackChecklist;
    }

    private static void validateRequest(RequestWrapper payload) {
        if (payload == null) {
            throw new GenericException('Invalid request body.', true);
        }
        if (String.isBlank(payload.applicationId)) {
            throw new GenericException('applicationId is required.', true);
        }
        if (String.isBlank(payload.type)) {
            throw new GenericException('Type is required.', true);
        }
        if (String.isBlank(payload.type)) {
            throw new GenericException('type is required.', true);
        }
        if (String.isBlank(payload.requestUniqueId)) {
            throw new GenericException('requestUniqueId is required.', true);
        }
        if (payload.requestUniqueId.length() > MAX_UNIQUE_ID_LENGTH) {
            throw new GenericException('requestUniqueId length must be <= 40.', true);
        }
        if (payload.details == null || payload.details.isEmpty()) {
            throw new GenericException('details are required.', true);
        }
    }

    private static RequestWrapper parseRequest(String requestPayload) {
        try {
            Map<String, Object> payloadMap = (Map<String, Object>) JSON.deserializeUntyped(requestPayload);
            RequestWrapper payload = new RequestWrapper();
            payload.applicationId = toStringValue(payloadMap.get('applicationId'));
            payload.type = toStringValue(payloadMap.get('type'));
            payload.requestUniqueId = toStringValue(payloadMap.get('requestUniqueId'));
            payload.details = parseDetails(payloadMap.get('details'));
            return payload;
        } catch (Exception ex) {
            throw new GenericException('Invalid request body.', true);
        }
    }

    private static List<DetailWrapper> parseDetails(Object detailsObj) {
        List<DetailWrapper> detailWrappers = new List<DetailWrapper>();
        if (!(detailsObj instanceof List<Object>)) {
            return detailWrappers;
        }

        for (Object detailObj : (List<Object>) detailsObj) {
            if (!(detailObj instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> detailMap = (Map<String, Object>) detailObj;
            DetailWrapper detail = new DetailWrapper();
            detail.applicantId = toStringValue(detailMap.get('applicantId'));
            detail.name = toStringValue(detailMap.get('name'));
            detail.creationDateTime = toStringValue(detailMap.get('creationDateTime'));
            detail.requestJson = detailMap.containsKey('requestJson') ? JSON.serialize(detailMap.get('requestJson')) : null;
            detail.responseJson = detailMap.containsKey('responseJson') ? JSON.serialize(detailMap.get('responseJson')) : null;
            detailWrappers.add(detail);
        }
        return detailWrappers;
    }

    private static String toStringValue(Object value) {
        return value == null ? null : String.valueOf(value);
    }

    private static Opportunity fetchLoanApplication(String applicationId) {
        List<Opportunity> opportunities = [
            SELECT Id, Application_Id__c
            FROM Opportunity
            WHERE Application_Id__c = :applicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (opportunities.isEmpty()) {
            throw new GenericException('Loan application not found for applicationId: ' + applicationId, true);
        }
        return opportunities[0];
    }

    private static Boolean isDocumentAlreadyPresent(String requestUniqueId) {
        return [
            SELECT COUNT()
            FROM ContentVersion
            WHERE External_Id__c = :requestUniqueId
            WITH SYSTEM_MODE
        ] > 0;
    }

    private static void insertAsContentVersion(
        Id loanApplicationId,
        String requestUniqueId,
        String requestPayload,
        String type
    ) {

        String title = type;

        ContentVersion cv = new ContentVersion(
            Title = title,
            PathOnClient = title + '.json',
            VersionData = Blob.valueOf(requestPayload),
            FirstPublishLocationId = loanApplicationId,
            External_Id__c = requestUniqueId,
            Verification_Document_Type__c = type
        );
        insert as system cv;

        ContentVersion cvQuery = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ];

        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocumentId, LinkedEntityId, ShareType, Visibility
            FROM ContentDocumentLink
            WHERE ContentDocumentId = :cvQuery.ContentDocumentId AND LinkedEntityId =: loanApplicationId
        ];

        if(!links.isEmpty()){
            for(ContentDocumentLink cdl: links){
                cdl.ShareType = 'I';
                cdl.Visibility  = 'AllUsers';
            }
            update as system links;
        }
    }

    private static void setFailureResponse(RestResponse response, ResponseWrapper responseBody, String errorMessage) {
        responseBody.Status = GlobalConstants.FAILED;
        responseBody.ErrorMessage = String.isBlank(errorMessage) ? 'Failed to process request.' : errorMessage;
        response.statusCode = 400;
        response.responseBody = Blob.valueOf(JSON.serialize(responseBody));
    }

    //MT-18881-AML
    private static Boolean shouldUseAmlCustomStorage(String responseType) {
        // Non-AML requests continue through existing logic.
        if (String.isBlank(responseType)
            || !responseType.trim().equalsIgnoreCase('AML')) {
            return false;
        }

        List<App_Constants__mdt> settings = [
            SELECT Value__c
            FROM App_Constants__mdt
            WHERE DeveloperName = 'AML_Data_in_File'
            LIMIT 1
        ];

        // Only an explicit false redirects AML to the new method.
        return !settings.isEmpty()
            && String.isNotBlank(settings[0].Value__c)
            && settings[0].Value__c.trim().equalsIgnoreCase('false');
    }
    //MT-18881-AML

    //MT-18881-AML
    private static void processAmlResponse(Id loanApplicationId, RequestWrapper payload, String requestPayload) {
        String externalApplicantId = payload.details[0].applicantId;

        Id applicantId = [
            SELECT Id FROM Applicant__c
            WHERE Loan__c = :loanApplicationId
            AND Applicant_Id__c = :externalApplicantId
            WITH SYSTEM_MODE
            LIMIT 1
        ].Id;

        RCU_Verified_Data__c rvd = new RCU_Verified_Data__c(
            Name = payload.type,
            Applicant__c = applicantId,
            AML_Response_JSON__c = requestPayload
        );

        insert as system rvd;
    }
    //MT-18881-AML

    public class RequestWrapper {
        public String applicationId;
        public String type;
        public String requestUniqueId;
        public List<DetailWrapper> details;
    }

    public class DetailWrapper {
        public String applicantId;
        public String name;
        public String creationDateTime;
        public String requestJson;
        public String responseJson;
    }

    public class ResponseWrapper {
        public String Status;
        public String ErrorMessage;
    }
}