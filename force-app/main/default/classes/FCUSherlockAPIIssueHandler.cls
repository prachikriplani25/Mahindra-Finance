/*******************************************************************************************
* @Name         FCUSherlockAPIIssueHandler
* @author       Kavithanbabu
* @description  This class used as handler for the Sherlock Issue API
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date             Story                  Description
*-------------------------------------------------------------------------------------------
*  1.0            Kavithanbabu         23/04/2023      UDBTEY-10949          Initial Creation                                                      
*******************************************************************************************/
public without sharing class FCUSherlockAPIIssueHandler extends IntegrationHandler{

    Id loanApplicationId; // Stores the loan application Id
    Opportunity opp; // Stores the Opportunity instance
    String uuidValue;
    FCUSherlockService serviceObj = new FCUSherlockService();
    
    /**
    * @description constructor function
    * @param loanApplication id
    **/
    public FCUSherlockAPIIssueHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }
    
    /**
    * @description default function to generate the request
    * @param recordList - list of objects
    * @return List - list of strings
    **/
    public List < Object > generateRequest(List < Object > recordList) {
        return new List < String > ();
    }
    
    /**
    * @description creates XML element
    * @param XMLStreamWriter writer
    * @param String elementName
    * @param String elementValue
    **/
    private static void addElement(XMLStreamWriter writer, String elementName, String elementValue){
         writer.writeStartElement(null, elementName, null);
         writer.writeCharacters(elementValue);
         writer.writeEndElement();
    }
    
    /**
    * @description function to generate the request params
    * @return string - json string with request params
    **/
    public string dataGenerator(){
        sherlockIssueAPIWrapper reqHeader = new sherlockIssueAPIWrapper();
        try {
        Opportunity loanAppData = [SELECT Id, Sherlock_Case_Id__c, Sherlock_Customer_ID__c from Opportunity where 
                                   ID =:loanApplicationId WITH SYSTEM_MODE LIMIT 1];

        XMLStreamWriter writer = new XMLStreamWriter();

        writer.writeStartElement(null, 'ISSUE-FILE', null);
        	writer.writeStartElement(null, 'HEADER-SEGMENT', null);
            	App_Constants__mdt sherlockRequestType = App_Constants__mdt.getInstance('Sherlock_Request_Type');
        		addElement(writer, 'REQUEST-TYPE', sherlockRequestType.Value__c);
            
            	addElement(writer, 'CUSTOMER-ID', loanAppData.Sherlock_Customer_ID__c);

            	DateTime requestDate = Date.valueof(System.TODAY());
                String requestDateFormatted = requestDate.format('dd-MM-yyyy') ;
        		addElement(writer, 'DATE-OF-REQUEST', String.valueOf(requestDateFormatted));
            
            	App_Constants__mdt sherlockRat  = App_Constants__mdt.getInstance('Sherlock_Request_Action_Type');
        		addElement(writer, 'REQUEST-ACTION-TYPE', sherlockRat.Value__c);
            
            	App_Constants__mdt sherlockResponseFormat  = App_Constants__mdt.getInstance('Sherlock_Response_Format');
            	addElement(writer, 'RESPONSE-FORMAT', sherlockResponseFormat.Value__c);
        	writer.writeEndElement(); // HEADER-SEGMENT
        
        	writer.writeStartElement(null, 'INQUIRY', null);
            	addElement(writer, 'CASE-ID', loanAppData.Sherlock_Case_Id__c);
        	writer.writeEndElement(); // INQUIRY
        writer.writeEndElement(); // ISSUE-FILE

        reqHeader.reqXml = writer.getXmlString();
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
        }
        return JSON.serialize(reqHeader);
    }
    
    /**
    * @description function to call the API
    * @return IntegrationUtility.ResponseWrapper
    **/
    public IntegrationUtility.ResponseWrapper sherlockIssueAPI() {
        IntegrationUtility.ResponseWrapper response;
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // Added a common variable to store error message.
        String message = '';
        String sherlockDecision;
        String pdfContent = '';
        List<Sobject> updateRecords = new List<Sobject> ();
        try {
            masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.FCU_SHERLOCK_ISSUE_API)[0];
            
            if(masterRecord != null) {
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size()> 0 ?
                    masterRecord.Integration_Checklists__r[0] :
                null;
                // We will pass same to unique identifier in the request
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                IntegrationUtility utilityInstance = new IntegrationUtility();
                utilityInstance.deferDML();
                response = utilityInstance.initiateCallout(reqWrapper);
                Map<String, Object> result;
                String responseCode, apiStatus;
                
                if (response != null && response.response != null) {
                    result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);
                    if (response.statusCode == 200) {
                        Map<String, Object> responseMap = (Map<String, Object>) result.get('RESPONSE');
                        if(responseMap!=null){
                            Map<String, Object> sherlockReportMap = (Map<String, Object>) responseMap.get('SHERLOCK-REPORT');
                            Map<String, Object> headerMap = (Map<String, Object>) sherlockReportMap.get('HEADER');
                            Map<String, Object> sherlockDetailsMap = (Map<String, Object>) sherlockReportMap.get('SHERLOCK-DETAILS');
                            
                            responseCode = (String) headerMap.get('REQUEST-STATUS'); 
                            sherlockDecision = String.valueOf(headerMap.get('SHERLOCK-DECISION'));
                            
                            Object applicantObject = (Object)sherlockDetailsMap.get('APPLICANT');
                            List<Object> applicantList = serviceObj.convertObjectToList(applicantObject);
                            List<String> descriptions = new List<String>();
                            for (Object applicantObj : applicantList) {
                                Map<String, Object> applicantObjData = (Map<String, Object>)applicantObj;
                                if(applicantObjData.get('APPLICANT-TYPE') == 'O01'){
                                    pdfContent = String.valueOf(applicantObjData.get('PRINTABLE-RPRT'));
                                }
                            }
                        } else{
                            responseCode ='ERROR';
                            message = serviceObj.processErrorMessages(result);
                        }
                        
                        if(!String.isBlank(responseCode) && responseCode == 'SUCCESS'){
                            Decimal retryCount = 0;
                            if(pdfContent != ''){
                                IntegrationUtility.ResponseWrapper dmsResponse;
                                Document_Checklist__c documentChecklistRecord = DocumentService.getDODocumentCheckList(loanApplicationId, 'Sherlock Printable Response')[0];
                                dmsResponse = DMSAddIntegrationHandler.addDMSDocument(loanApplicationId, Blob.valueof(EncodingUtil.base64Encode(Blob.valueof(pdfContent))), documentChecklistRecord,'');
                                DMSAddIntegrationHandler.performDML();
                                if(dmsResponse != NULL && dmsResponse.isSuccess == true){
                                    apiStatus = 'Sherlock Issue API Success';
                                }else {
                                    apiStatus = 'Sherlock Issue API Error';
                                    retryCount = serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c !=null ? serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c + 1 : 1;
                                    serviceObj.enqueueJob(loanApplicationId);
                                }
                            }
                            updateRecords.add(
                                new Opportunity(
                                    id = loanApplicationId, 
                                    Sherlock_Decision__c = sherlockDecision,
                                    Sherlock_Integration_Status__c = apiStatus,
                                    Retry_Count__c = retryCount,
                                    Retry_LMS_Integration__c = false
                                )
                            );
                        }
                        
                    }
                } 
                utilityInstance.save();
                if(response.statusCode != 200 || (!String.isBlank(responseCode) && responseCode != 'SUCCESS')){
                    errorMessage = 'Sherlock Issue API is failed';
                    updateRecords.add(
                        new Integration_Checklist__c(
                            id = reqWrapper.checklistRecord.Id, 
                            Status__c = 'Failed', 
                            Error_Description__c = errorMessage+''+message
                        )
                    );
                    updateRecords.add(
                        new Opportunity(
                            id = loanApplicationId, 
                            Sherlock_Integration_Status__c  = 'Sherlock Issue API Error',
                            Retry_Count__c = serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c !=null ? serviceObj.getOpportunityInfo(loanApplicationId)?.Retry_Count__c + 1 : 1,
                            Retry_LMS_Integration__c = false
                        )
                    );
                }
            }
        }
        catch (Exception e){
            Log.error(e, Log.SeverityType.High);
        }
        finally {
            Log.saveLogs();
            if (updateRecords.size()> 0) {
                update as system updateRecords;
            }
        }
        return response;
    }
    
    /**
    * @description Invocable method
    * @author Kavithanbabu | 16-04-2024 
    * @param applicationsList 
    * @return List<String> 
    **/
    @InvocableMethod(label='Sherlock Issue API' description='We are making external callout to Sherlock Issue API')
    public static List<String> callsherlockIssueAPI(List<Opportunity> applicationsList){
        String responseMessage = '';
        // PL-1849 Changes: Call centralized exclusion check
        if (applicationsList != null && !applicationsList.isEmpty()) {
            Opportunity currentOpp = [SELECT Id, Contract_Type__c, WL_Product_Type__c FROM Opportunity WHERE Id = :applicationsList[0].Id LIMIT 1];
            if (FCUSherlockService.isSherlockIntegrationExcluded(currentOpp)) {
                System.debug(LoggingLevel.INFO, '@@ Skipping Issue API: Excluded Contract or Product Type');
                return new List<String>{'Skipped: Excluded Contract/Product Type'};
            }
        }
        //PL-1849 Changes ends
        IntegrationUtility.ResponseWrapper response;
        FCUSherlockAPIIssueHandler fh = new FCUSherlockAPIIssueHandler(applicationsList[0].Id);
        response = fh.sherlockIssueAPI();
        responseMessage = String.valueOf(response.statusCode);
        return new List<String>{responseMessage};
    }
    
    /**
    * @description Wrapper Class for Request
    **/
    public class sherlockIssueAPIWrapper {
        public String reqXml;
    }
}