/**
 * @description       : Integration handler for Bureau response payload fetch.
 * @author            : Deepesh Bansal
 * @group             :
 * @last modified on  : 05-05-2026
 * @last modified by  : Deepesh Bansal
**/
public inherited sharing class BureauResponseIntegrationHandler extends IntegrationHandler {
    private static Boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    public static List<IntegrationUtility> utilityInstanceList = new List<IntegrationUtility>();

    /**
    * @description Skip DML.
    **/
    public static void deferDML() {
        skipDML = true;
    }

    /**
    * @description Perform deferred DML.
    **/
    public static void performDML() {
        if (!utilityInstanceList.isEmpty()) {
            for (IntegrationUtility utility : utilityInstanceList) {
                utility.save();
            }
        }
    }

    public List<Object> generateRequest(List<Object> recordList) {
        return null;
    }

    public String dataGenerator() {
        return null;
    }

    /**
    * @description Fetches bureau response JSON from Bureau URL and returns callout wrapper.
    * @param bureauRespId Bureau_Response__c record id
    * @return IntegrationUtility.ResponseWrapper
    **/
    public IntegrationUtility.ResponseWrapper fetchBureauResponse(Id bureauRespId) {
        IntegrationUtility.ResponseWrapper response;
        Bureau_Response__c bureauResponseRecord = getBureauResponseRecord(bureauRespId);
        String bureauUrl = (String) bureauResponseRecord.get('Bureau_URL__c');

        if (bureauResponseRecord == null || bureauResponseRecord.Applicant__r == null || String.isBlank(bureauUrl)) {
            throw new GenericException('Bureau Response record does not exist or Bureau URL is blank on Bureau Response record.');
        }

        List<Integration_Master__c> masterList =
            IntegrationService.getIntegrationMaster(GlobalConstants.FOS_BUREAU_RESPONSE);
        if (masterList.isEmpty()) {
            return null;
        }

        Integration_Master__c masterRecord = masterList[0];
        Uuid uuid = new Uuid();
        Integration_Checklist__c checklistRecord = new Integration_Checklist__c(
            Loan__c = bureauResponseRecord.Applicant__r.Loan__c,
            Integration_Master__c = masterRecord.Id,
            Is_Latest__c = true,
            Reference_ID__c = uuid.getValue()
        );

        String dynamicPath = extractPathAfterMmfslDomain(bureauUrl);
        String baseEndpoint = masterRecord.End_Point_URL__c;
        if (String.isBlank(baseEndpoint)) {
            throw new GenericException('Integration Master endpoint is blank.');
        }

        utilityInstance = new IntegrationUtility(masterRecord);
        utilityInstance.requestInstance.method = 'GET';
        utilityInstance.requestInstance.endpointURL =
            String.isNotBlank(dynamicPath)
            ? baseEndpoint.removeEnd('/') + '/' + dynamicPath
            : baseEndpoint;
        utilityInstance.requestInstance.checklistRecord = checklistRecord;
        if (skipDML) {
            utilityInstance.deferDML();
        }

        response = utilityInstance.initiateCallout();
        utilityInstanceList.add(utilityInstance);
        return response;
    }

    @TestVisible
    private static String extractPathAfterMmfslDomain(String bureauUrl) {
        if (String.isBlank(bureauUrl)) {
            return null;
        }
        String marker = 'mmfsl.com/';
        String lowerUrl = bureauUrl.toLowerCase();
        Integer markerIndex = lowerUrl.indexOf(marker);

        String path = markerIndex >= 0
            ? bureauUrl.substring(markerIndex + marker.length())
            : bureauUrl;

        while (path.startsWith('/')) {
            path = path.substring(1);
        }
        return path;
    }

    @TestVisible
    private static Bureau_Response__c getBureauResponseRecord(Id bureauRespId) {
        if (bureauRespId == null) {
            throw new GenericException('Bureau Response Id is required.');
        }
        String soqlQuery =
            'SELECT Id, Applicant__c, Applicant__r.Loan__c, Bureau_URL__c ' +
            'FROM Bureau_Response__c ' +
            'WHERE Id = \'' + String.escapeSingleQuotes(String.valueOf(bureauRespId)) + '\' ' +
            'LIMIT 1';
        List<Bureau_Response__c> bureauResponseList =
            (List<Bureau_Response__c>) Database.query(soqlQuery, AccessLevel.SYSTEM_MODE);
        if (bureauResponseList.isEmpty()) {
            throw new GenericException('Bureau Response record not found.');
        }
        return bureauResponseList[0];
    }
}