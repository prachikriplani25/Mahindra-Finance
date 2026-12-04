public inherited sharing class LeegalityEsignIntegrationHandler extends IntegrationHandler{
    List<EsignService.SignerInfo> signerList;
    String file;
    Opportunity opportunityRec;
    Integration_Checklist__c intChecklist;
    Document_Checklist__c documentChecklist;

    /** 
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
	* @param recordList
    * @return json request
    */
	public List<Object> generateRequest(List<Object> recordList){
    
        if (recordList.isEmpty()) {
            return null;
        } else {
            //Added another if block for SignerInfo wrapper class instance.
            for (Object objParam : recordList) {
                if(objParam instanceof List<ESignService.SignerInfo>){
                    signerList = (List<ESignService.SignerInfo>) objParam;
                } else if (objParam instanceof Integration_Checklist__c) {
                    intChecklist = (Integration_Checklist__c) objParam;
                } else if (objParam instanceof String) {
                    file = (String) objParam;
                } else if(objParam instanceOf Document_Checklist__c){
                    documentChecklist = (Document_Checklist__c)objParam;
                } else if(objParam instanceOf Opportunity){
                    opportunityRec = (Opportunity) objParam;
                }

            }
        }
        return new List<String>{
            dataGenerator()
        };
     }
    
    /**
    * @description This method generated request body
    * @return json request
    */
    public String dataGenerator(){
        LeagalityEsignRequestWrapper leagalityEsign = new LeagalityEsignRequestWrapper(signerList, opportunityRec, file);
        leagalityEsign.fileWrapObj.name = documentChecklist.Document_Name__c;
        return JSON.serialize(leagalityEsign);
    }
    
    /**
    * @description This function is created to create request for E-Signature. We are also creating a integration checklist record against every new request made which will contain the 
    * response of E-Singature request. This method needs to be called from ESignServiceClass.
    * @author Snehil Jaiswal
    * @param applicationId 
    * @param documentChecklistRec 
    * @param signerList 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getEsign(Id applicationId, Document_Checklist__c documentChecklistRec, List<EsignService.SignerInfo> signerList){
    IntegrationUtility.ResponseWrapper response;
        String fileContent;
        if(!String.isBlank(documentChecklistRec.DMS_Identifier__c)){
            DMSGetDocumentHandler.deferDML();
            IntegrationUtility.ResponseWrapper dmsResponse = DMSGetDocumentHandler.getDMSDocument(documentChecklistRec.Id);
            DocumentViewerController.cls_NGOGetDocumentBDOResponse content = (DocumentViewerController.cls_NGOGetDocumentBDOResponse)JSON.deserialize(dmsResponse.response,DocumentViewerController.cls_NGOGetDocumentBDOResponse.class);
            // Setting the doc content in pdf variable
            if(content.NGOGetDocumentBDOResponse != null && content.NGOGetDocumentBDOResponse.docContent !=null){
                fileContent = content.NGOGetDocumentBDOResponse.docContent;
            }
        }
        else{
            throw new GenericException('DMS Identifier not exist for esign');
        }
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null, applicationId, GlobalConstants.ESIGN_LEEGALITY_INTEGRATION_MASTER);
        if(masterList.size() > 0){
            Integration_Master__c masterRecord = masterList[0];
            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ? masterRecord.Integration_Checklists__r[0]:null;
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                                                                                        Loan__c = applicationId,
                                                                                        Integration_Master__c = masterRecord.Id,
                                                                                        Is_Latest__c = true,
                                                                                        Reference_ID__c = uuId.getValue(),
            																			Document_Checklist__c =  documentChecklistRec.Id);
            IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
            Opportunity oppRec = [Select Id, Stamp_Duty__c From Opportunity Where Id =: applicationId WITH SYSTEM_MODE];
            LeegalityEsignIntegrationHandler handler = new LeegalityEsignIntegrationHandler();
            utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{signerList, 
                                                                                                        fileContent,
                                                                                                        newCheckListRecord,
                																						documentChecklistRec,
                                                                                                        oppRec
                                                                                                        }).get(0);
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            response = utilityInstance.initiateCallout();
            if(existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()){
                update as system new Integration_checklist__c( Id= existingCheckListRecord.Id, Is_Latest__c = false);
            }
            if(response!=null && response.statusCode == 200){
                EsignResponseWrapper esignResponse = EsignResponseWrapper.parse(response.response);
                if(esignResponse!=null && esignResponse.status=='success'){
                    if (esignResponse.signer_info != null && !esignResponse.signer_info.isEmpty()) {
                        
                        EsignResponseWrapper.SignerInfo signerInfo = esignResponse.signer_info[0];
                        String documentId = signerInfo.document_id;
                        newCheckListRecord.Docket_Id__c = esignResponse.docket_id;
                        newCheckListRecord.Document_Id__c = documentId ;
                        newCheckListRecord.Document_Checklist__c = documentChecklistRec.Id;
                        documentChecklistRec.eSign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
                        documentChecklistRec.eSign_Expiry_Date__c = Date.valueof(System.today()+Integer.valueof(App_Constants__mdt.getInstance('Esign_expiry_days')?.Value__c));
                        update as system newCheckListRecord;
                    } 
                }else{
                    documentChecklistRec.eSign_Status__c = GlobalConstants.ESIGN_FAILED;	
                    documentChecklistRec.Integration_Stage_Message__c = response.response;
                }
                
                Update as system documentChecklistRec;
                
                DMSGetDocumentHandler.performDML();
            }
        }
        return response;
    }
    public class LeagalityEsignRequestWrapper {
        public Decimal stampValue;
        public String seriesGroup;
        public String profileId;
        public String irn;
        public List<InviteesWrapper> invitees = new List<InviteesWrapper>();
        public FileWrapper fileWrapObj = new FileWrapper();
        public LeagalityEsignRequestWrapper(List<EsignService.SignerInfo> signerList, Opportunity opp, String file){
            profileId = App_Constants__mdt.getInstance('Leegality_Profile_Id').Value__c;
            stampValue = opp.Stamp_Duty__c;
            for(EsignService.SignerInfo applicant: signerList){
                invitees.add(new InviteesWrapper(applicant));
            }
            fileWrapObj.file = file;
            fileWrapObj.name = '';
        }
    }
    public class InviteesWrapper {
        public String phone;
        public String name;
        public String email;
        public InviteesWrapper(EsignService.SignerInfo applicant){
            name = applicant.signer_name;
            email = applicant.signer_email;
            phone = applicant.signer_mobile;
        }
    }
    
    public class FileWrapper {
        public String name;
        public String file;
        public List<FieldsWrapper> fields;
    }
    public class FieldsWrapper{
        public Boolean required;
    }
}