public without sharing class DocumentChecklistStatusBatch implements Database.Batchable<SObject> {

    private  boolean triggerFOSNotification = false;
    private  String whereClause;

    public DocumentChecklistStatusBatch(String whereClause, boolean triggerDocGeneration) {
       this.triggerFOSNotification = triggerDocGeneration;
       this.whereClause = String.isNotBlank(whereClause) ? whereClause.trim() : null;
    }
    public DocumentChecklistStatusBatch(String whereClause) {
       this.triggerFOSNotification = false;
       this.whereClause = String.isNotBlank(whereClause) ? whereClause.trim() : null;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {

        String base = 'SELECT Id,Loan__c,Loan__r.Application_Id__c, Document_Generation_Status__c FROM Document_Checklist__c';
        if (String.isNotBlank(whereClause)) {
            base += ' WHERE ' + whereClause;
        }
        return Database.getQueryLocator(base);
    }

    public void execute(Database.BatchableContext bc, List<Document_Checklist__c> scope) {
         
        if(triggerFOSNotification){
            
            if(scope[0].document_generation_status__C != 'Completed'){
                String requestBody = '{"applicationId": "'+scope[0].Loan__r.Application_Id__c+'"}';
                RestRequest request = new RestRequest();
                request.requestURI = '/action/generatedocuments';
                request.httpMethod = 'POST';
                request.requestBody = Blob.valueOf(requestBody);
                RestContext.request = request;
                RestResponse response = new RestResponse();
                RestContext.response  = response;
                // Call the doPost method
                FOSIntegrationRestService.doPost();
        	}
        }
        else{
           
            for(Document_Checklist__c docCheckList: scope){
                docChecklist.document_generation_status__c = 'Not Initiated';
            }
            update scope;
        }

    }

    public void finish(Database.BatchableContext bc) {
        // No-op; extend if you need summary logging/notifications.
        /*if(this.triggerFOSNotification == false){
            Database.executeBatch(new DocumentChecklistStatusBatch(whereClause, true), 1);
        }*/
    }

  
}