/**========================================================================================
* @author : DMSAddIntegrationHandler
* @description The handler class for DMS Api integration
* Created Date: [24/04/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  04/24/2023                  Apoorva                      Created Test Class
===========================================================================================*/
public inherited sharing class DMSAddIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false; 
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Skip DML
    * @author Bhavesh | 07-19-2023 
    **/
    public static void deferDML(){
        skipDML = true;
    }
   
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    * This method will return request which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList){
        Integration_Checklist__c intgChecklistRec;
        Integration_Master__c intgMasterRec;
        Document_Checklist__c docCheckList; 
        Blob file;
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Blob) {
                    file = (Blob) objParam;
                }
                else if (objParam instanceof Document_Checklist__c) {
                    docCheckList = (Document_Checklist__c) objParam;
                }
            }
        }
         return new List<Object>{
           dataGenerator(file, docCheckList)
        };
    }
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data if the minimal required inputs for that interface are already added into parameter
    * This method will return request data which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param file 
    * @param docCheckList 
    * @return String 
    **/
    public String dataGenerator(Blob file, Document_Checklist__c docCheckList){
        AddDocumentBDO wrapper = new AddDocumentBDO();
        wrapper.cabinetName = App_Constants__mdt.getInstance('DMS_cabinetName').Value__c;
        wrapper.folderIndex = docCheckList.Document_Master__r.Folder_Index__c;
        wrapper.documentName = docCheckList.Document_Name__c;
        wrapper.volumeId = App_Constants__mdt.getInstance('DMS_volumeId').Value__c;
        wrapper.accessType = App_Constants__mdt.getInstance('DMS_accessType').Value__c;
        String documentType = GlobalConstants.CONTENT_TYPE_EXTENSION_MAP.containskey(docCheckList.Content_Type__c) ? GlobalConstants.CONTENT_TYPE_EXTENSION_MAP.get(docCheckList.Content_Type__c) : 'pdf';
        wrapper.createdByAppName = documentType;
        wrapper.enableLog = App_Constants__mdt.getInstance('DMS_enableLog').Value__c;
        wrapper.FTSFlag = App_Constants__mdt.getInstance('DMS_FTSFlag').Value__c;
        wrapper.userName = App_Constants__mdt.getInstance('DMS_userName').Value__c;
        wrapper.userPassword = App_Constants__mdt.getInstance('DMS_userPassword').Value__c;
        wrapper.locale = App_Constants__mdt.getInstance('DMS_locale').Value__c;
        wrapper.comment = docCheckList.Remarks__c;
        
        AddDocDataDefCriteriaDataBDO criteriaData1 = new AddDocDataDefCriteriaDataBDO();
        criteriaData1.indexId = docCheckList.Document_Master__r.Application_No_Index__c;
        criteriaData1.indexType = App_Constants__mdt.getInstance('DMS_indexType').Value__c;
        criteriaData1.indexValue = docCheckList.Loan__r.Application_Id__c;
        
        AddDocDataDefCriteriaDataBDO criteriaData2 = new AddDocDataDefCriteriaDataBDO();
        criteriaData2.indexId = docCheckList.Document_Master__r.Lead_Id_Index__c;
        criteriaData2.indexType = App_Constants__mdt.getInstance('DMS_indexType').Value__c;
        criteriaData2.indexValue = docCheckList.Loan__r.Lead_Id__c;
        
        AddDocDataDefCriteriaDataBDO criteriaData3 = new AddDocDataDefCriteriaDataBDO();
        criteriaData3.indexId = docCheckList.Document_Master__r.Doc_Type_Index__c;
        criteriaData3.indexType = App_Constants__mdt.getInstance('DMS_indexType').Value__c;
        criteriaData3.indexValue = docCheckList.Document_Master__r.Document_Sub_Category__c;
        
        AddDocDataDefCriteriaDataBDO criteriaData4 = new AddDocDataDefCriteriaDataBDO();
        criteriaData4.indexId = docCheckList.Document_Master__r.Lan_No_Index__c;
        criteriaData4.indexType = App_Constants__mdt.getInstance('DMS_indexType').Value__c;
        criteriaData4.indexValue = docCheckList.Loan__r.Loan_Account_Number__c;
        
        AddDocDataDefCriterionBDO criterion = new AddDocDataDefCriterionBDO();
        criterion.dataDefIndex = docCheckList.Document_Master__r.Data_Def_Index__c;
        criterion.dataDefName =docCheckList.Document_Master__r.Data_Def_Name__c;
        criterion.NGOAddDocDataDefCriteriaDataBDO = new List<AddDocDataDefCriteriaDataBDO>();
        criterion.NGOAddDocDataDefCriteriaDataBDO.add(criteriaData1);
        criterion.NGOAddDocDataDefCriteriaDataBDO.add(criteriaData2);
        criterion.NGOAddDocDataDefCriteriaDataBDO.add(criteriaData3);
        criterion.NGOAddDocDataDefCriteriaDataBDO.add(criteriaData4);
        
        wrapper.NGOAddDocDataDefCriterionBDO  = criterion;
        DMSAddRequest jsonRequest = new DMSAddRequest();
        jsonRequest.NGOAddDocumentBDO = wrapper;
        
         String body = '';
        String documentMetadata = '';
        if(String.isBlank(docCheckList.Content_Type__c)){
            throw new GenericException('Content-Type is required');
        }
        if(file != null){     
           jsonRequest.file = (String)EncodingUtil.base64Encode(file);
        }
        return JSON.serialize(jsonRequest);
    }

    /**
    * @description To add document to DMS
    * @author Rohit Goel | 07-19-2023 
    * @param parentId Primary Applicant Id
    * @param file Blob pdf Document for the api details
    * @param documentCheckList documentchecklist instance needs to 
     *          provide with documentname, loanapplcationId/ApplicantId,document master details
    * @param comment  Remarks for the api details
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper addDMSDocument(Id parentId, Blob file, 
                                                                    Document_Checklist__c documentCheckList, 
                                                                    String comment){
       IntegrationUtility.ResponseWrapper response;
       List<Document_Checklist__c> checkList = DocumentService.getDocumentChecklist(documentCheckList.Loan__c, documentCheckList.Checklist_ID__c);  
       Document_Checklist__c detailsDocumentChecklist = !checkList.isEmpty() ? checkList[0]: documentCheckList;                                                             
       detailsDocumentChecklist.Content_Type__c = documentCheckList.Content_Type__c;
       detailsDocumentChecklist.Document_Name__c = documentCheckList.Document_Name__c;
       Id loanId = parentId.getSobjectType() == Opportunity.SobjectType? parentId:  null;
       Id applicantId = parentId.getSobjectType() == Applicant__c.SobjectType? parentId:  null;
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.DMS_ADD_INTEGRATION_MASTER);
        if(masterList.size() > 0){
            Integration_Master__c masterRecord = masterList[0];
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Applicant__c = applicantId,
                                                                                       Loan__c = loanId,
                                                                                       Integration_Master__c = masterRecord.Id,
                                                                                       Is_Latest__c = true,
                                                                                       Reference_ID__c = uuId.getValue(),
                                                                                       Document_Checklist__c =  documentCheckList.Id);
            IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);

            DMSAddIntegrationHandler handler = new DMSAddIntegrationHandler();         
            detailsDocumentChecklist.Remarks__c = comment;
            utilityInstance.requestInstance.request = ((String)handler.generateRequest(new List<Object>{file, detailsDocumentChecklist}).get(0)); 
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            
            // Override content type as per the form builder
            if(skipDML){
                utilityInstance.deferDML();
            }
            response = utilityInstance.initiateCallout();
            
            /*Below code has been written to convert the base64 content of the file to the actual PDF file and save
            * as content document link related to Integration Checklist Object
            */
            List<Document_Checklist__c> docCheckList = new List<Document_Checklist__c>();
            if(response!=null && response.statusCode == 200){
                DMSAddDocumentResponseWrapper dmsResponse = DMSAddDocumentResponseWrapper.parse(response.response);
                System.debug(dmsResponse);
                if(dmsResponse!=null && dmsResponse.NGOAddDocumentResponseBDO != null && dmsResponse.NGOAddDocumentResponseBDO.status=='0'){
                    System.debug('IN DMS');
                    detailsDocumentChecklist.DMS_Identifier__c = dmsResponse.NGOAddDocumentResponseBDO.NGOGetDocListDocDataBDO.documentIndex;
                	response.isSuccess = true;
                }  
            }
            docCheckList.add(detailsDocumentChecklist); 
            System.debug(detailsDocumentChecklist);
            UPSERT as system detailsDocumentChecklist;
        }
        return response;
    }

    /**
    * @description o add Document to DMS
    * @author Rohit Goel | 07-19-2023 
    * @param docChecklistRec 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper addDocumentToDMS(Document_Checklist__c docChecklistRec){
        Id conDocumentId;
        // Get related content document
        List<ContentDocumentLink> contDocLinkList = [SELECT Id,ContentDocumentId 
                                                    FROM ContentDocumentLink 
                                                    WHERE LinkedEntityId = :docChecklistRec.Id
                                                    AND ContentDocument.Title =:docChecklistRec.Document_Name__c WITH SYSTEM_MODE
                                                    LIMIT 1];
        if(contDocLinkList!=null && !contDocLinkList.isEmpty()){
            conDocumentId = contDocLinkList[0].ContentDocumentId;
        }                                              
        else{
            throw new GenericException('Document not found for the document checklist '+docChecklistRec.Id);
        }
        // Get latest contentversion
        
        List<ContentVersion> contentVersionList = [SELECT Id,VersionData,Title,
                                                          PathOnClient
                                                   FROM ContentVersion
                                                   WHERE ContentDocumentId =:conDocumentId
                                                   AND isLatest=true WITH SYSTEM_MODE LIMIT 1
                                                  ];
         System.debug('SVK addDocumentToDMS contentVersionList : '+contentVersionList);
        return DMSAddIntegrationHandler.addDMSDocument(docChecklistRec.Loan__c, contentVersionList[0].VersionData, docChecklistRec,
                                                docChecklistRec.Stage__c);
    }
    
     /**
    * @description o add Document to DMS
    * @author Rohit Goel | 07-19-2023 
    * @param docChecklistRec 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper addDocumentToDMS(Document_Checklist__c docChecklistRec, Id contentVersionId){
        
        List<ContentVersion> contentVersionList = [SELECT Id,VersionData,Title,
                                                          PathOnClient
                                                   FROM ContentVersion
                                                   WHERE Id =:contentVersionId
                                                   AND isLatest=true WITH SYSTEM_MODE LIMIT 1
                                                  ];
        return DMSAddIntegrationHandler.addDMSDocument(docChecklistRec.Loan__c, contentVersionList[0].VersionData, docChecklistRec,
                                                docChecklistRec.Stage__c);
    }
    /**
    * @description Perform DML
    * @author Rohit Goel | 07-19-2023 
    **/
    public static void performDML(){
        if(utilityInstance != null){
            utilityInstance.save();
        }
    }
    
    public class DMSAddRequest{
        public AddDocumentBDO NGOAddDocumentBDO;
        public string file;
    }
    /**
     * @description: This is dms add request wrapper
     */ 
    public class AddDocumentBDO{
        public string cabinetName;
        public string folderIndex;
        public string documentName;
        public string volumeId;
        public string accessType;
        public string createdByAppName;
        public string FTSFlag;
        public string enableLog;
        public string userName;
        public string userPassword;
        public string comment;
        public string locale;
        public AddDocDataDefCriterionBDO  NGOAddDocDataDefCriterionBDO;
    }
    
    public class AddDocDataDefCriterionBDO{
        public string dataDefIndex;
        public string dataDefName;
        public List<AddDocDataDefCriteriaDataBDO> NGOAddDocDataDefCriteriaDataBDO;
    }
    
    public class AddDocDataDefCriteriaDataBDO{
        public string indexId;
        public string indexType;
        public string indexValue;  
    }
}