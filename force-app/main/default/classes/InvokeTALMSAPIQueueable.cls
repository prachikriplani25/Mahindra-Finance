/**
 * @description       : This is a queueable class which will call all LMS API sequentially.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 20-03-2024
 * @last modified by  : Gutha Yashwanth
**/
public without sharing class InvokeTALMSAPIQueueable implements System.Queueable,Database.AllowsCallouts {
    public final String DO_ENQUIRY_ERROR ='DO Enquiry API Error';
    public final String DO_ENQUIRY_SUCCESSFUL ='DO Enquiry API Successful';
    public final String RC_LIMIT_UPDATE_ERROR ='RC Limit Update API Error';
    public final String RC_LIMIT_UPDATE_SUCCESSFUL ='RC Limit Update API Successful';
    public final String ECM_ERROR ='ECM API Error';
    public final String ECM_SUCCESSFUL ='ECM API Successful';
    public final String PARTIAL_UPDATE_ERROR='Partial Update API Error';
    public final String PARTIAL_UPDATE_SUCCESSFUL ='Partial Update API Success';
    public final String REPAYMENT_ERROR ='Repayment API Error';
    public final String REPAYMENT_SUCCESS ='Repayment API Success';
    public final String UPDATE_ERROR='Update API Error';
    public final String UPDATE_SUCCESSFUL ='Update API Successful';
    public final String DISBURSAL_ERROR ='Disbursal API Error';
    public final String DO_API='DO Enquiry API';
    public final String RC_LIMIT_UPDATE_API='RC Limit Update API';
    public final String ECM_API ='ECM API';
    public final String PARTIAL_UPDATE_API ='Partial Update API';
    public final String REPAYMENT_API='Repayment Schedule API';
    public final String UPDATE_API ='Update API';
    public final String DISBURSAL_API= 'Disbursal API';
    public final String NOT_STARTED ='Not Started';
    public final String INSTRUMENT_ERROR ='Create Instrument API error';
	public final String INSTRUMENT_API  ='Instrument API';
    public final String SHERLOCKS_INTERNAL_API  ='Sherlock Internal API';
    public final String SHERLOCKS_INTERNAL_API_SUCCESS  ='Sherlock Internal API Success';
    public final String SHERLOCKS_INTERNAL_API_ERROR  ='Sherlock Internal API Error';
    public final String SHERLOCKS_ISSUE_API  ='Sherock Issue API';
    public final String SHERLOCKS_ISSUE_API_SUCCESS  ='Sherlock Issue API Success';
    public final String SHERLOCKS_ISSUE_API_ERROR  ='Sherlock Issue API Error';
    public final String RECIEPT_API_ERROR = 'Reciept API Error';
    public final String RECIEPT_API_SUCCESSFUL = 'Reciept API Successful';
    public final String IHM_RECIEPT_API = 'IHM Reciept API';
    public final String PCL_LMS_ERROR   = GlobalConstants.LMS_PCL_API_ERROR;
    public final String PCL_LMS_SUCCESS = GlobalConstants.LMS_PCL_API_SUCCESS;
    public final String PCL_LMS_API = 'PCL LMS API';
    public final String PUSH_PDD_API = 'Push PDD API'; //MT-17578
    Id opportunityId;
    Integer count;
    String apiName;
    // To identify if PCL API is already called in the chain
    Boolean isPCLAPICalled = false;
    Opportunity opp; // Stores the Opportunity instance
    Boolean endSequenceFlag = false ;
    public InvokeTALMSAPIQueueable(Id opportunityId,Integer count){
        this.opportunityId = opportunityId;
        this.count = count;
    }
    
     public InvokeTALMSAPIQueueable(Id opportunityId,Integer count,Boolean isPCLAPICalled){
        this.opportunityId = opportunityId;
        this.count = count;
        this.isPCLAPICalled = isPCLAPICalled;
    }
    /**
    * @description 
    * @author Rohit Goel | 08-11-2023 
    * @param qtx 
    **/
    public void execute(QueueableContext qtx) {
        Integer chainDepth = Integer.valueOf(LMS_Mappings__mdt.getInstance('Queueable_Chain_Depth').Value__c);
        this.count++;
        try{
                 Opportunity oppRec = getOpportunityInfo();
                 //All the LMS related API will be handled here 
                 LMSService service =new LMSService(oppRec.Id);
                 List<IHM_Receipt__c> receiptRecords =service.getIHMReceiptRecords();
                 Boolean hasBodyFundingDisbursal = service.hasBodyFundingDisbursal();

                // MT-17578 : Fetch comma-separated configurations from App_Constants__mdt
                String excludedRecTypes = App_Constants__mdt.getInstance('Excluded_Rec_Types_PDD_API')?.Value__c;
                String excludedContractTypes = App_Constants__mdt.getInstance('Excluded_Contract_Types_PDD_API')?.Value__c;
                Set<String> setExcludedRecTypes = new Set<String>();
                if (String.isNotBlank(excludedRecTypes)) {
                    for (String recType : excludedRecTypes.split(',')) {
                        setExcludedRecTypes.add(recType.trim());
                    }
                } else {
                    setExcludedRecTypes = new Set<String>{GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME};
                }

                Set<String> setExcludedContracts = new Set<String>();
                if (String.isNotBlank(excludedContractTypes)) {
                    for (String contractType : excludedContractTypes.split(',')) {
                        setExcludedContracts.add(contractType.trim());
                    }
                } else {
                    setExcludedContracts = new Set<String>{GlobalConstants.LOAN_CONTRACT_TYPE_NEW};
                }

                // check if the loan application is a personal loan
                if(getOpportunityInfo()?.RecordType.DeveloperName == GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME) {
                    executePersonalLoanJourney();
                }
                // Either my LMS Integration Status is blank ie application has never started journey or it errored out
                // #1 RC Limit Update API, this api will be called only in case of TA Dealer otherwise we will directly call ecm integration
                else if( (getOpportunityInfo()?.LMS_Integration_Status__c == NOT_Started || getOpportunityInfo()?.LMS_Integration_Status__c == RC_LIMIT_UPDATE_ERROR) && getOpportunityInfo()?.Contract_Type__c != 'New' && getOpportunityInfo()?.Process_for_the_Application__c != GlobalConstants.PROCESS_OF_APPLICATION_CAT_C && (getOpportunityInfo()?.Vehicle_Type__c == 'FES' || getOpportunityInfo()?.Vehicle_Type__c == 'POCL')){
                    System.debug(LoggingLevel.INFO,'@@ Call RC Limit udate API');
                    apiName = RC_LIMIT_UPDATE_API;
                    // If we are able to successfully get the response we will update the status of Loan Application else if an exception is thrown we will go to catch block and update the error
                    Opportunity objOppUpdate = RCLimitUpdateAPIHandler.callRCLimitUpdateAPI(opportunityId);
                }
                // Either my LMS Integration Status is blank ie application has never started journey or it errored out
                // #2 DO Enquiry API, this api will be called only in case of TA Dealer otherwise we will directly call ecm integration
                else if( (getOpportunityInfo()?.LMS_Integration_Status__c == NOT_Started || getOpportunityInfo()?.LMS_Integration_Status__c == RC_LIMIT_UPDATE_SUCCESSFUL || getOpportunityInfo()?.LMS_Integration_Status__c ==DO_ENQUIRY_ERROR) && getOpportunityInfo()?.DO_Issuance_Date__c !=null && getOpportunityInfo()?.Disbursement_Type__c == GlobalConstants.TA_DEALER_TA_ADJUSTMENT && String.isBlank(getOpportunityInfo()?.TA_Adjustment_Enquiry_ID__c) ){
                    System.debug(LoggingLevel.INFO,'@@ Call Do Enquiry API');
                    apiName = DO_API;
                    // If we are able to successfully get the response we will update the status of Loan Application else if an exception is thrown we will go to catch block and update the error
                    Opportunity objOppUpdate = (Opportunity)TAEnquiryIntegrationHandler.getTAEnquiryDetailsCallout(opportunityId);
                    objOppUpdate.put('LMS_Integration_Status__c',DO_ENQUIRY_SUCCESSFUL);
                    objOppUpdate.put('Retry_Count__c' , 0 );
                    objOppUpdate.put('Retry_LMS_Integration__c', false );
                    update as system objOppUpdate;    
                }
                // Either my loan application has successfully done the DO Enquiry and we want to initiate the ECM API or It failed for ECM API in both cases we will want to trigger this block
                // #3 ECM Integration
                else if(((getOpportunityInfo()?.LMS_Integration_Status__c ==NOT_STARTED && getOpportunityInfo()?.Disbursement_Type__c != GlobalConstants.TA_DEALER_TA_ADJUSTMENT ) || getOpportunityInfo()?.LMS_Integration_Status__c == DO_ENQUIRY_SUCCESSFUL || getOpportunityInfo()?.LMS_Integration_Status__c == ECM_ERROR || getOpportunityInfo()?.LMS_Integration_Status__c == RC_LIMIT_UPDATE_SUCCESSFUL ) && getOpportunityInfo()?.DO_Issuance_Date__c !=null){
                    System.debug(LoggingLevel.INFO,'@@ Call ECM API');
                    apiName =ECM_API;
                    Opportunity objOppUpdate = ECMIntegrationHandler.getECMDetailsCallout(opportunityId);
                    objOppUpdate.put('LMS_Integration_Status__c',ECM_SUCCESSFUL);
                    objOppUpdate.put('Retry_Count__c' , 0 );
                    objOppUpdate.put('Retry_LMS_Integration__c', false );
                    update as system objOppUpdate;
                    // Added as part of MT-3481 story to update fields before the partial update call
                    /* commented as part of MT-12656 IBT story to use the calculated values on the fly    
                    LMSService lmsServiceClass = new LMSService(getOpportunityInfo()?.Id);
                    lmsServiceClass.validateAndUpdateRepaymentScheduleFields(true);
                    */
                }
                // Either ECM is successful or partial update failed
                // #4 Partial Update API to update the interest start date on application in LMS
                else if((getOpportunityInfo()?.LMS_Integration_Status__c == ECM_SUCCESSFUL || getOpportunityInfo()?.LMS_Integration_Status__c == PARTIAL_UPDATE_ERROR  ) && getOpportunityInfo()?.Application_Number__c !=null ){
                    System.debug(LoggingLevel.INFO,'@@ Call LMS Partial Update API');
                    apiName =PARTIAL_UPDATE_API;
                    LMSSetRepaymentScheduleHandler hd = new LMSSetRepaymentScheduleHandler(opportunityId,false);
                    hd.updateApplication();
                    Opportunity o = [SELECT Id,LMS_Integration_Status__c from Opportunity where id =: getOpportunityInfo().Id WITH SYSTEM_MODE];
                    if(o.LMS_Integration_Status__c == PARTIAL_UPDATE_ERROR || String.isBlank(o.LMS_Integration_Status__c)){
                        throw new GenericException('Partial Update API Failed, please check integration checklist for more details');
                    }
                }
                // Either Partial Update API is success or Repayment Schedule failed
                // #5 Fetching repayment schedule
                else if((getOpportunityInfo()?.LMS_Integration_Status__c == PARTIAL_UPDATE_SUCCESSFUL || getOpportunityInfo()?.LMS_Integration_Status__c == REPAYMENT_ERROR  ) && getOpportunityInfo()?.Application_Number__c !=null ){
                    System.debug(LoggingLevel.INFO,'@@ Call Repayment Schedule API');
                    apiName =REPAYMENT_API;
                    LMSGetRepaymentScheduleHandler hd = new LMSGetRepaymentScheduleHandler(opportunityId);
                    hd.getRepaymentSchedule();
                    Opportunity o = [SELECT Id,LMS_Integration_Status__c from Opportunity where id =: getOpportunityInfo().Id WITH SYSTEM_MODE];
                    if(o.LMS_Integration_Status__c == REPAYMENT_ERROR || String.isBlank(o.LMS_Integration_Status__c)){
                        throw new GenericException('Repayment API Failed, please check integration checklist for more details');
                    }
                }
                // Calling the IHM Receipt API if there are any Receipt records that exist
                // #6 Process IHM Receipts API called to update the Receipt Id on the receipt records
                else if(receiptRecords.size()>0 && (getOpportunityInfo()?.LMS_Integration_Status__c == RECIEPT_API_ERROR || getOpportunityInfo()?.LMS_Integration_Status__c == REPAYMENT_SUCCESS)&& getOpportunityInfo()?.Application_Number__c !=null){
                    System.debug(LoggingLevel.INFO,'@@ Call IHM RECIEPT API');
                    apiName = IHM_RECIEPT_API;
                    List<IHM_Receipt__c> receiptRecordList = receiptRecords;
                    if(!receiptRecordList.isEmpty()){
                        
                        LMSProcessReceiptsHandler.processReceipts(receiptRecordList);
                    } 
                }
                // #7 To call PCL API when the Loan Application contract type is IBT 
                else if(getOpportunityInfo()?.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE
                            && !isPCLAPICalled
                            && (getOpportunityInfo()?.LMS_Integration_Status__c == REPAYMENT_SUCCESS
                             || (!receiptRecords.isEmpty() && getOpportunityInfo()?.LMS_Integration_Status__c == RECIEPT_API_SUCCESSFUL)
                             || getOpportunityInfo()?.LMS_Integration_Status__c == UPDATE_ERROR 
                             || getOpportunityInfo()?.LMS_Integration_Status__c == DISBURSAL_ERROR
                             || getOpportunityInfo()?.LMS_Integration_Status__c == PCL_LMS_ERROR)){

                        apiName = PCL_LMS_API;
                        // Call the ECCPCLAPIQueueable class to make the PCL API call
                        ECCPCLAPIQueueable.RequestWrapper requestWrapper = new ECCPCLAPIQueueable.RequestWrapper();
                        requestWrapper.loanApplicationId = opportunityId;
                        requestWrapper.callAPI = true;
                        requestWrapper.skipDML = false;
                       
                        ECCPCLAPIQueueable.makeAPICalls(requestWrapper);
                        
                        // Set endSequenceFlag to prevent duplicate enqueue at the end
                        this.endSequenceFlag = true;
                        
                        if(getOpportunityInfo()?.LMS_Integration_Status__c != PCL_LMS_ERROR && !Test.isRunningTest()){
                            System.enqueueJob(new InvokeTALMSAPIQueueable(opportunityId,0,true));
                        }
                        
                }
                // #8 Final Update API
                else if((getOpportunityInfo()?.LMS_Integration_Status__c == REPAYMENT_SUCCESS
                            || getOpportunityInfo()?.LMS_Integration_Status__c == UPDATE_ERROR
                            || getOpportunityInfo()?.LMS_Integration_Status__c == RECIEPT_API_SUCCESSFUL
                            || getOpportunityInfo()?.LMS_Integration_Status__c == PCL_LMS_SUCCESS)
                        && getOpportunityInfo()?.DO_Issuance_Date__c != null
                        && getOpportunityInfo()?.Application_Number__c != null){
                    apiName =UPDATE_API;
                    System.debug(LoggingLevel.INFO,'@@ Call LMS Update API');
                    LMSUpdateHandler lms = new LMSUpdateHandler(opportunityId,true);
                    lms.updateApplication();
                    Opportunity o = [SELECT Id,LMS_Integration_Status__c from Opportunity where id =: opportunityId WITH SYSTEM_MODE];
                    if(o.LMS_Integration_Status__c == UPDATE_ERROR || String.isBlank(o.LMS_Integration_Status__c)){
                        // MT-19682: send LMS Update error to FOS (finalizer, separate transaction)
                        LMSUpdateFOSNotificationFinalizer.notifyFOS(opportunityId, lms.lmsErrorMessage);
                        throw new GenericException('Update API Failed, please check integration checklist for more details');
                    }
                }
                // Either my loan application has successfully done the Update API and we want to initiate disbursal api or It failed for Disbursal API in both cases we will want to trigger this block
                // #9 Calling Final Disbursal API
                else if((getOpportunityInfo()?.LMS_Integration_Status__c == UPDATE_SUCCESSFUL || getOpportunityInfo()?.LMS_Integration_Status__c == DISBURSAL_ERROR ) && getOpportunityInfo()?.Application_Number__c !=null ){
                    System.debug(LoggingLevel.INFO,'@@ Call Disbursal API');
                    apiName =DISBURSAL_API;
                    this.endSequenceFlag = true; // This flag is used to end the queueable after disbursal api.
                    String sch = getCronExpression(Integer.valueOf(System.Label.Delay_before_Disbursal_API));
                    System.schedule(DISBURSAL_API + getOpportunityInfo()?.Application_Number__c + String.valueOf(System.now()), sch, new DisbursalHandlerSchedulable(opportunityId,GlobalConstants.LMS_DISBURSAL_API));
                }
                // My loan application failed for Instrument API then we will want to trigger this block
                // #10 Calling Instrument API
                // Added condition to skip the instrument API calling when BCV body funding applicable
                else if((getOpportunityInfo()?.LMS_Integration_Status__c == GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL || getOpportunityInfo()?.LMS_Integration_Status__c == INSTRUMENT_ERROR ) && getOpportunityInfo()?.Application_Number__c !=null ){
                    System.debug(LoggingLevel.INFO,'@@ Call Instrument API');
                    apiName =INSTRUMENT_API;
                    this.endSequenceFlag = true; // This flag is used to end the queueable after instrument api.
                    String sch = getCronExpression(Integer.valueOf(System.Label.Delay_Seconds_Before_LMS_Instrument_API));
                    System.schedule(INSTRUMENT_API + getOpportunityInfo()?.Application_Number__c + String.valueOf(System.now()), sch, new DisbursalHandlerSchedulable(opportunityId,GlobalConstants.LMS_CREATE_INSTRUMENT_API));
                   
                    //LMSProcessInstrumentCreationHandler lms = new LMSProcessInstrumentCreationHandler(getOpportunityInfo()?.Id);
                    //lms.createInstrumentInLMS();
                }
                // #11 To call the RJV API for IBT Loan Application
                 else if(getOpportunityInfo()?.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE  && 
                            getOpportunityInfo()?.LMS_Integration_Status__c == GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL 
                                    && (getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.CONTRACT_NOC_API_SUCCESS || getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.RJV_API_ERROR) ){
                    System.debug(LoggingLevel.INFO,'@@ Call IBT RJV API');
                    this.endSequenceFlag = true; 

                     // Update Opportunity Status to RJV API Not Applicable if no contracts have closure value > 0
                    List<Parent_Child_Contract_Detail__c> parentChildContracts = service.getRelatedParentChildContracts();
                    Boolean isRJVApplicableContractExists = false;
                    for(Parent_Child_Contract_Detail__c contract : parentChildContracts){
                        // Check for only active AutoFin contracts with closure value greater than 0
                        if(!contract.Is_Finnone_Contract__c && contract.Closure_Value__c > 0){
                            isRJVApplicableContractExists = true;
                            break;
                        }
                    }

                    if(isRJVApplicableContractExists){
                         LMSIBTRJVIntegrationHandler rjvAPIHandler = new LMSIBTRJVIntegrationHandler(opportunityId);
                         rjvAPIHandler.processRelatedContracts();
                    }else{
                        // Update Opportunity Status to RJV API Not Applicable if no related AutoFin contracts found
                        Update as system new Opportunity(Id=oppRec.Id , LMS_IBT_Integration_Status__c = GlobalConstants.RJV_API_NOT_APPLICABLE);
                    }

                    if(!Test.isRunningTest() && ( getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.RJV_API_SUCCESS || getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.RJV_API_NOT_APPLICABLE)){
                        // To avoid uncommitted work error in case of synchronous call 
                        System.enqueueJob(new InvokeTALMSAPIQueueable(opportunityId,this.count));
                    }        

                } 
                // #12 To call the DO issued notification utility for IBT Loan Application
                else if(getOpportunityInfo()?.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE  && 
                            getOpportunityInfo()?.LMS_Integration_Status__c == GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL &&
                            (getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.RJV_API_SUCCESS || getOpportunityInfo()?.LMS_IBT_Integration_Status__c == GlobalConstants.RJV_API_NOT_APPLICABLE)){
                            //this.endSequenceFlag = true; //MT-17578
                            // To call the do issued notification utility  
                            Utility.notifyAndUpdateDOIssued(opportunityId);
                            // MT-17578: Schedule the wrapper to bypass the 1-Queueable limit
                           // ResumeLMSQueueableSchedulable.scheduleJob('Resume PDD IBT ',opportunityId, 0);
                }
                // #13 Calling Push PDD API MT-17578
                else if (
                    !setExcludedRecTypes.contains(getOpportunityInfo()?.RecordType.DeveloperName) &&
                    !setExcludedContracts.contains(getOpportunityInfo()?.Contract_Type__c) &&
                    getOpportunityInfo()?.LMS_Integration_Status__c == GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL &&
                    getOpportunityInfo()?.Sub_Stage__c == GlobalConstants.DO_ISSUED_SUB_STAGE &&
                       (String.isBlank(getOpportunityInfo()?.PDD_Integration_Status__c) || 
                        getOpportunityInfo()?.PDD_Integration_Status__c == GlobalConstants.PUSH_PDD_API_ERROR || 
                        getOpportunityInfo()?.PDD_Integration_Status__c == GlobalConstants.PUSH_PDD_API_NOT_STARTED)
                ) {
                    this.endSequenceFlag = true; 
                    Boolean isPDDEnabled = Boolean.valueOf(App_Constants__mdt.getInstance('Enable_Push_PDD_API')?.Value__c);
                    if (isPDDEnabled) {
                        System.debug(LoggingLevel.INFO,'@@ Call Push PDD API');
                        apiName = PUSH_PDD_API;
                        PushPDDApiIntegrationHandler apiHandler = new PushPDDApiIntegrationHandler(opportunityId); 
                        IntegrationUtility.ResponseWrapper response = apiHandler.initiatePDDDetailsCallout();
                        // DML moved here to match ECM and DO Enquiry patterns
                        Opportunity objOppUpdate = new Opportunity(Id = opportunityId);
                        objOppUpdate.PDD_Integration_Status__c = GlobalConstants.PUSH_PDD_API_SUCCESSFUL; 
                        objOppUpdate.Retry_Count__c = 0;
                        objOppUpdate.Retry_LMS_Integration__c = false;
                        update as system objOppUpdate;
                    } else {
                        System.debug(LoggingLevel.INFO,'@@ Push PDD API is skipped.');
                    }
                }
            // We will keep on enqueuing the class and enqueued class will look for opportunity status and appropriately call the if block in case of 
            // last block we are exiting using flag
            // We are skiping the block for Disbursal API Initiated as well.
            if(this.count < chainDepth && this.endSequenceFlag == false && !Test.isRunningTest() && String.isNotBlank(getOpportunityInfo()?.LMS_Integration_Status__c) 
                        && !getOpportunityInfo()?.LMS_Integration_Status__c.contains('Error') && getOpportunityInfo().LMS_Integration_Status__c != GlobalConstants.LMS_DISBURSAL_API_INITIATED){
                System.debug(LoggingLevel.INFO,'@@ Enqueuing agian '  + this.count);
                System.enqueueJob(new InvokeTALMSAPIQueueable(opportunityId,this.count));
            }
            // If the count is exceeded then it will call the next related loan application for queueable. 
            if(this.count >= chainDepth && String.isNotBlank(getOpportunityInfo()?.LMS_Integration_Status__c) 
                        && !getOpportunityInfo()?.LMS_Integration_Status__c.contains('Error')){
                InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(getOpportunityInfo().Id);
            }
            // This is added to call the related loan application in case of BCV Body funding where status of LMS is disbursal API initiated.
             else if(String.isNotBlank(getOpportunityInfo()?.LMS_Integration_Status__c) && getOpportunityInfo().LMS_Integration_Status__c == GlobalConstants.LMS_DISBURSAL_API_INITIATED){
                InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(getOpportunityInfo().Id);
            }
        }
        catch(Exception ex){
            System.debug(LoggingLevel.INFO,'Came here in the exception ' + ex.getMessage());
            if(apiName ==DO_API){
                UPDATE as system new Opportunity(id=opportunityId , LMS_Integration_Status__c = DO_ENQUIRY_ERROR ,Retry_Count__c = getOpportunityInfo()?.Retry_Count__c+1 ,Retry_LMS_Integration__c = false );
            }
            else if(apiName == ECM_API) {
                UPDATE as system new Opportunity(id=opportunityId , LMS_Integration_Status__c = ECM_ERROR ,Retry_Count__c = getOpportunityInfo()?.Retry_Count__c+1 ,Retry_LMS_Integration__c = false );
            }
            else if(apiName == IHM_RECIEPT_API) {
                UPDATE as system new Opportunity(id=opportunityId , LMS_Integration_Status__c = RECIEPT_API_ERROR ,Retry_Count__c = getOpportunityInfo()?.Retry_Count__c+1 ,Retry_LMS_Integration__c = false );
            }
            else if(apiName == PCL_LMS_API) {
                UPDATE as system new Opportunity(id=opportunityId , LMS_Integration_Status__c = PCL_LMS_ERROR ,Retry_Count__c = getOpportunityInfo()?.Retry_Count__c+1 ,Retry_LMS_Integration__c = false );
            }
            /*
             * Commented the below code since this is already covered in respective handler.
            else if(apiName == PARTIAL_UPDATE_API) {
                UPDATE as system new Opportunity(id=opportunityId , LMS_Integration_Status__c = PARTIAL_UPDATE_ERROR ,Retry_Count__c = getOpportunityInfo()?.Retry_Count__c+1 ,Retry_LMS_Integration__c = false );
            }
            else if(apiName == REPAYMENT_API) {
                UPDATE as system new Opportunity(id=opportunityId , LMS_Integration_Status__c = REPAYMENT_ERROR ,Retry_Count__c = getOpportunityInfo()?.Retry_Count__c+1 ,Retry_LMS_Integration__c = false );
            }
            else if(apiName == UPDATE_API){
                UPDATE as system new Opportunity(id=opportunityId , LMS_Integration_Status__c =UPDATE_ERROR ,Retry_Count__c = getOpportunityInfo()?.Retry_Count__c+1 ,Retry_LMS_Integration__c = false );
            }*/
            //MT-17578
            else if(apiName == PUSH_PDD_API) {
                UPDATE as system new Opportunity(Id = opportunityId, PDD_Integration_Status__c = GlobalConstants.PUSH_PDD_API_ERROR, Retry_Count__c = getOpportunityInfo()?.Retry_Count__c + 1, Retry_LMS_Integration__c = false);
            }
             InvokeLMSRelatedLoanApplicationQueueable.enqueueAdditionalLoanApplication(getOpportunityInfo().Id);
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }
    /**
    * @description Handles the full LMS API sequence for Personal Loan applications.
    * @author : Abdul Hussain | 21-05-2026
    **/
    private void executePersonalLoanJourney() {

        // Step 1 — ECM API
        if ((getOpportunityInfo()?.LMS_Integration_Status__c == NOT_STARTED
                || getOpportunityInfo()?.LMS_Integration_Status__c == ECM_ERROR)) {

            apiName = ECM_API;

            Opportunity ecmResponse = ECMIntegrationHandler.getECMDetailsCallout(opportunityId);
            ecmResponse.put('LMS_Integration_Status__c', ECM_SUCCESSFUL);
            ecmResponse.put('Retry_Count__c', 0);
            ecmResponse.put('Retry_LMS_Integration__c', false);
            update as system ecmResponse;
        }

        // Step 2 — LMS Partial Update API
        else if ((getOpportunityInfo()?.LMS_Integration_Status__c == ECM_SUCCESSFUL
                    || getOpportunityInfo()?.LMS_Integration_Status__c == PARTIAL_UPDATE_ERROR)
                  && getOpportunityInfo()?.Application_Number__c != null) {

            System.debug(LoggingLevel.INFO, '@@ [PL Journey] Calling LMS Partial Update API');
            apiName = PARTIAL_UPDATE_API;
                      
            Boolean moveToNextStage = false;

            if(getOpportunityInfo()?.Update_API_Counter__c == null){
            	moveToNextStage = true;
            }
                      
            LMSSetRepaymentScheduleHandler partialUpdateHandler = new LMSSetRepaymentScheduleHandler(opportunityId, false, moveToNextStage);
            partialUpdateHandler.updateApplication();

            Opportunity statusCheck = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :getOpportunityInfo().Id WITH SYSTEM_MODE];
            if (statusCheck.LMS_Integration_Status__c == PARTIAL_UPDATE_ERROR || String.isBlank(statusCheck.LMS_Integration_Status__c)) {
                throw new GenericException('LMS Partial Update API failed for Personal Loan journey. Please review the integration checklist for more details.');
            }
        }

        // Step 3 — Repayment Schedule API
        else if ((getOpportunityInfo()?.LMS_Integration_Status__c == PARTIAL_UPDATE_SUCCESSFUL
                    || getOpportunityInfo()?.LMS_Integration_Status__c == REPAYMENT_ERROR)
                  && getOpportunityInfo()?.Application_Number__c != null) {

            System.debug(LoggingLevel.INFO, '@@ [PL Journey] Calling Repayment Schedule API');
            apiName = REPAYMENT_API;

            LMSGetRepaymentScheduleHandler repaymentHandler = new LMSGetRepaymentScheduleHandler(opportunityId);
            repaymentHandler.getRepaymentSchedule();

            Opportunity statusCheck = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :getOpportunityInfo().Id WITH SYSTEM_MODE];
            if (statusCheck.LMS_Integration_Status__c == REPAYMENT_ERROR || String.isBlank(statusCheck.LMS_Integration_Status__c)) {
                throw new GenericException('Repayment Schedule API failed for Personal Loan journey. Please review the integration checklist for more details.');
            }
        }

        // Step 4 — LMS Update API
        else if ((getOpportunityInfo()?.LMS_Integration_Status__c == REPAYMENT_SUCCESS
                    || getOpportunityInfo()?.LMS_Integration_Status__c == UPDATE_ERROR)
                  && getOpportunityInfo()?.Application_Number__c != null) {

            apiName = UPDATE_API;

            LMSUpdateHandler updateHandler = new LMSUpdateHandler(opportunityId, true);
            updateHandler.updateApplication();

            Opportunity statusCheck = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :opportunityId WITH SYSTEM_MODE];
            if (statusCheck.LMS_Integration_Status__c == UPDATE_ERROR || String.isBlank(statusCheck.LMS_Integration_Status__c)) {
                // MT-19682: send LMS Update error to FOS (finalizer, separate transaction)
                LMSUpdateFOSNotificationFinalizer.notifyFOS(opportunityId, updateHandler.lmsErrorMessage);
                throw new GenericException('LMS Update API failed for Personal Loan journey. Please review the integration checklist for more details.');
            }
        }

        // Step 5 — LMS Disbursal API
        else if ((getOpportunityInfo()?.LMS_Integration_Status__c == UPDATE_SUCCESSFUL
                    || getOpportunityInfo()?.LMS_Integration_Status__c == DISBURSAL_ERROR)
                  && getOpportunityInfo()?.Application_Number__c != null) {

            System.debug(LoggingLevel.INFO, '@@ [PL Journey] Calling LMS Disbursal API');
            apiName = DISBURSAL_API;

            this.endSequenceFlag = true;

            String disbursalCron = getCronExpression(Integer.valueOf(System.Label.Delay_before_Disbursal_API));
            System.schedule(
                DISBURSAL_API + getOpportunityInfo()?.Application_Number__c + String.valueOf(System.now()),
                disbursalCron,
                new DisbursalHandlerSchedulable(opportunityId, GlobalConstants.LMS_DISBURSAL_API)
            );
        }

        // Step 6 — LMS Create Instrument API
        else if ((getOpportunityInfo()?.LMS_Integration_Status__c == GlobalConstants.LMS_INTEGRATION_STATUS_DISBURSAL_API_SUCCESSFUL
                    || getOpportunityInfo()?.LMS_Integration_Status__c == INSTRUMENT_ERROR)
                  && getOpportunityInfo()?.Application_Number__c != null) {

            System.debug(LoggingLevel.INFO, '@@ [PL Journey] Calling LMS Create Instrument API');
            apiName = INSTRUMENT_API;

            //instrument creation is the final step for PL
            this.endSequenceFlag = true;

            String instrumentCron = getCronExpression(Integer.valueOf(System.Label.Delay_Seconds_Before_LMS_Instrument_API));
            System.schedule(
                INSTRUMENT_API + getOpportunityInfo()?.Application_Number__c + String.valueOf(System.now()),
                instrumentCron,
                new DisbursalHandlerSchedulable(opportunityId, GlobalConstants.LMS_CREATE_INSTRUMENT_API)
            );
        }
    }

    /**
    * @description Querying Opportunity
    * @author Rohit Goel | 29-01-2024 
    * @return Opportunity 
    **/
    private Opportunity getOpportunityInfo(){
        // We will query everytime.
        //if(opp==null){
                opp = [SELECT Id,DO_Issuance_Date__c,Disbursement_Type__c,Retry_Count__c,Application_Number__c,LMS_Integration_Status__c,TA_Adjustment_Enquiry_ID__c,RecordType.Name,RecordType.DeveloperName,
                                Sherlock_Integration_Status__c,Vehicle_Type__c,Contract_Type__c,Process_for_the_Application__c,LMS_IBT_Integration_Status__c,
                                Update_API_Counter__c
                                ,PDD_Integration_Status__c, Sub_Stage__c //MT-17578
                       FROM Opportunity where Id =: opportunityId WITH SYSTEM_MODE];
       // }
        return opp;
    }
    /**
    * @description Generating CRON Expression
    * @author Rohit Goel | 29-01-2024 
    * @return String 
    **/
    private String getCronExpression(Integer secondsDelay) {
         
        Datetime now = Datetime.now().addSeconds(secondsDelay);
        return now.second() + ' ' + now.minute() + ' ' + now.hour() + ' ' + now.day() + ' ' + now.month() + ' ? ' + now.year();
    }
}