/**
 * @description       : This class is created to call updateapplication API of LMS to update already created applcation
 * @author            : Rohit Goel
 * @group             :
 * @last modified on  : 09-29-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
 **/
public without sharing class LMSUpdateHandler extends IntegrationHandler {
    Id loanApplicationId; // Stores the loan application Id
    String uuidValue; // Stores the reference number
    public LMSService service;//Service instance at class level
    Repayment_Detail__c rd; // Stores the Repayment Detail Instance
    List < Document_Checklist__c > spdcDetails;
    List < Document_Checklist__c > pdcDetails;
    Opportunity opp; // Stores the Opportunity instance
    Banking_Detail__c bDetail; // Stores the banking detail instance
    String appNumber; // Stores the LMS Application Number
    List < Applicant__c > allApplicants;
    Boolean finalUpdate; // stores the value if this is the final update and application can be closed for update
    List < Id > applicantsId; // Stores the list of applicant Id (Applicant and Co-Applicant only)
    Map < Id, List < LMSUpdateWrapper.AddressDetails >> apltoAddMap;
    Loan_Asset__c loanAsset;
    String bporCustomerUri; // Store the customer number
    String primaryApplicantName; // Stores the primary applicant name
    String repaymentMode;
    String primaryApplicantId;
    String primaryLMSNumber; // store the lms applicant number
    Double marginAmount ; // Store the margin amount
    String productCode ; // Store the Product Code
    String productTypeCode;//Store the ProductType Code
    //This is added to store the related loan application id
    Id relatedLoanApplicationId;
    List<Related_Loan_Application__c> relatedLoanApplicationList;

    Map < String, List < String >> addressTypeMap = new Map < String, List < String >> {
        GlobalConstants.INDIVIDUAL => new List < String > {
            'ResidentialAddress',
            'PermanentAddress'
        },
        GlobalConstants.SOLE_PROPRIETOR => new List < String > {
            'OfficeAddress',
            'AlternateBusinessAddress'
        },
        GlobalConstants.DEFAULT_VALUE => new List < String > {
            'OfficeAddress',
            'AlternateBusinessAddress'
        }
    };
    List<Address__c> applicationAddress = new List<Address__c>();
    Integer houseHoldNumber = 1;
    Applicant__c primaryApplicantRec;
    List < Sobject > updateRecords = new List < Sobject > ();
    List<String> nonPhysicallySignedDocumentsList = new List<String>();
    List<String> physicallySignedDocumentsList = new List<String>();
    Repayment_Detail__c updatedRepaymentDetail;
    Map<Id, List<Party_Relationship__c>> relatedPartyRelationshipMap = new Map<Id, List<Party_Relationship__c>>();
    Map<Id,Applicant__c> applicantMap = new Map<Id,Applicant__c>();
    Map<Id, String> primaryApplicantPartyRelationshipMap = new Map<Id, String>();
    String SOLEPRO_DIRECTOR = 'SOLE PROPRIETOR DIRECTOR';
	Map<Id, List<Party_Relationship__c>> otherApplicantPartyRelationshipMap = new Map<Id, List<Party_Relationship__c>>();
    Map<Id, Party_Relationship__c> applicantPrimaryPartyRelationshipRecordMap = new Map<Id, Party_Relationship__c>();
    Boolean isPersonalLoanApplication = false;
    
    /* MT-19515 */
    Boolean isPersonalLoan = false;
    /* MT-19515 */
    // MT-19682: Holds the LMS Update error so callers (LMS queueables) can send it to FOS
    public String lmsErrorMessage { get; private set; }

    /**
     * @description Constructor of class , taking loan application as input
     * @author Rohit Goel | 07-31-2023
     * @param loanApplication
     * @param finalUpdate
     **/
    public LMSUpdateHandler(Id loanApplication, Boolean finalUpdate) {
        this.loanApplicationId = loanApplication;
        //this.primaryApplicantId = primaryApplicant;
        this.finalUpdate = finalUpdate;
        // this.appNumber = applicationNum;
       /* List<Applicant__c> applicantList = [SELECT Id, Name,Applicant_Full_Name__c,Entity_Type__c
                                    FROM Applicant__c where Loan__c =: loanApplicationId and Applicant_Type__c =:GlobalConstants.APPLICANT
                                    LIMIT 1];
        this.primaryApplicant = applicantList!=null && !applicantList.isEmpty() ? applicantList[0] : null;*/
    }

    /**
     * @description Constructor of class , taking loan application as input
     * @author Deepesh Bansal | 15-01-2026
     * @param loanApplication
     * @param relatedLoanApplicationId
     * @param finalUpdate
     **/
    public LMSUpdateHandler(Id loanApplication, Boolean finalUpdate, Id relatedLoanApplicationId) {
        this.loanApplicationId = loanApplication;
        //this.primaryApplicantId = primaryApplicant;
        this.finalUpdate = finalUpdate;
        // this.appNumber = applicationNum;
        /*List<Applicant__c> applicantList = [SELECT Id, Name,Applicant_Full_Name__c, Entity_Type__c
                                    FROM Applicant__c where Loan__c =: loanApplicationId and Applicant_Type__c =:GlobalConstants.APPLICANT
                                    LIMIT 1];
        this.primaryApplicant = applicantList!=null && !applicantList.isEmpty() ? applicantList[0] : null; */
        this.relatedLoanApplicationId = relatedLoanApplicationId;
    }
    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Rohit Goel | 06-08-2023
     * @param instanceName
     * @return String
     **/
    private String getMetadataValue(String instanceName) {
        // Picking first 40 characters only
        String instance = instanceName.left(40);
        // So that picklists with spaces in between are also matched with corresponding metadata record.
        instance = instance.remove('/').remove('&').remove('-').remove('(').remove(')');
        //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
        instance = instance.trim();
        instance = instance.replaceAll('\\s+', '_');
        return LMS_Mappings__mdt.getInstance(instance) != null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null;
    }
    /**
     * @description Replaces space, slash and hyphen with underscore for metadata key lookup. Aligned with Risk Categorisation API.
     * @param text Input string
     * @return String
     **/
    private String spaceReplacer(String text) {
        if (String.isNotBlank(text)) {
            return text.replaceAll(' ', '_').replaceAll('//', '_').replaceAll('-', '_');
        }
        return '';
    }
    /**
     * @description This is the main method where all the mapping for LMS is taking place.
     * @author Rohit Goel | 06-08-2023
     * @return String
     **/
    private String dataGenerator() {
        LMSUpdateWrapper lmsWrapper = new LMSUpdateWrapper();
        lmsWrapper.executeChecklist = true;
        service =new LMSService(loanApplicationId,True, relatedLoanApplicationList);
        isPersonalLoanApplication = service.isPersonalLoanApplication;
        
        /* MT-19515 */
        isPersonalLoan = service.isPersonalLoan;
        /* MT-19515 */
         // To get the calculated repayment detail fields withtout performing DML
        updatedRepaymentDetail = service.validateAndUpdateRepaymentScheduleFields(false);

        if(!isPersonalLoanApplication){
        	loanAsset = service.getLoanAssetInfo();
        }
        lmswrapper.appParameter = getAppParameter();
        productTypeCode = lmswrapper.appParameter.productTypeCode;
        service.productTypeCode = lmswrapper.appParameter.productTypeCode;
        allApplicants = ApplicantService.getApplicantLMS(loanApplicationId);
        if (allApplicants.size() == 0) {
            throw new GenericException(getMetadataValue('Applicant_Error'), true);
        }
        for(Applicant__c app : allApplicants){
            applicantMap.put(app.Id, app);
            if(app.Applicant_Type__c == GlobalConstants.APPLICANT){
                primaryApplicantRec =app;
            }
        }
        if(!isPersonalLoanApplication){
            // Populate the primary applicant party relationship map
        	populatePrimaryApplicantPartyRelationshipMap();
        }
        applicationAddress = AddressService.getAddressLMS(loanApplicationId);

        if(!isPersonalLoanApplication){
        	lmsWrapper.pslCategory = getPSLCategory();
        }
        lmsWrapper.customerDet = getCustomerDetails();
        lmsWrapper.updateLoanDetails = getUpdateLoanDetails();
        lmsWrapper.instrumentPostApprovalDetails = null;
        lmsWrapper.documents = getDocuments();

        if(!isPersonalLoanApplication){
        	lmsWrapper.referenceDetails = getReferenceDetails(primaryApplicantRec);
        }

        if(service.isInternalBTApplicationFlow){
            lmsWrapper.btDetails = getBTDetails();
            // lmsWrapper.recieptDetails = getreceiptDetails();
        }
        return JSON.serialize(lmsWrapper);
    }
    /**
     * @description Main function to be called to initiate the request to update application
     * @author Rohit Goel | 07-31-2023
     * @return IntegrationUtility.ResponseWrapper
     **/
    public IntegrationUtility.ResponseWrapper updateApplication() {
        //LMSResponseJsonParser resParser; // variable for storing LMS Response
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // RG : Added a common variable to store error message.
        String message = '';
        updateRecords = new List < Sobject > ();
        try {
            try {
                // This method fetch the Integration based on Application and Related loan application id.
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_UPDATE_MASTER, relatedLoanApplicationId)[0];
            } catch (Exception e) {
                throw new GenericException(getMetadataValue('Master_Error'), true);
            }
            // This condition is added to fetch the related loan application record details if related loan application id is present.
            if(relatedLoanApplicationId != null){
                String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
            }
            if (masterRecord != null) {
                //Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    masterRecord.Integration_Checklists__r[0] :
                    null;
                // We will pass same to unique identifier in the request
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Related_Loan_Application__c = relatedLoanApplicationId,
                    Is_Latest__c = true,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                System.debug(LoggingLevel.INFO,'#### request ' + reqWrapper.request);
                LMSUpdateWrapper.parse(reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                IntegrationUtility utilityInstance = new IntegrationUtility();
                //List<Sobject> updateRecords = new List<Sobject>();
                    response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()) {
                    update as System new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                }
                Map < String, String > customerDet = new Map < String, String > ();
                Map < String, Object > result;
                String collateralNumber;
                System.debug(LoggingLevel.INFO,'@@@  response ' + response);
                if (response != null && response.response != null) {
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response.response);
                    System.debug(LoggingLevel.INFO,'Status Code ' + response.statusCode);
                    result = (Map < String, Object > ) System.JSON.deserializeUntyped(response.response);
                    List < Object > createdCustomer;
                    String cifNumberString;
                    String customerNumberString;
                    map<String,String>customerCifNumberMap =new map<String, String>();
                    if (response.statusCode == 200) {
                        message = (String) result.get('successMessage');
                        // This contains the error message which might occur in instruments
                        String innerMessage = (String) result.get('failureMessage');
                        System.debug(LoggingLevel.INFO,'ERROR MESSAGE ' + innerMessage);
                        if(!String.isBlank(innerMessage)){
                            errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + innerMessage;
                            updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                            // This is added to assign the error to the respective field of Loan Application or Related loan application.
                            if(relatedLoanApplicationId != null){
                                updateRecords.add(new Related_Loan_Application__c(id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_UPDATE_API_ERROR));
                            } else{
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                            }
                            throw new GenericException(errorMessage);
                        }
                        if (result.containsKey('customerCreatedDetails')) {
                            createdCustomer = (List < Object > ) result.get('customerCreatedDetails');
                        }
                        if (result.containsKey('cifNumber')){
                            cifNumberString =(String) result.get('cifNumber');
                        }
                        if(result.containsKey('customerNumber')){
                            customerNumberString = (String) result.get('customerNumber');
                        }
                        //Calling the Service method to get the customer Number vs Cif Number map.
                        //LMSService service =new LMSService(loanApplicationId);
                        customerCifNumberMap=service.getCifNumberMap(customerNumberString, cifNumberString);
                        for (Object c: createdCustomer) {
                            Map < String, Object > temp = (Map < String, Object > ) c;
                            customerDet.put((String) temp.get('customerReferenceNumber'), (String) temp.get('customerNumber'));
                        }
                        System.debug(LoggingLevel.Info, 'Success Message -- < ' + message);
                        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                            //This method is called to setup the details received from the API to Related Loan Application Fields.
                            updateRecords.add(getRelatedRecordToUpdate(relatedLoanApplicationList[0], allApplicants, customerDet, customerCifNumberMap, result, errorMessage, message));
                        } else{
                            for (Applicant__c app: allApplicants) {
                                if (app.LMS_Customer_Number__c == null && customerDet.containsKey(app.Applicant_Id__c)) {
                                    updateRecords.add(new Applicant__c(id = app.Id, LMS_Customer_Number__c = customerDet.get(app.Applicant_Id__c)));
                                }
                                //Updating the LMS CIFNumber for all the applicants using the LMS CustomerNumber.
                                if(app.LMS_Customer_Number__c != null && customerCifNumberMap.containsKey(app.LMS_Customer_Number__c)){
                                    updateRecords.add(new Applicant__c(id = app.Id, LMS_CIF_Number__c  =customerCifNumberMap.get(app.LMS_Customer_Number__c)));
                                }
                            }
                            if(result.containsKey('collateralNumber') && result.get('collateralNumber') !=null){
                                collateralNumber = (String)result.get('collateralNumber');
                                updateRecords.add(new Loan_Asset__c(id = loanAsset.Id , LMS_Collateral_Number__c = collateralNumber));
                            }
                            if (String.isBlank(errorMessage) && message != null) {
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Successful', Retry_Count__c = 0, Retry_LMS_Integration__c = false));
                            }
                        }

                        //updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Identifier_Number__c = resParser.applicationNumber));
                    } else {
                        //  error desc is where you will get actual errors in case of apigee it will return error in message field
                        //  message in case status is not equal to 200
                        String innerMessage = (String)result.get('errorDesc') != null ? (String)result.get('errorDesc') : (String) result.get('message');
                        errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + innerMessage;
                        updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                        if(relatedLoanApplicationId != null){
                            updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_UPDATE_API_ERROR));
                        } else{
                            updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                        }
                        System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                        throw new GenericException(errorMessage);
                    }
                }
                // NOTE : Remove this else part as it will be never reached.
                // else {
                //     errorMessage = 'Update API has failed and error is ' + 'Response received is not correct ';
                //     updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                //     updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                //     throw new GenericException(errorMessage);
                // }
            }
        } catch (Exception e) {
            // MT-19682: keep the LMS Update error for FOS notification
            lmsErrorMessage = String.isNotBlank(errorMessage) ? errorMessage : e.getMessage();
            Log.error(e, Log.SeverityType.High);
            if (relatedLoanApplicationId == null) {
                UPDATE AS SYSTEM new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false);
            } else if(relatedLoanApplicationId != null){
                UPDATE AS SYSTEM new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_UPDATE_API_ERROR);
            }
        } finally {
            if(updatedRepaymentDetail != null){
                updateRecords.add(updatedRepaymentDetail);
            }
            Log.saveLogs();
            if (!updateRecords.isEmpty()) {
                //System.debug('updateRecords ' + JSON.serialize(updateRecords));
                update as system updateRecords;
            }
        }
        return response;
    }

    /**
     * @description This method is to get the Related Loan Application to update the details received from the API.
     * @author Deepesh Bansal | 16-01-2026
     * @param rla
     * @param applicantList
     * @param customerDet
     * @param customerCifNumberMap
     * @param result
     * @return Related_Loan_Application__c
     **/
    private Related_Loan_Application__c getRelatedRecordToUpdate(Related_Loan_Application__c rla, List<Applicant__c> applicantList, Map<String, String> customerDet, Map<String,String> customerCifNumberMap, Map<String, Object> result, String errorMessage, String message) {
        Related_Loan_Application__c rlaUpdate = new Related_Loan_Application__c();
        String collateralNumber;
        rlaUpdate.Id = rla.Id;
        for(Applicant__c applicantDetail : applicantList){
            if(applicantDetail.Applicant_Type__c == GlobalConstants.APPLICANT){
                if (rla.Applicant_LMS_Customer_Number__c == null && customerDet.containsKey(applicantDetail.Applicant_Id__c)) {
                    rlaUpdate.Applicant_LMS_Customer_Number__c = customerDet.get(applicantDetail.Applicant_Id__c);
                }
                //Updating the LMS CIFNumber for all the applicants using the LMS CustomerNumber.
                if(rla.Applicant_LMS_Customer_Number__c != null && customerCifNumberMap.containsKey(rla.Applicant_LMS_Customer_Number__c)){
                    rlaUpdate.Applicant_LMS_CIF_Number__c = customerCifNumberMap.get(rla.Applicant_LMS_Customer_Number__c);
                }
            } else if(applicantDetail.Applicant_Type__c == GlobalConstants.CO_APPLICANT){
                if (rla.Co_Applicant_LMS_Customer_Number__c == null && customerDet.containsKey(applicantDetail.Applicant_Id__c)) {
                    rlaUpdate.Co_Applicant_LMS_Customer_Number__c = customerDet.get(applicantDetail.Applicant_Id__c);
                }
                //Updating the LMS CIFNumber for all the applicants using the LMS CustomerNumber.
                if(rla.Co_Applicant_LMS_Customer_Number__c != null && customerCifNumberMap.containsKey(rla.Co_Applicant_LMS_Customer_Number__c)){
                    rlaUpdate.Co_Applicant_LMS_CIF_Number__c = customerCifNumberMap.get(rla.Co_Applicant_LMS_Customer_Number__c);
                }
            } else if(applicantDetail.Applicant_Type__c == GlobalConstants.GUARANTOR){
                if (rla.Guarantor_LMS_Customer_Number__c == null && customerDet.containsKey(applicantDetail.Applicant_Id__c)) {
                    rlaUpdate.Guarantor_LMS_Customer_Number__c = customerDet.get(applicantDetail.Applicant_Id__c);
                }
                //Updating the LMS CIFNumber for all the applicants using the LMS CustomerNumber.
                if(rla.Guarantor_LMS_Customer_Number__c != null && customerCifNumberMap.containsKey(rla.Guarantor_LMS_Customer_Number__c)){
                    rlaUpdate.Guarantor_LMS_CIF_Number__c = customerCifNumberMap.get(rla.Guarantor_LMS_Customer_Number__c);
                }
            }
            if(customerDet != null){
                rlaUpdate.Customer_Details__c = JSON.serialize(customerDet);
            }
        }
        if(result.containsKey('collateralNumber') && result.get('collateralNumber') !=null){
            collateralNumber = (String)result.get('collateralNumber');
            rlaUpdate.LMS_Collateral_Number__c = collateralNumber;
        }
        if (String.isBlank(errorMessage) && message != null) {
            rlaUpdate.LMS_Integration_Status__c = GlobalConstants.LMS_UPDATE_API_SUCCESSFUL;
        }
        return rlaUpdate;
    }

    /**
     * @description This section is added to add documents section
     * Documents can either be recieved or deferred on the basis of deferred checkbox
     * @author Rohit Goel | 15-12-2023
     * @return List<LMSUpdateWrapper.Documents>
     **/
    private List < LMSUpdateWrapper.Documents > getDocuments() {
        // List<LMSUpdateWrapper.Documents> allDoc = new List<LMSUpdateWrapper.Documents>();
         //  UDBTEY-9271  ECM_Identifier__c != null and
         Map < String, LMSUpdateWrapper.Documents > wrapperMap = new Map < String, LMSUpdateWrapper.Documents > ();
         for (Document_Checklist__c doc: [SELECT Id,createdDate, Applicant__c, Applicant__r.Applicant_Full_Name__c, Applicant__r.Name,
                                          Applicant__r.First_Name__c, Applicant__r.Last_Name__c, Applicant__r.LMS_Customer_Number__c, Document_Name__c, Deferred__c,
                                          Document_Received_Date__c, ECM_Identifier__c, Remarks__c, Deferred_Till_Date__c, Deferral_Reason__c,
                                          Document_Master__r.Document_Name__c,Document_Master__r.Document_ID_for_data__c,Loan__r.DO_Issuance_Date__c,
                                          Document_Master__r.Physical_Copy_Required__c,Is_Physical_Signed__c,Esign_Status__c, Related_Loan_Application__c, Related_Document_Checklist__c
                                          from Document_Checklist__c
                                          where Loan__c =: loanApplicationId AND Active__c =True AND Document_Master__r.Skip_LMS__c = false
                                          WITH SYSTEM_MODE]) {
            // Changed the mapping
            Boolean isBranchOpsDocument = false;
            nonPhysicallySignedDocumentsList = getMetadataValue('Non_Physical_Signed_Documents').split(',');
            physicallySignedDocumentsList = getMetadataValue('Physical_Signed_Documents').split(',');
            // sending the documentchecllist as deferred which needs to validate by branch ops as part of MT-8149
            // if((doc.Document_Master__r.Physical_Copy_Required__c == GlobalConstants.YES ) || (doc.Is_Physical_Signed__c  && doc.Esign_Status__c != GlobalConstants.COMPLETED )){
            if( doc.Document_Master__r.Physical_Copy_Required__c == GlobalConstants.YES ||
              (nonPhysicallySignedDocumentsList.contains(doc.Document_Master__r.Document_Name__c) || (doc.Is_Physical_Signed__c && physicallySignedDocumentsList.contains(doc.Document_Master__r.Document_Name__c))))
            {
                isBranchOpsDocument  = true;
            }
            if(doc.Document_Master__r.Document_Name__c == GlobalConstants.DELIVERY_ORDER){
                if(doc.Related_Loan_Application__c == relatedLoanApplicationId){
                    processDocumentWrapper(wrapperMap,doc,false);
                }
            } else{
                processDocumentWrapper(wrapperMap,doc,isBranchOpsDocument);
                if(nonPhysicallySignedDocumentsList.contains(doc.Document_Master__r.Document_Name__c) || ( doc.Is_Physical_Signed__c && physicallySignedDocumentsList.contains(doc.Document_Master__r.Document_Name__c))){
                    processDocumentWrapper(wrapperMap,doc,false);
                }
            }
            /*if (!wrapperMap.containsKey(documentKey)) {
                LMSUpdateWrapper.Documents docWrapper = new LMSUpdateWrapper.Documents();
                // docWrapper.documentReferenceId = null; // I removed it works fine. Refer Request # Request_Doc_Remove_Fields
                docWrapper.referenceType = doc.Applicant__c != null ? getMetadataValue('Customer') : getMetadataValue('Loan');
                docWrapper.entityType = doc.Applicant__c != null ? doc.Applicant__r.Applicant_Full_Name__c: null;
                docWrapper.documentName = doc?.Document_Master__r?.Document_ID_for_data__c;
                docWrapper.recievingDate = String.valueOf(doc.Deferred__c || isBranchOpsDocument ? null : doc.Document_Received_Date__c) !=null ? String.valueOf(doc.Document_Received_Date__c) : String.valueOf(doc.createdDate).split(' ')[0] ; //  Required only if doc is received state
                docWrapper.additionalDocument =1;
                // UDBTEY-9271 Added check for blank ECM Identifier as remove check from query for deferred documnets
                docWrapper.referenceIdList = doc.ECM_Identifier__c !=null ? new List < Integer > {
                    Integer.valueOf(doc.ECM_Identifier__c)
                } : null; // This is an array but it requires if there are multiple same documents that can be linked together.Confirm this
                docWrapper.remarks = doc.Remarks__c;
                docWrapper.reason = doc.Deferred__c || isBranchOpsDocument ? 'deferred' : null;
                // UDBTEY-9271 We are putting tentative date as 30 days ahead and 90 days for RC Copy
                if(doc.Deferred__c == true || isBranchOpsDocument ){

                    Date currentDate = system.today();
                    Date deferredDateUpperLimit = docWrapper.documentName == getMetadataValue('RC_Copy') ? currentDate.addDays(Integer.valueOf(getMetadataValue('tentativeDays_90')))  : currentDate.addDays(Integer.valueOf(getMetadataValue('deferredDocumentTentativeDays')));

                    // MT-9778 If the deferred date is already passed then we are setting it to day after n days configired in metadata
                    // MT-10801 Updated the Deferred date condtion and changed the  deferredDocumentTentativeDays value to 15.
                    if(docWrapper.documentName == getMetadataValue('RC_Copy')){
                        docWrapper.tentativeDate = (doc.Deferred_Till_Date__c != null && doc.Deferred_Till_Date__c > deferredDateUpperLimit) ? String.valueOf(doc.Deferred_Till_Date__c) : String.valueOf(deferredDateUpperLimit).split(' ')[0] ;
                    }
                    else{
                        docWrapper.tentativeDate = (doc.Deferred_Till_Date__c != null && doc.Deferred_Till_Date__c > deferredDateUpperLimit) ? String.valueOf(doc.Deferred_Till_Date__c) : String.valueOf(deferredDateUpperLimit).split(' ')[0] ;
                    }
                    // skipping the update for the branch ops document checklist
                    if(doc.Deferred__c){
                    updateRecords.add(new Document_Checklist__c(id = doc.Id,Deferred_Till_Date__c = Date.valueOf(docWrapper.tentativeDate))); // Updating the latest deferred date
                    }
                }
                docWrapper.documentReceiveState = doc.Deferred__c || isBranchOpsDocument ? Integer.valueOf(getMetadataValue('Deferred_State')) : Integer.valueOf(getMetadataValue('Received_State'));
                docWrapper.verificationStatus = doc.Deferred__c || isBranchOpsDocument ? null : getMetadataValue('Verified');
                docWrapper.physicalState = doc.Deferred__c || isBranchOpsDocument ? null : getMetadataValue('Original'); //
                docWrapper.isStoreId = true;
                docWrapper.isGroupDoc = false;
                String reasonValue = 'Deferred';
                docWrapper.defferedDecisionReason = doc.Deferred__c == true || isBranchOpsDocument ? getDeferredReason(reasonValue) : null;
                // Added as part of  MT-546 to send applicant specific documents individually
                wrapperMap.put(documentKey,docWrapper);
            } else {
                LMSUpdateWrapper.Documents docWrapper = wrapperMap.get(documentKey);
                // UDBTEY-9271 Added check for blank ECM Identifier as remove check from query for deferred documnets
                if(doc.ECM_Identifier__c !=null){
                    docWrapper.referenceIdList = docWrapper.referenceIdList == null ? new List <Integer>(): docWrapper.referenceIdList;
                    docWrapper.referenceIdList.add(Integer.valueOf(doc.ECM_Identifier__c));
                }
            }*/
        }
        return wrapperMap.size() > 0 ? wrapperMap.values() : new List < LMSUpdateWrapper.Documents > ();
    }
    /**
     * @description This method is used to create deferred decision reason
     * @author Rohit Goel | 25-12-2023
     * @param reasonValue
     * @return List<LMSUpdateWrapper.DefferedDecisionReason>
     **/
    private List < LMSUpdateWrapper.DefferedDecisionReason > getDeferredReason(String reasonValue) {
        LMSUpdateWrapper.DefferedDecisionReason reason = new LMSUpdateWrapper.DefferedDecisionReason();
        reason.reasonName = reasonValue;
        return new List < LMSUpdateWrapper.DefferedDecisionReason > {
            reason
        };
    }
    /**
     * @description This method returns loandetails JSON
     * @author Rohit Goel | 07-31-2023
     * @return LMSUpdateWrapper.UpdateLoanDetails
     **/
    private LMSUpdateWrapper.UpdateLoanDetails getUpdateLoanDetails() {
        LMSUpdateWrapper.UpdateLoanDetails loanDetails = new LMSUpdateWrapper.UpdateLoanDetails();
        loanDetails.sourcingDetail = service.getSourcingDetails();
        loanDetails.loanParameterDetail = getLoanParameterDetail();
        //LMSService service =new LMSService(loanApplicationId);
        loanDetails.applicationCharges = service.getApplicationCharges(getOpportunityInfo()?.Sector__c);
        //loanDetails.applicationCharges = getApplicationCharges();
        if(!isPersonalLoanApplication){
        	loanDetails.updateCollateralDetails = service.getCollateralDetails();
        }
        return loanDetails;
    }
    /**
     * @description This method is used to return CollateralDetails JSON. We are sending only 1 item in the list
     * @author Rohit Goel | 06-08-2023
     * @return List<LMSUpdateWrapper.CollateralDetails>
     *
    private List < LMSUpdateWrapper.CollateralDetails > getCollateralDetails() {
        List < LMSUpdateWrapper.CollateralDetails > listCollateral = new List < LMSUpdateWrapper.CollateralDetails > (); // Because list is requried
        LMSUpdateWrapper.CollateralDetails cd = new LMSUpdateWrapper.CollateralDetails();
        cd.updateAssetDetail = getAssetDetail();
        cd.collateralType = getMetadataValue('Collateral_Type'); // defaulted
        cd.collateralRole = Integer.valueOf(getMetadataValue('Collateral_Role')); // defaulted
        cd.collateralSubType = getMetadataValue(productCode+'_Collateral_Subtype'); //Added as a part of MT-4667.
        cd.assetType = getMetadataValue('Asset_Type'); // defaulted
        cd.collateralNumber = loanAsset?.LMS_Collateral_Number__c; //getOpportunityInfo().LMS_Collateral_Number__c;
        // cd.accessoryDetails = getAccessoryDetails();
        listCollateral.add(cd);
        return listCollateral;
    }*/
    /**
    * @description Adding accessory details UDBTEY-9271
    * @author Rohit Goel | 24-02-2024
    * @return List<LMSUpdateWrapper.AccessoryDetails>
    *
    private List<LMSUpdateWrapper.UpdateAccessoryDetails> getAccessoryDetails(String dealerCode){
        List<LMSUpdateWrapper.UpdateAccessoryDetails> lst = new List<LMSUpdateWrapper.UpdateAccessoryDetails>();
        for(add_on_product__c addOn : [select id,Name,Product__c,Product_Id__c,add_on_asset_cost__c,add_on_funding_amount__c,Premium__c from add_on_product__c where Add_to_Loan__c  = 'Yes' and Is_Active__c= TRUE AND Loan__c=:loanApplicationId AND Product__c !=null  WITH SYSTEM_MODE ]){
            LMSUpdateWrapper.UpdateAccessoryDetails uad = new LMSUpdateWrapper.UpdateAccessoryDetails();
            LMSUpdateWrapper.AccessoryDetails ad = new LMSUpdateWrapper.AccessoryDetails();
            ad.accessory = addOn.Product__c;
            LMSUpdateWrapper.CostToBeFinanced cf = new LMSUpdateWrapper.CostToBeFinanced();
            cf.baseCurrencyCode = getMetadataValue('Currency_Code');
            cf.baseValue = Integer.valueOf(addOn.add_on_funding_amount__c);
            cf.currencyCode = getMetadataValue('Currency_Code');
            cf.value = Integer.valueOf(addOn.add_on_funding_amount__c);
            cf.validCurrency = Boolean.valueOf(getMetadataValue('True_Flag'));
            ad.costToBeFinanced = cf;
            ad.manufacturer =getMetadataValue('NA_Others').toUpperCase();
            ad.accessoryToBeFunded = true;
            ad.accessoryNumber = addOn.Product_Id__c;
            ad.taxPercentage = 0;
            ad.vehicleDelaer = dealerCode;
            uad.accessoryDetails = ad;
            lst.add(uad);
        }
        return lst;
    }*/
    /**
     * @description Generating occupation info object
     * @author Rohit Goel | 13-09-2023
     * @param app
     * @return LMSUpdateWrapper.OccupationInfo
     * //
     **/
    private List < LMSUpdateWrapper.UpdateOccupationInfo > getOccupationInfo(Applicant__c app) {
        // List<LMSUpdateWrapper.OccupationInfo> listOI = new List<LMSUpdateWrapper.OccupationInfo>();
        LMSUpdateWrapper.UpdateOccupationInfo uoi = new LMSUpdateWrapper.UpdateOccupationInfo();
        LMSUpdateWrapper.occupationInfo oi = new LMSUpdateWrapper.occupationInfo();
        // if (app.Customer_Segment__c == GlobalConstants.SALARIED_SEGMENT) {
        //     oi = createSalariedInstance(app); // TODO needs to be remoevd
        // }
        // // SENP Self employed non professional and SEP selef employed professional
        // if (app.Customer_Segment__c == GlobalConstants.SEP_SEGMENT || app.Customer_Segment__c == GlobalConstants.SENP_SEGMENT) {
        //     oi = createSEInstance(app); // TODO needs to be removed
        // } else if (app.Customer_Segment__c == GlobalConstants.AGR_SEGMENT || oi.occupationType == GlobalConstants.OTHERS_VALUE.toLowerCase()) {
        //     oi.natureOfOccupation = 'Farmer'; // Hardcoding it temporarily as this will be removed after new changes getMetadataValue('Occupation_' + app.Customer_Sub_Segment__c) != null ? getMetadataValue('Occupation_' + app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE;
        // }
        // oi.occupationType = app.Customer_Segment__c != null ? getMetadataValue(app.Customer_Segment__c) : null; // 'salaried' ;
        // oi.subIndustry = null; // Defaulted
        // oi.employeeNumber = app.Employee_Code__c;
        // oi.isMajorEmployment = 1;
        // oi.monthlyIncome = getMonthlyIncome(app);
        oi.occupationType = getMetadataValue('NA_Others').toLowerCase();
        oi.natureOfOccupation =getMetadataValue('NA_Others');
        oi.isMajorEmployment = 1;
        oi.occupationCode = app.Customer_Segment__c; // Customer Segment
        oi.profession = app.Customer_Sub_Segment__c; // Customer Sub Segment
        uoi.occupationInfo = oi;
        // listOI.add(oi);
        return new List < LMSUpdateWrapper.UpdateOccupationInfo > {
            uoi
        };
    }
    /**
     * @description Builds financialDetails for Individual customers (Annual Income) - Added as part of MT-9855 story
     * @param app Applicant record
     * @return LMSUpdateWrapper.FinancialDetails
     **/
    private LMSUpdateWrapper.FinancialDetails getFinancialDetails(Applicant__c app) {
        
        String incomeExpenseDefault = getMetadataValue('Income_Expense_Default');
        String incomeFrequencyDefault = getMetadataValue('Income_Frequency_Default');
        String incomeSourceDefault = getMetadataValue('Income_Source_Default');
        String incomePercentageDefault = getMetadataValue('Income_Percentage_Default');
        String currencyCode = getMetadataValue('Currency_Code');
		String sharingPercentageDefault = getMetadataValue('Sharing_Percentage_Default');        

        LMSUpdateWrapper.FinancialDetails fd = new LMSUpdateWrapper.FinancialDetails();
        LMSUpdateWrapper.IncomeDetail incomeDetail = new LMSUpdateWrapper.IncomeDetail();
        incomeDetail.incomeExpense = incomeExpenseDefault != null ? incomeExpenseDefault : 'NETINC';
        incomeDetail.frequency = incomeFrequencyDefault != null ? incomeFrequencyDefault : 'ANNUALLY';
        incomeDetail.incomeSource = incomeSourceDefault != null ? incomeSourceDefault : 'NETINC';
        incomeDetail.percentage = incomePercentageDefault != null ? Integer.valueOf(incomePercentageDefault) : 100;
        incomeDetail.sharingPercentage = sharingPercentageDefault != null ? Integer.valueOf(sharingPercentageDefault) : 100;
        LMSUpdateWrapper.AmountValue amount = new LMSUpdateWrapper.AmountValue();
        amount.currencyCode = currencyCode;
        if(isPersonalLoanApplication){
            String plProductType = getOpportunityInfo()?.PL_Product_Type__c;
            if (plProductType == GlobalConstants.PL_PRODUCT_TYPE_SAL_PL) {
                amount.value = app.Total_Monthly_Income__c != null ? (app.Total_Monthly_Income__c * 12) : 0;
            } else if (plProductType == GlobalConstants.PL_PRODUCT_TYPE_XPL || plProductType == GlobalConstants.PL_PRODUCT_TYPE_SUVIDHAPQ) {
                Decimal abb = !app.Applicant_Financials__r.isEmpty() ? app.Applicant_Financials__r[0].ABB__c : 0;
                amount.value = abb != null ? (abb * 2 * 12) : 0;
            }
        }
        else {
            amount.value = app.Declared_Annual_Gross_Income__c;
        }
        
        incomeDetail.amount = amount;
        fd.incomeDetails = app.Declared_Annual_Gross_Income__c == null && app.Loan__r.PL_Product_Type__c == GlobalConstants.PL_PRODUCT_TYPE_PQXPL ? null : new List<LMSUpdateWrapper.IncomeDetail>{ incomeDetail };
        return fd;
    }
    
    /**
     * @description Further divided the getOccupationInfo function to generate portion of Salaried individual to resolve Cognitive Complexity
     * @author Rohit Goel | 14-09-2023
     * @param app
     * @return LMSUpdateWrapper.OccupationInfo
     * TODO Commented the function
    private LMSUpdateWrapper.OccupationInfo createSalariedInstance(Applicant__c app) {
        LMSUpdateWrapper.occupationInfo oi = new LMSUpdateWrapper.occupationInfo();
        // oi.employerCode = app.Employer_Code__r.Employer_Code__c ; //  RG Removed Employer_Code__c
        oi.employerCode = getMetadataValue('NA_Others');
        oi.natureOfBusiness = getMetadataValue('Business_' + app.Customer_Sub_Segment__c) != null ? getMetadataValue('Business_' + app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE;
        oi.industry = getMetadataValue('NA_Others'); // app.Industry__c; // DEfaulting need mapping for it. //
        oi.employmentStatus = getMetadataValue('Employment_Status'); // Default no field present
        oi.departmentName = getMetadataValue('NA_Others'); //  RG 11/07 US-1799 Marked departmentName as a constant value.
        oi.designation = getMetadataValue('NA_Others'); // RG 11/07 US-1799 Marked designation as a constant value.
        oi.employmentType = app.Employment_Type__c != null ? getMetadataValue(app.Employment_Type__c) != null ? getMetadataValue(app.Employment_Type__c) : app.Employment_Type__c : null; // app.Employment_Type__c; Defaulted
        oi.contractExpiryDate = '2030-03-05'; // Temporary change hence hard coded it
        oi.yearsInJob = app.Total_Experience__c != null ? Integer.valueOf(app.Total_Experience__c) : 10; // its a mandatory field // temporary hard coded it
        oi.monthsInJob = app.Total_Experience__c != null ? Integer.valueOf(String.valueOf(app.Total_Experience__c).subStringAfter('.')) != null ? Integer.valueOf(String.valueOf(app.Total_Experience__c).subStringAfter('.')) : 0 : 0;
        return oi;
    }
    **/
    /**
     * @description Further divided the getOccupationInfo function to generate portion of SEP or SENP individual to resolve Cognitive Complexity
     * @author Rohit Goel | 14-09-2023
     * @param app
     * @return LMSUpdateWrapper.OccupationInfo
     * TODO Commented the function
    private LMSUpdateWrapper.OccupationInfo createSEInstance(Applicant__c app) {
        LMSUpdateWrapper.occupationInfo oi = new LMSUpdateWrapper.occupationInfo();
        oi.organizationName = getMetadataValue('NA_Others'); // RG 11/07 US-1799 Marked organizationName as a constant value.
        if(app.Customer_Segment__c == GlobalConstants.SENP_SEGMENT){
            oi.natureOfBusiness =  getMetadataValue('Business_' + app.Customer_Sub_Segment__c) != null ? getMetadataValue('Business_' + app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE; // getMetadataValue(app.Customer_Sub_Segment__c) != null ? getMetadataValue(app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE;
            oi.otrNtrofBsnsName =getMetadataValue('NA_Others');
        }
        else{
            oi.natureOfProfession = getMetadataValue(app.Customer_Sub_Segment__c) != null ? getMetadataValue(app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE; // this field we have
        }
        oi.industry = getMetadataValue('NA_Others');
        oi.registrationNumber = '123456789';// Added it temporarily hence hard coded it, will be remvoed with new changes
        oi.yearsInProfession = app.Customer_Segment__c == GlobalConstants.SEP_SEGMENT ? Integer.valueOf(app.Total_Experience__c) : 10; // temporary hard coded it
        oi.yearsInJob = app.Customer_Segment__c == GlobalConstants.SENP_SEGMENT ? Integer.valueOf(app.Total_Experience__c) : 10; // temporary hardcoded it
        return oi;
    }
    **/
    /**
     * @description Generate Monthly income object
     * @author Rohit Goel | 14-09-2023
     * @param app
     * @return LMSUpdateWrapper.MonthlyIncome
     * TODO Commented the code
    private LMSUpdateWrapper.MonthlyIncome getMonthlyIncome(Applicant__c app) {
        LMSUpdateWrapper.MonthlyIncome income = new LMSUpdateWrapper.MonthlyIncome();
        income.baseCurrencyCode = getMetadataValue('Currency_Code');
        income.baseValue = app.Declared_Annual_Gross_Income__c;
        income.currencyCode = getMetadataValue('Currency_Code');
        income.value = app.Declared_Annual_Gross_Income__c;
        return income;
    }
    **/
    /**
     * @description This method is used to return CollateralDetails JSON. There will be 1 asset only.
     * @author Rohit Goel | 06-08-2023
     * @return LMSUpdateWrapper.AssetDetail
     *
    private LMSUpdateWrapper.AssetDetail getAssetDetail() {
        LMSUpdateWrapper.AssetDetail ad = new LMSUpdateWrapper.AssetDetail();
        //Loan_Asset__c loanAsset;
        loanAsset = getLoanAssetInfo();
        ad.financeMode = getMetadataValue('Finance_Mode');
        // Rohit Goel 30.06 Changed mapping below
        ad.assetModelCategory = loanAsset?.Variant__r?.Asset_Category_Code__c; // loanAsset?.Variant__r?.Asset_Category_Code__c ; // ?.Model__r?.Category__r?.Category_Code__c; // 1 // Q Asset_Category_Code__c
        ad.make = loanAsset?.Variant__r?.Manufacturer_Code__c; // '139'; //// Model__r?.Make_Manufacturer__r?.Business_Partner_Code__c); // 1 // Q  it will be Variant__r.Manufacturer_Code__c
        ad.model = loanAsset?.Variant__r?.Asset_Type_Code__c; //'2410';  Model__r?.Model_Code__c; // 1 // Q Asset_Type_Code__c
        ad.modelName = loanAsset?.Variant__r?.Asset_Type__c ; // TODO Hardcoded 'HYUNDAI CRETA' ;
        ad.assetVarient = loanAsset.Variant__r.Asset_Master_Code__c;
        ad.boughtFrom = getMetadataValue('Bought_From'); // Defaulted   // 1
        LMSUpdateWrapper.AssetCost cost = new LMSUpdateWrapper.AssetCost(); // 1
        cost.currencyCode = getMetadataValue('Currency_Code');
        cost.value = Integer.valueOf(loanAsset.Asset_Cost__c); // We are sending double value as integer, need conversion ?
        ad.assetCost = cost;
        LMSUpdateWrapper.AssetCost downPayment = new LMSUpdateWrapper.AssetCost();
        downPayment.currencyCode = getMetadataValue('Currency_Code');
        downPayment.value = this.marginAmount !=null ? Integer.valueOf(this.marginAmount) :  0; // Earlier it was defaulted to 0 now we are mapping it to the margin amount which is present as part of loan charge
        ad.downPaymentAmount = downPayment ; // 1
        LMSUpdateWrapper.DealerDetails dealer = new LMSUpdateWrapper.DealerDetails();
        String dealerCode = loanAsset?.Dealer_Broker_Name__r?.Dealer_Code__c; // UDBTEY 9271
        dealer.dealer = loanAsset.Dealer_Broker_Name__r.Dealer_Code__c; // '26525';//loanAsset.Dealer_Broker_Name__r.Dealer_Code__c; // 1 // Q // '7645' ; //
        // Rohit Goel 30.06 Changed mapping below
        dealer.showroomName =String.valueOf(loanAsset.Dealer_Location__r.Location_Code__c); //  '47848'; //String.valueOf(loanAsset.Dealer_Location__r.Location_Code__c);  // Q // '2795'; //
        ad.dealerDetails = dealer;
        ad.updateAccessoryDetails = getAccessoryDetails(dealerCode);
        return ad;
    }*/
    /**
     * @description This method is used to return ApplicationCharges JSON.
     * @author Rohit Goel | 06-08-2023
     * @return List<LMSWrapper.ApplicationCharges>
     *
    private List < LMSUpdateWrapper.ApplicationCharges > getApplicationCharges() {
        Id loanId = loanApplicationId;
        List<Loan_Charge_Payment__c> chargePayment = [SELECT Id,IHM_Receipt__r.Loan__c,Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c from Loan_Charge_Payment__c
                                                      where Loan_Charge__r.Charge_Amount__c > 0 and IHM_Receipt__r.Loan__c =: loanId
                                                        and Loan_Charge__r.Loan_Charge_Master__r.Charge_Id__c =:getMetadataValue('Margin_Amount_Charge_ID')
                                                        and IHM_Receipt__r.Type__c =:GlobalConstants.CREDIT WITH SYSTEM_MODE];
        List < LMSUpdateWrapper.ApplicationCharges > chargeList = new List < LMSUpdateWrapper.ApplicationCharges > ();
        for (Loan_Charge__c lc: [SELECT Id, Charge_Amount__c, Loan_Charge_Master__r.Charge_Id__c, Loan_Charge_Master__r.Module_Type__c from Loan_Charge__c where Loan__c =: loanId and Is_Active__c = true AND Charge_Amount__c > 0 WITH SYSTEM_MODE]) {
            LMSUpdateWrapper.ApplicationCharges charges = new LMSUpdateWrapper.ApplicationCharges();
            // chargeList.add(generateCharge(lc.Charge_Amount__c, Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c)));
            // charges.chargeId = Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c); // Q
            // charges.isAmountBased = Boolean.valueOf(getMetadataValue('True_Flag')); // Defaulted
            // LMSUpdateWrapper.effectiveChargeAmount chargeAmount = new LMSUpdateWrapper.effectiveChargeAmount();
            // chargeAmount.baseValue = lc.Charge_Amount__c; // Q
            // chargeAmount.baseCurrencyCode = getMetadataValue('Currency_Code');
            // chargeAmount.currencyCode = getMetadataValue('Currency_Code');
            // chargeAmount.value = lc.Charge_Amount__c;
            // charges.effectiveChargeAmount = chargeAmount;
            // charges.chargeAdjustmentType = getMetadataValue('chargeAdjustmentType');
            //charges.chargeNotApplicableInCAS = lc.Loan_Charge_Master__r?.Module_Type__c == 'LMS'? true : false ;
            // chargeList.add(charges);
            // We are checking if loan charge contains margin amount then storing that charge amount. We are not using Margin Money field on Loan Application as it may contain wrong value.
            if(lc.Loan_Charge_Master__r.Charge_Id__c == getMetadataValue('Margin_Amount_Charge_ID')){
                if(chargePayment.size() >0){
                    this.marginAmount = lc.Charge_Amount__c;
                    chargeList.add(generateCharge(lc.Charge_Amount__c, Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c)));
                    chargeList.add(generateCharge(this.marginAmount, Integer.valueOf(getMetadataValue('Payable_Margin_Amount_Charge_ID'))));
                }
            }
            else {
                chargeList.add(generateCharge(lc.Charge_Amount__c, Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c)));
            }
        }
        // UDBTEY-9271 Adding add on insurance products as deductibel charges.
        for(Add_On_Product__c addOn : [SELECT Id,Name,Premium__c from Add_On_Product__c where name In('Mahindra Loan Suraksha','Mahindra Arogya Suraksha') and Add_to_Loan__c  = 'Yes' and Is_Active__c= TRUE AND Loan__c=:loanApplicationId  WITH SYSTEM_MODE]){
            // UDBTEY - 9755 : We have added the change for different charge Id to be used for different verticals for MAS
            String value = getMetadataValue(getOpportunityInfo()?.Sector__c+'_'+addOn.Name);
             if(value !=null){
                 chargeList.add(generateCharge(addOn.Premium__c, Integer.valueOf(value)));
             }
         }
        return chargeList;
    }*/
    /**
     * @description This method is used to return Margin Charge
     * @author Rohit Goel | 06-08-2023
     * @return List<LMSWrapper.ApplicationCharges>
     *
    @TestVisible
    private LMSUpdateWrapper.ApplicationCharges generateCharge(Decimal amount, Integer chargeId) {
            LMSUpdateWrapper.ApplicationCharges charges = new LMSUpdateWrapper.ApplicationCharges();
            charges.chargeId = chargeId ; // Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c); // Q
            charges.isAmountBased = Boolean.valueOf(getMetadataValue('True_Flag')); // Defaulted
            LMSUpdateWrapper.effectiveChargeAmount chargeAmount = new LMSUpdateWrapper.effectiveChargeAmount();
            chargeAmount.baseValue = amount; // Q
            chargeAmount.baseCurrencyCode = getMetadataValue('Currency_Code');
            chargeAmount.currencyCode = getMetadataValue('Currency_Code');
            chargeAmount.value = amount;
            charges.effectiveChargeAmount = chargeAmount;
            charges.chargeAdjustmentType = getMetadataValue('chargeAdjustmentType');
        return charges;
    }*/
    /**
     * @description This section is used to generate loan parameter detail
     * @author Rohit Goel | 25-12-2023
     * @return LMSUpdateWrapper.LoanParameterDetail
     **/
    private LMSUpdateWrapper.LoanParameterDetail getLoanParameterDetail() {
        LMSUpdateWrapper.LoanParameterDetail lpd = new LMSUpdateWrapper.LoanParameterDetail();
        Integer installmentType = 0;
        Integer interestChargeType = 0;
        Repayment_Detail__c rd = getRepaymentDetailInfo();
        // Added as part of MT-14462 story
        Boolean hasBodyFundingDisbursal = service.hasBodyFundingDisbursal();
        List<Add_On_Product__c> bodyFundingHoldAddOns = hasBodyFundingDisbursal ? service.getBodyFundingHoldAddOnProducts() : new List<Add_On_Product__c>();

        lpd.advanceEmiDeducted = Integer.valueOf(getMetadataValue('False_Flag')); // defaulted
        lpd.disbursalTo = getMetadataValue('Disbursal_To_'+getOpportunityInfo()?.Disbursement_To__c);
        String disbursalTypeValue = hasBodyFundingDisbursal ? getMetadataValue('Disbursal_Type_Multiple'): getMetadataValue('Disbursal_Type');
        lpd.disbursalType = String.isNotBlank(disbursalTypeValue) ? Integer.valueOf(disbursalTypeValue) : null;
        lpd.dueDay = String.valueOf(rd.Due_Day__c);
        lpd.installmentMode = rd.Installment_Mode__c == GlobalConstants.ARREAR_VALUE ? 1 : 2;
        lpd.installmentType = getMetadataValue(rd.Installment_Type__c) != null ? Integer.valueOf(getMetadataValue(rd.Installment_Type__c)) : null;
        // Added as part of UDBTEY-11812 story to handle BPA
        lpd.brokenHandling = updatedRepaymentDetail.Broken_Period_Adjustment__c == GlobalConstants.YES ? 1 : 0;
        //lpd.interestCharged = lpd.brokenHandling; // To send same value as brokenHandling
        lpd.interestChargeType = updatedRepaymentDetail.Interest_Charge_Type__c != null ? (getMetadataValue(updatedRepaymentDetail.Interest_Charge_Type__c) != null ? Integer.valueOf(getMetadataValue(updatedRepaymentDetail.Interest_Charge_Type__c)) : null) : null;
        lpd.interestChargeMethod = getMetadataValue('Interest_Charge_Method'); // defaulted
        lpd.interestRate = rd.Rate__c;
        lpd.interestRateType = Integer.valueOf(getMetadataValue('Interest_Rate_Type')); // Defaulted
        lpd.interestStartDate = getMetadataValue('defaultInterestStartDate') !=null ? getMetadataValue('defaultInterestStartDate') :  String.valueOf(getOpportunityInfo()?.DO_Issuance_Date__c);
        lpd.paymentFrequency = getMetadataValue(rd.Repayment_Frequency__c + GlobalConstants.PAYMENT_FREQUENCY_SUFFIX) == null ? Integer.valueOf(rd.Repayment_Frequency__c) : Integer.valueOf(getMetadataValue(rd.Repayment_Frequency__c + GlobalConstants.PAYMENT_FREQUENCY_SUFFIX));
        lpd.repayScheduleBasedOn =rd.Installment_Based_On__c; // rd.Installment_Based_On__c != null ? getMetadataValue(rd.Installment_Based_On__c) : null; // defaulted
        lpd.tenure = Integer.valueOf(rd.Tenure_in_months__c);
        lpd.sanctionedAmount = getAmountWrapper(Integer.valueOf(getOpportunityInfo()?.Sanctioned_Loan_Amount__c)); // Changed it to Loan Sacntioned Amount
        // UDBTEY - 9753 : Adding the advanced emi installment.
        Id advancedEMI = [SELECT Id from Loan_Charge__c where Loan__c =: loanApplicationId AND Related_Loan_Application__c =: relatedLoanApplicationId and Is_Active__c = true AND Charge_Amount__c > 0 AND Loan_Charge_Master__r.Charge_Id__c =: getMetadataValue('Advanced_Charge_Id') WITH SYSTEM_MODE]?.Id;
        lpd.numberOfAdvanceInstallments = advancedEMI !=null ? 1: 0 ;
         if(rd.Installment_Type__c== GlobalConstants.NONEQUATED_INSTALLMENT){
            lpd.gradedBasedOn =rd.Graded_Based_On__c;
            //LMSService service =new LMSService(loanApplicationId);
            lpd.gradeSlabParam =service.getGradeSlabParam();
        }
        // Added as part of MT-3481 story
        lpd.moratorium = updatedRepaymentDetail.Moratorium__c == GlobalConstants.YES ? 1 : 0;
         // lpd.interestCharged = lpd.moratorium; // To send same value as moratorium
        lpd.interestCharged = 1 ; // To send constant value as interest charged

         // updated to use the value dynamically based on calculation
        lpd.moratoriumInDays = updatedRepaymentDetail.Moratorium_Days__c != null ? (Integer) updatedRepaymentDetail.Moratorium_Days__c : null;
        lpd.moratoriumHandling = updatedRepaymentDetail.Moratorium_Handling__c?.toUpperCase();
        lpd.moratoriumType = updatedRepaymentDetail.Moratorium__c == GlobalConstants.YES && rd.Moratorium_Type__c != null ? (rd.Moratorium_Type__c.isNumeric() ?  Integer.valueOf(rd.Moratorium_Type__c) : 1 )  : null;

        lpd.creditDays = getOpportunityInfo()?.Credit_Days__c!= null && getOpportunityInfo()?.Credit_Days__c > 0 ? (Integer) getOpportunityInfo()?.Credit_Days__c : 0;
        // Added as part of MT-9643 story to send first installment date only if repayment frequency is not monthly and moratorium is not yes
        if(rd.Repayment_Frequency__c != GlobalConstants.MONTHLY_REAYMENT_FREQUENCY && rd.Moratorium__c != GlobalConstants.YES){
            // This is commented as a part of MT-10773
            //Date firstInstallmentDate = service.getFirstInstallmentDate();
            //lpd.firstInstallmentDate = firstInstallmentDate != null ? String.valueOf(rd.First_Installment_Month__c) : null;
            lpd.firstInstallmentDate = String.valueOf(rd.First_Installment_Month__c);
        }
        return lpd;
    }
    /**
     * @description his method is used to return SourcingDetails JSON
     * @author Rohit Goel | 06-08-2023
     * @return LMSUpdateWrapper.SourcingDetail
     **/
    /*
    private LMSUpdateWrapper.SourcingDetail getSourcingDetails() {
        LMSUpdateWrapper.SourcingDetail sourcingDetail = new LMSUpdateWrapper.SourcingDetail();
        sourcingDetail.loanInfo = getLoanInfo();
        LMSUpdateWrapper.LoanApplication loanApp = new LMSUpdateWrapper.LoanApplication();
        loanApp.loanBranch =  getOpportunityInfo().Branch__r?.Branch_Code__c; // needs to be changed// BAN // 'MER' ;
        sourcingDetail.loanApplication = loanApp;
        sourcingDetail.applicationDetails = getApplicationDetails();
        sourcingDetail.dynamicFormDetails = getDODetails();
        return sourcingDetail;
    }
    */
    /** VERIFIED
     * @description This method returns ApplicationDetails JSON.
     * @author Rohit Goel | 06-08-2023
     * @return LMSUpdateWrapper.ApplicationDetails
     **/
     /*
    private LMSUpdateWrapper.ApplicationDetails getApplicationDetails() {
        LMSUpdateWrapper.ApplicationDetails appDetails = new LMSUpdateWrapper.ApplicationDetails();
        appDetails.loanApplicationType = getOpportunityInfo().Contract_Type__c ==GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE ? getMetadataValue('Loan_Application_Type_InternalBT'):getMetadataValue('Loan_Application_Type'); // defaulted
        appDetails.officer = getMetadataValue('OFFICER'); //Q will it defaulted or use executive name on Loan Application?
        appDetails.sourcingChannel = getMetadataValue('BRANCH'); //Q Default the sourcing channel?
        appDetails.sourcingBranch = getOpportunityInfo().Branch__r.Branch_Code__c; // 'MER' ;
        appDetails.applicationFormNumber = getOpportunityInfo().Application_Id__c;
        return appDetails;
    }
    */
    /**
     * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
     * @author Rohit Goel | 06-08-2023
     * @return Opportunity
     **/
    private Opportunity getOpportunityInfo() {
        if (opp == null) {
            try {
                opp = [SELECT Id, Retry_Count__c, Name, Branch__r.Branch_Code__c,Branch__r.Custodian_Code__c,
                            Requested_Loan_Amount__c, Branch__r.Name, Tenure__c, EMI_Start_Date__c, Repayment_Mode__c,
                            MMFSL_Executive_Name__c, Application_Number__c, TA_Ref_No__c, DO_Number__c, DO_Issuance_Date__c,
                            Secondary_Lead_Source_Code_Name__c,Sanctioned_Loan_Amount__c,Offer_EMI__c, BE_Code__c,Sector__c,
                            Application_Id__c,Disbursement_To__c,Repayment_Account_from__c,Contract_Type__c,Parent_Contract_Number__c,
                       		ECC_Parent_Sanction_Amount__c,ECC_Parent_Instalment_Frequency__c,ECC_Parent_Instalment_Amount__c,
                       		Loan_Account_Number__c,Parent_Closure_Value__c, BE_Disbursement_Remarks__c, Credit_Days__c,
                            PL_Product_Type__c /* MT-19515 start */ , RecordType.Name /* MT-19515 end */ 
                       		from Opportunity where Id =: loanApplicationId WITH SYSTEM_MODE];
            } catch (QueryException e) {
                throw new GenericException('ER0018', true); // throwing generic exception with error code.
            }
        }
        return opp;
    }
    /**
     * @description This method returns loanInfo JSON.
     * @author Rohit Goel | 06-08-2023
     * @return LMSUpdateWrapper.LoanInfo
     **/
    /*
    private LMSUpdateWrapper.LoanInfo getLoanInfo() {
        LMSUpdateWrapper.LoanInfo li = new LMSUpdateWrapper.LoanInfo();
        //LMSService service =new LMSService(getOpportunityInfo().Id);
        li.productCode = productCode!=null ? productCode :service.getProductCode(getOpportunityInfo().Contract_Type__c, getOpportunityInfo().Sector__c); // Updated as part of MT-2643
        li.schemeCode =  li.productCode; // Same as product Code
        li.requestedRate = getRepaymentDetailInfo().Rate__c;
        li.requestedTenure = Integer.valueof(getOpportunityInfo().Tenure__c);
        li.loanPurpose =getMetadataValue('Loan_Purpose_'+productTypeCode);
        if(getOpportunityInfo()?.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
            li.reason = getMetadataValue('LoanInfo_Reason');
        }
        if(getOpportunityInfo()?.Sector__c ==GlobalConstants.BSO_SECTOR){
            li.fundedFor =GlobalConstants.FBV;
        }
        LMSUpdateWrapper.AmountField lar = new LMSUpdateWrapper.AmountField();
        // UDBTEY - 9287 Added the check as per the request.
        lar.currencyCode = getMetadataValue('Currency_Code');
        lar.value = Integer.valueOf(getOpportunityInfo().Requested_Loan_Amount__c > getOpportunityInfo()?.Sanctioned_Loan_Amount__c ? getOpportunityInfo().Requested_Loan_Amount__c : getOpportunityInfo()?.Sanctioned_Loan_Amount__c );
        li.loanAmountRequested = lar;
        if(getOpportunityInfo()?.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
            LMSUpdateWrapper.AmountField topUpAmount = new LMSUpdateWrapper.AmountField();
            topUpAmount.currencyCode =getMetadataValue('Currency_Code');
            topUpAmount.value = Integer.valueOf(getOpportunityInfo()?.Sanctioned_Loan_Amount__c - getOpportunityInfo().Parent_Closure_Value__c);
            li.topUpAmount =topUpAmount;
        }
        return li;
    }
    */
    /**
     * @description This method returns customerdet JSON
     * @author Rohit Goel | 07-31-2023
     * @return LMSUpdateWrapper.UpdateLoanDetails
     **/
    private List < LMSUpdateWrapper.CustomerDet > getCustomerDetails() {
        List < LMSUpdateWrapper.CustomerDet > customerDet = new List < LMSUpdateWrapper.CustomerDet > ();
        applicantsId = new List < Id > ();
        apltoAddMap = getAddressDetails();
        // System.debug('Map -->' + apltoAddMap );
        for (Applicant__c app: allApplicants) {
            if (isNonIndividualBeneficialOwnerApplicant(app)) {
                continue;
            }
            // UDBTEY-2344 : Storing applicant name here as it needs to be sent in Document tag
            if (app.Applicant_Type__c == GlobalConstants.APPLICANT) {
                primaryApplicantName = app.Name;
                primaryApplicantId = app.Id;
                if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                    primaryLMSNumber = relatedLoanApplicationList[0].Applicant_LMS_Customer_Number__c;
                } else{
                    primaryLMSNumber = app.LMS_Customer_Number__c;
                }
                
            }
            System.debug(LoggingLevel.INFO,'@@@  primary applicant name' + primaryApplicantName);
            LMSUpdateWrapper.CustomerDet cd = new LMSUpdateWrapper.CustomerDet();
            List < LMSUpdateWrapper.UpdateAddressDetails > totalAdd = new List < LMSUpdateWrapper.UpdateAddressDetails > ();
            cd.customerParameter = getCustomerParameter(app);
            cd.communicationDetails = getCommunicationDetails(app);
            cd.updateAddressDetails = getTotalAddress(app);
           
            // MT-14377 LMS Integration Changes for mapping Non-Individual, AS & BO
            if (app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL) {
                cd.updNonIndvCust = getNonIndividualCutomerDetails(app);
                if (app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR) {
                    cd.financialDetails = getFinancialDetails(app);
                }
            } else{
                cd.personInfo = getPersonInfo(app);
                cd.updateFamily = getFamilyDetails(app);//UDBTEY -9729 : passing the Applicant family details in the updateFamily section
                cd.updateOccupationInfo = getOccupationInfo(app);
                cd.financialDetails = getFinancialDetails(app);
            }
            
            /* MT-19515 start */
            // Parent / Child loan contracts sent as liabilityDetail of the primary applicant (Refinance IBT only)
            if (service.isInternalBTApplicationFlow && service.isParentChildLiabilityVertical() && app.Applicant_Type__c == GlobalConstants.APPLICANT) {
                List<LMSUpdateWrapper.LiabilityDetail> liabilityDetails = getLiabilityDetails();
                if (!liabilityDetails.isEmpty()) {
                    if (cd.financialDetails == null) {
                        cd.financialDetails = new LMSUpdateWrapper.FinancialDetails();
                    }
                    cd.financialDetails.liabilityDetail = liabilityDetails;
                }
            }
            /* MT-19515 end */
            
            cd.updateIdentificationDetails = getUpdateIdentificationDetails(app);
            LMSUpdateWrapper.BankDetails bankDetail =  getBankDetails(app);
            cd.bankDetails = bankDetail !=null ? new List<LMSUpdateWrapper.BankDetails>{bankDetail} : null;
            // To send banking details in the primary applicant block for whom disbursing the amount MT-546
            /*if (app.Applicant_Type__c == GlobalConstants.APPLICANT &&
                                    ( getOpportunityInfo()?.Disbursement_To__c != GlobalConstants.APPLICANT && getOpportunityInfo()?.Disbursement_To__c != GlobalConstants.CO_APPLICANT )
                                    ) {
                List<LMSUpdateWrapper.BankDetails> disbursalBankingDetails = getDisbursalBankingDetails();
                if(cd.bankDetails !=null){
                    cd.bankDetails.addAll(disbursalBankingDetails);
                }else{
                    cd.bankDetails = disbursalBankingDetails;
                }
            }*/
            // cd.bankDetails =getOpportunityInfo()?.Repayment_Mode__c != 'Cash' ? getBankDetails(app): null; // UDBTEY - 9271 changes
            customerDet.add(cd);
            if (app.Applicant_Type__c != GlobalConstants.GUARANTOR) {
                applicantsId.add(app.Id);
            }
        }
        return customerDet;
    }
    /**
     * @description Generates Object structure required for updateaddressdetails for both individual or non individual
     * @author Rohit Goel | 15-09-2023
     * @param app
     * @return List<LMSUpdateWrapper.UpdateAddressDetails>
     **/
    private List < LMSUpdateWrapper.UpdateAddressDetails > getTotalAddress(Applicant__c app) {
        boolean isPrimaryAddressSet = false;
        List < LMSUpdateWrapper.UpdateAddressDetails > totalAdd = new List < LMSUpdateWrapper.UpdateAddressDetails > ();
        if (apltoAddMap.containsKey(app.Id)) {
            for (LMSUpdateWrapper.AddressDetails add: apltoAddMap.get(app.Id)) {
                if (addressTypeMap.ContainsKey(app.Constitution__c) ? addressTypeMap.get(app.Constitution__c).contains(add.addressType) : addressTypeMap.get(GlobalConstants.DEFAULT_VALUE).contains(add.addressType)) {
                    totalAdd.add(createAddressWrapper(add));
                }
            }
            for(LMSUpdateWrapper.UpdateAddressDetails addressWrapperRec : totalAdd){
                if(addressWrapperRec.addressDetails.primaryAddress == 1){
                    isPrimaryAddressSet = true;
                    break;
                }
            }
            if(!isPrimaryAddressSet && totalAdd.size() > 0){
                totalAdd[0].addressDetails.primaryAddress = 1;
            }
        }
        return totalAdd;
    }
    /**
     * @description To get banking details for which the disbursement is happening
     * @author Abdul | 10-07-2024
     * @return LMSUpdateWrapper.BankDetails
     **/
    private List<LMSUpdateWrapper.BankDetails> getDisbursalBankingDetails() {
        List<LMSUpdateWrapper.BankDetails> disbursalBankingDetails = new List<LMSUpdateWrapper.BankDetails>();
        return disbursalBankingDetails;
    }
    /**
     * @description Adding address details in update address detail object.
     * @author Rohit Goel | 15-09-2023
     * @param add
     * @return LMSUpdateWrapper.UpdateAddressDetails
     **/
    private LMSUpdateWrapper.UpdateAddressDetails createAddressWrapper(LMSUpdateWrapper.AddressDetails add) {
        LMSUpdateWrapper.UpdateAddressDetails updateAddress = new LMSUpdateWrapper.UpdateAddressDetails();
        updateAddress.addressDetails = cloneAddressDetails(add);
        return updateAddress;
    }
    /**
     * @description Clone address details to avoid mutating source data
     * @author
     * @param source
     * @return LMSUpdateWrapper.AddressDetails
     **/
    private LMSUpdateWrapper.AddressDetails cloneAddressDetails(LMSUpdateWrapper.AddressDetails source) {
        if (source == null) {
            return null;
        }
        LMSUpdateWrapper.AddressDetails target = new LMSUpdateWrapper.AddressDetails();
        target.landMark = source.landMark;
        target.addressType = source.addressType;
        target.country = source.country;
        target.addressLine1 = source.addressLine1;
        target.addressLine2 = source.addressLine2;
        target.addressLine3 = source.addressLine3;
        target.zipcode = source.zipcode;
        target.state = source.state;
        target.accomodationType = source.accomodationType;
        target.yearsInCurrentCity = source.yearsInCurrentCity;
        target.monthsInCurrentCity = source.monthsInCurrentCity;
        target.yearsInCurrentAddress = source.yearsInCurrentAddress;
        target.monthsInCurrentAddress = source.monthsInCurrentAddress;
        target.city = source.city;
        target.primaryAddress = source.primaryAddress;
        target.residenceType = source.residenceType;
        target.phoneNumber = source.phoneNumber;
        target.region = source.region;
        target.district = source.district;
        target.taluka = source.taluka;
        return target;
    }
    /**
     * @description Returns app parameter JSON
     * @author Rohit Goel | 07-31-2023
     * @return LMSUpdateWrapper.AppParameter
     **/
    private LMSUpdateWrapper.AppParameter getAppParameter() {
        LMSUpdateWrapper.AppParameter app = new LMSUpdateWrapper.AppParameter();
        app.productProcessor = getMetadataValue('Product_Processor');
        app.username = getMetadataValue('Username');
        app.productTypeCode = service.getProductCode().Product_Type_Code__c;
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            app.applicationNumber = relatedLoanApplicationList[0].Loan_Account_Number__c; // This is added for Assigning the loan account number to Applilcation Number
        } else{
            app.applicationNumber = getOpportunityInfo().Application_Number__c; // appNumber
        }
        app.branchCode = getOpportunityInfo().Branch__r.Branch_Code__c;
        app.moveToNextStageFlag = finalUpdate ? true : false;
        return app;
    }
     /**
     * @description Returns psl Category JSON
     * @author Rohit Goel | 26-02-2024
     * @return LMSUpdateWrapper.PSLCategory
     **/
    private List<LMSUpdateWrapper.PSLCategory> getPSLCategory(){
        LMSUpdateWrapper.PSLCategory pslData =new LMSUpdateWrapper.PSLCategory();
        for (Applicant__c app: allApplicants) {
            if(app.Applicant_Type__c ==GlobalConstants.APPLICANT){
                pslData.isPSLcategoryApplicable = String.isNotBlank(app.PSL_Category__c) && app.PSL_Category__c != GlobalConstants.PSL_CATEGORY_NON_PSL ? true : false;
                pslData.pslCriteria =String.isBlank(app.PSL_Category__c)?null:getMetadataValue(app.PSL_Category__c);
                pslData.pslCode =String.isBlank(app.Purpose_of_Loan__c)?null:getMetadataValue(app.Purpose_of_Loan__c);
                pslData.pslcategoryPRIType =String.isBlank(app.Allied_Activity_Details__c)?null:getMetadataValue(app.Allied_Activity_Details__c);
                pslData.pslcategoryBSR1AType =String.isBlank(app.Agriculture_Category__c)?null:getMetadataValue(app.Agriculture_Category__c);
                pslData.reasonforPSL =getMetadataValue('ok');
            }
        }
        return new List < LMSUpdateWrapper.PSLCategory > {
            pslData
        };
    }
    /**
     * @description Creating form data for DO details
     * @author Rohit Goel | 15-09-2023
     * @param cifNumber
     * @return List<LMSUpdateWrapper.DynamicFormDetails>
     **/
    /*
    private List < LMSUpdateWrapper.DynamicFormDetails > getDODetails() {
        LMSUpdateWrapper.DynamicFormDetails doDetails = new LMSUpdateWrapper.DynamicFormDetails();
        String doNumber = String.valueOf(getOpportunityInfo()?.DO_Number__c);
        Date doDate = getOpportunityInfo()?.DO_Issuance_Date__c;
        //Datetime dt = Datetime.now();
        DateTime convertedDateTime = DateTime.newInstanceGMT(doDate.year(), doDate.month(), doDate.day());
        String formattedDate = convertedDateTime.format('dd/MM/yyyy');
        Long epochTime = convertedDateTime.getTime();
        String taCode = String.valueOf(getOpportunityInfo()?.TA_Ref_No__c);
        String dealerCode = service.getAssetDetail()?.dealerDetails.dealer;
        String BECode =getOpportunityInfo()?.BE_Code__c;
        List<Payout__c> payoutDetail = [SELECT Id, Payout_Amount__c, Payout_Type__c, Total_Salesman_Payout__c, Net_Payout__c, Secondary_Lead_Source_Payout__c, Payout_Id__c, Plough_Back__c, Salesman_1_Code__c, Salesman_1_Payout__c, Salesman_2_Code__c, Salesman_2_Payout__c, Salesman_3_Code__c, Salesman_3_Payout__c, Salesman_4_Code__c, Salesman_4_Payout__c FROM Payout__c where Loan__c =: loanApplicationId  WITH SYSTEM_MODE LIMIT 1];
        doDetails.dynamicFormName = getMetadataValue('DO_DETAILS');
        // We are not throwing error in case no payout records are found. We will just add values as 0;
        // if (payoutDetail.size() == 0) {
        //     throw new GenericException(getMetadataValue('Payout_Error'), true);
        // }
        String assetUsage = service.getLoanAssetInfo()?.Asset_Usage__c;
        //LMSService service =new LMSService(getOpportunityInfo().Id);
        String businessVertical = productCode!=null ? productCode :service.getProductCode(getOpportunityInfo().Contract_Type__c, getOpportunityInfo().Sector__c);
        String contractType =  getOpportunityInfo().Contract_Type__c;
        // getOpportunityInfo().Sector__c == GlobalConstants.BLM_SECTOR ? getMetadataValue('CAR_Product_Code') : getMetadataValue('Product_Code');
        // businessVertical = businessVertical?.toLowerCase()?.capitalize();
        String constantKey ='INR~';
        String doString='';
        if(payoutDetail.size()>0){
            doString = '{\"payoutAmount\":\"' + constantKey+payoutDetail[0]?.Payout_Amount__c + '\",\"dealerCode\":\"'+dealerCode+'\",\"businessExecutive\":\"'+BECode+'\",\"Business_Vertical\":\"'+businessVertical+'\",\"payoutType\":\"' + payoutDetail[0]?.Payout_Type__c + '\",\"secondaryLeadSourceName\":\"' + getOpportunityInfo()?.Secondary_Lead_Source_Code_Name__c + '\",\"DO_Number\":\"' + doNumber + '\",\"netPayout\":\"' + constantKey+payoutDetail[0]?.Net_Payout__c + '\",\"totalSalesmanPayout\":\"' + constantKey+payoutDetail[0]?.Total_Salesman_Payout__c + '\",\"secondaryLeadSourcePayout\":\"' + constantKey+payoutDetail[0]?.Secondary_Lead_Source_Payout__c + '\",\"payoutId\":\"' + payoutDetail[0]?.Payout_Id__c + '\",\"Do_Date\":\"' + formattedDate + '\",\"ploughBack\":\"' + constantKey+payoutDetail[0]?.Plough_Back__c + '\",\"assetUsage\":\"'+assetUsage+'\",\"contractType\":\"' + contractType +'\",\"taCode\":\"' + taCode + '\",\"salesmanTable\":[{\"salesmanName\":\"' + payoutDetail[0]?.Salesman_1_Code__c + '\",\"salesmanPayout\":\"' + constantKey+payoutDetail[0]?.Salesman_1_Payout__c + '\"},{\"salesmanName\":\"' + payoutDetail[0]?.Salesman_2_Code__c + '\",\"salesmanPayout\":\"' + constantKey+payoutDetail[0]?.Salesman_2_Payout__c + '\"},{\"salesmanName\":\"' + payoutDetail[0]?.Salesman_3_Code__c + '\",\"salesmanPayout\":\"' +constantKey+ payoutDetail[0]?.Salesman_3_Payout__c + '\"},{\"salesmanName\":\"' + payoutDetail[0]?.Salesman_4_Code__c + '\",\"salesmanPayout\":\"' + constantKey+payoutDetail[0]?.Salesman_4_Payout__c + '\"}]}';
        }
        else{
            doString = '{\"payoutAmount\":\"' + constantKey+0 + '\",\"dealerCode\":\"'+dealerCode+'\",\"businessExecutive\":\"'+BECode+'\",\"Business_Vertical\":\"'+businessVertical+'\",\"payoutType\":\"' + null + '\",\"secondaryLeadSourceName\":\"' + getOpportunityInfo()?.Secondary_Lead_Source_Code_Name__c + '\",\"DO_Number\":\"' + doNumber + '\",\"netPayout\":\"' + constantKey+0 + '\",\"totalSalesmanPayout\":\"' + constantKey+0 + '\",\"secondaryLeadSourcePayout\":\"' + constantKey+0 + '\",\"payoutId\":\"' + null + '\",\"Do_Date\":\"' + formattedDate + '\",\"ploughBack\":\"' + constantKey+0 + '\",\"assetUsage\":\"'+assetUsage+'\",\"contractType\":\"' + contractType +'\",\"taCode\":\"' + taCode + '\",\"salesmanTable\":[{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' + constantKey+0 + '\"},{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' + constantKey+0 + '\"},{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' +constantKey+ 0 + '\"},{\"salesmanName\":\"' + null + '\",\"salesmanPayout\":\"' + constantKey+0 + '\"}]}';
        }
        // '{\"payoutAmount\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Payout_Amount__c : 0)+ '\",\"Business_Vertical\":\"Auto\",\"payoutType\":\"' + (payoutDetail !=null ? payoutDetail[0]?.Payout_Type__c : null) + '\",\"secondaryLeadSourceName\":\"' + getOpportunityInfo()?.Secondary_Lead_Source_Code_Name__c + '\",\"DO_Number\":\"' + doNumber + '\",\"netPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Net_Payout__c : 0) + '\",\"totalSalesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Total_Salesman_Payout__c : 0) + '\",\"secondaryLeadSourcePayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Secondary_Lead_Source_Payout__c : 0) + '\",\"payoutId\":\"' + (payoutDetail !=null ? payoutDetail[0]?.Payout_Id__c : null) + '\",\"Do_Date\":\"' + formattedDate + '\",\"ploughBack\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Plough_Back__c : 0) +
        // '\",\"taCode\":\"' + taCode + '\",\"salesmanTable\":[{\"salesmanName\":\"' +  (payoutDetail !=null ? payoutDetail[0]?.Salesman_1_Code__c : null) + '\",\"salesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_1_Payout__c : 0) + '\"},{\"salesmanName\":\"' +  (payoutDetail !=null ? payoutDetail[0]?.Salesman_2_Code__c : null) + '\",\"salesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_2_Payout__c : 0) +
        // '\"},{\"salesmanName\":\"' +  payoutDetail !=null ? payoutDetail[0]?.Salesman_3_Code__c : null + '\",\"salesmanPayout\":\"' +constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_3_Payout__c : 0) +
        // '\"},{\"salesmanName\":\"' +  payoutDetail !=null ? payoutDetail[0]?.Salesman_4_Code__c : null + '\",\"salesmanPayout\":\"' + constantKey+ (payoutDetail !=null ? payoutDetail[0]?.Salesman_4_Payout__c : 0) + '\"}]}';
        System.debug(LoggingLevel.INFO,'DDD ' + doString);
        doDetails.dynamicFormData = doString;
        return new List < LMSUpdateWrapper.DynamicFormDetails > {
            doDetails
        };
    }
    */
    /**
     * @description Creating form data for UCIC details
     * @author Rohit Goel | 15-09-2023
     * @param cifNumber
     * @return List<LMSUpdateWrapper.DynamicFormDetails>
     **/
    @TestVisible
    private List < LMSUpdateWrapper.DynamicFormDetails > getUCICDetails(String cifNumber) {
        LMSUpdateWrapper.DynamicFormDetails ucic = new LMSUpdateWrapper.DynamicFormDetails();
        ucic.dynamicFormName = getMetadataValue('UCIC_FORM');
        // Creating a map and then serializing it would be costly from performance perspective, hence directly creating the string below // JSON.serialize(JSON.serialize(Map<String,String>{ucic,ucicnumber}))
        String ucicString = '{\"ucicno\": \"' + cifNumber + '\"}';
        ucic.dynamicFormData = ucicString;
        return new List < LMSUpdateWrapper.DynamicFormDetails > {
            ucic
        };
    }
    /**
     * @description Creating form data for family details
     * @author abdul hussain | 15-09-2023
     * @param applicant
     * @return List<LMSUpdateWrapper.DynamicFormDetails>
     **/
    private List < LMSUpdateWrapper.DynamicFormDetails > getDynamicFormDetails(Applicant__c app, Party_Relationship__c relationshipRec) {
        Map<String, Address__c> addressMap = new Map<String, Address__c>();
        String relationStartDate = relationshipRec!= null ? relationshipRec.Relation_Start_Date__c !=null ? String.valueof(relationshipRec.Relation_Start_Date__c) : null : null;
        //String isRPGaruntor = relationshipRec!= null ? GlobalConstants.EMANDATE_PAYMENT_DISABLE : null;
        String isRPGaruntor = relationshipRec!= null ? relationshipRec.Type__c == GlobalConstants.AUTHORISED_SIGNATORY ? GlobalConstants.AS_VALUE: GlobalConstants.BO_VALUE : null;
        for(Address__c address : app.addresses__r){
            if(!addressMap.containsKey(address.Address_Type__c)){
                addressMap.put(address.Address_Type__c, address);
            }
        }
        String dateFormat = 'dd-MMM-yyyy';
        LMSUpdateWrapper.DynamicFormDetails familydetailForm = new LMSUpdateWrapper.DynamicFormDetails();

        familydetailForm.dynamicFormName = getMetadataValue('CUSTOMER_ADDITIONAL_DETAILS_FORM');
        // Creating a map and then serializing it would be costly from performance perspective, hence directly creating the string below // JSON.serialize(JSON.serialize(Map<String,String>{ucic,ucicnumber}))
        CustomerAdditionalDetailsWrapper cadWrapper = new CustomerAdditionalDetailsWrapper();
        cadWrapper.fatherName = app.Father_Name__c!=null ? app.Father_Name__c : '';
        cadWrapper.motherName = app.Mother_Name__c!=null ? app.Mother_Name__c : '';
        cadWrapper.spouseName = app.Spouse_Name__c!=null ? app.Spouse_Name__c : '';
        cadWrapper.entityCode = app.Posidex_Entity_Code__c != null ? app.Posidex_Entity_Code__c : '';
        cadWrapper.kycReviewDate = app.Loan__r.DO_Issuance_Date__c != null ? getFormattedDate(app.Loan__r.DO_Issuance_Date__c,dateFormat) : '';
        cadWrapper.riskRating = app.Risk_Rating__c != null ? app.Risk_Rating__c : '';
        cadWrapper.KYCPlaceOfDeclaration = getOpportunityInfo()?.Branch__r.Name != null ? getOpportunityInfo()?.Branch__r.Name : '';
        cadWrapper.KYCDateOfDeclaration = app.Loan__r.DO_Issuance_Date__c != null ? getFormattedDate(app.Loan__r.DO_Issuance_Date__c,dateFormat) : '';
        cadWrapper.KYCVerificationDate = app.Loan__r.DO_Issuance_Date__c != null ? getFormattedDate(app.Loan__r.DO_Issuance_Date__c,dateFormat) : '';
        cadWrapper.KYCEmployeeName = getOpportunityInfo()?.MMFSL_Executive_Name__c != null ? getOpportunityInfo()?.MMFSL_Executive_Name__c : '';
        cadWrapper.KYCEmployeeCode = getOpportunityInfo()?.BE_Code__c != null ? getOpportunityInfo()?.BE_Code__c : '';
        cadWrapper.KYCEmployeeDesignation = getMetadataValue('Business_Executive');
        cadWrapper.KYCVerificationBranch = getOpportunityInfo()?.Branch__r.Name != null ? getOpportunityInfo()?.Branch__r.Name : '';
        cadWrapper.rekycDueDate = app.Re_KYC_Due_Date__c != null ? getFormattedDate(app.Re_KYC_Due_Date__c,dateFormat) : '';
        cadWrapper.rekycflag = app.ReKYC_Required__c != null ? app.ReKYC_Required__c : null;
        cadWrapper.kycUpdatedDate = app.KYC_Updated_Date__c != null ? getFormattedDate(app.KYC_Updated_Date__c,dateFormat) : '';
        
        if(app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL){
            cadWrapper.KYCAttestationType = app.KYC_Mode__c!=null ? (app.KYC_Mode__c == 'Manual' ? '01':'05') : '';
            // NON-INDIVIDUAL - Added as part of MT-18708
            cadWrapper.CommencementDate = String.valueOf(app.Date_of_Incorporation__c);
            cadWrapper.WorkEmail = app.Company_Email_ID__c;
            cadWrapper.WorkMobileNumber = app.Mobile_Number__c;
            cadWrapper.CompanyIdentificationNumber = app.POB_CIN__c;
            cadWrapper.CompanyRegistrationNumber = app.POB_Registration_Number__c;
            cadWrapper.KYCEmployeeCKYCID  = app.Loan__r.cKYC_Employee_CKYC_ID__c;
            // NON-INDIVIDUAL - Added as part of MT-18708
        }
        else{
            cadWrapper.KYCAttestationType = app.KYC_Mode__c!=null ? (app.KYC_Mode__c == 'Manual' ? '03': (app.KYC_Mode__c == 'Aadhaar' ? '02' : (app.KYC_Mode__c == 'faceAuth' ? '02':'04'))) : '';
            // INDIVIDUAL - Added as part of MT-18708
            cadWrapper.ModeOfAadhaarVerification = app.cKYC_Mode_Of_Aadhaar_Verification__c;
            cadWrapper.PanVerified = app.PAN_ID_DV__c ? '1' : '0';
            cadWrapper.KYCEmployeeCKYCID  = app.Loan__r.cKYC_Employee_CKYC_ID__c;
            cadWrapper.ModeOfEKYC  = app.cKYC_Mode_Of_EKYC__c;
            cadWrapper.EkycOTPbased = app.cKYC_EKYC_OTP_Based__c;
            cadWrapper.AadhaarVerifiedFromDigilocker = app.cKYC_Aadhaar_Verified_From_Digilocker__c;
            if(app.Loan__r.cKYC_Employee_Designation__c != null){
                cadWrapper.KYCEmployeeDesignation = app.Loan__r.cKYC_Employee_Designation__c;
            }
            if(app.Verification_Date_as_per_CKYC__c != null){
                cadWrapper.KYCVerificationDate = String.ValueOf(app.Verification_Date_as_per_CKYC__c);
            }
            // Check if the subquery returned any records before accessing index 0
            if (app.Query_Verifications__r != null && !app.Query_Verifications__r.isEmpty()) {
                Query_Verification__c firstVerification = app.Query_Verifications__r[0];
                if(firstVerification.Third_Party_Reference_Taken__c != null){
                    cadWrapper.CorrespondenceAddressPhysicallyVerifiedbyThirdParty = firstVerification.Third_Party_Reference_Taken__c == 'Yes' ? '1' : '0';
                }
                cadWrapper.CorrespondenceAddressPhysicallyVerifiedbyREOfficial = firstVerification.FI_Outcome__c == 'Positive' ? '1' : '0';

            }
            //Added as part of MT-18708
        }
        cadWrapper.PermanentAddressProof = app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL?  GlobalConstants.OTHERS_VALUE : addressMap.containsKey(GlobalConstants.PERMANENT) ? addressMap.get(GlobalConstants.PERMANENT).Address_Proof_Type__c : null;
        cadWrapper.CorrespondenceAddressProof = addressMap.containsKey(GlobalConstants.CURRENT_ADDRESS_TYPE) ? addressMap.get(GlobalConstants.CURRENT_ADDRESS_TYPE).Address_Proof_Type__c : null;
        cadWrapper.RelationStartDate = relationStartDate != null ? relationStartDate : null;
		cadWrapper.isRPGuarantor = (isRPGaruntor != null)
                                    ? isRPGaruntor
                                    : (app.Applicant_Type__c == GlobalConstants.OTHERS ? 'Y' : null);
        cadWrapper.ProofOfIDSubmitted = app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL?  GlobalConstants.OTHERS_VALUE :null;
        cadWrapper.PEP_FLAG  = app.Politically_Exposed_Person__c == GlobalConstants.YES ? 'Y' : 'N';
        //Added as part of MT-9855 story - Aligned with Risk Categorisation API logic
        String kycModeKey = app.KYC_Mode__c != null ? 'NonFaceToFaceCustomers_' + spaceReplacer(app.KYC_Mode__c).left(17) : 'NonFaceToFaceCustomers';
        Risk_Categorisation_Parameter__mdt kycModeParam = Risk_Categorisation_Parameter__mdt.getInstance(kycModeKey);
        cadWrapper.NON_FACE_TO_FACE_FLAG = kycModeParam != null ? kycModeParam.Value__c : (Risk_Categorisation_Parameter__mdt.getInstance('NonFaceToFaceCustomers') != null ? Risk_Categorisation_Parameter__mdt.getInstance('NonFaceToFaceCustomers').Value__c : 'N');
        //String customerAdditionalDetailString = '{\"fatherName\": \"' + fatherName + '\",\"entityCode\":\"'+entityCode+'\",\"spouseName\": \"'+spouseName+'\",\"motherName\": \"'+motherName+'\",\"kycReviewDate\":\"'+kycReviewDate+'\",\"riskRating\":\"'+riskRating+'\",\"KYCDateOfDeclaration\":\"'+kycDateOfDeclaration+'\",\"KYCPlaceOfDeclaration\":\"'+kycPlaceOfDeclaration+'\",\"KYCVerificationDate\":\"'+kycVerificationDate+
        //    '\",\"KYCEmployeeName\":\"'+kycEmployeeName+'\",\"KYCEmployeeDesignation\":\"'+kycEmployeeDesignation+'\",\"KYCVerificationBranch\":\"'+kycVerificationBranch+'\",\"KYCEmployeeCode\":\"'+kycEmployeeCode+'\",\"KYCAttestationType\":\"'+kycAttestationType+'\"}';
        //String familyDetailString = '{\"fatherName\": \"' + fatherName + '\",\"entityCode\":\"'+entityCode+'\",\"spouseName\": \"'+spouseName+'\",\"motherName\": \"'+motherName+'\",\"kycReviewDate\":\"'+kycReviewDate+'\",\"riskRating\":\"'+riskRating+'\"}';
        familydetailForm.dynamicFormData = JSON.serialize(cadWrapper, true);

        return new List < LMSUpdateWrapper.DynamicFormDetails > {
            familydetailForm
        };
    }
    /**
     * @description Generating Communication Details object
     * @author Rohit Goel | 14-09-2023
     * @param app
     * @return LMSUpdateWrapper.CommunicationDetails
     **/
    private LMSUpdateWrapper.CommunicationDetails getCommunicationDetails(Applicant__c app) {
        list<LMSUpdateWrapper.PhoneNumber> phoneList = new list<LMSUpdateWrapper.PhoneNumber>(); // MT-14377 LMS Integration Changes for mapping Non-Individual, AS & BO
        LMSUpdateWrapper.CommunicationDetails comm = new LMSUpdateWrapper.CommunicationDetails();
        comm.preferredLanguage =app.Consent_Language_Preference__c; // UDBTEY-9271 Mapping Prferred Languages in the Address
        // MT-14377 LMS Integration Changes for mapping Non-Individual, AS & BO (Line 1015 to 1026)
        if (app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && app.Constitution__c != GlobalConstants.SOLE_PROPRIETOR) {
            comm.primaryEmailId = app.Company_Email_ID__c;
            phoneList = getPhoneDetails(app.Representative_Mobile_Number__c, true);
            comm.phoneNumber = phoneList;
        } else{
            comm.primaryEmailId = app.Email_Id__c;
            phoneList = getPhoneDetails(app.Mobile_Number__c, true);
            if(app.Alternate_Mobile_Number__c!=null){
                phoneList.addall(getPhoneDetails(app.Alternate_Mobile_Number__c, false));
            }
            comm.phoneNumber = phoneList;
        }
        return comm;
    }
     /**
     * @description Returns update family json
     * @author Krishna Chandra Talluri | 28-02-2024
     * @param app
     * @return LMSUpdateWrapper.updateFamily
     **/
    private LMSUpdateWrapper.UpdateFamily getFamilyDetails(Applicant__c app){
        LMSUpdateWrapper.UpdateFamily updateFamily =new LMSUpdateWrapper.UpdateFamily();
        updateFamily.noOfAdultDependents =Integer.ValueOf(getMetadataValue('Applicant'));
        updateFamily.noOfChildDependents =Integer.ValueOf(getMetadataValue('Applicant'));
        updateFamily.noOfDependentChildren =Integer.ValueOf(getMetadataValue('Applicant'));
        updateFamily.noOfDependents =Integer.ValueOf(getMetadataValue('Applicant'));
        List<LMSUpdateWrapper.UpdateFamilyDetails> updatedFamilyDetailsList = new List<LMSUpdateWrapper.UpdateFamilyDetails>();
        for(integer i =0; i<2; i++){
            LMSUpdateWrapper.UpdateFamilyDetails updatedFamilyDetails = new LMSUpdateWrapper.UpdateFamilyDetails();
            LMSUpdateWrapper.FamilyDetails familyDetailRec =new LMSUpdateWrapper.FamilyDetails();
            if(i ==0){
                familyDetailRec.dateOfBirth = getMetadataValue('Issue_Date');
                familyDetailRec.memberName =app.Mother_Name__c;
                familyDetailRec.relationship ='Mother';
            }
            else{
                familyDetailRec.dateOfBirth = getMetadataValue('Issue_Date');
                familyDetailRec.memberName =app.Father_Name__c;
                familyDetailRec.relationship ='Father';
            }
            // MT-2018 : To add details only if the father/mother name is not blank
            if(familyDetailRec.memberName != null){
                updatedFamilyDetails.familyDetails = familyDetailRec;
                updatedFamilyDetailsList.add(updatedFamilyDetails);
            }
        }
        updateFamily.updateFamilyDetails =updatedFamilyDetailsList;
        return updateFamily;
    }
    /**
     * @description Returns phone number JSON strucure using mobile number
     * @author Rohit Goel | 12-09-2023
     * @param mobileNumber
     * @return List<LMSWrapper.PhoneNumber>
     **/
    private List < LMSUpdateWrapper.PhoneNumber > getPhoneDetails(String mobileNumber, Boolean flag) {
        // if flag = true then we need to mark phone type as PRIMARY_MOBILE_NUMBER
        List < LMSUpdateWrapper.PhoneNumber > phoneNumber = new List < LMSUpdateWrapper.phoneNumber > ();
        LMSUpdateWrapper.PhoneNumber ph = new LMSUpdateWrapper.PhoneNumber();
        ph.phoneType = flag == true ? GlobalConstants.PRIMARY_MOBILE_NUMBER : GlobalConstants.MOBILE; // Defaulted error if not giving primary mobile number
        ph.extension = getMetadataValue('Extension'); ///'91'; // Defaulted
        ph.isdCode = '+' + getMetadataValue('Extension'); // Defaulted
        ph.phoneNumber = mobileNumber;
        ph.countryCode = 'IN'; // Defaulted
        phoneNumber.add(ph);
        return phoneNumber;
    }
    /**
     * @description Created the function to create instrument post approval section.
     * @author Rohit Goel | 02-01-2024
     * @return List<LMSUpdateWrapper.instrumentPostApprovalDetails>
     **/
    /*
    private List < LMSUpdateWrapper.instrumentPostApprovalDetails > getInstrumentPostApprovalDetails() {
        // For NACH, we choose banking detail record where UMRN number is populated whilst in case of PDC its always primary applicant banking detail record which is always 1
        // repaymentMode = getOpportunityInfo()?.Repayment_Mode__c;
        List < LMSUpdateWrapper.instrumentPostApprovalDetails > listInstrument = new List < LMSUpdateWrapper.instrumentPostApprovalDetails > ();
        LMSUpdateWrapper.instrumentPostApprovalDetails instrument = new LMSUpdateWrapper.instrumentPostApprovalDetails();
        // We need to discuss with Nandini how to send PDC Details
        instrument.instrumentType = getMetadataValue(getOpportunityInfo()?.Repayment_Mode__c); //Q Cash is valid value in picklist but only ACH and PDC are allowed
        // We can currently have only single applicant under application hence for Cash we are picking primary applicant LMS Number
        instrument.bpOrCustomerUri = getOpportunityInfo()?.Repayment_Mode__c != 'Cash' ? getBankingDetailInfo()?.Applicant__r?.LMS_Customer_Number__c : primaryLMSNumber;
        instrument.expiryDate = String.ValueOf(getRepaymentDetailInfo()?.Installment_End_Date__c);
        instrument.effectiveDate = String.valueOf(getRepaymentDetailInfo()?.First_EMI_Date__c);
        // We can currently have only single applicant under application hence for Cash we are picking primary applicant LMS Number
        instrument.receivedFromUri = getOpportunityInfo()?.Repayment_Mode__c != 'Cash' ? (getBankingDetailInfo()?.Applicant__r?.Applicant_Type__c == GlobalConstants.APPLICANT ? GlobalConstants.URI_PRIMARY_APPLICANT : GlobalConstants.URI_CO_APPLICANT) : GlobalConstants.URI_PRIMARY_APPLICANT;
        //id.instrumentDetailAutoDebit = getInstrumentDetailAutoDebit();
        if (instrument.instrumentType == 'NACH') {
            instrument.instrumentDetailNACH = getInstrumentDetailNACH();
        } else if(instrument.instrumentType == 'PDC'){
            //instrument.noOfInstallments=0; // // Q Find the mapping // Optional Test this
            //instrument.instrumentDetailPDC = getInstrumentDetailPDC(); // We are routing PDC cases as ACH as confirmed from Jaysheel
            instrument.instrumentType = 'NACH';
            instrument.instrumentDetailNACH = getInstrumentDetailNACH();
        }
        else if(instrument.instrumentType == 'CASH'){
            instrument.instrumentDetailCASH = getInstrumentDetailCASH();
        }
        listInstrument.add(instrument);
        // listInstrument.add(getInstrumentDetailSPDC()); // to add SPDC block
        return listInstrument;
    }
	*/
    /**
     * @description This method returns instrumentdetailsAutoDebit JSON
     * @author Rohit Goel | 06-08-2023
     * @return LMSUpdateWrapper.InstrumentDetailAutoDebit
     **/
    /*
    private LMSUpdateWrapper.InstrumentDetailNACH getInstrumentDetailNACH() {
        LMSUpdateWrapper.InstrumentDetailNACH nach = new LMSUpdateWrapper.InstrumentDetailNACH();
        nach.bankingLocation = 'IND' ;
        nach.verifiedBy = getMetadataValue('Verified_By');
        // nach.verificationStatus = String.isBlank(getBankingDetailInfo()?.UMRN_Number__c ) ? getMetadataValue('Verification_Status_Initiated')  : getMetadataValue('Verification_Status') ;// getMetadataValue('Verification_Status');
        nach.verificationStatus = getMetadataValue('Verification_Status_Initiated');
        nach.repaymentContribution = Integer.valueOf(getMetadataValue('Repayment_Contribution'));
        nach.repaymentTowards = (getMetadataValue('Repayment_Towards'));
        // nach.referenceNumber = getBankingDetailInfo()?.UMRN_Number__c;
        nach.nachCollectedType = Integer.valueOf(getMetadataValue('Collected_Type'));
        nach.mandateType = getMetadataValue('Mandate_Type');
        nach.mandateNature = getMetadataValue('Mandate_Nature');
        nach.ifscCode =  getBankingDetailInfo()?.Bank_Branch_Master__r.IFSC_Code__c;
        nach.custodianType = getMetadataValue('Custodian_Type');
        nach.bankCode =   getBankingDetailInfo()?.Bank_Branch_Master__r.Bank_Group__c;  // Bank_Code__c; Updated the field after discussion with swati
        nach.branchCode =   getBankingDetailInfo()?.Bank_Branch_Master__r.Branch_Code__c;
        nach.accountName = getBankingDetailInfo()?.Account_Holders_Name__c;
        nach.accountNumber = getBankingDetailInfo()?.Account_Number__c;
        nach.accountType = getMetadataValue(getBankingDetailInfo()?.Account_Type__c) !=null ?  getMetadataValue(getBankingDetailInfo()?.Account_Type__c) : 'SavingAccount';
        // nach.micrBased = 0;
        //nach.micrCode = '364012506' ;//  getBankingDetailInfo()?.Bank_Branch_Master__r.MICR_Code__c; // Q
        // NOTE - nachRegistrationType , barCode, accountSubType (All these 3 fields are optional)
        // UDBTEY - 7231 Sending double value of the offer emi as cap amount initiated
        LMSUpdateWrapper.CapAmountInitiated cap = new LMSUpdateWrapper.CapAmountInitiated();
        cap.baseValue = Double.valueOf(getRepaymentDetailInfo()?.Cap_Amount__c );
        cap.currencyCode = getMetadataValue('Currency_Code');
        cap.value = Double.valueOf(getRepaymentDetailInfo()?.Cap_Amount__c);
        cap.validCurrency = Boolean.valueOf(getMetadataValue('True_Flag'));
        nach.capAmountInitiated =cap;// getSanctionedAmount(Integer.valueOf(getOpportunityInfo()?.Offer_EMI__c)); // getRepaymentDetailInfo()?.Max_Instalment_Amount__c; //getSanctionedAmount(Integer.valueOf(getMetadataValue('Mandate_Amount'))); // getSanctionedAmount(80000); : Opportunity.Offer_EMI__c
        return nach;
    }
	*/
    /**
    * @description Created this function as part of UDBTEY - 9271 to generate bank details
    * @author Rohit Goel | 22-02-2024
    * @return LMSUpdateWrapper.BankDetails
    **/
    private LMSUpdateWrapper.BankDetails getBankDetails(Applicant__c applicant){

        LMSUpdateWrapper.BankDetails bankDetail;
        if(applicant.Banking_Details__r!=null && (applicant.Banking_Details__r).size() > 0 ){
            bankDetail = new LMSUpdateWrapper.BankDetails();
            Banking_Detail__c bankDetailRecord = applicant.Banking_Details__r[0];
            bankDetail.deleteFlag = false;
            bankDetail.isSalaryAccount = Boolean.valueOf(getMetadataValue('False_Flag'));
            bankDetail.bankCode = bankDetailRecord.Bank_Branch_Master__r.Bank_Group__c;
            bankDetail.branchCode = bankDetailRecord.Bank_Branch_Master__r.Branch_Code__c;
            bankDetail.accountNumber = bankDetailRecord.Account_Number__c;
            bankDetail.accountType = getMetadataValue(bankDetailRecord.Account_Type__c) !=null ?  getMetadataValue(bankDetailRecord.Account_Type__c) : 'SavingAccount';
            String accountType = ( getMetadataValue(bankDetailRecord.Account_Type__c) == 'SavingAccount' || getMetadataValue(bankDetailRecord.Account_Type__c) == 'CurrentAccount' )
                                 ? getMetadataValue('NREAccount') : null;
            bankDetail.accountSubType= accountType;
            bankDetail.sourceSystem = getMetadataValue('T24');
            bankDetail.bankDetailType = getMetadataValue('Manual');
            bankDetail.isConsiderForConsolidatedABB = getMetadataValue(bankDetailRecord.Account_Type__c) != 'OverDraftAccount' ? 0 : null;
            bankDetail.fileUploaded = Boolean.valueOf(getMetadataValue('True_Flag'));
            bankDetail.isSalaryAccountType = Boolean.valueOf(getMetadataValue('False_Flag'));
            bankDetail.isRepaymentAccount = Boolean.valueOf(getMetadataValue('True_Flag'));
            bankDetail.accountStatusType =getMetadataValue('Active');
            bankDetail.ifscCode =  bankDetailRecord.Bank_Branch_Master__r.IFSC_Code__c;
            bankDetail.bankDetailFile = getBankDetailFile();
        }
        return bankDetail;

    }
    /**
    * @description This method is to generate bank detail file
    * @author Rohit Goel | 24-02-2024
    * @return LMSUpdateWrapper.BankDetailFile
    **/
    private LMSUpdateWrapper.BankDetailFile getBankDetailFile() {
        LMSUpdateWrapper.BankDetailFile  bd =  new LMSUpdateWrapper.BankDetailFile();
        bd.evalPeriod = getMetadataValue('evalPeriod');
        return bd;
    }
    /**
     * @description This method is created to add PDC Section
     * @author Rohit Goel | 25-12-2023
     * @return LMSUpdateWrapper.instrumentDetailPDC
    private LMSUpdateWrapper.instrumentDetailPDC getInstrumentDetailPDC() {
        LMSUpdateWrapper.instrumentDetailPDC pdc = new LMSUpdateWrapper.instrumentDetailPDC();
        pdc.bankingLocation = 'IND' ;
        pdc.repaymentContribution = Integer.valueOf(getMetadataValue('Repayment_Contribution')); // #12
        pdc.repaymentTowards = (getMetadataValue('Repayment_Towards')); // #13
        //pdc.referenceNumber = getBankingDetailInfo()?.UMRN_Number__c;
        //pdc.nachCollectedType =  Integer.valueOf(getMetadataValue('Collected_Type'));
        pdc.mandateType = getMetadataValue('Mandate_Type'); //#8
        //pdc.mandateNature =getMetadataValue('Mandate_Nature');
        pdc.ifscCode =  getBankingDetailInfo()?.Bank_Branch_Master__r.IFSC_Code__c; // #6
        pdc.custodianType = getOpportunityInfo().Branch__r?.Custodian_Code__c; // This will be driven from master for PDC
        pdc.bankCode =  getBankingDetailInfo()?.Bank_Branch_Master__r.Bank_Group__c;// Bank_Code__c; //#7
        pdc.branchCode =   getBankingDetailInfo()?.Bank_Branch_Master__r.Branch_Code__c; //#5
        pdc.drwAcctName = getBankingDetailInfo()?.Account_Holders_Name__c; // #3
        pdc.drwAcctNumber = getBankingDetailInfo()?.Account_Number__c; // #4
        pdc.accountType ='SavingAccount';// getMetadataValue(getBankingDetailInfo()?.Account_Type__c); // #1
        pdc.micrBased = 0;
        //pdc.micrCode =   '364012506'; // getBankingDetailInfo()?.Bank_Branch_Master__r.MICR_Code__c;
        pdc.followRepaymentSchedule = 0; // #9
        pdc.pdcCollectedType = 1; //#11
        pdc.pdcType = 'EXTERNAL'; // #10
        pdc.paymentPlanPDC = getPaymentPlan(false); // Check this
        return pdc;
    }
    **/
    /**
     * @description This method returns instrumentdetailsCASH JSON
     * @author Bhavesh Sharma | 06-02-2023
     * @return LMSUpdateWrapper.instrumentdetailsCASH
     **/
    /*
    private LMSUpdateWrapper.InstrumentDetailCASH getInstrumentDetailCASH() {
        Repayment_Detail__c rd = getRepaymentDetailInfo();
        List<Repayment_Schedule__c> rs = [Select Amount__c FROM Repayment_Schedule__c WHERE Repayment_Detail__c = :rd.Id AND Is_Active__c = true  WITH SYSTEM_MODE ORDER BY Installment_Number__c LIMIT 1];
        LMSUpdateWrapper.InstrumentDetailCASH cash = new LMSUpdateWrapper.InstrumentDetailCASH();
        cash.repaymentContribution = Integer.valueOf(getMetadataValue('Repayment_Contribution'));
        cash.repaymentTowards = (getMetadataValue('Repayment_Towards'));
        cash.moneyFieldOne = getMoneyFieldOne(Integer.valueOf((!rs.isEmpty())?rs[0].Amount__c :null));
        return cash;
    }
	*/
    /**
     * @description This method returns moneyFieldOne JSON
     * @author Bhavesh Sharma | 06-02-2023
     * @return LMSUpdateWrapper.MoneyFieldOne
     **/
    @TestVisible
    private LMSUpdateWrapper.MoneyFieldOne getMoneyFieldOne(Integer value) {
        LMSUpdateWrapper.MoneyFieldOne  money = new LMSUpdateWrapper.MoneyFieldOne();
        money.currencyCode = getMetadataValue('Currency_Code');
        money.value = value;
        return money;
    }
    /**
     * @description Created this method to generate payment plan for both PDC and SPDC
     * @author Rohit Goel | 25-12-2023
     * @param isSPDC
     * @return List<LMSUpdateWrapper.PaymentPlanPDC>
    private List < LMSUpdateWrapper.PaymentPlanPDC > getPaymentPlan(Boolean isSPDC) {
        LMSUpdateWrapper.PaymentPlanPDC plan = new LMSUpdateWrapper.PaymentPlanPDC();
        plan.isForward = true;
        plan.numberOfPDC = getPDCDetails().size(); //isSPDC ? getSPDCDetails().size() : getPDCDetails().size();
        plan.seriesStartNumber = Integer.valueOf(getPDCDetails()[0].Cheque_Number__c); //Integer.valueOf(isSPDC ? getSPDCDetails()[0].Cheque_Number__c : getPDCDetails()[0].Cheque_Number__c)
        List < Document_Checklist__c > allDocs = getPDCDetails(); //isSPDC ? getSPDCDetails() : getPDCDetails()
        plan.paymentPlanDetailPDC = getPaymentPlanDetailPDC(allDocs, isSPDC);
        return new List < LMSUpdateWrapper.PaymentPlanPDC > {
            plan
        };
    }
    **/
    /**
     * @description Created this method to generate payment plan detail for both PDC and SPDC
     * In case of PDC we are sending emi amount whilst for SPDC we are marking it 0
     * @author Rohit Goel | 25-12-2023
     * @param allDocs
     * @param isSPDC
     * @return List<LMSUpdateWrapper.paymentPlanDetailPDC>
    private List < LMSUpdateWrapper.paymentPlanDetailPDC > getPaymentPlanDetailPDC(List < Document_Checklist__c > allDocs, Boolean isSPDC) {
        List < LMSUpdateWrapper.paymentPlanDetailPDC > listpaymentPlan = new List < LMSUpdateWrapper.paymentPlanDetailPDC > ();
        List < Repayment_Schedule__c > repayment = [SELECT Amount__c from Repayment_Schedule__c where Repayment_Detail__r.Loan_Application__c =: loanApplicationId and Is_Active__c = true order by Installment_Number__c LIMIT 5];
        Integer i = 0;
        for (Document_Checklist__c doc: allDocs) {
            LMSUpdateWrapper.paymentPlanDetailPDC detail = new LMSUpdateWrapper.paymentPlanDetailPDC();
            detail.instrumentDate = String.valueOf(doc.Cheque_Date__c); // TODO Check date format emi dates
            detail.installmentDate = String.valueOf(doc.Cheque_Date__c); // TODO Check date format emi dates // should also come from repayment schedule
            detail.instrumentNumber = Integer.valueOf(doc.Cheque_Number__c);
            LMSUpdateWrapper.InstrumentAmount amount = new LMSUpdateWrapper.InstrumentAmount();
            amount.value = isSPDC ? 0 : (repayment[i].Amount__c).round(System.RoundingMode.CEILING);
            detail.instrumentAmount = amount;
            listpaymentPlan.add(detail);
            i++;
        }
        return listpaymentPlan;
    }
    **/
    /**
     * @description This method is used to return sanctionedAmount JSON.
     * @author Rohit Goel | 06-08-2023
     * @param value
     * @return LMSUpdateWrapper.AmountWrapper
     **/
    private LMSUpdateWrapper.AmountWrapper getAmountWrapper(Integer value) {
        LMSUpdateWrapper.AmountWrapper sa = new LMSUpdateWrapper.AmountWrapper();
        sa.baseValue = value;
        sa.currencyCode = getMetadataValue('Currency_Code');
        sa.value = value;
        return sa;
    }
     /**
     * @description To get the Loan Asset Info
     * @author Abdul Hussain | 16-05-2024
     * @return Loan_Asset__c
     *
    private Loan_Asset__c getLoanAssetInfo() {
        if (loanAsset == null) {
            try {
                loanAsset = [SELECT Id,Variant__r.Asset_Master_Code__c,Dealer_Location__r.Location_Code__c,Variant__r.Asset_Type_Code__c,Variant__r.Asset_Type__c , Variant__r.Asset_Category_Code__c, Variant__r.Manufacturer_Code__c,Dealer_Location__r.Name, Dealer_Location__r.Dealer_Location_Code__c, Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Name, Asset_Cost__c, Variant__r.Name, Variant__r.Model__r.Name, Loan__r.Contract_Type__c, Variant__r.Model__r.Model_Code__c, Variant__r.Model__r.Make_Manufacturer__r.Dealer_Code__c, Variant__r.Model__r.Make_Manufacturer__r.Name, Variant__r.Model__r.Category__r.Name, Variant__r.Model__r.Category__r.Category_Code__c, Variant__r.Model__r.Make_Manufacturer__r.Business_Partner_Code__c, LMS_Collateral_Number__c,Asset_Usage__c FROM Loan_Asset__c where loan__c =: loanApplicationId WITH SYSTEM_MODE LIMIT 1];
            } catch (QueryException e) {
                throw new GenericException(getMetadataValue('Loan_Asset_Error'), true); // throwing generic exception with error code.
            }
        }
        return loanAsset;
    }*/
    /**
     * @description We are passing both applicant and co-applicant id in the query but we are picking only records where mandate is done, ideally it will be done against one record only ie against either applicant or co-applicant.
     * @author Rohit Goel | 06-14-2023
     * @return Banking_Detail__c
     **/
     //and UMRN_Number__c != null // Needs to be removed
     // We will have only 1 banking detail record under the applicant hence all the filters are removed.
   /*private Banking_Detail__c getBankingDetailInfo() {
        if (bDetail == null) {
            try {
                // if (repaymentMode == 'ACH') {
                //     bDetail = [SELECT Id, IFSC_Code__c, Applicant__r.Applicant_Type__c, Applicant__r.LMS_Customer_Number__c, Bank_Branch_Master__r.IFSC_Code__c, UMRN_Number__c, Account_Holders_Name__c, Account_Number__c, Account_Type__c, Bank_Branch_Master__r.Bank_Code__c, Bank_Branch_Master__r.Branch_Code__c, Bank_Branch_Master__r.MICR_Code__c
                //         from Banking_Detail__c where Applicant__c in: primaryApplicantId  WITH SYSTEM_MODE LIMIT 1
                //     ];
                // } else {
                //     bDetail = [SELECT Id, IFSC_Code__c, Applicant__r.Applicant_Type__c, Applicant__r.LMS_Customer_Number__c, Bank_Branch_Master__r.IFSC_Code__c, UMRN_Number__c, Account_Holders_Name__c, Account_Number__c, Account_Type__c, Bank_Branch_Master__r.Bank_Code__c, Bank_Branch_Master__r.Branch_Code__c, Bank_Branch_Master__r.MICR_Code__c
                //         from Banking_Detail__c where Applicant__c =: primaryApplicantId WITH SYSTEM_MODE LIMIT 1
                //     ];
                // }
                bDetail = [SELECT Id, IFSC_Code__c, Applicant__r.Applicant_Type__c, Applicant__r.LMS_Customer_Number__c, Bank_Branch_Master__r.IFSC_Code__c, UMRN_Number__c, Account_Holders_Name__c, Account_Number__c, Account_Type__c, Bank_Branch_Master__r.Bank_Code__c,
                           Bank_Branch_Master__r.Bank_Group__c,Bank_Branch_Master__r.Branch_Code__c, Bank_Branch_Master__r.MICR_Code__c, Mode_for_ACH_Mandate__c
                        from Banking_Detail__c where Applicant__c =: primaryApplicantId WITH SYSTEM_MODE LIMIT 1
                    ];
            } catch (QueryException e) {
                throw new GenericException('ER0019', true); // throwing generic exception with error code.
            }
        }
        return bDetail;
    }
    */
    /**
     * @description Returns customer parameter json
     * @author Rohit Goel | 07-31-2023
     * @param app
     * @return LMSUpdateWrapper.CustomerParameter
     **/
    private LMSUpdateWrapper.CustomerParameter getCustomerParameter(Applicant__c app) {
        LMSUpdateWrapper.CustomerParameter cp = new LMSUpdateWrapper.CustomerParameter();
        cp.partyRelationship = app.Applicant_Type__c == GlobalConstants.APPLICANT ? null :
                               app.Applicant_Type__c == GlobalConstants.OTHERS ?
                                   primaryApplicantPartyRelationshipMap.get(app.Id) :
                               getMetadataValue(app.Party_Relationship__c) != null ? getMetadataValue(app.Party_Relationship__c) : app.Party_Relationship__c;
        cp.partyRole = Integer.valueOf(getMetadataValue(app.Applicant_Type__c));
        // RG : We are checking constitution value as Individual for individuals else we will send customer type as non individuals
        cp.customerType = app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL ? getMetadataValue('Customer_Type_non_ind') : getMetadataValue('Customer_Type');
        cp.isExistingCustomer = 0; // app.LMS_Customer_Number__c !=null ? 1 : 0 ;
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            if(app.Applicant_Type__c == GlobalConstants.APPLICANT){
                cp.customerNumber = relatedLoanApplicationList[0].Applicant_LMS_Customer_Number__c != null ? relatedLoanApplicationList[0].Applicant_LMS_Customer_Number__c : null;
            } else if(app.Applicant_Type__c == GlobalConstants.CO_APPLICANT){
                cp.customerNumber = relatedLoanApplicationList[0].Co_Applicant_LMS_Customer_Number__c != null ? relatedLoanApplicationList[0].Co_Applicant_LMS_Customer_Number__c : null;
            } else if(app.Applicant_Type__c == GlobalConstants.GUARANTOR){
                cp.customerNumber = relatedLoanApplicationList[0].Guarantor_LMS_Customer_Number__c != null ? relatedLoanApplicationList[0].Guarantor_LMS_Customer_Number__c : null;
            } else if(app.Applicant_Type__c == GlobalConstants.OTHER_AT){
                cp.customerNumber = relatedLoanApplicationList[0].Customer_Details__c != null ? getCustomerNumberForRelatedApp(app, relatedLoanApplicationList[0].Customer_Details__c) : null;
            }
        } else{
            cp.customerNumber = app.LMS_Customer_Number__c != null ? app.LMS_Customer_Number__c : null;
        }
        cp.hostCifNumber = app.CIF_Number__c;
        // uncommented as part of MT-2018
        cp.customerReferenceNumber = app.Applicant_Id__c;
        return cp;
    }

    /**
     * @description This method is created to populate the primary applicant party relationship map
     * @author Deepesh Bansal | 05-02-2026
     * @return String
     **/
    private String getCustomerNumberForRelatedApp(Applicant__c app, String customerDetail) {
        Map<String, String> customerDetailsMap = new Map<String, String>();
        if(app?.Applicant_Id__c != null){
            customerDetailsMap = (Map<String, String>)JSON.deserialize((String)customerDetail, Map<String, String>.class);
            return customerDetailsMap.get(app.Applicant_Id__c);
        }
        return null;
    }

    /**
     * @description This method is created to populate the primary applicant party relationship map.
     * When the primary applicant is Individual, the _II suffixed metadata records (e.g. PR_DIRECTOR_II → Director_ASBO_II)
     * are used. When the primary is Non-Individual, the existing _ASBO records (e.g. PR_DIRECTOR → Director_ASBO) are used.
     * @author Abdul Hussain | 27-01-2026
     * @return void
     **/
    private void populatePrimaryApplicantPartyRelationshipMap() {
        if (primaryApplicantPartyRelationshipMap != null && !primaryApplicantPartyRelationshipMap.isEmpty()) {
            return;
        }
        //relatedPartyRelationshipMap = service.getPartyRelatioships();
        otherApplicantPartyRelationshipMap = service.getRelatedPartyRelatioships();
        primaryApplicantPartyRelationshipMap = new Map<Id, String>();
        Boolean isPrimaryIndividual = primaryApplicantRec != null && primaryApplicantRec.Entity_Type__c != GlobalConstants.NON_INDIVIDUAL;
		applicantPrimaryPartyRelationshipRecordMap = new Map<Id, Party_Relationship__c>();
        for (Applicant__c app : allApplicants) {
            String resolvedRelationship = null;
            List<Party_Relationship__c> partyRelationships = otherApplicantPartyRelationshipMap.get(app.Id);
            Party_Relationship__c selectedRelationship = null;
            if (partyRelationships != null && !partyRelationships.isEmpty()) {
                for (Party_Relationship__c relationshipRec : partyRelationships) {
                    if (relationshipRec.Is_Primary__c) {
                        selectedRelationship = relationshipRec;
                        applicantPrimaryPartyRelationshipRecordMap.put(relationshipRec.Related_Party__c,relationshipRec);
                        break;
                    }
                }
            }

            if (selectedRelationship != null) {
                String relationshipWithEntity = selectedRelationship.Relationship_with_Entity__c;
                String metadataKey = isPrimaryIndividual ? 'PR_' + relationshipWithEntity + '_II' : 'PR_' + relationshipWithEntity;
                String metadataRelationship = getMetadataValue(metadataKey);
                resolvedRelationship = metadataRelationship != null ? metadataRelationship : relationshipWithEntity;
                primaryApplicantPartyRelationshipMap.put(app.Id, resolvedRelationship);
            }
            //primaryApplicantPartyRelationshipMap.put(app.Id, resolvedRelationship);
        }

    }
    /**
     * @description This method is created to fetch repayment detail information
     * @author Rohit Goel | 06-08-2023
     * @return Repayment_Detail__c
     **/
    private Repayment_Detail__c getRepaymentDetailInfo() {
        if (rd == null) {
            try {
                rd = [SELECT id, Due_Day__c, Installment_Mode__c, Installment_Type__c, Interest_Charge_Type__c,
                      Installment_Based_On__c, Rate__c, First_Installment_Month__c, Repayment_Frequency__c, Tenure_in_months__c,
                      Finance_Amount__c, Installment_End_Date__c, Cap_Amount__c, First_EMI_Date__c,Broken_Period_Adjustment__c, Graded_Based_On__c,
                      Moratorium__c,Moratorium_Handling__c,Moratorium_Days__c,Moratorium_Type__c
                      from Repayment_Detail__c
                      where Loan_Application__c =: loanApplicationId WITH SYSTEM_MODE order by lastmodifieddate desc limit 1];
            } catch (QueryException e) {
                throw new GenericException('ER0020', true); // throwing generic exception with error code.
            }
        }
        return rd;
    }
    /**
    * @description Added this method to fetch the SPDC details but as part of this MVP this will be done manually into LMS.
    * @author Rohit Goel | 22-01-2024
    * @return List<Document_Checklist__c>
    private List < Document_Checklist__c > getSPDCDetails() {
        if (spdcDetails == null) {
            try {
                Id docMasterID = [SELECT Id from Document_Master__c where Document_Name__c =: getMetadataValue('Security_Post_Dated_Cheque') WITH SYSTEM_MODE LIMIT 1]?.Id;
                System.debug('$$$ docMaster ' + docMasterID);
                if (String.isBlank(docMasterID)) {
                    throw new GenericException(getMetadataValue('SPDC_Master_Error'), true);
                }
                Id docId = [SELECT ID from Document_Checklist__c where Document_Master__c =: docMasterID and Loan__c =: loanApplicationId WITH SYSTEM_MODE LIMIT 1]?.Id;
                System.debug('$$$2 child Doc ' + docId);
                if (String.isBlank(docId)) {
                    throw new GenericException(getMetadataValue('SPDC_Record_Error'), true);
                }
                spdcDetails = [SELECT id, Cheque_Number__c, Cheque_Date__c, SPDC_Account_Holder_Name__c, SPDC_Account_Number__c, SPDC_Account_Type__c, SPDC_Bank_Name__c, SPDC_Branch__c, SPDC_Entry_Checker__c, SPDC_IFSC_Code__c from Document_Checklist__c where Related_Document_Checklist__c =: docId WITH SYSTEM_MODE order by Cheque_Number__c asc];
                System.debug('$$$3 allDoc ' + spdcDetails);
            } catch (QueryException e) {
                throw new GenericException('ER0020', true); // throwing generic exception with error code.
            }
        }
        return spdcDetails;
    }
    **/
    /**
    * @description Added this method to fetch the PDC instrument details
    * @author Rohit Goel | 22-01-2024
    * @return List<Document_Checklist__c>
    **/
    /*private List < Document_Checklist__c > getPDCDetails() {
        if (pdcDetails == null) {
            try {
                Id docMasterID = [SELECT Id from Document_Master__c where Document_Name__c =: getMetadataValue('Post_Dated_Cheque') WITH SYSTEM_MODE LIMIT 1]?.Id;
                if (String.isBlank(docMasterID)) {
                    throw new GenericException(getMetadataValue('PDC_Master_Error'), true);
                }
                Id docId = [SELECT ID from Document_Checklist__c where Document_Master__c =: docMasterID and Loan__c =: loanApplicationId WITH SYSTEM_MODE LIMIT 1]?.Id;
                if (String.isBlank(docId)) {
                    throw new GenericException(getMetadataValue('PDC_Record_Error'), true);
                }
                pdcDetails = [SELECT id, Cheque_Number__c, Cheque_Date__c from Document_Checklist__c where Related_Document_Checklist__c =: docId WITH SYSTEM_MODE order by Cheque_Number__c asc];
            } catch (QueryException e) {
                throw new GenericException('ER0020', true); // throwing generic exception with error code.
            }
        }
        return pdcDetails;
    }*/
    /**
     * @description return person info json
     * @author Rohit Goel | 07-31-2023
     * @param app
     * @return LMSUpdateWrapper.PersonInfo
     **/
    private LMSUpdateWrapper.PersonInfo getPersonInfo(Applicant__c app) {
        LMSUpdateWrapper.PersonInfo pi = new LMSUpdateWrapper.PersonInfo();
        pi.salutation = getMetadataValue(app.Title__c) != null ? getMetadataValue(app.Title__c) : app.Title__c;
        pi.middleName = app.Middle_Name__c;
        pi.maritalStatus = app.Marital_Status__c != null ? (getMetadataValue(app.Marital_Status__c) == null ? app.Marital_Status__c : getMetadataValue(app.Marital_Status__c)) : null;
        pi.lastName = app.Last_Name__c;
        pi.firstName = app.First_Name__c;
        pi.gender = getMetadataValue(app.Gender__c) != null ? getMetadataValue(app.Gender__c) : app.Gender__c; // RG : UDBTEY - 3819 Gender LOV's are chagned.
        pi.dateOfBirth = String.valueOf(app.Date_of_Birth__c);
        pi.customerCategoryCode = app.Category__c != null ? getMetadataValue(app.Category__c) : null;
        pi.constitutionCode = getMetadataValue('Individual_Constitution_code'); // these fields will be required in case you are creating new applicant as part of update api, hence sending them again
        pi.residentType = app.Residential_Status__c !=null ? app.Residential_Status__c =='Resident' ? getMetadataValue('Resident') : getMetadataValue('Non_Resident_Indian') :null ; // these fields will be required in case you are creating new applicant as part of update api, hence sending them again
        pi.nationality = getMetadataValue('Nationality'); // these fields will be required in case you are creating new applicant as part of update api, hence sending them again
        // Added this as a part of MT-10951
        pi.customerSegment = app.Customer_Type__c != null ? getMetadataValue('Accepted_Customer_Type') != null ? getMetadataValue('Accepted_Customer_Type').split(';').contains(app.Customer_Type__c) == true ? app.Customer_Type__c : '' : '' : ''; // these fields will be required in case you are creating new applicant as part of update api, hence sending them again
        for(Address__c add :applicationAddress){
            if(add.Applicant__c ==app.Id && add.Address_Type__c =='Current'){
                pi.householdType =add.Ownership__c;
            }
        }
        // pi.householdNumber = getMetadataValue('House_Number');
        //added as part of MT-2018
        pi.householdNumber = String.valueOf(householdNumber);
        houseHoldNumber++; // incremented for the nex applicant
        // pi.dynamicFormDetails = getUCICDetails(app.CIF_Number__c);
        pi.dynamicFormDetails = app.Applicant_Type__c == GlobalConstants.OTHERS ?
            					getDynamicFormDetails(app, applicantPrimaryPartyRelationshipRecordMap.get(app.Id)) : getDynamicFormDetails(app, null);
        //pi.dynamicFormDetails = getDynamicFormDetails(app, null);
        String ecmId = Service.getPhotoECMId(app.Id);
        if(ecmId!= null){
            LMSUpdateWrapper.ImageDetails imagedata =new  LMSUpdateWrapper.ImageDetails();
            imagedata.reference =ecmId;
            pi.imageDetails =imagedata;
        }
        return pi;
    }
    /**
     * @description Generating NonIndCust section. As part of current MVP we are not sending Non Individual cutomer
     * @author Rohit Goel | 15-09-2023
     * @param app
     * @return LMSUpdateWrapper.NonIndvCust
     *
    private LMSUpdateWrapper.NonIndvCust getNonIndCust(Applicant__c app) {
        LMSUpdateWrapper.NonIndvCust nonInd = new LMSUpdateWrapper.NonIndvCust();
        LMSUpdateWrapper.InstitutionInfo ii = new LMSUpdateWrapper.InstitutionInfo();
        ii.instName = app.Entity_Name__c;
        ii.incorporationDate = app.Date_of_Incorporation__c; //String.valueOf(app.Date_of_Incorporation__c) ; // Issues with this
        ii.registrationType = 'Non_Listed'; //
        ii.constitution = 'PROPFERM'; //getMetadataValue('Individual_Constitution_code');
        ii.industryClasfctn = 'EconSect'; // Need more iformation
        ii.industry = getMetadataValue('NA_Others'); // Always send others
        nonInd.institutionInfo = ii;
        nonInd.dynamicFormDetails = getUCICDetails(app.CIF_Number__c);
        //nonInd.contactPerson = getContactPersonDetails(app);
        return nonInd;
    }*/
    /*
     * @description Returns UpdNonIndvCust wrapper for non-individual customer details
     * @author System
     * @param app
     * @return LMSUpdateWrapper.UpdNonIndvCust
     **/
    public LMSUpdateWrapper.UpdNonIndvCust getNonIndividualCutomerDetails(Applicant__c app) {
        if(relatedPartyRelationshipMap.values() != null){
            relatedPartyRelationshipMap = service.getPartyRelatioships();
        }
        List<Party_Relationship__c> relatedPartyRelationshipList;
        relatedPartyRelationshipList = relatedPartyRelationshipMap.containsKey(app.Id) != null ? relatedPartyRelationshipMap.get(app.Id) : new List<Party_Relationship__c>();
        LMSUpdateWrapper.UpdNonIndvCust updNonInd = new LMSUpdateWrapper.UpdNonIndvCust();
        LMSUpdateWrapper.InstitutionInfo ii = new LMSUpdateWrapper.InstitutionInfo();
        ii.instName = app.Entity_Name__c;
        if(app.Date_of_Incorporation__c != null) {
            ii.incorporationDate = app.Date_of_Incorporation__c;
        }
        ii.registrationType = getMetadataValue('Non_Listed_Registration_Type');
        ii.constitution = app.Constitution__c;
        ii.industryClasfctn = getMetadataValue('Industry_Classification');
        ii.industry = app.Industry__c;
        //Added as part of MT-9855 story
        if (app.Business_Turnover__c != null) {
            LMSUpdateWrapper.AmountValue turnOver = new LMSUpdateWrapper.AmountValue();
            turnOver.currencyCode = getMetadataValue('Currency_Code');
            turnOver.value = app.Business_Turnover__c;
            ii.turnOver = turnOver;
        }
        //Added as part of MT-16978 story MT-16881
        if(app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR) {
            ii.natureOfBusiness = app.Customer_Sub_Segment__c;
        } else {
        ii.natureOfBusiness = app.Nature_of_Business__c;
        } //ended as part of MT-16978 story
        ii.businessCategory = app.Business_Category__c;
        ii.legalEntityIdentifier = app.LEI_code__c;
        updNonInd.institutionInfo = ii;
        updNonInd.dynamicFormDetails = getDynamicFormDetails(app,null);
        if(app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR){
            updNonInd.contactPerson = getContactPersonDetailsForSoleProperitor(app);
        }else{
            updNonInd.contactPerson = getContactPersonDetails(relatedPartyRelationshipList);
        }
        //updNonInd.dynamicFormDetails =null;
        updNonInd.partners = getPartnersDetails(relatedPartyRelationshipList);
        if(app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR){
            updNonInd.directors =  getDirectorDetailsForSoleProperitor(app);
        }else{
            updNonInd.directors = getDirectorDetails(relatedPartyRelationshipList);
        }
        updNonInd.beneficialOwners = getBeneficialOwnerDetails(relatedPartyRelationshipList);
        return updNonInd;
    }
    /**
     * @description Identifies BO applicants that should move under beneficialOwners block.
     * @param app Applicant record
     * @return Boolean
     **/
    private Boolean isNonIndividualBeneficialOwnerApplicant(Applicant__c app) {
        if (app == null || app.Entity_Type__c != GlobalConstants.NON_INDIVIDUAL || app.Applicant_Type__c != GlobalConstants.OTHER_AT) {
            return false;
        }
        Party_Relationship__c relationshipRec = applicantPrimaryPartyRelationshipRecordMap.get(app.Id);
        return relationshipRec != null && relationshipRec.Type__c == GlobalConstants.BENEFEICARY_OWNER;
    }
    private static final String BO_ADDITIONAL_DETAILS_FORM = 'BO_ADDITIONAL_DETAILS';

    /**
     * @description Builds the BO_ADDITIONAL_DETAILS dynamic form (Host CIF Number and Entity Code)
     *              for Beneficial Owner and Authorized Signatory. MT-17424
     * @param app Applicant record of the BO / Authorized Signatory
     * @return LMSUpdateWrapper.DynamicFormDetails, or null when both values are blank
     **/
    private LMSUpdateWrapper.DynamicFormDetails getHostCifAndEntityForm(Applicant__c app) {
        if (app == null || (String.isBlank(app.CIF_Number__c) && String.isBlank(app.Posidex_Entity_Code__c))) {
            return null;
        }
        LMSUpdateWrapper.DynamicFormDetails form = new LMSUpdateWrapper.DynamicFormDetails();
        form.dynamicFormName = BO_ADDITIONAL_DETAILS_FORM;
        form.dynamicFormData = JSON.serialize(new Map<String, String>{
            'hostcifno' => app.CIF_Number__c != null ? app.CIF_Number__c : '',
            'entityno'  => app.Posidex_Entity_Code__c != null ? app.Posidex_Entity_Code__c : ''
        });
        return form;
    }

    /**
     * @description Build beneficialOwners block for Non-Individual customer.
     * @param partyRelationshipList Relationships for the parent entity.
     * @return List<LMSUpdateWrapper.BeneficialOwner>
     **/
    private List<LMSUpdateWrapper.BeneficialOwner> getBeneficialOwnerDetails(List<Party_Relationship__c> partyRelationshipList){
        List<LMSUpdateWrapper.BeneficialOwner> beneficialOwners = new List<LMSUpdateWrapper.BeneficialOwner>();
        if (partyRelationshipList == null || partyRelationshipList.isEmpty()) {
            return null;
        }
        for (Party_Relationship__c relationshipRec : partyRelationshipList) {
            if (relationshipRec.Type__c != GlobalConstants.BENEFEICARY_OWNER) {
                continue;
            }
            Applicant__c boRecord = applicantMap.get(relationshipRec.Related_Party__c);
            if (boRecord == null) {
                continue;
            }
            LMSUpdateWrapper.BeneficialOwner owner = new LMSUpdateWrapper.BeneficialOwner();
            owner.gender = boRecord.Gender__c;
            owner.salutationType = boRecord.Title__c;
            owner.firstName = String.isNotBlank(boRecord.First_Name__c) ? boRecord.First_Name__c : boRecord.Applicant_Full_Name__c;
            owner.middleName = boRecord.Middle_Name__c;
            owner.lastName = boRecord.Last_Name__c;
            owner.dateOfBirth = boRecord.Date_of_Birth__c != null ? String.valueOf(boRecord.Date_of_Birth__c) : null;
            owner.nationality = boRecord.Nationality__c;
            owner.emailAddress = boRecord.Email_Id__c;
            owner.holdingPercentage = relationshipRec.Controlling_Ownership__c;
            owner.referenceNumber = boRecord.CIF_Number__c; //MT-17424 MT-18078 changes
            List<LMSUpdateWrapper.UpdateIdentificationDetails> updateIdentificationDetails = getPersonIndentificationDetails(boRecord);
            List<LMSUpdateWrapper.IdentificationDetails> identificationDetails = new List<LMSUpdateWrapper.IdentificationDetails>();
            if(updateIdentificationDetails != null && !updateIdentificationDetails.isEmpty()){
                for(LMSUpdateWrapper.UpdateIdentificationDetails updateIdDetails : updateIdentificationDetails){
                    if(updateIdDetails.identificationDetails != null){
                        identificationDetails.add(updateIdDetails.identificationDetails);
                    }
                }
            }
            owner.identificationDetails = identificationDetails.isEmpty() ? null : identificationDetails;
            owner.addressDetails = apltoAddMap.containsKey(boRecord.Id) ? apltoAddMap.get(boRecord.Id) : null;
            owner.dynamicForm = getHostCifAndEntityForm(boRecord); // MT-17424
            beneficialOwners.add(owner);
        }
        return beneficialOwners.isEmpty() ? null : beneficialOwners;
    }
    /**
     * @description Adding contact person details
     * @author Krishna Chandra Talluri | 06-01-2026
     * @param List<Party_Relationship__c>
     * @return List<LMSUpdateWrapper.ContactPerson>
     **/
    public List < LMSUpdateWrapper.ContactPerson > getContactPersonDetails(List<Party_Relationship__c> partyRelationshipList) {
        List < LMSUpdateWrapper.ContactPerson > con = new List < LMSUpdateWrapper.ContactPerson > ();
        if(partyRelationshipList != null && !partyRelationshipList.isEmpty()){
            for(Party_Relationship__c relationshipRec : partyRelationshipList){
                if(relationshipRec.Type__c == GlobalConstants.AUTHORISED_SIGNATORY){
                    Applicant__c asRecord = new Applicant__c();
                    asRecord = applicantMap.get(relationshipRec.Related_Party__c);
                    LMSUpdateWrapper.ContactPerson person = new LMSUpdateWrapper.ContactPerson();
                    person.gender = asRecord.Gender__c;
                    person.salutationType = asRecord.Title__c;
                    person.firstname = asRecord.First_Name__c;
                    person.middleName = asRecord.Middle_Name__c;
                    person.lastName = asRecord.Last_Name__c;
                    person.position = GlobalConstants.OWNER; // for now defaulting to Owner need to check whether we have any relavent field for this
                    person.phoneNumber = getPhoneDetails(asRecord.Mobile_Number__c, false);
                    person.primaryContact = True;
                    LMSUpdateWrapper.DynamicFormDetails asForm = getHostCifAndEntityForm(asRecord); // MT-17424
                    if (asForm != null) {
                        person.dynamicFormDetails = new LMSUpdateWrapper.DynamicFormDetails[]{ asForm };
                    }
                    person.corporateSignatoryFlag = GlobalConstants.YES.toUpperCase();
                    person.dateOfBirth = asRecord.Date_of_Birth__c != null ? String.valueOf(asRecord.Date_of_Birth__c) : null;
                    if (apltoAddMap.containsKey(asRecord.Id)) {
                        person.addressDetails = apltoAddMap.get(asRecord.Id);
                    }
                    con.add(person);
                }
            }
        }
        return con;
    }

    /**
     * @description Adding contact person details for Sole Prop
     * @author Abdul Hussain | 06-01-2026
     * @param Applicant__c
     * @return List<LMSUpdateWrapper.ContactPerson>
     **/
    public List < LMSUpdateWrapper.ContactPerson > getContactPersonDetailsForSoleProperitor(Applicant__c applicantRecord) {
        List < LMSUpdateWrapper.ContactPerson > con = new List < LMSUpdateWrapper.ContactPerson > ();
        LMSUpdateWrapper.ContactPerson person = new LMSUpdateWrapper.ContactPerson();
        person.gender = applicantRecord.Gender__c;
        person.salutationType = applicantRecord.Title__c;
        person.firstname = applicantRecord.First_Name__c;
        person.middleName = applicantRecord.Middle_Name__c;
        person.lastName = applicantRecord.Last_Name__c;
        person.position = GlobalConstants.OWNER; // for now defaulting to Owner need to check whether we have any relavent field for this
        person.phoneNumber = getPhoneDetails(applicantRecord.Mobile_Number__c, false);
        person.primaryContact = True;
        //person.dynamicFormDetails = getDynamicFormDetails(applicantRecord, null);
        person.corporateSignatoryFlag = GlobalConstants.YES.toUpperCase();
        person.dateOfBirth = applicantRecord.Date_of_Birth__c != null ? String.valueOf(applicantRecord.Date_of_Birth__c) : null;
        if(apltoAddMap.containsKey(applicantRecord.Id)) {
            person.addressDetails = apltoAddMap.get(applicantRecord.Id);
        }
        con.add(person);

        return con;
    }

    /**
     * @description Adding Director details for Sole Prop
     * @author Krishna Chandra Talluri | 07-01-2026
     * @param List<Party_Relationship__c>
     * @return List<LMSUpdateWrapper.Director>
     **/
    public List<LMSUpdateWrapper.Director> getDirectorDetails(List<Party_Relationship__c> partyRelationshipList){
        List <LMSUpdateWrapper.Director> directorsList = new List < LMSUpdateWrapper.Director> ();
        if(partyRelationshipList != null && !partyRelationshipList.isEmpty()){
            for(Party_Relationship__c relationshipRec : partyRelationshipList){
                if(relationshipRec.Type__c == GlobalConstants.BENEFEICARY_OWNER && relationshipRec.Relationship_with_Entity__c != GlobalConstants.PARTNER){
                    Applicant__c boRecord = new Applicant__c();
                    boRecord = applicantMap.get(relationshipRec.Related_Party__c);
                    LMSUpdateWrapper.Director director = new LMSUpdateWrapper.Director();
                    director.directorType ='Managing';//need to check whether we have any field for mapping
                    director.gender = boRecord.Gender__c;
                    director.salutationType = boRecord.Title__c;
                    director.firstName = boRecord.Applicant_Full_Name__c;
                    director.designation = relationshipRec.Relationship_with_Entity__c;
                    // TODO: mapping need to change once discussed with business
                    director.qualificationType = 'GRADUATION';
                    director.isContactPerson = False;
                    director.uniqueIDNumber =relationshipRec.Name;
                    director.nationality = boRecord.Nationality__c;
                    director.dateOfBirth = boRecord.Date_of_Birth__c != null ? String.valueOf(boRecord.Date_of_Birth__c) : null;
                    //director.dynamicFormDetails = getDynamicFormDetails(boRecord, relationshipRec);
                    List<LMSUpdateWrapper.UpdateIdentificationDetails> identificationDetailsList = getPersonIndentificationDetails(boRecord);
                    List<LMSUpdateWrapper.IdentificationDetails> identificationDetails = new List<LMSUpdateWrapper.IdentificationDetails>();
                    if(identificationDetailsList != null && !identificationDetailsList.isEmpty()){
                        for(LMSUpdateWrapper.UpdateIdentificationDetails updateIdDetails : identificationDetailsList){
                            if(updateIdDetails.identificationDetails != null){
                                identificationDetails.add(updateIdDetails.identificationDetails);
                            }
                        }
                    }
                    director.identificationDetails = identificationDetails.isEmpty() ? null : identificationDetails;
                    if (apltoAddMap.containsKey(boRecord.Id)) {
                        director.addressDetails = apltoAddMap.get(boRecord.Id);
                    }
                    directorsList.add(director);
                }
            }
        }
        if(directorsList != null && !directorsList.isEmpty()){
            return directorsList;
        }
        else{
            return null;
        }
    }


    /**
     * @description Adding Director details for Sole Prop
     * @author Abdul Hussain | 06-02-2026
     * @param List<Party_Relationship__c>
     * @return List<LMSUpdateWrapper.Director>
     **/
    public List<LMSUpdateWrapper.Director> getDirectorDetailsForSoleProperitor(Applicant__c applicantRecord){
        List <LMSUpdateWrapper.Director> directorsList = new List < LMSUpdateWrapper.Director> ();

            Applicant__c boRecord = applicantMap.get(applicantRecord.Id);
            LMSUpdateWrapper.Director director = new LMSUpdateWrapper.Director();
            director.directorType = GlobalConstants.PROPRIETOR;
            director.gender = boRecord.Gender__c;
            director.salutationType = boRecord.Title__c;
            director.firstName = boRecord.First_Name__c;
            if(boRecord.Middle_Name__c != null){
                director.middleName = boRecord.Last_Name__c;
            }
            director.lastName = boRecord.Last_Name__c;
            director.designation = GlobalConstants.PROPRIETOR;
            // TODO: mapping need to change once discussed with business
            director.qualificationType = 'GRADUATION';
            director.isContactPerson = False;
            director.uniqueIDNumber = boRecord.Name;
            director.nationality = boRecord.Nationality__c;
            director.dateOfBirth = boRecord.Date_of_Birth__c != null ? String.valueOf(boRecord.Date_of_Birth__c) : null;
            //director.dynamicFormDetails = getDynamicFormDetails(applicantRecord,null);
            List<LMSUpdateWrapper.UpdateIdentificationDetails> identificationDetailsList = getPersonIndentificationDetails(boRecord, SOLEPRO_DIRECTOR);
            List<LMSUpdateWrapper.IdentificationDetails> identificationDetails = new List<LMSUpdateWrapper.IdentificationDetails>();
            if(identificationDetailsList != null && !identificationDetailsList.isEmpty()){
                for(LMSUpdateWrapper.UpdateIdentificationDetails updateIdDetails : identificationDetailsList){
                    if(updateIdDetails.identificationDetails != null){
                        identificationDetails.add(updateIdDetails.identificationDetails);
                    }
                }
            }
            director.identificationDetails = identificationDetails.isEmpty() ? null : identificationDetails;
            if (apltoAddMap.containsKey(boRecord.Id)) {
                director.addressDetails = apltoAddMap.get(boRecord.Id);
            }
         directorsList.add(director);
        if(directorsList != null && !directorsList.isEmpty()){
            return directorsList;
        }
        else{
            return null;
        }
    }



    public List<LMSUpdateWrapper.Partner> getPartnersDetails(List<Party_Relationship__c> partyRelationshipList){
        List <LMSUpdateWrapper.Partner> partnersList = new List < LMSUpdateWrapper.Partner> ();
        if(partyRelationshipList != null && !partyRelationshipList.isEmpty()){
            for(Party_Relationship__c relationshipRec : partyRelationshipList){
                if(relationshipRec.Type__c == GlobalConstants.BENEFEICARY_OWNER && relationshipRec.Relationship_with_Entity__c == GlobalConstants.PARTNER){
                    Applicant__c boRecord = new Applicant__c();
                    boRecord = applicantMap.get(relationshipRec.Related_Party__c);
                    LMSUpdateWrapper.Partner partner = new LMSUpdateWrapper.Partner();
                    partner.partnerType = 'Managing';
                    partner.companyType = 'Individual';
                    partner.gender = boRecord.Gender__c;
                    partner.salutationType = boRecord.Title__c;
                    partner.firstName = boRecord.Applicant_Full_Name__c;
                    partner.experience = 0;
                    partner.uniqueIDNumber =  relationshipRec.Name;
                    partner.holdingPercantage = Integer.valueof(relationshipRec.Controlling_Ownership__c);
                    partner.dateOfBirth = boRecord.Date_of_Birth__c != null ? String.valueOf(boRecord.Date_of_Birth__c) : null;
                    List<LMSUpdateWrapper.UpdateIdentificationDetails> identificationDetailsList = getPersonIndentificationDetails(boRecord);
                    List<LMSUpdateWrapper.IdentificationDetails> identificationDetails = new List<LMSUpdateWrapper.IdentificationDetails>();
                    if(identificationDetailsList != null && !identificationDetailsList.isEmpty()){
                        for(LMSUpdateWrapper.UpdateIdentificationDetails updateIdDetails : identificationDetailsList){
                            if(updateIdDetails.identificationDetails != null){
                                identificationDetails.add(updateIdDetails.identificationDetails);
                            }
                        }
                    }
                    partner.identificationDetails = identificationDetails.isEmpty() ? null : identificationDetails;
                    //partner.dynamicFormDetails = getDynamicFormDetails(boRecord, relationshipRec);
                    partner.isContactPerson = False;
                    partner.designation = boRecord.Designation__c;
                    partner.nationality = boRecord.Nationality__c;
                    if (apltoAddMap.containsKey(boRecord.Id)) {
                        partner.addressDetails = apltoAddMap.get(boRecord.Id);
                    }
                    partnersList.add(partner);
                }
            }
        }
        if(partnersList!= null && !partnersList.isEmpty()){
            return partnersList;
        }
        else{
            return null;
        }

    }
    /**
     * @description returns update identification details json
     * @author Rohit Goel | 07-31-2023
     * @param app
     * @return List<LMSUpdateWrapper.UpdateIdentificationDetails>
     **/
    private List < LMSUpdateWrapper.UpdateIdentificationDetails > getUpdateIdentificationDetails(Applicant__c app) {
        List < LMSUpdateWrapper.UpdateIdentificationDetails > mainList = new List < LMSUpdateWrapper.UpdateIdentificationDetails > ();
        if (app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR) {
            mainList.addAll(getBusinessIdentificationDetails(app));
        }
        else{
            mainList.addAll(getPersonIndentificationDetails(app));
        }

        // Add UDYAM for Individual and Non-Individual if available chnages for MT-18885 MT-19149 starts
        Boolean udyamAlreadyAdded = false;
        for (LMSUpdateWrapper.UpdateIdentificationDetails detail : mainList) {
            if (detail.identificationDetails != null &&
                detail.identificationDetails.identificationType == GlobalConstants.UDYAM ) {
                udyamAlreadyAdded = true;
                break;
            }
        }

        if (String.isNotBlank(app.UDYAM_Registration_Number__c)
            && !udyamAlreadyAdded) {
                if (String.isNotBlank(app.UDYAM_Registration_Number__c)) {
                LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
                LMSUpdateWrapper.IdentificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
                identity.identificationType = GlobalConstants.UDYAM;
                identity.identificationNumber = app.UDYAM_Registration_Number__c;
                identity.issuingCountry = getMetadataValue('Country');

                ui.identificationDetails = identity;
                mainList.add(ui);
            }
        }
        // chnages for MT-18885 MT-19149 ends

        return mainList;
    }
    /**
     * @description This function generates map of applicant id and their corresponding addresses.
     * @author Rohit Goel | 14-09-2023
     * @return Map<Id, List<LMSUpdateWrapper.AddressDetails>>
     **/
    @testVisible
    private Map < Id, List < LMSUpdateWrapper.AddressDetails >> getAddressDetails() {
        Map < Id, List < LMSUpdateWrapper.AddressDetails >> apltoAddMap = new Map < Id, List < LMSUpdateWrapper.AddressDetails >> ();
        List < LMSUpdateWrapper.AddressDetails > addressDetails = new List < LMSUpdateWrapper.AddressDetails > ();
        for (Address__c a: AddressService.getAddressLMS(loanApplicationId)) {
            LMSUpdateWrapper.AddressDetails addr = new LMSUpdateWrapper.AddressDetails();
            addr.addressType = getMetadataValue(GlobalConstants.ADDRESS_TYPE_PREFIX + a.Address_Type__c);
            addr.country = getMetadataValue('Country');
            addr.addressLine1 = a.Address_Line_1__c;
            addr.addressLine2 = a.Address_Line_2__c;
            addr.addressLine3 = a.Address_Line_3__c;
            addr.landmark = a.Address_Line_2__c; // RG 11/07 US-1799 Marked landmark to contain same value as address II.
            addr.zipcode = a.Zip_Code_Value__c ; // Zip_Code__r.Area_Code__c; // Q Zip_Code_Value__c
            addr.state = a.State__c;
            addr.accomodationType = a.Residential_Status__c;
            addr.yearsInCurrentCity = Integer.valueOf(a.No_of_Years_in_Current_Address__c); // RG 11/07 US-1799 Marked years in current city same as current address
            addr.monthsInCurrentCity = Integer.valueOf(getMetadataValue('Zero')); // RG 11/07 US-1799 Marked months as 0
            addr.yearsInCurrentAddress = Integer.valueOf(a.No_of_Years_in_Current_Address__c);
            addr.monthsInCurrentAddress = Integer.valueOf(getMetadataValue('Zero')); // RG 11/07 US-1799 Marked months as 0
            addr.city =a.Related_City__r.Code__c; // Zip_Code__r.City_Village__r.Code__c; // Q  Related_City__c
            Applicant__c applicant = applicantMap != null ? applicantMap.get(a.Applicant__c) : null;
            // updated the primary address logic
            Boolean usePlaceOfBusinessAsPrimary =
                applicant != null &&
                applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL &&
                applicant.Constitution__c != GlobalConstants.SOLE_PROPRIETOR;
            String primaryAddressType = usePlaceOfBusinessAsPrimary
                ? GlobalConstants.REGISTERED_OFFICE_ADDRESS_TYPE
                : GlobalConstants.CURRENT_ADDRESS_TYPE;
            addr.primaryAddress = a.Address_Type__c == primaryAddressType ? 1 : 0;
            addr.residenceType = a.Residence_Type__c; // Q
            addr.district =a.Related_City__r?.District__r?.District_Code__c; // UDBTEY-9271 Mapping District in the Address
            addr.taluka =a.Related_Taluk__r?.Code__c;// UDBTEY-9271 Mapping Taluk in the Address
            addr.phoneNumber = applicant.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL &&
                applicant.Constitution__c != GlobalConstants.SOLE_PROPRIETOR ? getPhoneDetails(String.valueOf(a.Applicant__r.Representative_Mobile_Number__c), false) : getPhoneDetails(String.valueOf(a.Applicant__r.Mobile_Number__c), false);
            if (apltoAddMap.containsKey(a.applicant__c)) {
                apltoAddMap.get(a.applicant__c).add(addr);
            } else {
                apltoAddMap.put(a.applicant__c, new List < LMSUpdateWrapper.AddressDetails > {
                    addr
                });
            }
        }
        return apltoAddMap;
    }
    /**
     * @description Adding all the identification details in an object
     * @author Rohit Goel | 14-09-2023
     * @param app
     * @return LMSUpdateWrapper.UpdateIdentificationDetails
     **/
    private List<LMSUpdateWrapper.UpdateIdentificationDetails> getPersonIndentificationDetails(Applicant__c app) {
        return getPersonIndentificationDetails(app, null);
    }

    /**
     * @description Adding all the identification details in an object
     * @author Rohit Goel | 14-09-2023
     * @param app
     * @return LMSUpdateWrapper.UpdateIdentificationDetails
     **/
    private List<LMSUpdateWrapper.UpdateIdentificationDetails> getPersonIndentificationDetails(Applicant__c app, String blockFor) {

        Integer issueDateCutOffYears = getMetadataValue('Passport_Issue_Date_Cutoff_Years') != null ? Integer.valueOf(getMetadataValue('Passport_Issue_Date_Cutoff_Years')) : 0 ;
        //Start added for MT-17813
        Integer dlIssueDateCutOffYears = getMetadataValue('Driving_Licence_Issue_Date_Cutoff_Years') != null ? Integer.valueOf(getMetadataValue('Driving_Licence_Issue_Date_Cutoff_Years')) : issueDateCutOffYears;
        //End MT-17813
        // issue and expiry dates are optional
        List<LMSUpdateWrapper.UpdateIdentificationDetails> lstUI = new List<LMSUpdateWrapper.UpdateIdentificationDetails>();
        if(app.POI_Type__c !=null){
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            // Currently we have added a constant value for NI
            identity.identificationType =  (app.POI_Type__c != null && getMetadataValue(app.POI_Type__c) != null) ? getMetadataValue(app.POI_Type__c) : app.POI_Type__c;
            //identity.identificationType = app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR ? 'KIN_NON_IND' : getMetadataValue(app.POI_Type__c) != null ? getMetadataValue(app.POI_Type__c) : app.POI_Type__c;
            identity.issuingCountry = getMetadataValue('Country');
            // id.issuingCountry Cant change as are marked as constants
            if (app.POI_Type__c == GlobalConstants.AADHAR_STRING && app.POI_ID__c != null) {
                identity.isRefNumber = 1;
                identity.referenceNumber = app.Aadhar_Card_Vault_Reference__c != null ? app.Aadhar_Card_Vault_Reference__c : app.Applicant_Id__c+'-'+app.POI_ID__c; // RG 1799 Sending poi id until vault reference is up and working
                identity.identificationNumber = app.POI_ID__c.right(4);
            } else {
                identity.identificationNumber = app.POI_ID__c;
                // identity.expiryDate = app.POI_Type__c == 'PASSPORT_No' || app.POI_Type__c =='Driving_Licence'  ? String.valueOf(app.POI_Expiry_Date__c): null;
                // identity.issueDate  = ( app.POI_Type__c == 'PASSPORT_No' && app.POI_Expiry_Date__c != null ) ? String.valueOf(app.POI_Expiry_Date__c.addYears(-issueDateCutOffYears)) : null ;
                //Added to include Passport and Driving Licence both for MT-17813 //Starts
                identity.expiryDate = app.POI_Type__c == 'PASSPORT_No' || app.POI_Type__c == 'Driving_Licence' ? String.valueOf(app.POI_Expiry_Date__c): null;
                if (app.POI_Type__c == 'PASSPORT_No' && app.POI_Expiry_Date__c != null) {
                identity.issueDate = String.valueOf(app.POI_Expiry_Date__c.addYears(-issueDateCutOffYears));
                } else if (app.POI_Type__c == 'Driving_Licence' && app.POI_Expiry_Date__c != null) {
                identity.issueDate = String.valueOf(app.POI_Expiry_Date__c.addYears(-dlIssueDateCutOffYears));
                } else {
                identity.issueDate = null;
                    }
                //End MT-17813
                }
            ui.identificationDetails = identity;
            lstUI.add(ui);
        }
        if(app.POA_Type__c != app.POI_Type__c){
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            // Currently we have added a constant value for NI
            identity.identificationType = (app.POA_Type__c != null && getMetadataValue(app.POA_Type__c) != null) ? getMetadataValue(app.POA_Type__c) : app.POA_Type__c;
            //identity.identificationType = app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR ? 'KIN_NON_IND' : getMetadataValue(app.POA_Type__c) != null ? getMetadataValue(app.POA_Type__c) : app.POA_Type__c;
            identity.issuingCountry = getMetadataValue('Country');
            // id.issuingCountry Cant change as are marked as constants
            if (app.POA_Type__c == GlobalConstants.AADHAR_STRING && app.POA_Type__c != null) {
                identity.isRefNumber = 1;
                identity.referenceNumber = app.Aadhar_Card_Vault_Reference__c != null ? app.Aadhar_Card_Vault_Reference__c : app.Applicant_Id__c+'-'+app.POA_ID__c; // RG 1799 Sending poi id until vault reference is up and working
                identity.identificationNumber = app.POA_ID__c.right(4);
            } else {
                identity.identificationNumber = app.POA_ID__c;
                // identity.expiryDate = app.POA_Type__c == 'PASSPORT_No'|| app.POI_Type__c =='Driving_Licence' ? String.valueOf(app.POA_Expiry_Date__c): null;
                // identity.issueDate  = ( app.POA_Type__c == 'PASSPORT_No' && app.POA_Expiry_Date__c != null ) ? String.valueOf(app.POA_Expiry_Date__c.addYears(-issueDateCutOffYears)) : null ;
                //Added to include Passport and Driving Licence both for MT-17813 //Starts
                identity.expiryDate = app.POA_Type__c == 'PASSPORT_No' || app.POA_Type__c == 'Driving_Licence' ? String.valueOf(app.POA_Expiry_Date__c): null;
                if (app.POA_Type__c == 'PASSPORT_No' && app.POA_Expiry_Date__c != null) {
                identity.issueDate = String.valueOf(app.POA_Expiry_Date__c.addYears(-issueDateCutOffYears));
                } else if (app.POA_Type__c == 'Driving_Licence' && app.POA_Expiry_Date__c != null) {
                identity.issueDate = String.valueOf(app.POA_Expiry_Date__c.addYears(-dlIssueDateCutOffYears));
                } else {
                identity.issueDate = null;
                    }
                //End MT-17813
                }
            ui.identificationDetails = identity;
            lstUI.add(ui);
        }
        if(app.PAN_ID__c !=null){
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            // Currently we have added a constant value for NI
            identity.identificationType = 'PAN' ; // app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR ? 'KIN_NON_IND' : getMetadataValue(app.POA_Type__c) != null ? getMetadataValue(app.POA_Type__c) : app.POA_Type__c;
            identity.issuingCountry = getMetadataValue('Country');
            // id.issuingCountry Cant change as are marked as constants
                identity.identificationNumber = app.PAN_ID__c;
                // identity.expiryDate = 'PAN';
                //identity.issueDate  = app.POA_Type__c == 'PASSPORT_No' ? getMetadataValue('Issue_Date') : null ;
            ui.identificationDetails = identity;
            lstUI.add(ui);
        }
        if(app.cKYC_Id__c !=null){
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            identity.identificationType = app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && blockFor != SOLEPRO_DIRECTOR ? 'KIN_NON_IND' : App_Constants__mdt.getInstance('CKYC_IDENETIFICATION_TYPE').value__c;
            identity.issuingCountry = getMetadataValue('Country');
            identity.identificationNumber = app.cKYC_Id__c;
            ui.identificationDetails = identity;
            lstUI.add(ui);
        }
        if(app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && blockFor != SOLEPRO_DIRECTOR ){
            Set<String> addedIdentificationTypes = new Set<String>(); // MT-16886-Added - Amit Sagar
            if(String.isNotBlank(app.Darpan_ID__c) ){
                LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
                LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
                identity.identificationType = 'DARPAN_ID';
                identity.issuingCountry = getMetadataValue('Country');
                identity.identificationNumber = app.Darpan_ID__c;
                identity.isRefNumber = 0;
                ui.identificationDetails = identity;
                lstUI.add(ui);
                addedIdentificationTypes.add('DARPAN_ID');// MT-16886-Added - Amit Sagar
            }
            if(String.isNotBlank(app.LEI_code__c) && app.Is_LEI_available__c  == GlobalConstants.YES ){
                LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
                LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
                identity.identificationType = 'LEI_No';
                identity.issuingCountry = getMetadataValue('Country');
                identity.identificationNumber = app.LEI_code__c;
                identity.isRefNumber = 0;
                identity.expiryDate = String.valueOf(app.LEI_Expiry_Date__c);
                ui.identificationDetails = identity;
                lstUI.add(ui);
                addedIdentificationTypes.add('LEI_No');// MT-16886-Added - Amit Sagar
            }
            //added as part MT-16886 Start
            // MT-16886-Added - Amit Sagar
            if(String.isNotBlank(app.POB_CIN__c) && !addedIdentificationTypes.contains('CIN_No')){
                LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
                LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
                identity.identificationType = 'CIN_No';
                identity.issuingCountry = getMetadataValue('Country');
                identity.identificationNumber = app.POB_CIN__c;
                identity.isRefNumber = 0;
                ui.identificationDetails = identity;
                lstUI.add(ui);
                addedIdentificationTypes.add('CIN_No');
            }
            if(String.isNotBlank(app.GSTIN_Number__c) && !addedIdentificationTypes.contains('GST_Certificate')){
                LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
                LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
                identity.identificationType = 'GST_Certificate';
                identity.issuingCountry = getMetadataValue('Country');
                identity.identificationNumber = app.GSTIN_Number__c;
                identity.isRefNumber = 0;
                ui.identificationDetails = identity;
                lstUI.add(ui);
                addedIdentificationTypes.add('GST_Certificate');
            }
            if(String.isNotBlank(app.TAN__c) && !addedIdentificationTypes.contains('TAN_No')){
                LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
                LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
                identity.identificationType = 'TAN_No';
                identity.issuingCountry = getMetadataValue('Country');
                identity.identificationNumber = app.TAN__c;
                identity.isRefNumber = 0;
                ui.identificationDetails = identity;
                lstUI.add(ui);
                addedIdentificationTypes.add('TAN_No');
            }
            //end MT-16886 Ended
        }
        return lstUI;
    }
    /**
    * @description Temporary function, separated POB call for NI as it need to be called twice and both the values are currently constants.
    Also keeping person POI and entity POB separate.
    * @author Rohit Goel | 14-09-2023
    * @param app a
    * @return List<LMSUpdateWrapper.UpdateIdentificationDetails>
    **/
    private List < LMSUpdateWrapper.UpdateIdentificationDetails > getBusinessIdentificationDetails(Applicant__c app) {
        List < LMSUpdateWrapper.UpdateIdentificationDetails > lst = new List < LMSUpdateWrapper.UpdateIdentificationDetails > ();
        // MT-16886-Starts
        // Tracks identification types already represented by selected POB documents.
        Set<String> addedIdentificationTypes = new Set<String>();
        // MT-16886-Ends
        /*
        * POB_Document_1__c / POB_Document_2__c contains the selected document type,
        * and POB_Document_Number_1__c / POB_Document_Number_2__c contains its number.
        */
        for (Integer i = 1; i < 3; i++) {
            String pobType = app.get('POB_Document_' + i + '__c') == null ? null : String.valueOf(app.get('POB_Document_' + i + '__c'));
            String mappedPobType = String.isBlank(pobType) ? null : getMetadataValue('POB_' + pobType);
            String pobNumber = app.get('POB_Document_Number_' + i + '__c') == null ? null
                                : String.valueOf(app.get('POB_Document_Number_' + i + '__c'));
            /*
            * Add a POB block only when both its metadata mapping and
            * document number are present.
            */
            Boolean isAuthoritativeStatutoryType = mappedPobType == 'GST_Certificate';
            if (String.isNotBlank(mappedPobType) && String.isNotBlank(pobNumber) && !isAuthoritativeStatutoryType && !addedIdentificationTypes.contains(mappedPobType)) {
                LMSUpdateWrapper.IdentificationDetails identification = new LMSUpdateWrapper.IdentificationDetails();
                identification.identificationType = mappedPobType;
                identification.identificationNumber = pobNumber;
                identification.issuingCountry = getMetadataValue('Country');
                LMSUpdateWrapper.UpdateIdentificationDetails updateId = new LMSUpdateWrapper.UpdateIdentificationDetails();
                updateId.identificationDetails = identification;
                lst.add(updateId);

                // Track the non-statutory POB type to prevent duplicate identification blocks.
                addedIdentificationTypes.add(mappedPobType);
            }
        }

        if(String.isNotBlank(app.LEI_code__c) && app.Is_LEI_available__c  == GlobalConstants.YES && app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL){
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            identity.identificationType = 'LEI_No';
            identity.issuingCountry = getMetadataValue('Country');
            identity.identificationNumber = app.LEI_code__c;
            identity.isRefNumber = 0;
            identity.expiryDate = String.valueOf(app.LEI_Expiry_Date__c);
            ui.identificationDetails = identity;
            lst.add(ui);
        }
        //added as part MT-16886 Start
        /*
        * MT-16886 statutory identifiers.
        * Only add the statutory field when that LMS identification type has not already been produced by the POB metadata flow.
        */
        if(String.isNotBlank(app.POB_CIN__c) && !addedIdentificationTypes.contains('CIN_No')){ // MT-16886-Updated condition - Amit Sagar
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            identity.identificationType = 'CIN_No';
            identity.issuingCountry = getMetadataValue('Country');
            identity.identificationNumber = app.POB_CIN__c;
            ui.identificationDetails = identity;
            lst.add(ui);
            addedIdentificationTypes.add('CIN_No'); // MT-16886-Added - Amit Sagar
        }
        if(String.isNotBlank(app.GSTIN_Number__c) && !addedIdentificationTypes.contains('GST_Certificate')){ // MT-16886-Updated condition - Amit Sagar
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            identity.identificationType = 'GST_Certificate';
            identity.issuingCountry = getMetadataValue('Country');
            identity.identificationNumber = app.GSTIN_Number__c;
            ui.identificationDetails = identity;
            lst.add(ui);
            addedIdentificationTypes.add('GST_Certificate'); // MT-16886-Added - Amit Sagar
        }
        if(String.isNotBlank(app.TAN__c)){ // MT-16886-Updated condition - Amit Sagar
            LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
            LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
            identity.identificationType = 'TAN_No';
            identity.issuingCountry = getMetadataValue('Country');
            identity.identificationNumber = app.TAN__c;
            ui.identificationDetails = identity;
            lst.add(ui);
            addedIdentificationTypes.add('TAN_No'); // MT-16886-Added - Amit Sagar
        }
        //end MT-16886 Ended
        return lst;
    }
    /**
     * @description This method is added to create SPDC Section. For this MVP this will be done manually into LMS.
     * @author Rohit Goel | 25-12-2023
     * @return LMSUpdateWrapper.instrumentPostApprovalDetails
    private LMSUpdateWrapper.instrumentPostApprovalDetails getInstrumentDetailSPDC() {
        LMSUpdateWrapper.instrumentPostApprovalDetails spdcInstrument = new LMSUpdateWrapper.instrumentPostApprovalDetails();
        List < Bank_Branch_Master__c > bankMaster = [SELECT Id, MICR_Code__c,Branch_Code__c, Bank_Code__c from Bank_Branch_Master__c where IFSC_Code__c =: getSPDCDetails()[0].SPDC_IFSC_Code__c LIMIT 1];
        if (bankMaster.size() == 0) {
            throw new GenericException(getMetadataValue('Bank_Master_Error'), true);
        }
        spdcInstrument.receivedFromUri = GlobalConstants.URI_PRIMARY_APPLICANT;
        spdcInstrument.instrumentType = getMetadataValue('PDC');
        spdcInstrument.expiryDate = String.ValueOf(getRepaymentDetailInfo()?.Installment_End_Date__c);
        spdcInstrument.effectiveDate = String.valueOf(getRepaymentDetailInfo()?.First_Installment_Month__c);
        spdcInstrument.noOfInstallments = 0;
        System.debug('$$$ repayment ' + getRepaymentDetailInfo()?.Installment_End_Date__c);
        LMSUpdateWrapper.InstrumentDetailPDC spdc = new LMSUpdateWrapper.InstrumentDetailPDC();
        spdc.accountType = getSPDCDetails()[0]?.SPDC_Account_Type__c;
        spdc.custodianType = 'DEFAULT'; // getMetadataValue('PDC') + '1'; // needs to be made constant
        spdc.drwAcctName = getSPDCDetails()[0]?.SPDC_Account_Holder_Name__c;
        spdc.drwAcctNumber = getSPDCDetails()[0]?.SPDC_Account_Number__c;
        spdc.branchCode = bankMaster[0]?.Branch_Code__c; // doing query to find branch code as we are storing name
        spdc.ifscCode = getSPDCDetails()[0]?.SPDC_IFSC_Code__c;
        spdc.bankCode = bankMaster[0]?.Bank_Code__c; // doing query to find bank code as we are storing name
        // pdc.mandateNature =getMetadataValue('Mandate_Nature');
        spdc.micrBased = 1;
        spdc.micrCode = bankMaster[0]?.MICR_Code__c;
        spdc.mandateType = getMetadataValue('Mandate_Type');
        spdc.followRepaymentSchedule = 0;
        spdc.pdcType = 'EXTERNAL';
        spdc.repaymentContribution = Integer.valueOf(getMetadataValue('Repayment_Contribution'));
        spdc.repaymentTowards = String.valueOf(3); // Integer.valueof(getMetadataValue('Repayment_Towards')) ;
        spdc.pdcCollectedType = 2;
        spdc.paymentPlanPDC = getPaymentPlan(true); // val will be 0 for SPDC
        spdcInstrument.instrumentDetailPDC = spdc;
        return spdcInstrument;
    }
  **/
    /**
     * @description Mehtod not being used, created as part of interface.
     * @author Rohit Goel | 07-31-2023
     * @param recordList
     * @return List<Object>
     **/
    public List < Object > generateRequest(List < Object > recordList) {
        return new List < String > ();
    }

     /**
     * @description To get the product code based on vertical and contracttype
     * @author Krishna Chandra Talluri | 29-10-2024
     * @param primaryApplicant
     * @return List<LMSUpdateWrapper.referenceDetails>
     **/
    public List<LMSUpdateWrapper.referenceDetails> getReferenceDetails(Applicant__c primaryApplicant){
        List<LMSUpdateWrapper.referenceDetails> referenceDetailsList =new List<LMSUpdateWrapper.referenceDetails>();
        if(primaryApplicant.Reference_Name_1__c!=null){
            LMSUpdateWrapper.referenceDetails refDetails1 =new LMSUpdateWrapper.referenceDetails();
            refDetails1.name =primaryApplicant.Reference_Name_1__c;
            refDetails1.relationship =primaryApplicant.Relationship_with_Customer_1__c;
            refDetails1.phoneNumber=  getPhoneDetails(primaryApplicant.Reference_Mobile_Number_1__c,false);
            referenceDetailsList.add(refDetails1);
        }
        if(primaryApplicant.Reference_Name_2__c!=null){
            LMSUpdateWrapper.referenceDetails refDetails2 =new LMSUpdateWrapper.referenceDetails();
            refDetails2.name =primaryApplicant.Reference_Name_2__c;
            refDetails2.relationship =primaryApplicant.Relationship_with_Customer_2__c;
            refDetails2.phoneNumber=  getPhoneDetails(primaryApplicant.Reference_Mobile_Number_2__c,false);
            referenceDetailsList.add(refDetails2);
        }
        return referenceDetailsList;
    }

        /**
    * @description Adding the receipt Details section
    * @author Abdul Hussaon | 14-11-2024
    * @return List<LMSUpdateWrapper.RecieptDetails>
    **/
    /*
    public List < LMSUpdateWrapper.RecieptDetails > getreceiptDetails() {
        List < LMSUpdateWrapper.RecieptDetails > recieptList = new List < LMSUpdateWrapper.RecieptDetails > ();
        String primaryApplicantName = primaryApplicant?.Applicant_Full_Name__c;
        for (IHM_Receipt__c r: [SELECT Id, Receipt_Id__c,Bank_Master__r.Branch_Code__c, Bank_Master__r.Bank_Code__c, Bank_Master__r.MICR_Code__c,Payment_Mode__c, Receipt_Number__c, Total_Receipt_Amount__c, Receipt_Date__c, UTR_number__c, TC_code__c, Drawee_Place__c, Drawee_bank__c from IHM_Receipt__c where Loan__c =: loanApplicationId and Type__c =:GlobalConstants.CREDIT  WITH SYSTEM_MODE]) {
            LMSUpdateWrapper.RecieptDetails singleReciept = new LMSUpdateWrapper.RecieptDetails();

            singleReciept.recieptId = r?.Receipt_Id__c;
            singleReciept.paymentMode = r.Payment_Mode__c;
            singleReciept.recievedFrom = 0; // TODO Always setting primary applicant
            // singleReciept.businessPartnerName = primaryApplicantName.normalizeSpace();
            singleReciept.businessPartnerName = primaryApplicantName;
            singleReciept.recieptNumber = r.Receipt_Number__c; //
            singleReciept.recieptDate = String.valueOf(r.Receipt_Date__c.format('dd/MM/yyyy'));
            LMSUpdateWrapper.AmountField recieptAmount = new LMSUpdateWrapper.AmountField(); // 1
            recieptAmount.currencyCode = getMetadataValue('Currency_Code');
            recieptAmount.value = Integer.valueOf(loanAsset.Asset_Cost__c); // We are sending double value as integer, need conversion ?
            singleReciept.recieptAmount = recieptAmount;
            singleReciept.createReceiptFlag = false;
            singleReciept.dealingBankId = getMetadataValue('Use_dev_Id') == 'true' ? Integer.valueOf(getMetadataValue('dealingBankID_Dev')) : Integer.valueOf(getMetadataValue('dealingBankID_SIT')); // 5000000; //dev-> 5200160; //  Priya needs to give us change for this 5201509
            singleReciept.channel = getMetadataValue('channelName');
            singleReciept.instrumentId ='';
            singleReciept.remarks = getOpportunityInfo()?.BE_Disbursement_Remarks__c;
            if (r.Payment_Mode__c == getMetadataValue('Payment_Mode')) {
                singleReciept.fundTransferRefNumber = r.TC_code__c;
                singleReciept.subPaymentModeType = getMetadataValue('Sub_Payment_NEFT');
            } else {
                // These fields are required only if payment mode is not Electronic fund transfer
                singleReciept.instrumentNumber = r.UTR_number__c;
                singleReciept.instrumentDate = String.valueOf(r.Receipt_Date__c.format('dd/MM/yyyy'));
                singleReciept.isMicrBased = false;
                singleReciept.bank =r.Bank_Master__r.Bank_Code__c; // r.Drawee_bank__c; //  Get it from Masters !! Branch_Code__c
                singleReciept.bankBranch = r.Bank_Master__r.Branch_Code__c; // r.Drawee_Place__c; //  Get it from MAsters
            }
            recieptList.add(singleReciept);
        }
        return recieptList;
    }
  */

    /**
    * @description Adding the BT Details section
    * @author Krishna Chandra Talluri | 22-11-2024
    * @return List<LMSUpdateWrapper.BTDetails>
    **/
    public List<LMSUpdateWrapper.BTDetails> getBTDetails(){
        List<LMSUpdateWrapper.BTDetails> btDetails =new List<LMSUpdateWrapper.BTDetails>();
        boolean isFinnoneContract = false;

        List<Parent_Child_Contract_Detail__c> parentChildContracts  = service.getRelatedParentChildContracts();

        for(Parent_Child_Contract_Detail__c contractRecord : parentChildContracts){
            if(contractRecord.Closure_Value__c > 0){
                LMSUpdateWrapper.BTDetails btDetailsRec =new LMSUpdateWrapper.BTDetails();
                btDetailsRec.bankType  =  contractRecord.Is_Finnone_Contract__c ? getMetadataValue('BankType_Internal') : getMetadataValue('BankType_External');
                btDetailsRec.referenceHostSystem  = contractRecord.Is_Finnone_Contract__c  ? getMetadataValue('Hostsystem_Finnone') :getMetadataValue('Hostsystem_Autofinn');
                btDetailsRec.loanType = getMetadataValue('LoanType_Automobile_Loan');
                btDetailsRec.institutionName = getMetadataValue('Institution_Name');
                btDetailsRec.accountNumber  = contractRecord.Contract_Number__c;
                btDetailsRec.sanctionedAmount = contractRecord.Is_Finnone_Contract__c ? null : getAmountWrapper(Integer.valueOf(contractRecord.Sanctioned_Loan_Amount__c));
                btDetailsRec.currentBalance  = contractRecord.Is_Finnone_Contract__c ? null : getAmountWrapper(0);
                btDetailsRec.closureAmount = contractRecord.Is_Finnone_Contract__c ? null : getAmountWrapper(Integer.valueOf(contractRecord.Closure_Value__c));
                btDetailsRec.loanClosureDate = String.valueof(date.today());
                btDetailsRec.installmentAmount = contractRecord.Is_Finnone_Contract__c ? null : (contractRecord.Instalment_Amount__c != null ? getAmountWrapper(Integer.valueOf(contractRecord.Instalment_Amount__c)) : getAmountWrapper(1000));
                btDetailsRec.installmentFrequency  = contractRecord.Is_Finnone_Contract__c ? getMetadataValue('Monthly_paymentFrequency') :getMetadataValue(getParentRepaymentFrequency(contractRecord.Frequency__c));
                btDetailsRec.waiverType = getMetadataValue('waiverType');
                btDetailsRec.integrated  = contractRecord.Is_Finnone_Contract__c ? boolean.valueof(getMetadataValue('True_Flag')) :  boolean.valueof(getMetadataValue('False_Flag'));
                btDetailsRec.topUpOption  = getMetadataValue('topUpOption');
                btDetails.add(btDetailsRec);
            }
        }

        return btDetails;
    }
    
    /* MT-19515 Start */
    /**
    * @description MT-19515 Builds financialDetails.liabilityDetail: one node per Parent / Child contract.
    * The parent node(s) are sent first, then the child node(s), so that FinnOne can link a child to an existing parent
    * (LMSService queries them ORDER BY Is_Child__c DESC, i.e. children first, so the order is set here).
    * @return List<LMSUpdateWrapper.LiabilityDetail>
    **/
    private List<LMSUpdateWrapper.LiabilityDetail> getLiabilityDetails(){
        List<LMSUpdateWrapper.LiabilityDetail> parentNodes = new List<LMSUpdateWrapper.LiabilityDetail>();
        List<LMSUpdateWrapper.LiabilityDetail> childNodes = new List<LMSUpdateWrapper.LiabilityDetail>();
        List<Parent_Child_Contract_Detail__c> contracts = service.getRelatedParentChildContracts();
        if(contracts == null || contracts.isEmpty()){
            return parentNodes;
        }
        // Values common to every node, read once
        String liabilityType = getMetadataValue('Liability_Type');
        String loanCategory = getMetadataValue('Liability_Loan_Category');
        String institutionName = getMetadataValue('Short_institutionName');
        String loanType = isPersonalLoan ? getMetadataValue('LoanType_Personal_Loan') : getMetadataValue('LoanType_Automobile_Loan');
        String parentComment = getMetadataValue('Liability_Parent_Comment');
        String childComment = getMetadataValue('Liability_Child_Comment');
        String currencyCode = getMetadataValue('Currency_Code');

        for(Parent_Child_Contract_Detail__c contractRecord : contracts){
            Boolean isChild = contractRecord.Is_Child__c == true;
            LMSUpdateWrapper.LiabilityDetail liability = new LMSUpdateWrapper.LiabilityDetail();
            liability.liabilityType = liabilityType != null ? liabilityType : 'Loans';
            liability.loanType = loanType != null ? loanType : (isPersonalLoan ? 'PERSONAL LOAN' : 'AUTO LOAN');
            liability.loanCategory = loanCategory != null ? loanCategory : 'Investment';
            liability.institutionName = institutionName != null ? institutionName : 'MMFSL';
            liability.accountNumber = contractRecord.Contract_Number__c;
            liability.installmentFrequency = getLiabilityInstallmentFrequency(contractRecord.Frequency__c);

            LMSUpdateWrapper.AmountValue installmentAmount = new LMSUpdateWrapper.AmountValue();
            installmentAmount.currencyCode = currencyCode;
            installmentAmount.value = contractRecord.EMI__c != null ? contractRecord.EMI__c : 0;
            liability.installmentAmount = installmentAmount;

            liability.comments = isChild ? (childComment != null ? childComment : 'CHILD_LOAN')
                                         : (parentComment != null ? parentComment : 'PARENT_LOAN');

            LMSUpdateWrapper.AmountValue currentBalance = new LMSUpdateWrapper.AmountValue();
            currentBalance.currencyCode = currencyCode;
            currentBalance.value = contractRecord.SOH_Balance__c != null ? contractRecord.SOH_Balance__c : 0;
            liability.currentBalance = currentBalance;

            if(isChild){
                childNodes.add(liability);
            } else {
                parentNodes.add(liability);
            }
        }
        parentNodes.addAll(childNodes);
        return parentNodes;
    }

    /**
    * @description MT-19515 Maps the contract frequency (M/Q/H/Y) to the LMS installmentFrequency.
    * Y -> 1, Q -> 4, H -> 5, anything else (blank too) -> 2 (Monthly)
    * @param frequency
    * @return String
    **/
    private String getLiabilityInstallmentFrequency(String frequency){
        String metadataKey = String.isBlank(frequency) ? null : getParentRepaymentFrequency(frequency);
        String value = metadataKey != null ? getMetadataValue(metadataKey) : null;
        if(value == null){
            value = getMetadataValue('Monthly_paymentFrequency');
        }
        return value != null ? value : '2';
    }
    /* MT-19515 End */
    
    
    /**
    * @description This method used to get the repayment frequency value
    * @author Krishna Chandra Talluri | 22-11-2024
    * @return String
    **/
    Public String getParentRepaymentFrequency(String repaymentFrequency){
        String parentRepaymentFrequency;
        Switch on repaymentFrequency{
            when 'M'{
                parentRepaymentFrequency ='Monthly_paymentFrequency';
            }
            when 'Q'{
                parentRepaymentFrequency ='Quarterly_paymentFrequency';
            }
            when 'H'{
                parentRepaymentFrequency ='Half_Yearly_paymentFrequency';
            }
             when 'Y'{
                parentRepaymentFrequency ='Yearly_paymentFrequency';
            }
            when else {
                parentRepaymentFrequency =null;
            }
        }
         return parentRepaymentFrequency;
    }

     /**
    * @description This method used to return the date in the required format.
    * @author Krishna Chandra Talluri | 05-02-2025
    * @return String
    **/
    public String getFormattedDate(Date unformattedDate,String format){
        DateTime convertedDateTime = DateTime.newInstanceGMT(unformattedDate.year(), unformattedDate.month(), unformattedDate.day());
        String formattedDate = convertedDateTime.format(format);
        return formattedDate;
    }
    /**
    * @description This method used to document wrapper.
    * @author Krishna Chandra Talluri | 16-09-2025
    * @return void
    **/
    private void processDocumentWrapper(Map<String, LMSUpdateWrapper.Documents> wrapperMap,
                                      Document_Checklist__c doc, Boolean isBranchOpsDocument) {
        String documentKey;
            if(doc.Applicant__c != null){
                documentKey = doc?.Document_Master__r?.Document_ID_for_data__c+'-'+doc.Applicant__c;
            }else{
                documentKey = doc?.Document_Master__r?.Document_ID_for_data__c;
            }
        if (!wrapperMap.containsKey(documentKey)) {
            LMSUpdateWrapper.Documents docWrapper = new LMSUpdateWrapper.Documents();
            docWrapper.referenceType = doc.Applicant__c != null ? getMetadataValue('Customer') : getMetadataValue('Loan');
            docWrapper.entityType = doc.Applicant__c != null ? doc.Applicant__r.Applicant_Full_Name__c: null;
            docWrapper.customerReferenceNumber = doc.Applicant__c != null ? doc.Applicant__r.LMS_Customer_Number__c :null;
            //MT-11735 Added the below condition to populate the document nam
            if(isBranchOpsDocument && (nonPhysicallySignedDocumentsList.contains(doc.Document_Master__r.Document_Name__c) || physicallySignedDocumentsList.contains(doc.Document_Master__r.Document_Name__c))){
                docWrapper.documentName = doc?.Document_Master__r?.Document_ID_for_data__c+'-PDD';
            }
            else{
				docWrapper.documentName = doc?.Document_Master__r?.Document_ID_for_data__c;
            }
            if(doc.Applicant__c != null){
                documentKey = docWrapper.documentName+'-'+doc.Applicant__c;
            }else{
                documentKey = docWrapper.documentName;
            }
            docWrapper.recievingDate = String.valueOf(doc.Deferred__c || isBranchOpsDocument ? null : doc.Document_Received_Date__c) !=null ? String.valueOf(doc.Document_Received_Date__c).split(' ')[0] : String.valueOf(doc.createdDate).split(' ')[0] ; //  Required only if doc is received state
            docWrapper.additionalDocument =1;
            // UDBTEY-9271 Added check for blank ECM Identifier as remove check from query for deferred documnets
            docWrapper.referenceIdList = doc.ECM_Identifier__c !=null ? new List < Integer > {
                Integer.valueOf(doc.ECM_Identifier__c)
            } : null; // This is an array but it requires if there are multiple same documents that can be linked together.Confirm this
            docWrapper.remarks = doc.Remarks__c;
            docWrapper.reason = doc.Deferred__c || isBranchOpsDocument ? 'deferred' : null;
            // UDBTEY-9271 We are putting tentative date as 30 days ahead and 90 days for RC Copy
            if(doc.Deferred__c == true || isBranchOpsDocument ){
                Date currentDate = system.today();
                Date deferredDateUpperLimit = docWrapper.documentName == getMetadataValue('RC_Copy') ? currentDate.addDays(Integer.valueOf(getMetadataValue('tentativeDays_90')))  : currentDate.addDays(Integer.valueOf(getMetadataValue('deferredDocumentTentativeDays')));
                // MT-9778 If the deferred date is already passed then we are setting it to day after n days configired in metadata
                // MT-10801 Updated the Deferred date condtion and changed the  deferredDocumentTentativeDays value to 15.
                if(docWrapper.documentName == getMetadataValue('RC_Copy')){
                    docWrapper.tentativeDate = (doc.Deferred_Till_Date__c != null && doc.Deferred_Till_Date__c > deferredDateUpperLimit) ? String.valueOf(doc.Deferred_Till_Date__c) : String.valueOf(deferredDateUpperLimit).split(' ')[0] ;
                }
                else{
                    docWrapper.tentativeDate = (doc.Deferred_Till_Date__c != null && doc.Deferred_Till_Date__c > deferredDateUpperLimit) ? String.valueOf(doc.Deferred_Till_Date__c) : String.valueOf(deferredDateUpperLimit).split(' ')[0] ;
                }
                // skipping the update for the branch ops document checklist
                if(doc.Deferred__c){
                updateRecords.add(new Document_Checklist__c(id = doc.Id,Deferred_Till_Date__c = Date.valueOf(docWrapper.tentativeDate))); // Updating the latest deferred date
                }
            }
            docWrapper.documentReceiveState = doc.Deferred__c ? Integer.valueOf(getMetadataValue('Deferred_State')) : isBranchOpsDocument ? Integer.valueOf(getMetadataValue('Pending_State')) : Integer.valueOf(getMetadataValue('Received_State'));
            docWrapper.verificationStatus = doc.Deferred__c || isBranchOpsDocument ? null : getMetadataValue('Verified');
            docWrapper.physicalState = doc.Deferred__c || isBranchOpsDocument ? null : getMetadataValue('Original'); //
            docWrapper.isStoreId = true;
            docWrapper.isGroupDoc = false;
            String reasonValue = 'Deferred';
            docWrapper.defferedDecisionReason = doc.Deferred__c == true || isBranchOpsDocument ? getDeferredReason(reasonValue) : null;
            // Added as part of  MT-546 to send applicant specific documents individually
            wrapperMap.put(documentKey,docWrapper);
        } else {
            LMSUpdateWrapper.Documents docWrapper = wrapperMap.get(documentKey);
            // UDBTEY-9271 Added check for blank ECM Identifier as remove check from query for deferred documnets
            if(doc.ECM_Identifier__c !=null){
                docWrapper.referenceIdList = docWrapper.referenceIdList == null ? new List <Integer>(): docWrapper.referenceIdList;
                docWrapper.referenceIdList.add(Integer.valueOf(doc.ECM_Identifier__c));
            }
        }
    }
    /**
	 * @description : Inner class to construct CustomerAdditionalDetails JSON object.
	**/
    public Class CustomerAdditionalDetailsWrapper{
        public String fatherName {get; set;}
        public String entityCode {get; set;}
        public String spouseName {get; set;}
        public String motherName {get; set;}
        public String kycReviewDate {get; set;}
        public String riskRating {get; set;}
        public String KYCDateOfDeclaration {get; set;}
        public String KYCPlaceOfDeclaration {get; set;}
        public String KYCVerificationDate {get; set;}
        public String KYCEmployeeName {get; set;}
        public String KYCEmployeeDesignation {get; set;}
        public String KYCVerificationBranch {get; set;}
        public String KYCEmployeeCode {get; set;}
        public String KYCAttestationType {get; set;}
        public String PermanentAddressProof {get; set;}
        public String CorrespondenceAddressProof {get; set;}
        public String RelationStartDate {get; set;}
        public String isRPGuarantor {get; set;}
        public String ProofOfIDSubmitted {get; set;}
        public String PEP_FLAG {get; set;}
        //Added as part of MT-9855 story
        public String NON_FACE_TO_FACE_FLAG {get; set;}

        // Added as part of 18708 - Start
        public String ModeOfAadhaarVerification { get; set; }
        public String PanVerified { get; set; }
        public String KYCEmployeeCKYCID { get; set; }
        public String ModeOfEKYC { get; set; }
        public String AadhaarVerifiedFromDigilocker { get; set; }
        public String EkycOTPbased { get; set; }
        public String CommencementDate { get; set; }
        public String WorkEmail { get; set; }
        public String WorkMobileNumber { get; set; }
        public String CompanyIdentificationNumber { get; set; }
        public String CompanyRegistrationNumber { get; set; }
        public String CorrespondenceAddressPhysicallyVerifiedbyREOfficial { get; set; }
        public String CorrespondenceAddressPhysicallyVerifiedbyThirdParty { get; set; }
        public Boolean rekycflag { get; set; }
        public String rekycDueDate { get; set; }
        public String kycUpdatedDate { get; set; }

        // Added as part of 18708 - Start
    }
}