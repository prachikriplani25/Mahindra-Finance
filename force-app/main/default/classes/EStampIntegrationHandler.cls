/**
** @author        Yogesh
** @date          05/05/2023
** @description   This class is for Estamp integration
** Modification Log:
** Test class : EStampIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Yogesh           	05/05/2023      Initial Version
**
*/
public inherited sharing class EStampIntegrationHandler extends IntegrationHandler{

    /**
     * When set before calling generateRequest(), this value is used as the reference_id in the
     * eStamp API payload instead of the plain Loan_Account_Number__c.  The inner Queueable class
     * sets this to "<LoanAccountNo>_<epochMs>" when the previous Integration Checklist record
     * carries a response error code listed in the eStamp_Timestamp_Reference_Error_Codes metadata.
     */
    @TestVisible private String overrideReferenceId;

    /** 
     * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
     * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
     * @param recordList
     * @return list of object
     */
    public List<Object> generateRequest(List<Object> recordList){
        Applicant__c applicantRec;
        Integration_Checklist__c intgChecklistRec;
        Integration_Master__c intgMasterRec;
        
        // file content
		String fileContent;
       
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Applicant__c) {
                    applicantRec = (Applicant__c) objParam;
                } else if (objParam instanceof Integration_Checklist__c) {
                    intgChecklistRec = (Integration_Checklist__c) objParam;
                } else if (objParam instanceof Integration_Master__c) {
                    intgMasterRec = (Integration_Master__c) objParam;
                }else if (objParam instanceof String) {
                    fileContent =  (String)objParam;
                }
             
            }
        }
        return new List<String>{
             dataGenerator(applicantRec, intgChecklistRec, intgMasterRec, fileContent)
        };
        
    }
    /**
    * @description This method generated request body
    * @param applicant
    * @param intChecklist
    * @param intMaster
    * @param fileContent
    * @return json request
    */
    private String dataGenerator(Applicant__c applicant, Integration_Checklist__c intChecklist, Integration_Master__c intMaster, String fileContent){
        String addressType = (applicant.Entity_Type__c != GlobalConstants.NON_INDIVIDUAL || applicant.Constitution__c == GlobalConstants.SOLE_PROPRIETORSHIP) ? GlobalConstants.CURRENT_ADDRESS_TYPE : GlobalConstants.PLACE_OF_BUSINESS_ADDRESS_TYPE;
        String secondPartyName = applicant.Entity_Type__c != GlobalConstants.NON_INDIVIDUAL ? applicant.First_Name__c+' ' + (applicant?.Middle_Name__c != null ? applicant?.Middle_Name__c + ' ' : '') + applicant.Last_Name__c : applicant.Entity_Name__c.replaceAll('[^a-zA-Z0-9\\s]', ' ').left(40);
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        
        String referenceId = String.isNotBlank(overrideReferenceId)
            ? overrideReferenceId
            : applicant.Loan__r.Loan_Account_Number__c;
        jsonObj.writeStringField('reference_id', referenceId);
        
        jsonObj.writeStringField('content', fileContent);
        
        jsonObj.writeStringField('first_party_name', App_Constants__mdt.getInstance('EStamp_First_Party_Name').Value__c);
        jsonObj.writeStringField('second_party_name', secondPartyName);
        jsonObj.writeStringField('duty_payer_phone_number', App_Constants__mdt.getInstance('eStamp_Duty_Payer_Phone_Number').Value__c);
    
        // First Party Address
        Estamp_Address firstPartyAddress = new Estamp_Address();
        firstPartyAddress.street_address = App_Constants__mdt.getInstance('EStamp_First_Party_Street_Address').Value__c;
        firstPartyAddress.locality = App_Constants__mdt.getInstance('EStamp_First_Party_Locality').Value__c;
        firstPartyAddress.city = App_Constants__mdt.getInstance('EStamp_First_Party_City').Value__c;
        firstPartyAddress.state = App_Constants__mdt.getInstance('EStamp_First_Party_State').Value__c;
        firstPartyAddress.country = App_Constants__mdt.getInstance('EStamp_First_Party_Country').Value__c; 
        jsonObj.writeObjectField('first_party_address', firstPartyAddress);
    
        // Second Party address
        Estamp_Address secondPartyAddress = new Estamp_Address();
        Address__c currentAddress = null;
        String addressErrorCode = addressType == GlobalConstants.CURRENT_ADDRESS_TYPE ? 'ER0028' : 'ER0085';
        if(applicant.Addresses__r!=null){ 
            for(Address__c addrs : applicant.Addresses__r){
                if(addrs.Address_Type__c == addressType){
                    currentAddress = addrs;   
                }
            }
        }
       
        if(currentAddress == null){
               throw new GenericException(addressErrorCode, true);
        }
        // Format of integration mapping name should be "State_[State API Name from Global Picklist]"
        Integration_Mapping__mdt stateMapping = Integration_Mapping__mdt.getInstance('State_'+currentAddress.State__c);
        if(stateMapping == null){
            throw new GenericException('ER0029', true);
        }
        if(applicant.Loan__r.Sanctioned_Loan_Amount__c == null){
            throw new GenericException('ER0030', true);
        }

        // Add Customer Address Details which is second party
        //added as part of UDBTEY-10363
        
        EstampState eStampState=geteStampStateDetails(applicant.Loan__r.Stamp_Duty_State_Code__c, applicant.Loan__r.Cumulative_Stamp_Duty__c,applicant.Loan__r.Stamp_Duty__c); //applicant.Loan__r.Stamp_Duty__c added for MT-17527
        if(eStampState.eStampType == GlobalConstants.ESTAMP_TYPE_SHCIL)
        {
            if(currentAddress.Address_Line_1__c != null){
                currentAddress.Address_Line_1__c = currentAddress.Address_Line_1__c.replaceAll('[^a-zA-Z0-9,./:\\s-]', '');
                if((currentAddress.Address_Line_1__c)?.length() > 40){
                    secondPartyAddress.street_address = currentAddress.Address_Line_1__c.substring(0, 40);
                }else{
                    secondPartyAddress.street_address =currentAddress.Address_Line_1__c;
                }
            }
            if(currentAddress.Address_Line_2__c != null){
                currentAddress.Address_Line_2__c = currentAddress.Address_Line_2__c.replaceAll('[^a-zA-Z0-9,./:\\s-]', '');
                if((currentAddress.Address_Line_2__c)?.length() > 40){
                    secondPartyAddress.locality =(currentAddress.Address_Line_2__c).substring(0, 40);
                }else{
                    secondPartyAddress.locality =currentAddress.Address_Line_2__c;
                }
            }
        }else{
            secondPartyAddress.street_address =(currentAddress.Address_Line_1__c)?.replaceAll('[^a-zA-Z0-9,./:\\s-]', '');
            secondPartyAddress.locality =(currentAddress.Address_Line_2__c)?.replaceAll('[^a-zA-Z0-9,./:\\s-]', '');
        }
        secondPartyAddress.state = stateMapping.Target_Value__c ;
		secondPartyAddress.city = (currentAddress.City__c)?.replaceAll('[^a-zA-Z0-9\\s+]', '');         
        if(secondPartyAddress.city.length() > 30){
            secondPartyAddress.city = secondPartyAddress.city.replaceAll('(?i)Dist\\.?\\s*', '')?.trim(); // Remove 'Dist' substring
            if (secondPartyAddress.city.length() > 30) {
                secondPartyAddress.city = secondPartyAddress.city.substring(0, 30).trim(); // Trim to 30 characters if still too long
            }
        }
        secondPartyAddress.pincode = currentAddress.Zip_Code_Value__c; 
        secondPartyAddress.country = App_Constants__mdt.getInstance('EStamp_First_Party_Country').Value__c; 

        jsonObj.writeObjectField('second_party_address', secondPartyAddress);
        // MT-16107: stamp_amount = Cumulative_Stamp_Duty__c - cumulative surcharge;
        // surcharge is sent as a separate field for all applications.
        Decimal cumulativeStampDuty = applicant.Loan__r.Cumulative_Stamp_Duty__c;
        Decimal cumulativeSurcharge = computeCumulativeSurcharge(applicant.Loan__r.Surcharge__c,
                                                                  applicant.Loan__r.Assets_to_be_Disbursed__c);
        Decimal eStampAmount = cumulativeStampDuty != null ? cumulativeStampDuty - cumulativeSurcharge : 0;
        //jsonObj.writeStringField('stamp_amount', App_Constants__mdt.getInstance('eStamp_Stamp_Amount').Value__c);
        jsonObj.writeStringField('stamp_amount', String.valueOf(Integer.valueof(eStampAmount)));
        if (cumulativeSurcharge > 0) {
            jsonObj.writeStringField('surcharge', String.valueOf(Integer.valueof(cumulativeSurcharge)));
        }
        jsonObj.writeNumberField('consideration_amount', applicant.Loan__r.Cumulative_Sanctioned_Loan_Amount__c);
        jsonObj.writeStringField('stamp_state', eStampState.eStampVendorState ); 
        jsonObj.writeStringField('stamp_duty_paid_by', App_Constants__mdt.getInstance('eStamp_Stamp_Duty_Paid_By').Value__c);
        String document_category = eStampState.eStampVendorState == 'KA' &&  applicant.Loan__r.Cumulative_Sanctioned_Loan_Amount__c > 1000000 ? '374' : App_Constants__mdt.getInstance('eStamp_Document_Category').Value__c;
        jsonObj.writeStringField('document_category', document_category);
        jsonObj.writeStringField('document_reference_no', applicant.Loan__r.Application_Id__c);
        jsonObj.writeStringField('stamp_type', eStampState.eStampType);
        jsonObj.writeEndObject();
        fileContent = null;
        return jsonObj.getAsString();
    }
    
    /**
     * @description MT-16107: Computes the cumulative surcharge for all applications.
     *              Returns 0 when surcharge is null or zero.
     *              Mirrors the Cumulative_Stamp_Duty__c formula logic:
     *              if Assets_to_be_Disbursed__c is null/0 → Surcharge__c, else Assets_to_be_Disbursed__c * Surcharge__c
     * @param surcharge    Surcharge__c from loan application
     * @param assetsCount  Assets_to_be_Disbursed__c from loan application
     * @return             Cumulative surcharge amount (0 if surcharge is null/zero)
     **/
    @TestVisible
    private static Decimal computeCumulativeSurcharge(Decimal surcharge, Decimal assetsCount) {
        if (surcharge == null || surcharge == 0) {
            return 0;
        }
        return (assetsCount == null || assetsCount == 0) ? surcharge : assetsCount * surcharge;
    }

    /**
     * @description : This method is used to get estamped Details
     * @param applicant : eStamp Duty State Code from loan application 
     * @param stampDutyAmount : Cumulative stamp duty amount for threshold evaluation
     * @param stampDuty : Stamp Duty amount on Loan Application //MT-17527 changes
     * @return : returns EstampState wrapper
     */ 
    public static EstampState geteStampStateDetails(string eStampDutyStateCode, Decimal stampDutyAmount, Decimal stampDuty){
        EstampState eStampState =new EstampState();
        // Fetch State Master record using provided State Code
        list<State_GST__c> stateDetail=[SELECT eStamp_State__c,eStamp_Vendor_State__c,Disable_Statewise_eStamp__c  ,State_Code__c,Fallback_stamp_Type__c,Stamp_Type__c,Concessional_Amount__c,Concessional_E_Stamp_Type__c //Concessional_Amount__c,Concessional_E_Stamp_Type__c added for MT-17527
                                  FROM State_GST__c 
                                  WHERE State_Code__c =: eStampDutyStateCode WITH SYSTEM_MODE];
        // If no state configuration found, throw exception
        if(stateDetail.isEmpty()){
            throw new GenericException('State Master is not defined', true);
        }

        Decimal stateConcessAmount = stateDetail[0].Concessional_Amount__c; //MT-17527 changes
        String stateConcessStampType = stateDetail[0].Concessional_E_Stamp_Type__c; //MT-17527 changes

        // Check if the eStamp state is different from the provided state code
        // If different, fetch the configuration of the mapped eStamp State
        if(stateDetail[0].State_Code__c != stateDetail[0].eStamp_State__c ){
            stateDetail = [SELECT eStamp_State__c, eStamp_Vendor_State__c,Disable_Statewise_eStamp__c, State_Code__c,Fallback_stamp_Type__c,Stamp_Type__c,Concessional_Amount__c,Concessional_E_Stamp_Type__c //Concessional_Amount__c,Concessional_E_Stamp_Type__c added for MT-17527
                           FROM State_GST__c 
                           WHERE State_Code__c =: stateDetail[0].eStamp_State__c WITH SYSTEM_MODE];
        }
        // If still no configuration found for mapped state, throw exception
        if(stateDetail.isEmpty()){
            throw new GenericException('State Master is not defined', true);
        }
        // Set Vendor State from State Master
        eStampState.eStampVendorState=stateDetail[0].eStamp_Vendor_State__c;
        /*
         Check if:
         1. Current Stamp Type is SHCIL
         2. SHCIL service is marked as DOWN in Custom Metadata (App_Constants__mdt)
    
         If both conditions are true → use Fallback Stamp Type
         Otherwise → use default Stamp Type
        */
        eStampState.eStampVendorState = stateDetail[0].eStamp_Vendor_State__c;
        // Threshold logic: only for non-SHCIL types and states listed in the enabled-state metadata.
        // Use Set-based lookup (not String.contains) to avoid substring false-positives e.g. '2' matching '27'.
        String enabledStatesRaw = App_Constants__mdt.getInstance('eStamp_StampDuty_Threshold_State')?.Value__c;
        if (String.isNotBlank(enabledStatesRaw)) {
            Set<String> enabledStates = new Set<String>(enabledStatesRaw.replaceAll('\\s', '').split(','));
            if (enabledStates.contains(eStampDutyStateCode)) {
                String thresholdStr = App_Constants__mdt.getInstance('eStamp_Stamp_Duty_Threshold')?.Value__c;
                Decimal threshold   = String.isNotBlank(thresholdStr) ? Decimal.valueOf(thresholdStr) : 2000;
                eStampState.eStampType = (stampDutyAmount != null && stampDutyAmount <= threshold)
                    ? GlobalConstants.ESTAMP_TYPE_TRADITIONAL
                    : System.Label.Greater_than_2K_Stamp_Type;
                system.debug('eStampState.eStampType for threshold logic--->'+eStampState.eStampType);
            }
        }
        // SHCIL fallback: if SHCIL is down use the configured fallback type
        if(String.isBlank(eStampState.eStampType)){
            if (stateDetail[0].Stamp_Type__c == GlobalConstants.ESTAMP_TYPE_SHCIL
                    && App_Constants__mdt.getInstance('Is_SHCIL_Down').Value__c == 'true') {
                eStampState.eStampType = stateDetail[0].Fallback_stamp_Type__c;
                system.debug('eStampState.eStampType for fallback logic--->'+eStampState.eStampType);
            } else {
                eStampState.eStampType = stateDetail[0].Stamp_Type__c;
                system.debug('eStampState.eStampType for default logic--->'+eStampState.eStampType);
            }
        }
        // Global override: if statewise eStamp is disabled, use global metadata values
        if (stateDetail[0].Disable_Statewise_eStamp__c == true) {
            eStampState.eStampType        = App_Constants__mdt.getInstance('eStamp_Stamp_Type').Value__c;
            eStampState.eStampVendorState = App_Constants__mdt.getInstance('eStamp_Stamp_State').Value__c;
            system.debug('eStampState.eStampType for global override logic--->'+eStampState.eStampType);
        }

        //MT-17527 changes start
        if (stateConcessAmount != null && String.isNotBlank(stateConcessStampType) && stampDuty != null && stampDuty == stateConcessAmount) {
            eStampState.eStampType = stateConcessStampType;
            system.debug('eStampState.eStampType for concessional logic--->' + eStampState.eStampType);
        } //MT-17527 changes end

        system.debug('eStampState.eStampType for final logic--->'+eStampState.eStampType);
        return eStampState;
    }
    class EstampState{
        string eStampType;
        string eStampVendorState;
    }
    /**
     * @description : This method is used to get document estamped
     * @param applicationId : Loan application record id
     * @param docChecklist : Documetn which needs estamped
     * @return : returns response wrapper
     */  
    public static IntegrationUtility.ResponseWrapper geteStamp(Id applicationId, Document_Checklist__c docChecklist, Integer retryLimit, String data,Set<Integer> retryErrorCode ){
        IntegrationUtility.ResponseWrapper response;
        Boolean isRetry = false;        
        List<Applicant__c> applicantList = ApplicantService.getApplicant(applicationId,'Applicant');
        if(applicantList.size() > 0){
            Applicant__c applicant = applicantList[0];
            
        	List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(docChecklist.Id, GlobalConstants.ESTAMP_INTEGRATION_MASTER);
         	
            if(masterList.size() > 0){
                if(masterList[0].Is_Mocked_Response__c == false){
                    masterList[0].Mock_Response__c = null;
                }
                EStampProcessQueueable queueable = new EStampProcessQueueable(docChecklist, applicant, retryLimit, data, masterList[0]);
                system.enqueueJob(queueable);
            }
        }
        return response;
    }
  	
    class Estamp_Address{
        string street_address;
        string locality;
        string city;
        string state;
        string pincode;
        string country;
    }
    public static IntegrationUtility.ResponseWrapper getDMSData(Document_Checklist__c docChecklist,Integer retryLimit, Set<Integer> retryErrorCode){
        IntegrationUtility.ResponseWrapper response;
        Boolean isRetry = false;  
        if(!String.isBlank(docChecklist.DMS_Identifier__c)){   
            DMSGetDocumentHandler.deferDML();
            response = DMSGetDocumentHandler.getDMSDocument(docChecklist.Id);
            if(retryErrorCode.contains(response.statusCode) && docChecklist.Retry_Count__c <= retryLimit){
                docChecklist.Retry_Count__c += 1;
                isRetry = true;
            }
        }
        
        if(!isRetry){
            docChecklist.Retry_Count__c = 0;
        } else {
            response = new IntegrationUtility.ResponseWrapper();
            response.needRetry = true;
        } 
        Update as system docChecklist;
        DMSGetDocumentHandler.performDML();
        return response;
    }
	/**
     * @description Get data content string
     * @param dmsResponse 
     */
    public static String getDMSString(IntegrationUtility.ResponseWrapper dmsResponse){
        DocumentViewerController.cls_NGOGetDocumentBDOResponse content = (DocumentViewerController.cls_NGOGetDocumentBDOResponse)JSON.deserialize(dmsResponse.response,DocumentViewerController.cls_NGOGetDocumentBDOResponse.class);
        // Setting the doc content in pdf variable
        if(content != NULL && content.NGOGetDocumentBDOResponse != NULL && content.NGOGetDocumentBDOResponse.docContent !=null){
             return content.NGOGetDocumentBDOResponse.docContent;
        }else{
            throw new GenericException('ER0068', true);  
        }
    } 
    /**
     * @description Queueable class to handle eStamp API call in separate transaction
     */
    public class EStampProcessQueueable implements Queueable, Database.AllowsCallouts {
        private Document_Checklist__c docChecklist;
        private  Applicant__c applicant;  
        private Integer retryLimit;
        private String fileContent;
        private Integration_Master__c masterRecord;
        public EStampProcessQueueable(Document_Checklist__c docChecklist, Applicant__c applicant, Integer retryLmt, String  fileContent, Integration_Master__c masterRecord) {
            this.docChecklist = docChecklist;
            this.applicant = applicant;
            this.retryLimit = retryLmt;
            this.fileContent = fileContent;
            this.masterRecord = masterRecord;
            system.debug('2 Size--->'+Limits.getHeapSize());
        }
        
        public void execute(QueueableContext context) {
            try {
                Boolean isRetry = false;    
                IntegrationUtility.ResponseWrapper response;
                Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
                List<ContentVersion> contentVers = Utility.getContentVersion(docChecklist.Id, docChecklist.Document_Name__c);
                system.debug('5 Size--->'+Limits.getHeapSize());
                    // Unique Reference Id to be passed in the request
                    Uuid uuId = new Uuid();    
                    Integration_Checklist__c oldCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ? masterRecord.Integration_Checklists__r[0] : null;
                    
                    Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Applicant__c = applicant.Id,
                                                                                            Loan__c = applicant.Loan__c,
                                                                                            Integration_Master__c = masterRecord.Id,
                                                                                            Is_Latest__c = true,
                                                                                            Reference_ID__c = uuId.getValue(),
                                                                                            Document_Checklist__c =  docChecklist.Id);
                    
                    IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);

                    eStampIntegrationHandler handler = new eStampIntegrationHandler();

                    // When the previous checklist carried a response error code that mandates a unique
                    // reference_id on retry, append an epoch-ms timestamp to the loan account number.
                    if (oldCheckListRecord != null && String.isNotBlank(oldCheckListRecord.Response_Error_Code__c)) {
                        String retryCodesRaw = App_Constants__mdt.getInstance('eStamp_Timestamp_Reference_Error_Codes')?.Value__c;
                        if (String.isNotBlank(retryCodesRaw)) {
                            Set<String> timestampErrorCodes = new Set<String>(retryCodesRaw.toUpperCase().replaceAll('\\s', '').split(','));
                            if (timestampErrorCodes.contains(oldCheckListRecord.Response_Error_Code__c.toUpperCase())) {
                                handler.overrideReferenceId = applicant.Loan__r.Loan_Account_Number__c
                                    + '_' + Datetime.now().format('ddMMyyyyHHmmss');
                            }
                        }
                    }

                    utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{ fileContent, 
                                                                                            masterRecord, 
                                                                                            newCheckListRecord, 
                                                                                            applicant}).get(0);
                    utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                    response = utilityInstance.initiateCallout();
                    utilityInstance = null;
                    //system.debug(LoggingLevel.DEBUG,'response---'+response);
                    /*Below code has been written to convert the base64 content of the file to the actual PDF file and save
                    as content document link related to Integration Checklist Object
                    */
                    if(response != null){
                        Opportunity loanTobeupdated = new Opportunity(Id = applicant.Loan__c);
                        Boolean shouldUpdateChecklist = false;
                        if(retryErrorCode.contains(response.statusCode) && docChecklist.Retry_Count__c <= retryLimit){
                            docChecklist.Retry_Count__c += 1;
                            isRetry = true;
                        } else {
                            fileContent = null;
                        }
                        if(!isRetry){
                            EStampResponseWrapper stampResponse = EStampResponseWrapper.parse(response.response);
                            response.response = null;
                            // Memory-optimized: Extract fields individually without full deserialization
                            String status = stampResponse.status;
                            String content = null;
                            String message = null;
                            String responseErrorCode = null;
                            
                            if('success'.equals(status)) {
                                content = stampResponse.content;
                                stampResponse.content = null;
                            } else {
                                message = stampResponse.message;
                                // Capture response error code (e.g. SH-145) for storage and future retry logic
                                responseErrorCode = stampResponse.error_code;
                            } 
                            
                            
                            if(String.isNotBlank(status) && status == 'success' && String.isNotBlank(content)){
                                //response = new IntegrationUtility.ResponseWrapper();
                                
                                response.response = null;
                                if (String.isNotBlank(stampResponse.reference_id)) {
                                    newCheckListRecord.Reference_ID__c = stampResponse.reference_id;
                                    shouldUpdateChecklist = true;
                                }
                                if(stampResponse != null && stampResponse.stamp_paper_number != null && !stampResponse.stamp_paper_number.isEmpty()) {
                                    // Get the Opportunity (Loan__c is the relationship to Opportunity)
                                    loanTobeupdated.Stamp_Paper_Number__c = stampResponse.stamp_paper_number[0][0];
                                }
                                if( contentVers != null && !contentVers.isEMpty()){
                                    Utility.createFileVersion(content,contentVers[0]);
                                }
                                else{
                                    Utility.createContentVersion(content, docChecklist.Document_Name__c, docChecklist.Document_Name__c+'.pdf', docChecklist.Id);
                                }
                                docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_ADD_TO_DMS;
                                docChecklist.Retry_Count__c = 0;
                                
                                // Clear content immediately after use
                                content = null;
                            }else{
                                docChecklist.eStamp_Status__c = GlobalConstants.ESTAMP_FAILED;
                                docChecklist.Integration_Stage_Message__c = message;
                                // Persist response error code on the Integration Checklist for future retry evaluation
                                if (String.isNotBlank(responseErrorCode)) {
                                    newCheckListRecord.Response_Error_Code__c = responseErrorCode;
                                    shouldUpdateChecklist = true;
                                }
                            }
                            
                            // Clear all variables to help GC
                            status = null;
                            content = null;
                            message = null;
                            responseErrorCode = null;
                        }
                        Update as system docChecklist;
                        Update as system loanTobeupdated;
                        // Persist updates on the new checklist record when response values are captured.
                        if (shouldUpdateChecklist) {
                            update as system newCheckListRecord;
                        }
                        if(oldCheckListRecord != null){
                            oldCheckListRecord.Is_Latest__c = false;
                            update as system oldCheckListRecord;
                        }
                        DMSGetDocumentHandler.performDML();
                        if(isRetry){
                            EStampProcessQueueable queueable = new EStampProcessQueueable(docChecklist, applicant, retryLimit, fileContent, masterRecord);
                            system.enqueueJob(queueable);
                        } else {
                            if(docChecklist.eStamp_Status__c == GlobalConstants.ESTAMP_FAILED){
                                docChecklist = null;
                            }
                            DocumentFinalizer finalizer = new DocumentFinalizer(applicant.Loan__c, GlobalConstants.ACTION_INITIATE_ESTAMP, docChecklist) ;
                            System.attachFinalizer(finalizer); 
                        }
                       
                    }
                
            } catch (Exception ex) {
                // Handle error and update record
                Document_Checklist__c docChecklist1 = new Document_Checklist__c(
                    Id = docChecklist.Id,
                    eStamp_Status__c = GlobalConstants.ESTAMP_FAILED,
                    Integration_Stage_Message__c = 'eStamp Error: ' + ex.getMessage()
                );
                update as system docChecklist1;
                DocumentFinalizer finalizer = new DocumentFinalizer(applicant.Loan__c, GlobalConstants.ACTION_INITIATE_ESTAMP, null) ;
                System.attachFinalizer(finalizer); 
            }
        }
    }

}