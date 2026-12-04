/**
 * @author      Adarsh
 * @date        07/01/2026
 * @description Controller class for GST Verification Report LWC Component
 * Modification Log:
 * Test class : GstVerificationReportControllerTest
 * --------------------------------------------------------------------------------------------
 * Developer               Date          Description
 * --------------------------------------------------------------------------------------------
 * Adarsh                  07/01/2026    Controller class for GST Verification Report LWC Component
 */
public with sharing class GstVerificationReportController {
    
    private static List<String> applicantTypes = new List<String>{GlobalConstants.APPLICANT};

    /**
     * @description Get Applicant Details for embedded component
     * @param recordId - The Loan/Opportunity record Id
     * @return List<String> - Set of Applicant Data
     */
    @AuraEnabled
    public static List<ApplicantWrapper> getApplicantDetails(String recordId) {
        // Add Other type of applicant
        applicantTypes.add(GlobalConstants.CO_APPLICANT);
        applicantTypes.add(GlobalConstants.GUARANTOR);
        List<ApplicantWrapper> applicants = new List<ApplicantWrapper>();
        if (recordId != null) {
            // Query all applicants based on applicant type
            for(Applicant__c app : [SELECT Id, Applicant_Type__c, Applicant_Full_Name__c FROM Applicant__c 
                                            WHERE Applicant_Type__c IN :applicantTypes AND Loan__c = :recordId 
                                            AND (Entity_Type__c = :GlobalConstants.NON_INDIVIDUAL or (Constitution__c = 'PROPFERM ' and Entity_Type__c = :GlobalConstants.INDIVIDUAL))AND GSTIN_Number__c != null
                                            WITH SYSTEM_MODE 
                                            ORDER BY Applicant_Type__c]){
                                                    
                ApplicantWrapper applicantWrapper = new ApplicantWrapper();
                applicantWrapper.id = app.Id;
                applicantWrapper.applicantType = app.Applicant_Type__c + '-' + app.Applicant_Full_Name__c;

                applicants.add(applicantWrapper);
            }
        }
        return applicants;
    }

    /**
     * @description Wrapper class for Applicant
     */
    public class ApplicantWrapper {
        @AuraEnabled
        public String id;
        
        @AuraEnabled
        public String applicantType;
    }
}