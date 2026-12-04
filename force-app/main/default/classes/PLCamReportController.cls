/**
** @author        Mukund
** @date          20/05/2026
** @description   This is a controller class for Cam Report VF Page
** Modification Log:
** Test class : PLCamReportController
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Mukund               20/05/2026      Initial Version
**
*/
public with sharing class PLCamReportController {

	/**
	* @description To store the applicationId
	*/
	public String applicationId {get; set;}

	/**
	* @description  Wrapper instance to fetch data
	*/
	public CamReportWrapper camReportDetails {get; set;}
	
	/**
	* @description  Contructor
	*/
	public PLCamReportController(){
		applicationId = apexPages.currentPage().getParameters().get('id');
	}
    
	public List<Applicant__c> getApplicants(){
		List<Applicant__c> applicantList = [SELECT Id, Name, First_Name__c , Last_Name__c,Name_as_per_PAN__c,Age__c,Declared_Annual_Gross_Income__c,
                                            Scorecard_Outcome__c,Scorecard_Remarks__c,toLabel(Constitution__c),Applicant_Type__c, Gender__c, 
                                            Marital_Status__c,Mobile_Number__c, Father_Name__c,Party_Relationship__c,Asset_Segment__c,
                                            Vehicle_Owned__c, Number_of_Loan_Free_Vehicles__c,toLabel(Customer_Segment__c),Existing_or_New_Customer__c, 
                                            External_Fraud_Check_Score__c, Applicant_Full_Name__c,toLabel(Customer_Sub_Segment__c),Scorecard_Colour__c,
                                            ECC_Customer_Type__c,Entity_Type__c, Entity_Name__c,Representative_Mobile_Number__c ,toLabel(Industry__c),
                                            Nature_of_Business__c,Turnover__c,toLabel(KYC_Mode__c),Name_as_per_DigiLocker__c,Name_as_per_Aadhaar__c,
                                            Full_Name_as_per_CKYC__c,BE_Deviation_Remark__c,Business_Stability_In_Years__c,
                                            Months_in_current_employment_business__c,Total_Employment__c,Residential_Status__c,toLabel(PSL_Category__c),
                                            Education_Qualification__c,Company_Name__c,Stability_Proof__c,Posidex_Output__c,toLabel(Customer_Type__c),
                                            (SELECT Id,Business_Name__c,Group_Company_Name__c,Joining_Date__c,Industry__c,Industry_Sub_Type__c,
                                             Grade_And_Employee_ID__c,Business_Vintage__c,Business_Start_Date__c,Total_Work_Experience__c,
                                             Designation__c, Previous_Org_Name_And_Designation__c FROM Personal_Discussions__r LIMIT 1)
											FROM Applicant__c 
											WHERE Loan__c =:applicationId WITH SYSTEM_MODE]; 
		return applicantList;
	}
        
	public void getWrapperData(){
		
		if(applicationId!=null){
			camReportDetails = new CamReportWrapper();
            
            // Local maps to hold intermediate data, avoiding viewstate bloat
            Map<Id, ApplicantDetail> applicantMap = new Map<Id, ApplicantDetail>();
            Map<Id, List<AddressDetail>> addressMap = new Map<Id, List<AddressDetail>>();
            Map<Id, List<DeviationDetail>> deviationConditionMap = new Map<Id, List<DeviationDetail>>();
            Map<Id, Integer> breDeviationCountMap = new Map<Id, Integer>();
            Map<Id, Bureau_Response__c> bureauMap = new Map<Id, Bureau_Response__c>();
            
			List<Opportunity> loanApplicationList = [SELECT Id, Application_Id__c, DateTimeCreated__c, toLabel(Lead_Source_Type__c), 
                                                     toLabel(Lead_Source__c), Branch__r.Name, ABM_Name__c, MMFSL_Executive_Name__c, 
                                                     Tenure__c, Sanctioned_Loan_Amount__c, Repayment_Mode__c,
                                                     Branch__r.Branch_Flat__c, Branch__r.Branch_Address_Line_2__c, Branch__r.Branch_Address_Line_3__c, 
                                                     Branch__r.Branch_City__c,Branch__r.Branch_Pincode__c, Branch__r.Branch_Code__c, 
                                                     Sector__c, Branch__c, BRE_Trigger__c, Primary_Applicant__c,
                                                     Lead_Date__c, FOIR__c, toLabel(Contract_Type__c), BE_Code__c, ABM_Code__c,
                                                     PL_Product_Type__c, Cumulative_Total_Charges__c, Sub_Program__c, 
                                                     FCU_Status__c, FCU_Sampler_Remarks__c, Requested_Loan_Amount__c, EMI_Frequency__c,
                                                     Cumulative_Sanctioned_Loan_Amount__c,
                                                     (SELECT id, Name, End_Use_of_Loan__c FROM Personal_Discussions__r)
													 FROM Opportunity 
													 WHERE Id =: applicationId WITH SYSTEM_MODE];
			
			if(!loanApplicationList.isEmpty()){
                camReportDetails.loanApplication = loanApplicationList[0];
                camReportDetails.RCUCheck = loanApplicationList[0].FCU_Status__c;
                camReportDetails.RCURemarks = loanApplicationList[0].FCU_Sampler_Remarks__c;
                if (!loanApplicationList[0].Personal_Discussions__r.isEmpty()) {
                    camReportDetails.personalDiscussion = loanApplicationList[0].Personal_Discussions__r[0];
                } else {
                    camReportDetails.personalDiscussion = new Personal_Discussion__c();
                }
                
                camReportDetails.sanctionAmount = loanApplicationList[0].Sanctioned_Loan_Amount__c;
                camReportDetails.requestedLoanAmount = loanApplicationList[0].Requested_Loan_Amount__c;
                camReportDetails.EMIFrequency = loanApplicationList[0].EMI_Frequency__c;
                
                List<Approval__c> approvalList = [SELECT Requested_Tenure__c FROM Approval__c WHERE Loan__c=:loanApplicationList[0].Id LIMIT 1];
                if (!approvalList.isEmpty()) {
                    camReportDetails.requestedTenure = approvalList[0].Requested_Tenure__c;
                }
				
                String branchAddress = '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Flat__c) ? loanApplicationList[0].Branch__r.Branch_Flat__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Address_Line_2__c) ?  ',' + loanApplicationList[0].Branch__r.Branch_Address_Line_2__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Address_Line_3__c) ?  ',' + loanApplicationList[0].Branch__r.Branch_Address_Line_3__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_City__c) ?  ',' + loanApplicationList[0].Branch__r.Branch_City__c : '';
				branchAddress += String.isNotBlank(loanApplicationList[0].Branch__r.Branch_Pincode__c) ?  '-' + loanApplicationList[0].Branch__r.Branch_Pincode__c : '';
				camReportDetails.branchAddress = branchAddress;
                
				List<Division__c> divisionList = [SELECT Id, Circle_Name__c, Division_Name__c, Area_Name__c 
												  FROM Division__c 
												  WHERE Branch__c =: loanApplicationList[0].Branch__c 
												  AND Vertical_Code__c =: loanApplicationList[0].Sector__c WITH SYSTEM_MODE];
				if(divisionList!=null && !divisionList.isEmpty()){
					camReportDetails.circleName = divisionList[0].Circle_Name__c;
					camReportDetails.divisionName = divisionList[0].Division_Name__c;
					camReportDetails.areaName = divisionList[0].Area_Name__c;
				}
			}
			
			List<Applicant__c> applicants = getApplicants();
            if(!applicants.isEmpty() && applicants[0].Posidex_Output__c == 'Probable Match'){
                camReportDetails.dedupe = 'Yes';
            }else{
                camReportDetails.dedupe = 'No';
            }

			List<Id> applicantIds = new List<Id>();
            Map<Id, List<ExposureDetails>> exposureDetailMap = new Map<Id, List<ExposureDetails>>();
            List<AccountWrapper> accounts = new List<AccountWrapper>();
			
			if(!applicants.isEmpty()){
                exposureDetailMap = getExposureDetail(applicants, camReportDetails.loanApplication);
                        
                for (Applicant__c app: applicants) {
                    if (!exposureDetailMap.containsKey(String.valueOf(app.Id))) {
                        exposureDetailMap.put(String.valueOf(app.Id), new List<ExposureDetails>{});
                    }
                }
                camReportDetails.isExposureDetailAvailable = exposureDetailMap.isEmpty();
                
                // Get Address Details
                Map<Id, Address__c> currentAddressList = getAddressDetails(applicants, GlobalConstants.CURRENT_ADDRESS_TYPE);
                Map<Id, Address__c> permanantAddressList = getAddressDetails(applicants, GlobalConstants.PERMANENT_ADDRESS_TYPE);
                Map<Id, Boolean> applicantFIwavierMap = getApplicantFIwavier(applicants);
                
				For(Applicant__c app : applicants){
					if(app.Applicant_Type__c == GlobalConstants.APPLICANT){
						camReportDetails.customerName = String.isNotBlank(app.Applicant_Full_Name__c) ? app.Applicant_Full_Name__c.trim().replace('  ',' ') : '';
						camReportDetails.psl= 'No';
                        if(String.isNotBlank(app.PSL_Category__c) && app.PSL_Category__c != GlobalConstants.PSL_CATEGORY_NON_PSL){
							camReportDetails.psl = GlobalConstants.YES;
							camReportDetails.pslCategory = app.PSL_Category__c;
						}
					}
					applicantIds.add(app.Id);
                    ApplicantDetail applicantDetail = new ApplicantDetail();
                    applicantDetail.annualIncome = app.Declared_Annual_Gross_Income__c != null ? app.Declared_Annual_Gross_Income__c : 0;
                    applicantDetail.fiWavier = applicantFIwavierMap.containsKey(app.Id) ? True : False;
                    applicantMap.put(app.Id, applicantDetail);
				}
				
				List<Applicant_Financials__c> financialList = [SELECT Id, Annual_Income__c, Avg_Bank_Balance__c, Applicant__c,Average_Quarterly_Balance__c,
                                                                Average_Salary__c, Net_Monthly_Salary__c,Bank_Name__c,Applicant_Account_Holder_Name__c,
                                                                Salary_2nd_month__c,Salary_3rd_month__c,Latest_Month_salary__c,Salary_4th_month__c,
                                                                Salary_5th_month__c,Salary_6th_month__c,Account_Number__c,Account_Type__c,
                                                                (SELECT Id,Year__c,Month__c,Number_of_Inward_Transactions__c,Number_of_Outward_Transactions__c,
                                                                 No_of_credits__c,Amount_of_Credit__c,No_of_debits__c,Amount_Of_Debit__c,EMI_Bounce__c,
                                                                 Avg_Bank_Balance__c,Salary_Credits__c
                                                                 FROM Periodic_Banking_Summaries__r)
																FROM Applicant_Financials__c
																WHERE Applicant__c in: applicantIds 
																AND Is_Active__c=true WITH SYSTEM_MODE];
				
				if(!financialList.isEmpty()){
					for(Applicant_Financials__c fin : financialList){
                        ApplicantDetail detail = getApplicantDetail(fin.Applicant__c, applicantMap);
                        detail.bankingSummary = fin.Periodic_Banking_Summaries__r;
                        detail.bankName = fin.Bank_Name__c;
                        detail.applicantAccountHolderName = fin.Applicant_Account_Holder_Name__c;
                        detail.accountNumber = fin.Account_Number__c;
                        detail.accountType = fin.Account_Type__c;
                        if(fin.Latest_Month_salary__c != null){
                            detail.month1 = fin.Latest_Month_salary__c;
                        }
                        if(fin.Salary_2nd_month__c != null){
                            detail.month2 = fin.Salary_2nd_month__c;
                        }
                        if(fin.Salary_3rd_month__c != null){
                            detail.month3 = fin.Salary_3rd_month__c;
                        }
                        if(fin.Salary_4th_month__c != null){
                            detail.month4 = fin.Salary_4th_month__c;
                        }
                        if(fin.Salary_5th_month__c != null){
                            detail.month5 = fin.Salary_5th_month__c;
                        }
                        if(fin.Salary_6th_month__c != null){
                            detail.month6 = fin.Salary_6th_month__c;
                        }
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
				List<Bureau_Response__c> bureauList = [SELECT Id,Name,Credit_Score__c,Bureau_Score__c,Total_Current_Balance__c,Overdue_Amount__c, Total_Loan_Accounts__c,
                                                       Active_Loan_Accounts__c,Settled_Writeoff_Accounts__c,Total_Exposure__c, Peak_Delay_Days__c,
                                                       Applicant__c, Present_DPD__c,Peak_DPD_Past_6_Month_Days__c,Peak_DPD_Past_12_Month_Days__c,
                                                       Peak_DPD_Past_24_Months_Days__c,PL_Live_Loans_Availed_In_Last_12_Months__c,Bureau_URL__c,
                                                       Max_Loan_AMT_In_PL_Live_Loan_12_MT__c, PL_Live_Loans_Availed_In_Last_90_Days__c,Max_Loan_AMT_In_PL_Live_Loan_90_Days__c
													   FROM Bureau_Response__c 
													   WHERE Applicant__c in: applicants WITH SYSTEM_MODE ORDER BY CreatedDate DESC]; 
                if(bureauList!=null && !bureauList.isEmpty()){
                    for (Bureau_Response__c bureau : bureauList) {
                        if (!bureauMap.containsKey(bureau.Applicant__c)) {
                            bureauMap.put(bureau.Applicant__c, bureau);
                        }
                    }

                    if(!string.isBlank(bureauList[0].Bureau_URL__c)){
                        ConsumerCreditDataController.ConsumerCreditResponse CCR =ConsumerCreditDataController.getConsumerCreditData(bureauList[0].Id);
                        CibilResponse response =(CibilResponse) JSON.deserialize(CCR.jsonPayload, CibilResponse.class);
                        
                        if(response.consumerCreditData != null &&
                           !response.consumerCreditData.isEmpty() && response.consumerCreditData[0]?.accounts != null) {
                               for(AccountWrapper account : response.consumerCreditData[0]?.accounts){
                                   Bureau_Response_Parameter__mdt config = Bureau_Response_Parameter__mdt.getInstance('AT_'+account.accountType);
                                   account.accountType=config.value__c;
                                   account.noOfEmiPaid  = calculateNoOfEmiPaid(account.dateOpened, account.paymentFrequency);
                               }
                               accounts = response.consumerCreditData[0].accounts;
                           }
                    }
                }
                List<Add_On_Product__c> insuranceProducts = [SELECT Id, Name, Add_On_Asset_Cost__c, Add_on_Funding_Amount__c, RecordType.Name,Premium__c 
                                                             FROM Add_On_Product__c 
                                                             WHERE Loan__c =: applicationId 
                                                             AND RecordType.Name =: GlobalConstants.INSURANCE 
                                                             AND Is_Active__c =true WITH SYSTEM_MODE];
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
				List<Query_Verification__c> addressList =[SELECT FI_Outcome__c,FI_Remarks__c,Applicant__c,Address__r.Address_Type__c 
														  FROM Query_Verification__c 
														  WHERE Applicant__c in :applicants WITH SYSTEM_MODE ORDER BY FI_Submission_Date__c DESC ];
                
				if(addressList!=null && !addressList.isEmpty()){
					for(Query_Verification__c ad : addressList){
                        if(addressMap.containsKey(ad.Applicant__c)){
                            List<AddressDetail> AddressDetailList = addressMap.get(ad.Applicant__c);
                            AddressDetailList.add(getAddressDetail(ad));
                        }else{
                            addressMap.put(ad.Applicant__c, new List<AddressDetail>{getAddressDetail(ad)});
                            camReportDetails.CPVCheck = ad.FI_Outcome__c;
                            camReportDetails.CPVRemarks = ad.FI_Remarks__c;
                        }
					}
				}
			}

            if(loanApplicationList != null && !loanApplicationList.isEmpty()){
                camReportDetails.totalCharges = loanApplicationList[0].Cumulative_Total_Charges__c != NULL ? loanApplicationList[0].Cumulative_Total_Charges__c : 0;
            }
			
			List<BRE_Output__c> breList = [SELECT Id, Rate__c , Scheme_Name__c, Stamp_Duty__c, Processing_Fee__c, LTV__c,Installment_Final_EMI__c,
                                           Previous_Loan_Exposure__c,Service_Charges__c,Documentation_Charge__c,Total__c,Assigned_PPG__c,
                                           Cash_Handling_Charges__c,M1_Customer__c, Pre_Approved__c, Pre_Approved_Amount__c, Pre_Qualified__c,
                                           Pre_Qualified_Amount__c,Pre_Approved_Validity__c, Pre_Qualified_Validity__c,ABB_In_6_Months__c,ABB_EMI__c,
                                           Total_FOIR_Excluding_PL_Request__c,Total_FOIR_Including_PL_Request__c,Max_Loan_Tenure__c,Max_Loan_EMI__c,
                                           Max_Loan_Amount__c,Max_FOIR__c, ABB_EMI_Ratio__c//added PL-1786
                                           FROM BRE_Output__c
										   WHERE Loan__c =: applicationId and Final_BRE_Output__c = true WITH SYSTEM_MODE];
			if(!breList.isEmpty()){
                camReportDetails.breOutput = breList[0];
                
                if(camReportDetails.breOutput.Cash_Handling_Charges__c == NULL){
                    List<Loan_Charge__c> cashHandlingCharge = [SELECT Id, Charge_Amount__c 
                                                               FROM Loan_Charge__c 
                                                               WHERE Loan__c =: applicationId 
                                                                AND Name =: GlobalConstants.CASH_HANDLING
                                                                AND Is_Active__c = TRUE];
                    if(!cashHandlingCharge.IsEmpty()){
                        camReportDetails.breOutput.Cash_Handling_Charges__c = cashHandlingCharge[0].Charge_Amount__c;
                    }
                }
			}
			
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
			}
			
			if(camReportDetails.breOutput !=null){
                Map<Id, Deviations_Conditions__c> mapOfDeviatinCondtions = new Map<Id, Deviations_Conditions__c>();
				List<Deviations_Conditions__c> listOfDeviatinCondtions =new List<Deviations_Conditions__c>();
				List<DeviationDetail> listOfNonApplicantDeviations =new List<DeviationDetail>();
					
				mapOfDeviatinCondtions = new Map<Id, Deviations_Conditions__c>([SELECT Id, Deviation_Code__c, Description__c, Approving_Authority_Level__c,Credit_Approving_Authority_Level__c, Approval__c,Approval__r.Type__c,Applicant__r.Is_Repayment_Applicant__c,
												  BE_Remarks__c,Type__c,Applicant__c,Tolabel(Type_of_Deviation__c),BRE_Output__r.BE_Remarks_for_Deviation__c,Applicant__r.BE_Deviation_Remark__c,Mitigant_Remarks__c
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
								if(breDeviationCountMap.containsKey(loanApplicationList[0].Primary_Applicant__c) && devitionRec.Type_of_Deviation__c == 'BRE Deviation')
								{
                                    Integer count = breDeviationCountMap.get(loanApplicationList[0].Primary_Applicant__c);
									breDeviationCountMap.put(loanApplicationList[0].Primary_Applicant__c, count + 1);
								}else if(devitionRec.Type_of_Deviation__c == 'BRE Deviation'){
									breDeviationCountMap.put(loanApplicationList[0].Primary_Applicant__c, 1);
								}
							}else{
								if(deviationConditionMap.containsKey(devitionRec.Applicant__c))
								{
                                    List<DeviationDetail> deviationConditionsList = deviationConditionMap.get(devitionRec.Applicant__c);
									deviationConditionsList.add(getDeviationDetail(devitionRec));
								}else{
                                    deviationConditionMap.put(devitionRec.Applicant__c,new List<DeviationDetail>{getDeviationDetail(devitionRec)});
								}
								if(breDeviationCountMap.containsKey(devitionRec.Applicant__c) && devitionRec.Type_of_Deviation__c == 'BRE Deviation')
								{
                                    Integer count = breDeviationCountMap.get(devitionRec.Applicant__c);
									breDeviationCountMap.put(devitionRec.Applicant__c, count + 1);
								}else if(devitionRec.Type_of_Deviation__c == 'BRE Deviation'){
									breDeviationCountMap.put(devitionRec.Applicant__c, 1);
								}
							}
						}
					}
				}
                for(Document_Checklist__c docChecklist : [SELECT Id,Name,Document_Name__c,Approving_Authority_Level__c,Deferral_Comments__c,Applicant__c,
                                                          Deviations_Conditions__r.Mitigant_Remarks__c
                                                          FROM Document_Checklist__c 
                                                          WHERE Deferred__c=true
                                                          AND Loan__c =: applicationId
                                                          AND Deviations_Conditions__c Not In :listOfDeviatinCondtions
                                                          WITH SYSTEM_MODE])
                {
                    DeviationDetail deviDetail = new DeviationDetail();
                    deviDetail.typeofDeviation = GlobalConstants.DEFERRAL;
                    deviDetail.description = docChecklist.Document_Name__c;
                    deviDetail.approvingAuthorityLevel = docChecklist.Approving_Authority_Level__c;
                    deviDetail.BERemarks = docChecklist.Deferral_Comments__c;
                    deviDetail.CMRemarks = docChecklist.Deviations_Conditions__r.Mitigant_Remarks__c;
                    
                    if(docChecklist.Applicant__c == null)
                    {
                        listOfNonApplicantDeviations.add(deviDetail);
                    }else{
                        if(deviationConditionMap.containsKey(docChecklist.Applicant__c))
                        {
                            List<DeviationDetail> deviationConditionsList = deviationConditionMap.get(docChecklist.Applicant__c);
                            deviationConditionsList.add(deviDetail);
                        }else{
                            deviationConditionMap.put(docChecklist.Applicant__c,new List<DeviationDetail>{deviDetail});
                        }
                    }
                }
				if(!listOfNonApplicantDeviations.isEmpty() && loanApplicationList[0].Primary_Applicant__c !=null && deviationConditionMap.containsKey(loanApplicationList[0].Primary_Applicant__c)){
					List<DeviationDetail> deviationConditionsList = deviationConditionMap.get(loanApplicationList[0].Primary_Applicant__c);
					deviationConditionsList.addall(listOfNonApplicantDeviations);
				}else if(!listOfNonApplicantDeviations.isEmpty() && loanApplicationList[0].Primary_Applicant__c !=null && !deviationConditionMap.containsKey(loanApplicationList[0].Primary_Applicant__c)){
					deviationConditionMap.put(loanApplicationList[0].Primary_Applicant__c,listOfNonApplicantDeviations);
				}
			}
            
            // Build a list-based view for the page to avoid map index usage in VF
            List<ApplicantDisplay> applicantDisplayList = new List<ApplicantDisplay>();
            
            // Re-fetch Current/Permanent Address maps using getAddressDetails method scope. 
            // We populated currentAddressList and permanantAddressList above.
            Map<Id, Address__c> currentAddressList = getAddressDetails(applicants, GlobalConstants.CURRENT_ADDRESS_TYPE);
            Map<Id, Address__c> permanantAddressList = getAddressDetails(applicants, GlobalConstants.PERMANENT_ADDRESS_TYPE);
            
            for (Applicant__c app : applicants) {
                ApplicantDisplay display = new ApplicantDisplay();
                display.applicant = app;
                display.applicantDetail = applicantMap.containsKey(app.Id) ? applicantMap.get(app.Id) : new ApplicantDetail();
                display.currentAddress = currentAddressList.containsKey(app.Id) ? currentAddressList.get(app.Id) : null;
                display.permanantAddress = permanantAddressList.containsKey(app.Id) ? permanantAddressList.get(app.Id) : null;
                display.fiAddressDetails = addressMap.containsKey(app.Id) ? addressMap.get(app.Id) : new List<AddressDetail>();
                display.bureau = bureauMap.containsKey(app.Id) ? bureauMap.get(app.Id) : null;
                display.deviations = deviationConditionMap.containsKey(app.Id) ? deviationConditionMap.get(app.Id) : new List<DeviationDetail>();
                display.breDeviationCount = breDeviationCountMap.containsKey(app.Id) ? breDeviationCountMap.get(app.Id) : 0;
                display.fiWaiver = applicantMap.containsKey(app.Id) ? applicantMap.get(app.Id).fiWavier : false;
                display.exposureDetail = exposureDetailMap.containsKey(app.Id) ? exposureDetailMap.get(app.Id) : new List<ExposureDetails>();
                display.bureauSummary =accounts != null && !accounts.isEmpty() ? accounts : new List<AccountWrapper>();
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
    
    /**
    * @description This method is used to return applicant Instance
    * @param applicantId
    * @return ApplicantDetail 
    */
    private ApplicantDetail getApplicantDetail(Id applicantId, Map<Id, ApplicantDetail> applicantMap){
        ApplicantDetail detail = new ApplicantDetail();
        if(applicantMap.containsKey(applicantId)){
            detail = applicantMap.get(applicantId);
        }
        else{ 
            applicantMap.put(applicantId, detail); 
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
        deviDetail.CMRemarks = devitionRec.Mitigant_Remarks__c;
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
    * @description This method is used fetch address details related to Applicant Current Address
    * @param List<Applicant__c>
    * @return List<AddOnAssetDetail> 
    */
    private Map<Id, Address__c> getAddressDetails(List<Applicant__c> applicantList,String addressType){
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
            addressList = [SELECT Id,Address_Line_1__c, Address_Line_2__c, Same_as_Registered_Address__c,Address_Line_3__c,
                           Address_Type__c, Communication_Address__c,Same_as_Residence_Address__c,City__c ,Zip_Code_Value__c,
                           Related_City__c,Related_Taluk__c,toLabel(Related_City__r.District__r.State__c),toLabel(Related_Taluk__r.District__r.State__c),
                           District__c,State__c,Same_as_Permanent_address__c,Residence_Type__c,
                           Ownership__c, Applicant__c,No_of_Years_in_Current_Address__c,No_of_Months_in_Current_Address__c 
                           FROM Address__c WHERE Applicant__c IN :applicantIds AND Address_Type__c =: addressType WITH SYSTEM_MODE];
            for(Address__c address : addressList){
                if(addressMap.containsKey(address.Applicant__c)){
                    addressMap.put(address.Applicant__c, address);
                }
            }
        }
        return addressMap;
    }

    /**
     * @description This method returns the Boolean if Fi wavier is marked on address
     * @author Mukund Mundada | 26-05-2026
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
     * @author Mukund Mundada | 26-05-2026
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
    public static Integer calculateNoOfEmiPaid(String dateOpenedRaw, String paymentFrequencyCode) {
        
        if(String.isBlank(dateOpenedRaw)) {
            return 0;
        }
        
        Date dateOpened;
        
        try {
            dateOpened = Date.newInstance(
                Integer.valueOf(dateOpenedRaw.substring(4, 8)), // Year
                Integer.valueOf(dateOpenedRaw.substring(2, 4)), // Month
                Integer.valueOf(dateOpenedRaw.substring(0, 2))  // Day
            );
        } catch(Exception e) {
            return 0;
        }
        
        Date today = Date.today();
        
        if(dateOpened > today) {
            return 0;
        }
        
        String frequency = String.isBlank(paymentFrequencyCode) ? '00' : String.valueOf(paymentFrequencyCode).trim();
        
        Integer elapsedDays = dateOpened.daysBetween(today);
        
        Integer elapsedMonths =
            ((today.year() - dateOpened.year()) * 12) +
            (today.month() - dateOpened.month());
        
        if(today.day() < dateOpened.day()) {
            elapsedMonths--;
        }
        
        switch on frequency {
            
            when '01' { // Weekly
                return Math.max(0, elapsedDays / 7);
            }
            
            when '02' { // Fortnightly
                return Math.max(0, elapsedDays / 14);
            }
            
            when '03' { // Monthly
                return Math.max(0, elapsedMonths);
            }
            
            when '04' { // Quarterly
                return Math.max(0, elapsedMonths / 3);
            }
            
            when '05' {
                return 0;
            }
            
            when '06' { // Daily
                return Math.max(0, elapsedDays);
            }
            
            when '07' { // Half Yearly
                return Math.max(0, elapsedMonths / 6);
            }
            
            when '08' { // Yearly
                return Math.max(0, elapsedMonths / 12);
            }
            
            when '09' {
                return 0;
            }
            
            when else {
                return 0;
            }
        }
    }
    public class ApplicantDetail{
        public Decimal avgMonthlySalary{get;set;}
        public Decimal annualIncome{get;set;}
        public Decimal averageBankBalance{get;set;}
        public Decimal averageNetMonthlyIncome{get;set;}
        public Decimal month1{get;set;}
        public Decimal month2{get;set;}
        public Decimal month3{get;set;}
        public Decimal month4{get;set;}
        public Decimal month5{get;set;}
        public Decimal month6{get;set;}
        public Boolean fiWavier{get;set;}
        public String bankName{get;set;}
        public String applicantAccountHolderName{get;set;}
        public String accountNumber{get;set;}
        public String accountType{get;set;}
        public List<Periodic_Banking_Summary__c> bankingSummary{get;set;}
        
        public ApplicantDetail(){ 
            avgMonthlySalary = null; 
            annualIncome= null;
            averageBankBalance = null;
            averageNetMonthlyIncome = null;
            fiWavier = false;
            month1=null;
            month2=null;
            month3=null;
            month4=null;
            month5=null;
            month6=null;
            bankingSummary = new List<Periodic_Banking_Summary__c>();
        }
    }
    
    public class DeviationDetail{
		public String typeofDeviation{get;set;}
		public String description{get;set;}
		public String approvingAuthorityLevel{get;set;}
		public String BEDeviationRemark{get;set;}
		public String BERemarks{get;set;}
		public String CMRemarks{get;set;}
		public String Type{get;set;}
        public String creditApprovingAuthorityLevel{get;set;}
	}
    
    public class CibilResponse {
        public ControlData controlData;
        public List<ConsumerCreditData> consumerCreditData;
    }
    
    public class ControlData {
        public Boolean success;
    }
    
    public class ConsumerCreditData {
        public List<AccountWrapper> accounts;
    }
    
    public class AccountWrapper {
        public String index{get;set;}
        public String memberShortName{get;set;}
        public String accountType{get;set;}
        public Integer ownershipIndicator{get;set;}
        public String dateOpened{get;set;}
        public String dateClosed{get;set;}
        public String lastPaymentDate{get;set;}
        public String dateReported{get;set;}
        public Decimal highCreditAmount{get;set;}
        public Decimal currentBalance{get;set;}
        public Decimal amountOverdue{get;set;}
        public String paymentHistory{get;set;}
        public String paymentStartDate{get;set;}
        public String paymentEndDate{get;set;}
        public String collateralType{get;set;}
        public Integer paymentTenure{get;set;}
        public Decimal emiAmount{get;set;}
        public String paymentFrequency{get;set;}
        public Decimal noOfEmiPaid {get;set;}
    }
    
	public class AddressDetail{
		public String addressType{get;set;}
		public String FIOutcome{get;set;}
		public String FIRemarks{get;set;}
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
    
    public Class CamReportWrapper{
        /**
        * @description loanApplication
        * @return Opportunity 
        */
        public Opportunity loanApplication  {get; set;} 
        /**
        * @description 	personalDiscussion
        * @return 	Personal_Discussion__c 
        */
        public Personal_Discussion__c personalDiscussion  {get; set;}
        /**
        * @description repaymentDetail
        * @return Repayment_Detail__c 
        */
        public Repayment_Detail__c repaymentDetail {get; set;}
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
        * @description CPVCheck
        * @return String 
        */
		public string CPVCheck  {get; set;}
        /**
        * @description CPVRemarks
        * @return String 
        */
		public string CPVRemarks  {get; set;}
        /**
        * @description RCUCheck
        * @return String 
        */
		public string RCUCheck  {get; set;}
        /**
        * @description RCURemarks
        * @return String 
        */
		public string RCURemarks  {get; set;}
        /**
        * @description Dedupe
        * @return String 
        */
		public string dedupe  {get; set;}
        /**
        * @description dedupeRemarks
        * @return String 
        */
		public string dedupeRemarks  {get; set;}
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
        * @description sanctionAmount
        * @return Decimal 
        */        
		public Decimal sanctionAmount {get; set;}
        /**
        * @description requestedLoanAmount
        * @return Decimal 
        */        
		public Decimal requestedLoanAmount {get; set;}
        /**
        * @description EMIFrequency
        * @return String 
        */        
		public String EMIFrequency {get; set;}
        /**
        * @description requestedTenure
        * @return Decimal 
        */        
		public Decimal requestedTenure {get; set;}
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
        * @description isExposureDetailAvailable
        * @return Boolean 
        */
        public Boolean isExposureDetailAvailable{get;set;}
        /**
        * @description applicantDisplayList - flattened view for VF (avoids map index usage)
        * @return List<ApplicantDisplay>
        */
        public List<ApplicantDisplay> applicantDisplayList {get; set;}
	}
    
    public class ApplicantDisplay{
        public Applicant__c applicant {get;set;}
        public Applicant_Financials__c applicantFinancials {get;set;}
        public ApplicantDetail applicantDetail {get;set;}
        public Address__c currentAddress {get;set;}
        public Address__c permanantAddress {get;set;}
        public List<AddressDetail> fiAddressDetails {get;set;}
        public Bureau_Response__c bureau {get;set;}
        public List<DeviationDetail> deviations {get;set;}
        public Integer breDeviationCount {get;set;}
        public Boolean fiWaiver {get;set;}
        public List<ExposureDetails> exposureDetail{get;set;}
        public List<AccountWrapper> bureauSummary{get;set;}
        public ApplicantDisplay(){
            fiAddressDetails = new List<AddressDetail>();
            deviations = new List<DeviationDetail>();
            exposureDetail = new List<ExposureDetails>();
            bureauSummary = new List<AccountWrapper>();
            breDeviationCount = 0;
            fiWaiver = false;
        }
    }
}