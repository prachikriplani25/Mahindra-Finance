/**
** @author        Mukund Mundada
** @date          23/10/2025
** @description   This is a controller class for internalExposureDisplay LWC Component
** Test class : InternalExposureDisplayControllerTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Mukund           	23/10/2025      Initial Version
**
*/
public with Sharing class InternalExposureDisplayController {
    private static List<String> applicantTypes = new List<String>{GlobalConstants.APPLICANT,GlobalConstants.CO_APPLICANT,GlobalConstants.GUARANTOR};
        
        /**
        * @description
        * This method is used to send ApplicantWrapper with Internal Exposure Display Information
        * @param recordId
        * @return List of Wrapper
        **/
        @Auraenabled
        public static List<ApplicantWrapper> getApplicantDetails(String recordId){
            List<ApplicantWrapper> applicantWrapperList = new List<ApplicantWrapper>();
            if(recordId != null){
                Map<Id, Applicant__c> applicantMap = new Map<Id, Applicant__c>([SELECT Id,Name,Loan__r.Name, Applicant_Full_Name__c ,Existing_or_New_Customer__c, Applicant_Type__c, Mobile_Number__c,
                                                                                Guarantor_as_Guarantor_Count__c,Guarantor_Delinquency_Count__c,
                                                                                (SELECT Id, Agreement_Date__c, Customer_Name__c, Name, Entity_Type__c, Asset_Description__c,
                                                                                 RC_Number__c, Vertical__c, Loan_Type__c, Finance_Amount__c, EMI_Rs__c, Paid_Count_of_EMI_Paid__c,
                                                                                 Tenure__c,Outstanding_Amount__c, Ageing__c, Peak_Delay__c, Peak_Delay_Month__c, Average_Delay__c,
                                                                                 POS_Principle_o_s__c,Contract_Status__c,Total_Receivable__c,Current_dpd__c
                                                                                 FROM Dedupe_Contract_Details__r )
                                                                                FROM Applicant__c 
                                                                                WHERE Applicant_Type__c in: applicantTypes and Loan__c =: recordId WITH SYSTEM_MODE ORDER BY Applicant_Type__c]);
                
                for(Applicant__c applicantRec : applicantMap.values()){
                    ApplicantWrapper applicantWrapper = new ApplicantWrapper(applicantRec);
                    if(!applicantWrapper.dedupeContractDetails.isEmpty()){
                        applicantWrapperList.add(applicantWrapper);
                    }
                }
            }
            return applicantWrapperList;
        }
    
    public class ApplicantWrapper{
        /** @description Unnique Id 
        ** @return String
        */
        @AuraEnabled
        public  string id {get;set;}
        /** @description loan appliocation name 
        ** @return String
        */
        @AuraEnabled
        public  string loanApplicationName {get;set;}
        /**
        * @description Applicant name
        * @return String 
        */   
        @AuraEnabled
        public  string applicantName {get;set;}
        /**
        * @description type of applicant
        * @return String 
        */  
        @Auraenabled
        public String applicantType {get; set;}
        /**
        * @description report Id
        * @return String 
        */  
        @Auraenabled
        public String reportId {get; set;}
        /**
        * @description List of query verification
        * @return List<FIReportWrapper>  
        */  
        @Auraenabled
        public List<Dedupe_Contract_Detail__c> dedupeContractDetails {get; set;}
        /**
        * @description Total number of contracts
        * @return Decimal
        */
        @AuraEnabled
        public Decimal totalNumberOfContracts {get; set;}
        /**
        * @description Delinquency count
        * @return Decimal
        */
        @AuraEnabled
        public Decimal delinquencyCount {get; set;}
        /**
        * @description Non delinquency count
        * @return Decimal
        */
        @AuraEnabled
        public Decimal nonDelinquencyCount {get; set;}
        /**
        * @description Flag to show guarantor specific metrics
        * @return Boolean
        */
        @AuraEnabled
        public Boolean showGuarantorMetrics {get; set;}
        
        /**
        * @description Constructor to set the properties
        * @param applicantRec
        **/ 
        public ApplicantWrapper(Applicant__c applicantRec ){
            id=applicantRec.Id;
            reportId=[SELECT Id,DeveloperName, Name FROM Report where DeveloperName ='Internal_Exposure_Details']?.id;
            applicantName=applicantRec.Name;
            loanApplicationName=applicantRec.Loan__r.Name;
            applicantType = applicantRec.Applicant_Type__c+ '-'+applicantRec.Applicant_Full_Name__c+' ('+applicantRec.Existing_or_New_Customer__c+' Customer)';
            dedupeContractDetails = applicantRec.Dedupe_Contract_Details__r;
            totalNumberOfContracts = applicantRec.Guarantor_as_Guarantor_Count__c != null ? applicantRec.Guarantor_as_Guarantor_Count__c : 0;
            delinquencyCount = applicantRec.Guarantor_Delinquency_Count__c != null ? applicantRec.Guarantor_Delinquency_Count__c : 0;
            nonDelinquencyCount = totalNumberOfContracts - delinquencyCount;
            showGuarantorMetrics = applicantRec.Applicant_Type__c == GlobalConstants.GUARANTOR;
        }
    }
}