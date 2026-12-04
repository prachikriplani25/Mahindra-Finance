/**
** @author        Deepesh Bansal
** @date          17/09/2025
** @description   This class is used to enqueue document to DMS for Timble
** Test class : TimbleAddToDMSQueueableTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal           17/09/2025     MT-11700      Initial Version
**
*/

public class TimbleAddToDMSQueueable implements Queueable,Database.AllowsCallouts{
    
    Id checklistId;
    Id loanId;
    Blob documentBlob;
    
    /**
     * @description constructor
     * @param applicationId
     * @param customAPIresp
     */
    public TimbleAddToDMSQueueable(Id loanId, Blob documentBlob, Id checklistId){

        this.loanId = loanId;
        this.documentBlob = documentBlob;
        this.checklistId = checklistId;
    }
    
    
  /********************************************************
    *  Method Name: execute
    *  Author Name: Deepesh Bansal
    * @description To add the document to DMS 
    * @param qtx FinalizerContext
    */
    public void execute(QueueableContext qtx) {
        try{
            Document_Checklist__c docChecklist = [SELECT Id, Loan__c, Checklist_ID__c, Content_Type__c, Document_Name__c From Document_Checklist__c WHERE Id =: checklistId LIMIT 1];
            IntegrationUtility.ResponseWrapper actualResponse = DMSAddIntegrationHandler.addDMSDocument(loanId, documentBlob, docChecklist, '');
            if(actualResponse !=null || actualResponse.statuscode == 200 || actualResponse.isSuccess == true){
                DMSAddDocumentResponseWrapper dmsResponseWrapper  = DMSAddDocumentResponseWrapper.parse(actualResponse.response);
                if(dmsResponseWrapper?.NGOAddDocumentResponseBDO?.NGOGetDocListDocDataBDO?.documentIndex != null){
                    updateTimbleDMSOnLoan(docChecklist, dmsResponseWrapper.NGOAddDocumentResponseBDO.NGOGetDocListDocDataBDO.documentIndex);
                }
            }
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }

    /********************************************************
    *  Method Name: updateTimbleDMSOnLoan
    *  Author Name: Deepesh Bansal
    * @description To add the DMS Identifier on Loan Application
    */
    public void updateTimbleDMSOnLoan(Document_Checklist__c docChecklist, String documentIndex) {
        try{
            Opportunity loanApplication = new Opportunity();
            loanApplication.Id = docChecklist.Loan__c;
            loanApplication.Timble_Document_Checklist__c = docChecklist.Id;
            UPDATE AS SYSTEM loanApplication;
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
}