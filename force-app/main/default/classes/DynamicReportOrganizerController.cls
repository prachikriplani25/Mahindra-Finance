public with sharing class DynamicReportOrganizerController {
    @AuraEnabled(cacheable=true)
    public static ResponeWrapper getApplicantsDetail(Id recordId) {
        ResponeWrapper responseWrapper = new ResponeWrapper();
        responseWrapper.applicantList = new List<ApplicantWrapper>();

        if (recordId != null) {
            Map<String, Object> appliBinds = new Map<String, Object>{'recordId' => recordId};
            String applicantQuery = 'SELECT Id, Applicant_Type__c, Applicant_Full_Name__c FROM Applicant__c WHERE Loan__c =: recordId';
            List<Applicant__c> applicants = Database.queryWithBinds(applicantQuery, appliBinds, AccessLevel.USER_MODE);
            for (Applicant__c applicant : applicants) {
                ApplicantWrapper applicantWrapper = new ApplicantWrapper();
                applicantWrapper.applicantId = applicant.Id;
                applicantWrapper.applicantName = applicant.Applicant_Full_Name__c;
                applicantWrapper.applicantDisplayName = applicant.Applicant_Full_Name__c + ' (' + applicant.Applicant_Type__c + ')';
                applicantWrapper.applicantType = applicant.Applicant_Type__c;
                applicantWrapper.order = getApplicantOrder(applicant.Applicant_Type__c);
                responseWrapper.applicantList.add(applicantWrapper);
            }
        }
        if (responseWrapper.applicantList.isEmpty()) {
            responseWrapper.isSuccess = false;
            responseWrapper.message = 'No Record Found';
        } else {
            responseWrapper.isSuccess = true;
        }
        return responseWrapper;
    }
	@AuraEnabled
    public static ApplicationWrapper getLoanApplication(Id recordId) {
        Applicant__c applicant = [SELECT Id,Name,Loan__c,Loan__r.BE_Code__c,Loan__r.CreatedDate,Loan__r.Application_Number__c,Loan__r.Name FROM Applicant__c WHERE Id =:recordId];
        ApplicationWrapper loan = new ApplicationWrapper();
        loan.applicationId = applicant.Loan__c;
        loan.beCode = applicant.Loan__r.BE_Code__c;
        loan.createdDate = applicant.Loan__r.CreatedDate.date();
        loan.applicationNumber = App_Constants__mdt.getInstance('SOA_Application_Number').Value__c;
        loan.applicationName = applicant.Loan__r.Name;
        loan.applicantName = applicant.Name;
        return loan;
    }
    /**
    * @description Returns the Id of the 'Application to Application Asset Dedupe' report.
    *              Used by the Asset Dedupe Report button in dynamicRecordOrganizer LWC.
    * @author Sayalee | 12/Mar/2026 | MT-14675
    * @return Id of the report, or null if not found
    **/
    @AuraEnabled(cacheable=true)
    public static Id getAssetDedupeReportId() {
        return [SELECT Id FROM Report WHERE DeveloperName = :GlobalConstants.ASSET_DEDUPE_REPORT_DEVELOPER_NAME WITH USER_MODE LIMIT 1]?.Id;
    }
    
    @AuraEnabled
    public static ResponeWrapper getContracts(String applicantId) {
        ResponeWrapper responseWrapper = new ResponeWrapper();
        CustomerService.ECCResult result = CustomerService.getCustomerContracts(applicantId);

        System.debug('Result from CustomerService: ' + result.data);

        if (result != null && result.data != null && !result.data.isEmpty()) {
            responseWrapper.contractList = new List<ContractWrapper>(); // Initialize contracts list

            // Loop through the CustomerContract objects and add the contract details
            for (CustomerService.CustomerContract contract : result.data) {
                if (contract.HPA_NO != null) {
                    ContractWrapper contractWrapper = new ContractWrapper();
                    contractWrapper.cifNo = contract.CLUSTER_ID; //PL-2067
                    contractWrapper.hpaNo = contract.HPA_NO;
                    contractWrapper.hpaDate = contract.HPA_DATE;
                    contractWrapper.srcSystemName = contract.SRC_SYSTEM_NAME;
                    responseWrapper.contractList.add(contractWrapper);
                }
            }
            System.debug('responseWrapper' + responseWrapper);
            responseWrapper.isSuccess = true;
        } else {
            responseWrapper.isSuccess = false;
            responseWrapper.message = 'No Contracts Found';
        }

        System.debug('Response Wrapper: ' + responseWrapper);
        return responseWrapper; // Return the response wrapper
    }

    private static Integer getApplicantOrder(String applicantType) {
        if (applicantType != null && applicantType != '') {
            if (applicantType == GlobalConstants.APPLICANT) {
                return 1;
            } else if (applicantType == GlobalConstants.CO_APPLICANT) {
                return 2;
            } else if (applicantType == GlobalConstants.GUARANTOR) {
                return 3;
            } else if (applicantType == GlobalConstants.REFERENCE) {
                return 4;
            } else {
                return 5;
            }
        }
        return 999;
    }

    public class ResponeWrapper {
        @AuraEnabled
        public Boolean isSuccess { get; set; }
        @AuraEnabled
        public String message { get; set; }
        @AuraEnabled
        public List<ApplicantWrapper> applicantList { get; set; }
        @AuraEnabled
        public List<ContractWrapper> contractList { get; set; } // Holds contract details
    }

    public class ApplicantWrapper {
        @AuraEnabled
        public Id applicantId { get; set; }
        @AuraEnabled
        public String applicantName { get; set; }
        @AuraEnabled
        public String applicantDisplayName { get; set; }
        @AuraEnabled
        public String applicantType { get; set; }
        @AuraEnabled
        public Integer order { get; set; }
    }
    
    public class ApplicationWrapper {
        @AuraEnabled
        public Id applicationId { get; set; }
        @AuraEnabled
        public String beCode { get; set; }
        @AuraEnabled
        public Date createdDate { get; set; }
        @AuraEnabled
        public String applicationNumber { get; set; }
        @AuraEnabled
        public String applicationName { get; set; }
        @AuraEnabled
        public String applicantName { get; set; }
    }
    
    public class ContractWrapper {
        @AuraEnabled
        public String cifNo { get; set; }  //PL-2067
        @AuraEnabled
        public String hpaNo { get; set; }
        @AuraEnabled
        public String hpaDate { get; set; }
        @AuraEnabled
        public String srcSystemName { get; set; }
    }
}