/**========================================================================================
* @author : Nikhil
* @description Controller Class of Upload bureaureport Component
* Created Date: [08/06/2023]
* Created By: Nikhil Kulkarni 
* 
* Date Modified                Modified By                  Description of the update
*  20-06-2026			       Nikhil Kulkarni                Created Test Class
===========================================================================================*/
public with sharing class BureauReportUploadController {
    
    /**
    * @description method to call dms api and update document checklist record
    * @param  base64 base64 file content
    * @param recordId parent record id
    * @param documentChecklistRecord document checklist record
    */
    @AuraEnabled
    public static void handleUpload(string payload) {
        try{
            system.debug(payload);
            uploadbureauWrapper bureauReport = (uploadbureauWrapper) JSON.deserialize(payload, uploadbureauWrapper.class);
            system.debug(bureauReport);
            List<string> applicantTypes = new List<string>{'Applicant'};
            List<Applicant__c> appplicant = ApplicantService.getApplicants(bureauReport.applicationId,applicantTypes);
            if(appplicant.size() >= 1){
                Bureau_Response__c bureauResponse = new Bureau_Response__c();
                List<Bureau_Response__c> existingBureauResponse = getBureauResponse(appplicant[0].Id);
                if(existingBureauResponse.size() >= 1){
                    bureauResponse = existingBureauResponse[0];
                    bureauResponse.Name = bureauReport.bureauAgency;
                    bureauResponse.Bureau_Report_Available__c = bureauReport.reportAvailable;
                    bureauResponse.Credit_Score__c = Decimal.valueOf(bureauReport.bureauScore);
                }else{
                    bureauResponse.Applicant__c = appplicant[0].Id;
                    bureauResponse.Name = bureauReport.bureauAgency;
                    bureauResponse.Bureau_Report_Available__c = bureauReport.reportAvailable;
                    bureauResponse.Credit_Score__c = Decimal.valueOf(bureauReport.bureauScore);
                }
                Upsert As System bureauResponse;

                if(bureauReport.reportAvailable == 'Yes'){
                    Document_Checklist__c docChecklist = getBureauReportDocCheckList(bureauReport.fileName,bureauReport.applicationId,bureauReport.contentType);
                    if(docChecklist != null){
                        uploadDocument(bureauReport.reportFile ,bureauReport.applicationId, docChecklist);
                    }
                    system.debug(docChecklist);
                }
            }else{
                throw new GenericException('No Applicant Present.', true);
            }
            
        }catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
    }

    public Class uploadbureauWrapper{
        @auraEnabled public string personaType;
        @auraEnabled public string applicationId;
        @auraEnabled public string bureauAgency;
        @auraEnabled public string bureauScore;
        @auraEnabled public string reportAvailable;
        @auraEnabled public string reportFile;
        @auraEnabled public string fileName;
        @auraEnabled public string contentType;
        
    }
    /**
    * @description method to get existing Bureau Response
    * @param  applicantId
    */
    public static List<Bureau_Response__c> getBureauResponse(string applicantId){
        List<Bureau_Response__c> bureauRespo = new List<Bureau_Response__c>();

        bureauRespo = [SELECT Id,Applicant__c,Credit_Score__c,Bureau_Report_Available__c,Name 
                        FROM Bureau_Response__c 
                        WHERE Applicant__c =: applicantId order by CreatedDate Limit 1];

        return bureauRespo;
    }

    /**
    * @description method to call dms api and update document checklist record
    * @param  base64 base64 file content
    * @param recordId parent record id
    * @param documentChecklistRecord document checklist record
    */
    @AuraEnabled
    public static void uploadDocument(String base64, Id recordId, Document_Checklist__c documentChecklistRecord) {
        try{
        	DMSAddIntegrationHandler.addDMSDocument(recordId, EncodingUtil.base64Decode(base64), documentChecklistRecord, '');
        }catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
    }
    
     /**
    * @description method to get create manual underwriter document checklist
    * @param  fileName
    * @param  loanApplicationId
    * @param  contentType
    * @return List<Document_Checklist__c> 
    */
    @AuraEnabled
    public static Document_Checklist__c getBureauReportDocCheckList(String fileName,
                                                             Id loanApplicationId,
                                                             String contentType) {
     Document_Checklist__c docChecklist;
     try{
       
        List<Document_Master__c> underwriterDocMaster = [SELECT Id From Document_Master__c
                                                                WHERE Active__c = TRUE
                                                                AND Document_Name__c = 'Bureau Report'
                                                                WITH SYSTEM_MODE
                                                                LIMIT 1                  
                                                                ];
        if(underwriterDocMaster!=null && !underwriterDocMaster.isEmpty()){
             docChecklist =  new Document_Checklist__c(Document_Name__c=fileName,
                                                        Document_Master__c = underwriterDocMaster[0].Id,
                                                        Loan__c =loanApplicationId,
                                                        Content_Type__c = contentType,
                                                        Document_Received_Date__c = System.Now(),
                                                        Uploaded_by__c = isCreditUser() ? 'Credit User' : 'Sales User'
                                                        );
             Insert as system docChecklist;

             docChecklist = [SELECT Id, Applicant__c, Loan__c,Remarks__c,
                                    Document_Master__r.Document_Name__c , Document_Name__c , 
                                    Content_Type__c, Status__c, View_Document__c,
                                    Loan__r.Application_Id__c,Checklist_ID__c
                            From Document_Checklist__c 
                            WHERE Id=:docChecklist.Id 
                            WITH SYSTEM_MODE Limit 1];
         }           
        }catch(Exception ex){
			AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
            //new AuraHandledException(ex.getMessage());
        }                                                                  
      return  docChecklist;                                                                
    }
    
    
	// create a method to check whether the user is credit user using the user branch mapping with type credit manager
    @AuraEnabled(Cacheable = true)
    public static Boolean isCreditUser() {
        try {
            List<User_Branch_Mapping__c> userBranchMapping = [SELECT Id FROM User_Branch_Mapping__c WHERE User__c = :UserInfo.getUserId() AND Type__c = 'Credit Manager' LIMIT 1];
            return !userBranchMapping.isEmpty();
        } catch (Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage()); throw e;
        }
    }
}