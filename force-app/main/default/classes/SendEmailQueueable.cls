/**
 * @description Queueable class to process asynchronous email API callouts.
 */
public class SendEmailQueueable implements Queueable, Database.AllowsCallouts {
    
    private Integration_Master__c masterRecord;
    private Integration_Checklist__c checklistRecord;
    private String requestJson;

    /**
     * @description Constructor to initialize the queueable job.
     * @param masterRecord Integration Master configuration record.
     * @param checklistRecord Integration Checklist record for tracking the callout.
     * @param requestJson The generated JSON payload for the email request.
     */
    public SendEmailQueueable(Integration_Master__c masterRecord, Integration_Checklist__c checklistRecord, String requestJson) {
        this.masterRecord = masterRecord;
        this.checklistRecord = checklistRecord;
        this.requestJson = requestJson;
    }

    /**
     * @description Executes the asynchronous callout using IntegrationUtility.
     * @param context Dependency-injected QueueableContext.
     */
    public void execute(QueueableContext context) {
        try {
            IntegrationUtility utilityInstance = new IntegrationUtility(this.masterRecord);
            
            utilityInstance.requestInstance.checklistRecord = this.checklistRecord;
            utilityInstance.requestInstance.request = this.requestJson;
            
            utilityInstance.initiateCallout();
        } catch(Exception e) {
            System.debug(LoggingLevel.ERROR, 'Failed in Suvidha Queueable: ' + e.getMessage());
        }
    }
}