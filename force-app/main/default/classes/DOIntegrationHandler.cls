/**
** @author        Abdul Hussain
** @date          17/10/2023
** @description   This class is used to trigger the DOGeneration API
** Test class : DOGenerationInvocableTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain      17/10/2023     UDBTEY-3289      Initial Version
**
*/
public without sharing class DOIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    *  @description To defer the DML operation
    */
    public static void deferDML(){
        skipDML = true;
    }

    /**  
	* @description In the method implementation, this list can be typecasted to any inner class list or sObject list
	* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
	*/
	public List<Object> generateRequest(List<Object> recordList){
    
        List<Loan_Asset__c> loanAssetRecords;
        Opportunity loanApplication;
        Applicant__c applicantRecord;
        Integration_Checklist__c  intgChecklist;
        List<Related_Loan_Application__c> relatedLoanApplications;
        String qrCode;
        if (recordList.isEmpty()) {
            return null;
        } else {
           
            for (Object objParam : recordList) {
                 if (objParam instanceof List<Loan_Asset__c>) {
                    loanAssetRecords = (List<Loan_Asset__c>) objParam;
                }
                if (objParam instanceof Applicant__c) {
                    applicantRecord = (Applicant__c) objParam;
                }
                if (objParam instanceof Opportunity) {
                    loanApplication = (Opportunity) objParam;
                }
                if(objParam instanceof Integration_Checklist__c){
                    intgChecklist = (Integration_Checklist__c) objParam;
                }
                if(objParam instanceof List<Related_Loan_Application__c>){
                    relatedLoanApplications = (List<Related_Loan_Application__c>) objParam;
                }
                if(objParam instanceof String){
                    qrCode = (String) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(loanApplication,applicantRecord,loanAssetRecords,intgChecklist, qrCode, relatedLoanApplications)
        };
     }

    // For MT- 16138
    //description : Display Dealer Address instead of MMFSL Branch Address on Delivery Order (DO) Copy
    public static String formatDealerAddress(String addressText, String gstNumber) {

        if (String.isBlank(addressText)) {
            return '';
        }

        Map<String, String> addressMap = new Map<String, String>();

        for (String line : addressText.split('\n')) {
            if (String.isBlank(line)) {
                continue;
            }
            List<String> parts = line.split(':', 2);
            if (parts.size() == 2) {
                addressMap.put(parts[0].trim().toUpperCase(), parts[1].trim());
            }
        }

        List<String> formatted = new List<String>();

        App_Constants__mdt addressFormat =
        App_Constants__mdt.getInstance('Dealer_Address_Format');
        
        if(addressFormat != null && String.isNotBlank(addressFormat.Value_Long__c)){

        List<String> fields = addressFormat.Value_Long__c.split(',');
    
        for(String field : fields){
    
            field = field.trim();
    
            if(field == 'GSTIN'){
    
                if(String.isNotBlank(gstNumber)){
                    formatted.add('GSTIN No.: ' + gstNumber);
                }
    
            }else if(field == 'STATE'){
    
                String statePin = '';
    
                if(String.isNotBlank(addressMap.get('STATE'))){
                    statePin += addressMap.get('STATE');
                }
    
                if(String.isNotBlank(addressMap.get('PIN CODE'))){
    
                    if(String.isNotBlank(statePin)){
                        statePin += ' - ';
                    }
    
                    statePin += addressMap.get('PIN CODE');
                }
    
                if(String.isNotBlank(statePin)){
                    formatted.add(statePin);
                }
    
            }else{
            if(field == 'PIN CODE'){
                continue;
            }
            String value = addressMap.get(field);
        
            if(String.isNotBlank(value)){
                formatted.add(value);
            			}
        			}
            	}
        	}

        	return String.join(formatted, '\n');
            }
    
    /**
    * @description This method generated request body
    * @param  loanApplication
    * @param  applicantRecord
    * @param  loanAssetRecords
    * @param  intgChecklist
    * @param  base64QrCode
    * @return String
    */
    public String dataGenerator(Opportunity loanApplication,
                                Applicant__c applicantRecord,
                                List<Loan_Asset__c> loanAssetRecords,
                                Integration_Checklist__c  intgChecklist,
                                String base64QrCode,
                                List<Related_Loan_Application__c> relatedLoanApplications){
        
        // date to be used for DO generation                            
        DateTime currentDateTime = System.now();
        DateTime currentDate = System.today();
        String todaysDate = currentDate.format('dd/MM/yyyy');
        String todaysDateTime = currentDateTime.format('dd-MMM-yyyy hh:mm:ss.ms');

        Loan_Asset__c loanAsset = loanAssetRecords[0];
        // formatting dealer address        
        // MT-16138 starts
        String dealerAddress = '';
        if(String.isNotBlank(loanAsset.Dealer_Broker_Name__r?.Dealer_Address__c)){ //if Dealer address there then use Dealer address
            dealerAddress= formatDealerAddress(loanAsset.Dealer_Broker_Name__r.Dealer_Address__c, loanAsset.Dealer_Broker_Name__r.GST_Number__c);  
        }else{                                                                  //else use branch address
            dealerAddress = '';
            dealerAddress += String.isNotBlank(loanAsset.Dealer_Location__r.Branch__r.Branch_Flat__c) ? loanAsset.Dealer_Location__r.Branch__r.Branch_Flat__c : '';
            dealerAddress += String.isNotBlank(loanAsset.Dealer_Location__r.Branch__r.Branch_Address_Line_2__c) ?  ' ' + loanAsset.Dealer_Location__r.Branch__r.Branch_Address_Line_2__c : '';
            dealerAddress += String.isNotBlank(loanAsset.Dealer_Location__r.Branch__r.Branch_Address_Line_3__c) ?  ' ' + loanAsset.Dealer_Location__r.Branch__r.Branch_Address_Line_3__c : '';
            dealerAddress += String.isNotBlank(loanAsset.Dealer_Location__r.Branch__r.Branch_City__c) ?  ' ' + loanAsset.Dealer_Location__r.Branch__r.Branch_City__c : '';
            dealerAddress += String.isNotBlank(loanAsset.Dealer_Location__r.Branch__r.Branch_State__c) ?  ' ' + loanAsset.Dealer_Location__r.Branch__r.Branch_State__c : '';
            dealerAddress += String.isNotBlank(loanAsset.Dealer_Location__r.Branch__r.Branch_Pincode__c) ?  ' ' + loanAsset.Dealer_Location__r.Branch__r.Branch_Pincode__c : '';
            dealerAddress += ' GSTIN No.: '+ (String.isNotBlank(loanAsset.Dealer_Broker_Name__r.GST_Number__c) ?  ' ' + loanAsset.Dealer_Broker_Name__r.GST_Number__c : '');
        }
        // MT-16138 ends         
        JSONGenerator jsonObj = JSON.createGenerator(true);
        jsonObj.writeStartObject();
        jsonObj.writeStringField('reference_id',intgChecklist.Reference_ID__c);
        jsonObj.writeFieldName('template_info');
        jsonObj.writeStartObject();
        // based on Add_on_Asset_Requirement__c template id defined
        Document_Generation_Template_Constant__mdt templateId;
        if(loanAsset.Add_on_Asset_Requirement__c == 'Yes'){
            templateId = Document_Generation_Template_Constant__mdt.getInstance('DO_Template_Id');
        }else{
            templateId = Document_Generation_Template_Constant__mdt.getInstance('DO_Template_Id_Without_Funding');
        }
         
        jsonObj.writeStringField(templateId.Name__c,templateId.Value__c);

        jsonObj.writeFieldName('template_params');
        jsonObj.writeStartObject();
        jsonObj.writeStringField('date',todaysDate);
        // dealer details
        jsonObj.writeStringField('dealer_name',loanAsset.Dealer_Broker_Name__r.Name);
        jsonObj.writeStringField('dealer_code',loanAsset.Dealer_Broker_Code__c);
        jsonObj.writeStringField('dealer_address',dealerAddress);
        if(relatedLoanApplications != null && !relatedLoanApplications.isEmpty()){
            jsonObj.writeStringField('do_no',String.valueOf(relatedLoanApplications[0].DO_Number__c)); 
            jsonObj.writeStringField('contract_no',relatedLoanApplications[0].Loan_Account_Number__c); 
        } else{
            system.debug(loanApplication);
            jsonObj.writeStringField('do_no',String.valueOf(loanApplication.DO_Number__c)); 
            jsonObj.writeStringField('contract_no',loanApplication.Loan_Account_Number__c); 
        }
        jsonObj.writeStringField('application_no',loanApplication.Application_Id__c);
        // dealer location details
        jsonObj.writeStringField('dealer_location',loanAsset.Dealer_Location__r.Branch__r.Branch_State__c);
        jsonObj.writeStringField('dealer_or_broker_name',loanAsset.Dealer_Broker_Name__r.Name + ' '+ loanAsset.Dealer_Broker_Code__c + '-');
        jsonObj.writeStringField('dealer_or_broker_code',loanAsset.Dealer_Location__r.Dealer_Location_Code__c);

        String assetDescription = loanAsset.Variant__r.Variant_Name__c;
        jsonObj.writeStringField('asset_description',assetDescription);

        // Applicant details
        if(applicantRecord.Entity_Type__c == GlobalConstants.ENTITY_TYPE_INDIVIDUAL || applicantRecord.Entity_Type__c == null){
            jsonObj.writeStringField('salutation',applicantRecord.Title__c);
            jsonObj.writeStringField('applicant_first_name',applicantRecord.First_Name__c);
            if(applicantRecord?.Middle_Name__c != null && String.IsNotEmpty(applicantRecord.Middle_Name__c)){
                jsonObj.writeStringField('applicant_middle_name',applicantRecord.Middle_Name__c);
            }
            jsonObj.writeStringField('applicant_last_name',applicantRecord.Last_Name__c);
        } else{
            jsonObj.writeStringField('salutation',applicantRecord.Company_Salutation__c);
            jsonObj.writeStringField('applicant_first_name',applicantRecord.Applicant_Full_Name__c);
            jsonObj.writeStringField('applicant_last_name','N/A');
        }
        
        
        // do value
        Decimal doValue = loanApplication.Net_Disbursement_Amount__c;
        doValue = doValue.setScale(0);
        jsonObj.writeStringField('do_value',String.valueOf(doValue));
        // Invoice value in Words : 
        Decimal invoiceValue = loanAsset.Asset_Cost__c;
        invoiceValue = invoiceValue.setScale(0);
        String invoiceValueInWords = NumberToWordConversion.convertToText((Long)invoiceValue);
        jsonObj.writeStringField('do_value_in_words',invoiceValueInWords+ ' Only');

        //maker
        jsonObj.writeStringField('make',loanAsset.Variant__r.Manufacturer_Name__c != null ? loanAsset.Variant__r.Manufacturer_Name__c: '');

        // Asset cost details
        jsonObj.writeStringField('invoice_value',String.valueOf(loanAsset.Asset_Cost__c));
        // updated logic as part of MT-10340 story
        Decimal lessOtherDeduction = 0;
        if (loanApplication.Margin_Collectible__c == 'No' && loanApplication.Margin_Amount__c != null) {
            lessOtherDeduction = loanApplication.Margin_Amount__c;
        }      
        if (loanApplication.Dealer_Subvention__c != null) {
            lessOtherDeduction += loanApplication.Dealer_Subvention__c;
        }
        jsonObj.writeStringField('less_other_deduction', String.valueOf(lessOtherDeduction));
        jsonObj.writeStringField('less_ihm_deduction', loanApplication.Cash_Flow_Collectible__c == 'No'? String.valueOf(loanApplication.Total_Cash_Flow__c): '0');
        jsonObj.writeStringField('do_value_of_net_disbursement_amt',String.valueOf(doValue));

        jsonObj.writeStringField('mode_of_disbursement',loanApplication.Disbursement_Type__c);
        jsonObj.writeStringField('add_on_funding_applicability',loanAsset.Add_on_Asset_Requirement__c);
        // applicant address 
        if(applicantRecord.Addresses__r != null && applicantRecord.Addresses__r.size() > 0 ){
            Address__c applicantAddress = applicantRecord.Addresses__r[0];
            List<String> addressList = new List<String>();
            if(String.isNotBlank(applicantAddress.Address_Line_1__c)){
                addressList.add(applicantAddress.Address_Line_1__c);
            }
            if(String.isNotBlank(applicantAddress.Address_Line_2__c)){
                addressList.add(applicantAddress.Address_Line_2__c);
            }
            if(String.isNotBlank(applicantAddress.Address_Line_3__c)){
                addressList.add(applicantAddress.Address_Line_3__c);
            }
            String applicantCurrentAddress = String.join(addressList,', ');

            jsonObj.writeStringField('applicant_current_address',applicantCurrentAddress);
            jsonObj.writeStringField('city_or_village_or_location',applicantAddress.City__c +', '+applicantAddress.Related_Taluk__r.Name);
            jsonObj.writeStringField('district',applicantAddress.District__c);
            if(applicantAddress.Related_City__r.District__r.State__c == null && applicantAddress.Related_Taluk__r.District__r.State__c == null){
                throw new GenericException('State is null');
            }
            jsonObj.writeStringField('state',applicantAddress.Related_City__r.District__r.State__c != null? applicantAddress.Related_City__r.District__r.State__c: applicantAddress.Related_Taluk__r.District__r.State__c);
            jsonObj.writeStringField('pincode',applicantAddress.Zip_Code_Value__c);
        }
  
        // do generation system details
        jsonObj.writeStringField('do_generated_on',String.valueOf(todaysDateTime));
        
        Document_Generation_Template_Constant__mdt ipAddress = Document_Generation_Template_Constant__mdt.getInstance('DO_IP_Address');
        jsonObj.writeStringField(ipAddress.Name__c,ipAddress.Value__c);

        Document_Generation_Template_Constant__mdt doGeneratedBy = Document_Generation_Template_Constant__mdt.getInstance('DO_Generated_By');
        jsonObj.writeStringField(doGeneratedBy.Name__c,doGeneratedBy.value__c); 


        jsonObj.writeStringField('no_of_asset',String.valueOf(loanAssetRecords.size())); 
        // AddOn Product details
        Decimal totalAddOnInvoice = 0;
        Decimal totalAddOnFundingAmount = 0;
        
        if(loanApplication.Add_On_Products__r != null && loanApplication.Add_On_Products__r.size() > 0 
            && loanAsset.Add_on_Asset_Requirement__c == 'Yes'){
            Integer i=1;
            jsonObj.writeFieldName('add_on_loan_summary');
            jsonObj.writeStartArray();
            for(Add_On_Product__c addOnProduct : loanApplication.Add_On_Products__r){
                jsonObj.writeStartObject();
                totalAddOnInvoice = addOnProduct.Cost__c !=null ? (totalAddOnInvoice +  addOnProduct.Cost__c)  :  totalAddOnInvoice;
                totalAddOnFundingAmount = addOnProduct.Add_on_Funding_Amount__c !=null ? (totalAddOnFundingAmount +  addOnProduct.Add_on_Funding_Amount__c)  :  totalAddOnFundingAmount;
                jsonObj.writeStringField('Sr_No',String.valueOf(i));
                jsonObj.writeStringField('Description',addOnProduct.Name);
                jsonObj.writeStringField('Add_on_Invoice_Price',String.valueOf(addOnProduct.Cost__c));
                jsonObj.writeStringField('Add_on_funding_amount',String.valueOf(addOnProduct.Add_on_Funding_Amount__c));
                jsonObj.writeEndObject();
                i++;
            }
            jsonObj.writeEndArray();
            jsonObj.writeStringField('total_of_add_on_invoice_price',String.valueOf(totalAddOnInvoice));
            jsonObj.writeStringField('total_of_add_on_funding_amount',String.valueOf(totalAddOnFundingAmount));
            jsonObj.writeStringField('additional_funding',String.valueOf(totalAddOnFundingAmount));

            String additionFundingInWords = NumberToWordConversion.convertToText((Long)totalAddOnFundingAmount);
            jsonObj.writeStringField('additional_funding_in_words','Rupees '+ additionFundingInWords.trim() + ' Only');

        }
       
        jsonObj.writeStringField('branch',loanApplication.Branch__r.Name);

        // based on lead source direct marketing case message populated
        Document_Generation_Template_Constant__mdt directMarketingCase;

        // to compare the lead source type and to ge the lead source from custom metada configiration
        Document_Generation_Template_Constant__mdt businessDirectTypeCodes = Document_Generation_Template_Constant__mdt.getInstance('DO_Business_Direct_Source_Type_Codes');
        if(businessDirectTypeCodes!=null){
            List<String> businessDirectTypes= businessDirectTypeCodes.Value_Long__c?.split(',');
            if(businessDirectTypes!=null && businessDirectTypes.size() > 0 &&
                loanApplication.Lead_Source_Type__c !=null && businessDirectTypes.contains(loanApplication.Lead_Source_Type__c)){
                directMarketingCase = Document_Generation_Template_Constant__mdt.getInstance('DO_Business_Direct_Case_Msg');
            }
        }

        Document_Generation_Template_Constant__mdt directMarketingTypeCodes = Document_Generation_Template_Constant__mdt.getInstance('DO_Direct_Marketing_Source_Type_Codes');
        if(directMarketingTypeCodes!=null){
            List<String> directMarketingTypes= directMarketingTypeCodes.Value_Long__c?.split(',');
            if(directMarketingTypes!=null && directMarketingTypes.size() > 0 &&
                loanApplication.Lead_Source_Type__c !=null && directMarketingTypes.contains(loanApplication.Lead_Source_Type__c)){
                directMarketingCase = Document_Generation_Template_Constant__mdt.getInstance('DO_Direct_Marketing_Case_Msg');
            }
        }
        if(directMarketingCase!=null && directMarketingCase.Value__c != null){
            jsonObj.writeStringField(directMarketingCase.Name__c,directMarketingCase.Value__c);
        }
       
        Document_Generation_Template_Constant__mdt corporateAddress = Document_Generation_Template_Constant__mdt.getInstance('DO_Corporate_Office_Address');
        List<State_Gst__c> stateGst = [Select Id, Name, GST_Business_Address__c , GST_State_Code__c,Provision_Id__c From State_Gst__c where State_Code__c = :loanApplication.Branch__r.Branch_State_Code__c WITH SYSTEM_MODE];
        if(stateGst.size() > 0){
            jsonObj.writeStringField(corporateAddress.Name__c,stateGst[0]?.GST_Business_Address__c);
			jsonObj.writeStringField('gstin_no',stateGst[0]?.Provision_Id__c );
        }
                                    
        Document_Generation_Template_Constant__mdt cin = Document_Generation_Template_Constant__mdt.getInstance('DO_CIN');
        jsonObj.writeStringField(cin.Name__c,cin.Value__c);

        Document_Generation_Template_Constant__mdt registeredOffice = Document_Generation_Template_Constant__mdt.getInstance('DO_Registered_Address');
        jsonObj.writeStringField(registeredOffice.Name__c,registeredOffice.Value__c);
        
        Document_Generation_Template_Constant__mdt tollFreeNumber = Document_Generation_Template_Constant__mdt.getInstance('DO_Toll_Free_Number');
        jsonObj.writeStringField(tollFreeNumber.Name__c,tollFreeNumber.Value__c);

        Document_Generation_Template_Constant__mdt website = Document_Generation_Template_Constant__mdt.getInstance('DO_Website');
        jsonObj.writeStringField(website.Name__c,website.Value__c);
        jsonObj.writeStringField('qr_code', GlobalConstants.DOCUMENT_GENERATION_QR_CONTENT_TYPE+base64QrCode);
        jsonObj.writeEndObject();     

        jsonObj.writeEndObject(); 

        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }

    /**
    * @description This this used to Generate DO Document for Single Asset
    * @param applicationId
    * @param base64QrCode
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper generateDODocument(Id applicationId, String base64QrCode){
        return generateDODocument(applicationId, base64QrCode, null);
    }
    
    /**
    * @description This is used to Generate DO Document for Multi Asset if Related Loan Application Id is Present
    * @param applicationId
    * @param base64QrCode
    * @param relatedLoanApplicationId
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper generateDODocument(Id applicationId, String base64QrCode, Id relatedLoanApplicationId){
        IntegrationUtility.ResponseWrapper response;
        List<Related_Loan_Application__c> relatedLoanApplicationList;
        if(applicationId !=null){
        List<Loan_Asset__c> loanAssetRecords = Utility.getLoanAssetRecords(new Set<String>{applicationId});
        List<Opportunity> applicationList =  Utility.getLoanAndOtherAddOnRecords(new Set<String>{applicationId});
        List<Applicant__c> applicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.APPLICANT);
        if(relatedLoanApplicationId != null){
            String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
            relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
        }

        utilityInstance = new IntegrationUtility(GlobalConstants.ESIGN_PDF_GENERATION_API);
        if(skipDML){
            utilityInstance.deferDML();
        }
        // Unique Reference Id to be passed in the request
        Uuid uuId = new Uuid(); 
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
        integrationChecklist.Loan__c = applicationId;
        if(relatedLoanApplicationId != null){
            integrationChecklist.Related_Loan_Application__c = relatedLoanApplicationId;
        }
        integrationChecklist.Reference_ID__c = uuId.getValue();

        DOIntegrationHandler handler = new DOIntegrationHandler();
        utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{
                                                                            applicationList[0],
                                                                            applicantList[0],
                                                                            loanAssetRecords,
                                                                            integrationChecklist,
                                                                            relatedLoanApplicationList,
                                                                            base64QrCode
                                                            }).get(0);
        
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;
        response = utilityInstance.initiateCallout();
        System.debug(LoggingLevel.DEBUG,'response'+ response);     
        }else{
            throw new GenericException('ER0005');
        }
        return response;
    }  
    
    /**
    *  @description To perform the DML operation
    */
     public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
    }
}