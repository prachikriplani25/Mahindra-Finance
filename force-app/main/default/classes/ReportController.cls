/**
* This class is used to show reports on approval component 
* Test class : ReportControllerTest
*
*/

public with sharing class ReportController {
    
    //constants for fetching Feature_Setting__mdt 
    private final static string INSPECTION_REPORT =  'Inspection_Report';
    private final static string VALUATION_REPORT =  'Valuation_Report';

     /**
    * @description Used to generate CamReport
    * @param recordId 
    * @param approvalflow 
    * @return String 
    */
	@AuraEnabled
	public static String generateCamReport(String recordId,String approvalflow, String loanApplicationRecordType){ 
        PageReference camReport;
        if(loanApplicationRecordType=='Personal_Loan'){
            camReport = new PageReference('/apex/PLCamReport?id='+recordId);
        }else{
            camReport = new PageReference('/apex/CamReport?id='+recordId+'&approvalflow='+approvalflow);
        }
        Blob camPDF;
        if(!Test.isRunningTest()){
            camPDF = camReport.getContentAsPDF();
        }else{
            camPDF = Blob.valueOf('Test PDF content');   
        }
        List<ContentVersion> contentVersionList = [SELECT ContentDocumentId 
                                                   FROM ContentVersion 
                                                   WHERE FirstPublishLocationId =:recordId AND 
                                                   Title = 'CamReport' 
                                                   WITH SYSTEM_MODE];
        ContentVersion conVer = new ContentVersion();
        conVer.PathOnClient = 'CamReport.pdf';
        conVer.Title = 'CamReport';
        conVer.VersionData = camPDF;
        Id contDocId;
        if(contentVersionList.size() > 0){
            conVer.ContentDocumentId = contentVersionList[0].ContentDocumentId;
            insert as system conVer;
            contDocId = conVer.ContentDocumentId;
        }
        else{
            conVer.FirstPublishLocationId = recordId;
            insert as system conVer;
            List<ContentVersion> contentVersion = [SELECT ContentDocumentId 
                                                   FROM ContentVersion 
                                                   WHERE Id =:conVer.Id 
                                                   WITH SYSTEM_MODE];
            contDocId = contentVersion[0].ContentDocumentId;
        }
        return contDocId;
    }


    /**
* @description Used to getReport Details for valuation and bureau Report
* @param applicationId 
* @param formFactor 
* @return Map<String,Object> 
*/
    @AuraEnabled(cacheable=true)
	public static Map<String,Object> getReportDetails(Id applicationId, string formFactor){
        Map<String,Object> reportMap = new Map<String, Object>();
        List<Document_Checklist__c> reportsList = [SELECT Id,Document_Name__c,Category__c,Applicant__r.First_Name__c, Applicant__c, Applicant__r.Applicant_Type__c,
                                                    Loan__r.Vehicle_Type__c,loan__r.Contract_Type__c,Document_Master__r.Document_Name__c,Document_Master__r.Document_Sub_Category__c
                                                    FROM document_checklist__c
                                                    WHERE loan__c =: applicationId 
                                                    AND (Document_Master__r.Document_Name__c in(:GlobalConstants.BUREAU_REPORT_DOC_MASTER)  OR 
                                                          Document_Master__r.Document_Sub_Category__c =: GlobalConstants.VALUATION_REPORT) 
                                                    WITH SYSTEM_MODE 
                                                   ORDER BY CREATEDDATE DESC];
        List<Document_Checklist__c> bureauDocList = new List<Document_Checklist__c>();
        Opportunity oppRecordType=[SELECT RecordType.DeveloperName FROM Opportunity WHERE Id=:applicationId];
        for(Document_Checklist__c docList: reportsList){
            if(docList.Document_Master__r.Document_Sub_Category__c == GlobalConstants.VALUATION_REPORT){

                if(!reportMap.containsKey('ValuationReport')){
                	reportMap.put('ValuationReport', docList.Id);
                }
            }
            else if(docList.Document_Master__r.Document_Name__c == GlobalConstants.BUREAU_REPORT_DOC_MASTER){
                bureauDocList.add(docList);
            }
        }
       
        reportMap.put('BureauReport', bureauDocList);
        reportMap.put('loanApplicationRecordType', oppRecordType.RecordType.DeveloperName);
        Feature_Setting__mdt inspectionReport = Feature_Setting__mdt.getInstance(INSPECTION_REPORT);
        Feature_Setting__mdt valuationReport = Feature_Setting__mdt.getInstance(VALUATION_REPORT);

        Opportunity loanApp = LoanApplicationService.getOpportunity(applicationId);
        List<String> iRsupportedVerticals = inspectionReport.Vertical__c.split(',');
        List<String> iRsupportedContractTypes = inspectionReport.Contract_Type__c.split(',');
        List<String> vRsupportedVerticals = valuationReport.Vertical__c.split(',');
        List<String> vRsupportedContractTypes = valuationReport.Contract_Type__c.split(',');
        
        if(vRsupportedVerticals.contains(loanApp.Sector__c) && vRsupportedContractTypes.contains(loanApp.Contract_Type__c)){
            reportMap.put('ValuationReportIsApplicable', true);
        }
        List<Query_Verification__c> cpvList = [Select Id,Address__r.Applicant__r.Applicant_Type__c,FI_Remarks__c from Query_Verification__c 
                                               where Applicant__r.loan__c =: applicationId
                                               AND Address__r.is_active__c = true
                                               WITH SYSTEM_MODE];
        if(!cpvList.isEmpty()){
            reportMap.put('cpvPresent', true);
            for(Query_Verification__c tempQVRec : cpvList){
                if(tempQVRec.Address__r.Applicant__r.Applicant_Type__c == GlobalConstants.APPLICANT && String.isNotBlank(tempQVRec.FI_Remarks__c)){
                    reportMap.put('primaryApplicantFIRemarks', tempQVRec.FI_Remarks__c);
                }
            }
} 
        
        
        List<Query_Verification__c> inspectionList = [Select Id from Query_Verification__c 
                                               where Asset_Name__r.Loan__c = :applicationId
                                               WITH SYSTEM_MODE];
        if(!inspectionList.isEmpty()){
 
            if(iRsupportedVerticals.contains(loanApp.Sector__c) && iRsupportedContractTypes.contains(loanApp.Contract_Type__c)){
                reportMap.put('InspectionReportIsApplicable', true);
            }
        } 
        return reportMap;
    }
    
}