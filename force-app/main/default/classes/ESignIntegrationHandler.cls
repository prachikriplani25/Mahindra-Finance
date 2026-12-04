/**========================================================================================
* @description EsignIntegrationHandler class for Esign
* @date [27/04/2023]
* @author Apoorva 
* 
* Date Modified                Modified By                  Description of the update
*  04/27/2023                  Apoorva                       Created Apex Class
*  05/18/2023                  Rohit                         Modified Apex Class
===========================================================================================*/
public inherited sharing class ESignIntegrationHandler extends IntegrationHandler{
    
	// Rohit Goel : Moved all the parameters at class level.
    List<EsignService.SignerInfo> signerList;
    String file;
    Integration_Checklist__c intChecklist;
    Document_Checklist__c documentChecklist;

    /** 
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
	* @param recordList
    * @return json request
    */
	public List<Object> generateRequest(List<Object> recordList){
    
        if (recordList.isEmpty()) {return null;
        } else {
            // Rohit Goel US-1201 : Added another if block for SignerInfo wrapper class instance.
            for (Object objParam : recordList) {
                if(objParam instanceof List<ESignService.SignerInfo>){
                    signerList = (List<ESignService.SignerInfo>) objParam;
                }
                else if (objParam instanceof Integration_Checklist__c) {
                    intChecklist = (Integration_Checklist__c) objParam;
                } else if (objParam instanceof String) {
                    file = (String) objParam;
                }
                else if(objParam instanceOf Document_Checklist__c){
                    documentChecklist = (Document_Checklist__c)objParam;
                }
            }
        }
        return new List<String>{
            // Rohit Goel US-1201 : Changed the parameter for function to also include signerList which will include all the applicants data.
            // dataGenerator(signerList, file,intgChecklistRec,docId)
            dataGenerator()
        };
     }
    
    /**
    * @description This method generated request body
    * Rohit Goel US-1201 : Added another arguement in the function to take signer list information.
    * @return json request
    */
    public String dataGenerator(){
        
        JSONGenerator jsonObj = JSON.createGenerator(true);
        
        jsonObj.writeStartObject();
        jsonObj.writeFieldName('widget_configuration');
        jsonObj.writeNull();
        jsonObj.writeFieldName('signers_info');
        
        // Rohit Goel US-1201 : Adding wrapper class object into signers_info attribute.
        
        jsonObj.writeObject(signerList);
        jsonObj.writeFieldName('remarks');
        jsonObj.writeNull();
        jsonObj.writeFieldName('reference_id');
        jsonObj.writeString(intChecklist.Reference_Id__c);
        App_Constants__mdt finalRecipient = App_Constants__mdt.getInstance('Esign_Final_Copy_Recipients');
        if( finalRecipient != null && finalRecipient.Value__c != null && finalRecipient.Value__c != ''){
            jsonObj.writeFieldName('final_copy_recipients');
            jsonObj.writeString(finalRecipient.Value__c);
        }
        jsonObj.writeFieldName('expiry_date');
        Date dt = Date.valueof(System.today()+Integer.valueof(App_Constants__mdt.getInstance('Esign_expiry_days')?.Value__c));
        Datetime dateTimeValue = DateTime.newInstance(dt.year(), dt.month(), dt.day());
        String strDate = dateTimeValue.format('dd-MM-yyyy');
        jsonObj.writeString(strDate);
        jsonObj.writeFieldName('enable_email_notification');
        jsonObj.writeBoolean(false);
        jsonObj.writeFieldName('documents');
        jsonObj.writeStartArray();
        jsonObj.writeStartObject();
        jsonObj.writeFieldName('signature_sequence');
        jsonObj.writeString(App_Constants__mdt.getInstance('Esign_Signature_Sequence')?.Value__c);
        jsonObj.writeFieldName('reference_doc_id');
        jsonObj.writeString(documentChecklist.Id);
        jsonObj.writeFieldName('custom');
        jsonObj.writeStartObject();
        jsonObj.writeFieldName('application_number');
        jsonObj.writeString(documentChecklist.Loan__r.Application_Id__c);
        jsonObj.writeEndObject();
        jsonObj.writeFieldName('content_type');
        jsonObj.writeString(App_Constants__mdt.getInstance('Esign_Content_Type')?.Value__c);
        if(file != null){
            jsonObj.writeFieldName('content');
            jsonObj.writeString(file);
        }
        jsonObj.writeEndObject();
        jsonObj.writeEndArray();
        jsonObj.writeFieldName('docket_title');
        jsonObj.writeString(App_Constants__mdt.getInstance('Esign_Docket_Title')?.Value__c);
        jsonObj.writeEndObject();
        jsonObj.close();
        return jsonObj.getAsString();
    }
    
    /**
    * @description This function is created to create request for E-Signature. We are also creating a integration checklist record against every new request made which will contain the 
    * response of E-Singature request. This method needs to be called from ESignServiceClass.
    * @author Rohit Goel | 05-18-2023 
    * @param applicationId 
    * @param documentChecklistRec 
    * @param signerList 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getEsign(Id applicationId, Document_Checklist__c documentChecklistRec, List<EsignService.SignerInfo> signerList, Integer retryLimit){
        IntegrationUtility.ResponseWrapper response;
        Integer statusCode;
        String fileContent;
        Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
        // List<ContentVersion> contentVerList = Utility.getContentVersion(documentChecklistRec.Id, documentChecklistRec.Document_Name__c);
        // if(contentVerList!=null && !contentVerList.isEmpty()){
        //     fileContent = EncodingUtil.base64Encode(contentVerList[0].VersionData);
        // }else 
        if(!String.isBlank(documentChecklistRec.DMS_Identifier__c)){
            DMSGetDocumentHandler.deferDML();
            IntegrationUtility.ResponseWrapper dmsResponse = DMSGetDocumentHandler.getDMSDocument(documentChecklistRec.Id);
            statusCode = dmsResponse.statusCode;
            if(statusCode == 200){
                DocumentViewerController.cls_NGOGetDocumentBDOResponse content = (DocumentViewerController.cls_NGOGetDocumentBDOResponse)JSON.deserialize(dmsResponse.response,DocumentViewerController.cls_NGOGetDocumentBDOResponse.class);
                // Setting the doc content in pdf variable
                if(content != NULL && content.NGOGetDocumentBDOResponse != NULL && content.NGOGetDocumentBDOResponse.docContent !=null){
                    fileContent = content.NGOGetDocumentBDOResponse.docContent;
                }else{
                    throw new GenericException('ER0068', true);
                }
            } else if(retryErrorCode.contains(statusCode) && documentChecklistRec.Retry_Count__c < retryLimit){
                dmsResponse.needRetry = true;
            }
            response = dmsResponse;
        }
        else{
            throw new GenericException('DMS Identifier not exist for esign');
        }
        if(!response.needRetry){
            List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null, applicationId, GlobalConstants.ESIGN_INTEGRATION_MASTER);
            System.debug('@@@ Master' + masterList.size());
            if(masterList.size() > 0){
                Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    masterRecord.Integration_Checklists__r[0]: null;
                // Unique Reference Id to be passed in the request
                Uuid uuId = new Uuid();    
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = applicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Reference_ID__c = uuId.getValue(),
                    Document_Checklist__c =  documentChecklistRec.Id);
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                
                EsignIntegrationHandler handler = new EsignIntegrationHandler();
                utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{signerList, 
                    fileContent,
                    newCheckListRecord,
                    documentChecklistRec
                    }).get(0);
                utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                response = utilityInstance.initiateCallout();
                if(existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()){
                    update as system new Integration_checklist__c( Id= existingCheckListRecord.Id, Is_Latest__c = false);
                }
                statusCode = response!=null ? response.statusCode : statusCode;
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
                            documentChecklistRec.eSign_Expiry_Date__c = Date.valueof(System.today()+Integer.valueof(App_Constants__mdt.getInstance('Esign_expiry_days')?.Value__c)); //US 9246
                            documentChecklistRec.Docket_Id__c = esignResponse.docket_id;
                            documentChecklistRec.Document_Id__c = documentId ;
                            createEsignStatusRec(esignResponse, documentChecklistRec.Id);
                            // Rohit Added Strip in accessible method to check CRUD and throwing custom error for missing FLS
                            //SobjectAccessDecision decision1 = Security.StripInaccessible(AccessType.UPDATABLE,new List<Integration_Checklist__c>{newCheckListRecord},true);
                            //update decision1.getRecords();
                            //if(decision1.getRemovedFields().size() > 0){
                            //  throw new GenericException('Insufficient privileges to update Integration Checklist record');
                            //}
                            update as system newCheckListRecord;
                        } 
                    }else{
                        documentChecklistRec.eSign_Status__c = GlobalConstants.ESIGN_FAILED;	
                        documentChecklistRec.Integration_Stage_Message__c = response.response;
                    }
                }else{
                    documentChecklistRec.eSign_Status__c = GlobalConstants.ESIGN_FAILED;
                    documentChecklistRec.Integration_Stage_Message__c = response.response;   
                }
                
            }
        } 
        if(retryErrorCode.contains(statusCode) && documentChecklistRec.Retry_Count__c < retryLimit){
            //documentChecklistRec.eSign_Status__c = GlobalConstants.ESIGN_FAILED;
            documentChecklistRec.Retry_Count__c += 1;
            response.needRetry = true;
            documentChecklistRec.Integration_Stage_Message__c = response.response;
            documentChecklistRec.eSign_Status__c = GlobalConstants.INITIATED;
        }
        update as system documentChecklistRec;
        DMSGetDocumentHandler.performDML();
        return response;
    }

    public static void createEsignStatusRec(EsignResponseWrapper esignResponse, String documentChecklistRecId){
        Set<String> signerReferenceIdSet = new Set<String>();
        Set<String> signerApplicantIdSet = new Set<String>();
        for(EsignResponseWrapper.SignerInfo signerInfoRec : esignResponse.signer_info){
            signerReferenceIdSet.add(signerInfoRec.signer_ref_id);
            signerApplicantIdSet.add(getSignerApplicantExternalId(signerInfoRec.signer_ref_id));
        }

        // Step 1: Map signer IDs for applicants directly linked to the loan.
        Map<String,Id> signerReferenceIdWithApplicantIdMap = new Map<String,Id>();
        Set<String> resolvedSignerReferenceIds = new Set<String>();
        List<Applicant__c> applicantList = [
            SELECT Id, Applicant_Id__c, Applicant_Type__c, Loan__c
            FROM Applicant__c 
            WHERE Applicant_Id__c IN :signerApplicantIdSet 
            WITH SYSTEM_MODE
        ];
        for(Applicant__c applicant : applicantList){
            if (applicant.Loan__c != null) {
                for(String signerReferenceId : signerReferenceIdSet){
                    if(isApplicantReferenceMatch(signerReferenceId, applicant.Applicant_Id__c, applicant.Applicant_Type__c)){
                        signerReferenceIdWithApplicantIdMap.put(signerReferenceId, applicant.Id);
                        resolvedSignerReferenceIds.add(signerReferenceId);
                    }
                }
            }
        }

        // Step 2: For Non-Individual applicants, Authorised Signatories are linked to the
        // loan via Party_Relationship__c and have no direct Loan__c. Resolve them separately.
        Set<String> unresolvedSignerReferenceIds = new Set<String>(signerReferenceIdSet);
        unresolvedSignerReferenceIds.removeAll(resolvedSignerReferenceIds);
        Set<String> unresolvedSignerApplicantIds = new Set<String>();
        for(String signerReferenceId : unresolvedSignerReferenceIds){
            unresolvedSignerApplicantIds.add(getSignerApplicantExternalId(signerReferenceId));
        }
        Map<String,Id> signerReferenceIdWithPartyRelationshipIdMap = new Map<String,Id>();
        if (!unresolvedSignerApplicantIds.isEmpty()) {
            List<Party_Relationship__c> prList = [
                SELECT Id, Applicant__r.Applicant_Type__c, Related_Party__r.Id, Related_Party__r.Applicant_Id__c
                FROM Party_Relationship__c
                WHERE Related_Party__r.Applicant_Id__c IN :unresolvedSignerApplicantIds
                AND Type__c = :GlobalConstants.AUTHORISED_SIGNATORY
                AND Is_Active__c = true
                WITH SYSTEM_MODE
            ];
            for (Party_Relationship__c pr : prList) {
                for(String signerReferenceId : unresolvedSignerReferenceIds){
                    if(isAuthorisedSignatoryReferenceMatch(
                        signerReferenceId,
                        pr.Related_Party__r.Applicant_Id__c,
                        pr.Applicant__r.Applicant_Type__c,
                        pr.Id
                    )){
                        signerReferenceIdWithApplicantIdMap.put(signerReferenceId, pr.Related_Party__r.Id);
                        signerReferenceIdWithPartyRelationshipIdMap.put(signerReferenceId, pr.Id);
                    }
                }
            }
        }

        List<Signer_Status__c> signerStatusRecList = new List<Signer_Status__c>();
        for(EsignResponseWrapper.SignerInfo signerInfoRec : esignResponse.signer_info){
            if(signerReferenceIdWithApplicantIdMap.containsKey(signerInfoRec.signer_ref_id)){
                Signer_Status__c signerStatusRec = new Signer_Status__c();
                signerStatusRec.Applicant__c = signerReferenceIdWithApplicantIdMap.get(signerInfoRec.signer_ref_id);
                signerStatusRec.Document_Checklist__c = documentChecklistRecId;
                signerStatusRec.Signer_Id__c = signerInfoRec.document_id +'-'+signerInfoRec.signer_ref_id;
                signerStatusRec.Party_Relationship__c = signerReferenceIdWithPartyRelationshipIdMap.get(signerInfoRec.signer_ref_id);
                signerStatusRecList.add(signerStatusRec);
            } 
        }
        if(signerStatusRecList.size() >0 && Schema.sObjectType.Signer_Status__c.isCreateable() && Schema.sObjectType.Signer_Status__c.isUpdateable()){
            upsert as system signerStatusRecList Signer_Id__c;
        }
    }

    private static String getSignerApplicantExternalId(String signerReferenceId){
        if(String.isBlank(signerReferenceId)){
            return null;
        }
        List<String> signerRefParts = signerReferenceId.split('\\|');
        return signerRefParts.isEmpty() ? signerReferenceId : signerRefParts[0];
    }

    private static Boolean isApplicantReferenceMatch(String signerReferenceId, String applicantId, String applicantType){
        if(String.isBlank(signerReferenceId) || String.isBlank(applicantId)){
            return false;
        }
        List<String> signerRefParts = signerReferenceId.split('\\|');
        if(signerRefParts.isEmpty() || signerRefParts[0] != applicantId){
            return false;
        }
        if(signerRefParts.size() == 1){
            return true;
        }
        if(signerRefParts.size() >= 3){
            return false;
        }
        String normalizedApplicantType = String.isBlank(applicantType) ? '' : applicantType.replace(' ', '').toUpperCase();
        return signerRefParts[1] == normalizedApplicantType;
    }

    private static Boolean isAuthorisedSignatoryReferenceMatch(
        String signerReferenceId,
        String relatedPartyApplicantId,
        String parentApplicantType,
        Id partyRelationshipId
    ){
        if(String.isBlank(signerReferenceId) || String.isBlank(relatedPartyApplicantId) || partyRelationshipId == null){
            return false;
        }
        List<String> signerRefParts = signerReferenceId.split('\\|');
        if(signerRefParts.size() < 4 || signerRefParts[0] != relatedPartyApplicantId){
            return false;
        }
        String normalizedApplicantType = String.isBlank(parentApplicantType) ? '' : parentApplicantType.replace(' ', '').toUpperCase();
        String normalizedAS = GlobalConstants.AUTHORISED_SIGNATORY.replace(' ', '').toUpperCase();
        return signerRefParts[1] == normalizedApplicantType &&
               signerRefParts[2] == normalizedAS &&
               signerRefParts[3] == String.valueOf(partyRelationshipId);
    }
}