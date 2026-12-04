/**
** @author  Deepesh Bansal    
** @date    15/09/2025
** @description  :  This class is used as callback service for Esign integration
** Test class : IntegrationCallBackServiceTest
***/
public without sharing class TimbleStatusIntegrationCallback implements IIntegrationCallback {

    /**
     * @description : execute method
     * @param request 
     * @param response 
     * @param callbackChecklist 
     * @return
     */ 
    // Exception is not thrown as this is callback and the end system will not listen this.
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response,
                                            Integration_Checklist__c callbackChecklist){

        String requestBody = request.requestBody.toString();
        system.debug(requestBody);
        Integration_Checklist__c integChecklistRec;
        TimbleStatusJsonParser parsedData = TimbleStatusJsonParser.parse(requestBody);
        List<Opportunity> loanApplicationRecord;
                                                
        if(parsedData?.data != null){
            response.headers.put('Content-Type', 'application/json');
            response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data('Succesfully processed Timble request')).toString());
            response.statusCode = 200;  
            if(parsedData.application_no != null  && parsedData.application_no != ''){
                loanApplicationRecord = [SELECT Id FROM Opportunity WHERE Application_Id__c =: parsedData.application_no WITH SYSTEM_MODE LIMIT 1];
                if(loanApplicationRecord != null && !loanApplicationRecord.isEmpty()){
                    callbackChecklist.Loan__c = loanApplicationRecord[0].Id;
                    callbackChecklist.Is_Request_in_Attachment__c = true;
                    processTimbleRequest(loanApplicationRecord[0], parsedData);
                    integChecklistRec = callbackChecklist;
                    
                } else{
                    throw new GenericException('ER0006', true);
                } 
            } else{
                throw new GenericException('ER0005', true);
            }
        }
        else{
            throw new GenericException('ER0077', true);
        }                                        
        return integChecklistRec;   
    }

    /*******************************************************************************************************
    * @description To update the loan application with the timble details
    * @param  loanApplicationRecord
    * @param  timbleCallbackRequest
    */
    public static void processTimbleRequest(Opportunity loanApplicationRecord, TimbleStatusJsonParser timbleCallbackRequest){
        Blob documentContentBlob;
        String status = timbleCallbackRequest.data?.success == true ? GlobalConstants.COMPLETED: GlobalConstants.FAILED;
        loanApplicationRecord.Timble_Integration_Status__c = status;
        if(timbleCallbackRequest.data?.success){
            loanApplicationRecord.Timble_File_URL__c = timbleCallbackRequest.data?.message?.url;
            documentContentBlob = getTimbleDocument(timbleCallbackRequest.data?.message?.url);
            if(documentContentBlob != null){
                uploadTimbleDocumentToDMS(documentContentBlob, loanApplicationRecord);
            }
        }
        update as system loanApplicationRecord;  
    }

    /*******************************************************************************************************
    * @description To Get the document as base64 string from timble response
    * @param  documentURL
    */
    public static Blob getTimbleDocument(String documentURL){
        try{
            HttpRequest req = new HttpRequest();
            req.setEndpoint(documentURL);
            req.setMethod('GET');

            // Create an HTTP object to send the request
            Http http = new Http();
            // Send the request and receive the response
            HttpResponse res = http.send(req);
			Blob pdfBlob;
    		String base64PdfString;

            // Handle the response
            if (res.getStatusCode() == 200) {
                // Process the response, e.g., parse the JSON response
                pdfBlob = res.getBodyAsBlob();
                System.debug('Response: ' + EncodingUtil.base64Encode(pdfBlob));
            } 
            return pdfBlob;
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
        return null;
    }

    /*******************************************************************************************************
    * @description To add the timble document to DMS
    * @param  documentContent
    */
    public static String uploadTimbleDocumentToDMS(Blob documentContentBlob, Opportunity loanApplicationRecord){
        try{
            List<Document_Master__c> docMaster = [SELECT Id, Document_Name__c FROM Document_Master__c WHERE Document_Name__c =: GlobalConstants.TIMBLE_DOCUMENT AND Active__c = true LIMIT 1];   
            if(docMaster != null && docMaster.isEmpty() == false){
                Document_Checklist__c docChecklist = new Document_Checklist__c();
                docChecklist.Loan__c = loanApplicationRecord.Id;
                docChecklist.Active__c = true;
                docChecklist.Content_Type__c = 'application/pdf';
                docChecklist.Document_Master__c = docMaster[0].Id;
                docChecklist.Document_Name__c = docMaster[0].Document_Name__c;
                Insert as System docChecklist;

                // call the AI PS notification queueable job
                TimbleAddToDMSQueueable TimbleDocToDMSQueueJob = new TimbleAddToDMSQueueable(loanApplicationRecord.Id,documentContentBlob, docChecklist.Id);
                System.enqueueJob(TimbleDocToDMSQueueJob); 
            }
            // Handle the response
            return '';
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
        return '';
    }
}