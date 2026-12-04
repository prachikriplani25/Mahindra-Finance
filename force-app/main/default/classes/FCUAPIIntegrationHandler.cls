/**
** @author        Yogesh
** @date          13/12/2023
** @description   This class is for Send Back Details to One App System
** Modification Log:
** Test class : FCUAPIIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Yogesh           	13/12/2023      Initial Version
**
*/
public  without sharing class FCUAPIIntegrationHandler extends IntegrationHandler{
    
    

    /** 
    * @description In the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param recordList
    * @return json request
    */
    public List<Object> generateRequest(List<Object> recordList){
        
        Opportunity loanRec;
        Approval__c approvalRec;
        Loan_Approval_Comments__c commentRec;
        Integration_Checklist__c intgChecklistRec;
        Integration_Master__c intgMasterRec;
        List<Document_CheckList__c> docRec;
        
        if (recordList.isEmpty()) {
            return null;
        } else {
            for (Object objParam : recordList) {
                if (objParam instanceof Opportunity) {
                    loanRec = (Opportunity) objParam;
                }else if(objParam instanceof Approval__c){
                    approvalRec = (Approval__c) objParam;
                } else if(objParam instanceof Loan_Approval_Comments__c){
                    commentRec = (Loan_Approval_Comments__c) objParam;
                }else if(objParam instanceof List<Document_CheckList__c>){
                    docRec = (List<Document_CheckList__c>) objParam;
                }
            }
        }
        return new List<String>{
            dataGenerator(loanRec,approvalRec,commentRec,docRec)
                };
                    }
    
    /**
* @description This method generated request body
* @param loanApplication  
* @param approval  
* @param comment  
* @param document  
* @return String
*/
    public String dataGenerator(Opportunity loanApplication, Approval__c approval, Loan_Approval_Comments__c comment, List<Document_CheckList__c> document){
        
        FCUWrapper fcuDetails;
        if(loanApplication!=null){
            fcuDetails = new FCUWrapper();
            fcuDetails.applNo = loanApplication.Application_Number__c;
          	fcuDetails.createdBy = String.valueof(loanApplication.CreatedBy.Id);
            if(comment != null){
            	fcuDetails.fcuApprovalRemarks = comment.Comments__c;
            }
            fcuDetails.fcuStatus = loanApplication.FCU_Status__c;
            fcuDetails.applDt = String.valueOf(loanApplication.DateTimeCreated__c);
            fcuDetails.branch = loanApplication.Branch__r.Branch_Code__c;
            if(approval != null){
                fcuDetails.fcuApprovedByLevel = approval.Approving_Authority_Level__c;
                fcuDetails.fcuApprovalDate = String.valueof(approval.Approved_Date__c);
            }else{
                fcuDetails.fcuApprovedByLevel = '';
                fcuDetails.fcuApprovalDate = null;
            }
            fcuDetails.fcuInitiatedDate = String.valueOf(loanApplication.CreatedDate);
            fcuDetails.fcuStatusReason = '';
            fcuDetails.fcuAddlRemarks = '';
            fcuDetails.applStatus = '';
            fcuDetails.applRemarks = '';
            fcuDetails.finalFcuRemarks = loanApplication.FCU_Manager_Remarks__c ;
            fcuDetails.finalFcuStatus = loanApplication.FCU_Status__c;
            fcuDetails.fcuVendorId = loanApplication.FCU_Vendor__c;
            fcuDetails.fcuStatusRemarks = loanApplication.FCU_Vendor_Remarks__c ;
            fcuDetails.fcuSamplerId = loanApplication.FCU_Sampler__c;
            if(loanApplication.FCU_Sampled_Status_Captured_On__c != null){
            fcuDetails.fcuSamplerDate = String.valueOf(loanApplication.FCU_Sampled_Status_Captured_On__c);
            }else{
            fcuDetails.fcuSamplerDate = null;
            }
            fcuDetails.fcuSampledStatus = loanApplication.FCU_Sampled_Status__c;
            fcuDetails.fcuActionDate = String.valueOf(System.now());
            fcuDetails.fcuSamplerRemarks = loanApplication.FCU_Sampler_Remarks__c;
            if(loanApplication.Credit_Approver__c != null){
            fcuDetails.fcuApprovedBy = loanApplication.Credit_Approver__r.SAP_ID__c;
            }
            fcuDetails.createdDate = null;
            String docIds;
            String[] docIdsList = New String[]{};
            if(document != null){
                for(Document_CheckList__c doc : document) {
                    if(doc.Checklist_Id__c != NULL) {
                        docIdsList.add(doc.Checklist_Id__c);
                    }
                }
                docIds = string.join(docIdsList,',');
            	fcuDetails.fcuDocId = docIds;
            }
            
            FCUWrapper.custom_parameter customPerameter = new FCUWrapper.custom_parameter(loanApplication.Environment__c);
            fcuDetails.custom_parameter = customPerameter;
        }
        return JSON.serialize(fcuDetails);
    }
    
    /**
* @description This function is created to create request for sending notification to OneApp. We are also creating a integration checklist record against every new request made which will contain the 
* response of notification request. This method needs to be called from Apex Action.
* @param applicationId  
* @param isRetry
* @return IntegrationUtility.ResponseWrapper 
**/
    public static IntegrationUtility.ResponseWrapper notifyOneApp(Id applicationId, Boolean isRetry){
        App_Constants__mdt apiKey = [SELECT Name__c,Value__c FROM App_Constants__mdt WHERE Name__c='API_Key' WITH SYSTEM_MODE LIMIT 1];
        IntegrationUtility.ResponseWrapper response;
        List<Object> objList = new List<Object>();
        List<Opportunity> loanList = LoanApplicationService.getLoanApplication(applicationId);
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.ONE_APP_NOTIFICATION);
        if(masterList.size() > 0 && loanList.size()>0){
            Opportunity loanApplication = loanList[0];
            objList.add(loanApplication);
            Integration_Master__c masterRecord = masterList[0];
            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                masterRecord.Integration_Checklists__r[0]: 
            null;
            List<Approval__c> approvalList = [Select Approving_Authority_Level__c, Approved_Date__c from Approval__c where Loan__c =: loanApplication.Id WITH SYSTEM_MODE order by CreatedDate desc limit 1];
            if(approvalList!=null && approvalList.size()>0){
                objList.add(approvalList[0]);
            }
            List<Loan_Approval_Comments__c> approvalCommentsList = [Select Comments__c from Loan_Approval_Comments__c where Loan__c =: loanApplication.Id WITH SYSTEM_MODE order by CreatedDate desc limit 1];
            if(approvalCommentsList!=null && approvalCommentsList.size()>0){
                objList.add(approvalCommentsList[0]);
            }
            List<Document_Checklist__c> docCheckLists = [Select Checklist_ID__c from Document_Checklist__c where Loan__c =: loanApplication.Id and Category__c =: GlobalConstants.FCU WITH SYSTEM_MODE];
            if(docCheckLists!=null && docCheckLists.size()>0){
                objList.add(docCheckLists);
            }
            
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                Loan__c = applicationId,
                Integration_Master__c = masterRecord.Id,
                Is_Latest__c = true,
                Stop_Retry__c =isRetry,
                Reference_ID__c = uuId.getValue());
            IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
            Map<String,String> headerMap = new Map<String,String>();
            headerMap.put('apiKey',apiKey.Value__c);
            utilityInstance.requestInstance.headersMap = headerMap;
            FCUAPIIntegrationHandler handler = new FCUAPIIntegrationHandler();
            utilityInstance.requestInstance.request = (String)handler.generateRequest(objList).get(0);
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            response = utilityInstance.initiateCallout();
        }
        return response;
    }
    
    public override IntegrationUtility.ResponseWrapper retry(Integration_Checklist__c checklistRecord){
        if(checklistRecord != null){
            checklistRecord.Is_Latest__c = false;
        }
       return FCUAPIIntegrationHandler.notifyOneApp(checklistRecord.Loan__c,true);
    }
    
}