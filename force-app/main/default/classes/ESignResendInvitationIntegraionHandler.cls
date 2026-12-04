/**========================================================================================
* @description ESignResendInvitationIntegraionHandler class for Esign ResendInvitaion Api
* @date [09/04/2024]
* @author Bhavesh Sharma 
* 
* Date Modified                Modified By                  Description of the update
*  09/04/2024                  Bhavesh Sharma               Created Apex Class
===========================================================================================*/
public with sharing class ESignResendInvitationIntegraionHandler extends IntegrationHandler{

    EsignResponseWrapper.SignerInfo signer;
    String docketId;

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
            // Rohit Goel US-1201 : Added another if block for SignerInfo wrapper class instance.
            for (Object objParam : recordList) {
                if (objParam instanceof EsignResponseWrapper.SignerInfo) {
                    signer = (EsignResponseWrapper.SignerInfo) objParam;
                }else if(objParam instanceof String){
                    docketId = (String) objParam;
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
    * @return json request
    */
    public String dataGenerator(){
        Uuid uuId = new Uuid();    
        JSONGenerator jsonObj = JSON.createGenerator(true);
        
        jsonObj.writeStartObject();
        jsonObj.writeFieldName('document_id');
        jsonObj.writeString(signer.document_id);
        jsonObj.writeFieldName('docket_id');
        jsonObj.writeString(docketId);
        jsonObj.writeFieldName('stakeholder_id');
        jsonObj.writeString(signer.signer_id);
        jsonObj.writeFieldName('reference_id');
        jsonObj.writeString(uuId.getValue());
        jsonObj.writeEndObject();
        jsonObj.close();
        return jsonObj.getAsString();
    }
    
    /**
    * @description This function is created to create request for E-Signature. We are also creating a integration checklist record against every new request made which will contain the 
    * response of E-Singature request. This method needs to be called from ESignRestServiceClass.
    * @param applicationId 
    * @param documentId 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static List<IntegrationUtility.ResponseWrapper> getEsignResendInvitation(Id applicationId, Id documentId){
        List<IntegrationUtility.ResponseWrapper> responses = new List<IntegrationUtility.ResponseWrapper>();
        Integration_Checklist__c esignChecklist = IntegrationService.getLatestIntegrationChecklist(documentId, GlobalConstants.ESIGN_INTEGRATION_MASTER); 
        List<Document_Checklist__c> checklist = [Select Id, Esign_Status__c From Document_Checklist__c Where id = :documentId WITH SYSTEM_MODE];
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null, applicationId, GlobalConstants.ESIGN_RESEND_INVITATION_INTEGRATION_MASTER);
        EsignResponseWrapper esignResponse = (EsignResponseWrapper)JSON.deserialize(esignChecklist.Response__c, EsignResponseWrapper.class);
        List<Applicant__c> selectedApplicant = ApplicantService.getApplicantsForResendEsign(checklist[0].Id);
        System.debug('@@@ Master' + masterList.size());
        if(!selectedApplicant.isEmpty() && masterList.size() > 0 && esignChecklist != null && checklist[0].Esign_Status__c == GlobalConstants.ESIGN_IN_PROGRESS){
            Set<String> applicantIdSet = new Set<String>();
            for(Applicant__c applicantRec: selectedApplicant){
                applicantIdSet.add(applicantRec.Applicant_Id__c);
            }
            Integration_Master__c masterRecord = masterList[0];
            
            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                masterRecord.Integration_Checklists__r[0]: 
            null;
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();
            for(EsignResponseWrapper.SignerInfo  signer : esignResponse.signer_info){
                if(applicantIdSet.contains(signer.signer_ref_id)){
                    Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                                                                                            Loan__c = applicationId,
                                                                                            Integration_Master__c = masterRecord.Id,
                                                                                            Is_Latest__c = true,
                                                                                            Reference_ID__c = uuId.getValue(),
                                                                                            Document_Checklist__c =  checklist[0].Id);
                    ESignResendInvitationIntegraionHandler handler = new ESignResendInvitationIntegraionHandler();
                    IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                    utilityInstance.deferDML();
                    utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{signer,
                        esignResponse.docket_id
                        }).get(0);
                    utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                    responses.add(utilityInstance.initiateCallout());
                }
            }
            
            
            
            if(existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()){
                update as system new Integration_checklist__c( Id= existingCheckListRecord.Id, Is_Latest__c = false);
            }
        }
        return responses;
    }
}