/**
*  {
      "applicantId": "APP_0001",
      "applicationId":"MT1231230988088",
      "jsonResponse": {},
      "documentType": "PAN_Verification",
      "unique_id": "[FOS_UNIQUE_ID]"
    }
 */ 

public with sharing class ApplicantJsonDocumentService  {
    public class RequestWrapper {
        public String applicationid;
        public String applicantid;
        public Boolean ishistorystored;
        public Object jsondata;
        public String document_type;
    }

    public class ResponseWrapper {
        @AuraEnabled public Id contentVersionId;
        @AuraEnabled public Id contentDocumentId;
        @AuraEnabled public Boolean isNewVersionCreated;
        @AuraEnabled public String fileName;
    }

    @AuraEnabled
    public static ResponseWrapper saveJsonAsFile(String requestJson) {
        if (String.isBlank(requestJson)) {
            throw new GenericException('Input JSON payload is required.');
        }

        RequestWrapper request = (RequestWrapper) JSON.deserialize(requestJson, RequestWrapper.class);
        validateRequest(request);

        Applicant__c applicant = getApplicantByExternalIds(request.applicationid, request.applicantid);
        if (applicant == null) {
            throw new GenericException('Applicant not found for provided applicationid and applicantid.');
        }

        String serializedJson = request.jsondata instanceof String
            ? (String) request.jsondata
            : JSON.serialize(request.jsondata);
        Blob fileBlob = Blob.valueOf(serializedJson);

        String timeStamp = System.now().formatGmt('yyyyMMddHHmmss');
        String safeDocumentType = request.document_type.replaceAll('[^a-zA-Z0-9]', '_');
        String fileBaseName = request.applicationid + '_' + request.applicantid + '_' + safeDocumentType + '_' + timeStamp;
        String fileName = fileBaseName + '.json';

        ContentVersion versionToInsert;
        Boolean isNewVersionCreated = false;

        if (request.ishistorystored == true) {
            ContentVersion latestVersion = getLatestVersionForApplicantAndType(applicant.Id, request.document_type);
            if (latestVersion != null) {
                versionToInsert = new ContentVersion(
                    ContentDocumentId = latestVersion.ContentDocumentId,
                    Title = fileBaseName,
                    PathOnClient = fileName,
                    VersionData = fileBlob,
                    Document_Type__c = request.document_type
                );
                isNewVersionCreated = true;
            }
        }

        if (versionToInsert == null) {
            versionToInsert = new ContentVersion(
                Title = fileBaseName,
                PathOnClient = fileName,
                VersionData = fileBlob,
                Document_Type__c = request.document_type,
                FirstPublishLocationId = applicant.Id
            );
            isNewVersionCreated = false;
        }

        insert as system versionToInsert;

        ContentVersion insertedVersion = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :versionToInsert.Id
            WITH SYSTEM_MODE
        ];

        ResponseWrapper response = new ResponseWrapper();
        response.contentVersionId = insertedVersion.Id;
        response.contentDocumentId = insertedVersion.ContentDocumentId;
        response.isNewVersionCreated = isNewVersionCreated;
        response.fileName = fileName;
        return response;
    }

    private static void validateRequest(RequestWrapper request) {
        if (request == null) {
            throw new GenericException('Unable to parse input JSON payload.');
        }
        if (String.isBlank(request.applicationid)) {
            throw new GenericException('applicationid is required.');
        }
        if (String.isBlank(request.applicantid)) {
            throw new GenericException('applicantid is required.');
        }
        if (request.ishistorystored == null) {
            throw new GenericException('ishistorystored is required.');
        }
        if (request.jsondata == null) {
            throw new GenericException('jsondata is required.');
        }
        if (String.isBlank(request.document_type)) {
            throw new GenericException('document_type is required.');
        }
    }

    private static Applicant__c getApplicantByExternalIds(String applicationId, String applicantId) {
        List<Applicant__c> applicants = [
            SELECT Id
            FROM Applicant__c
            WHERE Applicant_Id__c = :applicantId
            AND Loan__r.Application_Id__c = :applicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        return applicants.isEmpty() ? null : applicants[0];
    }

    private static ContentVersion getLatestVersionForApplicantAndType(Id applicantRecordId, String documentType) {
        List<ContentVersion> versions = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE IsLatest = true
            AND Document_Type__c = :documentType
            AND ContentDocumentId IN (
                SELECT ContentDocumentId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :applicantRecordId
            )
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        return versions.isEmpty() ? null : versions[0];
    }
}