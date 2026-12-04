/**
** @author        Apoorva
** @date          28/09/2023
** @description   Whenever Stage is moved to DO Issuance the API should get fired
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Apoorva                14/11/2023      UDBTEY-4082     Initial Version
** 
*/ 
public with sharing class ECMIntegrationHandler extends IntegrationHandler{
    private static boolean skipDML = false;
    private static boolean blnSuccess = false;
    private static IntegrationUtility utilityInstance;
    public static List<Integration_Checklist__c> lstIntegChecklist = new List<Integration_Checklist__c>();
    
    /**
    * @description Skip DML
    * @author Apoorva | 10-03-2023 
    **/
    public static void deferDML(){
        skipDML = true;
    }
    
    /**
    * @description To call TA Enquiry API
    * @param currentLoanApplicationId
    * @return Opportunity
    */ 
    public static Opportunity getECMDetailsCallout(Id currentLoanApplicationId) {
        deferDML();
        IntegrationUtility.ResponseWrapper response ;
        Set<Id> setLoanApplication = new Set<Id>{currentLoanApplicationId};
            List<Opportunity> lstOpportunity = Utility.getLoanApplicationExternalId(currentLoanApplicationId);
        List<Document_Checklist__c> lstDocument = Utility.getDocumentCheckListRecordsApplication(setLoanApplication);
        Map<Id,Document_Checklist__c> mapDocumentUpdate = new Map<Id,Document_Checklist__c> ();
        IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.ECM_API); //(GlobalConstants.ECM_API); ECMAPI
        ECMIntegrationHandler handler = new ECMIntegrationHandler(); 
        
        Uuid uuId = new Uuid();   
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(), 
                                                                                     Is_Latest__c = true,
                                                                                     Loan__c = currentLoanApplicationId) ;
        
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;
        utilityInstance.requestInstance.externalSystem = GlobalConstants.APIGEE_EXTERNAL_SYSTEM_NAME;
        
        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{ 
            integrationChecklist,
                lstOpportunity[0],
                lstDocument}).get(0);
        
        Map<String, Document_Checklist__c> docCheckMap = new Map<String, Document_Checklist__c>();
        for(Document_Checklist__c dc : lstDocument){
            docCheckMap.put(dc.DMS_Identifier__c, dc);
        }
        if(skipDML){    
            utilityInstance.deferDML();  
        }
        response = utilityInstance.initiateCallout();
        if(response.statusCode  == 200){
            DocumentResponseWrapper ecmResponseWrapper = DocumentResponseWrapper.parse(response.response);
            if (ecmResponseWrapper != null && ecmResponseWrapper.data != null) {
                for (DocumentResponseData responseData : ecmResponseWrapper.data) {
                    if (responseData.documentDetails != null) {
                        for (DocumentResponseDetails responseDetails : responseData.documentDetails) {
                            if (responseDetails.ecmID != null && docCheckMap.containsKey(responseDetails.externalFileReference) ) {
                                Document_Checklist__c objDocUpdate = new Document_Checklist__c();
                                objDocUpdate.Id = docCheckMap.get(responseDetails.externalFileReference).Id;
                                objDocUpdate.ECM_Identifier__c = responseDetails.ecmID; 
                                mapDocumentUpdate.put(docCheckMap.get(responseDetails.externalFileReference).Id,objDocUpdate);
                            }
                        }
                    }
                }
            }
        }else{
            throw new GenericException('ECM_FAILURE' + ' '+response.statusCode);
        }
        
            //createChecklist(lstIntegChecklist);
        IntegrationUtility.createChecklist();
        
        if(mapDocumentUpdate.size() > 0){ 
            update as system mapDocumentUpdate.values();
        }
        return lstOpportunity[0];  
    }
    
    /**
* @description To create integration checklist records in a bulkified manner. The creation of Integration checklist is currently not bulkified.
* @param lstIntegChecklist
*/   
    public static void createChecklist( List<Integration_Checklist__c> lstIntegChecklist) {
        if(lstIntegChecklist != null){
            Database.upsert(lstIntegChecklist,false, AccessLevel.SYSTEM_MODE);
        }
    } 
    /** 
* @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
* @param  recordList pass a list of objects
* @return : List<sObject>
*/
    public List<Object> generateRequest(List<Object> recordList){
        Integration_Checklist__c intgChecklistRec;
        List<Document_Checklist__c> objDocument;
        Opportunity objOpportunity;
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Integration_Checklist__c) {
                    intgChecklistRec = (Integration_Checklist__c) objParam;
                }else if (objParam instanceof Opportunity) {
                    objOpportunity = (Opportunity) objParam;
                }else if (objParam instanceof Document_Checklist__c) {
                    objDocument = (List<Document_Checklist__c>) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(intgChecklistRec,objOpportunity,objDocument)
                };
                    } 
    /**
* @description This method generated request body
* @param intChecklist
* @param objOpportunity
* @param objDocument
* @return String request
*/
    public String dataGenerator( Integration_Checklist__c intChecklist,Opportunity objOpportunity,List<Document_Checklist__c> objDocument){ 
        DocumentRequestWrapper requestbody = new DocumentRequestWrapper();  
        List<DocumentRequestData> requestDataList = new List<DocumentRequestData>();
        DocumentRequestData requestData = new DocumentRequestData();
        List<DocumentRequestDetails> requestDetails = new List<DocumentRequestDetails>();
        ECMIntegrationHandler handler = new ECMIntegrationHandler();
        
        for( Document_Checklist__c dc : objDocument){
            DocumentRequestDetails dr = new DocumentRequestDetails();
            if(dc.Content_Type__c == GlobalConstants.application_pdf)
            {
                dr.name = dc.Document_Name__c + GlobalConstants.pdf;
            }
            else if(dc.Content_Type__c == GlobalConstants.image_jpeg)
            {
                dr.name = dc.Document_Name__c + GlobalConstants.jpeg;
            }
            else if(dc.Content_Type__c == GlobalConstants.image_png)
            {
                dr.name = dc.Document_Name__c + GlobalConstants.png;
            }
            else if(dc.Content_Type__c == GlobalConstants.TEXT_HTML)
            {
                dr.name = dc.Document_Name__c + GlobalConstants.HTML; 
            }
            dr.externalFileReference = dc.DMS_Identifier__c;
            requestDetails.add(dr);
        }
        requestData.documentDetails = requestDetails;
        requestData.groupDocumentId = objOpportunity.Application_Id__c ;
        requestDataList.add(requestData);
        requestbody.data = requestDataList;
        if( requestDetails.size() > 0 && requestbody != null && requestData != null){
            String requestBodyString  = JSON.serialize(requestbody);
            return requestBodyString; 
        }else{
            String strError = GlobalConstants.ECM_MANDATORY; //'Mandatory';
            return strError; 
        }     
    }
    /**
* @description       : Wrapper Class for ECM Response
**/
    public class DocumentResponseWrapper {
        public List<DocumentResponseData> data;
    }
    /**
* @description       : Wrapper Class for DocumentResponseData
**/
    public class DocumentResponseData {
        public String groupDocumentId;
        public List<DocumentResponseDetails> documentDetails;
    }
    /**
* @description       : Wrapper Class for DocumentResponseDetails
**/
    public class DocumentResponseDetails {
        public String externalFileReference;
        public String ecmID;
        public String status;
        public String errorCode; 
        public String errorDescription; 
    }
    /**
* @description  : Wrapper Class for ECM Request parameter
**/
    public class DocumentRequestWrapper {
        public List<DocumentRequestData> data ;
    }
    /**
* @description       : Wrapper Class for DocumentRequestData
**/
    public class DocumentRequestData {
        public String groupDocumentId;  
        public List<DocumentRequestDetails> documentDetails ;
    }
    /**
* @description       : Wrapper Class for DocumentRequestDetails
**/
    public class DocumentRequestDetails {
        public String name;
        public String externalFileReference;
    }
    /**
* @description  : To parse the JSON
* @param json
* @return ECMResponseWrapper
**/
    public static DocumentResponseWrapper parse(String json) {
        return (DocumentResponseWrapper) System.JSON.deserialize(json, DocumentResponseWrapper.class);
    }
}