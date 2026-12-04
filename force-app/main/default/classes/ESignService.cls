/**
 * @description       : This class is created to define multiple methods to call generic E-Sign methods. We are creating all signer information here and passing to EsignIntegrationHandlerClass
 * @author            : Rohit Goel
 * @last modified on  : 05-18-2023
 * @last modified by  : Rohit Goel
**/
public with sharing class ESignService {
	public static String vendor;
    /**
    * @description To send the document for eSign to all applicants
    * @param loanApplicationId 
    * @param documentChecklistRec
    * @param triggerEsignNotification
    * @return response wrapper
    **/
    public static IntegrationUtility.ResponseWrapper signApplicants(Id loanApplicationId , Document_Checklist__c documentChecklistRec, boolean triggerEsignNotification, Integer retryLimit){
        IntegrationUtility.ResponseWrapper response;
        List<Applicant__c> applicantList;
        // Created a location mapping for 3 applicants to put their signature at specific location on document.
        Map<Integer, String> roletoFieldMapping;
                                                                                
        List<String> relationTypes = (App_Constants__mdt.getInstance('Relation_Types').Value__c)?.split(',');
        List<String> manufacturerCodes = (App_Constants__mdt.getInstance('Manufacturer_Code_For_Esign').Value__c)?.split(',');
        
        /*Getting Related to Value from Document Master. 
         * If Related to = Applicant, then Applicant related to Document Checklist will be considered for e-sign.
         * If Related to = Loan Application, then all Applicants related to Loan Application will be considered for e-sign. 
		*/
        String documentMasterRelatedTo = documentChecklistRec.Document_Master__r.Related_To__c;
        Boolean checkForNonIndividual = false;
        if(String.isNotBlank(documentMasterRelatedTo)
           && documentMasterRelatedTo == GlobalConstants.APPLICANT 
           && String.isNotBlank(documentChecklistRec.Applicant__c)){
            applicantList = ApplicantService.getApplicantsByIdForSelectiveEsign(documentChecklistRec.Applicant__c);
            roletoFieldMapping = new Map<Integer, String>{ 1 => 'X1st_Appearance_'};
           
        }else{
            checkForNonIndividual = true;
            applicantList = ApplicantService.getApplicants(loanApplicationId, relationTypes);
            roletoFieldMapping = new Map<Integer, String>{ 1 => 'X1st_Appearance_' , 
            											   2 => 'X2nd_Appearance_', 
            											   3 => 'X3rd_Appearance_',
            											   4 => 'X4th_Appearance_',
            											   5 => 'X5th_Appearance_',
            											   6 => 'X6th_Appearance_',
            											   7 => 'X7th_Appearance_',
            											   8 => 'X8th_Appearance_',
            											   9 => 'X9th_Appearance_'};
        }
        
        /*/MT-17839: Optional customer page selection for the Combined Document.
        Map<String, String> applicantPages = new Map<String, String>();
        App_Constants__mdt pageSelectionEnabled = App_Constants__mdt.getInstance('Combined_Esign_Page_Selection_Enabled');
        if(pageSelectionEnabled?.Value__c == 'true' && documentChecklistRec.Document_Master__r.Document_Name__c == 'Combined Document'){
            String applicantPage = App_Constants__mdt.getInstance('Combined_Esign_Applicant_Page')?.Value__c;
            String secondPersonPage = App_Constants__mdt.getInstance('Combined_Esign_Second_Person_Page')?.Value__c;
            String thirdPersonPage = App_Constants__mdt.getInstance('Combined_Esign_Third_Person_Page')?.Value__c;
            if(String.isNotBlank(applicantPage) && String.isNotBlank(secondPersonPage) && String.isNotBlank(thirdPersonPage)){
                applicantPages.put(GlobalConstants.APPLICANT, applicantPage);
                applicantPages.put(GlobalConstants.CO_APPLICANT, secondPersonPage);
                applicantPages.put(GlobalConstants.GUARANTOR, secondPersonPage);
                for(Applicant__c app : applicantList){
                    if(app.Applicant_Type__c == GlobalConstants.CO_APPLICANT){
                        applicantPages.put(GlobalConstants.GUARANTOR, thirdPersonPage);
                        break;
                    }
                }
            }
        }
        //MT-17839: Optional customer page selection for the Combined Document.*/
        List<SignerWrapper> wrapper = new List<SignerWrapper>();
        Integer i = 1;
        // Collect Non-Individual applicant IDs so their Authorised Signatories can be added as signers
        Set<Id> nonIndividualApplicantIds = new Set<Id>();
        for(Applicant__c app : applicantList){
            Boolean isSoleProprietor = app.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP || app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR;
            if(checkForNonIndividual && app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL  && !isSoleProprietor){
                nonIndividualApplicantIds.add(app.Id);
                continue;
            }
            SignerWrapper sw = new SignerWrapper();
            sw.name = app.Applicant_Full_Name__c;
            sw.referenceId = getSignerReferenceId(app.Applicant_Id__c, app.Applicant_Type__c, null);
            sw.phone = app.Mobile_Number__c;   
            sw.isAuthorizedSignatory = false;
            //sw.pageNumber = applicantPages.get(app.Applicant_Type__c); //MT-17839
            if(!manufacturerCodes.contains(app.Loan__r.Loan_Asset__r.Variant__r.Manufacturer_Code__c) && 
               !String.isBlank(app.Email_Id__c)){
                sw.email = app.Email_Id__c;
            }
            String posKey = roletoFieldMapping.containsKey(i) ? roletoFieldMapping.get(i) : roletoFieldMapping.get(roletoFieldMapping.size());
            sw.x1 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'x1').Value__c);
            sw.x2 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'x2').Value__c);
            sw.y1 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'y1').Value__c);
            sw.y2 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'y2').Value__c);
            sw.remarks = null;
            sw.eSignType = app.Loan__r.eSignature_Type__c;
            wrapper.add(sw);
            i++;
        }
        // For each Non-Individual applicant, add their active Authorised Signatories as eSign parties
        if(!nonIndividualApplicantIds.isEmpty()){
            for(Party_Relationship__c pr : ApplicantService.getAuthorisedSignatories(nonIndividualApplicantIds)){
                Applicant__c asApplicant = pr.Related_Party__r;
                SignerWrapper sw = new SignerWrapper();
                sw.name = asApplicant.Applicant_Full_Name__c;
                sw.referenceId = getSignerReferenceId(
                    asApplicant.Applicant_Id__c,
                    pr.Applicant__r.Applicant_Type__c,
                    pr.Id
                );
                sw.phone = asApplicant.Mobile_Number__c;
                if(!manufacturerCodes.contains(pr.Applicant__r.Loan__r.Loan_Asset__r.Variant__r.Manufacturer_Code__c) && 
                   !String.isBlank(asApplicant.Email_Id__c)){
                    sw.email = asApplicant.Email_Id__c;
                }
                sw.isAuthorizedSignatory = true;
                String posKey = roletoFieldMapping.containsKey(i) ? roletoFieldMapping.get(i) : roletoFieldMapping.get(roletoFieldMapping.size());
                sw.x1 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'x1').Value__c);
                sw.x2 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'x2').Value__c);
                sw.y1 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'y1').Value__c);
                sw.y2 = Integer.valueOf(App_Constants__mdt.getInstance(posKey+'y2').Value__c);
                sw.remarks = null;
                sw.eSignType = pr.Applicant__r.Loan__r.eSignature_Type__c;
                wrapper.add(sw);
                i++;
            }
        }
        List<SignerInfo> allSignerInfo = prepareSigneeData(wrapper, documentChecklistRec.Id, triggerEsignNotification);
        allSignerInfo.add(getHsmSignerInfo(loanApplicationId, documentChecklistRec));
        System.debug(LoggingLevel.INFO, 'no Email *** ' + allSignerInfo);
        vendor = vendor == null ? App_Constants__mdt.getInstance('esign_vendor').Value__c : vendor;
        response = vendor == GlobalConstants.LEEGALITY_VENDOR ? LeegalityEsignIntegrationHandler.getEsign(loanApplicationId,documentChecklistRec,allSignerInfo) : EsignIntegrationHandler.getEsign(loanApplicationId,documentChecklistRec,allSignerInfo, retryLimit);
        return response;
        
    }

    /**
    * @description Build a unique signer reference id per signing context.
    * Applicant can sign in multiple capacities (Applicant/Co-Applicant/Guarantor)
    * and as Authorised Signatory; this token keeps those contexts distinct.
    */
    public static String getSignerReferenceId(String signerApplicantId, String applicantType, Id partyRelationshipId){
        List<String> referenceParts = new List<String>{signerApplicantId};
        if(String.isNotBlank(applicantType)){
            referenceParts.add(applicantType.replace(' ', '').toUpperCase());
        }
        if(partyRelationshipId != null){
            referenceParts.add(GlobalConstants.AUTHORISED_SIGNATORY.replace(' ', '').toUpperCase());
            referenceParts.add(String.valueOf(partyRelationshipId));
        }
        return String.join(referenceParts, '|');
    }
    
    /**
    * @description To send the document for eSign to Mahindra Rep
    * @param loanApplicationId 
    * @param documentChecklistRec
    * @return signerinfo
    **/
    public static SignerInfo getHsmSignerInfo(Id loanApplicationId, Document_Checklist__c documentChecklistRec){
        SignerWrapper sw = new SignerWrapper();
        Uuid uuId = new Uuid();
        sw.phone = App_Constants__mdt.getInstance('Executive_Phone').Value__c;  
        sw.email =  App_Constants__mdt.getInstance('Executive_Email').Value__c; 
        sw.referenceId = uuId.getValue();
        sw.name = App_Constants__mdt.getInstance('Executive_Name').Value__c;
        sw.x1 = Integer.valueOf(App_Constants__mdt.getInstance('Executive_x1').Value__c);
        sw.x2 = Integer.valueOf(App_Constants__mdt.getInstance('Executive_x2').Value__c);
        sw.remarks = App_Constants__mdt.getInstance('Executive_Remarks').Value__c;
        sw.signature_type = App_Constants__mdt.getInstance('Esign_HSM_Signature_Type').Value__c;
        sw.cloudsign_user_id = App_Constants__mdt.getInstance('Esign_HSM_User_Id').Value__c;
        SignerInfo signerInfo = prepareSigneeData(new List<SignerWrapper>{sw},documentChecklistRec.Id, true)[0];
		return signerInfo;
    }
    
    /**
    * @description Function is created to prepare JSON for all the signees under a loan application which will be be sent request for E-Signature
    * @author Rohit Goel | 05-17-2023 
    * @param signerWrapperList 
    * @param documentChecklistId
    * @param triggerEsignNotification
    * @return List<SignerInfo> 
    **/
    public static List<SignerInfo> prepareSigneeData(List<SignerWrapper> signerWrapperList, Id documentChecklistId, boolean triggerEsignNotification){
       
    	
        List<SignerInfo> signerList = new List<SignerInfo>();
        Integer i =1;
        for(SignerWrapper sw : signerWrapperList){
            SignerInfo s = new SignerInfo();
            s.trigger_esign_request = triggerEsignNotification; //Specifying whether to Trigger notification or Not
            if(String.isBlank(sw.email) ){
                // email is blank then trigger_esign_request_invitation should be mobile
                // If we dont set trigger_esign_request_invitation then both email and mobile notification is sent
                s.trigger_esign_request_invitation = App_Constants__mdt.getInstance('Esign_Trigger_Esign_Request_Invitation').Value__c;
            }
            s.signer_remarks = sw.remarks;
            s.signer_ref_id = sw.referenceId; // RG : Its a external ID, Auto Number
            Appearance appearance = new Appearance();
            appearance.x1 = sw.x1;
            appearance.x2 = sw.x2;
            appearance.y1 = sw.y1 != null ? sw.y1 : Integer.valueOf(App_Constants__mdt.getInstance('Esign_Appearance_y1').Value__c);
            appearance.y2 = sw.y2 != null ? sw.y2 : Integer.valueOf(App_Constants__mdt.getInstance('Esign_Appearance_y2').Value__c);
            Signer_position signerPosition = new Signer_position();
            signerPosition.appearance = new List<Appearance>{appearance};
            s.signer_position = signerPosition;
            s.signer_name = sw.name;  
            s.signer_mobile = sw.phone;      
            s.captureSignerImage = App_Constants__mdt.getInstance('Esign_Capture_Signer_Image').Value__c;
            s.signer_email = sw.email ;
            s.signature_type = sw.signature_type == 'CloudSign' ? sw.signature_type : App_Constants__mdt.getInstance('Esign_Signature_Type').Value__c;
            s.sequence = String.valueOf(i) ;
            s.page_number = App_Constants__mdt.getInstance('Esign_Page_Number').Value__c;//s.page_number = String.isNotBlank(sw.pageNumber) ? sw.pageNumber : App_Constants__mdt.getInstance('Esign_Page_Number').Value__c; //MT-17839
            s.esignType =  sw.eSignType;
            s.document_to_be_signed = documentChecklistId;   
            s.accessType = null;
            if(sw.isAuthorizedSignatory == true){
                s.signer_validation_inputs = new Signer_Validation_Inputs();
                s.signer_validation_inputs.name_as_per_aadhaar = sw.name;
            }
            if(sw.signature_type == 'HSM' && String.isNotBlank(sw.hsmUserId) ){
                s.hsmUserId = sw.hsmUserId;
            } else if(sw.signature_type == 'CloudSign' && String.isNotBlank(sw.cloudsign_user_id) ){
                s.cloudsign_user_id = sw.cloudsign_user_id;
            }
            signerList.add(s);
            i++;
        }
        return signerList;
    }
    
    /** 
    * @description This is signer wrapper
    */
    public class SignerWrapper{
        String name;
        String email;
        String phone;
        String referenceId;
        Integer x1; // Signature Coordinates
        Integer x2; // Signature Coordinates
        Integer y1; // Signature Coordinates — row-based vertical position
        Integer y2; // Signature Coordinates — row-based vertical position
        String remarks;
        String signature_type;
        String hsmUserId;
        String eSignType;
        String cloudsign_user_id;
        Boolean isAuthorizedSignatory;
        //String pageNumber; //MT-17839: Internal override for the existing page_number request field.
    }
    /** 
    * @description This is signer info
    */
    public class SignerInfo{
        public Boolean trigger_esign_request;
        public String trigger_esign_request_invitation;
        public String signer_remarks;
        public String signer_ref_id;
        public Signer_position signer_position;
        public String signer_name;	
        public String signer_mobile;	
        public String captureSignerImage;
        public String signer_email;	
        public String signature_type;
        public String sequence;	
        public String page_number;	
        public String esignType;	
        public String document_to_be_signed;
        public String accessType;
        public String hsmUserId;
        public String cloudsign_user_id;
        public Signer_Validation_Inputs signer_validation_inputs;
	}
    /**
    * @description wrapper Signer Position
    */
	public class Signer_Validation_Inputs {
        public String name_as_per_aadhaar;
    }
    /**
    * @description wrapper Signer Position
    */
	public class Signer_position {
        public Appearance[] appearance;
    }
    /**
    * @description wrapper Appearance
    */
	public class Appearance {
         /*property for holding appearance parameters*/
        public Integer y2;	
         /*property for holding appearance parameters*/
        public Integer y1;	
         /*property for holding appearance parameters*/
        public Integer x2;
         /*property for holding appearance parameters*/	
        public Integer x1;	
    }
}