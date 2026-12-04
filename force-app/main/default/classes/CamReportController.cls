/**
** @author        Yogesh Aidasani
** @date          08/09/2023
** @description   This is a controller class for Cam Report VF Page
** Modification Log:
** Test class : CamReportController
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Yogesh               08/09/2023      Initial Version
** Pratik Patil         05/10/2026      MT-15897  Parivatan Changes 
**
*/
public with sharing class CamReportController {

	/**
	* @description To store the applicationId
	*/
	public String applicationId {get; set;}
	/**
	* @description To store the approval type
	*/
	public String approvalFlow {get; set;}

	/**
	* @description  Wrapper instance to fetch data
	*/
	public CamReportWrapper camReportDetails {get; set;}

    /**
	* @description fetch santionConditionList
	*/
    public List<Deviations_Conditions__c> sanctionConditionList{get;set;}
	
	/**
	* @description  Contructor
	*/
	public CamReportController(){
		applicationId = apexPages.currentPage().getParameters().get('id');
		approvalFlow = apexPages.currentPage().getParameters().get('approvalFlow');
        sanctionConditionList = new List<Deviations_Conditions__c>(); 
	}
	public List<Applicant__c> getApplicants(){
		List<Applicant__c> applicantList = [SELECT Id, Name, First_Name__c , Last_Name__c,Name_as_per_PAN__c,Age__c,Declared_Annual_Gross_Income__c,Scorecard_Outcome__c,Scorecard_Remarks__c,
												toLabel(Constitution__c),Applicant_Type__c, Gender__c, Marital_Status__c,Mobile_Number__c, Father_Name__c,Party_Relationship__c,Asset_Segment__c,Vehicle_Owned__c, Number_of_Loan_Free_Vehicles__c,
												toLabel(Customer_Segment__c),Existing_or_New_Customer__c, External_Fraud_Check_Score__c, Applicant_Full_Name__c,toLabel(Customer_Sub_Segment__c),Scorecard_Colour__c, ECC_Customer_Type__c,Entity_Type__c, Entity_Name__c,Representative_Mobile_Number__c ,toLabel(Industry__c),Nature_of_Business__c,Turnover__c,   
											toLabel(KYC_Mode__c),Name_as_per_DigiLocker__c,Name_as_per_Aadhaar__c,Full_Name_as_per_CKYC__c,BE_Deviation_Remark__c,Business_Stability_In_Years__c,Months_in_current_employment_business__c,Total_Employment__c,Residential_Status__c,toLabel(PSL_Category__c),toLabel(Customer_Type__c)
										FROM Applicant__c 
											WHERE Loan__c =:applicationId 
											AND Applicant_Type__c != :GlobalConstants.REFERENCE WITH SYSTEM_MODE  order by Applicant_type__c ];  
		return applicantList;
	}
        
	public void getWrapperData(){
        parentChildContractDetail parentChildDetail= new parentChildContractDetail();
		
		if(applicationId!=null){
			camReportDetails = new CamReportWrapper();
			List<Opportunity> loanApplicationList = [SELECT Id, Application_Number__c,Application_Id__c, DateTimeCreated__c, toLabel(Lead_Source_Type__c), toLabel(Lead_Source__c),toLabel(Lead_Sub_Source__c), Branch__r.Name, ABM_Name__c,MMFSL_Executive_Name__c,Dealer_Subvention__c, Credit_Days__c, Account.Name, Tenure__c, Sanctioned_Loan_Amount__c, Repayment_Mode__c,
														Branch__r.Branch_Flat__c, Branch__r.Branch_Address_Line_2__c, Branch__r.Branch_Address_Line_3__c, Branch__r.Branch_City__c,Branch__r.Branch_Pincode__c, Branch__r.Branch_Code__c, Number_of_Asset__c, Assets_to_be_Disbursed__c,
														Sector__c ,Branch__c,Gross_Asset_Cost__c, Gross_Finance_Amount__c,BRE_Trigger__c,Primary_Applicant__c, Primary_Applicant__r.Asset_Segment__c,Repayment_Account_From__c,Lead_Code_Name__c,Vehicle_Type__c,Process_for_the_Application__c,Source__c,Sherlock_Decision__c,Disbursement_To__c,
														Gross_LTV__c,Total_Add_on_Asset_Cost__c,Cumulative_Sanctioned_Loan_Amount__c,Loan_Asset_Cost__c,Asset_finance_Amount__c,Total_Add_On_Finance_Amount__c,Asset_LTV__c,Lead_Date__c,FOIR__c,toLabel(Contract_Type__c),BE_Code__c,ABM_Code__c,Repayment_Account_From__r.Name,Dealer_Recommendation__c,Vertical__c, Total_No_of_Units__c, Super_Vertical__c, Cumulative_Total_Asset_Cost__c, Cumulative_Total_Finance_Cost__c, Cumulative_Total_Charges__c  
													 FROM Opportunity 
													 WHERE Id =: applicationId WITH SYSTEM_MODE];
			List<Payout__c> payoutList  = [SELECT Id, Payout_Amount__c, Total_Salesman_Payout__c,Plough_Back__c,Net_Payout__c,Secondary_Lead_Source_Payout__c, Cumulative_Payout__c,Total_Payout__c  
										   FROM Payout__c 
										   WHERE Loan__c =: applicationId WITH SYSTEM_MODE];
			
			if(!loanApplicationList.isEmpty()){
                camReportDetails.loanApplication = loanApplicationList[0];
                list<Parent_Child_Contract_Detail__c> parentChildContractDetails=[SELECT Id,Vertical__c,Closure_Last_Repayment_Date__c,Sanctioned_Loan_Amount__c,
                                                                                  Customer_AIR__c,EMI__c,Is_Child__c,Loan_Application__r.Sanctioned_Loan_Amount__c,
                                                                                  Contract_Status__c,SOH_Paid__c,Customer_Segmentation__c,No_of_Pending_Installments__c,
                                                                                  Loan_Tenure__c,Frequency__c
                                                                                  FROM Parent_Child_Contract_Detail__c WHERE Loan_Application__c=:loanApplicationList[0].Id WITH SYSTEM_MODE];
                for(Parent_Child_Contract_Detail__c pccd:parentChildContractDetails){
                    if(!pccd.Is_Child__c){
                        parentChildDetail.parentContractVertical=pccd.Vertical__c;
                        parentChildDetail.parentContractStatus=pccd.Contract_Status__c;
                        parentChildDetail.ClosureDate=pccd.Closure_Last_Repayment_Date__c;
                        parentChildDetail.sohPaidPercentage=pccd.SOH_Paid__c;
                        parentChildDetail.parentLoanAMT=pccd.Sanctioned_Loan_Amount__c;
                        parentChildDetail.proposedLoanAmount= (pccd.Loan_Application__r.Sanctioned_Loan_Amount__c).setScale(0, RoundingMode.UP).intValue();
                        parentChildDetail.numberofEMIPaid=(pccd.Loan_Tenure__c != null && pccd.Frequency__c != null && pccd.No_of_Pending_Installments__c != null) ?(pccd.Loan_Tenure__c/(pccd.Frequency__c=='M'?1:(pccd.Frequency__c=='Q'?3:6)))-pccd.No_of_Pending_Installments__c:0;
                        parentChildDetail.customerClassification=pccd.Customer_Segmentation__c;
                        parentChildDetail.parentRunningEMI=pccd.EMI__c;
                        parentChildDetail.parentIRR=pccd.Customer_AIR__c;
                        parentChildDetail.parentAvgEMI=(pccd.SOH_Paid__c != null && pccd.No_of_Pending_Installments__c > 0 ) ? (pccd.SOH_Paid__c/pccd.No_of_Pending_Installments__c).setScale(0, RoundingMode.UP).intValue():0;
                    }
                    if(pccd.Is_Child__c){
                        parentChildDetail.childLoanAMT=pccd.Sanctioned_Loan_Amount__c;
                        parentChildDetail.childContractStatus=pccd.Contract_Status__c;
                        parentChildDetail.childSOHPaid=pccd.SOH_Paid__c;
                        parentChildDetail.linkedLoanEMI=pccd.EMI__c;
                    }
                }
                
                camReportDetails.vertical = loanApplicationList[0].Vertical__c;
                if(String.isNotBlank(camReportDetails.vertical) && String.isNotBlank(loanApplicationList[0].Sector__c)){
                    camReportDetails.vertical = camReportDetails.vertical + '/' + loanApplicationList[0].Sector__c;
                }else if(String.isBlank(camReportDetails.vertical) && String.isNotBlank(loanApplicationList[0].Sector__c)){
                    camReportDetails.vertical = loanApplicationList[0].Sector__c;
                }
                camReportDetails.sanctionAmount = loanApplicationList[0].Sanctioned_Loan_Amount__c;
				String branchAddress = '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Flat__c) ? loanApplicationList[0].Branch__r.Branch_Flat__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Address_Line_2__c) ?  ',' + loanApplicationList[0].Branch__r.Branch_Address_Line_2__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Address_Line_3__c) ?  ',' + loanApplicationList[0].Branch__r.Branch_Address_Line_3__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_City__c) ?  ',' + loanApplicationList[0].Branch__r.Branch_City__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Pincode__c) ?  '-' + loanApplicationList[0].Branch__r.Branch_Pincode__c : '';
				camReportDetails.branchAddress = branchAddress;
                camReportDetails.isPVCV = loanApplicationList[0].Primary_Applicant__r != null && loanApplicationList[0].Primary_Applicant__r.Asset_Segment__c == 'Load Carrying Vehicle (Eg: Super Carry / LMM / CV)' ? true : false;
				//camReportDetails.areaName = loanApplicationList[0].ABM_Name__c;
				Map<String,String> hierarchyMap = new  Map<String,String>();
				// List<User_Branch__c> userBranchList = [SELECT Id,name,Manager__r.name, Manager__r.Role_By_Job_Contract__c,Manager__r.Manager__r.Name,Manager__r.Manager__r.Role_By_Job_Contract__c 
				// 									   FROM User_Branch__c
				// 									   WHERE SAP_ID__c =:loanApplicationList[0].ABM_Code__c]; 
                hierarchyMap = ApprovalUtility.getApproverMap(loanApplicationList[0].BE_Code__c);
				System.debug('hierarchyMap:'+hierarchyMap);
				//if(!hierarchyMap.isEmpty()){
                    camReportDetails.dmName = hierarchyMap.get('DM');
                    camReportDetails.chName =  hierarchyMap.get('CH');
				//}

				List<Division__c> divisionList = [SELECT Id, Circle_Name__c, Division_Name__c,Area_Name__c 
												  FROM Division__c 
												  WHERE Branch__c =: loanApplicationList[0].Branch__c 
												  AND Vertical_Code__c =: loanApplicationList[0].Sector__c WITH SYSTEM_MODE];
				if(divisionList!=null && !divisionList.isEmpty()){
					camReportDetails.circleName = divisionList[0].Circle_Name__c;
					camReportDetails.divisionName = divisionList[0].Division_Name__c;
					camReportDetails.areaName = divisionList[0].Area_Name__c;
					
				}
				camReportDetails.grossLTV = loanApplicationList[0].Gross_LTV__c;
				camReportDetails.assetLTV = loanApplicationList[0].Asset_LTV__c;
			}
			
			if(payoutList!=null && !payoutList.isEmpty()){
                camReportDetails.payout = payoutList[0];
			}
			
			List<Applicant__c> applicants = getApplicants();
			

			camReportDetails.applicantMap = new Map<Id, ApplicantDetail>();
												
			List<Id> applicantIds = new List<Id>();
			
			if(!applicants.isEmpty()){
                camReportDetails.exposureDetail=getExposureDetail(applicants,camReportDetails.loanApplication);
                        
                for (Applicant__c app: applicants) {
                    if (!camReportDetails.exposureDetail.containskey(String.valueOf(app.Id))) {
                        camReportDetails.exposureDetail.put(String.valueOf(app.Id), new List<ExposureDetails>{});
                    }
                }
                camReportDetails.isExposureDetailAvailable=camReportDetails.exposureDetail.isEmpty();
                //Get Current Address Details
                Map<Id, Address__c> currentAddressList = getAddressDetails(applicants);
                Map<Id, Boolean> applicantFIwavierMap =getApplicantFIwavier(applicants);
                camReportDetails.applicantAddressMap = currentAddressList;
				For(Applicant__c app : applicants){
					if(app.Applicant_Type__c == GlobalConstants.APPLICANT){
						camReportDetails.customerName = String.isNotBlank(app.Applicant_Full_Name__c) ? app.Applicant_Full_Name__c.trim().replace('  ',' ') : '';
						camReportDetails.psl= 'No';
                        if(String.isNotBlank(app.PSL_Category__c) && app.PSL_Category__c != GlobalConstants.PSL_CATEGORY_NON_PSL){
							camReportDetails.psl=GlobalConstants.YES;
							camReportDetails.pslCategory = app.PSL_Category__c;
						}
					}
					applicantIds.add(app.Id);
                    ApplicantDetail applicantDetail = new ApplicantDetail();
                    applicantDetail.annualIncome = app.Declared_Annual_Gross_Income__c;
                    applicantDetail.fiWavier = applicantFIwavierMap.containsKey(app.Id) ? True : False;
                    camReportDetails.applicantMap.put(app.Id, applicantDetail);
				}
				
				// for BRE-2 alone we will fetch the details from applicant financials
				//if(loanApplicationList[0].BRE_Trigger__c == GlobalConstants.BRE_2){
				List<Applicant_Financials__c>  financialList = [SELECT Id, Annual_Income__c, Avg_Bank_Balance__c, Applicant__c,Average_Quarterly_Balance__c,
                                                                       Average_Salary__c, Net_Monthly_Salary__c 
																FROM Applicant_Financials__c
																WHERE Applicant__c in: applicantIds 
																AND Is_Active__c=true WITH SYSTEM_MODE];
				
				if(!financialList.isEmpty()){
					for(Applicant_Financials__c fin : financialList){
                        ApplicantDetail detail = getApplicantDetail(fin.Applicant__c);  
						if(fin.Average_Salary__c != null){
                            detail.avgMonthlySalary = fin.Average_Salary__c;
                        } 
                        if(fin.Annual_Income__c != null){
                            detail.annualIncome = fin.Annual_Income__c;
                        } 
                        if(fin.Avg_Bank_Balance__c!=null){
                            detail.averageBankBalance = fin.Avg_Bank_Balance__c;
                        }else{
                            detail.averageBankBalance = fin.Average_Quarterly_Balance__c; 
                        }   
                        if(fin.Net_Monthly_Salary__c != null){
                            detail.averageNetMonthlyIncome = fin.Net_Monthly_Salary__c;
                        }
                        
					}
				}
				//}// for BRE-2 we will fetch from viability template
				List<Viability_Template__c> viabilityList = [SELECT Id,Applicant__c,Annual_Salary_Income__c,Net_Annual_Income__c,Net_Income__c 
															 FROM Viability_Template__c 
															 WHERE Applicant__c in :applicants WITH SYSTEM_MODE];
				if(!viabilityList.isEmpty()){
					for(Viability_Template__c vt : viabilityList){
                        if(vt.Net_Income__c != null){
                            ApplicantDetail detail = getApplicantDetail(vt.Applicant__c);
                            detail.annualIncome += vt.Net_Income__c;
                        }
                    }
				}
				
				List<Bureau_Response__c> bureauList = [SELECT Id,Name,Credit_Score__c,Bureau_Score__c,Total_Current_Balance__c,Overdue_Amount__c, Total_Loan_Accounts__c, Active_Loan_Accounts__c,Settled_Writeoff_Accounts__c,Total_Exposure__c, Peak_Delay_Days__c, Applicant__c, Present_DPD__c   
													   FROM Bureau_Response__c 
													   WHERE Applicant__c in: applicants WITH SYSTEM_MODE]; 
				if(bureauList!=null && !bureauList.isEmpty()){
					
					camReportDetails.bureauMap = new Map<Id,Bureau_Response__c>();
					For(Bureau_Response__c bureau : bureauList)
                    {
                        camReportDetails.bureauMap.put(bureau.Applicant__c, bureau);
					}
					if(!camReportDetails.bureauMap.isEmpty()){
						camReportDetails.applicantKey = string.valueof(camReportDetails.bureauMap.keyset()).replace('{', '').replace('}', '');
					}
					
				}
				
				List<Query_Verification__c> addressList =[SELECT FI_Outcome__c,FI_Remarks__c,Applicant__c,Address__r.Address_Type__c 
														  FROM Query_Verification__c 
														  WHERE Applicant__c in :applicants WITH SYSTEM_MODE ORDER BY FI_Submission_Date__c DESC ];
				if(addressList!=null && !addressList.isEmpty()){
					
                    camReportDetails.addressMap = new Map<Id, List<AddressDetail>>();
					
					for(Query_Verification__c ad : addressList){
                        
                        if(camReportDetails.addressMap.containskey(ad.Applicant__c))
                        {
                            List<AddressDetail> AddressDetailList = camReportDetails.addressMap.get(ad.Applicant__c);
                            AddressDetailList.add(getAddressDetail(ad));
                        }else{
                            camReportDetails.addressMap.put(ad.Applicant__c,new List<AddressDetail>{getAddressDetail(ad)});
                        }
					}
					
					if(!camReportDetails.addressMap.isEmpty()){
						camReportDetails.addressApplicantKey = string.valueof(camReportDetails.addressMap.keyset()).replace('{', '').replace('}', '');
					}
					
				}
			}

			camReportDetails.comments = new List<Loan_Approval_Comments__c>();
			List<Loan_Approval_Comments__c> comments = [SELECT Id, From_User__r.Name , Comments__c,From_User_Level__c,CreatedDate,Action__c,Send_Back_Reason__c 
														FROM Loan_Approval_Comments__c 
														WHERE Loan__c =: applicationId 
														AND Approval__r.Type__c = :GlobalConstants.SANCTION
														WITH SYSTEM_MODE 
														ORDER BY CreatedDate DESC];
			if(!comments.isEmpty()){
                for(Loan_Approval_Comments__c approvalComment :comments){
                    camReportDetails.comments.add(approvalComment);
                }
			}
			
			List<Loan_Asset__c> loanAssets = [SELECT Id, Asset_Usage__c,Registration_type__c, Work_Order__c, Name, Manufacturing_Year__c,Asset_Cost__c, Asset_Finance_Amount__c,Dealer_Broker_Name__r.Name,Dealer_Broker_Code__c,Manufacturing_Month__c,Sub_Vertical__c,Add_on_Asset_Requirement__c,Registration_No__c,Disposal_Asset_Value__c,Soft_Valuation_amount__c,Hypothecated_To__c,Asset_Delivered__c,Subsidy_Approved__c,Subsidy_Scheme_Name__c,Subsidy_Eligibile_Amount__c, Asset_Deployment__c, Variant__r.Body_Type__c  
                                              FROM Loan_Asset__c 
                                              WHERE Loan__c =: applicationId WITH SYSTEM_MODE];
			if(!loanAssets.IsEmpty()){
                camReportDetails.loanAsset = loanAssets[0];
                parentChildDetail.assetRegistrationType=loanAssets[0].Registration_type__c != null ? loanAssets[0].Registration_type__c:'';
                
                camReportDetails.assetCost = loanAssets[0].Asset_cost__c;
				List<Valuation_Insurance__c> insuranceValuations = [Select Id,Registration_Number__c,Valuation_Type__c,Valuation_Date__c,Valuation_Amount__c,Insurance_declared_value__c,Policy_End_date__c,Number_of_Ownership__c,
                                                                    Insuarance_Available__c,  Policy_Expiring_Renewal_Option__c 
                                                                    FROM Valuation_Insurance__c 
                                                                    WHERE Loan_Asset__c =:loanAssets[0].Id AND
                                                                   		  Is_Active__c = true];
                
				if(!insuranceValuations.isEmpty()){
                    parentChildDetail.currentIDV = insuranceValuations[0].Insurance_declared_value__c != null? (insuranceValuations[0].Insurance_declared_value__c).setScale(0, RoundingMode.UP).intValue() : 0;
                    parentChildDetail.IDVofFinanceAmt=(parentChildDetail.proposedLoanAmount != null && insuranceValuations[0].Insurance_declared_value__c > 0) ? (parentChildDetail.proposedLoanAmount/insuranceValuations[0].Insurance_declared_value__c).setScale(0, RoundingMode.UP).intValue():0;
					camReportDetails.insuranceValuations = getInsuranceValuationsDetail(insuranceValuations);
                    camReportDetails.miblAvailable = isMIBLAvailable(loanApplicationList[0], insuranceValuations[0]) ? 'Y' : 'N';
				}
			}
			
			List<Add_On_Product__c> addOnProducts = [SELECT Id, Name, Add_On_Asset_Cost__c, Add_on_Funding_Amount__c,Premium__c 
													 FROM Add_On_Product__c 
													 WHERE Loan__c =: applicationId 
													 AND RecordType.Name!= : GlobalConstants.INSURANCE 
													 AND Add_to_Loan__c ='Yes' 
													 AND Is_Active__c =true WITH SYSTEM_MODE];
			
			List<Add_On_Product__c> insuranceProducts = [SELECT Id, Name, Add_On_Asset_Cost__c, Add_on_Funding_Amount__c, RecordType.Name,Premium__c 
														 FROM Add_On_Product__c 
														 WHERE Loan__c =: applicationId 
														 AND RecordType.Name =: GlobalConstants.INSURANCE 
														 AND Is_Active__c =true WITH SYSTEM_MODE];
			
			Decimal grossAssetCost = 0.0;
			if(!addOnProducts.isEmpty()){
				camReportDetails.addOnProducts = getAddOnAssetDetail(addOnProducts);
			}
			camReportDetails.Mas = 'No';
			camReportDetails.Mls = 'No';
			if(!insuranceProducts.isEmpty()){
				For(Add_On_Product__c prod : insuranceProducts){
					if(prod.Name == GlobalConstants.MAHINDRA_AROGYA_SURAKSHA){
						camReportDetails.Mas = 'Yes';
						camReportDetails.MasPremium = prod.Premium__c;
					}
					if(prod.Name == GlobalConstants.MAHINDRA_LOAN_SURAKSHA){
						camReportDetails.Mls = 'Yes';
						camReportDetails.MlsPremium = prod.Premium__c;
					} 
				}
			}
			grossAssetCost =  (loanApplicationList[0].Total_Add_on_Asset_Cost__c!=null ?loanApplicationList[0].Total_Add_on_Asset_Cost__c:0) + (loanApplicationList[0].Loan_Asset_Cost__c!=null ?loanApplicationList[0].Loan_Asset_Cost__c:0);
			camReportDetails.grossFinanceAmount = (loanApplicationList[0].Asset_finance_Amount__c + loanApplicationList[0].Total_Add_On_Finance_Amount__c)?.setScale(2);
			camReportDetails.grossAssetCost = grossAssetCost;
            camReportDetails.totalCharges = loanApplicationList[0].Cumulative_Total_Charges__c != NULL ? loanApplicationList[0].Cumulative_Total_Charges__c : 0;
			
			if(camReportDetails.assetCost != null && camReportDetails.assetCost != 0){
				camReportDetails.grossLTVonFinanceCost = ((camReportDetails.grossFinanceAmount / camReportDetails.assetCost) * 100)?.setScale(2);
			}
				
			List<BRE_Output__c> breList = [SELECT Id, Rate__c , Scheme_Name__c, Stamp_Duty__c, Processing_Fee__c, LTV__c,Installment_Final_EMI__c,Previous_Loan_Exposure__c,
										   Service_Charges__c,Documentation_Charge__c,Total__c,Assigned_PPG__c,Cash_Handling_Charges__c,
                                           M1_Customer__c, Pre_Approved__c, Pre_Approved_Amount__c, Pre_Qualified__c, Pre_Qualified_Amount__c,
                                           Pre_Approved_Validity__c, Pre_Qualified_Validity__c 
										   FROM BRE_Output__c
										   WHERE Loan__c =: applicationId and Final_BRE_Output__c = true WITH SYSTEM_MODE];
			if(!breList.isEmpty()){
                camReportDetails.breOutput = breList[0];
                parentChildDetail.proposedEMI = (breList[0].Installment_Final_EMI__c).setScale(0, RoundingMode.UP).intValue();
                parentChildDetail.IRRGAP=(breList[0].Rate__c > 0 && parentChildDetail.parentIRR != null) ?breList[0].Rate__c-parentChildDetail.parentIRR:0;
                parentChildDetail.higherEMI=(breList[0].Installment_Final_EMI__c != null && parentChildDetail.linkedLoanEMI >0 && parentChildDetail.parentRunningEMI > 0) ?breList[0].Installment_Final_EMI__c/(parentChildDetail.linkedLoanEMI+ parentChildDetail.parentRunningEMI):0;
                if(camReportDetails.breOutput.Cash_Handling_Charges__c == NULL){
                    List<Loan_Charge__c> cashHandlingCharge = new List<Loan_Charge__c>();
                    cashHandlingCharge = [SELECT Id, Charge_Amount__c 
                                          FROM Loan_Charge__c 
                                          WHERE Loan__c =: applicationId 
                                          	AND Name =: GlobalConstants.CASH_HANDLING
                                          	AND	Is_Active__c = TRUE];
                    if(!cashHandlingCharge.IsEmpty()){
                        camReportDetails.breOutput.Cash_Handling_Charges__c = cashHandlingCharge[0].Charge_Amount__c ;
                    }
                    
                }
                
				camReportDetails.schemeName = camReportDetails.breOutput.Assigned_PPG__c !=null ? camReportDetails.breOutput.Assigned_PPG__c : GlobalConstants.NOT_AVAILABLE;
				/*Decimal totalCharges;
				if(String.isNotBlank(approvalFlow) && approvalFlow == 'Sales'){
					totalCharges = ( camReportDetails.breOutput.Processing_Fee__c != null ?  camReportDetails.breOutput.Processing_Fee__c : 0 )
										+ ( camReportDetails.breOutput.Service_Charges__c != null ?  camReportDetails.breOutput.Service_Charges__c : 0 ) +
										+ ( camReportDetails.breOutput.Documentation_Charge__c != null ?  camReportDetails.breOutput.Documentation_Charge__c : 0 ) ;
				}else{
					totalCharges = camReportDetails.breOutput.Total__c;
				}
				camReportDetails.totalCharges = totalCharges;*/
				camreportDetails.totalExposure = camReportDetails.sanctionAmount!=null ? camReportDetails.sanctionAmount : 0;
				camreportDetails.totalExposure += camReportDetails.previousExposure!=null ? Decimal.valueof(camReportDetails.previousExposure) : 0;
			}
			
            camreportDetails.parentChildContractDetail=parentChildDetail;
                 
			List<Repayment_Detail__c> repaymentDetailList = [SELECT Id, Repayment_Frequency__c, installments__c,Bank_Rate__c,Installment_Mode__c, Tenure_in_months__c ,Moratorium_Days__c,Company_AIR__c,First_Installment_Month__c,Rate__c,
															 (SELECT Id,Amount__c FROM Repayment_Schedules__r WHERE Is_Active__c = TRUE ORDER BY Installment_Number__c ASC) 
															 FROM Repayment_Detail__c 
															 WHERE Loan_Application__c =: applicationId 
															 WITH SYSTEM_MODE
															 ORDER BY CreatedDate Desc];
            
			if(!repaymentDetailList.isEmpty()){
                
                camReportDetails.repaymentDetail = repaymentDetailList[0];
				if(camReportDetails.repaymentDetail.Installment_Mode__c == GlobalConstants.INSTALLMENT_MODE_ADVANCE){
						camReportDetails.numberOfEMI = camReportDetails.repaymentDetail.installments__c > 0 ? camReportDetails.repaymentDetail.installments__c - 1 : camReportDetails.repaymentDetail.installments__c;        
				}else{
						camReportDetails.numberOfEMI = camReportDetails.repaymentDetail.installments__c;
				}
				List<Repayment_Schedule__c> repaymentScheduleList = camReportDetails.repaymentDetail.Repayment_Schedules__r;
				if(!repaymentScheduleList.isEmpty()){
						if(repaymentScheduleList.size() > 1){
								camReportDetails.EMI = repaymentScheduleList[1].Amount__c;
						}else{
								camReportDetails.EMI = repaymentScheduleList[0].Amount__c;
						}
				}
				
			} else {
                camReportDetails.repaymentDetail = new Repayment_Detail__c();
            }
			
			List<Approval__c> loanApprovalList = [SELECT Offered_Annual_Interest_Rate__c,Approved_Annual_Interest_Rate__c,Approver__c,
													 Requested_Annual_Interest_Rate__c,L1_Reviewed_CAM_Report_On__c,Approval_Status__c
												  FROM Approval__c 
												  WHERE loan__c =: applicationId 
												  AND Type__c =:GlobalConstants.SANCTION
												  WITH SYSTEM_MODE
												  order by CreatedDate desc LIMIT 1];
			if(!loanApprovalList.isEmpty()){
				
				updateApproval(loanApprovalList);
				
				camReportDetails.schemeAIR = loanApprovalList[0].Offered_Annual_Interest_Rate__c;
				Integer approvalSize = loanApprovalList.size();
				camReportDetails.offeredAIR = loanApprovalList[approvalSize-1].Approved_Annual_Interest_Rate__c != null ? loanApprovalList[approvalSize-1].Approved_Annual_Interest_Rate__c : loanApprovalList[approvalSize-1].Requested_Annual_Interest_Rate__c;
			}
			else if(camReportDetails.breOutput !=null){
				camReportDetails.schemeAIR = camReportDetails.breOutput.Rate__c;
				camReportDetails.offeredAIR = camReportDetails.breOutput.Rate__c;
			}
			
			if(camReportDetails.breOutput !=null){
                Map<Id, Deviations_Conditions__c> mapOfDeviatinCondtions = new Map<Id, Deviations_Conditions__c>();
				List<Deviations_Conditions__c> listOfDeviatinCondtions =new List<Deviations_Conditions__c>();
				List<DeviationDetail> listOfNonApplicantDeviations =new List<DeviationDetail>();
                camReportDetails.deviationConditionMap = new Map<Id, List<DeviationDetail>>();
                camReportDetails.bredeviationCountMap = new Map<Id, BREDeviations>();
					
				mapOfDeviatinCondtions = new Map<Id, Deviations_Conditions__c>([SELECT Id, Deviation_Code__c, Description__c, Approving_Authority_Level__c,Credit_Approving_Authority_Level__c, Approval__c,Approval__r.Type__c,Applicant__r.Is_Repayment_Applicant__c,
												  BE_Remarks__c,Type__c,Applicant__c,Tolabel(Type_of_Deviation__c),BRE_Output__r.BE_Remarks_for_Deviation__c,Applicant__r.BE_Deviation_Remark__c
										   FROM Deviations_Conditions__c 
										   WHERE Is_Active__c = True 
										   AND Loan__c = :applicationId 
										   AND Is_Valid_Deviation__c = true
										   AND (Approval__r.Type__c = 'Sanction' OR Approval__r.Type__c = 'Pre-DO Approval')
										   WITH SYSTEM_MODE
										   ORDER BY Approval__r.Type__c,Type_of_Deviation__c ASC, Credit_Approving_Authority_Level__c,Approving_Authority_Level__c  DESC NULLS LAST]);
				if(!mapOfDeviatinCondtions.isEmpty()){  
                    List<DeviationWrapper> devWrapper = new List<DeviationWrapper>();
                    for(Deviations_Conditions__c devitionRec :mapOfDeviatinCondtions.values())   {
                        devWrapper.add(new DeviationWrapper(devitionRec.Id, devitionRec.Approval__r.Type__c,devitionRec.Type_of_Deviation__c,devitionRec.Credit_Approving_Authority_Level__c,devitionRec.Approving_Authority_Level__c ));
                    }
                    devWrapper.sort();
                    for(DeviationWrapper devRec : devWrapper){
                        listOfDeviatinCondtions.add(mapOfDeviatinCondtions.get(devRec.Id));
                    }
					for(Deviations_Conditions__c devitionRec :listOfDeviatinCondtions){
						if(devitionRec.Type__c =='Deviation'){
							if(devitionRec.Applicant__c == null){
                                listOfNonApplicantDeviations.add(getDeviationDetail(devitionRec));
								if(camReportDetails.bredeviationCountMap.containskey(loanApplicationList[0].Primary_Applicant__c) && devitionRec.Type_of_Deviation__c == 'BRE Deviation')
								{
                                    BREDeviations bredev = camReportDetails.bredeviationCountMap.get(loanApplicationList[0].Primary_Applicant__c);
                                    bredev.deviationCount = bredev.deviationCount+1;
									camReportDetails.bredeviationCountMap.put(loanApplicationList[0].Primary_Applicant__c,bredev);
								}else if(devitionRec.Type_of_Deviation__c == 'BRE Deviation'){
                                    BREDeviations bredev = new BREDeviations();
                                    bredev.deviationCount = 1;
									camReportDetails.bredeviationCountMap.put(loanApplicationList[0].Primary_Applicant__c,bredev);
								}
							}else{
								if(camReportDetails.deviationConditionMap.containskey(devitionRec.Applicant__c))
								{
                                    List<DeviationDetail> deviationConditionsList = camReportDetails.deviationConditionMap.get(devitionRec.Applicant__c);
									deviationConditionsList.add(getDeviationDetail(devitionRec));
								}else{
                                    camReportDetails.deviationConditionMap.put(devitionRec.Applicant__c,new List<DeviationDetail>{getDeviationDetail(devitionRec)});
								}
								if(camReportDetails.bredeviationCountMap.containskey(devitionRec.Applicant__c) && devitionRec.Type_of_Deviation__c == 'BRE Deviation')
								{
                                    BREDeviations bredev = camReportDetails.bredeviationCountMap.get(devitionRec.Applicant__c);
                                    bredev.deviationCount = bredev.deviationCount+1;
									camReportDetails.bredeviationCountMap.put(devitionRec.Applicant__c,bredev);
								}else if(devitionRec.Type_of_Deviation__c == 'BRE Deviation'){
                                    BREDeviations bredev = new BREDeviations();
                                    bredev.deviationCount = 1;
									camReportDetails.bredeviationCountMap.put(devitionRec.Applicant__c,bredev);
								}
							}
						} else{
                            sanctionConditionList.add(devitionRec);
                        }
					}
				}
                for(Document_Checklist__c docChecklist : [SELECT Id,Name,Document_Name__c,Approving_Authority_Level__c,Deferral_Comments__c,Applicant__c 
                                                          FROM Document_Checklist__c 
                                                          WHERE Deferred__c=true
                                                          AND Loan__c =: applicationId
                                                          AND Deviations_Conditions__c Not In :listOfDeviatinCondtions
                                                          WITH SYSTEM_MODE])
                {
                    if(docChecklist.Applicant__c == null)
                    {
                        DeviationDetail deviDetail = new DeviationDetail();
                        deviDetail.typeofDeviation = GlobalConstants.DEFERRAL;
                        deviDetail.description = docChecklist.Document_Name__c;
                        deviDetail.approvingAuthorityLevel = docChecklist.Approving_Authority_Level__c;
                        deviDetail.BERemarks = docChecklist.Deferral_Comments__c;
                        listOfNonApplicantDeviations.add(deviDetail);
                    }else{
                        if(camReportDetails.deviationConditionMap.containskey(docChecklist.Applicant__c))
                        {
                            DeviationDetail deviDetail = new DeviationDetail();
                            deviDetail.typeofDeviation = GlobalConstants.DEFERRAL;
                            deviDetail.description = docChecklist.Document_Name__c;
                            deviDetail.approvingAuthorityLevel = docChecklist.Approving_Authority_Level__c;
                            deviDetail.BERemarks = docChecklist.Deferral_Comments__c;
                            List<DeviationDetail> deviationConditionsList = camReportDetails.deviationConditionMap.get(docChecklist.Applicant__c);
                            deviationConditionsList.add(deviDetail);
                        }else{
                            DeviationDetail deviDetail = new DeviationDetail();
                            deviDetail.typeofDeviation = GlobalConstants.DEFERRAL;
                            deviDetail.description = docChecklist.Document_Name__c;
                            deviDetail.approvingAuthorityLevel = docChecklist.Approving_Authority_Level__c;
                            deviDetail.BERemarks = docChecklist.Deferral_Comments__c;
                            camReportDetails.deviationConditionMap.put(docChecklist.Applicant__c,new List<DeviationDetail>{deviDetail});
                        }
                    }
                }
				if(!listOfNonApplicantDeviations.isEmpty() && loanApplicationList[0].Primary_Applicant__c !=null && camReportDetails.deviationConditionMap.containskey(loanApplicationList[0].Primary_Applicant__c)){
					List<DeviationDetail> deviationConditionsList = camReportDetails.deviationConditionMap.get(loanApplicationList[0].Primary_Applicant__c);
					deviationConditionsList.addall(listOfNonApplicantDeviations);
				}else if(!listOfNonApplicantDeviations.isEmpty() && loanApplicationList[0].Primary_Applicant__c !=null && !camReportDetails.deviationConditionMap.containskey(loanApplicationList[0].Primary_Applicant__c)){
					camReportDetails.deviationConditionMap.put(loanApplicationList[0].Primary_Applicant__c,listOfNonApplicantDeviations);
				}
			}
            // Build a list-based view for the page to avoid map index usage in VF
            List<ApplicantDisplay> applicantDisplayList = new List<ApplicantDisplay>();
            for (Applicant__c app : applicants) {
                ApplicantDisplay display = new ApplicantDisplay();
                display.applicant = app;
                display.applicantDetail = camReportDetails.applicantMap != null && camReportDetails.applicantMap.containsKey(app.Id) ? camReportDetails.applicantMap.get(app.Id) : new ApplicantDetail();
                display.currentAddress = camReportDetails.applicantAddressMap != null ? camReportDetails.applicantAddressMap.get(app.Id) : null;
                display.fiAddressDetails = camReportDetails.addressMap != null && camReportDetails.addressMap.containsKey(app.Id) ? camReportDetails.addressMap.get(app.Id) : new List<AddressDetail>();
                display.bureau = camReportDetails.bureauMap != null ? camReportDetails.bureauMap.get(app.Id) : null;
                display.deviations = camReportDetails.deviationConditionMap != null && camReportDetails.deviationConditionMap.containsKey(app.Id) ? camReportDetails.deviationConditionMap.get(app.Id) : new List<DeviationDetail>();
                display.breDeviationCount = camReportDetails.breDeviationCountMap != null && camReportDetails.breDeviationCountMap.containsKey(app.Id) ? camReportDetails.breDeviationCountMap.get(app.Id).deviationCount : 0;
                display.fiWaiver = camReportDetails.applicantMap != null && camReportDetails.applicantMap.containsKey(app.Id) ? camReportDetails.applicantMap.get(app.Id).fiWavier : false;
                display.exposureDetail = camReportDetails.exposureDetail != null && camReportDetails.exposureDetail.containsKey(app.Id) ? camReportDetails.exposureDetail.get(app.Id) : new List<ExposureDetails>();
                
                applicantDisplayList.add(display);
            }
            camReportDetails.applicantDisplayList = applicantDisplayList;
		}
	}  
    /**
     * This wrapper class will be used to compare the deviation condition.
     */
    public class DeviationWrapper implements Comparable {
        String id ;
        String approverType;
        String typeOfDeviation;
        String creditLevel;
        String salesLevel;
        public DeviationWrapper(String id,String approverType,String typeOfDeviation,String creditLevel,String salesLevel){
            this.id = id;
            this.approverType = approverType;
            this.typeOfDeviation = typeOfDeviation;
            this.creditLevel = creditLevel;
            this.salesLevel = salesLevel;
        }
        public Integer compareTo(Object compareTo) 
        {
            DeviationWrapper deviationWrapperInstance = (DeviationWrapper) compareTo;
            if (approverType == deviationWrapperInstance.approverType && typeOfDeviation ==  deviationWrapperInstance.typeOfDeviation) {
                if(String.IsEmpty(creditLevel) && String.IsEmpty(deviationWrapperInstance.creditLevel)){
                    if(String.IsEmpty(salesLevel) && String.IsEmpty(deviationWrapperInstance.salesLevel)){
                        return 0;
                    } else if(String.IsEmpty(salesLevel)){
                        return 1;
                    } else if(String.IsEmpty(deviationWrapperInstance.salesLevel)){
                        return -1;
                    } else if(salesLevel >= deviationWrapperInstance.salesLevel){
                        return -1;
                    } else if(salesLevel < deviationWrapperInstance.salesLevel){
                        return 1;
                    } else {
                        return 0;
                    }
                } else if(String.IsEmpty(creditLevel)){
                    return 1;
                } else if(String.IsEmpty(deviationWrapperInstance.creditLevel)){
                    return -1;
                } else if(creditLevel >= deviationWrapperInstance.creditLevel){
                    return -1;
                } else if(creditLevel < deviationWrapperInstance.creditLevel){
                    return 1;
                } else {
                    return 0;
                }
            }  else {
                return 0;
            }    
        }      
    }
    /**
    * @description method to update L1_Reviewed_CAM_Report_On__c on Approval when CAM Report is viewed.
    * @params List<Approval__c> 
    */
    public void updateApproval(List<Approval__c> loanApprovalList){
        List<Approval__c> pendingLoanApprovalList = new List<Approval__c>();
        for(Approval__c objApproval : loanApprovalList)
        {
            if(userInfo.getUserId() == objApproval.Approver__c && objApproval.Approval_Status__c == 'Submitted')
            {
                objApproval.L1_Reviewed_CAM_Report_On__c = system.now();
                pendingLoanApprovalList.add(objApproval);
            }
        }
        if(!pendingLoanApprovalList.isEmpty())
        {
            update as system pendingLoanApprovalList;
        }
    }
    public Double offset{get{
        TimeZone tz = UserInfo.getTimeZone();
        //Milliseconds to Day
        return tz.getOffset(DateTime.now()) / (1000 * 3600 * 24.0);
    }}
    
    /**
    * @description This method is used to return applicant Instance
    * @param applicantId
    * @return ApplicantDetail 
    */
    private ApplicantDetail getApplicantDetail(Id applicantId){
        ApplicantDetail detail = new ApplicantDetail();
        if(camReportDetails.applicantMap.containskey(applicantId)){
            detail = camReportDetails.applicantMap.get(applicantId);
        }
        else{ 
            camReportDetails.applicantMap.put(applicantId, detail); 
        } 
        return detail;
    }
    /**
    * @description This method is used to return Deviation Instance
    * @param Deviations_Conditions__c
    * @return DeviationDetail 
    */
    private DeviationDetail getDeviationDetail(Deviations_Conditions__c devitionRec){
        
        DeviationDetail deviDetail = new DeviationDetail();
        deviDetail.typeofDeviation = devitionRec.Type_of_Deviation__c;
        deviDetail.description = devitionRec.Description__c;
        deviDetail.approvingAuthorityLevel = devitionRec.Approving_Authority_Level__c;
        deviDetail.creditApprovingAuthorityLevel = devitionRec.Credit_Approving_Authority_Level__c;
        deviDetail.BEDeviationRemark = devitionRec.Applicant__r.BE_Deviation_Remark__c;
        deviDetail.BERemarks = devitionRec.BE_Remarks__c;
        deviDetail.Type = devitionRec.Approval__r.Type__c;
        return deviDetail;
    }
    /**
    * @description This method is used to return Address Instance
    * @param Query_Verification__c
    * @return AddressDetail 
    */
    private AddressDetail getAddressDetail(Query_Verification__c address){
        
        AddressDetail addDetail = new AddressDetail();
        addDetail.addressType = address.Address__r.Address_Type__c;
        addDetail.FIOutcome = address.FI_Outcome__c;
        addDetail.FIRemarks = address.FI_Remarks__c;
        return addDetail;
    }
    /**
    * @description This method is used to return List of Insurance Valuation Instances
    * @param List<Valuation_Insurance__c>
    * @return List<InsuranceValuationsDetail> 
    */
    private List<InsuranceValuationsDetail> getInsuranceValuationsDetail(List<Valuation_Insurance__c> insuranceValuations){
        
        List<InsuranceValuationsDetail> InsuranceValuationList = new List<InsuranceValuationsDetail>();
        for(Valuation_Insurance__c valuation : insuranceValuations){
            InsuranceValuationsDetail insuranceDetail = new InsuranceValuationsDetail();
            insuranceDetail.valuationType = valuation.Valuation_Type__c;
            insuranceDetail.valuationDate = valuation.Valuation_Date__c;
            insuranceDetail.valuationAmount = valuation.Valuation_Amount__c;
            insuranceDetail.insuranceDeclaredValue = valuation.Insurance_declared_value__c;
            insuranceDetail.policyEndDate = valuation.Policy_End_date__c;
            insuranceDetail.numberofOwnership = valuation.Number_of_Ownership__c;
            InsuranceValuationList.add(insuranceDetail);
        }
        return InsuranceValuationList;
    }
    /**
    * @description This method is used to return List of Insurance Valuation Instances
    * @param List<Add_On_Product__c>
    * @return List<AddOnAssetDetail> 
    */
    private List<AddOnAssetDetail> getAddOnAssetDetail(List<Add_On_Product__c> addonProducts){
        
        List<AddOnAssetDetail> addOnAssetList = new List<AddOnAssetDetail>();
        for(Add_On_Product__c Prod : addonProducts){
            AddOnAssetDetail addOnAsset = new AddOnAssetDetail();
            addOnAsset.addOnAsset = Prod.Name;
            addOnAsset.addOnAssetCost = Prod.Add_On_Asset_Cost__c;
            addOnAsset.addOnFundingAmount = Prod.Add_on_Funding_Amount__c;
            addOnAssetList.add(addOnAsset);
            camReportDetails.cumulativeMLSPremium = 0;
            if(prod.Name == GlobalConstants.MAHINDRA_LOAN_SURAKSHA && prod.Premium__c != null){
                // If number of asset to be disbursed is not null then multiply by premium
                // otherwise multiply number of units by premium
                Decimal multiplier = 0;
                if(camReportDetails.loanApplication.Assets_to_be_Disbursed__c != null){
                    multiplier = camReportDetails.loanApplication.Assets_to_be_Disbursed__c;
                } else if(camReportDetails.loanApplication.Total_No_of_Units__c != null){
                    multiplier = camReportDetails.loanApplication.Total_No_of_Units__c;
                }
                camReportDetails.cumulativeMLSPremium = (multiplier * prod.Premium__c);
            }
        }
        return addOnAssetList;
    }

    /**
    * @description This method is used fetch address details related to Applicant Current Address
    * @param List<Applicant__c>
    * @return List<AddOnAssetDetail> 
    */
    private Map<Id, Address__c> getAddressDetails(List<Applicant__c> applicantList){
        Map<Id, Address__c> addressMap = new Map<Id, Address__c>();
        List<Id> applicantIds = new List<Id>();
        List<Address__c> addressList = new List<Address__c>();    
        for(Applicant__c applicant : applicantList){
            if(!addressMap.containsKey(applicant.Id)){
                addressMap.put(applicant.Id, null);
            }
            applicantIds.add(applicant.Id);
        }
        if(applicantIds.size() > 0){
            addressList = [SELECT Id, Ownership__c, Applicant__c,No_of_Years_in_Current_Address__c,No_of_Months_in_Current_Address__c FROM Address__c WHERE Applicant__c IN :applicantIds AND Address_Type__c =: GlobalConstants.CURRENT_ADDRESS_TYPE WITH SYSTEM_MODE];
            for(Address__c address : addressList){
                if(addressMap.containsKey(address.Applicant__c)){
                    addressMap.put(address.Applicant__c, address);
                }
            }
        }
        return addressMap;
    }

    /**
     * @description This method returns the Boolean Signifying if Mibl is available or not
     * @author Deepesh Bansal | 13-01-2025
     * @return Boolean
     * @param loanApplication
     **/
    public Boolean isMIBLAvailable(Opportunity loanApplication, Valuation_Insurance__c valuationInsuranceRecord){
        List<String> applicableContractTypes = new List<String>{GlobalConstants.LOAN_CONTRACT_TYPE_SALE_PURCHASE_LBL,
                                                                GlobalConstants.LOAN_CONTRACT_TYPE_EXTERNAL_REFINANCE_LBL,
                                                                GlobalConstants.LOAN_CONTRACT_TYPE_INTERNAL_BT_REFINANCE_LBL};
        Boolean resultBoolean = false;
        if(applicableContractTypes.contains(loanApplication.Contract_Type__c) && valuationInsuranceRecord != null){
            if(valuationInsuranceRecord.Insuarance_Available__c == GlobalConstants.YES && valuationInsuranceRecord.Policy_Expiring_Renewal_Option__c == GlobalConstants.POLICY_WITH_MIBL_INSURANCE){
                resultBoolean = true;
            }
        }
        return resultBoolean;
    }
    
    /**
     * @description This method returns the Boolean if Fi wavier is marked on address
     * @author Krishna Chandra Talluri | 27-05-2025
     * @return Map<Id, Boolean>
     * @param List<Applicant__c>
     **/
    public Map<Id,Boolean> getApplicantFIwavier(List<Applicant__c> applicantsList) {
        Map<Id,Boolean> fiWavierMap =new Map<Id, Boolean>();
        List<Address__c> addressList = new List<Address__c>();
        addressList =[SELECT Id,FI_Waiver__c,Applicant__c FROM Address__c WHERE Applicant__c IN :applicantsList AND FI_Waiver__c =true];
        if(!addressList.isEmpty()){
            for(Address__c addressRec: addressList){
                fiWavierMap.put(addressRec.Applicant__c,addressRec.FI_Waiver__c);
            }
        }
        return fiWavierMap;
    }
     /**
     * @description This method returns the Internal Exposure Detail
     * @author Mukund Mundada | 31-10-2025
     * @return Map<Id, Boolean>
     * @param List<Applicant__c>
     **/
    public Map<Id,List<ExposureDetails>> getExposureDetail(List<Applicant__c> applicantsList, Opportunity loanApplication) {
        Map<Id,List<ExposureDetails>> exposureDetailMap =new Map<Id, List<ExposureDetails>>();
        List<ExposureDetails> exposureDetails=new List<ExposureDetails>();
        List<AggregateResult> exposureDetailList=[SELECT 
                                                            Vertical__c,Applicant__c,
                                                            COUNT(Id) totalContracts,
                                                            SUM(Finance_Amount__c) totalFinanceAmount,
                                                            SUM(POS_Principle_o_s__c) POS,
                                                            SUM(Total_Receivable__c)totalOverdueValue,
                                                            SUM(Outstanding_Amount__c)proposedLoan,
                                                            SUM(Finance_Amount__c) grossExposure
                                                            FROM Dedupe_Contract_Detail__c WHERE Applicant__c IN :applicantsList
                                                            GROUP BY Vertical__c,Applicant__c
                                                            ORDER BY Vertical__c];
        List<AggregateResult> liveCounts = [SELECT Vertical__c, COUNT(Id) liveCount
                                            FROM Dedupe_Contract_Detail__c
                                            WHERE Applicant__c IN :applicantsList
                                            AND Contract_Status__c = 'L'
                                            GROUP BY Vertical__c
                                           ];
        Map<String, Integer> liveCountMap = new Map<String, Integer>();
        for (AggregateResult ar : liveCounts) {
            liveCountMap.put((String)ar.get('Vertical__c'), (Integer)ar.get('liveCount'));
        }
        if(!exposureDetailList.isEmpty()){
            for(AggregateResult result: exposureDetailList){
                ExposureDetails exposureDetail= new ExposureDetails();
                exposureDetail.applicant= String.valueOf(result.get('Applicant__c'));
                exposureDetail.vertical= String.valueOf(result.get('Vertical__c'));
                exposureDetail.grossExposure= result.get('grossExposure') != null ? Integer.valueOf(result.get('grossExposure')):0;
                exposureDetail.POS = result.get('POS') != null ? Integer.valueOf(result.get('POS')): 0; 
                exposureDetail.totalOverdueValue=result.get('totalOverdueValue') != null? Integer.valueOf(result.get('totalOverdueValue')): 0;
                exposureDetail.liveContracts=result.get('Vertical__c') != null ? liveCountMap.get(String.valueOf(result.get('Vertical__c'))): 0;
                exposureDetail.proposedLoan= result.get('Vertical__c') == loanApplication.Sector__c ? Integer.valueOf(loanApplication.Sanctioned_Loan_Amount__c): 0;
                exposureDetail.totalExposure= (exposureDetail.proposedLoan != null ? exposureDetail.proposedLoan : 0) + (exposureDetail.POS != null ? exposureDetail.POS : 0);
                exposureDetails.add(exposureDetail);
            }
            
            for(ExposureDetails ed: exposureDetails){
                if(exposureDetailMap.containsKey(ed.applicant)){
                    exposureDetailMap.get(ed.applicant).add(ed);
                }else{
                    list<ExposureDetails> eds=new list<ExposureDetails>();
                    eds.add(ed);
        			exposureDetailMap.put(ed.applicant,eds);
                }
            }
            for (Id accId : exposureDetailMap.keySet()) {
                List<ExposureDetails> detailsList = exposureDetailMap.get(accId);
                Boolean hasVertical = false;
                
                // Check if FES exists
                for (ExposureDetails ed : detailsList) {
                    if ( ed.vertical== loanApplication.Sector__c) {
                        hasVertical = true;
                        break;
                    }
                }
                // If not found, add blank record (vertical = loanApplication.vertical)
                if (!hasVertical) {
                    ExposureDetails blankRec = new ExposureDetails();
                    blankRec.vertical = loanApplication.Sector__c;
                    blankRec.proposedLoan=loanApplication.Sanctioned_Loan_Amount__c;
                    blankRec.totalExposure=loanApplication.Sanctioned_Loan_Amount__c;
                    detailsList.add(blankRec);
                }
                // Put back in map (optional, list reference already updated)
                exposureDetailMap.put(accId, detailsList);
            }
            for (String key : exposureDetailMap.keySet()) {
                decimal sumOfTotalExposure=0;
                for (ExposureDetails keyValue :exposureDetailMap.get(key)){
                    if(keyValue != null && keyValue.totalExposure != null){
                    	sumOfTotalExposure+=keyValue.totalExposure;
                    }
                }
                ExposureDetails exposureDetail= new ExposureDetails();
                exposureDetail.vertical= 'Wheels Exposure';
                exposureDetail.totalExposure= sumOfTotalExposure ;
                exposureDetailMap.get(key).add(exposureDetail);
            }
        }
        return exposureDetailMap;
    }
    
    public class ApplicantDetail{
        public Decimal avgMonthlySalary{get;set;}
        public Decimal annualIncome{get;set;}
        public Decimal averageBankBalance{get;set;}
        public Decimal averageNetMonthlyIncome{get;set;}
        public Boolean fiWavier{get;set;}
        
        public ApplicantDetail(){ 
            avgMonthlySalary = null; 
            annualIncome= null;
            averageBankBalance = null;
            averageNetMonthlyIncome = null;
            fiWavier = false;
        }
    }
    public class DeviationDetail{
		public String typeofDeviation{get;set;}
		public String description{get;set;}
		public String approvingAuthorityLevel{get;set;}
		public String BEDeviationRemark{get;set;}
		public String BERemarks{get;set;}
		public String Type{get;set;}
        public String creditApprovingAuthorityLevel{get;set;}
         
	}
	public class BREDeviations{
		public Integer deviationCount{get;set;}
	}
	public class AddressDetail{
		public String addressType{get;set;}
		public String FIOutcome{get;set;}
		public String FIRemarks{get;set;}
	} 
    public class InsuranceValuationsDetail{
		public String valuationType{get;set;}
		public Date valuationDate{get;set;}
		public Decimal valuationAmount{get;set;}
        public Decimal insuranceDeclaredValue{get;set;}
        public Date policyEndDate{get;set;}
        public Decimal numberofOwnership{get;set;}
	} 
    public class AddOnAssetDetail{
		public String addOnAsset{get;set;}
		public Decimal addOnAssetCost{get;set;}
		public Decimal addOnFundingAmount{get;set;}
	}
    public class ExposureDetails{
		public String vertical{get;set;}
		public String applicant{get;set;}
		public Decimal grossExposure{get;set;}
		public Decimal POS{get;set;}
		public Decimal totalOverdueValue{get;set;}
		public Decimal liveContracts{get;set;}
		public Decimal proposedLoan{get;set;}
		public Decimal totalExposure{get;set;}
	}
    public class parentChildContractDetail{
		public String parentContractVertical{get;set;}
		public date ClosureDate{get;set;}
		public String parentContractStatus{get;set;}
		public Decimal sohPaidPercentage{get;set;}
		public Decimal parentLoanAMT{get;set;}
		public Decimal proposedLoanAmount{get;set;}
		public Decimal currentIDV{get;set;}
		public Decimal IDVofFinanceAmt{get;set;}
		public Decimal numberofEMIPaid{get;set;}
		public String assetRegistrationType{get;set;}
		public Decimal parentIRR{get;set;}
		public Decimal IRRGAP{get;set;}
		public Decimal parentRunningEMI{get;set;}
		public Decimal parentAvgEMI{get;set;}
		public Decimal linkedLoanEMI{get;set;}
		public Decimal proposedEMI{get;set;}
		public Decimal higherEMI{get;set;}
		public String customerClassification{get;set;}
		public Decimal childLoanAMT{get;set;}
		public String childContractStatus{get;set;}
		public Decimal childSOHPaid{get;set;}
	}
    public Class CamReportWrapper{
        /**
        * @description loanApplication
        * @return Opportunity 
        */
        public Opportunity loanApplication  {get; set;}
        /**
        * @description 	parentChildContractDetail
        * @return 	parentChildContractDetail 
        */
        public parentChildContractDetail parentChildContractDetail  {get; set;}
        /**
        * @description repaymentDetail
        * @return Repayment_Detail__c 
        */
        public Repayment_Detail__c repaymentDetail {get; set;}
        /**
        * @description loanAsset
        * @return Loan_Asset__c 
        */
        public Loan_Asset__c loanAsset {get; set;}
        /**
        * @description payout
        * @return Payout__c 
        */
        public Payout__c payout {get; set;}
        /**
        * @description breOutput
        * @return BRE_Output__c 
        */
        public BRE_Output__c breOutput {get; set;}
        /**
        * @description customerName
        * @return String 
        */
		public string customerName  {get; set;}
        /**
        * @description Vertical
        * @return String 
        */        
			public String Vertical {get; set;}
        /**
        * @description chName
        * @return String 
        */        
			public String chName {get; set;}
        /**
        * @description dmName
        * @return String 
        */        
			public String dmName {get; set;}
        /**
        * @description psl
        * @return String 
        */        
			public String psl {get; set;}
        /**
        * @description pslCategory
        * @return String 
        */        
			public String pslCategory {get; set;}
        /**
        * @description assetCost
        * @return Decimal 
        */        
			public Decimal assetCost {get; set;}
        /**
        * @description grossAssetCost
        * @return Decimal 
        */        
			public Decimal grossAssetCost {get; set;}
        /**
        * @description grossFinanceAmount
        * @return Decimal 
        */        
			public Decimal grossFinanceAmount {get; set;}
        /**
        * @description schemeAIR
        * @return Decimal 
        */        
			public Decimal schemeAIR {get; set;}
        /**
        * @description schemeName
        * @return String 
        */        
			public String schemeName {get; set;}
        /**
        * @description sanctionAmount
        * @return Decimal 
        */        
			public Decimal sanctionAmount {get; set;}
        /**
        * @description totalCharges
        * @return Decimal 
        */        
			public Decimal totalCharges {get; set;}
        /**
        * @description moratoriumDays
        * @return Decimal 
        */        
            public Decimal moratoriumDays {get; set;}
        /**
        * @description numberOfEMI
        * @return Decimal 
        */        
			public Decimal numberOfEMI {get; set;}
        /**
        * @description Mas
        * @return String 
        */        
			public String Mas {get; set;}
        /**
        * @description Mls
        * @return String 
        */        
			public String Mls {get; set;}
        /**
        * @description MasPremium
        * @return Decimal 
        */        
			public Decimal MasPremium {get; set;}
        /**
        * @description MlsPremium
        * @return Decimal 
        */        
			public Decimal MlsPremium {get; set;}
        /**
        * @description assetLTV
        * @return Decimal 
        */        
			public Decimal assetLTV {get; set;}
        /**
        * @description offeredAIR
        * @return Decimal 
        */        
			public Decimal offeredAIR {get; set;} 
        /**
        * @description branchAddress
        * @return String 
        */        
			public String branchAddress {get; set;}
        /**
        * @description circleName
        * @return String 
        */        
			public String circleName {get; set;}
        /**
        * @description divisionName
        * @return String 
        */        
			public String divisionName {get; set;}
        /**
        * @description areaName
        * @return String 
        */        
			public String areaName {get; set;}
        /**
        * @description EMI
        * @return Decimal 
        */        
			public Decimal EMI {get; set;}
        /**
        * @description applicantKey
        * @return String 
        */        
			public string applicantKey{get;set;}
        /**
        * @description grossLTV
        * @return Decimal 
        */        
			public Decimal grossLTV {get; set;}
        /**
        * @description grossLTVonFinanceCost
        * @return Decimal 
        */        
			public Decimal grossLTVonFinanceCost {get; set;}
        /**
        * @description previousExposure
        * @return String 
        */        
			public String previousExposure {get; set;}
        /**
        * @description totalExposure
        * @return Decimal 
        */        
			public Decimal totalExposure {get; set;}
        /**
        * @description vtApplicantKey
        * @return String 
        */        
			// public string vtApplicantKey{get;set;}
        /**
        * @description bankApplicantKey
        * @return String 
        */        
			public String bankApplicantKey {get; set;}
        /**
        * @description incomeApplicantKey
        * @return String 
        */         
			public String incomeApplicantKey {get; set;}
        /**
        * @description addressApplicantKey
        * @return String 
        */        
			public String addressApplicantKey {get; set;}
        /**
        * @description incomeMap
        * @return Map 
        */
			public Map<Id,String> incomeMap {get; set;}
        /**
        * @description bankBalanceMap
        * @return Map 
        */        
			public Map<Id,String> bankBalanceMap {get; set;}
        /**
        * @description bureauMap
        * @return Map 
        */        
			public Map<Id, Bureau_Response__c> bureauMap {get; set;}
        /**
        * @description comments
        * @return List 
        */        
			public List<Loan_Approval_Comments__c> comments {get; set;}
        /**
        * @description addOnProducts
        * @return List 
        */        
			public List<AddOnAssetDetail> addOnProducts {get; set;}
        /**
        * @description cumulative MLS premium across all insurance add-ons
        * @return Decimal
        */
            public Decimal cumulativeMLSPremium {get; set;}
                    
            /**
        * @description insuranceValuations
        * @return List 
        */        
			public List<InsuranceValuationsDetail> insuranceValuations {get; set;}
        /**
        * @description addressMap
        * @return Map 
        */        
			public Map<Id, List<AddressDetail>> addressMap {get; set;}
		/**
        * @description deviationConditionMap
        * @return Map 
        */        
			public Map<Id,List<DeviationDetail>> deviationConditionMap {get; set;}
		/**
        * @description breDeviationCountMap
        * @return Map 
        */        
			public Map<Id,BREDeviations> breDeviationCountMap {get; set;}
        /**
        * @description applicantMap
        * @return Map 
        */
        	public Map<Id,ApplicantDetail> applicantMap{get;set;}
        /**    
        * @description applicantMap
        * @return Map 
        */
        public Map<Id,Address__c> applicantAddressMap{get;set;}
        /**    
        * @description ExposureDetailsMap
        * @return Map 
        */
        public Map<Id,List<ExposureDetails>> exposureDetail{get;set;}
        /**    
        * @description isExposureDetailAvailable
        * @return Boolean 
        */
        public Boolean isExposureDetailAvailable{get;set;}
        /**
        * @description miblAvailable
        * @return String 
        */
        public String miblAvailable  {get; set;}
         /**
        * @description PVCV
        * @return Boolean 
        */
		public Boolean isPVCV  {get; set;}
        /**
        * @description applicantDisplayList - flattened view for VF (avoids map index usage)
        * @return List<ApplicantDisplay>
        */
        public List<ApplicantDisplay> applicantDisplayList {get; set;}
	}
    public class ApplicantDisplay{
        public Applicant__c applicant {get;set;}
        public ApplicantDetail applicantDetail {get;set;}
        public Address__c currentAddress {get;set;}
        public List<AddressDetail> fiAddressDetails {get;set;}
        public Bureau_Response__c bureau {get;set;}
        public List<DeviationDetail> deviations {get;set;}
        public Integer breDeviationCount {get;set;}
        public Boolean fiWaiver {get;set;}
        public List<ExposureDetails> exposureDetail{get;set;}
        public ApplicantDisplay(){
            fiAddressDetails = new List<AddressDetail>();
            deviations = new List<DeviationDetail>();
            exposureDetail = new List<ExposureDetails>();
            breDeviationCount = 0;
            fiWaiver = false;
        }
    }
}