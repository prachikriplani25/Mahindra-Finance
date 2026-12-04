/**
 * Sends Super Web application notifications through the configured Integration Master.
 * The payload is assembled by the caller; this class owns the callout configuration,
 * integration checklist creation, and retry entry point.
 */
public without sharing class SuperWebAPIIntegrationHandler extends IntegrationHandler {
    private static final String SUPER_WEB_MASTER_NAME = GlobalConstants.FOSNotificationMaster;

    public List<Object> generateRequest(List<Object> recordList) {
        List<Object> requests = new List<Object>();
        if (recordList == null) {
            return requests;
        }
        for (Object recordValue : recordList) {
            requests.add(recordValue instanceof CustomAPIResponse
                ? JSON.serialize((CustomAPIResponse) recordValue)
                : String.valueOf(recordValue));
        }
        return requests;
    }

    /** Sends a notification using the Super Web Integration Master. */
    public static IntegrationUtility.ResponseWrapper sendNotification(
        Id applicationId,
        Object request,
        String action
    ) {
        if (applicationId == null || request == null || String.isBlank(action)) {
            throw new SuperWebIntegrationException('Application, request, and action are required.');
        }
        System.debug('Super Web API Integration Handler: Sending notification for Application Id: ' + applicationId + ', Action: ' + action);
        List<Opportunity> applications = [
            SELECT Id, Environment__c, Sector__c
            FROM Opportunity
            WHERE Id = :applicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        System.debug('Application '+ applications);
        if (applications.isEmpty()) {
            throw new SuperWebIntegrationException('Loan application was not found.');
        }

        List<Integration_Master__c> masters =
            IntegrationService.getIntegrationMaster(SUPER_WEB_MASTER_NAME);
            System.debug('Super Web API Integration Handler: Found ' + masters.size() + ' integration master records for name: ' + SUPER_WEB_MASTER_NAME);
        if (masters.isEmpty()) {
            throw new SuperWebIntegrationException(
                'Super Web Integration Master not found: ' + SUPER_WEB_MASTER_NAME
            );
        }

        Opportunity application = applications[0];
        Integration_Master__c master = masters[0];
        IntegrationUtility utility = new IntegrationUtility(master);
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = application.Id,
            Integration_Master__c = master.Id,
            Is_Latest__c = true,
            Reference_ID__c = new Uuid().getValue()
        );

        utility.requestInstance.contentType = 'application/json';
        utility.requestInstance.method = 'POST';
        utility.requestInstance.endpointURL = utility.requestInstance.endpointURL.removeEnd('/') + '/' + action;
        utility.requestInstance.checklistRecord = checklist;
        System.debug('Super Web API Integration Handler: Checklist Record: ' + checklist);
        if (request instanceof CustomAPIResponse) {
            CustomAPIResponse apiResponse = (CustomAPIResponse) request;
            apiResponse.custom_parameter = new CustomAPIResponse.custom_parameter(application.Environment__c);
            apiResponse.refId = checklist.Reference_ID__c;
            apiResponse.sector = application.Sector__c;
            utility.requestInstance.request = (String) new SuperWebAPIIntegrationHandler().generateRequest(new List<Object>{ apiResponse })[0];
            System.debug('Request to SUPER WEB: ' + utility.requestInstance.request);
        } else {
            System.debug('Super Web API Integration Handler: Sending raw request for Application Id: ' + applicationId + ', Action: ' + action);
            utility.requestInstance.request = String.valueOf(request);
        }

        return utility.initiateCallout();
    }

    /** Retry the stored request using the action from the original checklist endpoint. */
    public override IntegrationUtility.ResponseWrapper retry(Integration_Checklist__c checklistRecord) {
        if (checklistRecord == null || checklistRecord.Loan__c == null ||
            String.isBlank(checklistRecord.Request__c) || String.isBlank(checklistRecord.End_Point__c)) {
            throw new SuperWebIntegrationException('Checklist is missing the request, application, or endpoint.');
        }

        List<String> endpointParts = checklistRecord.End_Point__c.split('/');
        String action = endpointParts.isEmpty() ? '' : endpointParts[endpointParts.size() - 1];
        if (String.isBlank(action)) {
            throw new SuperWebIntegrationException('Checklist endpoint does not contain an action.');
        }
        return sendNotification(checklistRecord.Loan__c, checklistRecord.Request__c, action);
    }

    public class SuperWebIntegrationException extends Exception {}
}