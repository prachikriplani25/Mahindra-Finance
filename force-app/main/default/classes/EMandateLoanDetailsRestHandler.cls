/*
** @author        Sayalee Kulkarni
** @date          24/07/2023
** @description   This class is used to get Get Loan Details for e-Mandate
** Test class : EMandateLoanDetailsRestHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      24/07/2023     UDBTEY-2163      Initial Version
** Rohit Goel            09/08/2023     UDBTEY-2163      Modified
** Abdul Hussain         10/08/2026     MT-17690          Use Penny Drop verified name as customerName when available
**
*/
public without sharing class EMandateLoanDetailsRestHandler implements IIntegrationCallback {
    /**
    * @description 
    * @author Rohit Goel | 08-10-2023 
    * @param request 
    * @param response 
    * @param callbackChecklist 
    * @return Integration_Checklist__c 
    **/
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
        List<Opportunity> currentLoanApplication; // Stores the opportunity Instance
        List<Banking_Detail__c>primaryApplicantBankingDetails; // Stores the banking details
        List<Applicant__c> currentPrimaryLoanApplicant; // Stores the applicants
        String opportunityId; // Stroes the opportunity Id
        try{
            System.debug(LoggingLevel.INFO,'@0' + request?.requestBody?.toString());
            
            Map<String, Object> eMandateRequestMap = (Map<String, Object>)JSON.deserializeUntyped(request?.requestBody?.toString());       
            
            String requestNo = eMandateRequestMap.containsKey('requestNo') ? 
                (String) eMandateRequestMap.get('requestNo') : NULL; 
            
            String callingSystem = eMandateRequestMap.containsKey('callingSystem') ? 
                (String) eMandateRequestMap.get('callingSystem') : NULL;
            
            String requestType = eMandateRequestMap.containsKey('requestType') ? 
                (String) eMandateRequestMap.get('requestType') : NULL;
            
            //RG :  Checking if all the request parameters are not null
            if(String.isBlank(requestNo) || String.isBlank(callingSystem) || String.isBlank(requestType)){
                throw new GenericException('EM400',true); 
            }
            // RG : Checking if banking detail id is not instance of id
            primaryApplicantBankingDetails = getBankingDetailInfo(requestNo); // Query Exception or JSON exception will be caught at highest level.
            
            // EM002: The request number is Invalid or incorrect
            if(primaryApplicantBankingDetails.size() == 0){
                throw new GenericException('EM002',true); 
            }
            // EM003 : The request number is already Closed or Deactivated	
            /*else if(primaryApplicantBankingDetails[0].Applicant__r.Loan__r.Repayment_Mode__c != GlobalConstants.REPAYMENT_MODE_ACH){
                throw new GenericException('EM003',true); 
            }
            else if(primaryApplicantBankingDetails[0].Applicant__r.Loan__r.Repayment_Mode__c == GlobalConstants.REPAYMENT_MODE_ACH && 
                    primaryApplicantBankingDetails[0].Mode_for_ACH_Mandate__c == GlobalConstants.SCANNED_NACH){
                throw new GenericException('EM003',true); 
            }*/
            opportunityId = primaryApplicantBankingDetails[0]?.Applicant__r?.Loan__c;
            //added this as a part of MT-3776
            if(opportunityId != null && String.isNotEmpty(opportunityId)){
                callbackChecklist.Loan__c = opportunityId;
            }
            currentLoanApplication = Utility.getLoanAppRecord(opportunityId); // Query Exception or JSON exception will be caught at highest level.
            
            // EM003: The request number is already Closed or Deactivated
            if(currentLoanApplication[0].StageName == GlobalConstants.REJECTED || 
               currentLoanApplication[0].StageName == GlobalConstants.CANCELLED ||
               currentLoanApplication[0].StageName == GlobalConstants.WITHDRAWN){
               throw new GenericException('EM003', true); 
            }
 
            Repayment_Detail__c repayment = getRepaymentDetail(opportunityId);  // Exception will be caught at outermost level.
            ResponseWrapper responseWrap = new ResponseWrapper();  
            Set<String> activeStatus = new Set<String>{GlobalConstants.ACTIVE};
                
            // EM004: (ACTIVE) The request number has active e-mandate
            responseWrap.responseCode = activeStatus.contains(primaryApplicantBankingDetails[0].Mandate_Status__c)  ? 
                                            'EM004' :  null;
            
            if(responseWrap.responseCode == null){
                responseWrap.responseCode = 'EM001';
            }
            responseWrap.requestNo = requestNo;
            responseWrap.assetName = getLoanAsset(opportunityId)?.Name;
            
            // RG : UDBTEY-3819 : Update Due Date to Repayment Detail object.
            DateTime dte = repayment?.Installment_End_Date__c ;
           
            String setInstallmentEndDate = dte?.format('dd/MM/yyyy');
          
            responseWrap.dueDate = setInstallmentEndDate; //  RG UDBTEY-3819 
            responseWrap.mobileNo = primaryApplicantBankingDetails[0].Applicant__r.Mobile_Number__c ;
            responseWrap.tenureInMonths = String.valueOf(repayment?.Tenure_in_months__c);
            // Use Penny Drop verified name (Name_as_per_Bank__c) when account verification (penny drop) succeeded and a name was returned;
            // fall back to applicant/co-applicant full name if penny drop failed or returned no name.
            String pennyDropVerifiedName = primaryApplicantBankingDetails[0].Name_as_per_Bank__c;
            String acctVerificationStatus = primaryApplicantBankingDetails[0].Account_Verification_Tool_Status__c;
            responseWrap.customerName = (acctVerificationStatus == GlobalConstants.SUCCESS && String.isNotBlank(pennyDropVerifiedName))
                ? pennyDropVerifiedName
                : primaryApplicantBankingDetails[0].Applicant__r.Applicant_Full_Name__c;
            responseWrap.bankAcountNo = primaryApplicantBankingDetails[0].Account_Number__c ;
            responseWrap.accountType =  getMetadataValue(primaryApplicantBankingDetails[0].Account_Type__c) ; 
            responseWrap.bankCode = primaryApplicantBankingDetails[0].Bank_Branch_Master__r.Bank_Code__c;
            responseWrap.branchCode = currentLoanApplication[0].Branch__r.Branch_Code__c;
            String frequency ='Frequency_'; 
            
            // Rohit Goel Added below login because picklist field contained value with '-' in it.
            if(repayment.Repayment_Frequency__c == 'Half-yearly'){
                frequency += String.join(repayment.Repayment_Frequency__c.split('-'),'_');
            }else if(repayment.Repayment_Frequency__c == 'Half Yearly'){
                frequency += String.join(repayment.Repayment_Frequency__c.split(' '),'_MIAN');
            }
            else {
                frequency += repayment.Repayment_Frequency__c;
            }
    
            responseWrap.frequencyDeduction = Integration_Mapping__mdt.getInstance(frequency)?.Target_Value__c;
            responseWrap.dueDay = String.valueOf(repayment?.Due_Day__c);
            responseWrap.mandateStartDate = repayment.First_Installment_Month__c != null ?(DateTime.newInstance(repayment?.First_Installment_Month__c, Time.newInstance(0,0,0,0)).format('dd/MM/yyyy')): null;
            responseWrap.mandateEndDate = repayment.Installment_End_Date__c != null ? (DateTime.newInstance(repayment?.Installment_End_Date__c,Time.newInstance(0,0,0,0)).format('dd/MM/yyyy')): null;
                
            responseWrap.loanInstallamentAmount = String.valueOf(currentLoanApplication[0].Sanctioned_Loan_Amount__c);
            responseWrap.category = getMetadataValue('eNach_Mandatecategory'); 
            responseWrap.untilCancel = getMetadataValue('eNach_Untilcancelled') ;
            responseWrap.debitType = getMetadataValue('eNach_Debittype'); 
            responseWrap.contractDate = currentLoanApplication[0].DateTimeCreated__c.format('dd/MM/yyyy');
            API_Response_Mapping__mdt responseMapping = API_Response_Mapping__mdt.getInstance(responseWrap.responseCode);
            responseWRap.responseDescription = responseMapping.Error_Message__c;
            response.responseBody  = Blob.valueOf(JSON.serialize(responseWRap));
            response.statusCode = Integer.valueOf(responseMapping.Http_Status_Code__c);
            System.debug(LoggingLevel.INFO,'@@@res' + responseWrap);
        }
        catch(Exception e){
            System.debug(LoggingLevel.Info,'@@@stack trace' + e.getStackTraceString());
            System.debug(LoggingLevel.Info,'@@@stack trace' + e.getMessage());
            String errorCode ;
            if(e.getTypeName() == 'GenericException'){
                GenericException ex = (GenericException)e;
                errorCode = ex.errorCode;
            }
            ResponseWrapper responseWrap = new ResponseWrapper();  
            responseWrap.responseCode = errorCode != null ? errorCode : 'EM400';
            
            API_Response_Mapping__mdt responseMapping = API_Response_Mapping__mdt.getInstance(responseWrap.responseCode);
            responseWRap.responseDescription = responseMapping.Error_Message__c;
            response.responseBody  = Blob.valueOf(JSON.serialize(responseWRap));
            response.statusCode = Integer.valueOf(responseMapping.Http_Status_Code__c);
            
            System.debug(LoggingLevel.INFO,'@@@catch' + responseWrap);
        }
        return callbackChecklist;      
    }
    /**
    * @description Method to query banking detail information
    * @author Rohit Goel | 08-10-2023 
    * @param appId 
    * @return List<Banking_Detail__c> 
    **/
    public static List<Banking_Detail__c> getBankingDetailInfo(String appId){
        return [SELECT Id, Account_Number__c, IFSC_Code__c, Mandate_Status__c, Account_Type__c, Bank_Branch_Master__r.Bank_Code__c,
                        Applicant__c, Applicant__r.Loan__c, Applicant__r.Mobile_Number__c, Applicant__r.Applicant_Full_Name__c,
                        Mode_for_ACH_Mandate__c, Applicant__r.Loan__r.Repayment_Mode__c,
                        Name_as_per_Bank__c, Account_Verification_Tool_Status__c
                FROM Banking_Detail__c 
                WHERE Applicant__r.Loan__r.Loan_Account_Number__c =:appId AND
                      Mandate_Status__c  != null AND
                      Applicant__r.Is_Repayment_Applicant__c = true WITH SYSTEM_MODE];
    }
    /**
    * @description Method to query loan asset
    * @author Rohit Goel | 08-10-2023 
    * @param loanId 
    * @return Loan_Asset__c 
    **/
    public static Loan_Asset__c getLoanAsset(Id loanId){
        return [SELECT Id,Name from Loan_Asset__c where Loan__c =: loanId  WITH SYSTEM_MODE LIMIT 1];
    }
    /**
    * @description Method to query repayment detail
    * @author Rohit Goel | 08-10-2023 
    * @param loanId 
    * @return Repayment_Detail__c 
    **/
    public static Repayment_Detail__c getRepaymentDetail(Id loanId){
        return [SELECT Id,First_Installment_Month__c,Repayment_Frequency__c, Installment_End_Date__c, Tenure_in_months__c, Due_Day__c
                    FROM Repayment_Detail__c
                    WHERE Loan_Application__c =:loanId WITH SYSTEM_MODE LIMIT 1];
    }
    /**
    * @description Created this function to return metadata value on the basis of instance value passed.
    * @author Rohit Goel | 06-08-2023 
    * @param instanceName 
    * @return String 
    **/
    private String getMetadataValue(String instanceName){
        String instance = instanceName;
        instance = instance.replaceAll('\\s+', '_');
        return App_Constants__mdt.getInstance(instance) !=null ? App_Constants__mdt.getInstance(instance)?.Value__c : null ;
    }
    /**
    ** @author        Rohit Goel
    ** @date          24/07/2023
    ** @description   This is wrapper class. Wrapper class is not required to be covered unless we have get;set; on it.
    */
    public class ResponseWrapper{
        public String responseCode;
        public String responseDescription;
        public String requestNo;
        public String assetName ;
        public String dueDate;  
        public String mobileNo;
        public String tenureInMonths;
        public String customerName;
        public String bankAcountNo;
        public String accountType;
        public String bankCode;
        public String frequencyDeduction;
        public String dueDay;
        public String mandateStartDate;
        public String mandateEndDate;
        public String loanInstallamentAmount;
        public String category;
        public String untilCancel;
        public String debitType;
        public String contractDate;
        public String branchCode; 
    }
    /**
    * @description parse method to deserialze the JSON
    * @author Rohit Goel | 08-10-2023 
    * @param json 
    * @return EMandateLoanDetailsRestHandler.ResponseWrapper 
    **/
    public static EMandateLoanDetailsRestHandler.ResponseWrapper parse(String json) {
        return (EMandateLoanDetailsRestHandler.ResponseWrapper) System.JSON.deserialize(json, EMandateLoanDetailsRestHandler.ResponseWrapper.class);
	}
}