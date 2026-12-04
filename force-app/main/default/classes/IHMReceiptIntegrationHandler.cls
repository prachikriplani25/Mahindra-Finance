/**
 * @description       : IHMReceiptIntegrationHandler
 * @author            : Bhavesh Sharma
 * @testclass         : IHMReceiptIntegrationHandlerTest
 * @last modified on  : 10-01-2024
 * @last modified by  : Rohit Goel
**/
public inherited sharing class IHMReceiptIntegrationHandler extends IntegrationHandler{
    
    private static boolean skipDML = false; 
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Skip DML
    * @author Bhavesh | 12-12-2023 
    **/
    public static void deferDML(){
        skipDML = true;
    }
    
	/**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method is responsible for generating request if the minimal required inputs for that interface are already added into parameter
    * This method will return request which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param recordList 
    * @return List<Object> 
    **/
    public List<Object> generateRequest(List<Object> recordList){
		return null;
    }
    /**
    * @description This interface method should be called before every auto & manual interface is initiated
    * This method dataGenerator is responsible for generating request data if the minimal required inputs for that interface are already added into parameter
    * This method will return request data which is requared for the intigration
    * @author Rohit Goel | 07-19-2023 
    * @param application 
    * @return String 
    **/
    public String dataGenerator(){
		return null;
    }

    /**
    * @description To add document to DMS
    * @author Bhavesh Sharma | 12-12-2023 
    * @param parentId Primary Applicant Id
    * @param file Blob pdf Document for the api details
    * @param documentCheckList documentchecklist instance needs to 
    *          provide with documentname, loanapplcationId/ApplicantId,document master details
    * @param comment  Remarks for the api details
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper getIHMReceipts(Id applicationId){
        IntegrationUtility.ResponseWrapper response;
        
        List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(GlobalConstants.IHM_RECEIPT_MASTER);
        if(masterList.size() > 0){
            Integration_Master__c masterRecord = masterList[0];
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();    
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(Loan__c = applicationId,
                                                                                       Integration_Master__c = masterRecord.Id,
                                                                                       Is_Latest__c = true,
                                                                                       Reference_ID__c = uuId.getValue());
            IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
            Opportunity loan = [Select Id, Application_Id__c,Environment__c From Opportunity Where Id = :applicationId WITH SYSTEM_MODE Limit 1 ];
            utilityInstance.requestInstance.endpointURL += '?applicationId=' + loan.Application_Id__c;
            utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
            if(loan.Environment__c != null){
                utilityInstance.requestInstance.headersMap.put('appName', loan.Environment__c);
            }
            // Override content type as per the form builder
            if(skipDML){
                utilityInstance.deferDML();
            }
            
            response = utilityInstance.initiateCallout();
            
            Savepoint sp = Database.setSavepoint();
            try {
                List<IHM_Receipt__c> existingReceipts = [Select Id, Receipt_Number__c From IHM_Receipt__c Where Loan__c = :applicationId WITH SYSTEM_MODE];
                Set<String> receiptNumber = new Set<String>();
                for(IHM_Receipt__c receipt : existingReceipts){
                    receiptNumber.add(receipt.Receipt_Number__c);
                }
                
                
                
                /*Below code has been written to convert the base64 content of the file to the actual PDF file and save
				* as content document link related to Integration Checklist Object
				*/
                List<Document_Checklist__c> docCheckList = new List<Document_Checklist__c>();
                if(response!=null && response.statusCode == 200 ){
                    Set<String> chargeCodes = new Set<String>();
                    List<IHMReceiptResponseWrapper.cls_allocationBreakupDetails> breakups = new List<IHMReceiptResponseWrapper.cls_allocationBreakupDetails>();
                    IHMReceiptResponseWrapper IHMRespnose = (IHMReceiptResponseWrapper) System.JSON.deserialize(response.response, IHMReceiptResponseWrapper.class);
                    if(IHMRespnose.status == 'Success' && IHMRespnose.data != null){
                        // Map to identify Bank_Branch_Master__c records based on ifsc_code__c
                        Map<String, Id> uniqueLanMap = new Map<String, Id>();
                        // Set to store unique IFSC codes from the response
                        Set<String> uniqueLAN = new Set<String>();
                        for (IHMReceiptResponseWrapper.cls_data receiptData : IHMRespnose.data) {
                            uniqueLAN.add(receiptData.loanApplicationNumber);
                        }
                        // Query for Bank_Branch_Master__c records and populate the map
                        for (Related_Loan_Application__c relatedLoanApplication : [SELECT Id, Loan_Account_Number__c FROM Related_Loan_Application__c WHERE Loan_Account_Number__c IN: uniqueLAN WITH SYSTEM_MODE]) {
                            uniqueLanMap.put(relatedLoanApplication.Loan_Account_Number__c, relatedLoanApplication.Id);
                        }
                        
                        Map<String,IHM_Receipt__c> receipts = new  Map<String,IHM_Receipt__c>();
                        for(IHMReceiptResponseWrapper.cls_data data : IHMRespnose.data){
                            for(IHMReceiptResponseWrapper.cls_receiptsDetails receiptData : data.receiptsDetails){
                                Boolean isReversal = receiptData.type != GlobalConstants.CREDIT;
                                Boolean isPrimary = false;
                                if(!uniqueLanMap.containsKey(data.loanApplicationNumber)){
                                    isPrimary = true;
                                }
                                //Give preference to reversal reciept
                                if(!receipts.containsKey(receiptData.receiptNumber) || isReversal){
                                    receipts.put(receiptData.receiptNumber,new IHM_Receipt__c(
                                        Loan__c  = applicationId,
                                        Related_Loan_Application__c = (uniqueLanMap.containsKey(data.loanApplicationNumber) ? uniqueLanMap.get(data.loanApplicationNumber) : null),
                                        Amount_in_words__c  = receiptData.amountInWords,
                                        Balance_Amount__c  = receiptData.balanceAmount,
                                        Is_Primary__c = isPrimary,
                                        Drawee_bank__c = receiptData.bankName,
                                        Drawee_Place__c = receiptData.bankBranch,
                                        Type__c = receiptData.type,
                                        IFSC_code__c = receiptData.ifscCode,
                                        Bank_Master__r = new Bank_Branch_Master__c(IFSC_Code__c = receiptData.ifscCode),
                                        Payment_Mode__c = receiptData.instrumentType,
                                        Receipt_Date__c  = DateTime.valueOf(receiptData.receiptDate.replace('T',' ')),
                                        Receipt_Number__c  = receiptData.receiptNumber,
                                        Reference_type__c = receiptData.referenceType,
                                        TC_code__c = receiptData.tcCode,
                                        Total_IHM_Amount__c  = receiptData.totalIhmAmount,
                                        Total_Receipt_Amount__c  = receiptData.totalAmount,
                                        UTR_number__c  = receiptData.instrumentNumber,
                                        Value_date__c  = DateTime.valueOf(receiptData.valueDate.replace('T',' '))
                                    ));
                                }
                                for(IHMReceiptResponseWrapper.cls_allocationBreakupDetails breakUp : receiptData.allocationBreakupDetails){
                                    chargeCodes.add(breakUp.transactionCode);
                                    breakUp.loanApplicationNumber = data.loanApplicationNumber;
                                    breakUp.transactionCode+= '-'+receiptData.receiptNumber;
                                    breakups.add(breakUp);
                                }
                            }
                            
                        }
                        
                        if(receipts.size() > 0){
                            upsert as system receipts.values() Receipt_Number__c;
                        }
                        
                        List<Loan_Charge__c> charges = [Select Id ,Loan_Charge_Master__r.Charge_Id__c, Related_Loan_Application__r.Loan_Account_Number__c, Loan__r.Loan_Account_Number__c, Loan__r.Application_Number__c,Is_Primary__c  From Loan_Charge__c 
                                                        Where Loan_Charge_Master__r.Charge_Id__c  In :chargeCodes AND Loan__c = : applicationId AND Is_Active__c =true WITH USER_MODE]; 
                        Map<String, Map<String, Id>> chargeCodeByIdMap = new Map<String, Map<String, Id>>();
                        for(Loan_Charge__c charge : charges){
                            if(charge.Is_Primary__c){
                                if(chargeCodeByIdMap.containsKey(charge.Loan__r.Loan_Account_Number__c)){
                                    chargeCodeByIdMap.get(charge.Loan__r.Loan_Account_Number__c).put(charge.Loan_Charge_Master__r.Charge_Id__c, charge.Id);
                                }
                                else{
                                    chargeCodeByIdMap.put(charge.Loan__r.Application_Number__c,new Map<String, Id>{
                                        charge.Loan_Charge_Master__r.Charge_Id__c => charge.Id
                                            });
                                }
                            }
                            else {
                                if(chargeCodeByIdMap.containsKey(charge.Related_Loan_Application__r.Loan_Account_Number__c)){
                                    chargeCodeByIdMap.get(charge.Related_Loan_Application__r.Loan_Account_Number__c).put(charge.Loan_Charge_Master__r.Charge_Id__c, charge.Id);
                                }else{
                                    chargeCodeByIdMap.put(charge.Related_Loan_Application__r.Loan_Account_Number__c,new Map<String, Id>{
                                        charge.Loan_Charge_Master__r.Charge_Id__c => charge.Id });
                                }
                            }
                        }
                        
                        Map<String,Loan_Charge_Payment__c> chargePayments= new Map<String,Loan_Charge_Payment__c>();
                        for(IHMReceiptResponseWrapper.cls_allocationBreakupDetails breakUp: breakups){
                            String code = breakUp.transactionCode;
                            List<String> splits = breakUp.transactionCode.split('-');
                            if(!receiptNumber.contains(splits[1])){
                                chargePayments.put(code,new Loan_Charge_Payment__c(
                                    IHM_Receipt__r = new IHM_Receipt__c(Receipt_Number__c = splits[1]),
                                    Loan_Charge__c = chargeCodeByIdMap.get(breakUp.loanApplicationNumber).get(splits[0]),
                                    Category__c = breakUp.transactionDescription,
                                    Amount__c = breakUp.paidAmount,
                                    Loan_Charge_Payment_Code__c = code
                                ));
                            }
                            
                        }
                        if(chargePayments.size() > 0){
                            upsert as system chargePayments.values() Loan_Charge_Payment_Code__c;
                        }
                        
                    }
                }  
            } catch (Exception e) {
                // Rollback if any DML fails
                Database.rollback(sp);
                throw e; // rethrow if you want calling method to handle
            }
        }       
        return response;
        
    }

    
    /**
    * @description used to call getIHMReceipts in flow
    * @author Neha Nagpure 06/07/2026 //MT-17101
    * @param applicationId 
    * @return List<IntegrationUtility.ResponseWrapper>
    ***/
    @InvocableMethod(label='IHM Receipt API' description='We are making external callout to IHM Receipt API' callout=true)
    public static void invokeIHMReceiptAPI(List<Id> applicationIds) {        
        IntegrationUtility.ResponseWrapper result = getIHMReceipts(applicationIds[0]);
    }
}