/**
** @author      :    Deepesh Bansal
** @date        :    29/11/2024
** @description :   This class is used as Call InvokeTALMSAPIQueueable class when the Retry_LMS_Integration__c is set to True
** Test class   : InvokeLMSRetryServiceTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       29/11/2024        MT-3846        Initial Version
** Deepesh Bansal       04/02/2026        MT-14284       Initial Version
** Abdul Hussain        11/06/2026        MT-XXXXX       Added PL Journey retry based on Disbursement stage and substage
**
*/
public without sharing class InvokeLMSRetryService {   
    /**
    * @description This method will be called from flow to Retry LMS API Failure
    * @author Deepesh Bansal | 29/11/2024
    * @param inputVariables 
    **/
    @InvocableMethod(label='Retry LMS Integrations' 
                     description='Retry Attempt for Failed LMS Integrations' category='Loan Application')
    public static void retryLMSIntegrations(List<Opportunity> inputVariables) {
        
        Opportunity loanApplication;
        try{
            loanApplication = !inputVariables.isEmpty() ? inputVariables[0] : null;
            if(loanApplication != null){
                validateApplicationStatus(loanApplication.Id);
                loanApplication.Retry_LMS_Integration__c = false;
                update AS SYSTEM loanApplication;
            }
        }
        catch(Exception ex)
        {
            Log.error(ex, Log.SeverityType.High);
        }
    }
    
    /**
    * @description This method will be called to analyse the status of the application and do the retry based on the status. 
    * @author Deepesh Bansal | 04/02/2026
    * @param applicationId
    * @return void
    **/
    public static void validateApplicationStatus(Id applicationId){
        List<Opportunity> loanApplications = getLoanApplicationsDetails(applicationId);
        List<Related_Loan_Application__c> relatedLoanApplicationList = new List<Related_Loan_Application__c>();
        if(loanApplications != null && !loanApplications.isEmpty()){
            Opportunity loanApplication = loanApplications[0];
            // This is used to call the Do Generation Invokeable when the Document is failed at the time of Generation. 
            if(loanApplication.StageName == GlobalConstants.DO_ISSUANCE && loanApplication.Sub_Stage__c == GlobalConstants.DO_GEN_SUB_STAGE && 
               loanApplication.Document_Checklists__r.size() > 0 && loanApplication.Document_Checklists__r[0].Document_Generation_Status__c != GlobalConstants.COMPLETED && loanApplication.Document_Checklists__r[0].DMS_Identifier__c != null){
                   String filterCondition = 'Do_Process_Started__c = true AND Do_Generation_Status__c != \'' + GlobalConstants.DO_COMPLETED + '\' AND Parent_Loan_Application__c = \'' + applicationId + '\'';
                   relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                   if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                       for(Related_Loan_Application__c relatedLoanApplication : relatedLoanApplicationList){
                           relatedLoanApplication.Do_Process_Started__c = false;
                       }
                       RelatedLoanApplicationUtility.updateRelatedLoanApplications(relatedLoanApplicationList);
                   }
                   DOGenerationInvocable.InputVariables iv = new DOGenerationInvocable.InputVariables();
                   iv.applicationId = applicationId;
                   DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{iv});
               } 
            // This is used to call Do Generation For Multi Asset
            else if(loanApplication.StageName == GlobalConstants.DO_ISSUANCE && loanApplication.Sub_Stage__c == GlobalConstants.DO_GEN_SUB_STAGE 
                    && loanApplication.Is_Do_Generation_Successful__c == false && loanApplication.DO_Number__c != null){
                        String filterCondition = 'Do_Process_Started__c = true AND Do_Generation_Status__c != \'' + GlobalConstants.DO_COMPLETED + '\' AND Parent_Loan_Application__c = \'' + applicationId + '\'';
                        relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                            for(Related_Loan_Application__c relatedLoanApplication : relatedLoanApplicationList){
                                relatedLoanApplication.Do_Process_Started__c = false;
                            }
                            RelatedLoanApplicationUtility.updateRelatedLoanApplications(relatedLoanApplicationList);
                        }
                        DoGenerationQueueable.getRelatedLoanApplication(applicationId);
                    }
            // This is used to call LMS For Loan Application Where LMS Failure on Main Loan Application
            else if(loanApplication.StageName == GlobalConstants.DO_ISSUANCE && loanApplication.Sub_Stage__c == GlobalConstants.DO_GEN_SUB_STAGE && loanApplication.Is_Do_Generation_Successful__c && 
                    loanApplication.LMS_Integration_Status__c != GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL ){
                        String filterCondition = 'LMS_Process_Started__c = true AND LMS_Integration_Status__c != \'' + GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL + '\' AND Parent_Loan_Application__c = \'' + applicationId + '\'';
                        relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                        if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                            for(Related_Loan_Application__c relatedLoanApplication : relatedLoanApplicationList){
                                relatedLoanApplication.LMS_Process_Started__c = false;
                            }
                            RelatedLoanApplicationUtility.updateRelatedLoanApplications(relatedLoanApplicationList);
                        }
                        System.enqueueJob(new InvokeTALMSAPIQueueable(applicationId,0));
                    } 
            // This is used to call LMS for Loan Application Where LMS Failure on Related Loan Application
            else if(loanApplication.StageName == GlobalConstants.DO_ISSUANCE && loanApplication.Sub_Stage__c == GlobalConstants.DO_GEN_SUB_STAGE && loanApplication.Assets_to_be_Disbursed__c > 1){
                String filterCondition = 'LMS_Process_Started__c = true AND LMS_Integration_Status__c != \'' + GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL + '\' AND Parent_Loan_Application__c = \'' + applicationId + '\'';
                relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty()){
                    for(Related_Loan_Application__c relatedLoanApplication : relatedLoanApplicationList){
                        relatedLoanApplication.LMS_Process_Started__c = false;
                    }
                    RelatedLoanApplicationUtility.updateRelatedLoanApplications(relatedLoanApplicationList);
                }
                InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(applicationId);
            } 
            // This is used to call LMS For Loan Application which belongs to IBT Contract Type
            else if(loanApplication.StageName == GlobalConstants.DO_ISSUANCE && loanApplication.Sub_Stage__c == GlobalConstants.IBT_PROCESSING_SUB_STAGE && loanApplication.Is_Do_Generation_Successful__c && 
                    loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE && 
                    loanApplication.LMS_IBT_Integration_Status__c != GlobalConstants.RJV_API_SUCCESS && loanApplication.LMS_IBT_Integration_Status__c != GlobalConstants.RJV_API_NOT_APPLICABLE){
                        System.enqueueJob(new InvokeTALMSAPIQueueable(applicationId,0));
                    }
            // This is used to call LMS For PL Journey Loan Application based on Disbursement stage and substage
            else if(loanApplication.StageName == GlobalConstants.STAGE_DISBURSEMENT && loanApplication.Sub_Stage__c == GlobalConstants.SUB_STAGE_DISBURSEMENT_IN_PROGRESS && 
                    loanApplication.LMS_Integration_Status__c != GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL){
                        System.enqueueJob(new InvokeTALMSAPIQueueable(applicationId,0));
                    } 
            // This is used to call LMS for Loan Application Where PDD API Failed //MT-17578
            else if(loanApplication.StageName == GlobalConstants.DO_ISSUANCE && loanApplication.Sub_Stage__c == 'DO Issued' && 
                    loanApplication.PDD_Integration_Status__c == GlobalConstants.PUSH_PDD_API_ERROR){
                        System.enqueueJob(new InvokeTALMSAPIQueueable(applicationId, 0));
                    }
            else{
                throw new GenericException('Loan Application is not eligible for Automatic Retry Please do a manual check and Retry : ' + applicationId);
            }
        } else{
            throw new GenericException('Loan Application not found for Id: ' + applicationId);
        }
    }
    
    /**
    * @description This method will be used to get Loan Application Details
    * @author Deepesh Bansal | 04/02/2026
    * @param applicationId
    * @return List<Opportunity>
    **/
    public static List<Opportunity> getLoanApplicationsDetails(Id applicationId){
        return [SELECT Id, StageName, Sub_Stage__c, Is_Do_Generation_Successful__c, DO_Number__c, LMS_Integration_Status__c, Assets_to_be_Disbursed__c, 
                LMS_IBT_Integration_Status__c, Contract_Type__c, PDD_Integration_Status__c, //MT-17578
                (SELECT Id, Document_Generation_Status__c, DMS_Identifier__c FROM Document_Checklists__r WHERE Document_Master__r.Document_Name__c =: GlobalConstants.DELIVERY_ORDER AND Related_Loan_Application__c = NULL ORDER BY Createddate DESC LIMIT 1) 
                FROM Opportunity WHERE Id =: applicationId WITH SYSTEM_MODE];
    }
    
}