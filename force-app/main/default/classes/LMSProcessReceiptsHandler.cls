/**
** @author        Krishna Chandra Talluri
** @date          18/01/2024
** @description   LMSProcessReceiptsHandler
** Modification Log:
** Test class : LMSProcessReceiptsHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               				Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            18/01/2024     UDBTEY-462      Initial Version
**
*/
public without sharing class LMSProcessReceiptsHandler {
    /** @description  status 
     * @return string
     * */
    public static String status = GlobalConstants.SUCCESS;

    private static final String RECIEPT_API_ERROR = 'Reciept API Error';
    public static final String RECIEPT_API_SUCCESSFUL = 'Reciept API Successful';
    
    /**
     * @description objToUpdate stability of applicant
     * @return Map<Id,sobject>
     */ 
    public static Map<Id,sobject> objToUpdate =new Map<Id,sobject>();
    /**====================================================================================
    * @description This is the main method where all the mapping for LMS is taking place.
    * @author Krishna Chandra Talluri | 18-01-2024 
    * @return String 
    *=======================================================================================
    **/
    public String dataGenerator(IHM_Receipt__c receiptRecord, Applicant__c applicantRec){
        RequestHeader requestHeader = new RequestHeader();
        UserDetail userDetail =new UserDetail();
        ProcessReceiptsRequestWrapper req=new ProcessReceiptsRequestWrapper();
        req.requestHeader = requestHeader;
        req.requestHeader.userDetail =userDetail;
        req.requestHeader.tenantId =Integer.valueOf(LMS_Mappings__mdt.getInstance('TenantId').Value__c);
        req.requestHeader.userDetail.userCode =LMS_Mappings__mdt.getInstance('Username').Value__c;
        req.requestHeader.userDetail.branchId =LMS_Mappings__mdt.getInstance('BranchId').Value__c;
        req.receiptTransactionStatus =LMS_Mappings__mdt.getInstance('ReceiptTransactionStatus').Value__c ;
        req.receiptPayOutMode =LMS_Mappings__mdt.getInstance('Payment_Mode').Value__c;
        req.paymentSubMode =LMS_Mappings__mdt.getInstance('Sub_Payment_NEFT').Value__c;
        req.receiptAgainst =LMS_Mappings__mdt.getInstance('receiptAgainst').Value__c;
        if(receiptRecord.Related_Loan_Application__c != null){
            req.applicationFormNumber = receiptRecord.Related_Loan_Application__r.Loan_Account_Number__c;
        }else{
            req.applicationFormNumber = receiptRecord.Loan__r.Loan_Account_Number__c;
        }
        req.transactionCurrencyCode =LMS_Mappings__mdt.getInstance('Currency_Code').Value__c;
        req.instrumentReferenceNumber =receiptRecord.UTR_number__c;
        /*if(req.receiptPayOutMode =='ELECTRONIC_FUND_TRANSFER'){
            req.instrumentReferenceNumber =receiptRecord.TC_code__c;
        }
        else{
            req.instrumentReferenceNumber =receiptRecord.UTR_number__c;
        }*/
        req.transactionValueDate =receiptRecord.Value_date__c?.format('dd/MM/yyyy');
        req.receiptOrPayoutAmount =(receiptRecord.Total_Receipt_Amount__c)?.intValue();//Total_Receipt_Amount__c
        req.autoAllocation =LMS_Mappings__mdt.getInstance('Autoallocation').Value__c;
        req.receiptNo =receiptRecord.Receipt_Number__c;
        req.receiptPurpose =LMS_Mappings__mdt.getInstance('Receiptpurpose').Value__c;
        req.depositorName = (applicantRec != null)? applicantRec.Applicant_Full_Name__c :null;
        req.depositDate =receiptRecord.Receipt_Date__c?.format('dd/MM/yyyy');
        req.depositBankAccountNumber =LMS_Mappings__mdt.getInstance('depositBankAccountNumber').Value__c;
        req.processTillMaker =Boolean.valueof(LMS_Mappings__mdt.getInstance('Processtillmaker').Value__c);
        req.requestChannel =LMS_Mappings__mdt.getInstance('Requestchannel').Value__c;
        String reqStr =JSON.serialize(req);
        return reqStr;
    }
    /**====================================================================================
    * @author Krishna Chandra Talluri
    * @description To processReceipts
    * @param IHMReceiptId Receipt Id
    * @return response
    * ======================================================================================
    */  
    /*
    public static IntegrationUtility.ResponseWrapper processReceipts(IHM_Receipt__c receiptRecord){
        IntegrationUtility.ResponseWrapper response;
        try{
            Set<String>applicationIdSet =new Set<String>();
            applicationIdSet.add(receiptRecord.Loan__c);
            List<Applicant__c> applicantRecList =Utility.getPrimaryApplicantRecords(applicationIdSet);
            Applicant__c applicantRec = new Applicant__c();
            if(!applicantRecList.isEmpty() && applicantRecList !=null){
                applicantRec =applicantRecList[0];
            }
            else{
                throw new GenericException('ER0022', true);
            }
            List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null,receiptRecord.Loan__c,GlobalConstants.LMS_PROCESS_RECEIPTS_API) ;
            if(!masterList.isEmpty()){
                Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                    masterRecord.Integration_Checklists__r[0] : 
                null;
                // Unique Reference Id to be passed in the request
                Uuid uuId = new Uuid();    
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Loan__c = receiptRecord.Loan__c, Is_Latest__c = true,
                                                                                           Reference_ID__c = uuId.getValue());
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                LMSProcessReceiptsHandler handler =new LMSProcessReceiptsHandler();
                utilityInstance.requestInstance.request = handler.dataGenerator(receiptRecord, applicantRec);
                utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                response = utilityInstance.initiateCallout();
                List<Integration_checklist__c> updatedIntegrationChecklist = new List<Integration_checklist__c>();
                if(existingCheckListRecord != null){
                    // Updating the old checklist record 
                    objToUpdate.put(existingCheckListRecord.Id,new Integration_checklist__c(Id= existingCheckListRecord.Id,
                                                                                 Is_Latest__c = false)
                                                   );
                }
                if(response != null && response.statusCode == 200){
                    ProcessReceiptsResponseWrapper responseWrapper =(ProcessReceiptsResponseWrapper) System.JSON.deserialize(response.response, ProcessReceiptsResponseWrapper.class);
                    if(responseWrapper.responseCode =='success'){
                        //Updating Receipt_Id__c from the response 
                        receiptRecord.Receipt_Id__c =responseWrapper.payload.receiptId;
                        objToUpdate.put(receiptRecord.Id,receiptRecord);
                    }
                    else{
                        
                        //Updating Checklist record Status and Error Description when response code is error
                        objToUpdate.put(newCheckListRecord.Id,new Integration_checklist__c(Id= newCheckListRecord.Id,
                                                                                     Is_Latest__c = true, Status__c ='Failed', 
                                                                                     Error_Description__c =responseWrapper.payload.messages[0].value));
                        status = GlobalConstants.FAILURE;
                    }
                }
                else{
                    objToUpdate.put(newCheckListRecord.Id, new Integration_checklist__c(Id= newCheckListRecord.Id,
                                                                                 Is_Latest__c = true, Status__c ='Failed', 
                                                                                 Error_Description__c =String.valueOf(response), Http_Status_Code__c =String.valueOf(response.statusCode)));
                    status = GlobalConstants.FAILURE;
                }
            }            
        }
        catch(Exception e){
            String errorMessage='';
            if(e.getTypeName() == 'GenericException'){
                errorMessage = ((GenericException) e).errorCode;
            }
            else{
                errorMessage = e.getMessage();
            }
            
            System.debug('Erorr Message @@@ ' + errorMessage);
            Log.error(errorMessage, Log.SeverityType.High);
            Log.saveLogs();
        }
        
        return response;
    }
    */

    /**====================================================================================
    * @author Krishna Chandra Talluri
    * @description To processReceipts
    * @param IHMReceiptId Receipt Id
    * @return response
    * ======================================================================================
    */  
    public static IntegrationUtility.ResponseWrapper processReceipts(List<IHM_Receipt__c> receiptRecordList){
        return processReceipts(receiptRecordList, null);
    }
    
    /**====================================================================================
    * @author Krishna Chandra Talluri
    * @description To processReceipts
    * @param IHMReceiptId Receipt Id
    * @return response
    * ======================================================================================
    */  
    public static IntegrationUtility.ResponseWrapper processReceipts(List<IHM_Receipt__c> receiptRecordList, Id relatedLoanApplicationId){

        IntegrationUtility.ResponseWrapper response;
        
        try{
            List<SObject> recordsToUpdate = new List<SObject>();

            Set<String> loanIdSet =new Set<String>();
            for (IHM_Receipt__c rec : receiptRecordList) {
                if (rec.Loan__c != null){
                    loanIdSet.add(rec.Loan__c);
                }
            }

            Map<String, Applicant__c> loanToApplicantMap = new Map<String, Applicant__c>();
            for (Applicant__c app : Utility.getPrimaryApplicantRecords(loanIdSet)) {
                loanToApplicantMap.put(app.Loan__c, app);
            }
            
            // Fetching the Integration Master Record
            List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(null,loanIdSet,GlobalConstants.LMS_PROCESS_RECEIPTS_API, relatedLoanApplicationId);

            List<Integration_Master__c> lmsProcessReceiptsAPIMasterRecord =  IntegrationService.getIntegrationMaster(GlobalConstants.LMS_PROCESS_RECEIPTS_API);


            Map<String, Integration_Master__c> loanToMasterMap = new Map<String, Integration_Master__c>();
            for (Integration_Master__c master : masterList) {
                if(master.Integration_Checklists__r != null && !master.Integration_Checklists__r.isEmpty()){
                    Integration_Checklist__c existingCheckListRecord = master.Integration_Checklists__r[0]; 
                    loanToMasterMap.put(existingCheckListRecord.Loan__c, master);
                } 
            }

            Map<Id,IntegrationUtility.ResponseWrapper> receiptIdResponseMap = new Map<Id,IntegrationUtility.ResponseWrapper>();
            Map<Id,IntegrationUtility> receiptIdUtilityInstance = new Map<Id,IntegrationUtility>();    
            Set<String> receiptfailedLoanApplications =new Set<String>();
            Set<Id> existingChecklistIds = new Set<Id>();
         
            for (IHM_Receipt__c receipt : receiptRecordList) {

                    // Validate required info
                    Applicant__c applicant = loanToApplicantMap.get(receipt.Loan__c);
                    if (applicant == null){
                        throw new GenericException('ER0022', true);
                    }

                    Integration_Master__c master = loanToMasterMap.get(receipt.Loan__c);
                    if (master == null){
                        master = lmsProcessReceiptsAPIMasterRecord[0];
                    }

                    Integration_Checklist__c existingChecklist = (master.Integration_Checklists__r != null && !master.Integration_Checklists__r.isEmpty()) 
                        ? master.Integration_Checklists__r[0] : null;

                    Uuid uuid = new Uuid();
                    Integration_Checklist__c newChecklist = new Integration_Checklist__c(
                        Loan__c = receipt.Loan__c,
                        Is_Latest__c = true,
                        Reference_ID__c = uuid.getValue(),
                        Related_Loan_Application__c = relatedLoanApplicationId
                    );

                    // Generate API request
                    IntegrationUtility utility = new IntegrationUtility(master);
                    LMSProcessReceiptsHandler handler = new LMSProcessReceiptsHandler();
                    utility.requestInstance.request = handler.dataGenerator(receipt, applicant);
                    utility.requestInstance.checklistRecord = newChecklist;

                    utility.deferDML(); // Defer DML to batch update later
                    
                    // Perform API callout
                    response = utility.initiateCallout();

                    if (response != null && response.statusCode == 200) {
                        ProcessReceiptsResponseWrapper wrapper = (ProcessReceiptsResponseWrapper) JSON.deserialize(response.response, ProcessReceiptsResponseWrapper.class);

                        if (wrapper.responseCode == 'success') {
                            receipt.Receipt_Id__c = wrapper.payload.receiptId;
                            recordsToUpdate.add(receipt);
                        } else {
                            utility.requestInstance.checklistRecord.Status__c = 'Failed';
                            utility.requestInstance.checklistRecord.Error_Description__c = wrapper.payload.messages[0].value;
                            if(relatedLoanApplicationId != null){
                                receiptfailedLoanApplications.add(relatedLoanApplicationId);
                            } else{
                                receiptfailedLoanApplications.add(receipt.Loan__c);
                            }
                        }
                    } else {
                        utility.requestInstance.checklistRecord.Status__c = 'Failed';
                        utility.requestInstance.checklistRecord.Error_Description__c = String.valueOf(response);
                        utility.requestInstance.checklistRecord.Http_Status_Code__c = String.valueOf(response.statusCode);
                        if(relatedLoanApplicationId != null){
                            receiptfailedLoanApplications.add(relatedLoanApplicationId);
                        } else{
                            receiptfailedLoanApplications.add(receipt.Loan__c);
                        }
                    }
                    // storing to perform save operation using the instance of IntegrationUtility for each receipt
                    receiptIdUtilityInstance.put(receipt.Id, utility);

                    if (existingChecklist != null && !existingChecklistIds.contains(existingChecklist.Id)) {
                        existingChecklistIds.add(existingChecklist.Id);
                        existingChecklist.Is_Latest__c = false;
                        recordsToUpdate.add(existingChecklist);
                    }
            }
            if(receiptIdUtilityInstance != null && !receiptIdUtilityInstance.isEmpty()){

                // To update Integration status on the opportunity record
                if(relatedLoanApplicationId != null){
                    String status =  (receiptfailedLoanApplications != null && receiptfailedLoanApplications.contains(relatedLoanApplicationId)) 
                                        ? RECIEPT_API_ERROR : RECIEPT_API_SUCCESSFUL;
                    Related_Loan_Application__c objUpdateRLA = new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = status);
                    recordsToUpdate.add(objUpdateRLA);
                } else{
                    for(Id opportId : loanIdSet){
                        String status =  (receiptfailedLoanApplications != null && receiptfailedLoanApplications.contains(opportId)) 
                                            ? RECIEPT_API_ERROR : RECIEPT_API_SUCCESSFUL;
                        Opportunity objOppUpdate = new Opportunity(Id = opportId, LMS_Integration_Status__c = status);
                        recordsToUpdate.add(objOppUpdate);
                    }
                }

                if(recordsToUpdate != null && !recordsToUpdate.isEmpty()){
                    update as system recordsToUpdate;
                }

                for (IntegrationUtility utility : receiptIdUtilityInstance.values()) {
                        utility.save();
                }
            }
        }
        catch(Exception e){
            String errorMessage='';
            if(relatedLoanApplicationId != null){
                UPDATE AS SYSTEM new Related_Loan_Application__c(Id = relatedLoanApplicationId, LMS_Integration_Status__c = RECIEPT_API_ERROR);
            }
            if(e.getTypeName() == 'GenericException'){
                errorMessage = ((GenericException) e).errorCode;
            }
            else{
                errorMessage = e.getMessage();
            }
            
            System.debug('Erorr Message @@@ ' + errorMessage);
            Log.error(errorMessage, Log.SeverityType.High);
            Log.saveLogs();
        }
        
        return response;
    }
    
    /**====================================================================================
    * @author Krishna Chandra Talluri
    * @description Invocable method to ProcessIHM Receipts
    * @param List IHM Receipt
    * @return List<String>
    * ======================================================================================
    */  
    @InvocableMethod(label='Process IHM Receipts' 
                     description='We are making external callout to Process IHM Receipts' category='Notifications')
    public static List<String> processReceiptsInvocable(List<IHM_Receipt__c> receiptsRecordsList){
        String responseMessage='';
        IntegrationUtility.ResponseWrapper response;
        response =processReceipts(receiptsRecordsList);
        responseMessage= String.valueOf(response.statusCode);
        return new List<String>{responseMessage};
     }
    /**===========================================================================================
    * @description This function is part of interface being implemented not used in our scenario.
    * @author Kirshna Chandra Talluri | 18-01-2024 
    * @param recordList 
    * @return List<Object> 
    *==============================================================================================
    **/
    public List<Object> generateRequest(List<Object> recordList){
        List<Object> myObject =new List<Object>();  
        return myObject;
    }
    
    //Wrapper to store the ProcessReceiptReuest
    public class ProcessReceiptsRequestWrapper{
        public RequestHeader requestHeader;
        public String receiptId;
        public String receiptTransactionStatus;
        public String receiptPayOutMode;
        public String paymentSubMode;
        public String receiptAgainst;
        public String loanAccountNo;
        public String applicationFormNumber;
        public String productId;
        public String drawerName;
        public String transactionCurrencyCode;
        public String instrumentReferenceNumber;
        public String instrumentDate;
        public String transactionValueDate;
        public Integer receiptOrPayoutAmount;
        public String autoAllocation;
        public String receiptNo;
        public String receiptPayoutChannel;
        public String receiptPurpose;
        public String sourceAccountNumber;
        public String receiptRemarks;
        public String depositorName;
        public String allocationBreakUpDetails;
        public String depositDate;
        public String depositBankAccountNumber;
        public String payinSlipReferencNumber; 
        public String realizationDate;
        public String bounceCancelReason;
        public String bounceCancelDate;
        public Boolean processTillMaker;
        public String requestChannel;
        public String bankIdentificationType;
        public String bankIdentificationCode;
        public String bpType;
        public String businessPartnerId;
    }
    public class RequestHeader{
        public Integer tenantId;
        public UserDetail userDetail;
    }
    public class UserDetail{
        public String userCode;
        public String branchId;
    }
    
    //Wrapper to Store the ProcessReceipts Response
    public class ProcessReceiptsResponseWrapper{
        public String acknowledgement;
        public String responseCode;
        public String responseString;
        public Payload payload;
    }
    public class Payload{
        public String payinSlipReferencNumber;
        public String receiptId;
        public List<Message> messages;
    }
    public class Message{
        public String i18nCode;
        public List<String> messageArguments;
        public String type;
        public String isParent;
        public String value;
    }
    
}