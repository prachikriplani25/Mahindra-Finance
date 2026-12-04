/**
 * @description       : This is a queueable class which will call all LMS API sequentially for related loan application.
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 16-01-2026
 * @last modified by  : 
**/
public without sharing class InvokeLMSRelatedLoanApplicationQueueable implements System.Queueable,Database.AllowsCallouts {
    public final String DO_ENQUIRY_ERROR ='DO Enquiry API Error';
    public final String DO_ENQUIRY_SUCCESSFUL ='DO Enquiry API Successful';
    public final String PARTIAL_UPDATE_ERROR='Partial Update API Error';
    public final String PARTIAL_UPDATE_SUCCESSFUL ='Partial Update API Success';
    public final String UPDATE_ERROR='Update API Error';
    public final String UPDATE_SUCCESSFUL ='Update API Successful';
    public final String DISBURSAL_ERROR ='Disbursal API Error';
    public final String DO_API='DO Enquiry API';
    public final String PARTIAL_UPDATE_API ='Partial Update API';
    public final String REPAYMENT_API='Repayment Schedule API';
    public final String UPDATE_API ='Update API';
    public final String DISBURSAL_API= 'Disbursal API';
    public final String NOT_STARTED ='Not Started';
    public final String INSTRUMENT_ERROR ='Create Instrument API error';
    public final String INSTRUMENT_API  ='Instrument API';
    public final String SHERLOCKS_INTERNAL_API_SUCCESS  ='Sherlock Internal API Success';
    public final String SHERLOCKS_INTERNAL_API_ERROR  ='Sherlock Internal API Error';
    public final String RECIEPT_API_ERROR = 'Reciept API Error';
    public final String RECIEPT_API_SUCCESSFUL = 'Reciept API Successful';
    public final String IHM_RECIEPT_API = 'IHM Reciept API';
    public static final String NOTIFY_FOS = 'Notify FOS';
    Boolean endSequenceFlag = false ;
    Id opportunityId;
    String action;
    Id relatedLoanApplicationId;
    List<Related_Loan_Application__c> relatedLoanApplicationList;
    Opportunity opp; // Stores the Opportunity instance
    Integer unchangedStatusCount = 0;
    String previousStatus;

    //this constructor is called for enqueueing job for calling LMS
    public InvokeLMSRelatedLoanApplicationQueueable(Id opportunityId, Id relatedLoanApplicationId){
        this.opportunityId = opportunityId;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
        this.action = null;
    }

    //this constructor is called for enqueueing job for Specified Action
    public InvokeLMSRelatedLoanApplicationQueueable(Id opportunityId, Id relatedLoanApplicationId, String action){
        this.opportunityId = opportunityId;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
        this.action = action;
    }

    // this constructor is called to track status changes across re-enqueues
    public InvokeLMSRelatedLoanApplicationQueueable(Id opportunityId, Id relatedLoanApplicationId, String action, String previousStatus, Integer unchangedStatusCount){
        this.opportunityId = opportunityId;
        this.relatedLoanApplicationId = relatedLoanApplicationId;
        this.action = action;
        this.previousStatus = previousStatus;
        this.unchangedStatusCount = unchangedStatusCount != null ? unchangedStatusCount : 0;
    }
    /**
    * @description 
    * @author Deepesh Bansal | 16-01-2026 
    * @param qtx 
    **/
    public void execute(QueueableContext qtx) {
        String apiName ;
        Opportunity oppRec = getOpportunityInfo();
        Related_Loan_Application__c rla;
        if(relatedLoanApplicationId != null){
            String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
            relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
        }
        try{
            if(relatedLoanApplicationList != null && relatedLoanApplicationList.size() > 0 && action == null){
                rla = relatedLoanApplicationList[0];
                LMSService service =new LMSService(oppRec.Id, relatedLoanApplicationId); 
                List<IHM_Receipt__c> receiptRecords =service.getIHMReceiptRecords();
                Boolean hasBodyFundingDisbursal = service.hasBodyFundingDisbursal();
                // #1 DO Enquiry API, this api will be called only in case of TA Dealer otherwise we will directly call ecm integration
                if( (rla?.LMS_Integration_Status__c == NOT_Started || rla?.LMS_Integration_Status__c == DO_ENQUIRY_ERROR) && getOpportunityInfo()?.DO_Issuance_Date__c !=null && getOpportunityInfo()?.Disbursement_Type__c == GlobalConstants.TA_DEALER_TA_ADJUSTMENT && String.isBlank(getOpportunityInfo()?.TA_Adjustment_Enquiry_ID__c) ){
                    System.debug(LoggingLevel.INFO,'@@ Call Do Enquiry API');
                    apiName = DO_API;
                    // If we are able to successfully get the response we will update the status of Loan Application else if an exception is thrown we will go to catch block and update the error
                    Sobject updateRecord = TAEnquiryIntegrationHandler.getTAEnquiryDetailsCallout(opportunityId,relatedLoanApplicationId);
                    if(updateRecord instanceof Opportunity){
                        updateRecord.put('LMS_Integration_Status__c',DO_ENQUIRY_SUCCESSFUL);
                        updateRecord.put('Retry_Count__c' , 0 );
                        updateRecord.put('Retry_LMS_Integration__c', false );
                        update as system updateRecord;    
                    } else if(updateRecord instanceof Related_Loan_Application__c){
                        updateRecord.put('LMS_Integration_Status__c',DO_ENQUIRY_SUCCESSFUL);
                        update as system updateRecord;    
                    }
                    
                }
                // #2 Partial Update API to update the interest start date on application in LMS
                else if((rla?.LMS_Integration_Status__c == NOT_Started || rla?.LMS_Integration_Status__c == DO_ENQUIRY_SUCCESSFUL || rla?.LMS_Integration_Status__c == PARTIAL_UPDATE_ERROR  ) && rla?.Loan_Account_Number__c !=null ){
                    System.debug(LoggingLevel.INFO,'@@ Call LMS Partial Update API');
                    apiName =PARTIAL_UPDATE_API;
                    LMSSetRepaymentScheduleHandler hd = new LMSSetRepaymentScheduleHandler(opportunityId,true, relatedLoanApplicationId);
                    hd.updateApplication();
                    if(relatedLoanApplicationId != null){
                        String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                        relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                    }
                    if(relatedLoanApplicationList == null && relatedLoanApplicationList[0].LMS_Integration_Status__c == PARTIAL_UPDATE_ERROR || String.isBlank(relatedLoanApplicationList[0].LMS_Integration_Status__c)){
                        throw new GenericException('Partial Update API Failed, please check integration checklist for more details');
                    }
                }
            
                // Calling the IHM Receipt API if there are any Receipt records that exist
                // #3 Process IHM Receipts API called to update the Receipt Id on the receipt records
                else if(receiptRecords.size()>0 && (rla?.LMS_Integration_Status__c == RECIEPT_API_ERROR || rla?.LMS_Integration_Status__c == PARTIAL_UPDATE_SUCCESSFUL)&& rla?.Loan_Account_Number__c !=null){
                    System.debug(LoggingLevel.INFO,'@@ Call IHM RECIEPT API');
                    apiName = IHM_RECIEPT_API;
                    List<IHM_Receipt__c> receiptRecordList = receiptRecords;
                    if(!receiptRecordList.isEmpty()){
                        LMSProcessReceiptsHandler.processReceipts(receiptRecordList, relatedLoanApplicationId);
                    } 
                }
                // #4 Final Update API
                else if((rla?.LMS_Integration_Status__c == PARTIAL_UPDATE_SUCCESSFUL || rla?.LMS_Integration_Status__c == UPDATE_ERROR ||rla?.LMS_Integration_Status__c == RECIEPT_API_SUCCESSFUL) && getOpportunityInfo()?.DO_Issuance_Date__c !=null && rla?.Loan_Account_Number__c !=null ){
                    apiName =UPDATE_API;
                    System.debug(LoggingLevel.INFO,'@@ Call LMS Update API');
                    LMSUpdateHandler lms = new LMSUpdateHandler(opportunityId,true, relatedLoanApplicationId);
                    lms.updateApplication();
                    if(relatedLoanApplicationId != null){
                        String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                        relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
                    }
                    if(relatedLoanApplicationList == null || relatedLoanApplicationList[0].LMS_Integration_Status__c == UPDATE_ERROR || String.isBlank(relatedLoanApplicationList[0].LMS_Integration_Status__c)){
                        // MT-19682: send LMS Update error to FOS, prefix the LAN so FOS knows which asset failed
                        String lan = rla?.Loan_Account_Number__c;
                        LMSUpdateFOSNotificationFinalizer.notifyFOS(opportunityId, (String.isNotBlank(lan) ? 'LAN ' + lan + ': ' : '') + lms.lmsErrorMessage);
                        throw new GenericException('Update API Failed, please check integration checklist for more details');
                    }
                }
                // Either loan application has successfully done the Update API and we want to initiate disbursal api or It failed for Disbursal API in both cases we will want to trigger this block
                // #5 Calling Final Disbursal API
                else if((rla?.LMS_Integration_Status__c == UPDATE_SUCCESSFUL || rla?.LMS_Integration_Status__c == DISBURSAL_ERROR ) && rla?.Loan_Account_Number__c !=null ){
                    System.debug(LoggingLevel.INFO,'@@ Call Disbursal API');
                    apiName =DISBURSAL_API;
                    this.endSequenceFlag = true;
                    String sch = getCronExpression(Integer.valueOf(System.Label.Delay_before_Disbursal_API));
                    System.schedule(DISBURSAL_API + getOpportunityInfo()?.Application_Number__c + String.valueOf(System.now()), sch, new DisbursalHandlerSchedulable(opportunityId,GlobalConstants.LMS_DISBURSAL_API, relatedLoanApplicationId));
                }
                // loan application failed for Instrument API then we will want to trigger this block
                // #6 Calling Instrument API
                else if((rla?.LMS_Integration_Status__c == GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL || rla?.LMS_Integration_Status__c == INSTRUMENT_ERROR ) && rla?.Loan_Account_Number__c !=null ){
                    System.debug(LoggingLevel.INFO,'@@ Call Instrument API');
                    apiName =INSTRUMENT_API;
                    this.endSequenceFlag = true;
                    String sch = getCronExpression(Integer.valueOf(System.Label.Delay_Seconds_Before_LMS_Instrument_API));
                    System.schedule(INSTRUMENT_API + getOpportunityInfo()?.Application_Number__c + String.valueOf(System.now()), sch, new DisbursalHandlerSchedulable(opportunityId,GlobalConstants.LMS_CREATE_INSTRUMENT_API, relatedLoanApplicationId));
                }     
            } 
            if(relatedLoanApplicationId != null){
                String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                rla = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition)[0];
            }
            if(this.endSequenceFlag == false && !Test.isRunningTest() && String.isNotBlank(rla?.LMS_Integration_Status__c)  && relatedLoanApplicationList[0].LMS_Integration_Status__c != GlobalConstants.LMS_DISBURSAL_API_INITIATED 
                        && !rla?.LMS_Integration_Status__c.contains('Error') && getOpportunityInfo()?.DO_Issuance_Date__c != null){
                Integer nextUnchangedCount = (previousStatus == rla?.LMS_Integration_Status__c) ? (unchangedStatusCount + 1) : 0;
                if(nextUnchangedCount < 2){
                    System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opportunityId, rla?.Id, null, rla?.LMS_Integration_Status__c, nextUnchangedCount));
                }
            }
            if(String.isNotBlank(rla?.LMS_Integration_Status__c)  && relatedLoanApplicationList[0].LMS_Integration_Status__c == GlobalConstants.LMS_DISBURSAL_API_INITIATED){
                enqueueAdditionalLoanApplication(getOpportunityInfo().Id);
            }
            if(action == NOTIFY_FOS){
                Utility.notifyAndUpdateDOIssued(opportunityId);
                // MT-17578: Parent Loan ID back to InvokeTALMSAPIQueueable for the PDD API call.
               // ResumeLMSQueueableSchedulable.scheduleJob('Resume PDD Parent ', opportunityId, 0);
            }
        }
        catch(Exception ex){
            System.debug(LoggingLevel.INFO,'Came here in the exception ' + ex.getMessage());
            Related_Loan_Application__c relatedLoanApplication = new Related_Loan_Application__c();
            relatedLoanApplication.Id = relatedLoanApplicationId;
            relatedLoanApplication.LMS_Process_Started__c = true;
            RelatedLoanApplicationUtility.updateRelatedLoanApplications(new List<Related_Loan_Application__c>{relatedLoanApplication});
            enqueueAdditionalLoanApplication(getOpportunityInfo().Id);
            Log.error(ex, Log.SeverityType.High);
        }finally{
            if(relatedLoanApplicationId != null){
                String filterCondition = 'Id = \''+relatedLoanApplicationId+'\'';
                relatedLoanApplicationList = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
            } 
            if(relatedLoanApplicationList != null && !relatedLoanApplicationList.isEmpty() && relatedLoanApplicationList[0].LMS_Integration_Status__c == GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL && relatedLoanApplicationList[0].LMS_Integration_Status__c != GlobalConstants.LMS_DISBURSAL_API_INITIATED){
                enqueueAdditionalLoanApplication(getOpportunityInfo().Id);
            }
            Log.saveLogs();
        }
    }
    /**
    * @description Querying Opportunity
    * @author Deepesh Bansal | 16-01-2026  
    * @return Opportunity 
    **/
    private Opportunity getOpportunityInfo(){
        // We will query everytime.
        opp = [SELECT Id,DO_Issuance_Date__c,Disbursement_Type__c,Retry_Count__c,Application_Number__c,LMS_Integration_Status__c,TA_Adjustment_Enquiry_ID__c,RecordType.Name, 
                Sherlock_Integration_Status__c,Vehicle_Type__c,Contract_Type__c,Process_for_the_Application__c,LMS_IBT_Integration_Status__c
                FROM Opportunity where Id =: opportunityId WITH SYSTEM_MODE];
        return opp;
    }

    /**
    * @description Querying Opportunity
    * @author Deepesh Bansal | 16-01-2026  
    * @return Opportunity 
    **/
    private static Opportunity getOpportunityInfo(Id opportunityId){
        // We will query everytime.
        Opportunity opp = [SELECT Id,DO_Issuance_Date__c,Disbursement_Type__c,Retry_Count__c,Application_Number__c,LMS_Integration_Status__c,TA_Adjustment_Enquiry_ID__c,RecordType.Name, 
                Sherlock_Integration_Status__c,Vehicle_Type__c,Contract_Type__c,Process_for_the_Application__c,LMS_IBT_Integration_Status__c
                FROM Opportunity where Id =: opportunityId WITH SYSTEM_MODE];
        return opp;
    }
    /**
    * @description Generating CRON Expression
    * @author Deepesh Bansal | 16-01-2026  
    * @return String 
    **/
    private String getCronExpression(Integer secondsDelay) {
         
        Datetime now = Datetime.now().addSeconds(secondsDelay);
        return now.second() + ' ' + now.minute() + ' ' + now.hour() + ' ' + now.day() + ' ' + now.month() + ' ? ' + now.year();
    }
    /**
    * @description this is added to send additional loan appication to LMS
    * @author Deepesh Bansal | 16-01-2026  
    * @return String 
    **/
    public static String enqueueAdditionalLoanApplication(String opportunityId){
        Id selectedRelatedApplication;
        Related_Loan_Application__c relatedLoanApplication;
        String filterCondition = 'LMS_Process_Started__c = false AND Parent_Loan_Application__c = \''+opportunityId+'\'';
        List<Related_Loan_Application__c> relatedLoanApp = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
        if(!relatedLoanApp.isEmpty()){
            relatedLoanApplication = relatedLoanApp[0];
            relatedLoanApplication.LMS_Process_Started__c = true;
            RelatedLoanApplicationUtility.updateRelatedLoanApplications(new List<Related_Loan_Application__c>{relatedLoanApplication});
            System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opportunityId, relatedLoanApplication.Id));
        } else{
            validateAndNotifiytoFOS(opportunityId);
        }
        return null;
    }

    /**
    * @description this is added to send Notification to fos in case of complition. 
    * @author Deepesh Bansal | 16-01-2026  
    * @return String 
    **/
    private static void validateAndNotifiytoFOS(String opportunityId){
        Opportunity opp = getOpportunityInfo(opportunityId);
        Boolean relatedLoanApplicationSuccess = true;
        Related_Loan_Application__c relatedLoanApplication;
        String filterCondition = 'Parent_Loan_Application__c = \''+opportunityId+'\'';
        List<Related_Loan_Application__c> relatedLoanApp = RelatedLoanApplicationUtility.queryRelatedLoanApplications(null, filterCondition);
        if(relatedLoanApp!= null && !relatedLoanApp.isEmpty() ){
            for(Related_Loan_Application__c relatedLoanApplicationTemp : relatedLoanApp){
                if(relatedLoanApplicationTemp.LMS_Integration_Status__c != GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL){
                    relatedLoanApplicationSuccess = false;
                    break;
                }
            }
            if(relatedLoanApplicationSuccess == true && opp.LMS_Integration_Status__c == GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL){
                System.enqueueJob(new InvokeLMSRelatedLoanApplicationQueueable(opportunityId, null, NOTIFY_FOS));
            }
        }
    }
}