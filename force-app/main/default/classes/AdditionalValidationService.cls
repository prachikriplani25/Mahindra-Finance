/**
** @author        Deepesh Bansal
** @date          22/10/2024
** @description   This is a service class used for Additional Validations
** Modification Log:
** Test class : CPCValidationFrameworkHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       22/10/2024         MT-2949      Initial Version
**
*/
public with sharing class AdditionalValidationService { 
    
    public static Opportunity loanApp;
    public static Boolean PCLEligible = NULL;
    public static String PCLEligibilityRemarks = NULL;
    public static Decimal currentPCLChargesCalculated = NULL;
    //Maps for Integration Cheecklists and associated Request/Response Files/Content Versions
    public static Map<String,Integration_Checklist__c> integrationChecklistMap = new Map<String,Integration_Checklist__c>();
    public static Map<String,List<ContentVersion>> contentVersionMap = new Map<String,List<ContentVersion>>();
    public static Map<String, Decimal> contractDetails = new Map<String, Decimal>();
    public static IntegrationUtility.ResponseWrapper responseECC;
    public static IntegrationUtility.ResponseWrapper responsePCL; 
	// Fix-MT-19075-Starts
    private static Map<Id, Opportunity> validationResultsByLoanId = new Map<Id, Opportunity>();
    public static Boolean wasValidatedInCurrentTransaction(Id loanId) {
        return validationResultsByLoanId.containsKey(loanId);
    }
    public static Opportunity getCurrentTransactionResult(Id loanId) {
        return validationResultsByLoanId.get(loanId);
    }
    // Fix-MT-19075-Ends
    /**
    * @description This method is created Validate Loan Application. This method will be exclusively called in Post Sanction Method
    * @author Deepesh Bansal | 22-10-2024 
    * @param loanApplicationId
    * @return List<Validation> 
    **/
    public static Opportunity validateLoanApplication(Id loanApplicationId){
        Opportunity loanApplicationDetails; 
        List<Validation> validationList = new List<Validation>();
        List<String> postSanctionValidationSendbackList = new List<String>();
        List<Validation> ibtValidationList = new List<Validation>();
        Map<String,String> validationsErrorCodeAndDesc = new Map<String,String>();
        try{
            
        
            loanApplicationDetails = getOpportunityInfo(loanApplicationId);
        Boolean isPersonalLoan = loanApplicationDetails.RecordType.DeveloperName == GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME;

        // Repayment First EMI Date validation — applies to all loan types
        if(!isValidRepaymentSchedule(loanApplicationDetails)){
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('FIRST_EMI_INVALID_DATE');
            Validation validation = new Validation();
            validation.error_code = errorResponse.DeveloperName;
            validation.description = 'Loan Application - '+ loanApplicationDetails.Name + ' : ' + Label.CPC_First_EMI_Invalid_Date;
            validationList.add(validation); 
            postSanctionValidationSendbackList.add(errorResponse.Error_Message__c);
            validationsErrorCodeAndDesc.put(errorResponse.DeveloperName, validation.description);
        }

        // Rate Mismatch (Repayment vs BRE) validation — applies to all loan types
        // Added as part of MT-8696 story
        if(!Disable_Additional_Validations__c.getInstance().Disable_Rate_Mismatch_Validation__c && !isValidInterestRate(loanApplicationDetails)){
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('RATE_MISMATCH');
            postSanctionValidationSendbackList.add(errorResponse.Error_Message__c);
            validationsErrorCodeAndDesc.put(errorResponse.DeveloperName, errorResponse.Error_Message__c);
        }

        // Duplicate Insurance Add-On Product validation — applies to both PL and VL
        // Mirrors Prevent_Duplicate_Insurance_MLS_MAS_Charge_Creation flow
        if(!Disable_Additional_Validations__c.getInstance().Disable_Duplicate_Insurance_Addon__c && hasDuplicateInsuranceAddOn(loanApplicationId)){
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('DUPLICATE_INSURANCE_ADDON');
            postSanctionValidationSendbackList.add(errorResponse.Error_Message__c);
            validationsErrorCodeAndDesc.put(errorResponse.DeveloperName, errorResponse.Error_Message__c);
        }

        //Group Exposure API Call - CPC1 Touchpoint (Post Sanction Stage)
        List<Validation> groupExposureValidations = groupExposureAPIValidation(loanApplicationDetails);
        if(!groupExposureValidations.isEmpty()){
            for(Validation validation : groupExposureValidations){
                postSanctionValidationSendbackList.add(validation.error_code);
                validationsErrorCodeAndDesc.put(validation.error_code, validation.description);
            }
        }
        // Non-PL validations — IBT, App-to-App Dedupe, Duplicate PAN
        if(!isPersonalLoan) {
            //IBT Validations
            ibtValidationList = performIBTAdditonalValidations(loanApplicationDetails);
            if(!ibtValidationList.isEmpty()){
               for(Validation tempValidation : ibtValidationList){
                  postSanctionValidationSendbackList.add(tempValidation.error_code);
                  validationsErrorCodeAndDesc.put(tempValidation.error_code,tempValidation.description);
               }
            }

            // App-to-App Asset Dedupe Validation (MT-14675) - CPC1 Touchpoint (Post Sanction Stage)
            if(!Disable_Additional_Validations__c.getInstance().Disable_App_To_App_Dedupe_Validation__c){
                List<Validation> appToAppDedupeValidations = AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(loanApplicationDetails);
                if(!appToAppDedupeValidations.isEmpty()){
                    for(Validation dedupeValidation : appToAppDedupeValidations){
                        postSanctionValidationSendbackList.add(dedupeValidation.error_code);
                        validationsErrorCodeAndDesc.put(dedupeValidation.error_code, dedupeValidation.description);
                    }
                }
            }

            // Duplicate PAN Validation - CPC1 Touchpoint (Post Sanction Stage)
            if(!Disable_Additional_Validations__c.getInstance().Disable_Duplicate_PAN_Validation__c && isDuplicatePAN(loanApplicationId)){
                API_Response_Mapping__mdt dupPanResponse = API_Response_Mapping__mdt.getInstance('DUPLICATE_PAN_VALIDATION');
                postSanctionValidationSendbackList.add(dupPanResponse.Error_Message__c);
                validationsErrorCodeAndDesc.put(dupPanResponse.DeveloperName, dupPanResponse.Error_Message__c);
            }
        }

        if(!postSanctionValidationSendbackList.isEmpty()){
            loanApplicationDetails.Post_Sanction_Validation_CPC_Remarks__c = 'Few Additional Validations Failed - '+(String.valueOf(validationsErrorCodeAndDesc.values())).replace(',', ';');
            if(PCLEligible == FALSE){
                  postSanctionValidationSendbackList.add(GlobalConstants.ELIGIBILITY_VALIDATION_ERROR);
                  loanApplicationDetails.Post_Sanction_Validation_CPC_Remarks__c = loanApplicationDetails.Post_Sanction_Validation_CPC_Remarks__c + ','+PCLEligibilityRemarks;
            }
            loanApplicationDetails.Post_Sanction_Additional_Send_Back__c = formatMultiSelectPicklist(postSanctionValidationSendbackList);
            
        }else{
            postSanctionValidationSendbackList.add('No Send Back');
            loanApplicationDetails.Post_Sanction_Additional_Send_Back__c = formatMultiSelectPicklist(postSanctionValidationSendbackList);
            loanApplicationDetails.Post_Sanction_Validation_CPC_Remarks__c = 'No Send Back';
        }
        IntegrationUtility.createChecklist();
            validationResultsByLoanId.put(loanApplicationId, loanApplicationDetails); // Fix-MT-19075
        return loanApplicationDetails;
        }catch(GenericException e){
            throw e;
        }catch(Exception e){
            throw e;
        }
    }
    
      /**
    * @description This method is created to validate the interest rate
    * @author Abdul Hussain | 15-05-2025 
    * @param loanApplication
    * @return Boolean 
    **/
    public static boolean isValidInterestRate(Opportunity loanApplication){
        try{
        //This validation should always carried out for all Contract Types 
        List<Repayment_Detail__c> rd = getRepaymentDetailInfo(loanApplication.Id);
        List<BRE_Output__c> breOutput = getLatestBREInfo(loanApplication.Id);
        if(rd !=null && breOutput != null && !rd.isEmpty() && !breOutput.isEmpty() && rd[0].Rate__c != breOutput[0].Rate__c){
            return false;
        }
        return true;
            
        }catch(Exception e){
            throw new GenericException('ER0084',true);
        }
    }

    /**
    * @description This method is to validate Hold Disbursement.
    * @author Abdul Hussain | 05-04-2026 
    * @param loanApplication
    * @return Boolean 
    **/
    public static boolean isValidHoldDisbursementAmount(Opportunity loanApplication){
        Boolean result = true;
        try{
            if(loanApplication.Hold_Disbursement__c == GlobalConstants.YES){
                Decimal totalDeductibleAmount = loanApplication.Cash_Flow_Collectible__c == GlobalConstants.NO ?
                                                (loanApplication.Total_Cash_Flow__c ?? 0) + (loanApplication.Insurance_Premium__c ?? 0) + (loanApplication.Dealer_Subvention__c ?? 0) :
                                                (loanApplication.Insurance_Premium__c ?? 0) + (loanApplication.Dealer_Subvention__c ?? 0);
                if ((loanApplication.Sanctioned_Loan_Amount__c  - (loanApplication.Hold_Disbursement_Amount__c ?? 0)) < totalDeductibleAmount) {
                    result = false;
                }
            }
            return result;
            
        }catch(Exception e){
            throw new GenericException('ER0091',true);
        }
    }

    /**
    * @description Checks if multiple Applicants on the same Loan Application share the same mandatory PAN number (PAN_ID__c).
    *              Only considers applicants with a non-blank PAN_ID__c.
    *              Set.add() returns false when the element already exists — indicating a duplicate.
    * @author Sayalee | 09/Mar/2026 | MT-14675
    * @param loanApplicationId  Id of the current Opportunity
    * @return Boolean — true if duplicate PAN found among applicants, false otherwise
    **/
    public static Boolean isDuplicatePAN(Id loanApplicationId){
        try{
            List<Applicant__c> applicants = [SELECT PAN_ID__c FROM Applicant__c
                                             WHERE Loan__c = :loanApplicationId AND PAN_ID__c != NULL WITH SYSTEM_MODE];
            Set<String> panSet = new Set<String>();
            for(Applicant__c app : applicants){
                // Set.add() returns false if the PAN already exists in the set — i.e., a duplicate is found
                if(!panSet.add(app.PAN_ID__c)) return true;
            }
            return false;
        }catch(Exception e){
            throw new GenericException('ER0089', true);
        }
    }

    /**
    * @description Checks whether any applicant on a Loan Application has more than one Insurance
    *              Add-On Product. Mirrors the trigger logic of the
    *              Prevent_Duplicate_Insurance_MLS_MAS_Charge_Creation flow.
    *              Set.add() returns false when the element already exists — indicating a duplicate.
    * @author Sayalee Kulkarni
    * @param loanApplicationId  Id of the current Opportunity
    * @return Boolean — true if a duplicate Insurance Add-On Product is found, false otherwise
    **/
    public static Boolean hasDuplicateInsuranceAddOn(Id loanApplicationId){
        try{
            List<Add_On_Product__c> addOnProducts = [
                SELECT Name, Applicant__c
                FROM Add_On_Product__c
                WHERE Loan__c = :loanApplicationId
                AND Add_On_Product_Type__c = 'Insurance'
                AND Is_Active__c = true
                WITH SYSTEM_MODE
            ];
            Set<String> seenApplicants = new Set<String>();
            for(Add_On_Product__c product : addOnProducts){
                if(!seenApplicants.add(product.Name)) return true;
            }
            return false;
        }catch(Exception e){
            throw new GenericException('ER0092', true);
        }
    }

    /**
    * @description This method is created to Validate Repayment Schedule First Installment Date
    * @author Deepesh Bansal | 22-10-2024 
    * @param loanApplication
    * @return Boolean
    **/
    public static boolean isValidRepaymentSchedule(Opportunity loanApplication){
        try{
        //This validation should always carried out for all Contract Types 
        List<Repayment_Detail__c> rd = getRepaymentDetailInfo(loanApplication.Id);
        if(rd != null && !rd.isEmpty() && rd[0].First_EMI_Date__c <= date.today()){
            return false;
        }
        return true;
            
        }catch(GenericException e){
            throw e;
        }catch(Exception e){
            throw e;
        }
       
    }

    /**
    * @description This method is created to fetch repayment detail information
    * @author Deepesh Bansal | 22-10-2024 
    * @param loanApplicationId
    * @return Repayment_Detail__c 
    **/
    private static List<Repayment_Detail__c> getRepaymentDetailInfo(Id loanApplicationId) {
        List<Repayment_Detail__c> rd = new List<Repayment_Detail__c>();
        try {
            rd = [SELECT id, First_EMI_Date__c,Rate__c from Repayment_Detail__c where Loan_Application__c =: loanApplicationId
                    WITH SYSTEM_MODE order by lastmodifieddate desc limit 1 ];
        } catch (QueryException e) { throw new GenericException('ER0020', true);}// throwing generic exception with error code.

        return rd;
    }

    /**
    * @description This method is created to fetch BRE Output
    * @author Abdul Hussain | 15-05-2025 
    * @param loanApplicationId
    * @return BRE_Output__c 
    **/
    private static List<BRE_Output__c> getLatestBREInfo(Id loanApplicationId) {
        List<BRE_Output__c> breOutput = new List<BRE_Output__c>();
        try {
            breOutput = [SELECT Id,Rate__c 
                         FROM BRE_Output__c 
                         WHERE Loan__c =: loanApplicationId AND Final_BRE_Output__c = TRUE WITH SYSTEM_MODE ];
        } catch (QueryException e) { 
            throw new GenericException('ER0035', true);
        }

        return breOutput;
    }

    /**
    * @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
    * @author Deepesh Bansal | 22-10-2024 
    * @param loanApplicationId
    * @return Opportunity 
    **/
    private static Opportunity getOpportunityInfo(Id loanApplicationId) {

        if(loanApp == null){
        
            loanApp = [SELECT Id,Name, Contract_Type__c, Loan_Sanction_Date__c,DateTimeCreated__c,RecordType.Name,RecordType.DeveloperName, SOH_Stock_on_Hand__c,Loan_Account_Number__c,Parent_Contract_Branch__c,
                          parent_contract_vertical__c,Parent_Closure_Value__c,Parent_Contract_Number__c, Sector__c, BE_Code__c,Parent_Contract_Status__c, Zero_RC_Limit_Dealer__c,
                          Loan_Asset__r.Variant__r.Asset_MIS__c, StageName, Sub_Stage__c,Total_Cash_Flow__c,Sanctioned_Loan_Amount__c,Application_Id__c,
                          Hold_Disbursement__c,Hold_Disbursement_Amount__c,Cash_Flow_Collectible__c,Insurance_Premium__c,Dealer_Subvention__c,Vertical__c,PL_Product_Type__c // SN-12726
                    FROM Opportunity
                    WHERE Id =: loanApplicationId WITH SYSTEM_MODE];
           
        
        }
        return loanApp;
    }
	
    /**
    * @description This method is used for additional validation - Executive branch mismatch validation
    * @author Deepesh Bansal | 22-10-2024 
    * @param loanApplicationId
    * @return List<Validation> 
    **/
    public static boolean isValidBranch(Opportunity loanApplication){
        boolean isValid = true;
        User_Branch__c lstEmpMstr = [SELECT Id,User__c,User__r.SAP_ID__c,User__r.Name,Branch__c,Vertical__c  
                                     FROM User_Branch__c 
                                     WHERE SAP_ID__c =: loanApplication.BE_Code__c 
                                     WITH SYSTEM_MODE];

        // This block check for executive branch mismatch validation
        if(lstEmpMstr.Branch__c != loanApplication.Parent_Contract_Branch__c){
            isValid = false;
        }
        return isValid;
    }

    /**
    * @description this method is called to validate the vertical mapping between parent vertical and loan application vertical, In case of mismatch it will throw the error. 
    * @author Deepesh Bansal | 5-11-2024 
    * @param loanApplication 
    * @return Validation
    **/
    public static Validation parentVarticalMismatchValidation(Opportunity loanApplication){
        Opportunity currentOpportunity = [SELECT id,Sector__c,parent_contract_vertical__c,Loan_Asset__r.Variant__r.Asset_MIS__c 
                            FROM opportunity 
                            WHERE Id = :loanApplication.Id];
        Vertical_Mapping__c verticalMappingmdt = new Vertical_Mapping__c();
        
        if(currentOpportunity.Sector__c != null && currentOpportunity.Sector__c != ''){
            verticalMappingmdt = Vertical_Mapping__c.getInstance(currentOpportunity.Sector__c);
        }
       
        if(verticalMappingmdt != null){
            List<String> allowedMappingList = verticalMappingmdt.Parent_Verticals__c.split(';');
            List<String> allowedAssetSectorList = verticalMappingmdt.Asset_Sector__c.split(';');
           
            if(allowedMappingList.contains(currentOpportunity.parent_contract_vertical__c) && allowedAssetSectorList.contains(currentOpportunity.Loan_Asset__r.Variant__r.Asset_MIS__c)){
                return null;
            }
        }
        API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('VERTICAL_MISMATCH');
        Validation validation = new Validation();
        validation.error_code = errorResponse.DeveloperName;
        validation.description = errorResponse.Error_Message__c;
        return validation;

    }
    
    
   
    
    /**
    * @description This method is created to Validate Repayment Details First EMI Date
    * @author Sayalee | 25-Oct-2024 
    * @param loanApplication
    * @return Boolean 
    **/
    public static Validation validateRepaymentDetail(Opportunity loanApplication){
        AdditionalValidationService.Validation validation;
        try{
        if(!Disable_Additional_Validations__c.getInstance().Disable_Repayment_Details_Validation__c && !isValidRepaymentSchedule(loanApplication)){
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('FIRST_EMI_INVALID_DATE');
            validation = new AdditionalValidationService.Validation();
            validation.error_code = errorResponse.DeveloperName;
            validation.description = errorResponse.Error_Message__c;
        }
        }catch(GenericException e){
            throw e;
        }catch(Exception e){
            throw new GenericException('ER0076',true);
        }
        
        return validation;
    }
    
    /**
    * @description This method is created to Validate SOH Value
    * @author Rajat Bhatt | 25-Oct-2024 
    * @param loanApplication
    * @return Boolean 
    **/
    public static List<Validation> isValidateSOHValue(Opportunity loanApplication){
        Boolean sohSameAsParentContractNumber = False;
        List<Repayment_Detail__c> currentRepaymentDetail = new List<Repayment_Detail__c>();
        List<Validation> pclValidations = new List<AdditionalValidationService.Validation>();
        List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();
        Map<Integer,Decimal> repaymentScheduleMap = new Map<Integer,Decimal>();
        Boolean isAllInstallmentsValid = TRUE;
        Integer minInstallmentAmount = 0;
        Decimal netDisbursementAmount = 0;
        IntegrationUtility.ResponseWrapper responseWrap;
        List<ECCIntegrationAPIHandler.CustomerContract> responseData;
        ECCIntegrationAPIHandler.CustomerContract currentECCContractData;
        Disable_Additional_Validations__c disableAdditionalValidations = Disable_Additional_Validations__c.getInstance();
        App_Constants__mdt minDisbursementAmount = App_Constants__mdt.getInstance('Minimum_Disbursement_Amount'); 
        API_Response_Mapping__mdt errorResponseRepaymentUpdateAPIFailure = API_Response_Mapping__mdt.getInstance('Rapayment_Update_API_Failure');
        API_Response_Mapping__mdt errorResponseNetDisbursement = API_Response_Mapping__mdt.getInstance('NET_DISBURSEMENT_VALIDATION_FAILURE');
        API_Response_Mapping__mdt errorResponseMinInstallment = API_Response_Mapping__mdt.getInstance('MINIMUM_INSTALLMENT_VALIDATION_FAILURE');
        IBTIntallmentAmountService.LoanDetailsWrapper parentDetails = new IBTIntallmentAmountService.LoanDetailsWrapper();
        IBTIntallmentAmountService.LoanDetailsWrapper childDetails = new IBTIntallmentAmountService.LoanDetailsWrapper();
        IBTIntallmentAmountService.LoanDetailsWrapper currentContractDetails = new IBTIntallmentAmountService.LoanDetailsWrapper();
        try{
            
            //Calling ECC API. Getting and Parsing Response here in following code
            responseECC = ECCIntegrationAPIHandler.searchCustomerWithHpaOrClusterId(loanApplication.Parent_Contract_Number__c, loanApplication.Id,'HPA');
          
            if(responseECC != NULL){
                // Saving Integration Checklist and Associated Request/Response files.
                integrationChecklistMap.put(responseECC.checklistRecord.Reference_ID__c,responseECC.checklistRecord);
                contentVersionMap.put(responseECC.checklistRecord.Reference_ID__c,responseECC.versionList);
               
                if (responseECC.statusCode!= NULL && responseECC.statusCode == 200) {
                    
                    if(responseECC.response != NULL){
                        
                        /*If Response Code is 200 then we are desrailizing JSON data in List of CustomerContract for 
                        further use. If There is any error with no actual response data with Status 200, then we are marking it
                        as SOH Mismatch and as validation Failure*/
                        
                        Map<String, Object> result = (Map<String, Object>) System.JSON.deserializeUntyped(responseECC.response);
                        
                         //Calling PCL API here now
                         pclValidations = PCLAPIValidation(loanApplication);
                         if(!pclValidations.isEmpty()){
                             validationList.addAll(pclValidations);
                         }
                        
                        if (result.keySet().contains('data') && !((List<Object>) result.get('data')).isEmpty()) {
                            responseData = new List<ECCIntegrationAPIHandler.CustomerContract>();
                            for (Object obj : (List<Object>) result.get('data')) {
                                // Deserialize each child contract object to CustomerContract
                                currentECCContractData = (ECCIntegrationAPIHandler.CustomerContract) JSON.deserialize(JSON.serialize(obj), ECCIntegrationAPIHandler.CustomerContract.class);
                                responseData.add(currentECCContractData);
                                
                                if(currentECCContractData.CONTRACT_TYPE == GlobalConstants.PARENT_STRING 
                                   && currentECCContractData.Role_in_existing_contract == GlobalConstants.APPLICANT_CAPS
                                   && (currentECCContractData.STATUS == 'L'
                                   || currentECCContractData.CHILD_CONTRACT_STATUS == 'L')){
                                       
                                        //Eligibility and PCL Validations    
                                       if(!disableAdditionalValidations.Disable_Net_Disbursement_Validation__c){
                                           if(loanApplication.Total_Cash_Flow__c != NULL && loanApplication.Sanctioned_Loan_Amount__c != NULL && currentPCLChargesCalculated != NULL){
                                               netDisbursementAmount =  loanApplication.Sanctioned_Loan_Amount__c - loanApplication.Total_Cash_Flow__c - currentPCLChargesCalculated;
                                               if(netDisbursementAmount < Decimal.valueOf(minDisbursementAmount.Value__c)){
                                                   AdditionalValidationService.Validation netDisbursementValidation = new AdditionalValidationService.Validation();
                                                   netDisbursementValidation.error_code = errorResponseNetDisbursement.Label;
                                                   netDisbursementValidation.description = errorResponseNetDisbursement.Error_Message__c;
                                                   validationList.add(netDisbursementValidation);
                                               } 
                                           }
                                       } 
                                        
                                       if(!disableAdditionalValidations.Disable_Min_Instalment_Amount_Validation__c){
                                           
                                           Utility.RepaymentResponseWrapper repaymentWrapper = new Utility.RepaymentResponseWrapper();
                                           try{
                                           repaymentWrapper = Utility.getRepaymentScheduleNoDML(loanApplication.Id);
                                           }Catch(Exception e){
                                               throw new GenericException('ER0070',true); //throwing exception - Error in calling Get Repayment Schedule API
                                           }
                                           
                                           if(repaymentWrapper.status == GlobalConstants.SUCCESS){
                                           if(currentECCContractData.PRDCTY != NULL && currentECCContractData.Number_of_Instalment_Pending != NULL && currentECCContractData.SOH != NULL){
                                               parentDetails.loanFrequency = (String)String.valueOf(currentECCContractData.PRDCTY);
                                               parentDetails.loanSOH = currentECCContractData.SOH;
                                               parentDetails.pendingLoanIntallments = currentECCContractData.Number_of_Instalment_Pending;
                                           }
                                           
                                           if(currentECCContractData.CHILD_CONTRACT_PRDCTY != NULL && currentECCContractData.CHILD_CONTRACT_FUTCNT != NULL && currentECCContractData.CHILD_LOAN_SOH != NULL){
                                               childDetails.loanFrequency = (String)String.valueOf(currentECCContractData.CHILD_CONTRACT_PRDCTY);
                                               childDetails.loanSOH = currentECCContractData.CHILD_LOAN_SOH;
                                               childDetails.pendingLoanIntallments = currentECCContractData.CHILD_CONTRACT_FUTCNT;
                                           }
                                           
                                           currentRepaymentDetail = Utility.getRelatedRepaymentDetailRecords(new Set<Id>{loanApplication.Id});
                                           
                                           if(!currentRepaymentDetail.isEmpty()){
                                              
                                               currentContractDetails.loanFrequency = currentRepaymentDetail[0].Repayment_Frequency__c;
                                               currentContractDetails.loanSOH = loanApplication.Sanctioned_Loan_Amount__c;
                                               currentContractDetails.pendingLoanIntallments = currentRepaymentDetail[0].Installments__c;
                                           }
                                           
                                           IBTIntallmentAmountService.IBTRequestWrapper minInstallAmountCalculationReqWrap = new IBTIntallmentAmountService.IBTRequestWrapper();
                                               minInstallAmountCalculationReqWrap.repaymentScheduleMap = repaymentWrapper.repaymentSchdeduleDetails;
                                           minInstallAmountCalculationReqWrap.childloanDetails = childDetails;
                                           minInstallAmountCalculationReqWrap.parentloanDetails = parentDetails;
                                           minInstallAmountCalculationReqWrap.ibtloanDetails = currentContractDetails;
                                           minInstallAmountCalculationReqWrap.applicationStage = loanApplication.StageName;
                                           
                                           for(IBTIntallmentAmountService.IBTRepaymentScheduleDetails tempIBTRS : (IBTIntallmentAmountService.validateIBTIntallmentAmount(minInstallAmountCalculationReqWrap)).ibtRepaymentScheduleDetails){
                                               if(!tempIBTRS.isValidIntstallment){
                                                   isAllInstallmentsValid = FALSE;
                                                   minInstallmentAmount = (Integer)tempIBTRS.minimumInstallmentAmount; 
                                               }
                                           }
                                           if(!isAllInstallmentsValid){
                                                AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                                validation.error_code = errorResponseMinInstallment.Label;
                                                validation.description = errorResponseMinInstallment.Error_Message__c;
                                                   validationList.add(validation);
                                               }
                                           }else{
                                               AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                               validation.error_code = errorResponseRepaymentUpdateAPIFailure.Error_Message__c; 
                                               validation.description = errorResponseRepaymentUpdateAPIFailure.Error_Message__c;
                                                validationList.add(validation);
                                       }
                                           
                                           
                                      
                                  }
                                break;
                                  }
                              //  continue;
                            }
                        }else{
                             API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ECC_API_ERROR');
                             AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                             validation.error_code = errorResponse.Label; 
                             validation.description = errorResponse.Error_Message__c;
                             validationList.add(validation);
                        }
                    }else{
                         API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ECC_API_ERROR');
                         AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                         validation.error_code = errorResponse.Label; 
                         validation.description = errorResponse.Error_Message__c;
                         validationList.add(validation);
                    }
                   
                    
                }else{
                     API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ECC_API_ERROR');
                     AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                     validation.error_code = errorResponse.Label; 
                     validation.description = errorResponse.Error_Message__c;
                     validationList.add(validation);
                }
                
            }else{
                API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ECC_API_ERROR');
                         AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                     validation.error_code = errorResponse.Label; 
                         validation.description = errorResponse.Error_Message__c;
                         validationList.add(validation);
            }
            
        }catch (GenericException e){
            throw e;
        }catch (Exception e) {
            throw new GenericException('ER0082', true);// throwing Exception - Error in validating Minimum Installment/Net Disbursement Amount
        }
        
       
       return validationList;
        
    }
    
    /**
    * @description This method is created to check NOC Status by calling NOC Status API
    * @author Sayalee | 19-Nov-2025
    * @param loanApplication
    * @return List<Validation> 
    **/
    public static List<Validation> checkNOCStatus(Opportunity loanApplication){
        
        IntegrationUtility.ResponseWrapper nocStatusAPIResponse;
        List<Validation> validationList = new List<Validation>();
        API_Response_Mapping__mdt validationErrorResponseNOCAPI = API_Response_Mapping__mdt.getInstance('NOC_API_VALIDATION_ERROR');
        API_Response_Mapping__mdt errorResponseNOCAPI = API_Response_Mapping__mdt.getInstance('NOC_API_ERROR');
        try{
            
            //Calling NOC Status API. Getting and Parsing Response here in following code
            nocStatusAPIResponse = NOCStatusAPIHandler.callNOCStatusAPI(loanApplication);
          
            if(nocStatusAPIResponse != NULL){
                // Saving Integration Checklist and Associated Request/Response files.
                integrationChecklistMap.put(nocStatusAPIResponse.checklistRecord.Reference_ID__c,nocStatusAPIResponse.checklistRecord);
                contentVersionMap.put(nocStatusAPIResponse.checklistRecord.Reference_ID__c,nocStatusAPIResponse.versionList);
               
                if (nocStatusAPIResponse.statusCode!= NULL && nocStatusAPIResponse.statusCode == 200) {
                    
                    if(nocStatusAPIResponse.response != NULL){
                        
                        Map<String, Object> result = (Map<String, Object>) System.JSON.deserializeUntyped(nocStatusAPIResponse.response);
                        
                        if (result.keySet().contains('status') && String.valueOf(result.get('status')) == GlobalConstants.SMALL_CAPS_SUCCESS) {
                            if(result.keySet().contains('data')){
                               // Map<String, Object> dataNode = (Map<String, Object>) System.JSON.deserializeUntyped((String)String.valueOf(result.get('data')));
                               Map<String, Object> dataNode = (Map<String, Object>) result.get('data');
                                if(dataNode.get('status') == GlobalConstants.NOC_PRINT || dataNode.get('status') == GlobalConstants.NOC_ENTRY){
          
                                     AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                	 validation.error_code = validationErrorResponseNOCAPI.Label; 
                                     validation.description = validationErrorResponseNOCAPI.Error_Message__c;
                                     validationList.add(validation);
                                }   
                            }
                           
                        }else if(result.keySet().contains('status') && String.valueOf(result.get('status')) == GlobalConstants.SMALL_CAPS_ERROR){
                            if(result.keySet().contains('error')){
                               // Map<String, Object> errorNode = (Map<String, Object>) System.JSON.deserializeUntyped((String)String.valueOf(result.get('error')));
                                Map<String, Object> errorNode = (Map<String, Object>) result.get('error');
                                if(errorNode.get('code') != GlobalConstants.GOOD_ERROR_CODE){
                                    AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                    validation.error_code = validationErrorResponseNOCAPI.Label; 
                                    validation.description = validationErrorResponseNOCAPI.Error_Message__c;
                                    validationList.add(validation);
                                } 
                            }
                        }    
                    }else{
                        AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                        validation.error_code = errorResponseNOCAPI.Label; 
                        validation.description = errorResponseNOCAPI.Error_Message__c;
                        validationList.add(validation);
                    }
                   
                    
                }else{
                    AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                    validation.error_code = errorResponseNOCAPI.Label; 
                    validation.description = errorResponseNOCAPI.Error_Message__c;
                    validationList.add(validation);
                }
            
        }
        }catch (GenericException e) {
            throw e;
        }catch (Exception e) {
            throw new GenericException('ER0074', true);//throwing Exception - Error in performing NOC Validation
        } 
       
       return validationList;
        
    }
    
    /**
    * @description This method is created for PCL API Validation
    * @author Sayalee | 25-Oct-2024 
    * @param loanApplication
    * @return Boolean 
    **/
    public static List<Validation> PCLAPIValidation(Opportunity loanApplication){
        
        Boolean parentEligible = NULL;
        Boolean childEligible = NULL;
        currentPCLChargesCalculated = 0;  
        String PCLAPIEligibilityRemarks = '';
        API_Response_Mapping__mdt errorResponseEligibility = API_Response_Mapping__mdt.getInstance('Eligibility_Validation_Failure');
        List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();
        try{
           Disable_Additional_Validations__c disableAdditionalValidations = Disable_Additional_Validations__c.getInstance(); 
                
                   
                  //Calling PCL API. Getting and Parsing Response here in following code
                  responsePCL = PCLAPIHandler.callPCLAPI(loanApplication);
                  if(responsePCL != NULL){
                      // Saving Integration Checklist and Associated Request/Response files.
                      integrationChecklistMap.put(responsePCL.checklistRecord.Reference_ID__c,responsePCL.checklistRecord);
                	    contentVersionMap.put(responsePCL.checklistRecord.Reference_ID__c,responsePCL.versionList);
                      
				      /* When Status code is 200 and, 
				       * Parent Contract Status = Live --> Validating Net Closure Amount 
				       * Parent Contract Status = Closed --> Validating Net Settlement Amount 
				       * When Status Code is !=200 Or Actual API Response is NULL we will mark it as PCL API error 
				       * and fail the validation 
					   */
                      if(responsePCL.statusCode == 200 && !String.isblank(responsePCL.response)){
                        List<PCLAPIHandler.SinglePCLResponse> pclResponseList = (List<PCLAPIHandler.SinglePCLResponse>) JSON.deserialize((String)responsePCL.response, List<PCLAPIHandler.SinglePCLResponse>.class);
                          /* The value coming from Auto-Fin i.e. old LMS will give the value as “NetSettlementAmount”.
                           * 
                           * Whereas the value coming from Finn-One i.e. New LMS will give the value as “netClosureAmount”.*/
                        for(PCLAPIHandler.SinglePCLResponse singleResponse : pclResponseList){
                            if(singleResponse.accountType == GlobalConstants.PARENT_STRING && singleResponse.eligibility != NULL && singleResponse.eligibility == 'YES'){
                                parentEligible = TRUE;
                            }else if(singleResponse.accountType == GlobalConstants.CHILD_STRING && singleResponse.eligibility != NULL && singleResponse.eligibility == 'YES'){
                                childEligible = TRUE;
                            }else if(String.isNotBlank(singleResponse.eligibility_Remarks)){
                                parentEligible = FALSE;
                                PCLAPIEligibilityRemarks = (String.IsBlank(PCLAPIEligibilityRemarks)) ? singleResponse.eligibility_Remarks : (PCLAPIEligibilityRemarks + ',' +singleResponse.eligibility_Remarks);
                            }else{
                                PCLAPIEligibilityRemarks = GlobalConstants.UNABLE_TO_VALIDATE_ELIGIBILITY;
                          }  				      
                            if(singleResponse.chargeTypes != NULL && !singleResponse.chargeTypes.isEmpty()){
                                for(PCLAPIHandler.chargeTypes eachCharge : singleResponse.chargeTypes){
                                    currentPCLChargesCalculated = currentPCLChargesCalculated + Decimal.valueOf(eachCharge.chargeAmount);
                                }                                  
                            }
                            
                        }
                        
                        if(!disableAdditionalValidations.Disable_Eligibility_API_Validation__c) {
                            if((parentEligible == NULL ||!parentEligible) || (childEligible != NULL && !childEligible)){
                                PCLEligible = FALSE;
                                PCLEligibilityRemarks = PCLAPIEligibilityRemarks;
                                AdditionalValidationService.Validation eligibilityValidation = new AdditionalValidationService.Validation();
                                eligibilityValidation.error_code = errorResponseEligibility.Label;
                                eligibilityValidation.description = errorResponseEligibility.Error_Message__c;
                                validationList.add(eligibilityValidation);
                              }
                    	}
                        
                      }else{
                          
                          API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('PCL_API_ERROR');
                          
                          AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                          validation.error_code = errorResponse.Label;
                          validation.description = errorResponse.Error_Message__c;
                          validationList.add(validation);
                        
                      }
                      
                    
                    
                  }else{
                      	  API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('PCL_API_ERROR');
                          
                          AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                    validation.error_code = errorResponse.Label;
                          validation.description = errorResponse.Error_Message__c;
                          validationList.add(validation);
                  }
                    
                   
                
            return validationList;
        }catch (GenericException e) {
            throw e;
        } catch (Exception e) {
            throw new GenericException('ER0075', true);//Error in performing PCL/Eligibility Validation
        } 
        
    }

    /**
    * @description This method is created for Asset Dedupe API Validation
    * @author Sayalee | 17-July-2025
    * @param loanApplication
    * @return Boolean 
    **/
    public static List<Validation> assetDedupeAPIValidation(Opportunity loanApplication){
        IntegrationUtility.ResponseWrapper response; 
        //Map<String,Object> messageContents = new Map<String,Object>();
        Map<String,Object> errorContents = new Map<String,Object>();
        AssetDedupeAPIResponseWrapper assetDedupeErrorResponse = new AssetDedupeAPIResponseWrapper();
        List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();
        Set<String> contractNumbersFromRecords = new Set<String>();
        try{
           Disable_Additional_Validations__c disableAdditionalValidations = Disable_Additional_Validations__c.getInstance(); 
           if(!disableAdditionalValidations.Disable_Asset_Dedupe_Validation__c){
                  List<Loan_Asset__c> relatedLoanAsset = Utility.getLoanAssetRecords(new Set<String>{loanApplication.Id}); 
               	  if(loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_SALE_PURCHASE 
                  || loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE
                  || loanApplication.Contract_Type__c == GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE){
                  //Calling PCL API. Getting and Parsing Response here in following code
                  response = AssetDedupeAPIHandler.callAssetDedupeAPI(loanApplication,relatedLoanAsset[0]);
                  if(response != NULL){
                      // Saving Integration Checklist and Associated Request/Response files.
                      integrationChecklistMap.put(response.checklistRecord.Reference_ID__c,response.checklistRecord);
                	    contentVersionMap.put(response.checklistRecord.Reference_ID__c,response.versionList);
                      
				      /* When Status code is 200 and, 
				       * Parent Contract Status = Live --> Validating Net Closure Amount 
				       * Parent Contract Status = Closed --> Validating Net Settlement Amount 
				       * When Status Code is !=200 Or Actual API Response is NULL we will mark it as PCL API error 
				       * and fail the validation 
					   */
                     
                      if((response.statusCode == 200) && !String.isblank(response.response)){
                          Map<String,Object> assetDedupeResponse = new Map<String,Object>();
                          assetDedupeResponse = (Map<String,Object>) JSON.deserializeUntyped((String)response.response);
                          
                          if(assetDedupeResponse != null){
                              if((loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_SALE_PURCHASE 
                                 || loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE)
                                 && assetDedupeResponse.keySet().contains('status')
                                 && assetDedupeResponse.get('status') != null 
                             	 && assetDedupeResponse.get('status') == 'error'){
                                     
										API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ASSET_DEDUPE_VALIDATION_ERROR_SP_ER');
                                        AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                        validation.error_code = errorResponse.DeveloperName;
                                        validation.description = errorResponse.Error_Message__c;
                                        validationList.add(validation);                                     
                                     
                                 }else if(loanApplication.Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE
                                         && assetDedupeResponse != null 
                                         && assetDedupeResponse.keySet().contains('error')
                                         && assetDedupeResponse.get('error') != null ){
                                             
                                          List<Parent_Child_Contract_Detail__c> contractRecords = getContractRecords(loanApplication.Id);
                                          for(Parent_Child_Contract_Detail__c contractRecord : contractRecords){
                                                 contractNumbersFromRecords.add(contractRecord.Contract_Number__c);
                                          }
                                          assetDedupeErrorResponse = (AssetDedupeAPIResponseWrapper)JSON.deserialize((String)response.response,AssetDedupeAPIResponseWrapper.class);
                                            MessageWrapper messageContents = (assetDedupeErrorResponse.error).messages[0]; 
                                              if(messageContents != NULL
                                                 && messageContents.contractNumbers != null ){
                                                     List<String> contractNumbers = (List<String>) (((String)messageContents.contractNumbers).split(','));
                                                        
                                                     if(!contractNumbers.isEmpty()){
                                                         
                                                         for(String contractNum : contractNumbers){
                                                             if(String.isNotBlank(contractNum) && !contractNumbersFromRecords.contains(contractNum)){
                                                                 API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ASSET_DEDUPE_VALIDATION_ERROR');
                                                                 AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                                                 validation.error_code = errorResponse.DeveloperName;
                                                                 validation.description = errorResponse.Error_Message__c;
                                                                 validationList.add(validation);
                                                                 break;
                                                             }
                                                         }
                                                         
                                                     }
                                                 }   
                                     
                                 }
                          }
         				      
                         
                      }else{
                          API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ASSET_DEDUPE_API_ERROR');
                          
                          AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                          validation.error_code = errorResponse.DeveloperName;
                          validation.description = errorResponse.Error_Message__c;
                          validationList.add(validation);
                      }
                      
                    }else{
                      	  API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('ASSET_DEDUPE_API_ERROR');
                          
                          AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                          validation.error_code = errorResponse.DeveloperName;
                          validation.description = errorResponse.Error_Message__c;
                          validationList.add(validation);
                  }
                   
                 }    
           	   }
            return validationList;
        }catch (GenericException e) {
            throw e; // throwing generic exception with error code.
        }
        catch (Exception e) {
            throw new GenericException('ER0079', true);// throwing generic exception - Error in Asset Dedupe Validation
        } 
        
    }
   
    /**
    * @description This method is created to Validate created date
    * @author Snehil Jaiswal | 25-Oct-2024 
    * @param loanApplication
    * @param isRetry 
    * @return List<AdditionalValidationService.Validation>
    **/
    public static List<Validation> createdDateValidation(Opportunity loanApplication){
        List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();
        Date sanctionDate = loanApplication.Loan_Sanction_Date__c != null ? loanApplication.Loan_Sanction_Date__c.date() : null;
        Date createdDate =  loanApplication.DateTimeCreated__c != null ? loanApplication.DateTimeCreated__c.date() : null;
        Integer maximumDateAllowed = Integer.valueOf(App_Constants__mdt.getInstance('PREDO_ISSUANCE_MAXIMUM_DATE_VALIDATION').Value__c);
        if(sanctionDate != null && createdDate != null && createdDate.daysBetween(sanctionDate) > maximumDateAllowed) {
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('PREDO_DATE_VALIDATION_FAILED');
            AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
            validation.error_code = errorResponse.DeveloperName;
            validation.description = errorResponse.Error_Message__c;
            validationList.add(validation);
        }
        return validationList;
    }
    
    /**
    * @description This method is created to Validate created date
    * @author Sayalee | 25-Oct-2024 
    * @param loanApplication
    * @return List<Validation>
    **/
    public static List<Validation> rcLimitCheck(Opportunity currentOpportunity){
        List<AdditionalValidationService.Validation> validationList = new List<AdditionalValidationService.Validation>();
        Map<String,String> RCAPIResponseWithDealerCode = new Map<String,String>();
        String rcStatus;
        
        List<Loan_Asset__c> loanAsset = Utility.getLoanAssetRecords(new Set<String>{currentOpportunity.Id});
        
        RCAPIResponseWithDealerCode = RCLimitAPIHandler.callRCLimitAPI(loanAsset[0].Dealer_Broker_Code__c,currentOpportunity.id);
        
                if(currentOpportunity.RC_Limit_Check_Date__c == NULL){
                    currentOpportunity.RC_Limit_Check_Date__c = Date.Today();
                }
        if(RCAPIResponseWithDealerCode.get(loanAsset[0].Dealer_Broker_Code__c) != NULL){
            String finalResponseString = RCAPIResponseWithDealerCode.get(loanAsset[0].Dealer_Broker_Code__c);
            
            RCAPIResponse responseVariable  = (RCAPIResponse)JSON.deserialize(finalResponseString,RCAPIResponse.class);
                    currentOpportunity.RC_Limit_Amount__c =responseVariable.amount;
                    currentOpportunity.RC_Limit_Count__c =responseVariable.count;
                    currentOpportunity.RC_Limit_Days__c =responseVariable.max_Allowable_Lmt_Dys;
                    currentOpportunity.RC_Utilisation_Amount__c =responseVariable.rc_Amt_Pending;
                    currentOpportunity.RC_Utilisation_Count__c =responseVariable.rc_Pending;
                    currentOpportunity.RC_Utilisation_Days__c =responseVariable.aging_Days;
                    currentOpportunity.RC_Dealer_End_Date__c =String.isNotBlank(responseVariable.dealer_End_Date) ? DateTime.valueof(responseVariable.dealer_End_Date) : NULL;
            
            if(responseVariable.amount != NULL && responseVariable.rc_Amt_Pending != NULL && responseVariable.count != NULL && responseVariable.rc_Pending != NULL && 
            responseVariable.aging_Days != NULL && responseVariable.max_Allowable_Lmt_Dys != NULL &&
            ((responseVariable.amount-responseVariable.rc_Amt_Pending) >= currentOpportunity.Sanctioned_Loan_Amount__c) &&
               (responseVariable.count > responseVariable.rc_Pending && responseVariable.count>0) &&
               (responseVariable.aging_Days >= responseVariable.max_Allowable_Lmt_Dys)){
                   rcStatus = GlobalConstants.RC_LIMIT_AVAILABLE;
                   currentOpportunity.RC_Limit_Status__c = GlobalConstants.RC_LIMIT_AVAILABLE;      
               }else{
                   rcStatus = GlobalConstants.RC_LIMIT_NOT_AVAILABLE;
                   currentOpportunity.RC_Limit_Status__c = GlobalConstants.RC_LIMIT_NOT_AVAILABLE;
               }
        }
        if(rcStatus == GlobalConstants.RC_LIMIT_NOT_AVAILABLE) {
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('RC_LIMIT_VALIDATION_FAILED');
                        AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                        validation.error_code = errorResponse.DeveloperName;
                        validation.description = errorResponse.Error_Message__c;
                        validationList.add(validation);
        }
        return validationList;
    }
    /**
    * @description This method is created to Validate group exposure values
    * @author Snehil Jaiswal | 25-Oct-2024 
    * @param loanApplication
    * @param isRetry 
    * @return List<AdditionalValidationService.Validation>
    **/
    public static List<Validation> groupExposureAPIValidation(Opportunity loanApplication){
        IntegrationUtility.ResponseWrapper response; 
        Boolean isSalplWeb = false; // SN-12726: Extend the shared validations to SALPL Web.
        //Khushboo PL-1912
         //Boolean isPersonalLoan = loanApplication.RecordType.DeveloperName == GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME;
        List<Validation> validationList = new List<Validation>();
        try{
            Disable_Additional_Validations__c disableAdditionalValidations = Disable_Additional_Validations__c.getInstance();
           if(!disableAdditionalValidations.Disable_Group_Exposure_API_Validation__c){
                    
//added  PL-1912
                    Boolean isPersonalLoan = loanApplication.RecordType.DeveloperName == GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME;
                    // SN-12726: Product is supplied by the existing application queries.
                    isSalplWeb = isPersonalLoan && loanApplication.getPopulatedFieldsAsMap().get('PL_Product_Type__c') == 'SALPL_Web';

                    List<String> applicantType = new List<String>{GlobalConstants.APPLICANT ,GlobalConstants.CO_APPLICANT};
                    List<Applicant__c> applicants = ApplicantService.getApplicants(loanApplication.Id, applicantType);
                    if(!applicants.isEmpty()){
                        Set<String> cifNumbers = new Set<String>();
                        for(Applicant__c applicant : applicants){
                            cifNumbers.add(applicant.CIF_Number__c);
                        } 
                        if(cifNumbers.size() >0 ){
                            response = GroupExposureIntegrationHandler.getGroupExposure(String.join(cifNumbers, '","'), loanApplication.Id);
                            
                            if(response != null){
                                integrationChecklistMap.put(response.checklistRecord.Reference_ID__c,response.checklistRecord);
                                contentVersionMap.put(response.checklistRecord.Reference_ID__c,response.versionList);
                                
                                if (response.statusCode == 200) {
                                    //Khushboo PL-1912 Start
                                    // Boolean applicantsAppliant= false;
                                    // if((loanApplication.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_PQXPL ||
                                    //     loanApplication.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_SALPL || loanApplication.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_Suvidha_PQ)
                                    //    && loanApplication.StageName==GlobalConstants.STAGE_PRE_DO && isPersonalLoan == True
                                    //    && loanApplication.Vertical__c==GlobalConstants.BPL_SECTOR)
                                    // {
                                    //     applicantsAppliant=true;
                                    // }
                                    // //Khushboo PL-1912 End
                                    // String validGroup = validateGroupExposure(response.response);
                                    // //Khushboo PL-1912 Start
                                    // if(applicantsAppliant == True && validGroup == 'N'){
                                    //     API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('PL_Block_DisbursementAbove30');
                                    //     AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                    //     validation.error_code = GlobalConstants.GROUP_EXPOSURE_VALIDATION_ERROR;
                                    //     validation.description = errorResponse.Error_Message__c;
                                    //     validationList.add(validation);  
                                    // } 
                                    // if(applicantsAppliant == True && validGroup == 'X'){
                                    //         API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('PL_Block_Disbursement_30');
                                    //         AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                    //         validation.error_code = GlobalConstants.GROUP_EXPOSURE_VALIDATION_ERROR;
                                    //         validation.description = errorResponse.Error_Message__c;
                                    //         validationList.add(validation);  
                                    //     } 
                                    //   //Khushboo PL-1912 End
                                    //     if(validGroup == 'N'){//Khushboo
                                    //     API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('GROUP_EXPOSURE_VALIDATION_FAILED');
                                    //     AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                    //     validation.error_code = GlobalConstants.GROUP_EXPOSURE_VALIDATION_ERROR;
                                    //     validation.description = errorResponse.Error_Message__c;
                                    //     validationList.add(validation);
                                    // }

                                    // SN-12726: Apply the existing PL rules to SALPL Web at any stage.
                                    Boolean applicantsAppliant = isSalplWeb || (isPersonalLoan
                                    && loanApplication.StageName == GlobalConstants.STAGE_PRE_DO
                                    && loanApplication.Vertical__c == GlobalConstants.BPL_SECTOR
                                    && (loanApplication.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_PQXPL
                                        || loanApplication.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_SALPL
                                        || loanApplication.Contract_Type__c == GlobalConstants.PL_PRODUCT_TYPE_Suvidha_PQ));

                                    String validGroup = validateGroupExposure(response.response);

                                if(applicantsAppliant && validGroup == 'X'){
                                    // DPD 1..GROUP_EXPOSURE_AGING → send back to clear DPD
                                    API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('PL_Block_Disbursement_30');
                                        AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                        validation.error_code = GlobalConstants.GROUP_EXPOSURE_VALIDATION_ERROR;
                                        validation.description = errorResponse.Error_Message__c;
                                        validationList.add(validation);
                                    }
                                if(validGroup == 'N'){
                                    // PL Assisted + DPD > aging → "check next month"; Wheels or bad_debt/npa → generic
                                    String mdtName = (applicantsAppliant && isAnyClusterDpdAbove(response.response))
                                        ? 'PL_Block_DisbursementAbove30'
                                        : 'GROUP_EXPOSURE_VALIDATION_FAILED';
                                    API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance(mdtName);
                                    AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                    validation.error_code = GlobalConstants.GROUP_EXPOSURE_VALIDATION_ERROR;
                                    validation.description = errorResponse.Error_Message__c;
                                    validationList.add(validation);
                                }
                                // SN-12726: Return all non-success responses for SALPL Web; retain legacy exceptions.
                                }else if(isSalplWeb || (response.statusCode != 404 && String.isNotBlank(response.response) && !response.response.contains('ERR09'))){
                                    API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('GROUP_EXPOSURE_API_ERROR');
                                    AdditionalValidationService.Validation validation = new AdditionalValidationService.Validation();
                                    validation.error_code = GlobalConstants.GROUP_EXPOSURE_API_ERROR;
                                    validation.description = errorResponse.Error_Message__c;
                                    validationList.add(validation);
                                }
                            }
                        }
                    }
           	}
            // SN-12726: Do not treat a missing Exposure response as success. The existing bypass still applies.
            if (isSalplWeb && response == null) {
                Validation apiError = new Validation();
                apiError.error_code = GlobalConstants.GROUP_EXPOSURE_API_ERROR;
                apiError.description = Label.SALPL_Offer_Exposure_Failure;
                validationList.add(apiError);
            }
            return validationList;
        }
        catch (GenericException e) {throw e;} // throwing generic exception with error code.
        catch (Exception e) {throw new GenericException('ER0078', true);} // throwing generic exception with error code.
        
    }

    /**
    * @description PL-1912 — true if any cluster current_dpd exceeds GROUP_EXPOSURE_AGING.
    *              Only used to choose the correct PL Assisted block message.
    **/
    private static Boolean isAnyClusterDpdAbove(String jsonString){
        Integer aging = Integer.valueOf(App_Constants__mdt.getInstance('GROUP_EXPOSURE_AGING').Value__c);
        GROUPEXPOSUREWRAPPER gw = (GROUPEXPOSUREWRAPPER)JSON.deserialize('{"cluster":'+jsonString.replace('NaN','null')+'}', GROUPEXPOSUREWRAPPER.class);
        if(gw.cluster != null){
            for(CLUSTER_WRAPPER c : gw.cluster){
                if(c.current_dpd != null && c.current_dpd > aging){ return true; }
            }
        }
        return false;
    }

    /**
    * @description This method is created to Validate group exposure values from json string
    * @author Snehil Jaiswal | 25-Oct-2024 
    * @param jsonString
    * @return String
    **/
    public static String validateGroupExposure(String jsonString){
        String validGroup = 'Y';
        Boolean hasRestrictDpd = false;   // PL-1912: cluster with 1..GROUP_EXPOSURE_AGING days DPD and no hard failure
        Integer aging = Integer.valueOf(App_Constants__mdt.getInstance('GROUP_EXPOSURE_AGING').Value__c);
        jsonString = jsonString.replace('NaN', 'null');
        GROUPEXPOSUREWRAPPER responseMap = (GROUPEXPOSUREWRAPPER)JSON.deserialize('{"cluster":'+jsonString+'}', GROUPEXPOSUREWRAPPER.class);
        if(responseMap.cluster!= NULL && !responseMap.cluster.isEmpty()){
            for(CLUSTER_WRAPPER cluster : responseMap.cluster){
                if(cluster.current_dpd > aging) {
                    validGroup = 'N';
                    break;
                }
                // if(cluster.current_dpd < aging && cluster.current_dpd >=1) {//Khushboo PL-1912 start
                //     validGroup = 'X';
                //     break;
                // }//Khushboo PL-1912 End
                // PL-1912: 1..aging days DPD — note it, DO NOT break (bad_debt / npa must still be checked)
                if(cluster.current_dpd != NULL && cluster.current_dpd >= 1) {
                    hasRestrictDpd = true;
                }
                if(cluster.bad_debt_flag != 'N'){
                    validGroup = 'N';
                    break;
                }
                if(cluster.tradeline_level_fields != NULL && !cluster.tradeline_level_fields.isEmpty()){
                    for(TRADELINE_FIELD_WRAPPER tf : cluster.tradeline_level_fields){
                        if(tf.npa != 'N' && tf.entity_type != GlobalConstants.GUARANTOR){
                            validGroup = 'N';
                            break;
                        }
                    }
                }
            }
        }
        // PL-1912: no hard failure (>aging / bad_debt / npa) but DPD in 1..aging → restrict tier.
        // Only groupExposureAPIValidation acts on 'X', and only for PL Assisted Journey scope; Wheels ignores 'X'.
        if(validGroup == 'Y' && hasRestrictDpd){
            validGroup = 'X';
        }
        return validGroup;
    }
    
    
     /**
    * @description This method is created to run Additional Validations from Disbursement Screen LWC Component
    * @author Sayalee | 25-Oct-2024 
    * @param loanId
    * @return Id
    **/
    @auraenabled
    public static String callAdditionalValidationsFromLWC(Id loanId){
        
        String validationFailuresString = '';
        List<Opportunity> loanApplicationList = Utility.getOpportunityById(loanId);
        Opportunity currentOpportunity = loanApplicationList[0];
        Boolean isPersonalLoan = currentOpportunity.RecordType.DeveloperName == GlobalConstants.LOAN_APPLICATION_PL_RECORD_TYPE_API_NAME;
        List<Validation> validationList = new List<Validation>();
        List<Validation> ibtValidationList = new List<Validation>();
        List<String> sendBackTaskTypes = new List<String> {};
        //Map holding Pre-Do Validation Errors: key = picklist value (Pre_DO_Validation_Send_Back__c), value = description (validationFailuresString)
    	Map<String, String> preDoValidationSendbackMap = new Map<String, String>();
        //This list holds the Vahicle Type values for which the RC limit will be checked.
        List<String> rcEnabledVehicleTypes  = 	App_Constants__mdt.getInstance('RC_Limit_enabled_Vehicle_Types').Value__c.split(',');
        //This list holds the Vahicle Type values for which the RC limit will Not be checked.
        List<String> rcDisabledVehicleTypes = 	App_Constants__mdt.getInstance('RC_Limit_Disabled_Vehicle_Types').Value__c.split(',');
        //This list is added to check is asset registrable vertical check
        List<String> assetRegistrableVerticals = App_Constants__mdt.getInstance('RC_Limit_Asset_Registrable_Verticals').Value__c.split(',');

        try{

            Disable_Additional_Validations__c disableValidations = Disable_Additional_Validations__c.getInstance();
            
            if(!disableValidations.Disable_Pre_DO_Additional_Validation__c){
               
                //Step 1 - Call Repayment Validation 
                Validation repaymentValidation = validateRepaymentDetail(currentOpportunity);
                if(repaymentValidation != NULL){
                    validationList.add(repaymentValidation); 
                    preDoValidationSendbackMap.put(repaymentValidation.description, repaymentValidation.description);
                       }
                       
                /*Step 4 - Parent Vertical Mismatch Validation
                       if(!disableValidations.Disabl_Parent_Vertical_Mismatch_Validatn__c){
                           Validation parentVericalVal = new Validation();
                           parentVericalVal = parentVarticalMismatchValidation(currentOpportunity);
                           if(parentVericalVal != NULL){
                               validationList.add(parentVericalVal);
                               preDoValidationSendbackList.add(parentVericalVal.description);
                           }
                       }*/
                //Validations for internal BT Refinance Contract Type
                
                
                //Step 7 - //Group Exposure API Call.
                List<Validation> groupExposureValidations = new List<Validation>();
                groupExposureValidations = groupExposureAPIValidation(currentOpportunity);
                if(!groupExposureValidations.isEmpty()){
                    validationList.addAll(groupExposureValidations);
                    for(Validation validation :groupExposureValidations){
                        preDoValidationSendbackMap.put(validation.error_code, validation.description);
                    }
                }
                
                if(!isPersonalLoan) {
                    //Step 11 : Asset Dedupe Validation
                    List<Validation> assetDedupeValidations = new List<Validation>();
                    assetDedupeValidations = assetDedupeAPIValidation(currentOpportunity);
                    if(!assetDedupeValidations.isEmpty()){
                        validationList.addAll(assetDedupeValidations);
                        for(Validation validation :assetDedupeValidations){
                            preDoValidationSendbackMap.put(validation.description, validation.description);
                        }
                    }

                    // Step 11b : App-to-App Asset Dedupe Validation (MT-14675) - CPC2 Touchpoint (Pre-DO Stage)
                    if(!disableValidations.Disable_App_To_App_Dedupe_Validation__c){
                        List<Validation> appToAppDedupeValidations = AssetDedupeAPIHandler.applicationToApplicationDedupeValidation(currentOpportunity);
                        if(!appToAppDedupeValidations.isEmpty()){
                            validationList.addAll(appToAppDedupeValidations);
                            for(Validation validation : appToAppDedupeValidations){
                                preDoValidationSendbackMap.put(GlobalConstants.APP_TO_APP_DEDUPE_SENDBACK_PICKLIST_VALUE, validation.description);
                            }
                        }
                    }

                    //Step 8 - Call RC Limit
                    if(currentOpportunity.Zero_RC_Limit_Dealer__c != true && rcEnabledVehicleTypes.contains(currentOpportunity.Vehicle_Type__c) && currentOpportunity.Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_NEW && currentOpportunity.Process_for_the_Application__c != GlobalConstants.PROCESS_OF_APPLICATION_CAT_C
                        && (!assetRegistrableVerticals.contains(currentOpportunity.Sector__c) || (assetRegistrableVerticals.contains(currentOpportunity.Sector__c) && currentOpportunity.Loan_Asset__r.Asset_Registrable__c == GlobalConstants.YES))
                    ){
                        List<Validation> rcLimitValidations = new List<Validation>();
                        rcLimitValidations = rcLimitCheck(currentOpportunity);
                        if(!rcLimitValidations.isEmpty()){
                            validationList.addAll(rcLimitValidations);
                            for(Validation validation : rcLimitValidations){
                                preDoValidationSendbackMap.put(validation.description, validation.description);
                            }
                        }
                    }

                    ibtValidationList = performIBTAdditonalValidations(currentOpportunity);
                    if(!ibtValidationList.isEmpty()){
                        for(Validation tempValidation : ibtValidationList){
                            validationList.add(tempValidation);
                            preDoValidationSendbackMap.put(tempValidation.description, tempValidation.description);
                        }
                    }
                }

                //Call NOC Hold API for the configured PL-1914 contract types without DML.
                String labelValue = System.Label.NOC_API_Included_Contracts;
                System.debug('$$$$$$$'+labelValue + disableValidations.Disable_NOC_Status_API__c);
                if (!disableValidations.Disable_NOC_Status_API__c && (String.isNotBlank(labelValue) && String.isNotBlank(currentOpportunity.Contract_Type__c))) {
                    List<String> includedContracts = labelValue.deleteWhitespace().split(',');
                    System.debug('$$$$$$$'+includedContracts);
                    if (includedContracts.contains(currentOpportunity.Contract_Type__c.deleteWhitespace())) {
                        List<Validation> tempError = checkNOCHold(currentOpportunity);
                        System.debug('$$$$$$$'+tempError);
                        for(Validation v :tempError){
                            validationList.add(v);
                            preDoValidationSendbackMap.put(v.error_code, v.description);
                        }
                    }
                }
                //PL-1914 changes ends
                
                //Step 9 - Created Date Validation
                List<Validation> createdDateValidations = new List<Validation>();
                createdDateValidations = createdDateValidation(currentOpportunity);
                if(!createdDateValidations.isEmpty()){
                    validationList.addAll(createdDateValidations);
                    for(Validation validation :createdDateValidations){
                        preDoValidationSendbackMap.put(validation.description, validation.description);
                    }
                } 

                // Step 10 - Validate Rate between BRE Output and Repayment Schedule.
                // Added as part of MT-8696 story
                if(!disableValidations.Disable_Rate_Mismatch_Validation__c && !isValidInterestRate(currentOpportunity)){
                    API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('RATE_MISMATCH');
                    Validation validation = new Validation();
                    validation.error_code = errorResponse.DeveloperName;
                    validation.description = 'Loan Application - '+ currentOpportunity.Name + ' : ' + errorResponse.Error_Message__c;
                    validationList.add(validation); 
                    preDoValidationSendbackMap.put(errorResponse.Error_Message__c, errorResponse.Error_Message__c);
                }
               
                // Step 11 - Validate FCU Sampled Status is not Risk Alert.
                // Added as part of MT-13755 story
                if(!disableValidations.Disable_RCU_Risk_Alert__c && currentOpportunity.FCU_Sampled_Status__c=='Risk Alert' &&  currentOpportunity.FCU_Status__c == GlobalConstants.FCU_STATUS_REJECTED){
                    API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('RISK_ALERT');
                    Validation validation = new Validation();
                    validation.error_code = errorResponse.DeveloperName;
                    validation.description = 'Loan Application - '+ currentOpportunity.Name + ' : ' + errorResponse.Error_Message__c;
                    validationList.add(validation); 
                    preDoValidationSendbackMap.put(errorResponse.Error_Message__c, errorResponse.Error_Message__c);
                }
                
                if(!isPersonalLoan) {
                    // Step 12 - Validate Custodian Code is not Null.
                    // Added as part of MT-13926 story
                    String CustodianCode = [SELECT Id,Custodian_Code__c FROM Banking_Detail__c where Applicant__c =: currentOpportunity.Repayment_Account_From__c AND Applicant__r.Loan__c =: currentOpportunity.Id WITH SYSTEM_MODE]?.Custodian_Code__c;
                    if(!disableValidations.Disable_Custodian_Code_Validation__c && String.isBlank(CustodianCode)){
                        API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('Custodian_Code');
                        Validation validation = new Validation();
                        validation.error_code = errorResponse.DeveloperName;
                        validation.description = 'Loan Application - '+ currentOpportunity.Name + ' : ' + errorResponse.Error_Message__c;
                        validationList.add(validation);
                        preDoValidationSendbackMap.put(errorResponse.Error_Message__c, errorResponse.Error_Message__c);
                    }

                    // Step 13 - Validate the hold disbursement amount
                    // Added as part of MT-15565
                    if(!disableValidations.Disable_Hold_Disbursement_Validation__c && !isValidHoldDisbursementAmount(currentOpportunity)){
                        API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('Hold_Disbursement_Validation');
                        Validation validation = new Validation();
                        validation.error_code = errorResponse.DeveloperName;
                        validation.description = 'Loan Application - '+ currentOpportunity.Name + ' : ' + errorResponse.Error_Message__c;
                        validationList.add(validation);
                        preDoValidationSendbackMap.put(GlobalConstants.HOLD_DISBURSEMENT_VALIDATION_ERROR, validation.description);
                    }
                }

                // Duplicate PAN Validation — PL only
                if(isPersonalLoan && !disableValidations.Disable_Duplicate_PAN_Validation__c && isDuplicatePAN(loanId)){
                    API_Response_Mapping__mdt dupPanResponse = API_Response_Mapping__mdt.getInstance('DUPLICATE_PAN_VALIDATION');
                    Validation validation = new Validation();
                    validation.error_code = dupPanResponse.DeveloperName;
                    validation.description = 'Loan Application - ' + currentOpportunity.Name + ' : ' + dupPanResponse.Error_Message__c;
                    validationList.add(validation);
                    preDoValidationSendbackMap.put(dupPanResponse.Error_Message__c, dupPanResponse.Error_Message__c);
                }

                // ── Validation 0: Loan Discover Api status ──────────────────────────────  //keet it last -it has DML
                //MT-17364 - MT-17419 starts -------- 
                Disable_Additional_Validations__c disableAdditionalValidations = Disable_Additional_Validations__c.getInstance();
                if(!disableAdditionalValidations.Disable_Loan_Discovery_API__c){

                    Loan_Discovery_API_Config__mdt lddConfig = getLoanDiscoveryConfig(loanId);

                    if (lddConfig != null) {
                        LoanDiscoveryApiHandler.LoanDiscoveryResponseWrapper lddResponse = LoanDiscoveryApiHandler.callLoanDiscoveryAPI(loanId, lddConfig);
                        Validation loanDeviationValidation = new Validation();
                        if(lddResponse?.status == GlobalConstants.LOAN_DISCOVERY_SUCCESS && (lddResponse?.decision != GlobalConstants.LOAN_DISCOVERY_DECISION_ALLOWED || lddResponse?.decisionReason != GlobalConstants.NO_SEND_BACK)){
                            loanDeviationValidation.error_code = lddResponse.decision;
                            loanDeviationValidation.description = lddResponse.decisionReason;
                            validationList.add(loanDeviationValidation);
                        }else if(lddResponse?.status == GlobalConstants.LOAN_DISCOVERY_FAILED){
                            loanDeviationValidation.error_code = GlobalConstants.LOAN_DISCOVERY_API_FAILED;
                            loanDeviationValidation.description = GlobalConstants.LOAN_DISCOVERY_API_FAILED;
                            validationList.add(loanDeviationValidation);
                        }
                        if(loanDeviationValidation.error_code != null){
                            preDoValidationSendbackMap.put(loanDeviationValidation.error_code, loanDeviationValidation.error_code);
                        }
                    }
                }
                //MT-17364 - MT-17419 ends --------  
                
                if(!validationList.isEmpty()){
                   
                    //Recording all Validation Failures in Pre_DO_Validation_Send_Back__c field of Opportunity and setting Sub stage as Validation Failed.
                    if(!preDoValidationSendbackMap.isEmpty()){
                    	validationFailuresString = 'Few Additional Validations Failed - ' + formatMultiSelectPicklist(new List<String>(preDoValidationSendbackMap.values()));
                    }
                    currentOpportunity.Pre_DO_Validation_Send_Back__c = formatMultiSelectPicklist(new List<String>(preDoValidationSendbackMap.keySet()));
                              
                    UPDATE AS SYSTEM currentOpportunity;  
                }else if(!disableValidations.Disable_DMS_Id_Check__c){
                    list<Document_CHecklist__c> docChecklist=[SELECT Id,DMS_Identifier__c,GCP_Identifier__c FROM Document_Checklist__c WHERE Loan__c=:currentOpportunity.Id AND DMS_Identifier__c=null AND Active__c=true];
                    if(!docChecklist.isEmpty()){
                        validationFailuresString='DMS Identifier for Document Checklist can not be null';
                    }
                    currentOpportunity.Pre_DO_Validation_Send_Back__c = '';
                    UPDATE AS SYSTEM currentOpportunity;
                } else{
                    currentOpportunity.Pre_DO_Validation_Send_Back__c = '';
                    UPDATE AS SYSTEM currentOpportunity;
                }
                updateContractRecords(loanId);
                //updateChecklistAndContentVersion();
               IntegrationUtility.createChecklist();
            }
            else{
                validationFailuresString = 'Additional Validations are Turned Off ! Please Configure correctly !';
            }
            
        }catch(GenericException e){
           throw e;
        }catch(Exception e){
           throw e;
        }
        return validationFailuresString;
    }
    
    // Run NOC Hold for validation without queuing LMS or contract status updates.
    public static List<Validation> checkNOCHold(Opportunity currentLoanApplication){
        LMSContractNOCHoldIntegrationHandler handler = new LMSContractNOCHoldIntegrationHandler(currentLoanApplication.Id);
        Integer previousErrorCount = LMSContractNOCHoldIntegrationHandler.errorMessagesList.size();
        handler.holdNOCForRelatedContracts(true);
        List<String> validationErrors = new List<String>();
        while(LMSContractNOCHoldIntegrationHandler.errorMessagesList.size() > previousErrorCount){
            validationErrors.add(LMSContractNOCHoldIntegrationHandler.errorMessagesList.remove(previousErrorCount));
        }
        List<Validation> validations = new List<Validation>();
        if(!validationErrors.isEmpty()){
            API_Response_Mapping__mdt errorResponse = API_Response_Mapping__mdt.getInstance('NOC_API_ERROR');
            Validation validation = new Validation();
            // Use an existing restricted picklist value; keep contract details in the description.
            validation.error_code = errorResponse.Error_Message__c;
            validation.description = errorResponse.Error_Message__c + ' : ' +
                String.join(validationErrors, '.\n');
            validations.add(validation);
        }
        return validations;
    }

    /**
    * @description Validate Internal BT loans in Post Sanction.
    * @param currentLoanApplication
    * @return List<Validation>
    **/
    public static List<Validation> performIBTAdditonalValidations(Opportunity currentLoanApplication){
        
        List<Validation> validationList = new List<Validation>();
        try{
        Disable_Additional_Validations__c disableAdditionalValidations = Disable_Additional_Validations__c.getInstance(); 
        if(currentLoanApplication.Contract_Type__c == GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE){       
                
            if(!disableAdditionalValidations.Disable_NOC_Status_API__c){
            validationList.addAll(checkNOCStatus(currentLoanApplication));
            }
            //Step 3 - Call ECC API for SOH Check
            validationList.addAll(isValidateSOHValue(currentLoanApplication));       
            
           
        }
        return validationList;
            
        }catch(GenericException e){
            throw e;
        }catch(Exception e){
            throw new GenericException('ER0072',true);
        }
        
    }
    
    /**
    * @description This method is created Validate Loan Application. This method will be exclusively called in Post Sanction Method
    * @author Sayalee | 22-10-2024 
    * @param loanApplicationId
    * @return List<Validation> 
    **/
    public static List<Parent_Child_Contract_Detail__c> getContractRecords(Id LoanApplicationId){
        
        List<Parent_Child_Contract_Detail__c> parentContractDetails = new List<Parent_Child_Contract_Detail__c>();
        parentContractDetails = [SELECT Id, Sanctioned_Loan_Amount__c,Instalment_Amount__c,Is_Child__c,Contract_Number__c 
                                                                 FROM Parent_Child_Contract_Detail__c
                                                                 WHERE Loan_Application__c =: LoanApplicationId 
                                								 ORDER BY Createddate DESC 
                                 								 LIMIT 2];
        return parentContractDetails;
    }
    
    /**
    * @description This method is created to update Parent Child Contract Records.
    * @author Sayalee | 22-10-2024 
    * @param loanApplicationId
    * @return List<Validation> 
    **/
    public static void updateContractRecords(Id LoanApplicationId){
            if(LoanApplicationId != null && (responseECC != null || responsePCL != null)){
                ECCPCLAPIQueueable.IntegrationsResponseWrapper request = new ECCPCLAPIQueueable.IntegrationsResponseWrapper();
                request.latestPCLResponseWrapper = responsePCL;
                request.latestECCResponseWrapper = responseECC;
                request.loanApplicationId = LoanApplicationId;
                //This will Perform a DML - on Parent Contract Detail Records.
                ECCPCLAPIQueueable.updateRecords(request);
        }
    }
    
     /**
    * @description This method is created to insert/update Integration Checklists and related ContentVersions.
    * @author Sayalee Kulkarni | 25-Oct-2024 
    * @return void
    **/
    public static void updateChecklistAndContentVersion(){

        Map<String,Id> tempMap = new Map<String,Id>();  
        
        //Inserting Integration Checklist
        List<ContentVersion> contentVersionsToBeInserted = new List<ContentVersion>();
        if(!integrationChecklistMap.values().isEmpty()){
            upsert integrationChecklistMap.values();
        }
        //Inserting Content Versions
        if(!contentVersionMap.keySet().isEmpty()){
            List<ContentVersion> tempContentVersionList = new List<ContentVersion>();
            for(String tempMapKey : contentVersionMap.keySet()){
                tempContentVersionList = contentVersionMap.get(tempMapKey);
                for(ContentVersion tempContentVersion : tempContentVersionList){
                    tempContentVersion.FirstPublishLocationId = integrationChecklistMap.get(tempMapKey).Id;
                    contentVersionsToBeInserted.add(tempContentVersion);
                }
            }
        }
         if(!contentVersionsToBeInserted.isEmpty()){
              insert contentVersionsToBeInserted;
         }
         //Clearing MAP after Insert.
        integrationChecklistMap.clear();
        contentVersionsToBeInserted.clear();
    } 
    /**
    * @description This method is created for Loan Discovery APi.
    * @author Neha Nagpure | 14-Oct-2026
    * @param Id
    * @return Loan_Discovery_API_Config__mdt
    **/
    public static Loan_Discovery_API_Config__mdt getLoanDiscoveryConfig(Id loanId) {
        Opportunity opp = [
            SELECT Id, RecordType.DeveloperName, Contract_Type__c, PL_Product_Type__c, WL_Product_Type__c
            FROM Opportunity
            WHERE Id = :loanId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        String recordType = opp.RecordType.DeveloperName;
        String contractType = opp.Contract_Type__c;
        String plProductType = opp.PL_Product_Type__c;
        String wlProductType = opp.WL_Product_Type__c;

        List<Loan_Discovery_API_Config__mdt> configs = [
            SELECT DeveloperName, Record_Type__c, Contract_Type__c, PL_Product_Types__c, WL_Product_Types__c, Channel__c, sendParentContractNo__c, Is_Active__c
            FROM Loan_Discovery_API_Config__mdt
            WHERE Is_Active__c = TRUE
            AND Record_Type__c = :recordType
            AND (Contract_Type__c = :contractType OR Contract_Type__c = NULL)
            AND (PL_Product_Types__c = :plProductType OR PL_Product_Types__c = NULL)
            AND (WL_Product_Types__c = :wlProductType OR WL_Product_Types__c = NULL)
            ORDER BY Contract_Type__c ASC NULLS LAST,
                    PL_Product_Types__c ASC NULLS LAST,
                    WL_Product_Types__c ASC NULLS LAST,
                    DeveloperName ASC
            LIMIT 1
        ];

        return configs.isEmpty() ? null : configs[0];
    }
    /**
    * @description wrapper to hold cluster data
    */
    public class GROUPEXPOSUREWRAPPER{
		public List<CLUSTER_WRAPPER> cluster{get;set;}
    }
    /**
    * @description wrapper to hold system validation errors
    */
    public class TRADELINE_FIELD_WRAPPER{
        /**Property to hold the aging */
        public Decimal current_dpd ;
        /**Property to hold the application number */
        public String application_number;
        /**Property to hold npa */
        public String npa;
		/**Property to hold entity type */        
        public String entity_type;
    }
    /**
    * @description wrapper to hold info related to customer
    */
    public class CLUSTER_WRAPPER{
        /**Property to hold the aging */
        public Decimal current_dpd;
        /**Property to hold the tradeline level field */
        public list<TRADELINE_FIELD_WRAPPER> tradeline_level_fields;
        /**Property to hold the cluster id */
        public Decimal cluster_id;
        /**Property to hold the bad debt flag*/
        public String bad_debt_flag;
    }


    public static String formatMultiSelectPicklist(List<String> values) {
        if (values == null) return null;
        return String.join(values, ';');
    }
    
     /**
    * @description wrapper to hold system validation errors
    */
    public class Validation{
        
        /*property for holding unique identifier*/
        public String error_code;
        
        /*property for description*/
        public String description;
        
    }
    
    /**
    * @description wrapper to hold ECC values like HPA Number, SOH and other values.
    */
    public class DataItem {
        public String HPA_NO;
        public Decimal SOH;
        public Decimal BILL1;
        public String PRDCTY;
        public Decimal FIN_AMOUNT;
    }
    
/** @description wrapper for output variable to RC Limit API */
    public class RCAPIResponse{
        public Decimal amount;
        public String dealer_Code;
        public String dealer_End_Date;
        public Integer rc_Updated;
        public Integer count;
        public Integer no_Of_Busi_Done;
        public Integer aging_Days;
        public Integer max_Allowable_Lmt_Dys;
        public Integer rc_Pending;
        public Decimal rc_Amt_Pending;
    }
    
    public class AssetDedupeAPIResponseWrapper {
        
        public ErrorWrapper error;
        public String status;  
    }
    
    public class ErrorWrapper {
        public String code;
        public List<MessageWrapper> messages;
    }
    
    public class MessageWrapper {
        public String errorMessage;
        public String contractNumbers;
    }
     
    
}