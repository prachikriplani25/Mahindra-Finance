/**
** @author        Deepesh Bansal
** @date          07/01/2026
** @description   This class is used to make Document Generation Queueable Callout for Multi Asset
** Modification Log:
** Test class     DDASIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal     07/01/2026     MT-14284      Initial Version
**
*/
public with sharing class DoGenerationQueueable implements System.Queueable,Database.AllowsCallouts {
    public static final String ACTION_DO_NUMBER_GENERATON = 'ACTION_DO_NUMBER_GENERATON';
    public static final String ACTION_DO_DOCUMENT_GENERATON = 'ACTION_DO_DOCUMENT_GENERATON';
    public Id relatedLoanApplicationId;
    public Id loanId;
    public string action;
    
    /**
    * @description This Constructor is used to set the action provided
    * @param relatedLoanApplicationId
    * @param loanId
    * @param action
    **/
    public DoGenerationQueueable(Id relatedLoanApplicationId, Id loanId, String action) {
        this.relatedLoanApplicationId = relatedLoanApplicationId;
        this.loanId = loanId;
        this.action = action;
    }

    /**
    * @description This Constructor is used to set the action provided
    * @param relatedLoanApplicationId
    * @param loanId
    **/
    public DoGenerationQueueable(Id relatedLoanApplicationId, Id loanId) {
        this.relatedLoanApplicationId = relatedLoanApplicationId;
        this.loanId = loanId;
        this.action = null;
    }
    
    /**
    * @description This method Queueble's Execute methods calls performs.   
    * @author Deepesh Bansal
    * @param context 
    **/
    public void execute(QueueableContext context){
        //To Generate Do Number
        if(this.action == ACTION_DO_NUMBER_GENERATON){
            Boolean isSuccess = false;
            try{
                Related_Loan_Application__c rla = new Related_Loan_Application__c();
                rla.Id = relatedLoanApplicationId;
                rla.Do_Number__c = Utility.getDONumber(this.loanId);
                UPDATE AS SYSTEM rla;
                validateDOChecklist(this.loanId, relatedLoanApplicationId);
                isSuccess = true;
            } catch(exception ex){
                if(relatedLoanApplicationId != null){
                    Related_Loan_Application__c rla = new Related_Loan_Application__c();
                    rla.Id = relatedLoanApplicationId;
                    rla.Do_Generation_Status__c = GlobalConstants.DO_NUMBER_GENERATION_FAILED;
                    UPDATE AS SYSTEM rla;
                }
            } finally{
                Related_Loan_Application__c rla = new Related_Loan_Application__c();
                rla.Id = relatedLoanApplicationId;
                rla.Do_Process_Started__c = true;
                UPDATE AS SYSTEM rla;
                if(isSuccess && !Test.isRunningTest()){
                    System.enqueueJob(new DoGenerationQueueable(this.relatedLoanApplicationId, this.loanId, ACTION_DO_DOCUMENT_GENERATON));
                }
            }
            //To Get the DO Document using callout
        } else if(this.action == ACTION_DO_DOCUMENT_GENERATON){
            try{
                DOGenerationInvocable.InputVariables inputVariables = new DOGenerationInvocable.InputVariables();
                inputVariables.applicationId = this.loanId;
                inputVariables.relatedLoanApplicationId = this.relatedLoanApplicationId;
                DOGenerationInvocable.triggerDOGeneration(new List<DOGenerationInvocable.InputVariables>{inputVariables});
            } catch(exception ex){
                if(relatedLoanApplicationId != null){
                    Related_Loan_Application__c rla = new Related_Loan_Application__c();
                    rla.Id = relatedLoanApplicationId;
                    rla.Do_Generation_Status__c = GlobalConstants.DO_DOCUMENT_GENERATION_FAILED;
                    UPDATE AS SYSTEM rla;
                }
            } finally{
                Related_Loan_Application__c rla = new Related_Loan_Application__c();
                rla.Id = relatedLoanApplicationId;
                rla.Do_Process_Started__c = true;
                UPDATE AS SYSTEM rla;
                if(!Test.isRunningTest()){
                	System.enqueueJob(new DoGenerationQueueable(this.relatedLoanApplicationId, this.loanId, null));
                }
           }
            //Check the eligible application and enqueue them to the class
        } else if(this.action == null){
            getRelatedLoanApplication(this.loanId);
        } else{
            throw new GenericException('ERROR - DoGenerationQueueable - Invalid Action');
        }
    }

    /**
    * @description This method is used to select the related loan application to start the process
    * @param opportunityId
    * @return void
    **/
    public static void getRelatedLoanApplication(Id opportunityId){
        Id selectedRelatedApplication;
        Related_Loan_Application__c relatedLoanApplication;
        String filterCondition = 'Do_Process_Started__c = false AND Parent_Loan_Application__c = \'' + opportunityId + '\'';
        List<Related_Loan_Application__c> relatedLoanApp = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
        if(!relatedLoanApp.isEmpty()){
            relatedLoanApplication = relatedLoanApp[0];
            if(relatedLoanApplication.Do_Generation_Status__c == GlobalConstants.DO_NOT_STARTED || relatedLoanApplication.Do_Generation_Status__c == GlobalConstants.DO_NUMBER_GENERATION_FAILED){
                System.enqueueJob(new DoGenerationQueueable(relatedLoanApplication.Id, opportunityId, ACTION_DO_NUMBER_GENERATON));
            } else if(relatedLoanApplication.Do_Generation_Status__c == GlobalConstants.DO_DOCUMENT_GENERATION_FAILED){
                System.enqueueJob(new DoGenerationQueueable(relatedLoanApplication.Id, opportunityId, ACTION_DO_DOCUMENT_GENERATON));
            }
        } else{
            validateDoGeneration(opportunityId);
        }
    }

    /**
    * @description This method is used to Validate if All the DO Generation Successfully. 
    * @param opportunityId
    * @return void
    **/
    public static void validateDoGeneration(Id opportunityId){
        Boolean mainOpportunityDoSuccess =  true;
        Boolean relatedApplicationsSuccess = true;
        String filterCondition = 'Do_Generation_Status__c != \''+ GlobalConstants.DO_COMPLETED + '\' AND Parent_Loan_Application__c = \'' + opportunityId + '\'';
        List<Related_Loan_Application__c> relatedLoanAppications = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
        if(relatedLoanAppications != null && !relatedLoanAppications.isEmpty()){
            relatedApplicationsSuccess = false;
        } 
        Opportunity mainLoanRecord = getOpporunityDetails(opportunityId);
        if(mainLoanRecord.Do_Number__c == null || mainLoanRecord.Document_Checklists__r.isEmpty() || 
        mainLoanRecord.Document_Checklists__r[0]?.Document_Generation_Status__c != GlobalConstants.COMPLETED){
            mainOpportunityDoSuccess = false;
        }
        if(mainOpportunityDoSuccess && relatedApplicationsSuccess){
            Opportunity opp = new Opportunity();
            opp.Id = opportunityId;
            opp.Is_Do_Generation_Successful__c = true;
            UPDATE AS SYSTEM opp;
        }
    }

    /**
    * @description This method is used to Get the detials of Main Loan Application
    * @param opportunityId
    * @return Opportunity
    **/
    public static Opportunity getOpporunityDetails(Id opportunityId){
        if(opportunityId != null){
            Opportunity opportunity = [SELECT Id, Name, Is_Do_Generation_Successful__c, DO_Number__c,
            (SELECT Id, Document_Generation_Status__c FROM Document_Checklists__r WHERE Document_Master__r.Document_Name__c =: GlobalConstants.DELIVERY_ORDER AND Related_Loan_Application__c = null ORDER BY CreatedDate DESC LIMIT 1) 
            FROM Opportunity WHERE Id =: opportunityId WITH SYSTEM_MODE];
            return opportunity;
        } else{
            throw new GenericException('ERROR - DoGenerationQueueable - Opportunity Not Present');
        }
    }

    /**
    * @description This method is used to Get or Create Delivery Order Document Checklist
    * @param opportunityId
    * @param relatedLoanApplicationId
    * @return void
    **/
    public static void validateDOChecklist(Id opportunityId, Id relatedLoanApplicationId){
        List<Document_Checklist__c> documentChecklistList = DocumentService.getDODocumentCheckList(opportunityId, GlobalConstants.DELIVERY_ORDER, relatedLoanApplicationId);
        if(documentChecklistList != null && !documentChecklistList.isEmpty()){
            return;
        } else{
            Document_Master__c documentMaster = [SELECT Id, Document_Name__c FROM Document_Master__c WHERE Document_Name__c =: GlobalConstants.DELIVERY_ORDER AND Active__c = true WITH SYSTEM_MODE LIMIT 1];
            Document_Checklist__c docChecklist = new Document_Checklist__c();
            docChecklist.Active__c = true;
            docChecklist.Content_Type__c = 'application/pdf';
            docChecklist.Document_Generation_Status__c = GlobalConstants.DO_NUMBER_GENERATION_FAILED;
            docChecklist.Document_Generation_Status__c = 'In Progress';
            docChecklist.Document_Master__c = documentMaster.Id;
            docChecklist.Document_Name__c = documentMaster.Document_Name__c;
            docChecklist.Loan__c = opportunityId;
            docChecklist.Related_Loan_Application__c = relatedLoanApplicationId;
            INSERT AS SYSTEM docChecklist;
        }
    }

}