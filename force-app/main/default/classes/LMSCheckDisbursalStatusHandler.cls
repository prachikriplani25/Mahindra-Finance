/**
** @author        Deepesh Bansal
** @date          26/02/2026
** @description   This class is for Checking if the disbursal is successful for CV
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       26/02/2026      Initial Version
**
*/
public with sharing class LMSCheckDisbursalStatusHandler extends IntegrationHandler{

    Id loanApplicationId;
    Opportunity loanApplication;
    Id relatedLoanApplicationId;
    List<Related_Loan_Application__c> relatedLoanApplicationList;
    List<Sobject> updateRecords;
    private static boolean skipDML = false;

    /**
     * @description Constructor of class , taking loan application as input
     * @author Deepesh Bansal | 26-02-2026 
     * @param loanApplication 
     **/
    public LMSCheckDisbursalStatusHandler(Id loanApplication) {
        this.loanApplicationId = loanApplication;
        this.relatedLoanApplicationId = null;
    }

    /**
     * @description Constructor of class , taking loan application as input
     * @author Deepesh Bansal | 26-02-2026 
     * @param loanApplication 
     * @param relatedLoanApplicationId 
     **/
    public LMSCheckDisbursalStatusHandler(Id loanApplication, Id relatedLoanApplicationId) {
        this.loanApplicationId = loanApplication;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
    }

    /**
    * @description Skip DML
    * @author Deepesh Bansal | 26-02-2026
    **/
    public static void deferDML(){
        skipDML = true;
    }

    /** 
     * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
     * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
     * @param recordList
     * @return list of object
     */
    public List<Object> generateRequest(List<Object> recordList){
        Opportunity loanApplicationRecord;
        List<Related_Loan_Application__c> relatedLoanApplicationList;
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Opportunity) {
                    loanApplicationRecord = (Opportunity) objParam;
                } else if (objParam instanceof List<Related_Loan_Application__c>) {
                    relatedLoanApplicationList = (List<Related_Loan_Application__c>) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(loanApplicationRecord, relatedLoanApplicationList)
        };
        
    }

    /**
    * @description This method generated request body
    * @param loanApplicationRecord
    * @param relatedLoanApplicationList
    * @return json request
    */
    private String dataGenerator(Opportunity loanApplicationRecord, List<Related_Loan_Application__c> relatedLoanApplicationList){
        RequestWrapper rw = new RequestWrapper();
        rw.requestHeader = new CLS_RequestHeader();
        rw.requestHeader.userDetail = new CLS_UserDetails();
        rw.requestHeader.tenantId = Integer.valueOf(LMS_Mappings__mdt.getInstance('TenantId').Value__c);
        rw.requestHeader.userDetail.userCode = LMS_Mappings__mdt.getInstance('Username_Mahfin').Value__c;
        rw.requestHeader.userDetail.branchId = Integer.valueOf(LMS_Mappings__mdt.getInstance('BranchId').Value__c);
        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
            rw.loanAccountNumber = relatedLoanApplicationList[0].Loan_Account_Number__c;
        } else{
            rw.loanAccountNumber = loanApplicationRecord.Loan_Account_Number__c;
        }
        rw.requestChannel = LMS_Mappings__mdt.getInstance('Requestchannel_Branch').Value__c;
        return JSON.serialize(rw);
    }
    
    /**
     * @description : This method is used to get Risk Categorisation Check
     * @return : returns RequestWrapper
     */  
    public IntegrationUtility.ResponseWrapper checkDisbursalStatus(){
        
        IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
        Integration_Master__c masterRecord; // variable to store integration master query data
        String errorMessage = ''; // RG : Added a common variable to store error message.
        String message = '';
        updateRecords = new List<Sobject>();
        
        if(loanApplicationId != null){
            getOpportunityInfo();
            try{
                masterRecord = IntegrationService.getIntegrationMasterWithChecklist(null, loanApplicationId, GlobalConstants.CHECK_DISBURSAL_STATUS_API, relatedLoanApplicationId)[0];
            } catch (Exception e) {
                throw new GenericException(getMetadataValue('Master_Error'), true);
            }
            if(masterRecord != null){
                if(relatedLoanApplicationId != null){
                    String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                    relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                }
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                if(skipDML){
                    utilityInstance.deferDML();
                }
                Uuid uuId = new Uuid();    
                Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),  
                                                                                        Is_Latest__c = true,
                                                                                        Loan__c = loanApplicationId, 
                                                                                        Integration_Master__c = masterRecord.Id,
                                                                                        Related_Loan_Application__c = relatedLoanApplicationId);
                utilityInstance.requestInstance.checklistRecord = integrationChecklist; 
                utilityInstance.requestInstance.request = (String)generateRequest(new List<Object>{ getOpportunityInfo(), relatedLoanApplicationList}).get(0);
                response = utilityInstance.initiateCallout();
                utilityInstance = null;
            }
        }
        return response;
    }

    /**
     * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
     * @author Deepesh Bansal | 26-02-2026 
     * @return Opportunity 
     **/
    private Opportunity getOpportunityInfo() {
        if (loanApplication == null) {
            try {
                loanApplication = [SELECT Id, Retry_Count__c, Name, Branch__r.Branch_Code__c,Branch__r.Custodian_Code__c, 
                            Requested_Loan_Amount__c, Branch__r.Name, Tenure__c, EMI_Start_Date__c, Repayment_Mode__c, 
                            MMFSL_Executive_Name__c, Application_Number__c, TA_Ref_No__c, DO_Number__c, DO_Issuance_Date__c,
                            Secondary_Lead_Source_Code_Name__c,Sanctioned_Loan_Amount__c,Offer_EMI__c, BE_Code__c,Sector__c,
                            Application_Id__c,Disbursement_To__c,Repayment_Account_from__c,Contract_Type__c,Parent_Contract_Number__c,
                       		ECC_Parent_Sanction_Amount__c,ECC_Parent_Instalment_Frequency__c,ECC_Parent_Instalment_Amount__c,
                       		Loan_Account_Number__c,Parent_Closure_Value__c, BE_Disbursement_Remarks__c, Credit_Days__c 
                       		from Opportunity where Id =: loanApplicationId WITH SYSTEM_MODE];
            } catch (QueryException e) {
                throw new GenericException('ER0018', true); // throwing generic exception with error code. 
            }
        }
        return loanApplication;
    }

    /**
     * @description Created this function to return metadata value on the basis of instance value passed.
     * @author Deepesh Bansal | 26-02-2026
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
    * @description This class is used to create Response wrapper
    */
    public class ResponseWrapper {
        public List<CLS_Error> error;
        public CLS_Success success;
    }

    /**
    * @description This class is used to create Error wrapper
    */
    public class CLS_Error {
        public String type;
        public String value;
    }

    /**
    * @description This class is used to create Success wrapper
    */
    public class CLS_Success {
        public String loanAccountNumber;
        public String status;
        public String disbursalStatus;
    }

    /**
    * @description This class is used to create request wrapper
    */
    public class RequestWrapper {
        public CLS_RequestHeader requestHeader;
        public String loanAccountNumber;
        public String requestChannel;
    }

    /**
    * @description This class is used to as a sub-node for requestHeader
    */
    class CLS_RequestHeader {
        public Integer tenantId;
        public CLS_UserDetails userDetail;
    }

    /**
    * @description This class is used to as a sub-node for requestHeader
    */
    class CLS_UserDetails {
        public String userCode;
        public Integer branchId;
    }
}