/**
 * @description       : Scheduler created to add delay of user configurable seconds between update api and disbursal api
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 29-01-2024
 * @last modified by  : Rohit Goel
**/
public with sharing class DisbursalHandlerSchedulable implements System.Schedulable {

    Id loanApplicationId;
    String jobName;
    Id relatedLoanApplicationId;
    /**
    * @description Constructor to capture the loan application Id
    * @author Rohit Goel | 12-01-2024 
    * @param opportunityId 
    **/
    public DisbursalHandlerSchedulable(Id opportunityId,String jobName) {
        this.loanApplicationId = opportunityId;
        this.jobName = jobName;
    }

    /**
    * @description Constructor to capture the loan application Id
    * @author Deepesh Bansal | 16-01-2026
    * @param opportunityId 
    **/
    public DisbursalHandlerSchedulable(Id opportunityId,String jobName, Id relatedLoanApplicationId) {
        this.loanApplicationId = opportunityId;
        this.jobName = jobName;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
    }
    
    /**
    * @description Schedule method to call the disbursal handler
    * @author Rohit Goel | 12-01-2024 
    * @param sc 
    **/
    public void execute(SchedulableContext sc){
        disbursalCallout(this.loanApplicationId, this.jobName, this.relatedLoanApplicationId);
     }
    
   
     /**
     * @description Added future method to make the callout from schedulable class
     * @author Rohit Goel | 29-01-2024 
     * @param applicationId 
     **/
     @future(callout=true) 
     public static void disbursalCallout(Id applicationId,String jobName, Id relatedLoanApplicationId){
          // add try catch and log the error if any
            IntegrationUtility.ResponseWrapper response;
            Boolean isEligible = false;
        try{
            if(jobName == GlobalConstants.LMS_DISBURSAL_API){

                LMSDisbursalHandler lh = new LMSDisbursalHandler(applicationId, relatedLoanApplicationId);
                response = lh.sendDisbursalRequest();

                Map<String, Object> result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);
                if(result != null){
                    String message = (String) result.get('successMessage');
                    String errorMessage = (String) result.get('errorDescription');
                    if (String.isBlank(errorMessage) && !String.isBlank(message)) {
                        // Enqueue the next job for the LMS Create Instrument API
                        if(!Test.isRunningTest() && relatedLoanApplicationId == null){
                        	System.enqueueJob(new InvokeTALMSAPIQueueable(applicationId,0));
                        } else if(!Test.isRunningTest() && relatedLoanApplicationId != null){
                            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(applicationId, relatedLoanApplicationId));
                        }
                    } else{
                        InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(applicationId);  
                    }
                }
            }
            
            if(jobName == GlobalConstants.LMS_CREATE_INSTRUMENT_API){

                List<Opportunity> loanApplication = LoanApplicationService.getLoanApplication(applicationId);
                
                isEligible = checkInstrumentAPIEligibility(loanApplication[0]);
                if(isEligible){
                    // This is to defer DML operations in the instrument creation handler
                    LMSProcessInstrumentCreationHandler.deferDML();
                    // Calling Instrument API
                    LMSProcessInstrumentCreationHandler lms = new LMSProcessInstrumentCreationHandler(applicationId, relatedLoanApplicationId);
                    response = lms.createInstrumentInLMS();
                    Map<String, Object> result = (Map<String, Object> ) System.JSON.deserializeUntyped(response.response);

                    if(result != null){
                        String responseCode = (String) result.get('responseCode'); 
                        if(!String.isBlank(responseCode) && responseCode == 'success'){
                            if(!Test.isRunningTest()){
                                if(loanApplication[0].Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
                                     // MT-12811 : To call RJV API after successful instrument creation for the loan application if the contract type is IBT
                        	        System.enqueueJob(new InvokeTALMSAPIQueueable(applicationId,0));
                                }else{
                                     // Notify that DO has been issued and Update the Sub Stage to DO Issued
                                    String filterCondition = 'Parent_Loan_Application__c = \''+applicationId+'\'';
                                    List<Related_Loan_Application__c> relatedLoanApp = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition); 
                                    if(relatedLoanApp != null && !relatedLoanApp.isEmpty()){
                                        UPDATE AS SYSTEM new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL);
                                        InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(applicationId);
                                    } else{
                                        Utility.notifyAndUpdateDOIssued(applicationId);
                                        // MT-17578: Schedule the wrapper to bypass the 1-Queueable limit
                                       // ResumeLMSQueueableSchedulable.scheduleJob('Resume PDD ',applicationId, 0);
                                    }
                                }
                            } 
                            
                        } else{
                            InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(applicationId);
                        }
                    }
                }
            }
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.High);
            InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(applicationId);
        } finally {
            Log.saveLogs(); 
            if(isEligible){
               LMSProcessInstrumentCreationHandler.performDML();
            }
        }
     }

     /**
     * @description This method is used to check the eligibility of the loan application for the instrument api callout
     * @param loanApplication
     * @return Boolean
     */
     private static Boolean checkInstrumentAPIEligibility(Opportunity loanApplication) {

        Boolean isEligible = false;
        Id repayerApplcantId = loanApplication.Repayment_Account_From__c != null ? loanApplication.Repayment_Account_From__c : loanApplication.Primary_Applicant__c;
                
        Banking_Detail__c bankingDetailRec;
        List<Banking_Detail__c> bankingDetailList =[SELECT Id,Mandate_Status__c,Mode_for_ACH_Mandate__c 
                                                    FROM  Banking_Detail__c 
                                                    WHERE Applicant__c=:repayerApplcantId WITH SYSTEM_MODE];

        if(bankingDetailList!=null && !bankingDetailList.isempty()){
            bankingDetailRec =bankingDetailList[0];
        }

        if((loanApplication.Repayment_Mode__c == GlobalConstants.REPAYMENT_MODE_CASH || loanApplication.Repayment_Mode__c == GlobalConstants.REPAYMENT_MODE_PDC 
           || bankingDetailRec.Mode_for_ACH_Mandate__c ==GlobalConstants.SCANNED_NACH ) 
           || ((bankingDetailRec.Mode_for_ACH_Mandate__c == GlobalConstants.EMANDATE || bankingDetailRec.Mode_for_ACH_Mandate__c == GlobalConstants.ENACH || 
              bankingDetailRec.Mode_for_ACH_Mandate__c == GlobalConstants.UPI) && 
           (bankingDetailRec.Mandate_Status__c == GlobalConstants.ACCEPTED || bankingDetailRec.Mandate_Status__c == GlobalConstants.ACTIVE 
           || bankingDetailRec.Mandate_Status__c == GlobalConstants.ACTIVE ))){

             isEligible = true;
        }
        return isEligible;

     }

    }