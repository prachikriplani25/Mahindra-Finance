/**
** @author        Sayalee Kulkarni
** @date          25/04/2024
** @description   This class is used to trigger the Combined PDF Generation API
** Test class     ReportOrganizerControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      25/04/2024     UDBTEY-4625      Initial Version
**
*/
public with sharing class ReportOrganizerController {

    private final static string INSPECTION_REPORT =  'Inspection_Report';

    /**
    * @description Used to get Applicant records
    * @param opportunityId 
    * @return String
    */
	@AuraEnabled(cacheable=true)
    public static String getApplicantDetails(String opportunityId){
		
        Map<String,String> applicantNameAndIds = new Map<String,String>();
        if(String.isNotBlank(opportunityId)){
            
            for(Applicant__c currentApplicant : [SELECT Id, Name,Applicant_Type__c FROM Applicant__c WHERE Loan__c =: opportunityId WITH USER_MODE]){
                if(currentApplicant.Applicant_Type__c == 'Applicant'){
                     applicantNameAndIds.put(currentApplicant.Name,'-'+currentApplicant.Id);
                }else{
                     applicantNameAndIds.put(currentApplicant.Name,currentApplicant.Id);
                }
            } 
        }
        return JSON.serialize(applicantNameAndIds);
    }

    /**
    * @description Used to check if the Vertical/Sector of Current record is peresent in Custom Metadata record Vertical_Sector__mdt
    * @param recordId 
    * @return String
    */
    @AuraEnabled(cacheable=true)
    public static Map<String, Boolean> getReportVisibility(String recordId){
        Map<String, Boolean> reportVisibilityMap = new Map<String, Boolean>();
        Feature_Setting__mdt inspectionReport = Feature_Setting__mdt.getInstance(INSPECTION_REPORT);
       
        List<Opportunity> oppList = [SELECT Sector__c FROM Opportunity WHERE Id =: recordId WITH USER_MODE];

        if(!oppList.isEmpty()){
            reportVisibilityMap.put('inspectionReport', inspectionReport.Vertical__c.contains(oppList[0].Sector__c));
        }
        return reportVisibilityMap;
       
    }

     /**
    * @description used to get bureau report
    * @param applicationId
    * @return Id
    */
    @AuraEnabled(cacheable=true)
    public static Id getBureauReport(String applicationId) {
        Id docId = null;
            List<Document_Checklist__c> docCheckList = [Select Id from document_checklist__c  
                                                        where loan__c =: applicationId and 
                                                        Document_Master__r.Document_name__c =:GlobalConstants.BUREAU_REPORT_DOC_MASTER 
                                                        WITH SYSTEM_MODE];
            if(!docCheckList.isEmpty()){
                docId = docCheckList[0].Id;
            }
        return docId;
    }
}