/**
** @author        Sachin Badgujar
** @date          22/12/2023
** @description   This class is used to make DDAS integration
** Test class     DDASIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sachin Badgujar      22/12/2023     UDBTEY-5916      Initial Version
**
*/
public without sharing class DDASIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
*  @description To defer the DML operation
*/
    public static void deferDML(){
        skipDML = true;
    }

/**
* @description This is used for Single Asset DDAS API QR insert
* @param applicationId
* @return IntegrationUtility.ResponseWrapper 
**/
    public static IntegrationUtility.ResponseWrapper insertQRAudit(Id applicationId){
        return insertQRAudit(applicationId, null);
    }
    
    /**
* @description This is used for Multi Asset DDAS API QR insert for Related Loan Application if Related Loan Application is present
* @param applicationId
* @return IntegrationUtility.ResponseWrapper 
**/
    public static IntegrationUtility.ResponseWrapper insertQRAudit(Id applicationId, Id relatedLoanApplicationId){
        IntegrationUtility.ResponseWrapper response;
        if(applicationId !=null){
            List<Related_Loan_Application__c> relatedLoanApplicationList;
            List<Loan_Asset__c> loanAssetRecords = Utility.getLoanAssetRecords(new Set<String>{applicationId});
            List<Opportunity>  loanApplicationList =  Utility.getLoanRecords(new Set<String>{applicationId});
            List<Applicant__c> primaryApplicantList = ApplicantService.getApplicant(applicationId,GlobalConstants.APPLICANT);
            if(relatedLoanApplicationId != null){
                String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
            }
            
            utilityInstance = new IntegrationUtility(GlobalConstants.DDAS_INTEGRATION_MASTER);
            
            utilityInstance.deferDML();
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c();
            integrationChecklist.Loan__c = applicationId;
            integrationChecklist.Reference_ID__c = uuId.getValue();
            if(relatedLoanApplicationId != null){
                integrationChecklist.Related_Loan_Application__c = relatedLoanApplicationId;
            }
            
            DDASIntegrationHandler handler = new DDASIntegrationHandler();
            
            utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{
                loanApplicationList[0],
                    primaryApplicantList[0],
                    loanAssetRecords, 
                    relatedLoanApplicationList
                    }).get(0);
            
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            response = utilityInstance.initiateCallout();
            
        }else{
            throw new GenericException('ER0005');
        }
        return response;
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
        Applicant__c primaryApplicant;
        Integration_Checklist__c  intgChecklist;
        List<Related_Loan_Application__c> relatedLoanApplications;
        
        Schema.DescribeSObjectResult recordTypes = Applicant__c.SObjectType.getDescribe();
        Map<String,Id> applicantRecordTypes = new Map<String,Id>();
        
        for(Schema.RecordTypeInfo recordType : recordTypes.getRecordTypeInfos()){
            applicantRecordTypes.put(recordType.getName(),recordType.getRecordTypeId());
        }
        
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof List<Loan_Asset__c>) {
                    loanAssetRecords = (List<Loan_Asset__c>) objParam;
                }
                if (objParam instanceof Applicant__c) {
                    Applicant__c applicantRecord = (Applicant__c) objParam;
                    if(applicantRecord.RecordTypeId == applicantRecordTypes.get(GlobalConstants.APPLICANT)){
                        primaryApplicant = applicantRecord;
                    }
                }
                if (objParam instanceof Opportunity) {
                    loanApplication = (Opportunity) objParam;
                }
                if (objParam instanceof List<Related_Loan_Application__c>) {
                    relatedLoanApplications = (List<Related_Loan_Application__c>) objParam;
                }
            }
        }
        
        return new List<String>{
            dataGenerator(loanApplication,primaryApplicant,loanAssetRecords, relatedLoanApplications)
                };
                    }
    
    /**
* @description This method generated request body
* @param  loanApplication
* @param  primaryApplicant
* @param  loanAssetRecords
* @param  intgChecklist
* @return String
*/
    public String dataGenerator(Opportunity loanApplication,
                                Applicant__c primaryApplicant,
                                // Applicant__c coApplicant,
                                // Applicant__c guarantorApplicant,
                                // Viability_Template__c primaryApplicantViabilityTemplate,
                                List<Loan_Asset__c> loanAssetRecords, 
                                List<Related_Loan_Application__c> relatedLoanApplications){
                                    requestWrapper wrapper = new requestWrapper();
                                    wrapper.RefType = 'UDO';
                                    wrapper.EncryptedCode = null;
                                    wrapper.ESB_Resp_code = null;
                                    if(relatedLoanApplications != null && !relatedLoanApplications.isEmpty()){
                                        //This is changed as part of MT-14284, To pass contract number along with Application Id
                                        // wrapper.ESB_DO_Appln_N0 = loanApplication.Application_Id__c+'-'+relatedLoanApplications[0].Loan_Account_Number__c;
                                        wrapper.ESB_DO_Appln_N0 = relatedLoanApplications[0].Loan_Account_Number__c;
                                    } else{
                                        //This is changed as part of MT-14284, To pass contract number along with Application Id
                                        // wrapper.ESB_DO_Appln_N0 = loanApplication.Application_Id__c+'-'+loanApplication.Loan_Account_Number__c;
                                        wrapper.ESB_DO_Appln_N0 = loanApplication.Loan_Account_Number__c;

                                    }
                                    wrapper.ESB_headerkey = null;
                                    wrapper.ESB_referno = null;
                                    wrapper.ESB_RCT_Cont_no = null;
                                    wrapper.ESB_RCT_Amt = null;
                                    wrapper.ESB_RT_CustomerName = primaryApplicant.Applicant_Full_Name__c;
                                    wrapper.ESB_RT_CollectionExecutiveName = null;
                                    wrapper.ESB_RT_ModeofCollection = null;
                                    wrapper.ESB_RT_ReceiptDate = null;
                                    wrapper.ESB_DO_Dlr_Code = loanAssetRecords[0].Dealer_Broker_Name__r.Dealer_Code__c;
                                    wrapper.ESB_DO_Cust_Code  = null;
                                    wrapper.ESB_DO_Value = loanApplication.Net_Disbursement_Amount__c;
                                    wrapper.ESB_MMFSLBranchName = loanApplication.branch__r.name;
                                    wrapper.ESB_ExecutiveName = null;
                                    wrapper.ESB_CustomerName = primaryApplicant.Applicant_Full_Name__c;
                                    wrapper.ESB_DealerName1 = loanAssetRecords[0].Dealer_Broker_Name__r.Name;
                                    wrapper.ESB_DealerName2 = null;
                                    wrapper.ESB_AssetName = loanAssetRecords[0].Variant__r.Name;
                                    wrapper.ESB_Financeamount = loanApplication.Sanctioned_Loan_Amount__c;
                                    wrapper.IPAddress = null;
                                    wrapper.MachineName  = null;
                                    //This is changed as part of MT-14284
                                    wrapper.ESB_Contract_Number = loanApplication.Loan_Account_Number__c;
                                    wrapper.ESB_Regn_Number = null;
                                    wrapper.ESB_Engine_number  = null;
                                    wrapper.ESBFinanciarName  = system.label.DDAS_Integration_ESBFinanciarName; 
                                    wrapper.ESBAssetDetails  = loanAssetRecords[0].Variant__r.Name;
                                    wrapper.ESBCustomerName  = primaryApplicant.Applicant_Full_Name__c;
                                    wrapper.ESBChasisNumber  = null;
                                    wrapper.ESBNocNumber = null;
                                    wrapper.ESBNocDate  = null;
                                    wrapper.ESBBranchName  = loanApplication.branch__r.name;
                                    system.debug('wrapper'+wrapper);
                                    system.debug('Jso'+JSON.serialize(wrapper));
                                    return JSON.serialize(wrapper);
                                }
    
    /**
* @description: This request wrapper
*/ 
    public class requestWrapper{
        public String RefType { get; set; }
        public String EncryptedCode { get; set; }
        public String ESB_Resp_code { get; set; }
        public String ESB_DO_Appln_N0 { get; set; }
        public String ESB_headerkey { get; set; }
        public String ESB_referno { get; set; }
        public String ESB_RCT_Cont_no { get; set; }
        public Decimal ESB_RCT_Amt { get; set; }
        public String ESB_RT_CustomerName { get; set; }
        public String ESB_RT_CollectionExecutiveName { get; set; }
        public String ESB_RT_ModeofCollection { get; set; }
        public String ESB_RT_ReceiptDate { get; set; }
        public String ESB_DO_Dlr_Code { get; set; }
        public String ESB_DO_Cust_Code { get; set; }
        public Decimal ESB_DO_Value { get; set; }
        public String ESB_MMFSLBranchName { get; set; }
        public String ESB_ExecutiveName { get; set; }
        public String ESB_CustomerName { get; set; }
        public String ESB_DealerName1 { get; set; }
        public String ESB_DealerName2 { get; set; }
        public String ESB_AssetName { get; set; }
        public Decimal ESB_Financeamount { get; set; }
        public String IPAddress { get; set; }
        public String MachineName { get; set; }
        public String ESB_Contract_Number { get; set; }
        public String ESB_Regn_Number { get; set; }
        public String ESB_Engine_number { get; set; }
        public String ESBFinanciarName { get; set; }
        public String ESBAssetDetails { get; set; }
        public String ESBCustomerName { get; set; }
        public String ESBChasisNumber { get; set; }
        public String ESBNocNumber { get; set; }
        public String ESBNocDate { get; set; }
        public String ESBBranchName { get; set; }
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