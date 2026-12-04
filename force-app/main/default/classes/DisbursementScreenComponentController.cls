/**========================================================================================
* @author : DisbursementScreenComponentController
* @description The controller class for Disbursement Screen
* testclass : DisbursementScreenControllerTest
* Created Date: [10/10/2023 ]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
* 10/10/2023                  Bhavesh Sharma                      Created Test Class
===========================================================================================*/
public with sharing class DisbursementScreenComponentController {
    
    public static Opportunity opp;
    public static final String AUTOFIN_CLOSURE_API ='AutoFin Closure API';
    // Added by Arvind Srivastava UserStory-DN-477(MT-14270)
    public static final String FOUR = '4'; 
    public static final String YES = 'Yes'; 
    
    /**
    * @description updateTask
    * @param loanId
    * @param status
    * @param sendbackRemark
    * @param sendbackValue
    */
	@auraenabled
    public static void updateTask(String loanId, String status, String sendbackRemark, String sendbackValue){
        try{
            list<Case> disbursementCases = [Select Id, Status From Case 
                                            Where Loan_Application__c =: loanId 
                                            and Type = : GlobalConstants.DISBURSEMENT 
                                            and Status IN : GlobalConstants.PENDING_CASE_STATUSES
                                            and OwnerId = :userinfo.getUserId()
                                            and RecordType.Developername =: GlobalConstants.CPC_ACTIVITY_RECORD_TYPE_NAME_LABEL With USER_MODE];
            if(disbursementCases != null && disbursementCases.size() > 0){
                for(Case pendingCase : disbursementCases){
                    pendingCase.Status = status == GlobalConstants.SEND_BACK_ACTION ? GlobalConstants.SENT_BACK_ACTION  : status;
                }
            }
            update as user disbursementCases;
            Opportunity loan = new Opportunity(Id = loanId,
                                        CPC_Disbursement_Task_Status__c  = status,
                                        Disbursement_Details_Send_Back__c = sendbackValue,
                                        Disbursement_Details_CPC_Remarks__c = sendbackRemark);
            Update as System loan;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    /**
    * @description getPendingCase
    * @param loanId
    */
	@auraenabled
    public static list<Case> getPendingCase(String loanId){
        
        Set<String> statusSet=new Set<String>();
        statusSet.add(GlobalConstants.COMPLETED);//case status Completed.
        statusSet.add(GlobalConstants.SEND_BACK);//case status Sent Back.  
        statusSet.add(GlobalConstants.CANCELLED); //case status Cancelled. 
        statusSet.add(GlobalConstants.WITHDRAWN); //case status Withdraw. 
        statusSet.add(GlobalConstants.SKIPPED); //case status Skipped. 
        statusSet.add(GlobalConstants.IN_QUEUE); //case status In Queue.
        
        Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get(GlobalConstants.CPC_ACTIVITY_RECORD_TYPE_NAME_LABEL).getRecordTypeId();
        Case disbursementCase = CaseService.getApplicationRelatedLatestCase(loanId, caseRecordTypeId, statusSet, GlobalConstants.DISBURSEMENT);
        
        if(disbursementCase != null){
            // updating case status as part of MT-8366 story
            if(disbursementCase.Status == GlobalConstants.CASE_ASSIGNED && disbursementCase.OwnerId == UserInfo.getUserId()){
                disbursementCase.Status = GlobalConstants.CASE_IN_Progress;
                Update as system disbursementCase;
            }
            return new List<Case>{disbursementCase};
        }
        return null;
    }
    
    /**
    * @description This method is used to call closure API in case of IBT.
    * @param loanApplicationId
    * @return ResponseWrapper 
    */
    @AuraEnabled
    public static ResponseWrapper callClosureAPI(String loanApplicationId){
        ResponseWrapper rw = new ResponseWrapper();
        Map<String, LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper> closureValidationResponsMap = new Map<String, LMSContractValidationIntegrationHandler.ClosureValidationResponseWrapper>();
        // String apiName;
        Opportunity oppRec = getOpportunityInfo(loanApplicationId, true);
        if(oppRec.Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
            rw.isSuccess = true;
            return rw;
        }
        // This is added as a part of MT-13182 --- This Checked is there is any sendback from CPC on TVR or Pre-Do Task Then it do not call the closure API as the Application will be send back. 
        if(oppRec.CPC_TVR_Task_Status__c == GlobalConstants.SEND_BACK_ACTION || oppRec.CPC_Pre_DO_Verification_Task_Status__c == GlobalConstants.SEND_BACK_ACTION){
            rw.isSuccess = true;
            return rw;
        }
        if(String.isBlank(oppRec.LMS_IBT_Integration_Status__c) || oppRec.LMS_IBT_Integration_Status__c == GlobalConstants.AUTOFIN_CLOSURE_VALIDATION_API_ERROR){
            //apiName = AUTOFIN_CLOSURE_API;
			LMSService service =new LMSService(oppRec.Id);
            // Update Opportunity Status to Closure API Not Applicable if no related contracts found 
            List<Parent_Child_Contract_Detail__c> parentChildContracts = service.getRelatedParentChildContracts();
            Boolean isAutoFinnoneContractExists = false;

            for(Parent_Child_Contract_Detail__c contract : parentChildContracts){
                if(contract.Is_Finnone_Contract__c == false && contract.Contract_Status__c != GlobalConstants.CONTRACT_CLOSED_STATUS){
                    isAutoFinnoneContractExists = true;
                    break;
                }
            }

            // Call Closure API only if there are active AutoFin contracts
            if(isAutoFinnoneContractExists){
                LMSContractValidationIntegrationHandler closurevalidationHandler = new LMSContractValidationIntegrationHandler(oppRec.Id);
                closureValidationResponsMap = closurevalidationHandler.validateRelatedContracts();
            }

        }

        if(String.isBlank(oppRec.LMS_IBT_Integration_Status__c)){
            String errorString = '';
            for(String contactNumber : closureValidationResponsMap.keySet()){
                if(closureValidationResponsMap.get(contactNumber).isSuccess == false){
                    errorString += contactNumber + ' : ' + closureValidationResponsMap.get(contactNumber).message + '\n';
                }
            }
            if(errorString != ''){
                rw.isSuccess = false;
                rw.message = errorString != null ? 'Autofin Contact Closure Error -- ' + errorString : 'An Error Occured while closing the IBT Loan, Please Sendback.';
                return rw;
            } else{
                rw.isSuccess = true;
                return rw;
            }
        } else {
            rw.isSuccess = false;
            rw.message = 'An Error Occured while closing the IBT Loan, Please contact Admin.';
            return rw;
        }
    }

    /**
    * @description This method is used to call fos notification api to inform about missing DMS identifier
    * @param loanApplicationId
    * @return ResponseWrapper 
    */
    @AuraEnabled
    public static ResponseWrapper validateDMSIdentifier(String loanApplicationId){
        ResponseWrapper rw = new ResponseWrapper();
        ValidateDMSController.DMSValidationResponse dmsValResponse = new ValidateDMSController.DMSValidationResponse();
        Map<Integer, String> errorCodeStatusMap = new Map<Integer, String>{1 => 'Some of the DMS identifiers are not received, please hold.', 
                                                         2 => 'Team is already notified for some of the DMS identifiers are not received, please hold.', 
                                                         3 => 'DMS identifiers not received, please contact Admin.'};
       
        Opportunity opp = getOpportunityInfo(loanApplicationId, true);
        Integer statusCode = getErrorMessageDMSValidation(opp);
        if(StatusCode == 1){
            dmsValResponse = ValidateDMSController.validateDMS(loanApplicationId);
            updateOpportunity(opp);
        }
        if(dmsValResponse?.status == GlobalConstants.SUCCESS){
            rw.isSuccess = true;
            return rw;
        } else {
            rw.isSuccess = false;
            rw.message = errorCodeStatusMap.get(statusCode);
            return rw;
        }
    }
    
     /**
    * @description Logs an error from LWC into Log__c. Does not throw back to the caller
    *              so the DML commit is not rolled back by AuraHandledException.
    * @param message    Error message from the LWC catch block
    * @param stackTrace Stack trace string (pass error.stack from JS, or a descriptive label)
    **/
    @AuraEnabled
    public static void logError(String message, String stackTrace, String parentRecordId) {
        try {
            Log__c logRecord = new Log__c(
                User__c             = UserInfo.getUserId(),
                Type__c             = 'ERROR',
                Message__c          = message,
                Stack_Trace__c      = stackTrace,
                Severity__c         = 'HIGH',
                Parent_Record_Id__c = parentRecordId
            );
            if (String.isNotBlank(stackTrace)) {
                Pattern stackLinePattern = Pattern.compile('^(?:Class\\.)?([^.]+)\\.([^\\.\\:]+): line (\\d+), column (\\d+)$');
                for (String line : stackTrace.split('\n')) {
                    Matcher m = stackLinePattern.matcher(line.trim());
                    if (m.find()) {
                        logRecord.Class__c       = m.group(1);
                        logRecord.Method__c      = m.group(2);
                        logRecord.Line_Number__c = Integer.valueOf(m.group(3));
                        break;
                    }
                }
            }
            insert as system logRecord;
        } catch (Exception e) {
            System.debug('logError failed: ' + e.getMessage());
        }
    }

    /**
    * @description Querying Opportunity
    * @author  Deepesh Bansal | 30-03-2026 
    * @param opp
    * @return Integer 
    **/
    private static Integer getErrorMessageDMSValidation(Opportunity opp){
        if((opp.DMS_Validation_Failure_Count__c == null) || (opp.DMS_Validation_Failure_Count__c < 3 && opp.DMS_Validation_Failure_DateTime__c < System.now().addMinutes(-15))){
            return 1;
        } else if(opp.DMS_Validation_Failure_Count__c != null && opp.DMS_Validation_Failure_Count__c < 3 && opp.DMS_Validation_Failure_DateTime__c > System.now().addMinutes(-15)){
            return 2;
        } else {
            return 3;
        }
    }

     /**
    * @description Querying Opportunity
    * @author  Deepesh Bansal | 30-03-2026 
    * @param opp
    * @return void 
    **/
    private static void updateOpportunity(Opportunity opp){
        if(opp.DMS_Validation_Failure_Count__c == null){
            opp.DMS_Validation_Failure_Count__c = 1;
            opp.DMS_Validation_Failure_DateTime__c = System.now();
        } else {
            opp.DMS_Validation_Failure_Count__c += 1;
            opp.DMS_Validation_Failure_DateTime__c = System.now();
        } 
        UPDATE AS SYSTEM opp;
    }
        
    /**
    * @description Querying Opportunity
    * @author  Deepesh Bansal | 22-10-2025 
    * @param opportunityId
    * @param queryAgain
    * @return Opportunity 
    **/
    private static Opportunity getOpportunityInfo(String opportunityId, Boolean queryAgain){
        if(opp == null || queryAgain == true){
            // We will query everytime.
        	opp = [SELECT Id,LMS_IBT_Integration_Status__c,Sub_Stage__c, Contract_Type__c, CPC_TVR_Task_Status__c, CPC_Pre_DO_Verification_Task_Status__c, DMS_Validation_Failure_DateTime__c, DMS_Validation_Failure_Count__c  
                FROM Opportunity where Id =: opportunityId WITH SYSTEM_MODE];
        }
        return opp;
    }
    
    /**
    * @description Querying Body Funding Add On Product and related disbursement banking detail for a loan
    * @author Arvind Srivastava | 06/01/2026 | UserStory:DN-477(MT-14270) 
    * @param loanId
    * @return Map<String,List<Sobject>> 
    **/
    @AuraEnabled
    public static Map<String,List<Sobject>> getAddOnProductWithDisbursement(Id loanId){
        Map<String,List<Sobject>> mapOfAddOnPrdtWithDisbursement = new Map<String,List<Sobject>>();
        List<Add_On_Product__c> addOnProducts = [Select Id from Add_On_Product__c WHERE Loan__c =:loanId AND Is_Active__c = true AND Is_Disbursement_Instruction_Required__c = :YES AND Product__c = :FOUR LIMIT 1];
        if(addOnProducts.size() > 0){
            mapOfAddOnPrdtWithDisbursement.put('addOnProducts',addOnProducts);
        }
        List<Disbursement_Banking_Detail__c> bankingDisbursements = [Select Id,Add_On_Product__c from Disbursement_Banking_Detail__c WHERE Loan__c =:loanId AND Is_Active__c = true LIMIT 2];
        if(bankingDisbursements.size() > 0){
            mapOfAddOnPrdtWithDisbursement.put('bankingDisbursements',bankingDisbursements);
        }
        return mapOfAddOnPrdtWithDisbursement;
    }

    
    /**
    * @description This class is created to serve as a generic wrapper.
    * @author  Deepesh Bansal | 22-10-2025 
    **/
    public class ResponseWrapper{
        @auraenabled public Boolean isSuccess;
        @auraenabled public String message = '';

    }

    /**
    * @description Checks whether the loan requires a body funding disbursement by delegating
    *              to LMSService.hasBodyFundingDisbursal(). Mirrors the same condition used in
    *              the LMS disbursement flow so the LWC stays consistent with backend logic.
    * @param loanId
    * @return Boolean
    */
    @AuraEnabled
    public static Boolean hasBodyFundingDisbursement(String loanId) {
        try {
            LMSService service = new LMSService((Id) loanId);
            return service.hasBodyFundingDisbursal();
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}