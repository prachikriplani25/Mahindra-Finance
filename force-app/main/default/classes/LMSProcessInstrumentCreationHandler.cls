/**
** @author        Krishna Chandra Talluri
** @date          07/03/2024
** @description   LMSProcessInstrumentCreationHandler
** Modification Log:
** Test class : LMSProcessInstrumentCreationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               				Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri             07/03/2024   UDBTEY-462      Initial Version
** Abdul Hussain                       22/05/2024   UDBTEY-11541    updated the logic for UPI ACH mode
** Nagarro                             04/09/2026   -               Added accountName character validation (Individual vs Non Individual)
**
*/
public without sharing class LMSProcessInstrumentCreationHandler extends IntegrationHandler{
    Id loanApplicationId; // Stores the loan application Id
    String uuidValue; // Stores the reference number 
    Opportunity opp; // Stores the Opportunity instance
    Repayment_Detail__c rd;
    Banking_Detail__c bankDetails;
    List<Document_Checklist__c> pdcDetails;
    private static boolean skipDML = false;
	public static List< Sobject> updateRecords = new List < Sobject > ();
    private static IntegrationUtility utilityInstance;
    public static List<IntegrationUtility> utilityInstanceList =new List<IntegrationUtility>();
    //This is used to assign related loan application id and check if this is called for related loan application
    Id relatedLoanApplicationId;
    List<Related_Loan_Application__c> relatedLoanApplicationList;
    /**
    * @description This is the constructor of the class
    * @author Krishna | 13-03-2024 
    * @param loanApplication 
    **/
    public LMSProcessInstrumentCreationHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }

    /**
    * @description This is the constructor of the class to capture Loan Application ID and Related Loan Application ID
    * @author Deepesh Bansal | 16-01-2026 
    * @param loanApplication 
    * @param relatedLoanApplicationId 
    **/
    public LMSProcessInstrumentCreationHandler(Id loanApplication, Id relatedLoanApplicationId) {
        this.loanApplicationId = loanApplication;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
    }
  
    /**
    * @description Skip DML
    * @author Krishna Chandra Talluri | 24-01-2025
    **/
    public static void deferDML(){
        skipDML = true;
    }
    /**
    * @description Perform DML
    * @author Krishna Chandra Talluri | 27-01-2025
    **/
    public static void performDML(){
        if(!utilityInstanceList.isEmpty()){
            for(IntegrationUtility utility :utilityInstanceList){
                utility.save();
        }
        }
        if(updateRecords!=null){
            upsert as system updateRecords;
        }
    }
    /**
    * @description Method to generate request
    * @author Krishna | 13-03-2024 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList) {
        return new List<String> ();
    }

    /**
    * @description Main method where all the mapping is done
    * @author Krishna | 13-03-2024 
    * @return String 
    **/
    public String dataGenerator(){
        RequestHeader requestHeader = new RequestHeader();
        Opportunity loanApplication = getOpportunityInfo();
        UserDetail userDetail =new UserDetail();
        InstrumentCreationRequestWrapper req=new InstrumentCreationRequestWrapper();
        req.requestHeader = requestHeader;
        req.requestHeader.userDetail =userDetail;
        req.requestHeader.tenantId =Integer.valueOf(LMS_Mappings__mdt.getInstance('TenantId').Value__c);
        req.requestHeader.userDetail.userCode =LMS_Mappings__mdt.getInstance('Username').Value__c;
        req.requestHeader.userDetail.branchId =LMS_Mappings__mdt.getInstance('BranchId').Value__c;
        req.makerAuthorFlag =getMetadataValue('Maker_AuthorFlag');
        // This is added as a part of MT-14284 for passing the details based on Related Loan Application.
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            req.loanAccountNumber = relatedLoanApplicationList[0].Loan_Account_Number__c;
        } else{
            req.loanAccountNumber = loanApplication.Application_Number__c;
        }
        req.requestChannel = getMetadataValue('BRANCH');
        // to get the repayment details
        req.repaymentModeDetails = getRepaymentModeDetailsWrapper(loanApplication.Id);
        String reqStr =JSON.serialize(req);
        return reqStr;
    }
    

    /**
    * @description Method to get Repayment mode detail
    * @author Krishna | 13-03-2024 
    * @param applicationId 
    * @return List<RepaymentModeDetail> 
    **/
    private List<RepaymentModeDetail> getRepaymentModeDetailsWrapper(Id applicationId) {
        List<RepaymentModeDetail> repaymentModeDetailList  = new List<RepaymentModeDetail>();
        RepaymentModeDetail repaymentDetail = new  RepaymentModeDetail();

        // to get repayment details
        repaymentDetail = getRepaymentDetails(false);

        String repaymentMode = getMetadataValue(getOpportunityInfo()?.Repayment_Mode__c);
       
        if(repaymentMode == GlobalConstants.REPAYMENT_MODE_PDC){
            repaymentDetail.pdcDetails = getInstrumentDetailPDC();
        }// added to skip mandated details incase of CASH mode 
        else if(repaymentMode == GlobalConstants.REPAYMENT_MODE_NACH){ 
            repaymentDetail.mandateDetail = getMandateDetails();
        }

        // to get repayment details node for SPDC
        //repaymentModeDetailList.add(getRepaymentDetails(true));
        repaymentModeDetailList.add(repaymentDetail);

        return repaymentModeDetailList;
    }

     /**
    * @description Method to get Repayment mode detail
    * @author Krishna | 13-03-2024 
    * @param applicationId 
    * @return List<RepaymentModeDetail> 
    **/
    private RepaymentModeDetail getRepaymentDetails(Boolean isSPDC) {
        RepaymentModeDetail repaymentModeDetail  = new RepaymentModeDetail();
        Repayment_Detail__c repaymentRec =getRepaymentDetailInfo();
        RepaymentModeDetail repaymentDetail = new  RepaymentModeDetail();
        if(opp.Repayment_Account_From__c!= null){
            bankDetails = getBankingDetails(opp.Repayment_Account_From__c);
        }
        else{
            Applicant__c appRec =getPrimaryApplicantRec();
            bankDetails =appRec.Id!= null ? getBankingDetails(appRec.Id) : null;
        }
        String repaymentMode = getMetadataValue(getOpportunityInfo()?.Repayment_Mode__c);
        repaymentDetail.instrumentRefId= repaymentRec.Name.split('-')[1];
        repaymentDetail.repaymentMode = repaymentMode == GlobalConstants.REPAYMENT_MODE_CASH ? 
                                        getMetadataValue('Instrument_CASH_RepaymentMode')  : 
                                        ( repaymentMode == GlobalConstants.REPAYMENT_MODE_PDC ? getMetadataValue('Instrument_PDC_RepaymentMode') 
                                        : getMetadataValue('Instrument_RepaymentMode') );
        // repaymentDetail.mandateMode =getMetadataValue('Mandate_Mode');
        if(bankDetails?.Mode_for_ACH_Mandate__c ==  GlobalConstants.SCANNED_NACH){
            repaymentDetail.mandateMode = getMetadataValue('Mandate_Mode');
            repaymentDetail.repaymentMode = bankDetails?.Bank_Branch_Master__r?.Direct_Debit__c == true ? getMetadataValue('Instrument_DD_RepaymentMode') : repaymentDetail.repaymentMode;
        }
        else if(bankDetails?.Mode_for_ACH_Mandate__c == GlobalConstants.ENACH || bankDetails?.Mode_for_ACH_Mandate__c == GlobalConstants.EMANDATE ) {
            repaymentDetail.mandateMode =getMetadataValue('ENACH_Mandate_Mode');
            if(bankDetails.ENach_Authentication_Mode__c != GlobalConstants.UPI_AUTHENTICATION_MODE){
                repaymentDetail.mandateSourceReferenceId = bankDetails.UMRN_Number__c;
            }
            else{
                repaymentDetail.mandateSourceReferenceId = bankDetails.CP_Mandate_Reference_Number__c ;
            }
        }else if(bankDetails?.Mode_for_ACH_Mandate__c == GlobalConstants.UPI) { // added as part of UDBTEY-11541
            repaymentDetail.mandateMode =getMetadataValue('UPI_Mandate_Mode');
            repaymentDetail.upiId = bankDetails.VPAID__c;
            repaymentDetail.mandateSourceReferenceId = bankDetails.CP_Mandate_Reference_Number__c ;
        }

        repaymentDetail.bpTypeCode =getMetadataValue('Customer').toUppercase();
        repaymentDetail.bpCode =getMetadataValue('Customer').toUppercase();
        if(getOpportunityInfo().Repayment_Account_From__r?.Applicant_Type__c ==GlobalConstants.CO_APPLICANT){
            repaymentDetail.partyTypeCode =getMetadataValue(GlobalConstants.CO_APPLICANT); 
            // This is added as a part of MT-14284 for storing the details based on Related Loan Application.
            if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                repaymentDetail.partyCustomerReferenceNo=relatedLoanApplicationList[0].Co_Applicant_LMS_CIF_Number__c;
            } else{
                repaymentDetail.partyCustomerReferenceNo=getOpportunityInfo().Repayment_Account_From__r.LMS_CIF_Number__c;
            }
        }
        else{
            repaymentDetail.partyTypeCode =getMetadataValue('Applicant'); 
        	repaymentDetail.partyCustomerReferenceNo='';
        }
        repaymentDetail.contributionTowardsCode = getOpportunityInfo()?.Repayment_Mode__c == GlobalConstants.REPAYMENT_MODE_CASH ? getMetadataValue('Quarterly_paymentFrequency') : getMetadataValue('Bi_Monthly_paymentFrequency');
        repaymentDetail.contributionPercentage =Integer.valueOf(getMetadataValue('Repayment_Contribution'));
        date intlmntDate =repaymentRec.First_EMI_Date__c;
        DateTime convertedDateTime = DateTime.newInstanceGMT(intlmntDate.year(), intlmntDate.month(), intlmntDate.day());
        String formattedDate = convertedDateTime.format('dd/MM/yyyy');
        repaymentDetail.effectiveDate =formattedDate;//repaymentRec.First_Installment_Month__c.format('dd/MM/yyyy');
        //date intlmntEndDate =repaymentRec.Installment_End_Date__c;
        DateTime convertedInstlmntEndDate = DateTime.newInstanceGMT(repaymentRec.First_Installment_Month__c.addMonths(120), Time.newInstance(0,0,0,0));
        String formattedExpiryDate = convertedInstlmntEndDate.format('dd/MM/yyyy');
        repaymentDetail.expiryDate =formattedExpiryDate;

        Document_Checklist__c docChecklistRec;
        if(bankDetails?.Mode_for_ACH_Mandate__c ==  GlobalConstants.SCANNED_NACH){
            docChecklistRec = getACHDocumentChecklistRec();
        }else if(repaymentMode == GlobalConstants.REPAYMENT_MODE_PDC){
            docChecklistRec = getPDCDocumentChecklistRec();
        }
        repaymentDetail.attachmentReferenceId = docChecklistRec != null ? docChecklistRec.ECM_Identifier__c : null;
        CommonPdcMandateDetail comPDCMandateDetail = new CommonPdcMandateDetail();
        // added to skip the comPDCMandate details incase of CASH mode
        if(bankDetails!=null && repaymentMode != GlobalConstants.REPAYMENT_MODE_CASH){
            comPDCMandateDetail.ifscCode =bankDetails.IFSC_Code__c;
            comPDCMandateDetail.bankIdentificationCode ='';
            comPDCMandateDetail.bankBranchId =null;
            /* MT-19476 changes start - 02nd December 2026*/
            comPDCMandateDetail.bankBranchCode = bankDetails.Bank_Branch_Master__r?.Branch_Code__c; 
            /* MT-19476 changes end */
			comPDCMandateDetail.instrumentPurpose =  isSPDC ?  getMetadataValue('Instrument_SPDC_Purpose') : getMetadataValue('Instrument_Purpose');
            comPDCMandateDetail.accountTypeCode = getMetadataValue(bankDetails.Account_Type__c) !=null ?  getMetadataValue(bankDetails.Account_Type__c) : 'SavingAccount';
            comPDCMandateDetail.accountNumber =bankDetails.Account_Number__c;
            // Use Penny Drop verified name (Name_as_per_Bank__c) when account verification (penny drop) succeeded and a name was returned;
            // fall back to the manually entered account holder name if penny drop failed or returned no name.
            comPDCMandateDetail.accountName = (bankDetails.Account_Verification_Tool_Status__c == GlobalConstants.SUCCESS && String.isNotBlank(bankDetails.Name_as_per_Bank__c))
                ? bankDetails.Name_as_per_Bank__c
                : bankDetails.Account_Holders_Name__c;
            // validateAccountName(comPDCMandateDetail.accountName, bankDetails.Applicant__r?.Entity_Type__c); // Siddhartha, 4th September 2026
            // Commented by Siddhartha, 4th September 2026 - switched from throwing on invalid characters to
            // stripping/replacing them with a space before sending to Finnone (LMS), per actual requirement.
            comPDCMandateDetail.accountName = sanitizeAccountName(comPDCMandateDetail.accountName, bankDetails.Applicant__r?.Entity_Type__c); // Edited by Siddhartha, 4th September 2026
            if(repaymentMode == GlobalConstants.REPAYMENT_MODE_PDC || isSPDC ){
                comPDCMandateDetail.custodianCode =  opp.Branch__r?.Custodian_Code__c != null ? opp.Branch__r?.Custodian_Code__c : getMetadataValue('Default_Custodian_Type'); 
            }else{
                comPDCMandateDetail.custodianCode =  bankDetails.Custodian_Code__c;
            }
        }
        else{
            comPDCMandateDetail =null;
        }     
        repaymentDetail.commonPdcMandateDetail =  comPDCMandateDetail;
        
        return repaymentDetail;
    }
    

    /**
    * @description Method to create instrument in LMS
    * @author Krishna | 13-03-2024 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public IntegrationUtility.ResponseWrapper createInstrumentInLMS() {
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // RG : Added a common variable to store error message.
        String message = '';
        //List<Sobject> updateRecords = new List<Sobject> ();
        try {
            try {
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_CREATE_INSTRUMENT_API, relatedLoanApplicationId)[0];
            } catch (Exception e) {
                throw new GenericException(getMetadataValue('Master_Error'), true);
            }
            if (masterRecord != null) {
                //Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size()> 0 ?
                    masterRecord.Integration_Checklists__r[0] :
                null;
                if(relatedLoanApplicationId != null){
                    String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                    relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                }
                // We will pass same to unique identifier in the request
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Related_Loan_Application__c = relatedLoanApplicationId,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                System.debug(LoggingLevel.INFO,'#### request ' + reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                utilityInstance = new IntegrationUtility();
                if(skipDML){
                    utilityInstance.deferDML();
                }
                //List<Sobject> updateRecords = new List<Sobject>();
                response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null) {
                    Integration_checklist__c existingCkRec = new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                    if(!skipDML){
                        update as System existingCkRec;
                    }
                    else{
                        updateRecords.add(existingCkRec);
                    }
                }
                Map<String, String> customerDet = new Map<String, String> ();
                Map<String, Object> result;
                String collateralNumber;
                System.debug(LoggingLevel.INFO,'@@@  response ' + response);
                if (response != null && response.response != null) {
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response.response);
                    System.debug(LoggingLevel.INFO,'Status Code ' + response.statusCode);
                    result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);
                    if (response.statusCode == 200) {
                        
                        message = (String) result.get('responseString');
                        // This contains the error message which might occur in instruments
                        String responseCode = (String) result.get('responseCode'); 
                        System.debug(LoggingLevel.INFO,'responseCode ' + responseCode);
                        
                        if(!String.isBlank(responseCode) && responseCode == 'error'){
                            errorMessage = 'Create Instrument API has failed with status code as ' + response.statusCode + ' and error is ' + message;
                            Integration_Checklist__c newchecklist =reqWrapper.checklistRecord;
                            newchecklist.Status__c ='Failed';
                            newchecklist.Error_Description__c =errorMessage;
                            newchecklist.Id =reqWrapper.checklistRecord.Id;
                            newchecklist.Loan__c =loanApplicationId;
                            updateRecords.add(newchecklist);
                            //updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                            if(relatedLoanApplicationId != null){
                                updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_ERROR));
                            } else{
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Create Instrument API error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                            }
                            //throw new GenericException(errorMessage);
                        }
                        System.debug(LoggingLevel.Info, 'Success Message -- < ' + message);
                        if(!String.isBlank(responseCode) && responseCode == 'success'){
                            if(relatedLoanApplicationId != null){
                                updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL));
                            } else{
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Create Instrument API successful', Retry_Count__c = 0, Retry_LMS_Integration__c = false));
                            }
                        }
                        
                    } else {
                        Integration_Checklist__c newchecklist =reqWrapper.checklistRecord;
                        newchecklist.Status__c ='Failed';
                        newchecklist.Error_Description__c =errorMessage;
                        newchecklist.Id =reqWrapper.checklistRecord.Id;
                        newCheckList.Related_Loan_Application__c = relatedLoanApplicationId;
                        newchecklist.Loan__c =loanApplicationId;
                        updateRecords.add(newchecklist);
                        //updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                        if(relatedLoanApplicationId != null){
                            updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_ERROR));
                        } else{
                            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Create Instrument API error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                        }
                        System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                        //throw new GenericException(errorMessage);
                    }
                } 
                utilityInstanceList.add(utilityInstance);
            }
        } catch (Exception e) {
            if(updateRecords.isEmpty()){
                if(relatedLoanApplicationId != null){
                    updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_ERROR));
                }
            }
            Log.error(e, Log.SeverityType.High);
        } finally {
            Log.saveLogs();
            if (updateRecords.size()> 0 && !skipDML) {
                //System.debug('updateRecords ' + JSON.serialize(updateRecords));
                update as system updateRecords;
            }
        }
        return response;
    }
    
    @InvocableMethod(label='Create Instrument API' 
                     description='We are making external callout to Create Instruments' category='Notifications')
    /**
    * @description Invocable method
    * @author Krishna | 13-03-2024 
    * @param applicationsList 
    * @return List<String> 
    **/
    public static List<String> createInstrumentReceipts(List<Opportunity> applicationsList){
        List<String> resStringList =new List<String>();
        LMSProcessInstrumentCreationHandler.deferDML();
        for(Opportunity opp :applicationsList){
            String responseMessage='';
            IntegrationUtility.ResponseWrapper response;
            LMSProcessInstrumentCreationHandler ci =new LMSProcessInstrumentCreationHandler(opp.Id);
            response =ci.createInstrumentInLMS();
            responseMessage=String.valueOf(response.statusCode);
            resStringList.add(responseMessage);
        }
        LMSProcessInstrumentCreationHandler.performDML();
        return resStringList;
    }
    
    /**
    * @description Created this function to return metadata value on the basis of instance value passed.
    * @author Krishna Chandra | 11/03/2024
    * @param instanceName 
    * @return String 
    **/
    private String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
    
    /**
    * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
    * @author Krishna Chandra | 11-03-2024 
    * @return Opportunity 
    **/
    private Opportunity getOpportunityInfo() {
        if (opp == null) {
            try {
                opp = [SELECT Id, Retry_Count__c, Name, Branch__r.Branch_Code__c,Branch__r.Custodian_Code__c, Requested_Loan_Amount__c, Branch__r.Name, 
                       Tenure__c, EMI_Start_Date__c, Repayment_Mode__c,
                       MMFSL_Executive_Name__c, Application_Number__c, TA_Ref_No__c, DO_Number__c, 
                       DO_Issuance_Date__c, Secondary_Lead_Source_Code_Name__c,Sanctioned_Loan_Amount__c,
                       Offer_EMI__c, BE_Code__c,Sector__c,Repayment_Account_From__r.Applicant_Type__c,
                       Repayment_Account_From__r.LMS_CIF_Number__c
                       from Opportunity
                       where Id =: loanApplicationId WITH SYSTEM_MODE];
            } catch (QueryException e) {throw new GenericException('ER0018', true);} // throwing generic exception with error code.
        }
        return opp;
    }
    /**
    * @description This method is created to fetch repayment detail information
    * @author Krishna Chandra | 11-03-2024 
    * @return Repayment_Detail__c 
    **/
    private Repayment_Detail__c getRepaymentDetailInfo() {
        if (rd == null) {
            try {
                rd = [SELECT id, Due_Day__c,Name, Installment_Mode__c, Installment_Type__c, Interest_Charge_Type__c, 
                      Installment_Based_On__c, Rate__c, First_Installment_Month__c, Repayment_Frequency__c, Tenure_in_months__c,
                      Finance_Amount__c, Installment_End_Date__c, Cap_Amount__c, First_EMI_Date__c   
                      from Repayment_Detail__c where Loan_Application__c =: loanApplicationId
                      WITH SYSTEM_MODE order by lastmodifieddate desc limit 1 ];
            } catch (QueryException e) {throw new GenericException('ER0020', true);}// throwing generic exception with error code.
        }
        return rd;
    }
    
    /**
    * @description Method to get document checklist details
    * @author Krishna | 13-03-2024 
    * @return Document_Checklist__c 
    **/
    private Document_Checklist__c getACHDocumentChecklistRec(){
        Document_Checklist__c docChecklistRec;
        List<Document_Checklist__c> docChecklistList =[SELECT Id,createdDate, Applicant__c, Applicant__r.Name, Applicant__r.First_Name__c, Applicant__r.Last_Name__c,
                                                       Document_Name__c, Deferred__c, Document_Received_Date__c, ECM_Identifier__c, Remarks__c, Deferred_Till_Date__c,
                                                       Deferral_Reason__c, Document_Master__r.Document_Name__c,Document_Master__r.Document_ID_for_data__c,Loan__r.DO_Issuance_Date__c
                                                       from Document_Checklist__c where Loan__c =: loanApplicationId AND Document_Master__r.Document_Name__c IN('ACH Form') WITH SYSTEM_MODE ORDER By CreatedDate DESC LIMIT 1];
        if(docChecklistList!=null && !docChecklistList.isempty()){
            docChecklistRec =docChecklistList[0];
        }
        return docChecklistRec;
    }
    /**
    * @description Method to get applicant details
    * @author Krishna | 13-03-2024 
    * @return Applicant__c 
    **/
    private Applicant__c getPrimaryApplicantRec(){
        Applicant__c appRec;
        List<Applicant__c> applicantRecList =[Select Id,Applicant_Type__c From Applicant__c Where Loan__c =:loanApplicationId and Applicant_Type__c='Applicant' WITH SYSTEM_MODE];
        if(applicantRecList!=null && !applicantRecList.isempty()){
            appRec=applicantRecList[0];
        }
        return appRec;
    }
    /**
    * @description Method to get banking details
    * @author Krishna | 13-03-2024 
    * @param applicantId 
    * @return Banking_Detail__c 
    **/
    private Banking_Detail__c getBankingDetails(string applicantId){
        Banking_Detail__c bankingDetailRec;
        // List<Banking_Detail__c> bankingDetailList =[Select Id,IFSC_Code__c, Account_Holders_Name__c, Account_Number__c,UMRN_Number__c,Custodian_Code__c,
        //                                             Mandate_Status__c,Mandate_Registration_Date__c,Mode_for_ACH_Mandate__c, Cheque_Number__c,  
        //                                             Account_Type__c,VPAID__c,ENach_Authentication_Mode__c,CP_Mandate_Reference_Number__c,
        //                                             Bank_Branch_Master__c, Bank_Branch_Master__r.Direct_Debit__c,
        //                                             Name_as_per_Bank__c, Account_Verification_Tool_Status__c
        //                                             From Banking_Detail__c Where Applicant__c=:applicantId WITH SYSTEM_MODE];
        // Commented by Siddhartha,4th September 2026
        List<Banking_Detail__c> bankingDetailList =[Select Id,IFSC_Code__c, Account_Holders_Name__c, Account_Number__c,UMRN_Number__c,Custodian_Code__c,
                                                    Mandate_Status__c,Mandate_Registration_Date__c,Mode_for_ACH_Mandate__c, Cheque_Number__c,  
                                                    Account_Type__c,VPAID__c,ENach_Authentication_Mode__c,CP_Mandate_Reference_Number__c,
                                                    Bank_Branch_Master__c, Bank_Branch_Master__r.Direct_Debit__c,
                                                    Name_as_per_Bank__c, Account_Verification_Tool_Status__c,Bank_Branch_Master__r.Branch_Code__c,// MT-19476, 2nd December 2026 (Added Bank_Branch_Master__r.Branch_Code__c)
                                                    Applicant__c, Applicant__r.Entity_Type__c
                                                    From Banking_Detail__c Where Applicant__c=:applicantId WITH SYSTEM_MODE]; // Edited by Siddhartha, 4th September 2026
        if(bankingDetailList!=null && !bankingDetailList.isempty()){
            bankingDetailRec =bankingDetailList[0];
        }
        return bankingDetailRec;
    }

    /**
    * @description Sanitizes account holder name for LMS/Finnone by replacing any character not
    *              allowed for the given Entity_Type__c with a space.
    * @param name        the name string being sent to LMS (accountName)
    * @param entityType  value of Applicant__r.Entity_Type__c
    * @return String     sanitized name with disallowed characters replaced by a space
    **/
    private String sanitizeAccountName(String name, String entityType) {
        if (String.isBlank(name)) {
            return name;
        }
        // NOTE: confirm exact picklist API value for the Non Individual option on Entity_Type__c
        Boolean isIndividual = (entityType == 'Individual');

        // Negated character class: anything NOT in the allowed set gets replaced with a space.
        String disallowedCharsRegex = isIndividual
            ? '[^A-Za-z\\u0600-\\u06FF0-9. \']'                 // letters, Arabic, numbers, dot, space, apostrophe
            : '[^A-Za-z\\u0600-\\u06FF0-9 .!()&/,\'$-]';         // + ! ( ) & / , ' $ -

        String sanitizedName = name.replaceAll(disallowedCharsRegex, ' ');
        // Collapse any resulting multiple spaces (e.g. from consecutive disallowed characters) into one.
        sanitizedName = sanitizedName.replaceAll('\\s+', ' ').trim();
        return sanitizedName;
    }

    /**
    * @description Created this function to return metadata value on the basis of instance value passed.
    * @author Krishna Chandra | 11/03/2024
    * @param instanceName 
    * @return String 
    **/
    private MandateDetail getMandateDetails() {
        
        Repayment_Detail__c repaymentRec =getRepaymentDetailInfo();
        MandateDetail mandateDetail = new MandateDetail();
        Banking_Detail__c bankDetails;
        if(opp.Repayment_Account_From__c!= null){
            bankDetails = getBankingDetails(opp.Repayment_Account_From__c);
        }
        else{
            Applicant__c appRec =getPrimaryApplicantRec();
            bankDetails =appRec.Id!= null ? getBankingDetails(appRec.Id) : null;
        }
        if(bankDetails.Mode_for_ACH_Mandate__c ==  GlobalConstants.SCANNED_NACH){
            mandateDetail.registrationMode = getMetadataValue('Registration_Mode');
            mandateDetail.mandateStatusCode =getMetadataValue('Verification_Status_Initiated');
            mandateDetail.verificationRemarks = mandateDetail.mandateStatusCode;
        }
        else if(bankDetails.Mode_for_ACH_Mandate__c == GlobalConstants.ENACH || bankDetails.Mode_for_ACH_Mandate__c == GlobalConstants.EMANDATE 
                || bankDetails.Mode_for_ACH_Mandate__c == GlobalConstants.UPI) { // added as part of UDBTEY-11541
            mandateDetail.registrationMode = getMetadataValue('ENACH_Registration_Mode');
            mandateDetail.mandateStatusCode = ( bankDetails.Mandate_Status__c == GlobalConstants.ACTIVE || bankDetails.Mandate_Status__c == GlobalConstants.ACCEPTED )  ? getMetadataValue('Verification_Status') : getMetadataValue('Verification_Status_Initiated');
            mandateDetail.verificationRemarks = mandateDetail.mandateStatusCode;
            mandateDetail.referenceNumber = bankDetails.UMRN_Number__c; 
            mandateDetail.sourceReferenceNumber = String.isNotBlank(bankDetails.UMRN_Number__c) ? bankDetails.UMRN_Number__c :  DateTime.now().format('ddMMyyyyhhmmssSSS');
            String mandateRegistrationformattedDate = null;
            date mandateRegistrationDate = bankDetails.Mandate_Registration_Date__c;
            if(mandateRegistrationDate!=null){
                DateTime mandateConvertedDateTime = DateTime.newInstanceGMT(mandateRegistrationDate.year(), mandateRegistrationDate.month(), mandateRegistrationDate.day());
                mandateRegistrationformattedDate = mandateConvertedDateTime.format('dd/MM/yyyy');
            }
            mandateDetail.registrationAcceptanceDate = mandateRegistrationformattedDate;
            mandateDetail.registrationDate = mandateRegistrationformattedDate;
            mandateDetail.registrationUploadDate = mandateRegistrationformattedDate;
        }

        mandateDetail.instrumentCapAmount =Integer.valueof(getOpportunityInfo()?.Sanctioned_Loan_Amount__c);
        mandateDetail.mandateNatureCode =getMetadataValue('Mandate_Nature'); 
        // mandateDetail.mandateStatusCode =getMetadataValue('Verification_Status_Initiated');
        mandateDetail.verificationDoneByCode =getMetadataValue('Mandate_Verification_DoneBy_Code').toUppercase();
        // mandateDetail.verificationRemarks =getMetadataValue('Verification_Status_Initiated');
        mandateDetail.multiLoanLinkFlag =getMetadataValue('MultiLoanLinking');

        return mandateDetail;
    }


     /**
     * @description This method is created to add PDC Section details
     * @author Abdul Hussain | 27-03-2024 
     * @return  List<PdcDetail>
     */
    private List<PdcDetail> getInstrumentDetailPDC() {
        List<PdcDetail> pdcDetailList = new List<PdcDetail>();
        List<Document_Checklist__c> pdcDocList = new List<Document_Checklist__c>();
        pdcDocList = getPDCDetails();
        pdcDetailList = getPaymentPlanDetailPDC(pdcDocList, false);
        
        return pdcDetailList;
    }
    /**
     * @description Created this method to generate payment plan detail for both PDC and SPDC
     * In case of PDC we are sending emi amount whilst for SPDC we are marking it 0
     * @author Rohit Goel | 25-12-2023 
     * @param allDocs 
     * @param isSPDC 
     * @return List<LMSUpdateWrapper.paymentPlanDetailPDC> 
     */
    private List<PdcDetail> getPaymentPlanDetailPDC(List<Document_Checklist__c> allDocs, Boolean isSPDC) {
        List<PdcDetail> pdcDetailList = new List<PdcDetail>();
       List<Repayment_Schedule__c> repayment = [SELECT Amount__c,Date__c  
                                                from Repayment_Schedule__c 
                                                where Repayment_Detail__r.Loan_Application__c =: loanApplicationId
                                                and Is_Active__c = true WITH SYSTEM_MODE order by Installment_Number__c];
      
            PdcDetail detail = new PdcDetail();
            date instrumentDueDate =repayment[0].Date__c;
            DateTime convertedinstrumentDueDate = DateTime.newInstanceGMT(instrumentDueDate.year(), instrumentDueDate.month(), instrumentDueDate.day());
            String formattedDueDate = convertedinstrumentDueDate.format('dd/MM/yyyy');
            detail.dueDate = formattedDueDate;//String.valueOf(doc.Cheque_Date__c);  // TODO : based on further discussion this mapping will change
            detail.instrumentNumber = bankDetails.Cheque_Number__c;
            detail.instrumentDate = formattedDueDate;//String.valueOf(doc.Cheque_Date__c); // TODO : based on further discussion this mapping will change
            Decimal amount;
            amount = isSPDC ? 0 : (repayment[0].Amount__c).round(System.RoundingMode.CEILING);
            detail.instrumentAmount = amount; // TODO : based on further discussion this mapping will change
            pdcDetailList.add(detail);
       return pdcDetailList;
    }
    /**
    * @description Added this method to fetch the PDC instrument details
    * @author Abdul Hussain | 27-03-2024 
    * @return List<Document_Checklist__c> 
    **/
    private List<Document_Checklist__c> getPDCDetails() {
        if (pdcDetails == null) {
            try {
                Id docMasterID = [SELECT Id from Document_Master__c where Document_Name__c =: getMetadataValue('Post_Dated_Cheque') WITH SYSTEM_MODE LIMIT 1]?.Id;
                if (String.isBlank(docMasterID)) {
                    throw new GenericException(getMetadataValue('PDC_Master_Error'), true);
                }
                Id docId = [SELECT ID from Document_Checklist__c where Document_Master__c =: docMasterID and Loan__c =: loanApplicationId WITH SYSTEM_MODE LIMIT 1]?.Id;
                if (String.isNotBlank(docId)) {
                    pdcDetails = [SELECT id, Cheque_Number__c, Cheque_Date__c from Document_Checklist__c where Related_Document_Checklist__c =: docId WITH SYSTEM_MODE order by Cheque_Number__c asc];
                    // throw new GenericException(getMetadataValue('PDC_Record_Error'), true);
                }
                // pdcDetails = [SELECT id, Cheque_Number__c, Cheque_Date__c from Document_Checklist__c where Related_Document_Checklist__c =: docId WITH SYSTEM_MODE order by Cheque_Number__c asc];
            } catch (QueryException e) {
                throw new GenericException('ER0020', true); // throwing generic exception with error code. 
            }
        }
        return pdcDetails;
    }

    /**
    * @description Added this method to fetch the PDC Document Checklist record
    * @author Abdul Hussain | 27-03-2024 
    * @return Document_Checklist__c
    **/
    private Document_Checklist__c getPDCDocumentChecklistRec() {
        Document_Checklist__c docChecklistRec;
        List<Document_Checklist__c> docChecklistList =[SELECT Id,createdDate, Applicant__c, Applicant__r.Name, Applicant__r.First_Name__c, Applicant__r.Last_Name__c,
                                                       Document_Name__c, Deferred__c, Document_Received_Date__c, ECM_Identifier__c, Remarks__c, Deferred_Till_Date__c,
                                                       Deferral_Reason__c, Document_Master__r.Document_Name__c,Document_Master__r.Document_ID_for_data__c,Loan__r.DO_Issuance_Date__c
                                                       from Document_Checklist__c where Loan__c =: loanApplicationId AND Document_Master__r.Document_Name__c IN('Post Dated Cheque') 
                                                       AND Related_Document_Checklist__c = NULL
                                                       WITH SYSTEM_MODE];
        if(docChecklistList!=null && !docChecklistList.isempty()){
            docChecklistRec =docChecklistList[0];
        }
        return docChecklistRec;
    }

    /**
    * @description Method to get cap amount
    * @author Rohit Goel | 13-03-2024 
    * @param repaymentDetailId 
    * @return Repayment_Schedule__c 
    **/
    // private Repayment_Schedule__c getCapAmount(String repaymentDetailId){
    //     Repayment_Schedule__c repaymentScheduleRec =[Select Id,Amount__c,Is_Active__c, Repayment_Detail__c From Repayment_Schedule__c Where Is_Active__c =true
    //                                                  and Repayment_Detail__c =:repaymentDetailId order by Amount__c Desc LIMIT 1];
    //     return repaymentScheduleRec;
    // }
    
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class InstrumentCreationRequestWrapper{
        public RequestHeader requestHeader;
        public String makerAuthorFlag;
        public String loanAccountNumber;
        public String requestChannel;
        public List<RepaymentModeDetail> repaymentModeDetails;
    }
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class RequestHeader {
        public Integer tenantId;
        public UserDetail userDetail;
    }
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class UserDetail{
        public String userCode;
        public String branchId;
    }
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class CommonPdcMandateDetail {
        public String bankBranchCode; //MT-19476, 2nd December 2026 added bankBranchCode
        public String ifscCode;
        public String bankIdentificationCode;
        public Integer bankBranchId;
        public String instrumentPurpose;
        public String accountTypeCode;
        public String accountNumber;
        public String accountName;
        public String custodianCode;
    }
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class PdcDetail {
        public String dueDate;
        public String instrumentNumber;
        public String instrumentDate;
        public Decimal instrumentAmount;
    }
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class MandateDetail {
        public String registrationMode;
        public String sourceReferenceNumber;
        public Integer instrumentCapAmount;
        public String mandateNatureCode;
        public String mandateStatusCode;
        public String barCode;
        public String referenceNumber;
        public String verificationDoneByCode;
        public String verificationAgencyCode;
        public String verificationInitationDate;
        public String verificationInitiatedByCode;
        public String verificationRemarks;
        public String registrationAcceptanceDate;
        public String registrationDate;
        public String registrationUploadDate;
        public String multiLoanLinkFlag;
    }
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class RepaymentModeDetail {
        public String instrumentRefId;
        public String repaymentMode;
        public String mandateMode;
        public String upiId; // added as part of UDBTEY-11541
        public String mandateSourceReferenceId;
        public String bpTypeCode;
        public String bpCode;
        public String partyTypeCode;
        public String partyCustomerReferenceNo;
        public String contributionTowardsCode;
        public Integer contributionPercentage;
        public String effectiveDate;
        public String expiryDate;
        public String attachmentReferenceId;
        public CommonPdcMandateDetail commonPdcMandateDetail;
        public List<PdcDetail> pdcDetails;
        public MandateDetail mandateDetail;
    }
}