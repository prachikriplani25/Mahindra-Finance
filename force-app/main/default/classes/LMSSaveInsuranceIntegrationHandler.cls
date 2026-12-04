/**
** @author        Krishna Chandra Talluri
** @date          11/08/2025
** @description   LMSSaveInsuranceIntegrationHandler
** Modification Log:
** Test class : LMSSaveInsuranceIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer                            Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri             11/08/2025      MTEZ-10844      Initial Version
**
*/
public  without sharing class LMSSaveInsuranceIntegrationHandler extends IntegrationHandler{
    Id loanApplicationId; // Stores the loan application Id
    Loan_Asset__c loanAsset; //Stores the loan asset data
    String uuidValue; // Stores the reference number
 	Valuation_Insurance__c insuaranceDetails; //Stores the Valuation and Insurance data
    User userRec;
    Boolean skipAPICall = False;
    public LMSService service;//Service instance at class level
    /**
    * @description This is the constructor of the class
    * @author Krishna | 07-08-2025 
    * @param loanApplication 
    **/
    public LMSSaveInsuranceIntegrationHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
    }
    /**
    * @description This is the main method where all the mapping for Save Insurance is taking place.
    * @author Krishna | 07-08-2025 
    **/
    private String dataGenerator() {
        InsuranceWrapper insuranceDetailsWrapper = new InsuranceWrapper();
        service = new LMSService(loanApplicationId);
        insuaranceDetails = service.getValuationInsuranceRecord(loanApplicationId);
        if (insuaranceDetails == null || insuaranceDetails.Insuarance_Available__c != 'Yes' ) {
            skipAPICall = True;
            return '';
        }
            loanAsset = service.getLoanAssetInfo();
        userRec = service.getUserRec();
        insuranceDetailsWrapper = getInsuranceDetails();
        return JSON.serialize(insuranceDetailsWrapper);
    }
    /**
     * @description This Method is used to create the InsuranceDetails section
     * @author Krishna Chandra Talluri | 07-08-2025
     * @return InsuranceWrapper 
     **/
    private InsuranceWrapper getInsuranceDetails(){
        InsuranceWrapper insuranceDetailWrapper = new InsuranceWrapper();
        insuranceDetailWrapper.contractNumber = loanAsset.Loan__r?.Loan_Account_Number__c;
        insuranceDetailWrapper.assetNumber = loanAsset.Variant__r?.Variant_Code__c;
        insuranceDetailWrapper.chassisNumber = loanAsset.Chassis_No__c; //MT-19769
        insuranceDetailWrapper.engineNumber = loanAsset.Engine_No__c; //MT-19769
        insuranceDetailWrapper.remarks = getMetadataValue('Remarks_Approved');
        insuranceDetailWrapper.mode = getMetadataValue('Mode_A');
        insuranceDetailWrapper.sourceType = getMetadataValue('SourceType_Finnone');
        insuranceDetailWrapper.userId = userRec?.FederationIdentifier;
        insuranceDetailWrapper.insuranceDetails = getInsuranceDetailsList();
        return insuranceDetailWrapper;
    }
    /**
     * @description This Method is used to create the InsuranceDetails section of the request main wrapper
     * @author Krishna Chandra Talluri | 07-08-2025
     * @return List<InsuranceDetail> 
     **/
    private List<InsuranceDetail> getInsuranceDetailsList(){
        List<InsuranceDetail> insuranceDetailsList = new List<InsuranceDetail>();
        InsuranceDetail insuranceDetilRec = new InsuranceDetail();
        String dateFormat = 'dd-MM-yyyy';
        insuranceDetilRec.contractNumber = loanAsset.Loan__r?.Loan_Account_Number__c;
        insuranceDetilRec.assetNumber = loanAsset.Variant__r?.Variant_Code__c;
        insuranceDetilRec.occurrenceNo = Integer.valueOf(getMetadataValue('Occurance_No_1'));
        insuranceDetilRec.sourceType = getMetadataValue('SourceType_Finnone');
        insuranceDetilRec.policyNumber = insuaranceDetails?.Insurance_Policy_Number__c;
		insuranceDetilRec.policyStartCoverDate = insuaranceDetails?.Policy_Start_date__c == null ? insuaranceDetails?.Policy_End_date__c != null ? getFormattedDate(insuaranceDetails?.Policy_End_date__c.addYears(-1),dateFormat) : null :getFormattedDate(insuaranceDetails?.Policy_Start_date__c,dateFormat);
        insuranceDetilRec.policyEndCoverDate = insuaranceDetails?.Policy_End_date__c != null ? getFormattedDate(insuaranceDetails?.Policy_End_date__c, dateFormat) : null ;
        insuranceDetilRec.insuranceBy = getMetadataValue('Insurance_By');
        insuranceDetilRec.companyEndorsement = insuaranceDetails?.MMFSL_endorsement_in_Insurance__c == 'Yes' ? 'Y' :'N';
        insuranceDetilRec.coverType = Integer.valueOf(getMetadataValue('Occurance_No_1'));
        insuranceDetilRec.insuranceCompanyCode = Integer.valueOf(insuaranceDetails?.Insurance_Company__r?.Insurance_Company_Code__c);
        //insuranceDetilRec.insuranceBranchKey = Integer.valueOf(insuaranceDetails?.Insurance_Company__r?.Insurance_Company_HO_Code__c);
        insuranceDetilRec.insuredAmount = Integer.valueOf(insuaranceDetails?.Insurance_declared_value__c);
        insuranceDetilRec.premiumAmount = Integer.valueOf(insuaranceDetails?.Premium__c);
        insuranceDetilRec.insuranceType = getMetadataValue('InsuranceType');
        insuranceDetilRec.status =  getMetadataValue('InsuranceStatus');
        insuranceDetilRec.docIndex = 909090; //Integer.valueOf(service.getMotorInsuranceDoc()?.DMS_Identifier__c);
        insuranceDetilRec.sourceFlag = getMetadataValue('SourceFlag');
        insuranceDetailsList.add(insuranceDetilRec);
        return insuranceDetailsList;
        
    }
    /**
    * @description Method to generate request
    * @author Krishna | 11/08/2025 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList) {
        return new List<String> ();
    }
    public IntegrationUtility.ResponseWrapper saveInsuranceDetails(){
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        List < Sobject > updateRecords = new List < Sobject > ();
        String errorMessage = '';
        String message = '';
        try{
            try {
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.LMS_SAVE_INSURANCE_API)[0];
            } catch (Exception e) {
                System.debug(LoggingLevel.INFO,'$1');
                throw new GenericException('Master Record Not found', true);
            }
            if (masterRecord != null) {
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    masterRecord.Integration_Checklists__r[0] :
                null;
                Uuid uuId = new Uuid();
                uuidValue = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                    Loan__c = loanApplicationId,
                    Integration_Master__c = masterRecord.Id,
                    Is_Latest__c = true,
                    Reference_ID__c = uuidValue);
                IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
                reqWrapper.captureRequestInAttachment = true;
                reqWrapper.captureResponseInAttachment = true;
                reqWrapper.method = masterRecord.Http_Method__c;
                reqWrapper.contentType = masterRecord.Content_Type__c;
                reqWrapper.request = (String) dataGenerator();
                if(skipAPICall){
                    return response;
                }
                System.debug(LoggingLevel.INFO,'#### request ' + reqWrapper.request);
                reqWrapper.checklistRecord = newCheckListRecord;
                reqWrapper.headersMap.put('accept','application/json');
                reqWrapper.masterRecord = masterRecord;
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                response = utilityInstance.initiateCallout(reqWrapper);
                if (existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()) {
                    update as System new Integration_checklist__c(Id = existingCheckListRecord.Id, Is_Latest__c = false);
                }
                Map<String, Object> result;
                if (response != null){
                    System.debug(LoggingLevel.INFO, 'RESPNSE $$$$$ ' + response);
                    result = (Map<String, Object>) System.JSON.deserializeUntyped(response.response);
                    if(response.statusCode == 200){
                        updateRecords.add(new Opportunity(id = loanApplicationId, PDD_Integration_Status__c  = 'Insurance API Successful'));
                    }
                    else{
                        String status = (String)result.get('status');
                        Map<String, Object> errorMap = (Map<String, Object>)result.get('error');
                        string errorCode = (String)errorMap.get('code');
                        List<Object> messages = (List<Object>)errorMap.get('messages');
                        system.debug('errorCode'+errorCode+ status + messages[0]);
                        errorMessage = 'PDD Save Insurance API failed with status code as ' + response.statusCode + ' and error is '+ messages[0];
                        updateRecords.add(new Integration_Checklist__c(id = reqWrapper.checklistRecord.Id, Status__c = 'Failed', Error_Description__c = errorMessage));
                        updateRecords.add(new Opportunity(id = loanApplicationId, PDD_Integration_Status__c  = 'Insurance API Error'));
                        System.debug(LoggingLevel.Info, 'Error Message -- < ' + errorMessage);
                        throw new GenericException(errorMessage);
                    }
                }
            }
        }
        catch (Exception e){
            Log.error(e, Log.SeverityType.High);
        }
        finally {
            Log.saveLogs();
            if (updateRecords.size() > 0) {
                upsert as system updateRecords;
                System.debug(LoggingLevel.INFO,'@@@ list updated ' + updateRecords);
            }
        }
        return response;
    }
    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Krishna Chandra Talluri | 07-08-2025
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
    * @description This method used to return the date in the required format.
    * @author Krishna Chandra Talluri | 12-08-2025
    * @return String
    **/
    public String getFormattedDate(Date unformattedDate,String format){
        DateTime convertedDateTime = DateTime.newInstanceGMT(unformattedDate.year(), unformattedDate.month(), unformattedDate.day());
        String formattedDate = convertedDateTime.format(format);
        return formattedDate;
    }
     /**
    * @description flow action to call Save Insurance API on button click.
    * @author Krishna Chandra Talluri | 13-08-2025 
    * @return List<Id>
    **/
    @InvocableMethod(label='Save Insurancne' description='Save Insuarance')
    public static void saveInsuracne(List<Id> loanIdList){
        if(!loanIdList.isEmpty()){
            IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
            LMSSaveInsuranceIntegrationHandler lms = new LMSSaveInsuranceIntegrationHandler(loanIdList[0]);
			lms.saveInsuranceDetails();
        }
    }
    
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class InsuranceWrapper {
        public String contractNumber;
        public String assetNumber;
        public String chassisNumber; //MT-19769
        public String engineNumber; //MT-19769
        public String remarks;
        public String mode;
        public String sourceType;
        public String userId;
        public List<InsuranceDetail> insuranceDetails;
    }
    /**
    * @description wrapper class used to construct wrapper
    **/
    public class InsuranceDetail {
        public String contractNumber;
        public String assetNumber;
        public Integer occurrenceNo;
        public String sourceType;
        public String policyNumber;
        public String policyStartCoverDate;
        public String policyEndCoverDate;
        public String insuranceBy;
        public String companyEndorsement;
        public Integer coverType;
        public Integer insuranceCompanyCode;
        //public Integer insuranceBranchKey;
        public Integer insuredAmount;
        public Integer premiumAmount;
        public String insuranceType;
        public String status;
       	public Integer docIndex;
        public String sourceFlag;
        // Note: Duplicate of insuredAmount with spelling difference
    }
}