/**
** @author        Apoorva
** @date          10/02/2025
** @description   This class is for sending risk alert notification to Posidex
** Modification Log:
** Test class : FCUApplicantControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Apoorva           	10/02/2025      Initial Version
**
*/
public with sharing class FCUApplicantController {
    @AuraEnabled(cacheable=true)
    public static List<Applicant__c> getApplicants(Id opportunityId) {
        List<Applicant__c> app=[SELECT Id, Name, CIF_Number__c, Loan__c,Applicant_Type__c, Risk_Alert__c 
                FROM Applicant__c WHERE Loan__c = :opportunityId WITH SYSTEM_MODE];
        return app;
    }
    
    @AuraEnabled
    public static String processApplicants(Id opportunityId, List<Map<String, Object>> applicantUpdates) {
        Opportunity opp=[SELECT FCU_Manager__c FROM Opportunity WHERE Id=:opportunityId WITH SYSTEM_MODE];
        if(opp.FCU_Manager__c!=UserInfo.getUserId()){
            return System.Label.Only_Manager_Allowed_Posidex_API;
        }
        if (applicantUpdates == null || applicantUpdates.isEmpty()) {
            return System.Label.Posidex_API_No_Application_Data;
        }
        
        try {
            List<Applicant__c> applicantsToUpdate = new List<Applicant__c>();
            
            for (Map<String, Object> appUpdate : applicantUpdates) {
                Id applicantId = (Id) appUpdate.get('Id');
                Boolean oldRiskAlert = (Boolean) appUpdate.get('oldRiskAlert');
                Boolean newRiskAlert = (Boolean) appUpdate.get('newRiskAlert');
                // Prevent unchecking Risk Alert once checked
                if (oldRiskAlert && !newRiskAlert) {
                    return System.Label.Posidex_API_Uncheck_Error;
                }
                if (newRiskAlert && oldRiskAlert) {
                    return System.Label.Posidex_API_already_Checked;
                }
                applicantsToUpdate.add(new Applicant__c(
                    Id = applicantId,
                    Risk_Alert__c = newRiskAlert
                ));
            }
            
            if (!applicantsToUpdate.isEmpty()) {
                update applicantsToUpdate;
            }
            return 'Record Updated';
        } catch (Exception e) {
            return 'Error: ' + e.getMessage();
        }
    }
    @AuraEnabled
    public static string makeCallout(Id opportunityId) {
        
            // Call Posidex API after update
            Set<String> failedApplicants = FCUPosidexAPIIntegrationHandler.sendPosidexFlag(opportunityId);
            
            if (failedApplicants.isEmpty()) {
                
                return System.Label.Posidex_API_Success_Msg;
            } else {
                return System.Label.Posidex_API_failure_Error_Msg + String.join(new List<String>(failedApplicants), ', ');
            }
    }
    
}