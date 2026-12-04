/**
** @author        Rajat
** @date          08/September/2024
** @description   This class is used to store a kyc JSON under LoanApplication
** Modification Log:
** Test class : KYCIntegrationRestServiceTest
** --------------------------------------------------------------------------------------------
** Developer                    Date            Story          Description
** --------------------------------------------------------------------------------------------
** Rajat Bhatt           08/September/2024      MT-1887         Initial Version
**
*/
public without sharing class KYCIntegrationRestService implements IIntegrationCallback {    
    /*******************************************************************************************************
     * @description Returns Integration_Checklist__c
     * @param  request        The REST request
     * @param  response       The REST response
     * @param  callbackChecklist  The Integration_Checklist__c object
     * @return Integration_Checklist__c
     */
    public Integration_Checklist__c execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist) {
        String requestBody = request.requestBody.toString();
        String applicationID = handleKYCJson(requestBody, callbackChecklist);
        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(applicationID, 'kyc');     
        CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo, 'Successfully processed', false);  
        response.responseBody = Blob.valueOf(new CustomAPIResponse(GlobalConstants.SUCCESS, data).toString());
        return callbackChecklist;
    }
    /*******************************************************************************************************
     * @description  Processing the KYC Request and storing the response.
     * @param  jsonString       String
     * @param  callbackChecklist  The Integration_Checklist__c object
     * @return String
     */
    public String handleKYCJson(String jsonString, Integration_Checklist__c callbackChecklist) {
        // Parse JSON to KYCWrapper
        KYCWrapper kycWrapper = (KYCWrapper) JSON.deserialize(jsonString, KYCWrapper.class);
        
        // Extract Opportunity Application_Id__c
        String opportunityAppId = kycWrapper.applicationId;
        
        // Query Opportunity by Application_Id__c
        List<Opportunity> oppList = [SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = :opportunityAppId LIMIT 1];
        
        if (oppList.size() == 0) {
            return ''; // Exit if no Opportunity is found
        }
        
        callbackChecklist.Loan__c = oppList[0].Id;
        
        String title = 'KYC Data for Opportunity ' + opportunityAppId;
        List<ContentVersion> cvList = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Title = :title WITH SYSTEM_MODE LIMIT 1];        
        Id contentDocumentId = (cvList.size() > 0) ? cvList[0].ContentDocumentId : null;
        
        ContentVersion contentVersion = new ContentVersion();
        contentVersion.Title = title;
        contentVersion.PathOnClient = 'KYC_Data_' + opportunityAppId + '.json';
        contentVersion.VersionData = Blob.valueOf(jsonString);        
        contentVersion.ContentLocation = 'S';
        if (contentDocumentId != null) {
            contentVersion.ContentDocumentId = contentDocumentId;           
        }        
        insert contentVersion;
        if (contentDocumentId == null) {
            Id newConDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id WITH SYSTEM_MODE].ContentDocumentId;
            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.LinkedEntityId = oppList[0].Id;
            cdl.ContentDocumentId = newConDocId;
            cdl.ShareType = 'V';
            cdl.Visibility = 'AllUsers';
            insert as system cdl;
        }        
        createDocumentChecklistRecords(kycWrapper, oppList[0]);
        
        return oppList[0].Application_Id__c;
    }
    /*******************************************************************************************************
     * @description  Create Document Checklist Records
     * @param  kycWrapper       KYCWrapper
     * @param  opportunity      Opportunity
     */
    public static void createDocumentChecklistRecords(KYCWrapper kycWrapper, Opportunity opportunity) {
        Map<String, String> docDetails = new Map<String, String>();
        Set<String> applicantsId = new Set<String>();
        Map<String,List<Document_Checklist__c>> mapOfAppDCs = new Map<String,List<Document_Checklist__c>>();
        
        list<Document_Checklist__c> updateExistingDocumentChecklist = new list<Document_Checklist__c>();
        List<Document_Checklist__c> listDocumentChecklist = new List<Document_Checklist__c>();
        List<App_Constants__mdt> appConstants = [SELECT Name__c, Value__c,Description__c, DeveloperName 
                                                 FROM App_Constants__mdt 
                                                 WHERE DeveloperName LIKE 'KYC_%' WITH SYSTEM_MODE]; 

        Map<String,String> documentMastersName = new Map<String,String>();
        Map<String,String> doctypeContentTypeMap = new Map<String,String>();
        Map<String, Applicant__c> applicantMap = new Map<String, Applicant__c>();
        Map<String, Document_Master__c> dmMap = new Map<String, Document_Master__c>();
        Map<String, Document_Master__c> resultMap = new Map<String, Document_Master__c>();

        for (Applicant applicant : kycWrapper.data) {
            
            KYCData kycData = applicant.ckycResponse !=null ? applicant.ckycResponse.Response.kyc_data : applicant.biometricKycResponse.Response.kyc_data;
            applicantsId.add(applicant.applicantId);
            
            // Check for Aadhaar XML and extract documents
            if (kycData.aadhaar_xml != null && kycData.aadhaar_xml.aadhaar_docs != null) {
                for (DocInfo doc : kycData.aadhaar_xml.aadhaar_docs) {
                    docDetails.put(doc.dms_doc_id, doc.doc_type);
                }
            }
            // Check for Aadhaar XML and extract documents
            if (kycData.aadhaar_biometric != null && kycData.aadhaar_biometric.aadhaar_docs != null) {
                for (DocInfo doc : kycData.aadhaar_biometric.aadhaar_docs) {
                    docDetails.put(doc.dms_doc_id, doc.doc_type);
                }
            }

            // Check for Digilocker and extract documents
            if (kycData.digilocker != null && kycData.digilocker.digiDocs != null) {
                for (DocInfo doc : kycData.digilocker.digiDocs) {
                    docDetails.put(doc.dms_doc_id, doc.doc_type);
                }
            }
            
            // Check for ckyc details
            if (kycData.ckyc_details != null && kycData.ckyc_details.CKYCImageDetails != null) {
                for (DocInfo doc : kycData.ckyc_details.CKYCImageDetails) {
                    docDetails.put(doc.dms_doc_id, doc.doc_type);
                }
            }
        }
        
        for (App_Constants__mdt cmd : appConstants) {
            documentMastersName.put(cmd.Name__c,cmd.Value__c);
            doctypeContentTypeMap.put(cmd.Name__c,cmd.Description__c);
        }

        List<Applicant__c> listApplicants = [SELECT Id, applicant_id__c  FROM Applicant__c WHERE applicant_id__c  IN :applicantsId WITH SYSTEM_MODE];
        for (Applicant__c app : listApplicants) {
            applicantMap.put(app.applicant_id__c, app);
        }
        
        List<Document_Master__c> listDM = [SELECT Id, Document_Id__c,Document_Name__c FROM Document_Master__c WHERE Document_Id__c IN :documentMastersName.values() WITH SYSTEM_MODE];
        for (Document_Master__c dm : listDM) {
            dmMap.put(dm.Document_Id__c, dm);
        }
        // Querying existing Document Checklists for Applicants where the Document Master's Document_ID__c matches the doc_type provided in the JSON.
        List<Document_Checklist__c> listDC = [SELECT Id,Document_Master__r.Document_ID__c,Applicant__r.applicant_Id__c, DMS_Identifier__c FROM Document_Checklist__c
                                              WHERE Applicant__r.applicant_Id__c IN :applicantsId AND Document_Master__r.Document_ID__c IN :documentMastersName.values()];
        for (Document_Checklist__c dc : listDC) {
           
            if (!mapOfAppDCs.containsKey(dc.Applicant__r.applicant_Id__c)) {
                mapOfAppDCs.put(dc.Applicant__r.applicant_Id__c, new List<Document_Checklist__c>());
            }

            mapOfAppDCs.get(dc.Applicant__r.applicant_Id__c).add(dc);
        }
        
        for (App_Constants__mdt cmd : appConstants) {
            if (dmMap.containsKey(cmd.Value__c)) {
                resultMap.put(cmd.Name__c, dmMap.get(cmd.Value__c));
            }
        }
        //set care of in applicant
        List<Applicant__c> applicantList = new List<Applicant__c>();
        for (Applicant applicant : kycWrapper.data) {
            KYCData kycData = applicant.ckycResponse != null ? applicant.ckycResponse.Response.kyc_data : applicant.biometricKycResponse.Response.kyc_data;
            Applicant__c applicantRec =new Applicant__c();
            applicantRec.Id =applicantMap.get(applicant.applicantId).Id;
            Boolean updateApplicant = false;

            if ((kycData.aadhaar_xml != null && kycData.aadhaar_xml.aadhaar_docs != null) || (kycData.aadhaar_biometric != null && kycData.aadhaar_biometric.aadhaar_docs != null)) {
                List<DocInfo> docIfoList = kycData.aadhaar_xml != null ? kycData.aadhaar_xml.aadhaar_docs : kycData.aadhaar_biometric.aadhaar_docs;
                for (DocInfo doc : docIfoList) {
                    if(!String.isBlank(doc.dms_doc_id)){
                        boolean insertNewDC = true;
                        if(mapOfAppDCs.containsKey(applicant.applicantId)){                        
                            for(Document_Checklist__c dc : mapOfAppDCs.get(applicant.applicantId)){
                                if(dc.Document_Master__r.Document_ID__c == documentMastersName.get(doc.doc_type) && doc.dms_doc_id == dc.DMS_Identifier__c){
                                    updateExistingDocumentChecklist.add(updateExistingDC(dc, doc));
                                    insertNewDC = false;
                                }   
                            }
                        }
                        if(insertNewDC){
                            listDocumentChecklist.add(helperDocumentChecklistRecord(doc, resultMap, opportunity, applicantMap, applicant.applicantId, doctypeContentTypeMap));
                        }
                    }
                }
                //set care of in applicant
                if(kycData.aadhaar_biometric != null && kycData.aadhaar_biometric.care_of != null){
                   applicantRec.Care_Of__c = kycData.aadhaar_biometric.care_of ;
                   updateApplicant = true;
                }
                //if(kycData)
                /*if(kycData.aadhaar_biometric != null && kycData.aadhaar_biometric.care_of != null){
                   applicantList.add(new Applicant__c(id = applicantMap.get(applicant.applicantId).Id, Care_Of__c = kycData.aadhaar_biometric.care_of)) ;
                }*/
            }
            if (kycData.digilocker != null && kycData.digilocker.digiDocs != null) {
                for (DocInfo doc : kycData.digilocker.digiDocs) {
                    if(!String.isBlank(doc.dms_doc_id)){
                        boolean insertNewDC = true;
                        if(mapOfAppDCs.containsKey(applicant.applicantId)){                        
                            for(Document_Checklist__c dc : mapOfAppDCs.get(applicant.applicantId)){
                                if(dc.Document_Master__r.Document_ID__c == documentMastersName.get(doc.doc_type) && doc.dms_doc_id == dc.DMS_Identifier__c){
                                    updateExistingDocumentChecklist.add(updateExistingDC(dc, doc));
                                    insertNewDC = false;
                                }   
                            }
                        }
                        if(insertNewDC){
                            listDocumentChecklist.add(helperDocumentChecklistRecord(doc, resultMap, opportunity, applicantMap, applicant.applicantId, doctypeContentTypeMap));
                        }
                    }
                }
            }
            if (kycData.ckyc_details != null && kycData.ckyc_details.CKYCImageDetails != null) {
                for (DocInfo doc : kycData.ckyc_details.CKYCImageDetails) {
                    if(!String.isBlank(doc.dms_doc_id)){
                        boolean insertNewDC = true;
                        if(mapOfAppDCs.containsKey(applicant.applicantId)){                        
                            for(Document_Checklist__c dc : mapOfAppDCs.get(applicant.applicantId)){
                                if(dc.Document_Master__r.Document_ID__c == documentMastersName.get(doc.doc_type) && doc.dms_doc_id == dc.DMS_Identifier__c){
                                    updateExistingDocumentChecklist.add(updateExistingDC(dc, doc));
                                    insertNewDC = false;
                                }   
                            }
                        }
                        if(insertNewDC){
                            listDocumentChecklist.add(helperDocumentChecklistRecord(doc, resultMap, opportunity, applicantMap, applicant.applicantId, doctypeContentTypeMap));
                        }
                    }
                }
                //set KYC_Date_of_Declaration__c in applicant
                if(kycData.ckyc_details!= null && kycData.ckyc_details?.CKYCDateofDeclaration!= null){
                    applicantRec.KYC_Date_of_Declaration__c =date.valueof(kycData.ckyc_details.CKYCDateofDeclaration);
                    applicantRec.cKYC_Id__c = kycData.ckyc_details.CKYCId;
                    updateApplicant = true;
                }
            }
            if(updateApplicant){
                applicantList.add(applicantRec);
            }
        }

        // Insert records in bulk
        if (!listDocumentChecklist.isEmpty()) {
            insert as system listDocumentChecklist;
        }
        if (!updateExistingDocumentChecklist.isEmpty()) {
            update as system updateExistingDocumentChecklist;
        }
        if(!applicantList.isEmpty()){
            update as system applicantList;
        }
    }
    
    /*******************************************************************************************************
     * @description  Helper method to create Document_Checklist__c record
     * @param  doc       		    DocInfo
     * @param  resultMap      	    Map<String, Document_Master__c>
     * @param  opportunity          Opportunity
     * @param  applicantMap         Map<String, Applicant__c>
     * @param  applicantId          String
     * @param doctypeContentTypeMap Map<String,String>
    */
    private static Document_Checklist__c helperDocumentChecklistRecord(DocInfo doc, Map<String, Document_Master__c> resultMap, Opportunity opportunity, Map<String, Applicant__c> applicantMap, String applicantId, Map<String,String>doctypeContentTypeMap) {        
        
        Document_Checklist__c objDC = new Document_Checklist__c();
       
        String documentId = 'Others';
        if(resultMap.containsKey(doc.doc_type)){
           documentId = doc.doc_type;
        }
        Document_Master__c docMaster = resultMap.get(documentId);
     	objDC.Document_Name__c = docMaster.Document_Name__c;
        objDC.Document_Master__c = docMaster.Id;
        objDC.Loan__c = opportunity.Id;
        objDC.Applicant__c = applicantMap.get(applicantId).Id;
    	objDC.DMS_Identifier__c = doc.dms_doc_id;
        objDC.Content_Type__c = doctypeContentTypeMap.get(doc.doc_type); 
        
        return objDC;
    }
    
    /*******************************************************************************************************
     * @description  Helper method to Update existing Document_Checklist__c record based on DMS_Identifier__c
     * @param  dc      	    		Document_Checklist__c
     * @param  doc       		    DocInfo
    */
    private static Document_Checklist__c updateExistingDC(Document_Checklist__c dc, DocInfo doc) {        
        
    	dc.DMS_Identifier__c = doc.dms_doc_id;
        
        return dc;
    }
    
    // Wrapper Class to parse JSON

    public class KYCWrapper {
        public String applicationId;
        public List<Applicant> data;
    }

    public class Applicant {
        public String applicantId;
        public CKYCResponse ckycResponse;
        public CKYCResponse biometricKycResponse;
    }

    public class CKYCResponse {
        public Response Response;
    }

    public class Response {
        public String application_id;
        public KYCData kyc_data;
    }

    public class KYCData {
        public AadhaarXML aadhaar_xml;
        public AadhaarXML aadhaar_biometric;
        public Digilocker digilocker;
        public CkycDetails ckyc_details;
    }

    public class AadhaarXML {
        public String care_of;
        public List<DocInfo> aadhaar_docs;
    }
    
    public class Digilocker {
        public List<DocInfo> digiDocs;
    }
    
    public class CkycDetails {
        public List<DocInfo> CKYCImageDetails;
        public String CKYCDateofDeclaration;
        public String CKYCId;
    }
    
    public class DocInfo {
        public String doc_type;
        public String dms_doc_id;
    }
    
}