/**
** @author        Deepesh Bansal
** @date          24/12/2025
** @description   This class is used to enqueue Multiple document generation for DMS
** Test class : UploadGCPDocToDMSQueuebleTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal           24/12/2025     MT-14111      Initial Version
**
*/

public class UploadGCPDocToDMSQueueble implements Queueable,Database.AllowsCallouts{
    
    Set<Id> docChecklistIds;
    Map<Id, Document_Checklist__c> docChecklistMap;
    
    /**
     * @description constructor
     * @param docChecklistIds
     * @param docChecklistMap
     */
    public UploadGCPDocToDMSQueueble(Set<Id> docChecklistIds, Map<Id, Document_Checklist__c> docChecklistMap){

        this.docChecklistIds = docChecklistIds;
        this.docChecklistMap = docChecklistMap;
    }

    /**
     * @description constructor
     */
    public UploadGCPDocToDMSQueueble(){

        this.docChecklistIds = new Set<Id>();
        this.docChecklistMap = new Map<Id, Document_Checklist__c>();
    }
    
  /********************************************************
    *  Method Name: execute
    *  Author Name: Deepesh Bansal
    * @description To convert GCP Document to DMS Document
    * @param qtx FinalizerContext
    */
    public void execute(QueueableContext qtx) {
        
        if(docChecklistIds.isEmpty()){
            return;
        }

        //Stores Selected Id to be uploaded to DMS
        Id recordId;
        for(Id checklistId : docChecklistIds){
            recordId = checklistId;
            break;
        }
        try{
            Document_Checklist__c docChecklist = docChecklistMap.get(recordId);
            Blob fileContent;
            DMSGetDocumentHandler.deferDML();
           	IntegrationUtility.ResponseWrapper response = DMSGetDocumentHandler.getDocumentUsingGCPId(recordId);
            if(response.statusCode == 200){
                GCPResponseWrapper gcpResponse = (GCPResponseWrapper) JSON.deserialize((String)response.response, GCPResponseWrapper.class);
                String downloadSignedURL = gcpResponse.downloadSignedUrl;
                if(String.isNotEmpty(downloadSignedURL)){
                    IntegrationUtility.ResponseWrapper docResponse = DMSGetDocumentHandler.getDocumentUsingGCPLink(downloadSignedURL, recordId);
                    if(docResponse.statusCode == 200){
                     	fileContent = docResponse.responseAsBlob;  
                    }
                }
            }

            if(fileContent != null){
                IntegrationUtility.ResponseWrapper actualResponse = DMSAddIntegrationHandler.addDMSDocument(docChecklist.Loan__c, fileContent, docChecklist, '');
                if(actualResponse !=null || actualResponse.statuscode == 200 || actualResponse.isSuccess == true){
                    DMSAddDocumentResponseWrapper dmsResponseWrapper  = DMSAddDocumentResponseWrapper.parse(actualResponse.response);
                    if(dmsResponseWrapper?.NGOAddDocumentResponseBDO?.NGOGetDocListDocDataBDO?.documentIndex != null){
                        updateDMSOnDocChecklist(docChecklist, dmsResponseWrapper.NGOAddDocumentResponseBDO.NGOGetDocListDocDataBDO.documentIndex);
                    }
                }
            }

        }
        catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            docChecklistIds.remove(recordId);
            if(!docChecklistIds.isEmpty() && App_Constants__mdt.getInstance('Stop_GCS_Upload_Execution').value__c == 'false'){
                system.enqueueJob(new UploadGCPDocToDMSQueueble(docChecklistIds, docChecklistMap));
            }
            Log.saveLogs();
        }
    }

    /********************************************************
    *  Method Name: updateDMSOnDocChecklist
    *  Author Name: Deepesh Bansal
    * @description To add the DMS Identifier on Document Checklist
    */
    public void updateDMSOnDocChecklist(Document_Checklist__c docChecklist, String documentIndex) {
        Document_Checklist__c docChecklistUpdate = new Document_Checklist__c();
        docChecklistUpdate.Id = docChecklist.Id;
        docChecklistUpdate.DMS_Identifier__c = documentIndex;
        UPDATE AS SYSTEM docChecklistUpdate;
    }

    /**
    * @description : Get the document from GCP and Upload to DMS
    * @param inputVariables
    * @return Void
    */
    @InvocableMethod(label='Upload GCP Doc To DMS' 
                    description='Gets document from GCP and Upload to DMS'
                    category='Document')
    public static void fetchFromGCPAndUploadToDMS(List<InputVariables> inputVariables) {
        try {
            Set<Id> docCheckListIds = new Set<Id>();
            Map<Id, Document_Checklist__c> docChecklistMap = new Map<Id, Document_Checklist__c>();
            for(InputVariables inputVar : inputVariables){
                docCheckListIds.add(inputVar.docCheckList.Id);
                if(!docChecklistMap.containskey(inputVar.docCheckList.Id)){
                    docChecklistMap.put(inputVar.docCheckList.Id, inputVar.docCheckList);
                }
            }

            if(!docCheckListIds.isEmpty()){
                //this is called first
                system.enqueueJob(new UploadGCPDocToDMSQueueble(docCheckListIds, docChecklistMap));
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
        }
    }
    
     /**
* @description wrapper class for invocable method 
*/
    public class InputVariables{
        @InvocableVariable
        public Document_Checklist__c docCheckList;
    }

    /** 
    * @description This is GCP response
    */
    public class GCPResponseWrapper {
        /** 
        * @description This is doc content
        */
        public String downloadSignedUrl{get;set;}
    }
}