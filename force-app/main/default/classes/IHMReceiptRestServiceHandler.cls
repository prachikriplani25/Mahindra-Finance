/**
** @author        Krishna
** @date          29/09/2025
** @description   This class is used a callback service for IHM Receipt Request
** Modification Log:
** Test class : IHMReceiptRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            29/09/2025       MT-11408       Initial Version
**
*/
public without sharing class IHMReceiptRestServiceHandler implements IIntegrationCallback {
    List<Opportunity> oppList =new List<Opportunity>();
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
        try{
            String requestBody = request.requestBody.toString();
        FOSCollectionWrapper requestWrapper =String.isNotBlank(requestBody) ?(FOSCollectionWrapper)JSON.deserialize(requestBody,FOSCollectionWrapper.class) : NULL;
        String applicationId =validateIHMrequest(requestWrapper, callbackChecklist);
        if(applicationId!= null){
           String receiptId = createIHMReceipt(requestWrapper);
        }
        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(applicationID, 'ihmreceiptcallback');     
        CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo,'Successfully processed', false);  
        response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, data).toString());
        }
        catch(Exception e){
            system.debug(e.getmessage()+e.getlineNumber());
        }
        return callbackChecklist;
    }
   /*******************************************************************************************************
   * @description Method used to validate the data received
   * @param  FOSCollectionWrapper
   * @param  Integration_Checklist__c
   * @return String
   */
    public String validateIHMrequest(FOSCollectionWrapper receiptrequest,Integration_Checklist__c callbackChecklist){
        String appId;
        if(string.isNotBlank(receiptrequest.FOSCollectionRequest.applicationId)){
           appId = receiptrequest.FOSCollectionRequest.applicationId;
        }
        else{
            throw new GenericException('ER0005', true);
        }
        oppList = utility.getLoanApplication(appId);
            if(oppList.size()==0){
                throw new GenericException('ER0058', true);
            }
        return appId;
    }
   /*******************************************************************************************************
   * @description Method used to create the IHM receipt record
   * @param  FOSCollectionWrapper
   * @return String
   */
    public String createIHMReceipt(FOSCollectionWrapper receiptrequest){
       List<IHM_Receipt__c> receiptList = new List<IHM_Receipt__c>();
       List<Loan_Charge_Payment__c> loanChargePaymentRecordList = new List<Loan_Charge_Payment__c>();
       IHM_Receipt__c receiptRecord = new IHM_Receipt__c(
                                               Loan__c  = (oppList != null && !oppList.isEmpty()) ? oppList[0].Id : null,
                                               Amount_in_words__c  = receiptrequest?.FOSCollectionRequest?.amountInWords,
                                               Balance_Amount__c  = receiptrequest?.FOSCollectionRequest?.balanceAmount,
                                               Type__c = receiptrequest?.FOSCollectionRequest?.type,
                                               IFSC_code__c = receiptrequest?.FOSCollectionRequest?.ifscCode,
           									   Bank_Master__c = getBankMaster(receiptrequest.FOSCollectionRequest.ifscCode)[0].id,
                                               Payment_Mode__c = receiptrequest?.FOSCollectionRequest?.instrumentType,
                                               Receipt_Date__c  = (receiptrequest?.FOSCollectionRequest?.receiptDate != null
                                                                            ? DateTime.valueOf(receiptrequest.FOSCollectionRequest.receiptDate.replace('T', ' '))
                                                                            : null
                                                                    ),
                                               Receipt_Number__c  = receiptrequest?.FOSCollectionRequest?.receiptNumber,
                                               Reference_type__c = receiptrequest?.FOSCollectionRequest?.referenceType,
                                               TC_code__c = receiptrequest?.FOSCollectionRequest?.tcCode,
                                               //Total_IHM_Amount__c  = receiptData.totalIhmAmount,
                                               Total_Receipt_Amount__c  = receiptrequest?.FOSCollectionRequest?.totalAmount,
                                               UTR_number__c  = receiptrequest?.FOSCollectionRequest?.instrumentNumber,
                                               Value_date__c  = (receiptrequest?.FOSCollectionRequest?.valueDate != null
                                                                        ? DateTime.valueOf(receiptrequest.FOSCollectionRequest.valueDate.replace('T', ' '))
                                                                        : null
                                                                )
                                           );
       upsert as system receiptRecord Receipt_Number__c;
        if(!receiptrequest.FOSCollectionRequest.allocationBreakupDetails.isEmpty()){
           loanChargePaymentRecordList = processLoanChargepayments(receiptrequest,receiptRecord.Id);
            system.debug('loanChargePaymentRecordList'+loanChargePaymentRecordList);
        }
        if(!loanChargePaymentRecordList.isEmpty()){
            upsert as system loanChargePaymentRecordList Loan_Charge_Payment_Code__c ;
        }
       return receiptRecord.Id; 
    }
   /*******************************************************************************************************
   * @description Method used to Process Loan Charge payemnt records
   * @param  FOSCollectionWrapper
   * @param  receiptId
   * @return List<Loan_Charge_Payment__c>
   */
    public List<Loan_Charge_Payment__c> processLoanChargepayments(FOSCollectionWrapper receiptrequest, String receiptId){
        List<Loan_Charge_Payment__c> loanChargePaymentList = new List<Loan_Charge_Payment__c>();
        Loan_Charge_Payment__c loanChargePaymentRec = new Loan_Charge_Payment__c();
        Set<String> chargeList = new Set<String>();
        for(AllocationBreakupDetails breakUp : receiptrequest.FOSCollectionRequest.allocationBreakupDetails){
            chargeList.add(String.valueOf(breakUp.transactionCode));
        }
        List<Loan_Charge__c> charges = [Select Id ,Loan_Charge_Master__r.Charge_Id__c  From Loan_Charge__c 
                                                        Where Loan_Charge_Master__r.Charge_Id__c  In :chargeList AND Loan__c = : oppList[0].Id AND Is_Active__c =true WITH SYSTEM_MODE];
        Map<String, Id> chargeCodeById = new Map<String, Id>();
                        for(Loan_Charge__c charge : charges){
                            chargeCodeById.put(charge.Loan_Charge_Master__r.Charge_Id__c, charge.Id);
                        }
        for(AllocationBreakupDetails breakUpRec : receiptrequest.FOSCollectionRequest.allocationBreakupDetails){
            loanChargePaymentRec.Category__c = breakUpRec.transactionDescription;
            loanChargePaymentRec.Amount__c = breakUpRec.paidAmount;
            loanChargePaymentRec.IHM_Receipt__c = receiptId;
            loanChargePaymentRec.Loan_Charge__c = chargeCodeById.get(String.valueof(breakUpRec.transactionCode));
            loanChargePaymentRec.Loan_Charge_Payment_Code__c = breakUpRec.transactionCode+'-'+receiptrequest.FOSCollectionRequest.receiptNumber;
            if(chargeCodeById.get(String.valueof(breakUpRec.transactionCode))!= null){
                loanChargePaymentList.add(loanChargePaymentRec);
            }
        }
        return loanChargePaymentList;
    }
   /*******************************************************************************************************
   * @description Method used to fetch the bank master records
   * @param  ifscCode
   * @return List<Bank_Branch_Master__c>
   */
    public List<Bank_Branch_Master__c> getBankMaster(String ifscCode){
        List<Bank_Branch_Master__c> bankMasterList =[SELECT Id, ifsc_code__c FROM Bank_Branch_Master__c  Where ifsc_code__c != null 
                                                     AND ifsc_code__c =:ifscCode WITH SYSTEM_MODE ];
        return bankMasterList;
    }
    public class FOSCollectionWrapper{
        public FOSCollectionRequest FOSCollectionRequest;
    }
     /**
     * @description Main FOS Collection Request class
     */
    public class FOSCollectionRequest {
        public String applicationId;
        public String instrumentType;
        public DateTime instrumentDate;
        public String instrumentNumber;
        public Decimal totalAmount;
        public List<AllocationBreakupDetails> allocationBreakupDetails;
        public String receiptNumber;
        public String receiptDate;
        public String voucherNumber;
        public String type;
        public String ifscCode;
        public String referenceType;
        public String tcCode;
        public String valueDate;
        public DateTime pisDate;
        public String pisNumber;
        public String amountInWords;
        public Decimal balanceAmount;
        public DateTime cancellationDateTime;
    }
     public class AllocationBreakupDetails {
        public String applicationId;
        public Integer transactionCode;
        public String transactionDescription;
        public Decimal paidAmount;
    }
    /**
     * @description Parse JSON string into FOSCollectionWrapper
     * @param jsonString The JSON string to parse
     * @return FOSCollectionWrapper instance
     */
    public static FOSCollectionWrapper parse(String jsonString) {
        return (FOSCollectionWrapper) JSON.deserialize(jsonString, FOSCollectionWrapper.class);
    }
}