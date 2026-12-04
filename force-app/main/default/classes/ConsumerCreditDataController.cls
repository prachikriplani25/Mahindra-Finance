/**
 * @description       : Provides consumer credit JSON for LWC from File or API.
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 28-04-2026
 * @last modified by  : Deepesh Bansal
**/
public with sharing class ConsumerCreditDataController {
    private static final String JSON_FILE_TITLE = 'ConsumerCreditData';
    private static final String JSON_FILE_NAME = 'ConsumerCreditData.json';
    private static final String INTEGRATION_MASTER_NAME = 'ConsumerCreditDataAPI';
    private static final String PERSONAL_LOAN_ACCOUNT_TYPE = '05';

    public class ConsumerCreditResponse {
        @AuraEnabled public String jsonPayload;
        @AuraEnabled public String source;
    }

 
    public class BureauMetrics {
        public Integer maxLoanAmountInPlLiveLoan12Months = 0;
        public Integer peakDpdPast6MonthsDays = 0;
        public Integer peakDpdPast12MonthsDays = 0;
        public Integer peakDpdPast24MonthsDays = 0;
        public Integer plLiveLoansAvailedInLast12Months = 0;
        public Integer plLiveLoansAvailedInLast90Days = 0;

        public Integer maxLoanAmountInPlLiveLoan90Days = 0;
        public Date bureauGenerationDate;

    }

    @AuraEnabled
    public static ConsumerCreditResponse getConsumerCreditData(Id recordId) {
        if (recordId == null) {
            throw new GenericException('recordId is required.', true);
        }
        ConsumerCreditResponse response = new ConsumerCreditResponse();
        try{

            String existingJson = getExistingJsonFromFile(recordId);
            if (String.isNotBlank(existingJson)) {
                response.jsonPayload = existingJson;
                response.source = 'CONTENT_DOCUMENT';
                WithoutSharingService.updateBureauResponseMetrics(recordId, existingJson);
                return response;
            }

            String apiJson = fetchJsonFromApi(recordId);
            saveJsonAsFile(recordId, apiJson);
            WithoutSharingService.updateBureauResponseMetrics(recordId, apiJson);

            response.jsonPayload = apiJson;
            response.source = 'API';
            return response;
        } catch(exception e){
            response.jsonPayload = Json.Serialize(new Map<String, Object>{'error' => e.getMessage()});
            response.source = 'API';
            return response;
        }
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getAccountTypeMappings() {
        Map<String, String> mappings = new Map<String, String>();
        for (Bureau_Response_Parameter__mdt metadataRecord : [
            SELECT DeveloperName, Value__c
            FROM Bureau_Response_Parameter__mdt
            WHERE Parameter_Type__c = 'Account Type'
        ]) {
            if (String.isBlank(metadataRecord.DeveloperName) || String.isBlank(metadataRecord.Value__c)) {
                continue;
            }
            String code = metadataRecord.DeveloperName.replace('AT_', '');
            mappings.put(code, metadataRecord.Value__c);
            if (code != null) {
                try {
                    String normalizedCode = String.valueOf(Integer.valueOf(code));
                    mappings.put(normalizedCode, metadataRecord.Value__c);
                } catch (Exception ex) {
                    // Ignore non-numeric AT codes.
                }
            }
        }
        return mappings;
    }

    private static String getExistingJsonFromFile(Id recordId) {
        List<ContentDocumentLink> links = [
            SELECT ContentDocument.LatestPublishedVersion.VersionData
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :recordId
            AND ContentDocument.Title = :JSON_FILE_TITLE
            ORDER BY ContentDocument.LastModifiedDate DESC
            LIMIT 1
        ];
        if (links.isEmpty()) {
            return null;
        }
        Blob versionData = links[0].ContentDocument.LatestPublishedVersion.VersionData;
        return versionData == null ? null : versionData.toString();
    }

    @TestVisible
    private static String fetchJsonFromApi(Id bureauResponseId) {
        String responseBody;
        BureauResponseIntegrationHandler handler = new BureauResponseIntegrationHandler();
        IntegrationUtility.ResponseWrapper response = handler.fetchBureauResponse(bureauResponseId);
        if(response.statusCode == 200 && response.response != null){
            responseBody = response.response;
            validateJson(responseBody);
        } else{
            throw new AuraHandledException('Integration Failed : ' + response.response);
        }
        
        return responseBody;
    }

    @TestVisible
    private static Integration_Master__c getIntegrationMaster() {
        List<Integration_Master__c> records = [
            SELECT Id, Name, End_Point_URL__c, Http_Method__c, Content_Type__c, Timeout__c
            FROM Integration_Master__c
            WHERE Name = :INTEGRATION_MASTER_NAME
            LIMIT 1
        ];
        return records.isEmpty() ? null : records[0];
    }

    private static void saveJsonAsFile(Id recordId, String jsonPayload) {
        validateJson(jsonPayload);
        ContentVersion contentVersion = new ContentVersion();
        contentVersion.Title = JSON_FILE_TITLE;
        contentVersion.PathOnClient = JSON_FILE_NAME;
        contentVersion.VersionData = Blob.valueOf(jsonPayload);
        contentVersion.FirstPublishLocationId = recordId;
        insert as system contentVersion;
    }

    private static void validateJson(String payload) {
        if (String.isBlank(payload)) {
            throw new AuraHandledException('Consumer credit API returned empty JSON.');
        }
        try {
            JSON.deserializeUntyped(payload);
        } catch (Exception ex) {
            throw new AuraHandledException('Invalid JSON received for consumer credit data.');
        }
    }

    public static BureauMetrics deriveBureauMetrics(String jsonPayload, Date asOfDate) {
        BureauMetrics metrics = new BureauMetrics();
        if (String.isBlank(jsonPayload)) {
            return metrics;
        }

        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(jsonPayload);
        List<Object> consumerCreditData = (List<Object>) root.get('consumerCreditData');
        if (consumerCreditData == null || consumerCreditData.isEmpty()) {
            return metrics;
        }

        Map<String, Object> firstConsumer = (Map<String, Object>) consumerCreditData[0];
        List<Object> accounts = (List<Object>) firstConsumer.get('accounts');
        if (accounts == null || accounts.isEmpty()) {
            return metrics;
        }

        // Get Bureau Generation Date
        Map<String, Object> tuefHeader = (Map<String, Object>) firstConsumer.get('tuefHeader');
        Date bureauGenerationDate;
        if (tuefHeader != null) {
            metrics.bureauGenerationDate = bureauGenerationDate = parseDdMmYyyy((String) tuefHeader.get('dateProcessed'));
        }

        Date last12MonthsDate = bureauGenerationDate != null ? bureauGenerationDate.addMonths(-12) : asOfDate.addMonths(-12);
        Date last90DaysDate = bureauGenerationDate != null ? bureauGenerationDate.addDays(-90) : asOfDate.addDays(-90);
        
        for (Object accountObj : accounts) {
            if (!(accountObj instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> account = (Map<String, Object>) accountObj;
            metrics.peakDpdPast6MonthsDays = Math.max(metrics.peakDpdPast6MonthsDays, getPeakDpd(account, 6));
            metrics.peakDpdPast12MonthsDays = Math.max(metrics.peakDpdPast12MonthsDays, getPeakDpd(account, 12));
            metrics.peakDpdPast24MonthsDays = Math.max(metrics.peakDpdPast24MonthsDays, getPeakDpd(account, 24));

            if (!isPersonalLiveLoan(account)) {
                continue;
            }

            Integer highCreditAmount = toInteger(account.get('highCreditAmount'));
            metrics.maxLoanAmountInPlLiveLoan12Months = Math.max(metrics.maxLoanAmountInPlLiveLoan12Months, highCreditAmount);
            metrics.maxLoanAmountInPlLiveLoan90Days = Math.max(metrics.maxLoanAmountInPlLiveLoan90Days, highCreditAmount);

            Date dateOpened = parseDdMmYyyy((String) account.get('dateOpened'));
            Date dateClosed = account.containsKey('dateClosed') ? parseDdMmYyyy((String) account.get('dateClosed')) : null;
            
            if (dateOpened == null) {
                continue;
            }
            if (dateOpened >= last12MonthsDate && dateClosed == null) {
                metrics.plLiveLoansAvailedInLast12Months++;
            }
            if (dateOpened >= last90DaysDate  && dateClosed == null) {
                metrics.plLiveLoansAvailedInLast90Days++;
            }
        }

        return metrics;
    }

    private static Boolean isPersonalLiveLoan(Map<String, Object> account) {
        String accountType = (String) account.get('accountType');
        Integer currentBalance = toInteger(account.get('currentBalance'));
        return accountType == PERSONAL_LOAN_ACCOUNT_TYPE && currentBalance > 0;
    }

    private static Integer getPeakDpd(Map<String, Object> account, Integer monthsToCheck) {
        String paymentHistory = (String) account.get('paymentHistory');
        if (String.isBlank(paymentHistory) || monthsToCheck == null || monthsToCheck <= 0) {
            return 0;
        }

        Integer chunkCount = Math.min(monthsToCheck, paymentHistory.length() / 3);
        Integer peak = 0;
        for (Integer index = 0; index < chunkCount; index++) {
            String dpdChunk = paymentHistory.substring(index * 3, (index * 3) + 3);
            if (Pattern.matches('^\\d{3}$', dpdChunk)) {
                peak = Math.max(peak, Integer.valueOf(dpdChunk));
            }
        }
        return peak;
    }

    private static Integer toInteger(Object value) {
        if (value == null) {
            return 0;
        }
        if (value instanceof Integer) {
            return (Integer) value;
        }
        if (value instanceof Long) {
            return Integer.valueOf(String.valueOf(value));
        }
        if (value instanceof Decimal) {
            return ((Decimal) value).intValue();
        }
        if (value instanceof Double) {
            return Decimal.valueOf(String.valueOf(value)).intValue();
        }
        if (value instanceof String && String.isNotBlank((String) value)) {
            try {
                return Integer.valueOf((String) value);
            } catch (Exception ex) {
                return 0;
            }
        }
        return 0;
    }

    private static Date parseDdMmYyyy(String rawDate) {
        if (String.isBlank(rawDate) || rawDate.length() != 8) {
            return null;
        }
        try {
            Integer day = Integer.valueOf(rawDate.substring(0, 2));
            Integer month = Integer.valueOf(rawDate.substring(2, 4));
            Integer year = Integer.valueOf(rawDate.substring(4, 8));
            return Date.newInstance(year, month, day);
        } catch (Exception ex) {
            return null;
        }
    }
}