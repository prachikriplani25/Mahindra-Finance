/**
** @author        Sayalee 
** @date          11/12/2023
** @description   This class is used to hit QR UDO API and get Base 64 content to pass for DO Document Generation
** Test class : QRUDOIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      11/12/2023       UDBTEY-5489    Initial Version
**
*/
public without sharing class LMSSetRepaymentScheduleHandler extends IntegrationHandler{
	public Id loanApplicationId; // Stores the loan application Id
    String uuidValue; // Stores the reference number 
    Repayment_Detail__c rd; // Stores the Repayment Detail Instance 
	String productCode ; // Store the Product Code
    Opportunity opp; // Stores the Opportunity instance
    List<Related_Loan_Application__c> relatedLoanApplicationList; // This is added to store the retrived data for Related Loan Application
    public String appNumber; // Stores the LMS Application Number
    List < Applicant__c > allApplicants;
    public Boolean finalUpdate; // stores the value if this is the final update and application can be closed for update
    String repaymentMode;
    public static Boolean allowOpportunityUpdate = TRUE;    
	public static Boolean allowLoanAssetUpdate = TRUE;
    private static boolean skipDML = false;
    private static Boolean skipValidationCharges = false;
    private static IntegrationUtility utilityInstance;
    private static Integration_Checklist__c existingCheckListRecord;
	public LMSService service;//Service instance at class level
    public static List< Sobject> updateRecords = new List < Sobject > ();
    Repayment_Detail__c updatedRepaymentDetail;
    //This is added as a part of MT-14284 - To Capture Multi Asset Related Loan Application
    Id relatedLoanApplicationId;
    Map<Id,Applicant__c> applicantMap = new Map<Id,Applicant__c>();
    List < Id > applicantsId;
    String primaryApplicantName; // Stores the primary applicant name
    String primaryApplicantId;
    String primaryLMSNumber; // store the lms applicant number
    Map<Id, String> primaryApplicantPartyRelationshipMap = new Map<Id, String>();
    Map<Id, List<Party_Relationship__c>> relatedPartyRelationshipMap = new Map<Id, List<Party_Relationship__c>>();
    Map < Id, List < LMSUpdateWrapper.AddressDetails >> apltoAddMap;
    Map<Id, List<Party_Relationship__c>> otherApplicantPartyRelationshipMap = new Map<Id, List<Party_Relationship__c>>();
    Applicant__c primaryApplicantRec; // Stores the primary applicant record
    Boolean isPersonalLoanApplication = false;
    Boolean moveToNextStage = false;

    /**
    * @description Skip DML
    * @author Abdul Hussain | 14-05-2024 
    **/
    public static void deferDML(){
        skipDML = true;
    }

    /**
     * @description Call this before a validation-only Partial Update (e.g. CPC1 minimum EMI check).
     *              It skips MAS/MLS charges and any charge whose Loan Charge Master has Skip_For_Validation__c checked,
     *              so they are not synced to FinnOne at CPC1. They will be included at Doc Generation stage.
     * @author Abdul Hussain | 07-07-2026
     **/
    public static void deferValidationCharges(){
        skipValidationCharges = true;
    }

    
    /**
     * @description Constructor of class , taking loan application as input
     * @author Bhavesh Sharma | 07-31-2023 
     * @param loanApplication 
     * @param finalUpdate 
     **/
    public LMSSetRepaymentScheduleHandler(Id loanApplication, Boolean finalUpdate) {
        this.loanApplicationId = loanApplication;
        //this.primaryApplicantId = primaryApplicant; 
        this.finalUpdate = finalUpdate;
        // this.appNumber = applicationNum;
    }

    /**
     * @description Constructor of class , taking loan application as input and Related Loan Application as an Input
     * @author Deepesh Bansal | 15-01-2026
     * @param loanApplication 
     * @param finalUpdate 
     * @param relatedLoanApplicationId 
     **/
    public LMSSetRepaymentScheduleHandler(Id loanApplication, Boolean finalUpdate, Id relatedLoanApplicationId) {
        this.loanApplicationId = loanApplication;
        this.finalUpdate = finalUpdate;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
    }
    
    /**
     * @description Constructor of class , taking loan application as input
     * @author Abdul Hussain | 18-05-2026 
     * @param loanApplication 
     * @param finalUpdate 
     * @param moveToNextStage 
     **/
    public LMSSetRepaymentScheduleHandler(Id loanApplication, Boolean finalUpdate, Boolean moveToNextStage) {
        this.loanApplicationId = loanApplication;
        this.finalUpdate = finalUpdate;
        this.moveToNextStage = moveToNextStage;

    }

    /**
     * remains
     * @description This is the main method where all the mapping for LMS is taking place.
     * @author Bhavesh Sharma | 06-08-2023 
     * @return String 
     **/
    private String dataGenerator() {
        LMSUpdateWrapper lmsWrapper = new LMSUpdateWrapper();

        if(skipValidationCharges){
            LMSService.deferValidationCharges();
        }

        service =new LMSService(loanApplicationId, relatedLoanApplicationList);
        
        isPersonalLoanApplication = service.isPersonalLoanApplication;
        
        allApplicants = ApplicantService.getApplicantLMS(loanApplicationId);
        if (allApplicants.size() == 0) {
            throw new GenericException(getMetadataValue('Applicant_Error'), true);
        }
        for(Applicant__c app : allApplicants){
            applicantMap.put(app.Id, app);
            if(app.Applicant_Type__c =='Applicant'){
                primaryApplicantRec =app;
            } 
        }

        if(!isPersonalLoanApplication){
        	// Populate the primary applicant party relationship map
        	populatePrimaryApplicantPartyRelationshipMap();   
        }

        // To get the calculated repayment detail fields withtout performing DML
        updatedRepaymentDetail = service.validateAndUpdateRepaymentScheduleFields(false);
        
        lmsWrapper.executeChecklist = true;
        lmswrapper.appParameter = getAppParameter();
        lmsWrapper.customerDet = getCustomerDetails();
        lmsWrapper.updateLoanDetails = getUpdateLoanDetails();
        return JSON.serialize(lmsWrapper);
    }
    
     /**
	 * remains
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Bhavesh Sharma | 06-08-2023 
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
     * remains
     * @description Main function to be called to initiate the request to update application
     * @author Bhavesh Sharma | 07-31-2023 
     * @return IntegrationUtility.ResponseWrapper 
     **/
    public IntegrationUtility.ResponseWrapper updateApplication() {
        //LMSResponseJsonParser resParser; // variable for storing LMS Response
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // RG : Added a common variable to store error message.
        String collateralNumber; //Stores the value of LMS CollateralNumber.
        Set<Integer> retryErrorCode = Utility.getRetryErrorCodes();
            
        try {
            try {
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_UPDATE_MASTER, relatedLoanApplicationId)[0];
            } catch (Exception e) {
                throw new GenericException(getMetadataValue('Master_Error'), true);
            }
            if (masterRecord != null) {
                //Integration_Master__c masterRecord = masterList[0];
                existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ? masterRecord.Integration_Checklists__r[0] : null;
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
                System.debug('#### request ' + reqWrapper.request);
                LMSUpdateWrapper.parse(reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.masterRecord = masterRecord;
                utilityInstance = new IntegrationUtility();
                //List<Sobject> updateRecords = new List<Sobject>();
                if(skipDML){
                    utilityInstance.deferDML();
                }
                response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null) {
                    existingCheckListRecord = new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                  
                    if(!skipDML){
                        update as system existingCheckListRecord;
                    }
                }
                Map < String, Object > result;
                System.debug('@@@  response ' + response);
                if (response != null && response.response != null) {
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response.response);
                    System.debug('Status Code ' + response.statusCode);
                    result = (Map < String, Object > ) System.JSON.deserializeUntyped(response.response);

                    if (response.statusCode == 200) {
                        String message = (String) result.get('successMessage');
                        // This contains the error message which might occur in instruments
                        String innerMessage = (String) result.get('failureMessage');
                        System.debug(LoggingLevel.INFO,'ERROR MESSAGE ' + innerMessage);
                        if(!String.isBlank(innerMessage)){
                            errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + innerMessage;
                            reqWrapper.checklistRecord.Status__c = 'Failed';
                            reqWrapper.checklistRecord.Error_Description__c = errorMessage;
                            // This is added to assign the error to the respective field of Loan Application or Related loan application.
                            if(relatedLoanApplicationId != null){
                                updateRecords.add(new Related_Loan_Application__c(id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_PARTIAL_UPDATE_API_ERROR));
                            } else{
                                updateRecords.add(new Opportunity(id = loanApplicationId, LMS_Integration_Status__c = 'Partial Update API Error', Retry_Count__c = getOpportunityInfo()?.Retry_Count__c !=null ? getOpportunityInfo()?.Retry_Count__c + 1 : 1, Retry_LMS_Integration__c = false));
                            }
                            throw new GenericException(errorMessage);
                        }
                        // Extract collateral number if present
                        if(result.containsKey('collateralNumber') && result.get('collateralNumber') != null){
                            collateralNumber = (String)result.get('collateralNumber');
                        }

                        if (relatedLoanApplicationId == null) {
                            // Update Loan Asset with collateral number
                            if(collateralNumber != null){
                                updateRecords.add(new Loan_Asset__c(id = service.getLoanAssetInfo().Id, LMS_Collateral_Number__c = collateralNumber));
                            }
                            // Update Opportunity record
                            updateRecords.add(buildOpportunityUpdate(getOpportunityInfo(), true));
                        } else {
                            // Handle Related Loan Application
                            Related_Loan_Application__c rla = new Related_Loan_Application__c();
                            rla.Id = relatedLoanApplicationId;
                            rla.LMS_Integration_Status__c = GlobalConstants.LMS_PARTIAL_UPDATE_API_SUCCESSFUL;
                            if(collateralNumber != null){
                                rla.LMS_Collateral_Number__c = collateralNumber;
                            }
                            updateRecords.add(rla);
                        }
                    } else if(retryErrorCode.contains(response.statusCode)){
                        errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + (String) result.get('errorDesc');
                        reqWrapper.checklistRecord.Status__c = 'Failed';
                        reqWrapper.checklistRecord.Error_Description__c = errorMessage;
                    } else {
                        // Error scenario - API call failed
                        errorMessage = 'Update API has failed with status code as ' + response.statusCode + ' and error is ' + (String) result.get('errorDesc');
                        reqWrapper.checklistRecord.Status__c = 'Failed';
                        reqWrapper.checklistRecord.Error_Description__c = errorMessage;
                        // Update records based on whether it's Related Loan Application or Opportunity
                        if(relatedLoanApplicationId != null){
                            updateRecords.add(new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_PARTIAL_UPDATE_API_ERROR));
                        } else {
                            updateRecords.add(buildOpportunityUpdate(getOpportunityInfo(), false));
                        }
                        System.debug(LoggingLevel.INFO, 'Error Message: ' + errorMessage);
                        // throw new GenericException(errorMessage); we are capturing the status on opportunity and Integration checklist.
                    }
                }

            }
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
            if (relatedLoanApplicationId == null) {
                UPDATE AS SYSTEM buildOpportunityUpdate(getOpportunityInfo(), false);
            } else if(relatedLoanApplicationId != null){
                UPDATE AS SYSTEM new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_PARTIAL_UPDATE_API_ERROR);
            }
        } finally {
           if(updatedRepaymentDetail != null){
            updateRecords.add(updatedRepaymentDetail);
            }
            Log.saveLogs();
            if(!skipDML){
              updateSobjectRecords();
            /*if (allowOpportunityUpdate && updateRecords.size() > 0) {
                //System.debug('updateRecords ' + JSON.serialize(updateRecords));
                update as system updateRecords;
                System.debug('@@@ list updated ' + updateRecords);
            }
            if(allowLoanAssetUpdate && !allowOpportunityUpdate){
                    for(sobject sobj:updateRecords){
                        Id assetId =sobj.id;
                        String objectAPIName = assetId.getSObjectType().toString();
                        system.debug('objectAPIName'+objectAPIName);
                        if(objectAPIName ==GlobalConstants.LOAN_ASSET){
                            update as system sobj;
                            break;
                        }
             }
            }
            */
            }
        }
        return response;
    }

    /**
     * @description Builds Opportunity record for update. Reusable method to avoid code duplication.
     * @author Abdul Hussain | 12-02-2026
     * @param oppInfo The Opportunity record with current values
     * @param isSuccess Whether the API call was successful
     * @return Opportunity record with updated fields
     **/
    private Opportunity buildOpportunityUpdate(Opportunity oppInfo, Boolean isSuccess) {
        Opportunity opp = new Opportunity(Id = oppInfo.Id);
        if (isSuccess) {
            // MT-15164 - To update the status on Opportunity only when in actual LMS flow 
            opp.LMS_Integration_Status__c = (oppInfo?.StageName != GlobalConstants.DO_ISSUANCE && oppInfo?.StageName != GlobalConstants.STAGE_DISBURSEMENT)  
                							? 'Not Started' : 'Partial Update API Success';
            opp.Update_API_Counter__c = oppInfo?.Update_API_Counter__c != null ? oppInfo.Update_API_Counter__c + 1 : 1;
        } else {
            opp.LMS_Integration_Status__c = (oppInfo?.StageName != GlobalConstants.DO_ISSUANCE && oppInfo?.StageName != GlobalConstants.STAGE_DISBURSEMENT)
                							? 'Not Started' : 'Partial Update API Error';
        }
        opp.Retry_Count__c = oppInfo?.Retry_Count__c != null ? oppInfo.Retry_Count__c + 1 : 1;
        opp.Retry_LMS_Integration__c = false;
        return opp;
    }
    
    /**
     * remains
     * @description This method returns loandetails JSON
     * @author Rohit Goel | 07-31-2023 
     * @return LMSUpdateWrapper.UpdateLoanDetails 
     **/
    private LMSUpdateWrapper.UpdateLoanDetails getUpdateLoanDetails() {
        LMSUpdateWrapper.UpdateLoanDetails loanDetails = new LMSUpdateWrapper.UpdateLoanDetails();
        loanDetails.sourcingDetail = service.getSourcingDetails();
        loanDetails.loanParameterDetail = getLoanParameterDetail();
        loanDetails.applicationCharges = service.getApplicationCharges(getOpportunityInfo()?.Sector__c);
        if(!isPersonalLoanApplication){
        	loanDetails.updateCollateralDetails = service.getCollateralDetails();//Added this as a part of MT-5096
        }
        return loanDetails;
    }

    /**
     * @description This section is used to generate loan parameter detail
     * @author Bhavesh Sharma | 25-12-2023 
     * @return LMSUpdateWrapper.LoanParameterDetail 
     **/
    private LMSUpdateWrapper.LoanParameterDetail getLoanParameterDetail() {
        LMSUpdateWrapper.LoanParameterDetail lpd = new LMSUpdateWrapper.LoanParameterDetail();
        Integer installmentType = 0;
        Integer interestChargeType = 0;
        Repayment_Detail__c rd = getRepaymentDetailInfo();
        lpd.advanceEmiDeducted = Integer.valueOf(getMetadataValue('False_Flag')); // defaulted
        lpd.disbursalTo = ( getOpportunityInfo()?.Contract_Type__c == GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE ||  isPersonalLoanApplication )
            				? getMetadataValue('Disbursal_To_'+GlobalConstants.APPLICANT) : getMetadataValue('Disbursal_To_'+GlobalConstants.DEALER) ;
        lpd.disbursalType = Integer.valueOf(getMetadataValue('Disbursal_Type')); // defaulted
        lpd.dueDay = String.valueOf(rd.Due_Day__c);
        lpd.installmentMode = rd.Installment_Mode__c == GlobalConstants.ARREAR_VALUE ? 1 : 2;
        lpd.installmentType = getMetadataValue(rd.Installment_Type__c) != null ? Integer.valueOf(getMetadataValue(rd.Installment_Type__c)) : null;
         // added as part of UDBTEY-11812 story to handle BPA
        lpd.brokenHandling = updatedRepaymentDetail.Broken_Period_Adjustment__c == GlobalConstants.YES ? 1 : 0;
        //lpd.interestCharged = lpd.brokenHandling; // To send same value as brokenHandling
        lpd.interestChargeType = updatedRepaymentDetail.Interest_Charge_Type__c != null ? (getMetadataValue(updatedRepaymentDetail.Interest_Charge_Type__c) != null ? Integer.valueOf(getMetadataValue(updatedRepaymentDetail.Interest_Charge_Type__c)) : null ) : null;
        lpd.interestChargeMethod = getMetadataValue('Interest_Charge_Method'); // defaulted
        lpd.interestRate = rd.Rate__c;
        lpd.interestRateType = Integer.valueOf(getMetadataValue('Interest_Rate_Type')); // Defaulted
        lpd.interestStartDate =  getOpportunityInfo()?.DO_Issuance_Date__c!= null ? String.valueOf(getOpportunityInfo()?.DO_Issuance_Date__c) : String.valueOf(System.today()); // String.valueOf(rd.First_Installment_Month__c); // TODO DO Issuance Date 
        lpd.paymentFrequency = getMetadataValue(rd.Repayment_Frequency__c + GlobalConstants.PAYMENT_FREQUENCY_SUFFIX) == null ? Integer.valueOf(rd.Repayment_Frequency__c) : Integer.valueOf(getMetadataValue(rd.Repayment_Frequency__c + GlobalConstants.PAYMENT_FREQUENCY_SUFFIX));
        lpd.repayScheduleBasedOn = rd.Installment_Based_On__c; // rd.Installment_Based_On__c != null ? getMetadataValue(rd.Installment_Based_On__c) : null; // defaulted
        lpd.tenure = Integer.valueOf(rd.Tenure_in_months__c);
        lpd.sanctionedAmount = getSanctionedAmount(Integer.valueOf(getOpportunityInfo()?.Sanctioned_Loan_Amount__c)); // Changed to Loan Sanctioned Amount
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
        // MT-9643 : To send first installment date only if repayment frequency is not monthly and moratorium is not yes
        if(rd.Repayment_Frequency__c != GlobalConstants.MONTHLY_REAYMENT_FREQUENCY && rd.Moratorium__c != GlobalConstants.YES){
            // This is commented as a part of MT-10773
            //Date firstInstallmentDate = service.getFirstInstallmentDate(); 
            //lpd.firstInstallmentDate = firstInstallmentDate != null ? String.valueOf(rd.First_Installment_Month__c) : null;
            lpd.firstInstallmentDate = String.valueOf(rd.First_Installment_Month__c);
        }
        return lpd;
    }
    /**
     * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
     * @author Bhavesh Sharma | 06-08-2023 
     * @return Opportunity 
     **/
    private Opportunity getOpportunityInfo() {
        if (opp == null) {
            try {
                opp = [SELECT Id,Sanctioned_Loan_Amount__c, Retry_Count__c, Name, Branch__r.Branch_Code__c, Requested_Loan_Amount__c, 
                       Branch__r.Name, Tenure__c, EMI_Start_Date__c, Repayment_Mode__c, MMFSL_Executive_Name__c, Application_Number__c, 
                       TA_Ref_No__c, DO_Number__c, DO_Issuance_Date__c, Secondary_Lead_Source_Code_Name__c,Disbursement_To__c,Contract_Type__c,
                       Sector__c, Application_Id__c, Credit_Days__c, Update_API_Counter__c, StageName from Opportunity where Id =: loanApplicationId WITH USER_MODE];
            } catch (QueryException e) {
                throw new GenericException('ER0018', true); // throwing generic exception with error code. 
            }
        }
        return opp;
    }

    /**
     * @description Returns app parameter JSON
     * @author Bhavesh Sharma | 07-31-2023 
     * @return LMSUpdateWrapper.AppParameter 
     **/
    private LMSUpdateWrapper.AppParameter getAppParameter() {
        LMSUpdateWrapper.AppParameter app = new LMSUpdateWrapper.AppParameter();
        app.productProcessor = getMetadataValue('Product_Processor');
        app.username = getMetadataValue('Username');
        //LMSService service =new LMSService(getOpportunityInfo().Id);
        //productCode =service.getProductCode().Value__c;
        app.productTypeCode = service.getProductCode().Product_Type_Code__c;
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            app.applicationNumber = relatedLoanApplicationList[0].Loan_Account_Number__c; // appNumber
        } else{
            app.applicationNumber = getOpportunityInfo().Application_Number__c; // appNumber
        }
        app.branchCode = getOpportunityInfo().Branch__r.Branch_Code__c;
        app.moveToNextStageFlag = ( finalUpdate || moveToNextStage )  ? true : false;
        return app;
    }
    
    /**
	 * Remains
     * @description This method is used to return sanctionedAmount JSON.
     * @author Bhavesh Sharma | 06-08-2023 
     * @param value 
     * @return LMSUpdateWrapper.AmountWrapper 
     **/
    private LMSUpdateWrapper.AmountWrapper getSanctionedAmount(Integer value) {
        LMSUpdateWrapper.AmountWrapper sa = new LMSUpdateWrapper.AmountWrapper();
        sa.baseValue = value;
        sa.currencyCode = getMetadataValue('Currency_Code');
        sa.value = value;
        return sa;
    }


    /**
     * remains
     * @description This method is created to fetch repayment detail information
     * @author Bhavesh Sharma | 06-08-2023 
     * @return Repayment_Detail__c 
     **/
    private Repayment_Detail__c getRepaymentDetailInfo() {
        if (rd == null) {
            try {
                rd = [SELECT id, Due_Day__c, Installment_Mode__c, Installment_Type__c, Interest_Charge_Type__c, Installment_Based_On__c, 
                             Rate__c, First_Installment_Month__c, Repayment_Frequency__c, Tenure_in_months__c, 
                             Finance_Amount__c, Installment_End_Date__c,Broken_Period_Adjustment__c, Graded_Based_On__c,
                             Moratorium__c,Moratorium_Handling__c,Moratorium_Days__c,Moratorium_Type__c
                      FROM Repayment_Detail__c where Loan_Application__c =: loanApplicationId WITH USER_MODE order by lastmodifieddate desc limit 1];
            } catch (QueryException e) {
                throw new GenericException('ER0020', true); // throwing generic exception with error code. 
            }
        }
        return rd;
    }

    /**
     * @description Mehtod not being used, created as part of interface.
     * @author Bhavesh Sharma | 07-31-2023 
     * @param recordList 
     * @return List<Object> 
     **/
    public List < Object > generateRequest(List < Object > recordList) {
        return new List < String > ();
    }

    /**
    * @description Perform DML
    * @author Abdul Hussain | 14-05-2024
    **/
    public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
        if(existingCheckListRecord!=null){
            update as system existingCheckListRecord;
        }
        updateSobjectRecords();
        /*if (allowOpportunityUpdate && updateRecords.size() > 0) {
            //System.debug('updateRecords ' + JSON.serialize(updateRecords));
            update as system updateRecords;
            System.debug('@@@ list updated ' + updateRecords);
        }
        if(allowLoanAssetUpdate && !allowOpportunityUpdate){
            for(sobject sobj:updateRecords){
                Id assetId =sobj.id;
                String objectAPIName = assetId.getSObjectType().getDescribe().getName();
                system.debug('objectAPIName'+objectAPIName);
                if(objectAPIName =='Loan_Asset__c'){
                    update as system sobj;
                    break;
                }
            }
        }*/  
    }
    /**
    * @description Perform DML
    * @author Krishna Chandra Talluri | 21-01-2025
    **/
    public static void updateSobjectRecords(){
         if (allowOpportunityUpdate && updateRecords.size() > 0) {
            //System.debug('updateRecords ' + JSON.serialize(updateRecords));
            update as system updateRecords;
            System.debug('@@@ list updated ' + updateRecords);
        }
        if(allowLoanAssetUpdate && !allowOpportunityUpdate && !updateRecords.isEmpty()){
            for(sobject sobj:updateRecords){
                Id assetId =sobj.id;
                if(assetId != null){
                    String objectAPIName = assetId.getSObjectType().toString();
                if(objectAPIName == GlobalConstants.LOAN_ASSET){
                    update as system sobj;
                    break;
                }
            }
        }  
    }
}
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
            if (app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL) {
                cd.updNonIndvCust = getNonIndividualCutomerDetails(app);
            }
            if (app.Applicant_Type__c != GlobalConstants.GUARANTOR) {
                applicantsId.add(app.Id);
            }
            
            // To send only identification details for Applicant,Co-Applicant,Guarantor and Sole Proprietor
            Boolean sendcustomerIdentificationDetails = false;
            if((app.Entity_Type__c == GlobalConstants.ENTITY_TYPE_INDIVIDUAL && app.Applicant_Type__c != GlobalConstants.OTHERS)
                    || (app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR)){
                sendcustomerIdentificationDetails = true;
                cd.updateIdentificationDetails = getUpdateIdentificationDetails(app);
            }

            if(app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL || sendcustomerIdentificationDetails){
                customerDet.add(cd);
            }

        }
        return customerDet;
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
        return mainList;
    }

        /**
     * @description Adding all the identification details in an object
     * @author Rohit Goel | 14-09-2023 
     * @param app 
     * @return LMSUpdateWrapper.UpdateIdentificationDetails 
     **/
    private List<LMSUpdateWrapper.UpdateIdentificationDetails> getPersonIndentificationDetails(Applicant__c app) {

        Integer issueDateCutOffYears = getMetadataValue('Passport_Issue_Date_Cutoff_Years') != null ? Integer.valueOf(getMetadataValue('Passport_Issue_Date_Cutoff_Years')) : 0 ;
        //Start added for MT-17813
        Integer dlIssueDateCutOffYears = getMetadataValue('Driving_Licence_Issue_Date_Cutoff_Years') != null ? Integer.valueOf(getMetadataValue('Driving_Licence_Issue_Date_Cutoff_Years')) : issueDateCutOffYears ;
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
                // identity.expiryDate = app.POI_Type__c == 'PASSPORT_No' ? String.valueOf(app.POI_Expiry_Date__c): null;
                // identity.issueDate  = ( app.POI_Type__c == 'PASSPORT_No' && app.POI_Expiry_Date__c != null ) ? String.valueOf(app.POI_Expiry_Date__c.addYears(-issueDateCutOffYears)) : null ; 
                //Added to include Passport and Driving Licence both for MT-17813 //Starts
                identity.expiryDate = (app.POI_Type__c == 'PASSPORT_No' || app.POI_Type__c == 'Driving_Licence') && app.POI_Expiry_Date__c != null ? String.valueOf(app.POI_Expiry_Date__c) : null;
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
            //identity.identificationType = app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR ? 'KIN_NON_IND' : getMetadataValue(app.POA_Type__c) != null ? getMetadataValue(app.POA_Type__c) : app.POA_Type__c;            identity.issuingCountry = getMetadataValue('Country');
            // id.issuingCountry Cant change as are marked as constants
            identity.issuingCountry = getMetadataValue('Country');
            if (app.POA_Type__c == GlobalConstants.AADHAR_STRING && app.POA_Type__c != null) {
                identity.isRefNumber = 1;
                identity.referenceNumber = app.Aadhar_Card_Vault_Reference__c != null ? app.Aadhar_Card_Vault_Reference__c : app.Applicant_Id__c+'-'+app.POA_ID__c; // RG 1799 Sending poi id until vault reference is up and working
                identity.identificationNumber = app.POA_ID__c.right(4);
            } else {
                identity.identificationNumber = app.POA_ID__c;
                //Removed for MT-17813
                // identity.expiryDate = app.POA_Type__c == 'PASSPORT_No' ? String.valueOf(app.POA_Expiry_Date__c): null;
                // identity.issueDate  = ( app.POA_Type__c == 'PASSPORT_No' && app.POA_Expiry_Date__c != null ) ? String.valueOf(app.POA_Expiry_Date__c.addYears(-issueDateCutOffYears)) : null ; 
                //Added to include Passport and Driving Licence both for MT-17813 //Starts
                identity.expiryDate = (app.POA_Type__c == 'PASSPORT_No' || app.POA_Type__c == 'Driving_Licence') && app.POA_Expiry_Date__c != null ? String.valueOf(app.POA_Expiry_Date__c) : null;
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
            identity.identificationType = app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR ? 'KIN_NON_IND' : App_Constants__mdt.getInstance('CKYC_IDENETIFICATION_TYPE').value__c;
            identity.issuingCountry = getMetadataValue('Country');
            identity.identificationNumber = app.cKYC_Id__c;
            ui.identificationDetails = identity;
            lstUI.add(ui);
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
        for (Integer i = 1; i < 3; i++) {
                LMSUpdateWrapper.UpdateIdentificationDetails ui = new LMSUpdateWrapper.UpdateIdentificationDetails();
                LMSUpdateWrapper.identificationDetails identity = new LMSUpdateWrapper.IdentificationDetails();
                // POB1/POB2 Identification Type should be driven via LMS mapping metadata - added part of MT-14508
                String pobType = app.get('POB_Document_' + i + '__c') != null ? String.valueOf(app.get('POB_Document_' + i + '__c')) : null;
                String mappedPobType = !String.isBlank(pobType) ? getMetadataValue('POB_'+pobType) : null;
                identity.identificationType = mappedPobType;
                identity.issuingCountry = getMetadataValue('Country');
                //String field = getMetadataValue(String.valueOf(app.get('Proof_Of_Business_'+i+'__c')));
                //identity.identificationNumber = String.valueOf(app.get(getMetadataValue(String.valueOf(app.get('Proof_Of_Business_' + i + '__c')))));
                identity.identificationNumber = app.get('POB_Document_Number_' + i + '__c') != null ? String.valueOf(app.get('POB_Document_Number_' + i + '__c')) : null;
                ui.identificationDetails = identity;
                if(identity.identificationNumber != null){
                    lst.add(ui);
                }
        }
        
        return lst;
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

        for (Applicant__c app : allApplicants) {
            String resolvedRelationship = null;
            List<Party_Relationship__c> partyRelationships = relatedPartyRelationshipMap.get(app.Id);
            Party_Relationship__c selectedRelationship = null;
            if (partyRelationships != null && !partyRelationships.isEmpty()) {
                for (Party_Relationship__c relationshipRec : partyRelationships) {
                    if (relationshipRec.Is_Primary__c) {
                        selectedRelationship = relationshipRec;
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
        }
            
    }
    
    /**
     * @description Returns customer parameter json
     * @author Rohit Goel | 07-31-2023 
     * @param app 
     * @return LMSUpdateWrapper.CustomerParameter 
     **/
    private LMSUpdateWrapper.CustomerParameter getCustomerParameter(Applicant__c app) {
        LMSUpdateWrapper.CustomerParameter cp = new LMSUpdateWrapper.CustomerParameter();
        cp.partyRelationship = app.Applicant_Type__c == GlobalConstants.APPLICANT ? null : 
                               app.Applicant_Type__c == GlobalConstants.OTHERS ? primaryApplicantPartyRelationshipMap.get(app.Id) :  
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
            }
        } else{
            cp.customerNumber = app.LMS_Customer_Number__c != null ? app.LMS_Customer_Number__c : null;
        }
        cp.hostCifNumber = app.CIF_Number__c;
        // uncommented as part of MT-2018
        cp.customerReferenceNumber = app.Applicant_Id__c;
        return cp;
    }
    /*
     * @description Returns UpdNonIndvCust wrapper for non-individual customer details
     * @author System
     * @param app 
     * @return LMSUpdateWrapper.UpdNonIndvCust 
     **/
    public LMSUpdateWrapper.UpdNonIndvCust getNonIndividualCutomerDetails(Applicant__c app) {
        if(relatedPartyRelationshipMap.isEmpty()){
            relatedPartyRelationshipMap = service.getPartyRelatioships();
        }        
        List<Party_Relationship__c> relatedPartyRelationshipList = new List<Party_Relationship__c>();
        relatedPartyRelationshipList = relatedPartyRelationshipMap.get(app.Id);
        LMSUpdateWrapper.UpdNonIndvCust updNonInd = new LMSUpdateWrapper.UpdNonIndvCust();
        LMSUpdateWrapper.InstitutionInfo ii = new LMSUpdateWrapper.InstitutionInfo();
        ii.instName = app.Entity_Name__c;
        if(app.Date_of_Incorporation__c != null) {
            ii.incorporationDate = app.Date_of_Incorporation__c;
        }
        ii.registrationType = getMetadataValue('Non_Listed_Registration_Type');
        //ii.constitution = getMetadataValue(app.Constitution__c) != null ? getMetadataValue(app.Constitution__c) : 'PROPFERM';
        ii.constitution = app.Constitution__c;
        ii.industryClasfctn = getMetadataValue('Industry_Classification');
        ii.industry = app.Industry__c;
        //Added as part of MT-9855 story
        ii.natureOfBusiness = app.Nature_of_Business__c;
        ii.businessCategory = app.Business_Category__c;

        updNonInd.institutionInfo = ii;
        if(app.Constitution__c == GlobalConstants.SOLE_PROPRIETOR){
            updNonInd.contactPerson = getContactPersonDetailsForSoleProperitor(app);
        }else{
            updNonInd.contactPerson = getContactPersonDetails(relatedPartyRelationshipList);
        }
        return updNonInd;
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
        person.corporateSignatoryFlag = GlobalConstants.YES.toUpperCase();
        person.dynamicFormDetails = null;
        if (apltoAddMap.containsKey(applicantRecord.Id)) {
            person.addressDetails = apltoAddMap.get(applicantRecord.Id);
        }
        con.add(person);

        return con;
    }

    /**
     * @description Adding contact person details for Non Individual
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
                    person.primaryContact = True ; // MT-14377 LMS Integration Changes for mapping Non-Individual, AS & BO
                    person.corporateSignatoryFlag = GlobalConstants.YES.toUpperCase();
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
            addr.primaryAddress = a.Address_Type__c == GlobalConstants.CURRENT_ADDRESS_TYPE ? 1 : 0;
            addr.residenceType = a.Residence_Type__c; // Q
            addr.district =a.Related_City__r?.District__r?.District_Code__c; // UDBTEY-9271 Mapping District in the Address
            addr.taluka =a.Related_Taluk__r?.Code__c;// UDBTEY-9271 Mapping Taluk in the Address
            addr.phoneNumber = getPhoneDetails(String.valueOf(a.Applicant__r.Mobile_Number__c), false);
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
     /** VERIFIED
     * @description This method returns ApplicationDetails JSON.
     * @author Rohit Goel | 06-08-2023 
     * @return LMSUpdateWrapper.ApplicationDetails 
     **/
    /*private LMSUpdateWrapper.ApplicationDetails getApplicationDetails() {
        LMSUpdateWrapper.ApplicationDetails appDetails = new LMSUpdateWrapper.ApplicationDetails();
        appDetails.loanApplicationType = getOpportunityInfo().Contract_Type__c ==GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE ? getMetadataValue('Loan_Application_Type_InternalBT'):getMetadataValue('Loan_Application_Type'); // defaulted
        appDetails.officer = getMetadataValue('OFFICER'); //Q will it defaulted or use executive name on Loan Application?
        appDetails.sourcingChannel = getMetadataValue('BRANCH'); //Q Default the sourcing channel?
        appDetails.sourcingBranch = getOpportunityInfo().Branch__r.Branch_Code__c; // 'MER' ; 
        appDetails.applicationFormNumber = getOpportunityInfo().Application_Id__c;
        return appDetails;
}*/
}