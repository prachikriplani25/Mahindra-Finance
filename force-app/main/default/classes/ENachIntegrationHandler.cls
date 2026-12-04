/**
 * @description       : The handler class to request enach
 * @author            : Pragya Awasthi 
 * @group             : 
 * @last modified on  : 05-22-2023
 * @last modified by  : Pragya Awasthi 
**/

public inherited sharing class ENachIntegrationHandler extends IntegrationHandler{
    
    // Rohit Goel : Moved all the variables at class
    Banking_Detail__c  bankingDetails; 
    Repayment_Detail__c  repaymentDetail;
    Applicant__c applicantRec;
    Loan_Asset__c loanAsset;
    String refereceNumber;
    private static String aadharNum; // Renamed aadhar_no to aadharNum
 
   
    /**
    * @description In the method implementation, this list can be typecasted to any inner class list or sObject list 
    This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @author Rohit Goel | 07-21-2023 
    * @param recordList 
    * @return List<Object> 
    **/

    public List<Object> generateRequest(List<Object> recordList){
        if (recordList.isEmpty()) {
            return null;
        } else {
            // Rohit Goel : Added all the required objects.
            for (Object objParam : recordList) {
                if (objParam instanceof Banking_Detail__c ) {
                    bankingDetails = (Banking_Detail__c ) objParam;
                }
                else if (objParam instanceof Repayment_Detail__c) {
                    repaymentDetail = (Repayment_Detail__c) objParam;
                }
                else if (objParam instanceof Applicant__c) {
                    applicantRec = (Applicant__c) objParam;
                }
                else if(objParam instanceOf Loan_Asset__c){
                    loanAsset = (Loan_Asset__c) objParam;
                }
                else if(objParam instanceOf String){
                    refereceNumber = (String)objParam;
                }
            }
        }
        return new List<String>{
            //dataGenerator(bankingDetails, repaymentDetail, applicantRec,refereceNumber)
            // Rohit Goel : Removed the parameterized function call.
            dataGenerator()
        };
    }
    
 
    /**
    * @description This method generated request body
    * @author Rohit Goel | 07-21-2023 
    * @return String 
    **/
    public String dataGenerator(){
        
        // Added safe navigation operator everywhere to avoid null pointer exception.
        JSONGenerator jsonObj = JSON.createGenerator(true);
        
        jsonObj.writeStartObject();
        
        // Rohit Goel : Added the same reference number ie being passed in the integration checklist record.
        jsonObj.writeStringField('trxnno', refereceNumber);
        
        // enach-Amount will come from RepaymentDetail >> Installment_Final_EMI__c field
       // jsonObj.writeStringField('enach_amount', App_Constants__mdt.getInstance('eNach_Amount').Value__c);
       jsonObj.writeStringField('enach_amount', String.valueOf(applicantRec.Loan__r.Offer_EMI__c));
        
        String frequency ='Frequency_'; 
        // Rohit Goel Added below login because picklist field contained value with '-' in it.
        if(repaymentDetail.Repayment_Frequency__c == 'Half-yearly'){
            frequency += String.join(repaymentDetail.Repayment_Frequency__c.split('-'),'_');
        }else if(repaymentDetail.Repayment_Frequency__c == 'Half Yearly'){
            frequency += String.join(repaymentDetail.Repayment_Frequency__c.split(' '),'_MIAN');
        }
        else {
            frequency += repaymentDetail.Repayment_Frequency__c;
        }

        jsonObj.writeStringField('frequencydeduction', Integration_Mapping__mdt.getInstance(frequency)?.Target_Value__c);
        DateTime dt = repaymentDetail.First_Installment_Month__c ; 
        String setInstallmentStartDate = dt.format('ddMMyyyy');
        jsonObj.writeStringField('mandatestartdate', setInstallmentStartDate);
        
        DateTime dte = repaymentDetail.Installment_End_Date__c ;
        String setInstallmentEndDate = dte.format('ddMMyyyy');
        jsonObj.writeStringField('mandateenddate', setInstallmentEndDate); 
        //jsonObj.writeStringField('enach_payment', App_Constants__mdt.getInstance('eNach_Payment')?.Value__c);
              jsonObj.writeStringField('enach_amount', String.valueOf(applicantRec.Loan__r.Offer_EMI__c));
       
        jsonObj.writeStringField('product_name', loanAsset.Name); 
        jsonObj.writeStringField('debittype', App_Constants__mdt.getInstance('eNach_Debittype')?.Value__c);
        jsonObj.writeStringField('bankcode', bankingDetails.Bank_Branch_Master__r.Bank_Code__c);
        jsonObj.writeStringField('payername', applicantRec.Applicant_Full_Name__c); 
        jsonObj.writeStringField('accountnumber', bankingDetails.Account_Number__c); 
        
        jsonObj.writeStringField('ifsc', bankingDetails.IFSC_Code__c);
        jsonObj.writeStringField('merchantid', App_Constants__mdt.getInstance('eNach_MerchantId')?.Value__c);
        jsonObj.writeStringField('subbillerid', App_Constants__mdt.getInstance('eNach_SubbillerId')?.Value__c);
        // Use Penny Drop verified name (Name_as_per_Bank__c) when account verification (penny drop) succeeded and a name was returned;
        // fall back to the manually entered account holder name if penny drop failed or returned no name.
        String accountHolderName = (bankingDetails.Account_Verification_Tool_Status__c == GlobalConstants.SUCCESS && String.isNotBlank(bankingDetails.Name_as_per_Bank__c))
                                    ? bankingDetails.Name_as_per_Bank__c
                                    : bankingDetails.Account_Holders_Name__c;
        jsonObj.writeStringField('accountholdername', accountHolderName);
        jsonObj.writeStringField('untilcancelled', App_Constants__mdt.getInstance('eNach_Untilcancelled')?.Value__c);
        jsonObj.writeStringField('authenticationmode', bankingDetails.ENach_Authentication_Mode__c);
        
        // Rohit Goel : Added below logic to define account type, picklist values at object level are different than accepted values.
        String accountType = bankingDetails.Account_Type__c == 'Savings' ? 'eNach_Savings_Account' : 'eNach_Current_Account';
        jsonObj.writeStringField('accounttype', App_Constants__mdt.getInstance(accountType)?.Value__c);
        jsonObj.writeStringField('mobileno', applicantRec.Mobile_Number__c); 
        
        if(applicantRec.Email_Id__c != NULL){
            jsonObj.writeStringField('emailid', applicantRec.Email_Id__c);
        }
        jsonObj.writeStringField('responseurl', App_Constants__mdt.getInstance('eNach_Responseurl')?.Value__c);
        // Rohit Goel : Added redirect url parameter.
        jsonObj.writeStringField('redirecturl', App_Constants__mdt.getInstance('eNach_RedirectURL')?.Value__c);
        jsonObj.writeStringField('mandatecategory', App_Constants__mdt.getInstance('eNach_Mandatecategory')?.Value__c);
        jsonObj.writeStringField('shorturl', App_Constants__mdt.getInstance('eNach_ShortURL')?.Value__c);
        jsonObj.writeStringField('sendsms', App_Constants__mdt.getInstance('eNach_SendSMS')?.Value__c);
        if(bankingDetails.ENach_Authentication_Mode__c == GlobalConstants.ENACH_MODE_AADHAAR && String.isNotBlank(aadharNum)){
            jsonObj.writeStringField('aadharNo', aadharNum);  
        } 
        jsonObj.writeEndObject();
        return jsonObj.getAsString();
    }
    
  
    /**
    * @description This method performs the api call
    * @author Rohit Goel | 07-21-2023 
    * @param applicantId 
    * @param bankingDetailId 
    * @param aadharNo 
    * @return IntegrationUtility.ResponseWrapper 
    **/
    public static IntegrationUtility.ResponseWrapper geteNachRequest(Id applicantId, Id bankingDetailId, String aadharNo){
        aadharNum = aadharNo;
        IntegrationUtility.ResponseWrapper response;
        String reqBody;
        List<Applicant__c> applicantList = ApplicantService.getApplicants(new Set<Id>{applicantId});
        Repayment_Detail__c repaymentDetail ;
        Loan_Asset__c loanAsset;
        String refereceNumber;
        Banking_Detail__c bankDetail;
        if(applicantList.size() > 0){
            Applicant__c applicant = applicantList[0];
            List<Integration_Master__c> masterList = IntegrationService.getIntegrationMasterWithChecklist(applicant.Id, null, GlobalConstants.ENACH_INTEGRATION_MASTER);
            
            // Rohit Goel : Added loan id in a string so it can be accessed at multiple places.
            String loanId = applicant.Loan__c;
            
            // Rohit Goel : Added all the queries in side Strip inaccessible to check CRUD and FLS.
           List<Banking_Detail__c> bankDetailList = [SELECT Id, ENach_Authentication_Mode__c, Applicant__c, 
                                                             Bank_Branch_Master__r.Bank_Code__c, Account_Number__c,
                                                             IFSC_Code__c,Banking_Detail_Id__c, Account_Holders_Name__c,
                                                             Account_Type__c, Name_as_per_Bank__c, Account_Verification_Tool_Status__c
                                                     FROM Banking_Detail__c 
                                                     WHERE ID =: bankingDetailId AND 
                                                     	Mode_for_ACH_Mandate__c = 'E-NACH'
                                                     WITH SYSTEM_MODE];
            
            List<Repayment_Detail__c> repaymentList =  [SELECT ID,Repayment_Frequency__c, First_Installment_Month__c,
                                                        		Installment_End_Date__c 
                                                        FROM Repayment_Detail__c 
                                                        WHERE Loan_Application__c = : loanId 
                                                        WITH SYSTEM_MODE
                                                        LIMIT 1];
            
            List<Loan_Asset__c> loanAssetList = [SELECT ID, Name 
                                                 FROM Loan_Asset__c 
                                                 where Loan__c = :loanId 
                                                 WITH SYSTEM_MODE
                                                 LIMIT 1];
            if(repaymentList.isEmpty()){
                throw new GenericException('ER0020', true);          
            }
            
            if(bankDetailList.isEmpty()){
                throw new GenericException('ER0023', true);          
            }
            if(loanAssetList.isEmpty()){
                throw new GenericException('ER0026', true);          
            }
            
            repaymentDetail = repaymentList[0];
            if(repaymentDetail.First_Installment_Month__c == null || repaymentDetail.First_Installment_Month__c <= System.today()){
                throw new GenericException('ER0025', true);      
            }
             if(repaymentDetail.Installment_End_Date__c == null || repaymentDetail.Installment_End_Date__c < repaymentDetail.First_Installment_Month__c ){
                throw new GenericException('ER0043', true);      
            }
            loanAsset = loanAssetList[0];
            bankDetail = bankDetailList[0];
            if(bankDetail.ENach_Authentication_Mode__c == GlobalConstants.ENACH_MODE_AADHAAR && String.isBlank(aadharNum)){
                throw new GenericException('ER0032', true);
            } 
            if(applicant.Loan__r.Offer_EMI__c == null || applicant.Loan__r.Offer_EMI__c <= 0){
                throw new GenericException('ER0049', true);
            }
            if(masterList.size() > 0){
                Integration_Master__c masterRecord = masterList[0];
                Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                                                                        masterRecord.Integration_Checklists__r[0]: 
                                                                    	null;
                // Unique Reference Id to be passed in the request
                Uuid uuId = new Uuid();    
                
                // Rohit Goel  : Added reference number string so same UUID can be used in integration checklist and as a unique value in request.
                refereceNumber = uuId.getValue();
                Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c( Applicant__c = applicant.Id,
                                                                                           Loan__c = applicant.Loan__c,
                                                                                           Banking_Detail__c = bankDetail.Id,
                                                                                           Integration_Master__c = masterRecord.Id,
                                                                                           Is_Latest__c = true,
                                                                                           Reference_ID__c = refereceNumber);
                IntegrationUtility utilityInstance = new IntegrationUtility(masterRecord);
                ENachIntegrationHandler handler = new ENachIntegrationHandler();
                utilityInstance.requestInstance.request = (String)handler.generateRequest(new List<Object>{bankDetail,
                    																					   repaymentDetail,
                    																					   loanAsset,
                    																					   applicant,
                    																					   refereceNumber}).get(0); 
                utilityInstance.requestInstance.checklistRecord = newCheckListRecord;
                response = utilityInstance.initiateCallout();
                
                // Rohit Goel : Added CRUD check
                if(existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()){
                    update as system new Integration_checklist__c( Id = existingCheckListRecord.Id, Is_Latest__c = false);
                }
                Map<String, Object> jsonObj = (Map<String, Object>)JSON.deserializeUntyped(response.response);
                newCheckListRecord.Identifier_Number__c = (String)jsonObj.get('ref_no');
                
            	update as system newCheckListRecord;
                
                update as system new Banking_Detail__c( Id = bankDetail.Id, Mandate_Status__c = GlobalConstants.REQUESTED);
                
            }
        }
        return response;
    }  
}