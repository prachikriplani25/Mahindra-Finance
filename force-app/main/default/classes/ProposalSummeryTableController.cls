/**
* @author Nikhil Kulakrni
* @date 15/10/2024
* @testclass ProposalSummeryTableControllerTest
* @description Class written to control the logic to save praposal Summery Tables.
**/
public without sharing class ProposalSummeryTableController {
	
    /**
* @description Used to save the proposal summary table
* @param requestedValues 
* @param approvalId 
* @return Boolean
*/
    @AuraEnabled
    public static Boolean saveData(List<String> requestedValues, String approvalId) {
        boolean returnFlag = false;
        Boolean blnSanctionedLoanAmount = false;
        try{
            List<Approval__c> lstApproval = new List<Approval__c>();
            if(!String.isblank(approvalId)){
                lstApproval = [Select Id,Loan__c ,Approval_Status__c,Type__c from Approval__c where Id=:approvalId WITH USER_MODE ORDER BY CREATEDDATE DESC LIMIT 1 ];
                if(lstApproval != null && !lstApproval.isEmpty()){
                    List<Loan_Asset__c> lstLoanAsset =new  List<Loan_Asset__c>();
                    lstLoanAsset = ApprovalUtility.getLoanAssetData(lstApproval[0].Loan__c);
                    if(lstLoanAsset != null && !lstLoanAsset.isEmpty()){
                        for(String strValue : requestedValues){
                            List<String> strItem = strValue.split(',');
                            if(strItem[0] == GlobalConstants.SANCTIONED_LOAN && (strItem[1]!='' ) && strItem[1]!='undefined' && strItem[1]!=null){
                                if(Decimal.valueOf(strItem[1]) < 0 || Decimal.valueOf(strItem[1]) > lstLoanAsset[0].Asset_Cost__c){
                                    blnSanctionedLoanAmount = true;
                                    returnFlag =  true;
                                }
                            }
                            if(blnSanctionedLoanAmount == false)
                            {
                                string value =   '';
                                if(strItem.size()> 1 ){
                                    value =  strItem[1].contains('%') ? String.valueof(strItem[1]).replace('%','') : strItem[1];
                                }
                                Decimal decValue = value != '' &&  value != 'null' &&  value != null ? Decimal.valueOf(value) : null;
                                if(strItem[0] == GlobalConstants.TENURE){
                                    lstApproval[0].Approved_Tenure__c =  decValue;
                                }
                                else if(strItem[0] == GlobalConstants.LTV){
                                    lstApproval[0].Approved_LTV__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.AIR){
                                    lstApproval[0].Approved_Annual_Interest_Rate__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.PROCESSING_CHARGES ){
                                    lstApproval[0].Approved_Processing_Charges__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.DOCUMENTATION_CHARGES){
                                    lstApproval[0].Approved_Documentation_Charges__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.STAMP_DUTY){
                                    lstApproval[0].Approved_Stamp_Duty_fees__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.SANCTIONED_LOAN){
                                    lstApproval[0].Approved_Sanctioned_Loan_Amount__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.SERVICE_CHARGES){
                                    lstApproval[0].Approved_Service_Charges__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.CASE_HANDLING_CHARGE){ 
                                    lstApproval[0].Approved_Cash_Handling_Charge__c = decValue;
                                } 
                                else if(strItem[0] == GlobalConstants.VALUATION_CHARGES){
                                    lstApproval[0].Approved_Valuation_Charges__c = decValue;
                                }
                                else if(strItem[0] == GlobalConstants.TOTAL_CHARGES){
                                    lstApproval[0].Total_Approved_Charges__c = decValue;
                                }
                                
                                returnFlag =  true;
                                
                            }
                        }
                        update as user  lstApproval;
                    }
                }    
            }
            return returnFlag;
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            system.debug(ex.getMessage()+ex.getLineNumber());
            throw new AuraHandledException(ex.getMessage());
        }
    }
    
    
    /**
* @description Used to save the Ratios table
* @param requestedRatioValues 
* @param approvalId 
* @return Boolean
*/
    @AuraEnabled
    public static Boolean saveRatiosData(List<String> requestedRatioValues, String approvalId) {
        try{
            Approval__c objApproval = new Approval__c();
            objApproval.Id = approvalId;
            for(String strValue : requestedRatioValues)
            {
                List<String> strItem = strValue.split(',');
                if((strItem[1]!='' ) && strItem[1]!='undefined' && strItem[1]!=null)
                {
                    string ratioType = strItem[0];
                    if(GlobalConstants.FREE_FLEET.equals(ratioType)){
                        objApproval.Free_to_Fleet_Ratio_FFR__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.PRE_FUNDING.equals(ratioType)){
                        objApproval.Pre_funding_Fleet_addition_in_12_month__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.MAX_VEHICLES.equals(ratioType)){
                        objApproval.Maximum_Vehicles_Funded__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.CASH_ACCRUAL.equals(ratioType)){
                        objApproval.Cash_Accrual_PAT_Norms__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.DEBT_EQUITY.equals(ratioType)){
                        objApproval.Debt_Equity__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.CURRENT_RATIO.equals(ratioType)){
                        objApproval.Current_Ratio__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.LIQUIDITY_RATIO.equals(ratioType)){
                        objApproval.Liquidity_Ratio__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.INTEREST_COVERAGE.equals(ratioType)){
                        objApproval.Interest_Coverage_Ratio__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.DEBT_SERVICE.equals(ratioType)){
                        objApproval.Debt_Service_Coverage_Ratio__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.NET_PROFIT.equals(ratioType)){
                        objApproval.Net_Profit_2_years__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.NET_WORTH.equals(ratioType)){
                        objApproval.Net_Worth_to_Net_Sales__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.FIXED_ASSET.equals(ratioType)){
                        objApproval.Fixed_Asset_Turnover_Ratio__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.TOTAL_ASSET.equals(ratioType)){
                        objApproval.Total_Asset_Turnover_Ratio__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.RETURN_TO_CAPITAL.equals(ratioType)){
                        objApproval.Return_to_Capital_Employed__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.FREE_ASSETS.equals(ratioType)){
                        objApproval.Free_Assets_to_Total_Assets__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.LEVERAGE.equals(ratioType)){
                        objApproval.Leverage__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.DEBTOR_TURNOVER.equals(ratioType)){
                        objApproval.Debtor_Turnover_Days__c = Decimal.valueOf(strItem[1]);
                    }
                    else if(GlobalConstants.CREDITOR_TURNOVER.equals(ratioType)){
                        objApproval.Creditor_Turnover_Days__c = Decimal.valueOf(strItem[1]);
                    }
                }
            }
            update as system objApproval;
            return true;
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * description get Repayment details
     * @param loanId
     * @return List<Repayment_Detail__c>
     */
    @AuraEnabled
    public static List<Repayment_Detail__c> displayRepaymentDetails(string loanId){
        List<Repayment_Detail__c> repaymentList;
        try{
            repaymentList = [SELECT id,Bank_Rate__c,Loan_Application__c,Repayment_Frequency__c  FROM Repayment_Detail__c WHERE Loan_Application__c = :loanId];
        }catch(Exception ex){
            System.debug('Exception : '+ex.getMessage()+' line no :'+ex.getLineNumber());
        }
        return repaymentList;
    }

    /**
     * description get Repayment details
     * @param loanId
     * @return List<Repayment_Detail__c>
     */
    @AuraEnabled
    public static List<Repayment_Schedule__c> displayRepaymentSchedulesDetails(Id repayDetailId){
        List<Repayment_Schedule__c> repaymentScheduleList;
        try{
            repaymentScheduleList = [SELECT Id,Amount__c ,Installment_Number__c FROM Repayment_Schedule__c WHERE Repayment_Detail__c =: repayDetailId ORDER BY CreatedDate DESC];
        }catch(Exception ex){
            System.debug('Exception : '+ex.getMessage()+' line no :'+ex.getLineNumber());
        }
        return repaymentScheduleList;
    }

    /**
     * description get Deviations and Conditions
     * @param loanId
     * @return List<Deviations_Conditions__c>
     */
    @AuraEnabled
    public static List<Deviations_Conditions__c> getDCDetails(string loanId){
        List<Deviations_Conditions__c> devCondList;
        try{
            devCondList = [SELECT id,OAS_Approval_Id__c FROM Deviations_Conditions__c WHERE Is_Active__c = true AND Is_Valid_Deviation__c = true AND OAS_Approval_Id__c != null AND Loan__c = :loanId];
        }catch(Exception ex){
            System.debug('Exception : '+ex.getMessage()+' line no :'+ex.getLineNumber());
        }
        return devCondList;
    }


    /**
     * description get valuation and Insurance details
     * @param loanId
     * @return List<Repayment_Detail__c>
     */
    @AuraEnabled
    public static List<Valuation_Insurance__c> getValuationAndInsurance(string loanAssetId){
        List<Valuation_Insurance__c> valuationInsuranceList;
        try{
            valuationInsuranceList = [SELECT Id,Number_of_Ownership__c,Valuation_Amount__c,Insurance_declared_value__c,Loan_Asset__c FROM Valuation_Insurance__c WHERE Loan_Asset__c = :loanAssetId  AND Is_Active__c = true WITH SYSTEM_MODE];
        }catch(Exception ex){
            System.debug('Exception : '+ex.getMessage()+' line no :'+ex.getLineNumber());
        }
        return valuationInsuranceList;
    }

/** 
    * @description Display Additional Parametes
    * @param loanId
    */
    @AuraEnabled
    public static string displayAdditionalParameters(string loanId){
        List<ColumnWrapper> columnInfo = new List<ColumnWrapper>();
        List<recordsWrapper> recInfo = new List<recordsWrapper>();
        parametersWrapper paramInfo = new parametersWrapper();
        Integer maxCount = 1;
        Decimal annualEMIAmount = 0;
        boolean isPersonalLoan = false;
        try{
        List<Opportunity> oppo = ApprovalUtility.getOpportunityList(loanId);
        if(!oppo.isEmpty()){
            isPersonalLoan = oppo[0].Sector__c == GlobalConstants.BPL_SECTOR ? true : false;
        }
        if(isPersonalLoan){
            paramInfo = displayAdditionalParametersPersonalLoan(oppo[0]);
        }else{
            List<Loan_Asset__c> loanAsset = ApprovalUtility.getLoanAssetData(loanId);
            List<BRE_Output__c> breOutput = ApprovalUtility.getBreOutputData(loanId);
            List<Repayment_Detail__c> repay = displayRepaymentDetails(loanId);
            List<Repayment_Schedule__c> repaySchedules = new List<Repayment_Schedule__c>();
            List<Valuation_Insurance__c> ValuationAndInsurance;
            List<Deviations_Conditions__c> DeviationConditions = getDCDetails(loanId);
            if(!loanAsset.IsEmpty()){
                ValuationAndInsurance = getValuationAndInsurance(loanAsset[0].Id);
            }
            columnInfo.add(prepareColumnInfo('Name','label','text',false));
            columnInfo.add(prepareColumnInfo('value','value','text',false));   
            if(!DeviationConditions.IsEmpty()){
                recInfo.add(prepareRecordInfo('OAS Approval Id',DeviationConditions[0].OAS_Approval_Id__c));
            }     
            if(!loanAsset.IsEmpty()){
                recInfo.add(prepareRecordInfo('Asset Name',loanAsset[0].Name)); 
                recInfo.add(prepareRecordInfo('Manufacturing month & Year',String.valueOf(loanAsset[0].Manufacturing_Month_Year__c == null ? '' :loanAsset[0].Manufacturing_Month_Year__c)));
            }
            if(!oppo.IsEmpty()){
                recInfo.add(prepareRecordInfo('Number of Assets',String.valueOf(oppo[0].Total_No_of_Units__c == null ? 1 : oppo[0].Total_No_of_Units__c)));
                recInfo.add(prepareRecordInfo('Loan Amount',String.valueOf(oppo[0].Sanctioned_Loan_Amount__c == null ? 0 : oppo[0].Sanctioned_Loan_Amount__c)));
                recInfo.add(prepareRecordInfo('BRE Trigger',String.valueOf(oppo[0]?.BRE_Trigger__c  == null ? '' : oppo[0]?.BRE_Trigger__c)));
                recInfo.add(prepareRecordInfo('Gross asset cost',String.valueOf(oppo[0]?.Gross_Asset_Cost__c == null ? 0 : oppo[0]?.Gross_Asset_Cost__c)));
                recInfo.add(prepareRecordInfo('Repayment account from', String.valueOf(oppo[0].Repayment_Account_From__r?.Applicant_Full_Name__c) == null ? '' : (String)String.valueOf(oppo[0].Repayment_Account_From__r.Applicant_Full_Name__c)));
                    if(loanAsset.IsEmpty() == false && oppo[0].Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_NEW){
                        if(ValuationAndInsurance.IsEmpty() == false){
                    recInfo.add(prepareRecordInfo('IDV',String.valueOf(ValuationAndInsurance[0].Insurance_declared_value__c == null ? 0 :ValuationAndInsurance[0].Insurance_declared_value__c)));    
                }
                        Loan_Asset__c currentLoanAsset = loanAsset[0];
                    
                        recInfo.add(prepareRecordInfo('IBB value',String.valueOf(currentLoanAsset.IBB_Valuation__c  == null ? '' :currentLoanAsset.IBB_Valuation__c)));
                        if(oppo[0].Sector__c == GlobalConstants.VEHICLE_TYPE_TRACTOR && oppo[0].Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_USED){
                            recInfo.add(prepareRecordInfo('No. of Hrs',String.valueOf(currentLoanAsset.Odometer_Reading_hrs__c  == null ? '' :currentLoanAsset.Odometer_Reading_hrs__c)));    
                        }else{
                            recInfo.add(prepareRecordInfo('No. of Kms',String.valueOf(currentLoanAsset.Odometer_Reading_kms__c  == null ? '' :currentLoanAsset.Odometer_Reading_kms__c)));
                        }
                        recInfo.add(prepareRecordInfo('Hypothecated to',String.valueOf(currentLoanAsset.Hypothecated_To__c == null ? '' :currentLoanAsset.Hypothecated_To__c)));
                        recInfo.add(prepareRecordInfo('Usage of the Asset',String.valueOf(currentLoanAsset.Asset_Usage__c  == null ? '' :currentLoanAsset.Asset_Usage__c)));
                    }
                if(loanAsset.IsEmpty() == false && oppo[0].Contract_Type__c == GlobalConstants.LOAN_CONTRACT_TYPE_NEW){
                    recInfo.add(prepareRecordInfo('Add on requirement',String.valueOf(loanAsset[0].Add_on_Asset_Requirement__c == null ? '' :loanAsset[0].Add_on_Asset_Requirement__c)));
                    }
                if((loanAsset.IsEmpty() == false && ValuationAndInsurance.IsEmpty() == false) && oppo[0].Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_NEW  && (oppo[0].Vehicle_Type__c == GlobalConstants.VEHICLE_TYPE_TRACTOR || oppo[0].Vehicle_Type__c == GlobalConstants.VEHICLE_TYPE_POCL)) {
                    recInfo.add(prepareRecordInfo('Valuation Amount',String.valueOf(ValuationAndInsurance[0].Valuation_Amount__c == null ? 0 :ValuationAndInsurance[0].Valuation_Amount__c)));// not equal to new valuation and insurance - valuation amount 	Valuation_Amount__c - idv = Insurance_declared_value__c
                    recInfo.add(prepareRecordInfo('Serial No.',String.valueOf(ValuationAndInsurance[0].Number_of_Ownership__c  == null ? 0 :ValuationAndInsurance[0].Number_of_Ownership__c)));// not equal to new valuation and insurance - valuation amount 	Valuation_Amount__c - idv = Insurance_declared_value__c
                }
                if(!breOutput.isEmpty()){
                    recInfo.add(prepareRecordInfo('Scheme',breOutput[0].Assigned_PPG__c));
                }
                if(!repay.isEmpty()){
                    recInfo.add(prepareRecordInfo('Bank Rate',String.valueOf(repay[0].Bank_Rate__c == null ? 0 : repay[0].Bank_Rate__c)));
                   // if(oppo[0].Contract_Type__c != GlobalConstants.LOAN_CONTRACT_TYPE_NEW){
                        recInfo.add(prepareRecordInfo('Frequency',String.valueOf(repay[0].Repayment_Frequency__c == null ? '' : repay[0].Repayment_Frequency__c)));
                  //  }
                    repaySchedules = displayRepaymentSchedulesDetails(repay[0].Id);
                    if(repay[0].Repayment_Frequency__c == GlobalConstants.MONTHLY_REAYMENT_FREQUENCY){
                        maxCount = 12;
                    }else if(repay[0].Repayment_Frequency__c == GlobalConstants.QUARTERLY_REAYMENT_FREQUENCY){
                        maxCount = 4;
                    }else if(repay[0].Repayment_Frequency__c == GlobalConstants.HALF_YEARLY_REAYMENT_FREQUENCY){
                        maxCount = 2;
                    }
                    for(Repayment_Schedule__c tempRepaySchedules : repaySchedules){
                        if(tempRepaySchedules.Installment_Number__c <= maxCount){
                            annualEMIAmount = annualEMIAmount + tempRepaySchedules.Amount__c;
                        }
                    }
                    recInfo.add(prepareRecordInfo('Annual installment Amount',String.valueOf(annualEMIAmount)));
                }
                
                
            }
        
        paramInfo.columnInfo = columnInfo;
        paramInfo.records = recInfo;
        }
    
        }catch(Exception ex){
           System.debug('Exception : '+ex.getMessage()+' line no :'+ex.getLineNumber());
        }
        return JSON.serialize(paramInfo);
    }

    /** 
    * @description Display Additional Parametes
    * @param oppo
    */
    @AuraEnabled
    public static parametersWrapper displayAdditionalParametersPersonalLoan(Opportunity oppo){
        List<ColumnWrapper> columnInfo = new List<ColumnWrapper>();
        List<recordsWrapper> recInfo = new List<recordsWrapper>();
        parametersWrapper paramInfo = new parametersWrapper();
        Integer maxCount = 1;
        Decimal annualEMIAmount = 0;
            List<BRE_Output__c> breOutput = ApprovalUtility.getBreOutputData(oppo.Id);
            List<Repayment_Detail__c> repay = displayRepaymentDetails(oppo.Id);
            List<Repayment_Schedule__c> repaySchedules = new List<Repayment_Schedule__c>();
            
            columnInfo.add(prepareColumnInfo('Name','label','text',false));
            columnInfo.add(prepareColumnInfo('value','value','text',false));       
           
            if(oppo != null){
                recInfo.add(prepareRecordInfo('Loan Amount',String.valueOf(oppo.Sanctioned_Loan_Amount__c == null ? 0 : oppo.Sanctioned_Loan_Amount__c)));
                recInfo.add(prepareRecordInfo('BRE Trigger',String.valueOf(oppo?.BRE_Trigger__c  == null ? '' : oppo?.BRE_Trigger__c)));
                recInfo.add(prepareRecordInfo('Gross asset cost',String.valueOf(oppo?.Gross_Asset_Cost__c == null ? 0 : oppo?.Gross_Asset_Cost__c)));
                    
                
                if(!breOutput.isEmpty()){
                    recInfo.add(prepareRecordInfo('Scheme',breOutput[0].Assigned_PPG__c));
                }
                if(!repay.isEmpty()){
                    recInfo.add(prepareRecordInfo('Bank Rate',String.valueOf(repay[0].Bank_Rate__c == null ? 0 : repay[0].Bank_Rate__c)));
                    recInfo.add(prepareRecordInfo('Frequency',String.valueOf(repay[0].Repayment_Frequency__c == null ? '' : repay[0].Repayment_Frequency__c)));
                    repaySchedules = displayRepaymentSchedulesDetails(repay[0].Id);
                    if(repay[0].Repayment_Frequency__c == GlobalConstants.MONTHLY_REAYMENT_FREQUENCY){
                        maxCount = 12;
                    }else if(repay[0].Repayment_Frequency__c == GlobalConstants.QUARTERLY_REAYMENT_FREQUENCY){
                        maxCount = 4;
                    }else if(repay[0].Repayment_Frequency__c == GlobalConstants.HALF_YEARLY_REAYMENT_FREQUENCY){
                        maxCount = 2;
                    }
                    for(Repayment_Schedule__c tempRepaySchedules : repaySchedules){
                        if(tempRepaySchedules.Installment_Number__c <= maxCount){
                            annualEMIAmount = annualEMIAmount + tempRepaySchedules.Amount__c;
                        }
                    }
                    recInfo.add(prepareRecordInfo('Annual installment Amount',String.valueOf(annualEMIAmount)));
                }
                
                
            }
        
        paramInfo.columnInfo = columnInfo;
        paramInfo.records = recInfo;
        
        return paramInfo;
    }

    /** 
    * @description prepareColumnInfo
    * @param config
    * @return ColumnWrapper
    */
    private static ColumnWrapper prepareColumnInfo(string label,string fieldName, string type,boolean editable) {
        ColumnWrapper wrap = new ColumnWrapper();
        wrap.label = label;
        wrap.fieldName = fieldName;
        wrap.type = type;
        wrap.editable = editable;
        return wrap;
    }

    /** 
    * @description prepareColumnInfo
    * @param label
    * @param value
    * @return ColumnWrapper
    */
    private static recordsWrapper prepareRecordInfo(string label,string value) {
        recordsWrapper rec1 = new recordsWrapper();
        rec1.label = label;
        rec1.value = value;
        return rec1;
    }

/** 
    * @description displayAdditionalParamets
    * @param columnInfo
    * @param records
    */

    public class parametersWrapper {
        public List<ColumnWrapper> columnInfo;
        public List<recordsWrapper> records;
    }
/** 
    * @description ColumnWrapper
    * @param label
    * @param fieldName
    * @param type
    * @param editable
    */

    public class ColumnWrapper {
        public String label;
        public String fieldName;
        public String type;
        public Boolean editable;
    }

    public class recordsWrapper{
        public string label;
        public string value;
    }
}