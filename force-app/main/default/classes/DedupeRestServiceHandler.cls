/**
** @author        Krishna
** @date          17/11/2023
** @description   This class is used a callback service for DeDupeRequest
** Modification Log:
** Test class : DedupeRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer                           Date            Story          Description
** --------------------------------------------------------------------------------------------
** Krishna Chandra Talluri            17/11/2023        UDBTEY-4150           Initial Version
**
*/

public without sharing  class DedupeRestServiceHandler implements IIntegrationCallback{
    
    public static final String NEW_CUSTOMER = 'New';
    public static final String EXISTING_CUSTOMER = 'Existing';
    
    
    /*******************************************************************************************************
   * @description Returns Integration_Checklist__c
   * @param  request
   * @param  response
   * @param  callbackChecklist 
   * @return Integration_Checklist__c
   */
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response, Integration_Checklist__c callbackChecklist){
        String requestBody = request.requestBody.toString();
        String applicationID = processDedupeResponse(requestBody, callbackChecklist);
        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(applicationID, 'deduperesult');     
        CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo,'Successfully processed', false);  
        response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, data).toString());
        return callbackChecklist;
    }
    //Processing the DeDupeResponse and Creating DedupeRequest and DedupeContract records
    public static string processDedupeResponse(String deDupeResponse, Integration_Checklist__c callbackChecklist){
        if(deDupeResponse.contains('PeakDPDintenureofActiveLoan')){
            deDupeResponse = deDupeResponse.replaceAll('PeakDPDintenureofActiveLoan','PeakDPDintenureofActiveLoan1');
        }
        if(deDupeResponse.contains('PeakDPDintenureofactiveloan')){
            deDupeResponse = deDupeResponse.replaceAll('PeakDPDintenureofactiveloan','PeakDPDintenureofActiveLoan2');
        }
        responseWrapper responseData = String.isNotBlank(deDupeResponse) ?(responseWrapper)JSON.deserialize(deDupeResponse,responseWrapper.class) : NULL;
        Savepoint sp = Database.setSavepoint();
        try{
            
            if(responseData != NULL && String.isBlank(responseData.applicationId)){
                 throw new GenericException('ER0005', true);
            }
            List<Opportunity> oppList = utility.getLoanApplication(responseData.applicationId);
            if(responseData != NULL &&  oppList.size()==0){
                throw new GenericException('ER0058', true);
            }
            if(callbackChecklist != null){
            	callbackChecklist.Loan__c = oppList[0].Id;
            }
            set<String> applicantExtrId =new Set<String>();
            List<Dedupe_Match_Result__c> deDupeRecordToInsert =new List<Dedupe_Match_Result__c>();
            Set<Applicant__c> applicantsToBeUpdated =new Set<Applicant__c>();
            List<Applicant__c> finalList;
            List<ExposureResponse> custExposureResponse = new List<ExposureResponse>();
            List<String> clusterIdList =new List<String>();
            List<Dedupe_Contract_Detail__c> deDupeContractToInsert =new List<Dedupe_Contract_Detail__c>();
            Map<String, Dedupe_Contract_Detail__c> deDupeContractToInsertMap = new Map<String, Dedupe_Contract_Detail__c>();
            Set<String> applicantIds = new Set<String>();
            if(responseData != NULL){
                for(ApplicantData dataRec :responseData.data){
                    if(String.isBlank(dataRec.applicantId)){
                        throw new GenericException('ER0057 ', true);
                    }
                    applicantExtrId.add(dataRec.applicantId);
                }
                Map<String,Applicant__c> applicantRecMap = utility.getApplicantIdMap(applicantExtrId);
                Map<String,List<Dedupe_Match_Result__c>> applicantDedupeRecMap = Utility.getDedupeMatchResultsOfApplicant(applicantExtrId);
                if(applicantRecMap.size()!=applicantExtrId.size()){
                    throw new GenericException('ER0057', true);
                }
                for(ApplicantData dataRec :responseData.data){
                    List<CustomerMatchResponse> custMatchResponse = dataRec.dedupeResponse.Response.CustomerMatchResponse;
                    StatusInfo dedupeStatusInfo = dataRec.dedupeResponse.Response.StatusInfo;
                    Map<String, CustomerMatchResponse> ucicToCustomerMatchMap = new Map<String, CustomerMatchResponse>();
         
                    custExposureResponse = dataRec.exposureResponse;

                    if(custMatchResponse != NULL && custMatchResponse.size()>0){
                        List<Dedupe_Match_Result__c> dedupeMatchResults = applicantDedupeRecMap.get(dataRec.applicantId);
                        if(dedupeMatchResults != NULL && !dedupeMatchResults.isEmpty()){
                            if(GlobalConstants.TO_DELETE){
                                delete dedupeMatchResults;
                            }else{ 
                                for(Dedupe_Match_Result__c dedupeRec : dedupeMatchResults){
                                    dedupeRec.Is_Active__c = FALSE;
                                    deDupeRecordToInsert.add(dedupeRec);
                                } 
                            }
                        }
                        for(CustomerMatchResponse custMatchResponseRec :custMatchResponse){
                            Dedupe_Match_Result__c deDupeRec =new Dedupe_Match_Result__c();
                            deDupeRec.Is_Active__c = TRUE;
                            if(custMatchResponseRec.Demographics != NULL){
                                if(String.isNotBlank(custMatchResponseRec.Demographics.UCIC) &&
                                   !ucicToCustomerMatchMap.containsKey(custMatchResponseRec.Demographics.UCIC)){
                                    ucicToCustomerMatchMap.put(custMatchResponseRec.Demographics.UCIC, custMatchResponseRec);
                                }
                                deDupeRec.Dedupe_Flag__c = custMatchResponseRec.Demographics.DedupeFlag;
                                if(applicantRecMap != NULL && applicantRecMap.get(dataRec.applicantId) != NULL){
                                    deDupeRec.Applicant__c = applicantRecMap.get(dataRec.applicantId).Id;
                                }
                                deDupeRec.CIF_Cluster_ID__c = custMatchResponseRec.Demographics.UCIC;
                                deDupeRec.ModuleCode__c = custMatchResponseRec.Demographics.ModuleCode;
                                deDupeRec.Entity_type__c = custMatchResponseRec.Demographics.EntityType;
                                deDupeRec.Entity_Code__c = custMatchResponseRec.Demographics.EntityCode;
                                deDupeRec.Name = (custMatchResponseRec.Demographics.Name != null && custMatchResponseRec.Demographics.Name.length() > 20) ? custMatchResponseRec.Demographics.Name.substring(0,20) : custMatchResponseRec.Demographics.Name;
                                deDupeRec.Customer_Name__c = custMatchResponseRec.Demographics.Name;
                                deDupeRec.DOB__c = String.isNotBlank(custMatchResponseRec.Demographics.Dob) ? Date.valueof(custMatchResponseRec.Demographics.Dob) : NULL;
                                deDupeRec.PAN__c = custMatchResponseRec.Demographics.PanNo;
                                deDupeRec.Father_s_Name__c = custMatchResponseRec.Demographics.FatherName;
                                deDupeRec.Passport_Number__c = custMatchResponseRec.Demographics.PassportNo;
                                deDupeRec.Bank_Account_No__c = custMatchResponseRec.Demographics.BankAccountNo;
                                deDupeRec.Match_Type__c = custMatchResponseRec.Demographics.MatchReason;
                                deDupeRec.Aadhar__c = custMatchResponseRec.Demographics.Uid;
                                deDupeRec.AcceptanceOrRejectionRemarks__c = custMatchResponseRec.Demographics.AcceptanceOrRejectionRemarks;
                                deDupeRec.AcceptanceStatus__c = custMatchResponseRec.Demographics.AcceptanceStatus;
                                deDupeRec.ApplicationId__c = custMatchResponseRec.Demographics.ApplicationId;
                                deDupeRec.Voter_Id__c = custMatchResponseRec.Demographics.VoterId; 
                            }
                            if(dedupeStatusInfo != NULL){
                                if(String.isNotBlank(dedupeStatusInfo.PhoneDistinctUcicCount)){
                                    deDupeRec.Phone_Distinct_Ucic_Count__c = Decimal.valueOf(dedupeStatusInfo.PhoneDistinctUcicCount);
                                }
                                if(dedupeStatusInfo.PhoneDistinctUcics != NULL && !dedupeStatusInfo.PhoneDistinctUcics.isEmpty()){
                                    deDupeRec.Phone_Distinct_Ucics__c = JSON.serialize(dedupeStatusInfo.PhoneDistinctUcics);
                                }
                            }
                            if(custMatchResponseRec.ACE != NULL){
                                deDupeRec.Address__c = JSON.Serialize(custMatchResponseRec.ACE);
                            }
                            
                            if(applicantRecMap != NULL && applicantRecMap.get(dataRec.applicantId) != NULL){
                                String beSelectedUcic = applicantRecMap.get(dataRec.applicantId).BE_Selected_UCIC__c;
                                if(beSelectedUcic != NULL && beSelectedUcic.contains(deDupeRec.Entity_Code__c)){
                                    deDupeRec.Is_Selected__c = TRUE;
                                }else{
                                    deDupeRec.Is_Selected__c = FALSE;
                                }
                                if(dedupeStatusInfo != NULL){
                                    Applicant__c currentApplicant = applicantRecMap.get(dataRec.applicantId);
                                    currentApplicant.Existing_or_New_Customer__c  = NEW_CUSTOMER;
                                    currentApplicant.Hexadecimal_Request_Id__c = dedupeStatusInfo.HexadecimalRequestId;
                                    currentApplicant.Posidex_Request_Id__c = dedupeStatusInfo.RequestId;
                                    currentApplicant.Posidex_Customer_Unique_Id__c = dedupeStatusInfo.CompanyCode+'_'+dedupeStatusInfo.ModuleCode+'_'+dedupeStatusInfo.EntityType.replaceAll('-','')+'_'+dedupeStatusInfo.EntityCode;
                                    applicantsToBeUpdated.add(currentApplicant);
                                }
                            }
                            deDupeRecordToInsert.add(deDupeRec);
                            
                        }
                        finalList = new List<Applicant__c>(applicantsToBeUpdated);
                    }
                    
                    if(custExposureResponse != NULL && !custExposureResponse.isEmpty()){
                        for(ExposureResponse expResponse : custExposureResponse){
                            if(applicantRecMap != NULL && applicantRecMap.get(dataRec.applicantId) != NULL){
                                Applicant__c applicant = applicantRecMap.get(dataRec.applicantId);
                            
                                List<TradelineLevelFields> tradeLineLevelFields = expResponse.tradeline_level_fields;
                                if(tradeLineLevelFields != NULL && !tradeLineLevelFields.isEmpty()){
                                    
                                    for(TradelineLevelFields tradeLineFields: tradeLineLevelFields){
                                        String extId = applicant.Applicant_Id__c + '-'+tradeLineFields.contract_number;
                                        Dedupe_Contract_Detail__c deDupeContractRec =new Dedupe_Contract_Detail__c();
                                        deDupeContractRec.Applicant__c = applicant.Id;
                                        deDupeContractRec.Max_Age__c = String.isnotBlank(expResponse.peak_dpd_in_tenure_of_the_active_loan_all_time) ? Decimal.valueOf(expResponse.peak_dpd_in_tenure_of_the_active_loan_all_time) : NULL;
                                        deDupeContractRec.Contract_UCIC__c = expResponse.cluster_id;
                                
                                        deDupeContractRec.Name = tradeLineFields.contract_number;
                                        deDupeContractRec.Entity_Type__c = tradeLineFields.entity_type.toLowerCase();
                                        if(applicantRecMap != NULL && applicantRecMap.get(dataRec.applicantId) != NULL){
                                            deDupeContractRec.Customer_Name__c  = applicantRecMap.get(dataRec.applicantId).Applicant_Full_Name__c;
                                        }
                                        deDupeContractRec.Loan_Application__c = callbackChecklist.Loan__c;
                                        deDupeContractRec.Agreement_Date__c  = !String.isBlank(tradeLineFields.agreement_date)?Date.valueof(tradeLineFields.agreement_date):NULL;
                                        deDupeContractRec.NPA__c  = tradeLineFields.npa;
                                        deDupeContractRec.Ageing__c =String.isnotBlank(tradeLineFields.ageing) ?Integer.valueOf(tradeLineFields.ageing): null;
                                        deDupeContractRec.Total_Receivable__c  =String.isnotBlank(tradeLineFields.total_receivable) ?Decimal.valueOf(tradeLineFields.total_receivable): NULL;
                                        deDupeContractRec.Outstanding_Amount__c =String.isnotBlank(tradeLineFields.outstanding_amount) ?Decimal.valueOf(tradeLineFields.outstanding_amount): NULL;
                                        deDupeContractRec.Branch__c   = tradeLineFields.branch;
                                        deDupeContractRec.State__c = String.isNotBlank(tradeLineFields.state) ? tradeLineFields.state.trim() : null;
                                        deDupeContractRec.Region__c = tradeLineFields.region_name;
                                        deDupeContractRec.Contract_Status__c = tradeLineFields.contract_status;
                                        deDupeContractRec.Tenure__c = String.isnotBlank(tradeLineFields.tenure) ? Integer.valueOf(tradeLineFields.tenure): null;
                                        deDupeContractRec.Finance_Charge__c =String.isnotBlank(tradeLineFields.fin_charge) ? Double.valueOf(tradeLineFields.fin_charge): null;
                                        deDupeContractRec.Asset_Description__c =tradeLineFields.assdes;
                                        deDupeContractRec.Finance_Amount__c = String.isnotBlank(tradeLineFields.fin_amount)?  Double.valueof(tradeLineFields.fin_amount): null;
                                        deDupeContractRec.Marketing_Executive__c = tradeLineFields.marketing_executive;
                                        deDupeContractRec.Sourcing_Employee_Name__c = tradeLineFields.marketing_executive;
                                        CustomerMatchResponse matchedCustomerMatchResponse = ucicToCustomerMatchMap.get(expResponse.cluster_id);
                                        if(matchedCustomerMatchResponse != NULL && matchedCustomerMatchResponse.Demographics != NULL){
                                            deDupeContractRec.Masked_Aadhaar_Details__c = matchedCustomerMatchResponse.Demographics.Uid;
                                            deDupeContractRec.PAN__c = matchedCustomerMatchResponse.Demographics.PanNo;
                                        }
                                        if(matchedCustomerMatchResponse != NULL &&
                                           matchedCustomerMatchResponse.ACE != NULL &&
                                           !matchedCustomerMatchResponse.ACE.isEmpty() &&
                                           matchedCustomerMatchResponse.ACE[0] != NULL){
                                            ACE firstACERecord = matchedCustomerMatchResponse.ACE[0];
                                            List<String> currentAddressParts = new List<String>();
                                            //if(String.isNotBlank(firstACERecord.AddressType)) currentAddressParts.add(firstACERecord.AddressType);
                                            if(String.isNotBlank(firstACERecord.Address)) currentAddressParts.add(firstACERecord.Address);
                                            if(String.isNotBlank(firstACERecord.City)) currentAddressParts.add(firstACERecord.City);
                                            if(String.isNotBlank(firstACERecord.State)) currentAddressParts.add(firstACERecord.State);
                                            if(String.isNotBlank(firstACERecord.Pincode)) currentAddressParts.add(firstACERecord.Pincode);
                                            if(String.isNotBlank(firstACERecord.District)) currentAddressParts.add(firstACERecord.District);
                                            if(String.isNotBlank(firstACERecord.Taluka)) currentAddressParts.add(firstACERecord.Taluka);
                                            if(String.isNotBlank(firstACERecord.Phone)) currentAddressParts.add(firstACERecord.Phone);
                                            if(String.isNotBlank(firstACERecord.Email)) currentAddressParts.add(firstACERecord.Email);
                                            if(!currentAddressParts.isEmpty()){
                                                deDupeContractRec.CurrentAddress__c = String.join(currentAddressParts, ',');
                                            }
                                        }
                                        deDupeContractRec.RC_Number__c = tradeLineFields.rc_number;
                                        deDupeContractRec.Vertical__c = tradeLineFields.vertical;
                                        deDupeContractRec.Loan_Type__c = tradeLineFields.loan_type;
                                        deDupeContractRec.EMI_Rs__c = String.isnotBlank(tradeLineFields.installment_amount)?Double.valueOf(tradeLineFields.installment_amount): null;
                                        deDupeContractRec.Peak_Delay__c = tradeLineFields.peak_delay;
                                        deDupeContractRec.Peak_Delay_Month__c = tradeLineFields.peak_delay_month;
                                        deDupeContractRec.POS_Principle_o_s__c = String.isnotBlank(tradeLineFields.principal_future_outstanding)?Double.valueOf(tradeLineFields.principal_future_outstanding): null;
                                        deDupeContractRec.Paid_Count_of_EMI_Paid__c = String.isnotBlank(tradeLineFields.no_of_instl)?Integer.valueOf(tradeLineFields.no_of_instl): null;
                                        deDupeContractRec.Average_Delay__c = tradeLineFields.average_delay_all_time;
                                        deDupeContractRec.Frequeny__c = String.isnotBlank(tradeLineFields.repayment_frequency)?tradeLineFields.repayment_frequency: null;
                                        deDupeContractRec.Last_Date__c = (tradeLineFields.lstdate != null && !String.IsBlank(tradeLineFields.lstdate)) ? Date.valueof(tradeLineFields.lstdate): null;
                                        deDupeContractRec.Current_dpd__c = tradeLineFields.Current_PDP != null ? integer.valueof(tradeLineFields.Current_PDP): null;
                                        deDupeContractRec.External_Id__c = extId;
                                        deDupeContractRec.Loan_Application__c = callbackChecklist.Loan__c;
                                        //deDupeContractToInsert.add(deDupeContractRec);
                                        deDupeContractToInsertMap.put(extId, deDupeContractRec);
                                        applicant.Existing_or_New_Customer__c = EXISTING_CUSTOMER;
                                        if(applicant.Applicant_Type__c == 'Guarantor' &&
                                        deDupeContractRec.Entity_Type__c == 'guarantor'){
                                            applicantIds.add(applicant.Id);
                                        }
                                    }
                                }
                            }
                        }
                    }

                }
                if(!deDupeRecordToInsert.isEmpty()){
                    Upsert AS SYSTEM deDupeRecordToInsert;
                }
                if(!deDupeContractToInsertMap.values().isEmpty()){
                    Database.Upsert(deDupeContractToInsertMap.values(), Dedupe_Contract_Detail__c.External_Id__c, false);
				}
                if(finalList != null && !finalList.isEmpty()){
                    Update AS SYSTEM finalList;
                }
                if(applicantIds != null && !applicantIds.isEmpty()){
                    updateCountOnLoanApplication(applicantIds, oppList);
                }

            }
 
        }catch(Exception ex){    
            Database.rollback(sp);
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
            throw ex; 
        }
        return responseData.applicationId;
    }   
		 /*******************************************************************************************************
           * @description Method to calculate the Delinquency count and Volume count returns Void
           * @param  applicantIds
           * @param  oppList
           * @return void
     */
        public static void updateCountOnLoanApplication(Set<String> applicantIds, List<Opportunity> oppList) {
        Integer volumeCount = 0;
        Integer delinquencyCount = 0;
        Map<String, Integer> applicantDelinquencyMap = new Map<String, Integer>();
        Map<String, Integer> applicantVolumeMap      = new Map<String, Integer>();
        String validCotractStatus   = System.Label.Contract_Status;
        List<String> validCOntractsList = validCotractStatus.split(',');
        List<Applicant__c> applicantsToUpdate = new List<Applicant__c>();
        for (Dedupe_Contract_Detail__c dedupeContractDetails : [SELECT Id,NPA__c,Applicant__r.Applicant_Type__c,Contract_Status__c
                                                            FROM Dedupe_Contract_Detail__c 
                                                                WHERE Applicant__c IN :applicantIds
                                                                AND Entity_Type__c = 'guarantor'
                                                                ]) {
            //volumeCount++;
            String applicantId = String.valueOf(dedupeContractDetails.Applicant__c);
            Integer currentVolumeCount = applicantVolumeMap.containsKey(applicantId) ? applicantVolumeMap.get(applicantId) : 0;
            applicantVolumeMap.put(applicantId, currentVolumeCount + 1);
            if (dedupeContractDetails.Applicant__r.Applicant_Type__c == 'Guarantor') {
                Boolean isDelinquent =
                    dedupeContractDetails.Contract_Status__c == 'B' ||
                    (
                        (dedupeContractDetails.NPA__c == 'Y' ||
                         dedupeContractDetails.NPA__c == 'y') &&
                        validCOntractsList.contains(dedupeContractDetails.Contract_Status__c)
                    );
                if (isDelinquent) {
                    //delinquencyCount++;
                    Integer currentCount = applicantDelinquencyMap.containsKey(applicantId) ? applicantDelinquencyMap.get(applicantId) : 0;
                    applicantDelinquencyMap.put(applicantId, currentCount + 1);
                }
        }
        }
        /*
        if (volumeCount > 0 || delinquencyCount > 0) {
            Opportunity opp = new Opportunity();
            opp.Id = oppList[0].Id;
            opp.Guarantor_as_Guarantor_Count__c = volumeCount;
            opp.Guarantor_Delinquency_Count__c = delinquencyCount;
            update opp;
        }
        */
        if (applicantVolumeMap.size() > 0) {
            for (String applicantId : applicantVolumeMap.keySet()) {
                Applicant__c applicantRecord = new Applicant__c();
                applicantRecord.Id = applicantId;
                    applicantRecord.put(
                        'Guarantor_as_Guarantor_Count__c',
                        applicantVolumeMap.get(applicantId)
                    );
                    Integer applicantDelinquencyCount = applicantDelinquencyMap.containsKey(applicantId) ? applicantDelinquencyMap.get(applicantId) : 0;
                    applicantRecord.put(
                        'Guarantor_Delinquency_Count__c',
                        applicantDelinquencyCount
                    );
                applicantsToUpdate.add(applicantRecord);
            }
        }
        if (!applicantsToUpdate.isEmpty()) {
            update applicantsToUpdate;
    }    
}
    //@description   This class is used as JSON Parser for DeDupeRestServiceHandler 
    public class responseWrapper {
         public String applicationId;
         public List<ApplicantData> data;
    }
     //@description   This class is used to store address details of Dedupe response
    public class ACE{
        public String Phone;
        public String Email;
        public String Pincode;
        public String AddressType;
        public String Address;
        public String City;
        public String State;
        public String Taluka;
        public String District;
    }
    //@description   This class is used to store Demographics details of Dedupe response
    public class Demographics{
        public String CustomerId;
        public String CompanyCode;
        public String ModuleCode;
        public String EntityType;
        public String EntityCode;
        public String MatchReason;
        public String MatchCategory;
        public String CustomerType;
        public String RecordType;
        public String MatchedRecordType;
        public String Name;
        public String Dob;
        public String PanNo;
        public String UCIC;
        public String FatherName;
        public String BankAccountNo;
        public String PassportNo;
        public String Uid;
        public String AcceptanceOrRejectionRemarks;
        public String AcceptanceStatus; 
        public String ApplicationId;
        public String VoterId; 
        public String DedupeFlag;
    }
     //@description   This class is used to store CustomerMatchResponse details of Dedupe response
    public class CustomerMatchResponse{
        public Demographics Demographics;
        public List<ACE> ACE;
    }
     //@description   This class is used to store Customer details of Dedupe response
    public class Customer{
        public String CustMatchCount;
        public String NegativeMatchCount;
        public String MMFSL_NPAMatchCount;
        public String CBANNEDMatchCount;
    }
     //@description   This class is used to store StatusInfo details of Dedupe response
    public class StatusInfo{
        public String RequestId;
        public String HexadecimalRequestId;
        public String SourceSystemName;
        public String SourceAuthenticationToken;
        public String SourceCustomerID;
        public String CompanyCode;
        public String ModuleCode;
        public String EntityType;
        public String EntityCode;
        public String Status;
        public String StatusMessage;
        public String ResponseCode;
        public String Description;
        public String TotalMatchCount;
        public String TotalCustMatchCount;
        public Customer Customer;
        public String RBIMatchCount;
        public String PhoneDistinctUcicCount;
        public List<Map<String, String>> PhoneDistinctUcics;

    }
     //@description   This class is used to store Response details of Dedupe response
    public class Response{
        public StatusInfo StatusInfo;
        public List<CustomerMatchResponse> CustomerMatchResponse;
    }
    //@description   This class is used to store DeDupeResponse details of Dedupe response
    public class DedupeResponse{
        public Response Response; 
    }
    //@description   This class is used to store ExposureResponse details of Dedupe response
    public class ExposureResponse{
        public String account_sold_flag;
        public String average_delay_all_time;
        public String bad_debt_flag;
        public String cluster_id;
        public String count_of_active_disbursed_loan_in_name_of_the_customer_current;
        public String count_of_assets_in_all_active_loans_current;
        public String count_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current;
        public String current_dpd;
        public String current_os_of_all_active_tradelines_current;
        public String current_overdue_amount;
        public String date_of_closure_of_all_inactive_loans_all_time;
        public String disposal_flag;
        public String emi_amount_of_all_the_active_loans_current;
        public String peak_dpd_in_tenure_of_the_active_loan_all_time;
        public String peak_dpd_in_tenure_of_the_active_loan_last_12_months;
        public String peak_dpd_in_tenure_of_the_active_loan_last_5_years;
        public String peak_dpd_in_tenure_of_the_inactive_loan_all_time;
        public String peak_dpd_in_tenure_of_the_inactive_loan_last_12_months;
        public String peak_dpd_in_tenure_of_the_inactive_loan_last_5_years;
        public String restructure_flag;
        public String seasoning_of_latest_loan_active_inactive_in_years_all_time;
        public String seasoning_of_oldest_loan_active_inactive_in_years_all_time;
        public String settled_flag;
        public String suit_filed_flag;
        public String termination_loss_flag;
        public List<TradelineLevelFields> tradeline_level_fields;
        public String value_of_active_disbursed_loan_in_name_of_the_customer_current;
        public String value_of_sanctioned_loans_not_disbursed_loan_in_name_of_the_customer_current;
        public String wilful_default_flag;
        public String write_off_flag;
        public String marketing_executive;
    }
    //@description   This class is used to store ErrorResponse details of Dedupe response
    public class ErrorRes{
        public String Success;
        public String StatusCode;
        public String Message;
    }
    //@description   This class is used to store CustomerExposure details of Dedupe response
    public class TradelineLevelFields{

       public String ageing;
       public String agreement_date;
       public String application_number;
       public String assdes;
       public String branch;
       public String contract_number;
       public String contract_status;
       public String entity_type;
       public String fin_amount;
       public String fin_charge;
       public String lstdate;
       public String marketing_executive;
       public String npa;
       public String outstanding_amount;
       public String region_name;
       public String state;
       public String tenure;
       public String total_receivable;
       public String name;
       public String rc_number;
       public String vertical;
       public String loan_type;
       public String installment_amount;
       public String peak_delay;
       public String peak_delay_month;
       public String principal_future_outstanding;
       public String no_of_instl;
       public String average_delay_all_time;
       public String repayment_frequency;
       public String Current_PDP;
        
    }
    //@description   This class is used to store Applicant details of Dedupe response
    public class ApplicantData {
        public String applicantId;
        public DedupeResponse dedupeResponse;
        public List<ExposureResponse> exposureResponse;
    }
    
}