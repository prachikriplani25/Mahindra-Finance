/**========================================================================================
* @name DMSGetDocumentHandler
* @description The handler class to get Document from DMS
* @date [28/04/2023]
* @author Pragya Awasthi 
===========================================================================================*/
public inherited sharing class DMSGetDocumentHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    // List to collect all utility instances for bulk DML when deferDML is enabled
    public static List<IntegrationUtility> utilityInstanceList = new List<IntegrationUtility>();
    private static String docType;
    /**
    * @description Skip DML
    * @author Pragya Awasthi | 07-19-2023 
    **/
    public static void deferDML(){
        skipDML = true;
    }
   
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    This method will return request which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList){
        Document_Checklist__c docCheckList; 
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Document_Checklist__c) {
                    docCheckList = (Document_Checklist__c) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(docCheckList)
        };
    }
    
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data if the minimal required inputs for that interface are already added into parameter
    * @author Rohit Goel | 07-19-2023 
    * @param docCheckList 
    * @return String 
    **/    
    public String dataGenerator(Document_Checklist__c docCheckList){
        //Create a new XML stream writer
        XMLStreamWriter writer = new XMLStreamWriter();
        //Write the start of the root element
        writer.writeStartElement(null, 'NGOGetDocumentBDO', null);
        //Write the child elements
        writer.writeStartElement(null, 'cabinetName', null);
        writer.writeCharacters(App_Constants__mdt.getInstance('DMS_cabinetName').Value__c);
        writer.writeEndElement();
        writer.writeStartElement(null, 'docIndex', null);
        if(docType =='prevDoc'){  
            writer.writeCharacters(docCheckList.Previous_DMS_Identifier__c);
        }
        else{
            writer.writeCharacters(docCheckList.DMS_Identifier__c);
        }
        writer.writeEndElement();
        writer.writeStartElement(null, 'userDBId', null);
        writer.writeCharacters(App_Constants__mdt.getInstance('DMS_userDBId').Value__c != null ? App_Constants__mdt.getInstance('DMS_userDBId').Value__c : '' ); 
        writer.writeEndElement();
        writer.writeStartElement(null, 'volumeId' , null);
        writer.writeCharacters(App_Constants__mdt.getInstance('DMS_volumeId').Value__c);
        writer.writeEndElement();
        writer.writeStartElement(null, 'siteId' , null);
        writer.writeCharacters(App_Constants__mdt.getInstance('DMS_siteId').Value__c);
        writer.writeEndElement();
        writer.writeStartElement(null, 'fileName' , null);
        writer.writeCharacters(App_Constants__mdt.getInstance('DMS_fileName').Value__c !=null ? App_Constants__mdt.getInstance('DMS_fileName').Value__c : '');  
        writer.writeEndElement();
        writer.writeStartElement(null,'userName', null);
        writer.writeCharacters(App_Constants__mdt.getInstance('DMS_userName').Value__c);
        writer.writeEndElement();
        writer.writeStartElement(null, 'userPassword', null);
        writer.writeCharacters(App_Constants__mdt.getInstance('DMS_userPassword').Value__c);
        writer.writeEndElement();
        //Write the end of the root element
        writer.writeEndElement();
        return writer.getXmlString(); 
    }
    
    /**
    * @description This method get document content from dms and create new integration checklist record everytime
    * @author Rohit Goel | 07-19-2023 
    * @param documentCheckList documentchecklist instance needs to 
    * 			provide with documentname, loanapplcationId/ApplicantId,document master details
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getDMSDocument(Id documentCheckList){
        return getDMSDocument(documentCheckList,null);
    }
    /**
    * @description This method get document content from dms and create new integration checklist record everytime
    * @author Rohit Goel | 07-19-2023 
    * @param documentCheckList documentchecklist instance needs to 
    * 			provide with documentname, loanapplcationId/ApplicantId,document master details
    * @param documentType type of the document used to idnetify whether it is a previous document or the current one
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getDMSDocument(Id documentCheckList, String documentType){
        IntegrationUtility.ResponseWrapper response;
        docType = documentType;
        system.debug('dmsDocType'+docType);
        List<Document_CheckList__c> docCheckList = new List<Document_CheckList__c>([SELECT Id, DMS_Identifier__c, Previous_DMS_Identifier__c, Applicant__c, Loan__c, GCP_Identifier__c   
                                                                                    FROM Document_CheckList__c
                                                                                    WHERE ID =: documentCheckList WITH SYSTEM_MODE]);
        
        if(docCheckList.size() > 0 && docCheckList[0].DMS_Identifier__c != null){
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Applicant__c = docCheckList[0].Applicant__c,
                                                                                       Loan__c = docCheckList[0].Loan__c,
                                                                                       Reference_ID__c = uuId.getValue(),
                                                                                       Document_Checklist__c = docCheckList[0].Id);
            utilityInstance = new IntegrationUtility(GlobalConstants.DMS_GET_INTEGRATION_MASTER);
            DMSGetDocumentHandler handler = new DMSGetDocumentHandler();
            utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{docCheckList[0]}).get(0); 
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            
            if(skipDML){
                utilityInstance.deferDML();
            }
            response = utilityInstance.initiateCallout();
            system.debug(LoggingLevel.INFO,'response---'+response.response);
            
            // Add to list for bulk DML when deferDML is enabled
            if(skipDML){
                utilityInstanceList.add(utilityInstance);
            }
        }
        return response;
    }
    
     /**
    * @description This method will get document from Google Cloud Storage
    * @author Sayalee | 08-12-2025
    * @param documentCheckList documentchecklist instance needs to 
    * 			provide with documentname, loanapplcationId/ApplicantId,document master details
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getDocumentUsingGCPId(Id documentCheckList){
        IntegrationUtility.ResponseWrapper response;
        List<Document_CheckList__c> docCheckList = new List<Document_CheckList__c>([SELECT Id, DMS_Identifier__c, Applicant__c, Loan__c, GCP_Identifier__c   
                                                                                    FROM Document_CheckList__c
                                                                                    WHERE ID =: documentCheckList WITH SYSTEM_MODE]);        
        // Unique Reference Id to be passed in the request
        Uuid uuId = new Uuid();    
        Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Applicant__c = docCheckList[0].Applicant__c,
                                                                                   Loan__c = docCheckList[0].Loan__c,
                                                                                   Reference_ID__c = uuId.getValue(),
                                                                                   Document_Checklist__c = docCheckList[0].Id);
        utilityInstance = new IntegrationUtility(GlobalConstants.GCP_GET_DOCMENT_LINK_IM);
        GCSDownloadURLAPIRequest gcsRequest = new GCSDownloadURLAPIRequest();
        gcsRequest.objectName = docCheckList[0]?.GCP_Identifier__c;
        utilityInstance.requestInstance.request = (String)JSON.serialize(gcsRequest); 
        
        utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
        
        if(skipDML){
            utilityInstance.deferDML();
        }
        response = utilityInstance.initiateCallout();
        system.debug(LoggingLevel.INFO,'response---'+response.response);
        
        // Add to list for bulk DML when deferDML is enabled
        if(skipDML){
            utilityInstanceList.add(utilityInstance);
        }
        
        return response;
    }
    
    /**
    * @description This method will get document from Google Cloud Storage
    * @author Deepesh | 22-12-2025
    * @param gcpEndPoint Endpoint Received from GCP Link API
    * @param docChecklistId
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getDocumentUsingGCPLink(String gcpEndPoint, Id docChecklistId){
        IntegrationUtility.ResponseWrapper response;
        List<Document_CheckList__c> docCheckList = new List<Document_CheckList__c>([SELECT Id, DMS_Identifier__c, Applicant__c, Loan__c, GCP_Identifier__c   
                                                                                    FROM Document_CheckList__c
                                                                                    WHERE ID =: docChecklistId WITH SYSTEM_MODE]);        
        // Unique Reference Id to be passed in the request
        Uuid uuId = new Uuid();    
        Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Applicant__c = docCheckList[0].Applicant__c,
                                                                                   Loan__c = docCheckList[0].Loan__c,
                                                                                   Reference_ID__c = uuId.getValue(),
                                                                                   Document_Checklist__c = docCheckList[0].Id);
        utilityInstance = new IntegrationUtility(GlobalConstants.GCP_DOCUMENT_IM);
        GCSDownloadURLAPIRequest gcsRequest = new GCSDownloadURLAPIRequest();
        gcsRequest.objectName = docCheckList[0]?.GCP_Identifier__c;
        utilityInstance.requestInstance.endpointURL = gcpEndPoint;
        utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
        
        if(skipDML){
            utilityInstance.deferDML();
        }
        response = utilityInstance.initiateCallout();
        system.debug(LoggingLevel.INFO,'response---'+response.response);
        
        // Add to list for bulk DML when deferDML is enabled
        if(skipDML){
            utilityInstanceList.add(utilityInstance);
        }
        
        return response;
    }
    
    /**
    * @description Perform DML - saves all collected integration checklist records
    * @author Rohit Goel | 07-19-2023 
    **/
    public static void performDML(){
        // Save all utility instances collected during deferred DML mode
        if(!utilityInstanceList.isEmpty()){
            for(IntegrationUtility utility : utilityInstanceList){
                utility.save();
            }
            // Clear the list after saving to prevent duplicate saves
            utilityInstanceList.clear();
        }
        // Reset skipDML flag
        skipDML = false;
    }
    
    /**
    * @description wrapper for Request for GCP
    */
    public class GCSDownloadURLAPIRequest{
        public String objectName;
    }
}