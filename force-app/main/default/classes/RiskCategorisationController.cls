/**========================================================================================
* @author : RiskCategorisationController
* @description Controller Class of Trigger Risk Categorisation API
* Created Date: [12/12/2024]
* Created By: Deepesh 
* 
* Date Modified                Modified By                  Description of the update
*  12/12/2024                  Deepesh Bansal                 
===========================================================================================*/
public without sharing class RiskCategorisationController {
    /**
    * @description This method is called from flow (Loan Application : To perform related actions on Insert or Update) to trigger risk categorisation API
    * @author Deepesh Bansal | 12-12-2024 
    * @param opp 
    **/
    @InvocableMethod(label='Risk Categorisation API Controller' description='Call Risk Categorisation API' category='API Callout')
    public static void callRiskCategorisationAPI(List<Opportunity> opp) {
        try {
            List<String> result = new List<String>();
            String oppId;
            if(opp.size() > 0 && !opp.isEmpty() == true){
                oppId = opp[0].Id;
            }
         	if(oppId != null){
                List<Applicant__c> allApplicants = getApplicants(oppId);
                System.enqueueJob(new RiskCategorisationQueueable(getApplicablePersonaForRiskAPI(allApplicants)), 0); //Number of applicant will be in the range of 1-10. So This won't hit the number of Queueable limit. 
                opp[0].Risk_Categorisation_API_Triggered__c = true;
                update AS SYSTEM opp;
            }
        } catch (Exception e) {
            Log.error(e, Log.SeverityType.High);
            Log.saveLogs(); // to insert the logs 
        }
    }

    /**
    * @description This method is used to get the list of applicant and persona combination which needs to be triggered for risk categorisation API
    * @author Deepesh Bansal | 26-02-2026
    * @param opp 
    **/
    private static List<ApplicantDetailsWrapper> getApplicablePersonaForRiskAPI(List<Applicant__c> applicantList) {
        List<ApplicantDetailsWrapper> applicantDetailsWrapperList = new List<ApplicantDetailsWrapper>();
        List<String> allowedApplicantType = Risk_Categorisation_Parameter__mdt.getInstance('Allowed_Applicant_Persona').value__c?.Split(';');
        for(Applicant__c app : applicantList){
            if(allowedApplicantType.contains(app.Applicant_Type__c)){
                ApplicantDetailsWrapper appDetailWrapper = new ApplicantDetailsWrapper();
                appDetailWrapper.applicantId = app.Id;
                appDetailWrapper.applicantType = app.Applicant_Type__c;
                applicantDetailsWrapperList.add(appDetailWrapper);
            } 
            if(app.Party_Relationships__r != null && app.Party_Relationships__r.size() > 0){
                for(Party_Relationship__c partyRelationship : app.Party_Relationships__r){
                    ApplicantDetailsWrapper appDetailWrapper = new ApplicantDetailsWrapper();
                    appDetailWrapper.applicantId = partyRelationship.Related_Party__c;
                    appDetailWrapper.applicantType = partyRelationship.Type__c;
                    appDetailWrapper.partyRelationshipId = partyRelationship.Id;
                    applicantDetailsWrapperList.add(appDetailWrapper);
                }
            }
        }
        return applicantDetailsWrapperList;
    }

    private static List<Applicant__c> getApplicants(String oppId){
        List<Applicant__c> applicants = [SELECT Id, Applicant_Type__c, (SELECT Id, Type__c, Related_Party__c FROM Party_Relationships__r) FROM Applicant__c WHERE Loan__c =: oppId  WITH SYSTEM_MODE];
        return applicants;
    }

    /**
    * @description This Class store the details about persona and applicant in a wrapper    
    * @author Deepesh Bansal | 26-02-2026
    * @param opp 
    **/
    public class ApplicantDetailsWrapper{
        public String applicantId;
        public String applicantType;
        public String partyRelationshipId;
    }
}