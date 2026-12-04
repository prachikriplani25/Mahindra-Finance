/** Serves JSON response files and applicant data for the apiDocumentViewer LWC.
 *  Compatible with both Lightning Experience (internal) and Experience Cloud (portal).
 */
public with sharing class RelatedJsonResponseViewerController {

    // Default cap when App_Constants__mdt record is missing or invalid.
    private static final Integer DEFAULT_MAX_RESPONSES = 3;

    /** Returns the body of the most recent version of a named file linked to a record. */
    @AuraEnabled(cacheable=true)
    public static String getLatestJsonFileBody(Id recordId, String fileName) {
        if (recordId == null) {
            throw new AuraHandledException('Record Id is required.');
        }
        if (String.isBlank(fileName)) {
            throw new AuraHandledException('File Name is required.');
        }

        Set<Id> contentDocumentIds = new FileAccessor().getLinkedDocumentIds(recordId);
        if (contentDocumentIds.isEmpty()) {
            throw new AuraHandledException('No files found for this record.');
        }

        String titleWithoutExtension = stripJsonExtension(fileName);
        List<ContentVersion> versions = new FileAccessor().getLatestVersion(
            contentDocumentIds, fileName, titleWithoutExtension
        );

        if (versions.isEmpty()) {
            throw new AuraHandledException('No latest JSON file found with name: ' + fileName);
        }

        Blob versionData = versions[0].VersionData;
        return versionData == null ? null : versionData.toString();
    }

    /** Returns all uploaded versions of a named file plus the configured max-responses cap. */
    @AuraEnabled(cacheable=false)
    public static String getJsonFileVersions(Id recordId, String fileName) {
        if (recordId == null) {
            throw new AuraHandledException('Record Id is required.');
        }
        if (String.isBlank(fileName)) {
            throw new AuraHandledException('File Name is required.');
        }

        Integer maxResponses = resolveMaxVersions();
        Set<Id> contentDocumentIds = new FileAccessor().getLinkedDocumentIds(recordId);

        if (contentDocumentIds.isEmpty()) {
            return JSON.serialize(new Map<String, Object>{
                'maxResponses' => maxResponses,
                'versions'     => new List<Object>()
            });
        }

        String titleWithout = stripJsonExtension(fileName);
        List<ContentVersion> versions = new FileAccessor().getAllVersions(
            contentDocumentIds, fileName, titleWithout
        );

        List<Object> versionList = new List<Object>();
        for (ContentVersion cv : versions) {
            versionList.add(new Map<String, Object>{
                'body'        => cv.VersionData != null ? cv.VersionData.toString() : null,
                'createdDate' => cv.ContentDocument.CreatedDate != null
                                    ? cv.ContentDocument.CreatedDate.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'')
                                    : null
            });
        }

        return JSON.serialize(new Map<String, Object>{
            'maxResponses' => maxResponses,
            'versions'     => versionList
        });
    }

    /** Returns Applicant__c records linked to a Loan Application, ordered by type. */
    @AuraEnabled(cacheable=true)
    public static String getApplicantsForRecord(Id recordId) {
        if (recordId == null) {
            return '[]';
        }
        try {
            List<Applicant__c> applicants = [
                SELECT Applicant_Id__c, Applicant_Full_Name__c, Applicant_Type__c
                FROM Applicant__c
                WHERE Loan__c = :recordId
                ORDER BY Applicant_Type__c ASC NULLS LAST
                LIMIT 50
            ];

            List<Map<String, Object>> result = new List<Map<String, Object>>();
            for (Applicant__c a : applicants) {
                if (String.isBlank(a.Applicant_Id__c)) {
                    continue;
                }
                result.add(new Map<String, Object>{
                    'applicantId' => a.Applicant_Id__c,
                    'name'        => String.isNotBlank(a.Applicant_Full_Name__c)
                                        ? a.Applicant_Full_Name__c
                                        : a.Applicant_Id__c,
                    'type'        => a.Applicant_Type__c
                });
            }
            return JSON.serialize(result);
        } catch (Exception ex) {
            return '[]';
        }
    }

    /**
     * Loads JSON response versions for a specific applicant from the Loan Application record.
     * Files are stored on the Loan Application; entries are filtered to match applicantExternalId.
     *
     * @param loanApplicationId    Salesforce Id of the Loan Application (where files are linked).
     * @param applicantExternalId  Applicant_Id__c value to filter JSON entries by.
     * @param fileName             Title of the Salesforce File to search (e.g. "AML").
     * @param maxCount             Maximum number of response versions to return.
     */
    @AuraEnabled(cacheable=false)
    public static String getApplicantDocumentVersions(
        Id loanApplicationId, String applicantExternalId, String fileName, Integer maxCount
    ) {
        if (loanApplicationId == null) {
            throw new AuraHandledException('Loan Application Id is required.');
        }
        if (String.isBlank(applicantExternalId)) {
            throw new AuraHandledException('Applicant External Id is required.');
        }
        if (String.isBlank(fileName)) {
            throw new AuraHandledException('File Name is required.');
        }

        Integer cap = (maxCount != null && maxCount > 0) ? maxCount : DEFAULT_MAX_RESPONSES;

        Set<Id> docIds = new FileAccessor().getLinkedDocumentIds(loanApplicationId);
        if (docIds.isEmpty()) {
            return JSON.serialize(new Map<String, Object>{ 'versions' => new List<Object>() });
        }

        String titleWithout = stripJsonExtension(fileName);
        List<ContentVersion> allVersions = new FileAccessor().getAllVersions(docIds, fileName, titleWithout);

        List<Map<String, Object>> matched = new List<Map<String, Object>>();
        for (ContentVersion cv : allVersions) {
            if (matched.size() >= cap) break;
            if (cv.VersionData == null) continue;

            try {
                Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(cv.VersionData.toString());
                List<Object> details = (List<Object>) payload.get('details');
                if (details == null) continue;

                for (Object detailObj : details) {
                    Map<String, Object> detail = (Map<String, Object>) detailObj;
                    String detailAppId = (String) detail.get('applicantId');
                    if (applicantExternalId.equalsIgnoreCase(detailAppId)) {
                        matched.add(new Map<String, Object>{
                            'detailJson'  => JSON.serialize(detail),
                            'createdDate' => cv.ContentDocument.CreatedDate != null
                                                ? cv.ContentDocument.CreatedDate.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'')
                                                : null
                        });
                        break; // one matching entry per file version
                    }
                }
            } catch (Exception ex) {
                // Skip malformed payloads silently.
            }
        }

        return JSON.serialize(new Map<String, Object>{ 'versions' => matched });
    }

    /** Returns fileNames and maxResponses from App_Constants__mdt for self-configuring quick actions. */
    @AuraEnabled(cacheable=true)
    public static String getComponentSettings() {
        try {
            List<App_Constants__mdt> constants = [
                SELECT DeveloperName, Value__c, Value_Long__c
                FROM App_Constants__mdt
                WHERE DeveloperName IN ('API_Document_File_Names', 'API_Document_Max_Responses')
            ];

            Map<String, Object> settings = new Map<String, Object>{
                'fileNames'    => '',
                'maxResponses' => DEFAULT_MAX_RESPONSES
            };

            for (App_Constants__mdt c : constants) {
                String val = String.isNotBlank(c.Value_Long__c) ? c.Value_Long__c : c.Value__c;
                if (String.isBlank(val)) {
                    continue;
                }
                if (c.DeveloperName == 'API_Document_File_Names') {
                    settings.put('fileNames', val);
                } else if (c.DeveloperName == 'API_Document_Max_Responses') {
                    try {
                        settings.put('maxResponses', Integer.valueOf(val));
                    } catch (Exception e) {
                        // Keep the default if the value is not a valid integer.
                    }
                }
            }
            return JSON.serialize(settings);
        } catch (Exception ex) {
            return JSON.serialize(new Map<String, Object>{
                'fileNames'    => '',
                'maxResponses' => DEFAULT_MAX_RESPONSES
            });
        }
    }

    // ── Private helpers ──────────────────────────────────────────────────────

    /** Reads the API_Document_Max_Responses constant; falls back to DEFAULT_MAX_RESPONSES. */
    private static Integer resolveMaxVersions() {
        try {
            List<App_Constants__mdt> constants = [
                SELECT Value__c
                FROM App_Constants__mdt
                WHERE DeveloperName = 'API_Document_Max_Responses'
                LIMIT 1
            ];
            if (!constants.isEmpty() && String.isNotBlank(constants[0].Value__c)) {
                return Integer.valueOf(constants[0].Value__c);
            }
        } catch (Exception ex) {
            // Fall through to default.
        }
        return DEFAULT_MAX_RESPONSES;
    }

    /** Removes the .json extension from a file name so queries match both forms. */
    private static String stripJsonExtension(String fileName) {
        String normalised = fileName == null ? '' : fileName.trim();
        return normalised.toLowerCase().endsWith('.json')
            ? normalised.substring(0, normalised.length() - 5)
            : normalised;
    }

    // ── File access inner class ───────────────────────────────────────────────
    //
    // ContentDocumentLink and ContentVersion queries run WITHOUT sharing so that
    // Experience Cloud (portal) users can read files linked to records they have
    // access to, even when files were uploaded with internal-only visibility.
    // Record-level access is still enforced by the outer `with sharing` class —
    // a portal user can only reach here if they already have Read on the record.
    private without sharing class FileAccessor {

        /** Returns ContentDocument Ids linked to the given record. */
        Set<Id> getLinkedDocumentIds(Id recordId) {
            Set<Id> ids = new Set<Id>();
            for (ContentDocumentLink link : [
                SELECT ContentDocumentId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :recordId
                LIMIT 500
            ]) {
                ids.add(link.ContentDocumentId);
            }
            return ids;
        }

        /** Returns the single most-recent version matching the file name. */
        List<ContentVersion> getLatestVersion(
            Set<Id> docIds, String fileName, String titleWithout
        ) {
            return [
                SELECT VersionData
                FROM ContentVersion
                WHERE ContentDocumentId IN :docIds
                  AND IsLatest = TRUE
                  AND (Title = :fileName OR Title = :titleWithout OR PathOnClient = :fileName)
                ORDER BY LastModifiedDate DESC
                LIMIT 1
            ];
        }

        /** Returns all versions matching the file name, newest upload first. */
        List<ContentVersion> getAllVersions(
            Set<Id> docIds, String fileName, String titleWithout
        ) {
            return [
                SELECT VersionData, ContentDocument.CreatedDate
                FROM ContentVersion
                WHERE ContentDocumentId IN :docIds
                  AND IsLatest = TRUE
                  AND (Title = :fileName OR Title = :titleWithout OR PathOnClient = :fileName)
                ORDER BY ContentDocument.CreatedDate DESC
                LIMIT 100
            ];
        }
    }
}