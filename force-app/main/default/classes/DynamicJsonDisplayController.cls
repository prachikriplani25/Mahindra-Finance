/**
** @author        
** @date          03/08/2026
** @description   Controller for the docChecklistResponseViewer LWC. Parses dynamic JSON responses
**                and serves file and applicant data based on custom metadata configuration.
** Modification Log:
** Test class : DynamicJsonDisplayControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story           Description
** --------------------------------------------------------------------------------------------
**  Abdul Hussain         03/08/2026                        Initial Version
**
*/
public without sharing class DynamicJsonDisplayController {

    // Default used when App_Constants__mdt is missing or has an invalid value.
    private static final Integer DEFAULT_MAX_RESPONSES = 3;

    //MT-18881-AML
    // Read the AML source switch. Missing or invalid values keep file mode.
    private static Boolean isAmlDataInFileEnabled() {
        List<App_Constants__mdt> settings = [
            SELECT Value__c
            FROM App_Constants__mdt
            WHERE DeveloperName = 'AML_Data_in_File'
            LIMIT 1
        ];

        return isFileSourceEnabled(
            settings.isEmpty() ? null : settings[0].Value__c
        );
    }

    @TestVisible
    private static Boolean isFileSourceEnabled(String configuredValue) {
        return String.isBlank(configuredValue)
            || !configuredValue.trim().equalsIgnoreCase('false');
    }
    
    @TestVisible
    private static Boolean isAmlFileName(String fileName) {
        return stripJsonExtension(fileName).equalsIgnoreCase('AML');
    }
    
    @TestVisible
    private static String buildAmlFieldVersions(String jsonBody, String applicantExternalId) {
        List<Object> versions = new List<Object>();
        if (String.isBlank(jsonBody)) {
            return JSON.serialize(
                new Map<String, Object>{ 'versions' => versions }
            );
        }
        Object parsed;
        try {
            parsed = JSON.deserializeUntyped(
                quoteLargeIntegerLiterals(jsonBody)
            );
        } catch (Exception ex) {
            throw new AuraHandledException(
                'AML_Response_JSON__c contains invalid JSON.'
            );
        }
        
        if (!(parsed instanceof Map<String, Object>)) {
            throw new AuraHandledException(
                'AML_Response_JSON__c must contain a JSON object.'
            );
        }
        
        Map<String, Object> payload = (Map<String, Object>) parsed;
        Map<String, Object> selectedDetail;
        
        if (payload.containsKey('details')) {
            Object detailsValue = payload.get('details');
            
            if (!(detailsValue instanceof List<Object>)) {
                throw new AuraHandledException(
                    'The details property must be a JSON array.'
                );
            }
            
            for (Object detailValue : (List<Object>) detailsValue) {
                if (!(detailValue instanceof Map<String, Object>)) {
                    throw new AuraHandledException(
                        'Each details entry must be a JSON object.'
                    );
                }
                
                Map<String, Object> detail =
                    (Map<String, Object>) detailValue;
                
                if (matchesAmlApplicant(
                    detail, applicantExternalId, false
                )) {
                    selectedDetail = detail;
                    break;
                }
            }
        } else if (matchesAmlApplicant(
            payload, applicantExternalId, true
        )) {
            selectedDetail = payload;
        }
        
        if (selectedDetail != null) {
            versions.add(new Map<String, Object>{
                'detailJson'  => JSON.serialize(selectedDetail),
                    'createdDate' => null,
                    'source'      => 'field'
                    });
        }
        
        return JSON.serialize(
            new Map<String, Object>{ 'versions' => versions }
        );
    }
    
    private static Boolean matchesAmlApplicant(Map<String, Object> detail, String applicantExternalId, Boolean allowMissingId) {
        String detailApplicantId = getString(detail, 'applicantId');
        if (String.isBlank(detailApplicantId)) {
            return allowMissingId;
        }
        
        return String.isNotBlank(applicantExternalId)
            && applicantExternalId.equalsIgnoreCase(detailApplicantId);
    }
    
    private static Map<String, Object> buildRcuAmlVersion(String jsonBody, String applicantExternalId, Datetime responseCreatedDate) {
        if (String.isBlank(jsonBody)) {
            return null;
        }
        
        // Reuse the JSON parser added earlier.
        String parsedResult = buildAmlFieldVersions(
            jsonBody,
            applicantExternalId
        );
        
        Map<String, Object> payload =
            (Map<String, Object>) JSON.deserializeUntyped(parsedResult);
        
        List<Object> versions =
            (List<Object>) payload.get('versions');
        
        if (versions.isEmpty()) {
            return null;
        }
        
        Map<String, Object> version =
            (Map<String, Object>) versions[0];
        
        version.put('source', 'rcu');
        version.put(
            'createdDate',
            responseCreatedDate == null
            ? null
            : responseCreatedDate.formatGmt(
                'yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\''
            )
        );
        
        return version;
    }
    
    private static String getApplicantAmlFieldVersions(Id loanApplicationId, String applicantExternalId, Integer maxCount) {
        Integer cap = (maxCount != null && maxCount > 0)
            ? maxCount
            : DEFAULT_MAX_RESPONSES;
        
        List<Object> responses = new List<Object>();
        
        // Resolve the current Applicant.
        List<Applicant__c> applicants = [
            SELECT Id
            FROM Applicant__c
            WHERE Loan__c = :loanApplicationId
            AND Applicant_Id__c = :applicantExternalId
            WITH USER_MODE
            LIMIT 2
        ];
        
        if (applicants.size() > 1) {
            throw new AuraHandledException(
                'Multiple Applicants have the same Applicant Id '
                + 'on this Loan. Resolve the duplicate first.'
            );
        }
        
        if (applicants.isEmpty()) {
            return JSON.serialize(
                new Map<String, Object>{ 'versions' => responses }
            );
        }
        
        Id applicantId = applicants[0].Id;
        
        // Read small pages so large JSON fields are not all loaded at once.
        Integer pageSize = 5;
        Datetime cursorDate;
        Id cursorId;
        
        while (responses.size() < cap) {
            if (Limits.getQueries() >= Limits.getLimitQueries()) {
                throw new AuraHandledException(
                    'Too many RCU records were scanned. '
                    + 'Unable to finish loading AML responses.'
                );
            }
            
            List<RCU_Verified_Data__c> records;
            
            if (cursorDate == null) {
                records = [
                    SELECT Id, CreatedDate, AML_Response_JSON__c
                    FROM RCU_Verified_Data__c
                    WHERE Applicant__c = :applicantId
                    WITH USER_MODE
                    ORDER BY CreatedDate DESC, Id DESC
                    LIMIT :pageSize
                ];
            } else {
                records = [
                    SELECT Id, CreatedDate, AML_Response_JSON__c
                    FROM RCU_Verified_Data__c
                    WHERE Applicant__c = :applicantId
                    AND (
                        CreatedDate < :cursorDate
                        OR (
                            CreatedDate = :cursorDate
                            AND Id < :cursorId
                        )
                    )
                    WITH USER_MODE
                    ORDER BY CreatedDate DESC, Id DESC
                    LIMIT :pageSize
                ];
            }
            
            if (records.isEmpty()) {
                break;
            }
            
            for (RCU_Verified_Data__c record : records) {
                if (String.isBlank(record.AML_Response_JSON__c)) {
                    continue;
                }
                
                Map<String, Object> version = buildRcuAmlVersion(
                    record.AML_Response_JSON__c,
                    applicantExternalId,
                    record.CreatedDate
                );
                
                if (version != null) {
                    responses.add(version);
                }
                
                if (responses.size() >= cap) {
                    break;
                }
            }
            
            if (responses.size() >= cap || records.size() < pageSize) {
                break;
            }
            
            RCU_Verified_Data__c lastRecord =
                records[records.size() - 1];
            
            cursorDate = lastRecord.CreatedDate;
            cursorId = lastRecord.Id;
        }
        
        return JSON.serialize(
            new Map<String, Object>{ 'versions' => responses }
        );
    }

    //MT-18881-AML

    /**
     * @description Parses a JSON response and returns configured label/value rows.
     * @param jsonBody Raw JSON response.
     * @param fieldConfigJson JSON array with label, path, type, cssClass, and order keys.
     * @return Configured display rows.
     */
    @AuraEnabled(cacheable=true)
    public static List<FieldValue> parseConfiguredFields(String jsonBody, String fieldConfigJson) {
        if (String.isBlank(jsonBody)) {
            throw new AuraHandledException('JSON response is required.');
        }
        if (String.isBlank(fieldConfigJson)) {
            throw new AuraHandledException('Field configuration is required.');
        }

        Object parsedJson;
        Object parsedConfig;
        try {
            parsedJson = JSON.deserializeUntyped(quoteLargeIntegerLiterals(jsonBody));
            parsedConfig = JSON.deserializeUntyped(fieldConfigJson);
        } catch (Exception ex) {
            throw new AuraHandledException('Invalid JSON/configuration: ' + ex.getMessage());
        }

        if (!(parsedConfig instanceof List<Object>)) {
            throw new AuraHandledException('Field configuration must be a JSON array.');
        }

        List<FieldValue> rows = new List<FieldValue>();
        Integer fallbackOrder = 0;
        for (Object configEntry : (List<Object>) parsedConfig) {
            if (!(configEntry instanceof Map<String, Object>)) {
                continue;
            }

            Map<String, Object> config = (Map<String, Object>) configEntry;
            String path = getString(config, 'path');
            if (String.isBlank(path)) {
                continue;
            }

            FieldValue row = new FieldValue();
            row.label = String.isNotBlank(getString(config, 'label')) ? getString(config, 'label') : path;
            row.path = path;
            row.type = String.isNotBlank(getString(config, 'type')) ? getString(config, 'type') : 'text';
            row.cssClass = getString(config, 'cssClass');
            row.displayGroup = getString(config, 'displayGroup');
            row.order = getInteger(config, 'order', fallbackOrder);
            
            //Array handling
            List<Object> rawValues = readPathValues(parsedJson, path);
            Object resolvedValue;
            if (row.type == 'table') {
                resolvedValue = rawValues;
            } else {
                if (rawValues.isEmpty()) {
                    resolvedValue = null;
                } else {
                    resolvedValue = rawValues.size() == 1 ? rawValues[0] : rawValues;
                }
            }

            row.value = resolvedValue instanceof List<Object> ? '' : formatValue(resolvedValue);
            populateTableData(row, resolvedValue, getString(config, 'tableColumnConfig'));
            rows.add(row);
            fallbackOrder++;
        }

        rows.sort();
        return rows;
    }

    /**
     * @description Parses a JSON body using field mappings from Dynamic_JSON_Display_Field__mdt.
     * @param jsonBody  Raw JSON response to parse.
     * @param configName  DeveloperName of the field config set to use.
     * @return List of configured display rows.
     */
    @AuraEnabled(cacheable=true)
    public static List<FieldValue> parseConfiguredFieldsFromMetadata(String jsonBody, String configName) {
        if (String.isBlank(configName)) {
            throw new AuraHandledException('Setting Name is required.');
        }

        List<Dynamic_JSON_Display_Field__mdt> metadataConfigs = [
            SELECT DeveloperName, Field_Label__c, Json_Path__c, Field_Type__c, Display_Order__c
            FROM Dynamic_JSON_Display_Field__mdt
            WHERE Config_Name__c = :configName
            AND Is_Active__c = TRUE
            ORDER BY Display_Order__c ASC, Field_Label__c ASC
        ];

        Set<String> parentDeveloperNames = new Set<String>();
        for (Dynamic_JSON_Display_Field__mdt config : metadataConfigs) {
            if (String.isNotBlank(config.DeveloperName)) {
                parentDeveloperNames.add(config.DeveloperName);
            }
        }

        Map<String, List<Dynamic_JSON_Table_Column__mdt>> childColumnsByParent = new Map<String, List<Dynamic_JSON_Table_Column__mdt>>();
        if (!parentDeveloperNames.isEmpty()) {
            for (Dynamic_JSON_Table_Column__mdt columnConfig : [
                SELECT Parent_Display_Field__c, Field_Label__c, Json_Path__c, Display_Order__c
                FROM Dynamic_JSON_Table_Column__mdt
                WHERE Parent_Display_Field__c IN :parentDeveloperNames
                AND Is_Active__c = TRUE
                ORDER BY Display_Order__c ASC, Field_Label__c ASC
            ]) {
                if (!childColumnsByParent.containsKey(columnConfig.Parent_Display_Field__c)) {
                    childColumnsByParent.put(columnConfig.Parent_Display_Field__c, new List<Dynamic_JSON_Table_Column__mdt>());
                }
                childColumnsByParent.get(columnConfig.Parent_Display_Field__c).add(columnConfig);
            }
        }

        List<Map<String, Object>> fieldConfigs = new List<Map<String, Object>>();
        for (Dynamic_JSON_Display_Field__mdt config : metadataConfigs) {
            if (String.isBlank(config.Json_Path__c)) {
                continue;
            }

            Map<String, Object> fieldConfig = new Map<String, Object>();
            fieldConfig.put('label', config.Field_Label__c);
            fieldConfig.put('path', config.Json_Path__c);
            fieldConfig.put('type', config.Field_Type__c);
            fieldConfig.put('order', config.Display_Order__c == null ? fieldConfigs.size() : config.Display_Order__c.intValue());
            List<Map<String, Object>> tableColumnConfigs = buildTableColumnConfigs(childColumnsByParent.get(config.DeveloperName));
            if (!tableColumnConfigs.isEmpty()) {
                fieldConfig.put('tableColumnConfig', JSON.serialize(tableColumnConfigs));
            }
            fieldConfigs.add(fieldConfig);
        }

        if (fieldConfigs.isEmpty()) {
            throw new AuraHandledException('No active field configuration found for Setting Name: ' + configName);
        }

        return parseConfiguredFields(jsonBody, JSON.serialize(fieldConfigs));
    }

    /**
     * @description Returns the body of the most recent version of a named file linked to a record.
     * @param recordId  Id of the parent record (e.g. Loan Application).
     * @param fileName  Name of the JSON file to look up.
     * @return JSON string of the file body, or null if not found.
     */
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

    /**
     * @description Returns all uploaded versions of a named JSON file linked to a record.
     * @param recordId  Id of the parent record (e.g. Loan Application).
     * @param fileName  Name of the JSON file to look up.
     * @return Serialised JSON with a versions array.
     */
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

    /**
     * @description Returns Applicant__c records linked to a Loan Application, ordered by type.
     * @param recordId  Loan Application Id.
     * @return Serialised JSON array of applicant Id, name, and type.
     */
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
     * @description Resolves Loan and Applicant from a Document Checklist, then returns filtered file versions.
     * @param checklistId  Document Checklist record Id.
     * @param fileName  Name of the verification JSON file.
     * @param maxCount  Maximum number of versions to return.
     * @return Serialised JSON with a versions array.
     */
    @AuraEnabled(cacheable=false)
    public static String getDocChecklistApplicantVersions(Id checklistId, String fileName, Integer maxCount) {
        if (checklistId == null) {
            throw new AuraHandledException('Document Checklist Id is required.');
        }
        if (String.isBlank(fileName)) {
            throw new AuraHandledException('File Name is required.');
        }

        List<Document_Checklist__c> checklists = [
            SELECT Loan__c, Applicant__r.Applicant_Id__c
            FROM Document_Checklist__c
            WHERE Id = :checklistId
            LIMIT 1
        ];

        if (checklists.isEmpty()) {
            throw new AuraHandledException('Document Checklist record not found.');
        }

        Document_Checklist__c checklist = checklists[0];
        if (checklist.Loan__c == null) {
            return JSON.serialize(new Map<String, Object>{ 'versions' => new List<Object>() });
        }

        String applicantExternalId = checklist.Applicant__r != null
            ? checklist.Applicant__r.Applicant_Id__c
            : null;

        return getApplicantDocumentVersions(
            checklist.Loan__c,
            applicantExternalId != null ? applicantExternalId : '',
            fileName,
            maxCount
        );
    }

    /**
     * @description Returns JSON file versions for a specific applicant on a Loan Application.
     * @param loanApplicationId  Loan Application record Id.
     * @param applicantExternalId  External Applicant Id to filter responses.
     * @param fileName  Name of the verification JSON file.
     * @param maxCount  Maximum number of versions to return.
     * @return Serialised JSON with a versions array.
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

        //MT-18881-AML: Read AML child-record responses when the switch is false.
        if (isAmlFileName(fileName) && !isAmlDataInFileEnabled()) {
            return getApplicantAmlFieldVersions(
                loanApplicationId,
                applicantExternalId,
                cap
            );
        }
        
        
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

                String fileDate = cv.ContentDocument.CreatedDate != null
                    ? cv.ContentDocument.CreatedDate.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'')
                    : null;

                /* One file can have multiple entries for the same applicant. */
                for (Object detailObj : details) {
                    if (matched.size() >= cap) break;
                    Map<String, Object> detail = (Map<String, Object>) detailObj;
                    String detailAppId = (String) detail.get('applicantId');
                    if (String.isBlank(applicantExternalId) || applicantExternalId.equalsIgnoreCase(detailAppId)) {
                        matched.add(new Map<String, Object>{
                            'detailJson'  => JSON.serialize(detail),
                            'createdDate' => fileDate
                        });
                    }
                }
            } catch (Exception ex) {
                // Skip malformed payloads silently.
            }
        }

        return JSON.serialize(new Map<String, Object>{ 'versions' => matched });
    }

    /**
     * @description Returns viewer config for the given Document Master name.
     * @param documentMasterName  Value of Document_Name__c on the Document Checklist record.
     * @return Serialised config map, or null if no matching config is found.
     */
    @AuraEnabled(cacheable=true)
    public static String getDocChecklistViewerConfig(String documentMasterName) {
        if (String.isBlank(documentMasterName)) {
            return null;
        }

        // Fetch all active configs and match against comma-separated Document_Master_Name__c.
        // This allows one config to serve multiple document names (e.g. "PAN, PAN Card").
        List<Document_Checklist_Viewer_Config__mdt> allConfigs = [
            SELECT DeveloperName, File_Name__c, Card_Title__c,
                   Max_Responses__c, Display_Mode__c, Use_Applicant_Filter__c,
                   Display_Columns__c, Document_Master_Name__c
            FROM Document_Checklist_Viewer_Config__mdt
            WHERE Is_Active__c = TRUE
        ];

        String searchName = documentMasterName.trim().toLowerCase();
        Document_Checklist_Viewer_Config__mdt cfg = null;
        for (Document_Checklist_Viewer_Config__mdt c : allConfigs) {
            if (String.isBlank(c.Document_Master_Name__c)) {
                continue;
            }
            for (String name : c.Document_Master_Name__c.split(',')) {
                if (name.trim().toLowerCase() == searchName) {
                    cfg = c;
                    break;
                }
            }
            if (cfg != null) {
                break;
            }
        }

        if (cfg == null) {
            return null;
        }
        Integer maxResponses = (cfg.Max_Responses__c != null && cfg.Max_Responses__c > 0)
            ? cfg.Max_Responses__c.intValue()
            : DEFAULT_MAX_RESPONSES;
        String displayMode = String.isNotBlank(cfg.Display_Mode__c) ? cfg.Display_Mode__c : 'card';

        Integer displayColumns = (cfg.Display_Columns__c != null && cfg.Display_Columns__c > 0)
            ? cfg.Display_Columns__c.intValue()
            : 1;

        return JSON.serialize(new Map<String, Object>{
            'configDeveloperName'  => cfg.DeveloperName,
            'fileName'             => cfg.File_Name__c,
            'cardTitle'            => cfg.Card_Title__c,
            'maxResponses'         => maxResponses,
            'displayMode'          => displayMode,
            'useApplicantFilter'   => cfg.Use_Applicant_Filter__c == true,
            'displayColumns'       => displayColumns
        });
    }

    /**
     * @description Parses a JSON body using field mappings linked to a Document Checklist Viewer Config record.
     * @param jsonBody  Raw JSON response to parse.
     * @param configDeveloperName  DeveloperName of the Document_Checklist_Viewer_Config__mdt record.
     * @return List of configured display rows.
     */
    @AuraEnabled(cacheable=true)
    public static List<FieldValue> parseFieldsByDocChecklistConfig(String jsonBody, String configDeveloperName) {
        if (String.isBlank(configDeveloperName)) {
            throw new AuraHandledException('Config Developer Name is required.');
        }

        List<Dynamic_JSON_Display_Field__mdt> metadataConfigs = [
            SELECT DeveloperName, Field_Label__c, Json_Path__c, Field_Type__c,
                   Display_Order__c, Display_Group__c
            FROM Dynamic_JSON_Display_Field__mdt
            WHERE Config_Name__c = :configDeveloperName
            AND Is_Active__c = TRUE
            ORDER BY Display_Group__c NULLS LAST, Display_Order__c ASC, Field_Label__c ASC
        ];

        if (metadataConfigs.isEmpty()) {
            throw new AuraHandledException('No active field configuration found for: ' + configDeveloperName);
        }

        Set<String> parentDeveloperNames = new Set<String>();
        for (Dynamic_JSON_Display_Field__mdt cfg : metadataConfigs) {
            if (String.isNotBlank(cfg.DeveloperName)) {
                parentDeveloperNames.add(cfg.DeveloperName);
            }
        }

        Map<String, List<Dynamic_JSON_Table_Column__mdt>> childColumnsByParent =
            new Map<String, List<Dynamic_JSON_Table_Column__mdt>>();
        if (!parentDeveloperNames.isEmpty()) {
            for (Dynamic_JSON_Table_Column__mdt col : [
                SELECT Parent_Display_Field__c, Field_Label__c, Json_Path__c, Display_Order__c
                FROM Dynamic_JSON_Table_Column__mdt
                WHERE Parent_Display_Field__c IN :parentDeveloperNames
                AND Is_Active__c = TRUE
                ORDER BY Display_Order__c ASC, Field_Label__c ASC
            ]) {
                if (!childColumnsByParent.containsKey(col.Parent_Display_Field__c)) {
                    childColumnsByParent.put(col.Parent_Display_Field__c, new List<Dynamic_JSON_Table_Column__mdt>());
                }
                childColumnsByParent.get(col.Parent_Display_Field__c).add(col);
            }
        }

        List<Map<String, Object>> fieldConfigs = new List<Map<String, Object>>();
        for (Dynamic_JSON_Display_Field__mdt cfg : metadataConfigs) {
            if (String.isBlank(cfg.Json_Path__c)) {
                continue;
            }
            Map<String, Object> fieldConfig = new Map<String, Object>();
            fieldConfig.put('label', cfg.Field_Label__c);
            fieldConfig.put('path', cfg.Json_Path__c);
            fieldConfig.put('type', cfg.Field_Type__c);
            fieldConfig.put('displayGroup', cfg.Display_Group__c);
            fieldConfig.put('order', cfg.Display_Order__c == null ? fieldConfigs.size() : cfg.Display_Order__c.intValue());
            List<Map<String, Object>> tableColumnConfigs = buildTableColumnConfigs(childColumnsByParent.get(cfg.DeveloperName));
            if (!tableColumnConfigs.isEmpty()) {
                fieldConfig.put('tableColumnConfig', JSON.serialize(tableColumnConfigs));
            }
            fieldConfigs.add(fieldConfig);
        }

        if (fieldConfigs.isEmpty()) {
            throw new AuraHandledException('No active field configuration found for: ' + configDeveloperName);
        }

        return parseConfiguredFields(jsonBody, JSON.serialize(fieldConfigs));
    }

    /**
     * @description Returns true if the current user can view verification data.
     *              Allowed profiles are read from the RCU_Viewer_Allowed_Profiles custom label
     *              (comma-separated). FCU Portal User is allowed only if their account type is Sampler.
     * @return True if allowed, false if not.
     */
    @AuraEnabled(cacheable=true)
    public static Boolean checkUserAuthorization() {
        try {
            // Load allowed profiles from custom label (comma-separated)
            String allowedProfiles   = System.Label.RCU_Viewer_Allowed_Profiles;
            String portalProfileName = System.Label.RCU_Viewer_Portal_Profile;

            Set<String> allowedProfileSet = new Set<String>();
            for (String p : allowedProfiles.split(',')) {
                allowedProfileSet.add(p.trim());
            }
            portalProfileName = portalProfileName.trim();

            // Fetch current user profile and linked account
            List<User> users = [
                SELECT Profile.Name, AccountId
                FROM User
                WHERE Id = :UserInfo.getUserId()
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            if (users.isEmpty()) {
                return false;
            }

            String profileName = users[0].Profile.Name;
            String accountId   = users[0].AccountId;

            // Check profile is in the allowed list
            if (!allowedProfileSet.contains(profileName)) {
                return false;
            }

            // Portal profile: also require Account Type = Sampler
            if (profileName.equalsIgnoreCase(portalProfileName)) {
                return isPortalSamplerUser(accountId);
            }

            return true;

        } catch (Exception ex) {
            return false;
        }
    }

    /**
     * @description Checks whether the given accountId belongs to an Account with Type = Sampler.
     *              Used as a secondary gate for portal users in checkUserAuthorization.
     * @param accountId  Account Id linked to the portal user.
     * @return True if the account type is Sampler.
     */
    @TestVisible
    private static Boolean isPortalSamplerUser(String accountId) {
        if (String.isBlank(accountId)) {
            return false;
        }
        List<Account> accounts = [
            SELECT Type
            FROM Account
            WHERE Id = :accountId
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (accounts.isEmpty()) {
            return false;
        }
        String accountType = accounts[0].Type;
        return accountType != null && accountType.equalsIgnoreCase('Sampler');
    }

    /**
     * @description Returns component settings (file names and max responses) from App_Constants__mdt.
     * @return Serialised JSON map of component settings.
     */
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
                        // Use default if value is not a valid integer.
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

    /**
     * @description Reads max responses from App_Constants__mdt. Returns the default if missing.
     * @return Max number of file versions to fetch.
     */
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

    /**
     * @description Strips .json extension so queries match both Title and PathOnClient.
     * @param fileName  File name to normalise.
     * @return File name without the .json extension.
     */
    private static String stripJsonExtension(String fileName) {
        String normalised = fileName == null ? '' : fileName.trim();
        return normalised.toLowerCase().endsWith('.json')
            ? normalised.substring(0, normalised.length() - 5)
            : normalised;
    }

    /**
     * @description Runs without sharing so portal users can read linked files.
     */
    private without sharing class FileAccessor {

        /**
         * @description Returns all ContentDocument Ids linked to the given record.
         */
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

        /**
         * @description Returns the single most-recently modified version matching the file name.
         */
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

        /**
         * @description Returns all latest versions matching the file name, ordered by creation date descending.
         */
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

    /**
     * @description Converts Dynamic_JSON_Table_Column__mdt records into column config maps for the LWC.
     */
    private static List<Map<String, Object>> buildTableColumnConfigs(List<Dynamic_JSON_Table_Column__mdt> childColumns) {
        List<Map<String, Object>> tableColumnConfigs = new List<Map<String, Object>>();
        if (childColumns == null || childColumns.isEmpty()) {
            return tableColumnConfigs;
        }

        for (Dynamic_JSON_Table_Column__mdt childColumn : childColumns) {
            if (String.isBlank(childColumn.Json_Path__c)) {
                continue;
            }

            Map<String, Object> columnConfig = new Map<String, Object>();
            columnConfig.put('label', childColumn.Field_Label__c);
            columnConfig.put('path', childColumn.Json_Path__c);
            columnConfig.put('order', childColumn.Display_Order__c == null ? tableColumnConfigs.size() : childColumn.Display_Order__c.intValue());
            tableColumnConfigs.add(columnConfig);
        }

        return tableColumnConfigs;
    }

    /**
     * @description Wraps integers longer than 15 digits in quotes to prevent precision loss during JSON parsing.
     */
    private static String quoteLargeIntegerLiterals(String jsonBody) {
        String result = '';
        Integer index = 0;
        Boolean inString = false;
        Boolean escaped = false;

        while (index < jsonBody.length()) {
            String currentChar = jsonBody.substring(index, index + 1);

            if (inString) {
                result += currentChar;
                if (escaped) {
                    escaped = false;
                } else if (currentChar == '\\') {
                    escaped = true;
                } else if (currentChar == '"') {
                    inString = false;
                }
                index++;
                continue;
            }

            if (currentChar == '"') {
                inString = true;
                result += currentChar;
                index++;
                continue;
            }

            if (isNumberStart(jsonBody, index)) {
                Integer numberStart = index;
                Integer cursor = currentChar == '-' ? index + 1 : index;

                while (cursor < jsonBody.length() && isDigit(jsonBody.substring(cursor, cursor + 1))) {
                    cursor++;
                }

                String nextChar = cursor < jsonBody.length() ? jsonBody.substring(cursor, cursor + 1) : '';
                String numberValue = jsonBody.substring(numberStart, cursor);
                Integer digitCount = numberValue.startsWith('-') ? numberValue.length() - 1 : numberValue.length();

                if (digitCount > 15 && isJsonValueDelimiter(nextChar)) {
                    result += '"' + numberValue + '"';
                    index = cursor;
                    continue;
                }
            }

            result += currentChar;
            index++;
        }

        return result;
    }

    /**
     * @description Returns true when the character at the given index is the start of a number (digit or minus sign).
     */
    private static Boolean isNumberStart(String value, Integer index) {
        String currentChar = value.substring(index, index + 1);
        if (isDigit(currentChar)) {
            return true;
        }
        return currentChar == '-' &&
            index + 1 < value.length() &&
            isDigit(value.substring(index + 1, index + 2));
    }

    /**
     * @description Returns true when the single-character string is a decimal digit.
     */
    private static Boolean isDigit(String value) {
        return '0123456789'.contains(value);
    }

    /**
     * @description Returns true when the character is a valid JSON delimiter (comma, brace, bracket, whitespace, or empty).
     */
    private static Boolean isJsonValueDelimiter(String value) {
        return String.isBlank(value) || value == ',' || value == '}' || value == ']' || value == ' ' || value == '\n' || value == '\r' || value == '\t';
    }

    /**
     * @description Resolves a dot-notation path on a JSON object and returns a single value or a list.
     */
    private static Object readConfiguredPath(Object root, String path) {
        List<Object> values = readPathValues(root, path);
        if (values.isEmpty()) {
            return null;
        }
        return values.size() == 1 ? values[0] : values;
    }

    /**
     * @description Splits the path by dot and walks each segment, collecting all matched values.
     */
    private static List<Object> readPathValues(Object root, String path) {
        List<Object> currentValues = new List<Object>{ root };
        for (String segment : path.split('\\.')) {
            List<Object> nextValues = new List<Object>();
            for (Object currentValue : currentValues) {
                nextValues.addAll(readSegmentValues(currentValue, segment));
            }
            currentValues = nextValues;
            if (currentValues.isEmpty()) {
                break;
            }
        }
        return currentValues;
    }

    /**
     * @description Resolves a single path segment (key, bracket index, or wildcard) against the current value.
     */
    private static List<Object> readSegmentValues(Object current, String segment) {
        List<Object> values = new List<Object>();
        if (current == null || String.isBlank(segment)) {
            return values;
        }

        if (current instanceof List<Object> && !segment.startsWith('[')) {
            for (Object item : (List<Object>) current) {
                values.addAll(readSegmentValues(item, segment));
            }
            return values;
        }

        String key = segment;
        List<String> indexTokens = new List<String>();
        Integer bracketIndex = segment.indexOf('[');
        if (bracketIndex >= 0) {
            key = segment.substring(0, bracketIndex);
            String remaining = segment.substring(bracketIndex);
            while (remaining.startsWith('[')) {
                Integer closeIndex = remaining.indexOf(']');
                if (closeIndex <= 1) {
                    return values;
                }
                indexTokens.add(remaining.substring(1, closeIndex));
                remaining = remaining.substring(closeIndex + 1);
            }
        }

        List<Object> candidateValues = new List<Object>();
        if (String.isNotBlank(key)) {
            if (!(current instanceof Map<String, Object>)) {
                return values;
            }
            candidateValues.add(((Map<String, Object>) current).get(key));
        } else {
            candidateValues.add(current);
        }

        for (String indexToken : indexTokens) {
            List<Object> indexedValues = new List<Object>();
            for (Object candidateValue : candidateValues) {
                if (!(candidateValue instanceof List<Object>)) {
                    continue;
                }
                List<Object> listValue = (List<Object>) candidateValue;
                if (indexToken == '*') {
                    indexedValues.addAll(listValue);
                    continue;
                }
                Integer indexValue = Integer.valueOf(indexToken);
                if (indexValue >= 0 && indexValue < listValue.size()) {
                    indexedValues.add(listValue[indexValue]);
                }
            }
            candidateValues = indexedValues;
        }

        for (Object candidateValue : candidateValues) {
            if (candidateValue instanceof List<Object>) {
                values.addAll((List<Object>) candidateValue);
            } else {
                values.add(candidateValue);
            }
        }
        return values;
    }

    /**
     * @description Converts a resolved JSON value to a display string. Maps and Lists are JSON-serialised.
     */
    private static String formatValue(Object value) {
        if (value == null) {
            return '';
        }
        if (value instanceof Map<String, Object> || value instanceof List<Object>) {
            return JSON.serialize(value);
        }
        return String.valueOf(value);
    }

    /**
     * @description Fills isTable, tableColumns, and tableRows on a FieldValue row when the value is a list.
     */    
    private static void populateTableData(FieldValue row, Object value, String tableColumnConfigJson) {
        if (!(value instanceof List<Object>)) {
            row.isTable = false;
            return;
        }

        List<Object> sourceRows = (List<Object>) value;

        //Array handling
        if (sourceRows.size() == 1 && sourceRows[0] instanceof Map<String, Object>) {
            Map<String, Object> singleMap = (Map<String, Object>) sourceRows[0];
            Boolean isMapOfMaps = !singleMap.isEmpty();
            for (Object mapValue : singleMap.values()) {
                if (!(mapValue instanceof Map<String, Object>)) {
                    isMapOfMaps = false;
                    break;
                }
            }
            if (isMapOfMaps) {
                List<String> sortedKeys = new List<String>(singleMap.keySet());
                sortedKeys.sort();
                
                List<Object> flattenedRows = new List<Object>();
                for (String key : sortedKeys) {
                    flattenedRows.add(singleMap.get(key));
                }
                sourceRows = flattenedRows;
            }
        }

        row.isTable = true;
        row.tableColumns = buildTableColumns(sourceRows, tableColumnConfigJson);
        row.tableRows = buildTableRows(sourceRows, row.tableColumns);
    }

    /**
     * @description Returns configured columns if provided, otherwise infers columns from the data.
     */
    private static List<TableColumn> buildTableColumns(List<Object> sourceRows, String tableColumnConfigJson) {
        List<TableColumn> configuredColumns = buildConfiguredTableColumns(tableColumnConfigJson);
        if (!configuredColumns.isEmpty()) {
            return configuredColumns;
        }

        List<TableColumn> columns = new List<TableColumn>();
        Set<String> addedFields = new Set<String>();

        for (Object sourceRow : sourceRows) {
            if (!(sourceRow instanceof Map<String, Object>)) {
                continue;
            }

            Map<String, Object> sourceValues = (Map<String, Object>) sourceRow;
            for (String key : sourceValues.keySet()) {
                if (addedFields.contains(key)) {
                    continue;
                }
                columns.add(new TableColumn(toDisplayLabel(key), key, key));
                addedFields.add(key);
            }
        }

        if (columns.isEmpty()) {
            columns.add(new TableColumn('Value', 'value', ''));
        }

        return columns;
    }

    /**
     * @description Parses a JSON column config array and builds typed TableColumn objects.
     */
    private static List<TableColumn> buildConfiguredTableColumns(String tableColumnConfigJson) {
        List<TableColumn> columns = new List<TableColumn>();
        if (String.isBlank(tableColumnConfigJson)) {
            return columns;
        }

        Object parsedConfig;
        try {
            parsedConfig = JSON.deserializeUntyped(tableColumnConfigJson);
        } catch (Exception ex) {
            throw new AuraHandledException('Invalid table column configuration: ' + ex.getMessage());
        }

        if (!(parsedConfig instanceof List<Object>)) {
            throw new AuraHandledException('Table column configuration must be a JSON array.');
        }

        Integer columnIndex = 0;
        for (Object configEntry : (List<Object>) parsedConfig) {
            if (!(configEntry instanceof Map<String, Object>)) {
                continue;
            }

            Map<String, Object> config = (Map<String, Object>) configEntry;
            String path = getString(config, 'path');
            if (String.isBlank(path)) {
                continue;
            }
            String label = String.isNotBlank(getString(config, 'label')) ? getString(config, 'label') : toDisplayLabel(path);
            columns.add(new TableColumn(label, 'col_' + columnIndex, path));
            columnIndex++;
        }

        return columns;
    }

    /**
     * @description Maps each source row to a string map keyed by column fieldName, ready for lightning-datatable.
     */
    private static List<Map<String, String>> buildTableRows(List<Object> sourceRows, List<TableColumn> columns) {
        List<Map<String, String>> tableRows = new List<Map<String, String>>();
        Integer rowIndex = 0;

        for (Object sourceRow : sourceRows) {
            Map<String, String> tableRow = new Map<String, String>();
            tableRow.put('id', 'row-' + rowIndex);

            if (sourceRow instanceof Map<String, Object>) {
                for (TableColumn column : columns) {
                    Object columnValue = String.isBlank(column.path) ? sourceRow : readConfiguredPath(sourceRow, column.path);
                    tableRow.put(column.fieldName, formatValue(columnValue));
                }
            } else {
                tableRow.put('value', formatValue(sourceRow));
            }

            tableRows.add(tableRow);
            rowIndex++;
        }

        return tableRows;
    }

    /**
     * @description Converts a JSON key to a readable label by replacing underscores with spaces.
     */
    private static String toDisplayLabel(String value) {
        if (String.isBlank(value)) {
            return 'Value';
        }
        return value.replace('_', ' ');
    }

    /**
     * @description Returns the string value for a key, or null if missing.
     */
    private static String getString(Map<String, Object> values, String key) {
        return values.containsKey(key) && values.get(key) != null ? String.valueOf(values.get(key)) : null;
    }

    /**
     * @description Returns the integer value for a key, handling Integer, Decimal, and String types.
     */
    private static Integer getInteger(Map<String, Object> values, String key, Integer defaultValue) {
        if (!values.containsKey(key) || values.get(key) == null) {
            return defaultValue;
        }
        Object value = values.get(key);
        if (value instanceof Integer) {
            return (Integer) value;
        }
        if (value instanceof Decimal) {
            return ((Decimal) value).intValue();
        }
        return Integer.valueOf(String.valueOf(value));
    }

    /**
     * @description A single display row sent to the LWC.
     */
    public class FieldValue implements Comparable {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String path { get; set; }
        @AuraEnabled public String value { get; set; }
        @AuraEnabled public String type { get; set; }
        @AuraEnabled public String cssClass { get; set; }
        @AuraEnabled public String displayGroup { get; set; }
        @AuraEnabled public Integer order { get; set; }
        @AuraEnabled public Boolean isTable { get; set; }
        @AuraEnabled public List<TableColumn> tableColumns { get; set; }
        @AuraEnabled public List<Map<String, String>> tableRows { get; set; }

        public Integer compareTo(Object compareTo) {
            FieldValue other = (FieldValue) compareTo;
            // Group first, then order, then label — keeps Request/Response sections together.
            String thisGroup  = displayGroup  == null ? '' : displayGroup;
            String otherGroup = other.displayGroup == null ? '' : other.displayGroup;
            Integer groupCmp = thisGroup.compareTo(otherGroup);
            if (groupCmp != 0) return groupCmp;
            Integer thisOrder  = order       == null ? 0 : order;
            Integer otherOrder = other.order == null ? 0 : other.order;
            if (thisOrder == otherOrder) {
                return label == null ? -1 : label.compareTo(other.label);
            }
            return thisOrder < otherOrder ? -1 : 1;
        }
    }

    /**
     * @description Column definition for lightning-datatable.
     */
    public class TableColumn {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String fieldName { get; set; }
        @AuraEnabled public String type { get; set; }
        public String path { get; set; }

        //Array handling
        public TableColumn(String label, String fieldName) {
            this(label, fieldName, fieldName);
        }

        public TableColumn(String label, String fieldName, String path) {
            this.label = label;
            this.fieldName = fieldName;
            this.type = 'text';
            this.path = path;
        }
    }
}