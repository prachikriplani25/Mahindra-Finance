/**========================================================================================
* @name SanctionLetterController
* @description Controller for Sanction letter pdf VF page
* @date [12/06/2023]
* @author Pragya Awasthi 
===========================================================================================*/
public without sharing class SanctionLetterController { 
    
    public String appExtId {get; set;}
    //Created Wrapper instance to fetch data
    public SanctionLetterWrapper sanctionLetterDetails {get; set;}
    public Map<Integer, List<Repayment_Schedule__c>> mapOfRepaymentSchedulelist {get; set;}
    public Map<Integer, List<Repayment_Schedule__c>> mapOfRepaymentSchedulelistforsecondaryrecords {get; set;}
    
    /**
* @description constructor 
*/
    public SanctionLetterController(){
        appExtId = apexPages.currentPage().getParameters().get('id');
        mapOfRepaymentSchedulelistforsecondaryrecords = new Map<Integer, List<Repayment_Schedule__c>>();
        mapOfRepaymentSchedulelist = new Map<Integer, List<Repayment_Schedule__c>>();
    }
    
    /**
* @description to create wrapper data
*/
    public void getWrapperData(){
            sanctionLetterDetails = new SanctionLetterWrapper();
            Opportunity opp = [SELECT Id, DateTimeCreated__c, Margin_Amount__c , Gross_Finance_Amount__c,Gross_Amount__c ,
                               		  Disbursement_To__c , Application_Id__c, Loan_Sanction_Date__c , Branch__r.Name, 
                                      Branch__r.Branch_Code__c , Branch__r.Branch_State_Code__c,Net_Disbursement_Amount__c, Sanctioned_Loan_Amount__c,
									  Total_Add_on_Asset_Cost__c , Cash_Flow_Collectible__c
                               FROM Opportunity WHERE Id=: appExtId WITH SYSTEM_MODE];
        	sanctionLetterDetails.downPaymentOrMarginAmount=opp.Margin_Amount__c; 
            sanctionLetterDetails.grossFinanceAmount=opp.Gross_Finance_Amount__c; 
            
            //using metadata
            Map<String,String> combinedDocumentMetadata = new Map<String,String>();
            for(Document_Generation_Template_Constant__mdt testMetadata : [SELECT Id, Document_Template_Type__c, Value__c, Name__c, DeveloperName FROM Document_Generation_Template_Constant__mdt WHERE Document_Template_Type__c = 'Combined Document' WITH SYSTEM_MODE]){
                combinedDocumentMetadata.put(testMetadata.DeveloperName, testMetadata.Value__c);
            }
            sanctionLetterDetails.chequeEcsNachBounceCharges = combinedDocumentMetadata.get('CD_Cheque_Bounce_Charges');
            sanctionLetterDetails.repaymentInstrumentSwapCharges = combinedDocumentMetadata.get('CD_Repayment_Instrument_Swap_Charges');
            sanctionLetterDetails.collectionVisit= combinedDocumentMetadata.get('CD_Collection_Visit');
            sanctionLetterDetails.tollFreeNumber =combinedDocumentMetadata.get('CD_Toll_Free_Number');
            sanctionLetterDetails.website = combinedDocumentMetadata.get('CD_Website');
            sanctionLetterDetails.rateOfAdditionalInterest = combinedDocumentMetadata.get('CD_Additional_Rate');
            sanctionLetterDetails.statementOfAccount = combinedDocumentMetadata.get('CD_Statement_of_Account_SOA');
            //using metadata ---End
            
        	List<State_GST__c> stateGSTList = [SELECT Id, GST_Business_Address__c FROM State_GST__c WHERE State_Code__c=: opp.Branch__r.Branch_State_Code__c WITH SYSTEM_MODE limit 1];
        	
        	if( stateGSTList.size() > 0 ) {
                sanctionLetterDetails.registeredPlaceOfBusinessForGst = stateGSTList[0].GST_Business_Address__c; 
            }
        	else {
            	sanctionLetterDetails.registeredPlaceOfBusinessForGst = ''; 
        	}
            if(opp.Disbursement_To__c == GlobalConstants.OEM || opp.Disbursement_To__c == GlobalConstants.Dealer){ // 'Dealer' ,'OEM'
                sanctionLetterDetails.netDisbursement = String.valueOf(opp.Net_Disbursement_Amount__c);                   
            }
            else
            {
                sanctionLetterDetails.netDisbursement ='';
            }
            
            List<Applicant__c> appList = [SELECT Id,toLabel(Title__c), Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c FROM Applicant__c WHERE Loan__c=: opp.Id WITH SYSTEM_MODE];
            Id primaryApplicantId;
            List<Id> ApplicantId=new List<Id>();
            for(Applicant__c app: appList){
                if(app.Applicant_Type__c == GlobalConstants.APPLICANT){
                    primaryApplicantId = app.Id;
                    ApplicantId.add(app.Id);
                    if(app.Middle_Name__c != NULL){
                        sanctionLetterDetails.applicantName =app.Title__c+' '+app.First_Name__c+' '+app.Middle_Name__c+' '+app.Last_Name__c;
                    }
                    else{
                        sanctionLetterDetails.applicantName = app.Title__c+' '+app.First_Name__c+' '+app.Last_Name__c;
                    }
                }
                else if(app.Applicant_Type__c == GlobalConstants.CO_APPLICANT){
                    ApplicantId.add(app.Id);
                    if(app.Middle_Name__c != NULL){
                        sanctionLetterDetails.coApplicantName = app.Title__c+' '+app.First_Name__c+' '+app.Middle_Name__c+' '+app.Last_Name__c;
                    }
                    else{
                        sanctionLetterDetails.coApplicantName = app.Title__c+' '+app.First_Name__c+' '+app.Last_Name__c;
                    }
                }
                else if(app.Applicant_Type__c == GlobalConstants.GUARANTOR){
                    ApplicantId.add(app.Id);
                    if(app.Middle_Name__c != NULL){
                        sanctionLetterDetails.guarantorName = app.Title__c+' '+app.First_Name__c+' '+app.Middle_Name__c+' '+app.Last_Name__c;
                    }
                    else{
                        sanctionLetterDetails.guarantorName = app.Title__c+' '+app.First_Name__c+' '+app.Last_Name__c;
                    }
                }
            }
            
            List<Address__c> addrssList = [SELECT Id, Address_Line_1__c, Address_Line_2__c, Address_Line_3__c,toLabel(Related_City__r.District__r.State__c), District__c,Related_Taluk__r.Name,Related_City__r.Name, City__c, State__c,Zip_Code_Value__c, Zip_Code__r.Name,Applicant__c,Applicant__r.Applicant_Type__c FROM Address__c WHERE Applicant__c IN: ApplicantId AND Is_Active__c =true WITH SYSTEM_MODE];
            List<Loan_Asset__c> loanAsstList = [SELECT Id, Name, Asset_Cost__c , Asset_Finance_Amount__c , Add_on_Asset_Requirement__c, Dealer_Broker_Name__r.Dealer_Code__c, Dealer_Broker_Name__r.Name FROM Loan_Asset__c WHERE Loan__c=: opp.Id WITH SYSTEM_MODE];
            List<BRE_Output__c> breOutputList = [SELECT Id, Sanctioned_Loan_Amount__c, Tenure__c, Rate__c, Processing_Fee__c, Stamp_Duty__c, Documentation_Charge__c FROM BRE_Output__c WHERE Loan__c=: opp.Id AND Final_BRE_Output__c = TRUE WITH SYSTEM_MODE];
            List<Repayment_Detail__c> repaymentDetailList = [SELECT Id, Repayment_Frequency__c,Rate__c,Installments__c, Installment_Type__c,Installment_Mode__c, Total_Amount__c,Total_Interest__c  FROM Repayment_Detail__c WHERE Loan_Application__c=: opp.Id WITH SYSTEM_MODE];
            List<Add_On_Product__c> addOnProductDetailsLoan=[SELECT id,name, Premium__c, Add_on_Funding_Amount__c, Add_On_Product_Type__c  from Add_On_Product__c WHERE Loan__c=: opp.Id AND Is_Active__c = true AND Add_To_Loan__c = 'Yes' WITH SYSTEM_MODE]; 
            List<Loan_Charge__c> relatedLoanCharges = [SELECT Id, Name, Charge_Amount__c,Loan_Charge_Master__r.Charge_Id__c FROM Loan_Charge__c WHERE Loan__c =: opp.Id AND Is_Active__c =true WITH SYSTEM_MODE]; 
                

            List<Repayment_Schedule__c> repaymentScheduleList = new List<Repayment_Schedule__c>();
            if(repaymentDetailList.size() > 0){
                repaymentScheduleList = [SELECT Id, Amount__c,Interest_Amount__c , Installment_Number__c  FROM Repayment_Schedule__c WHERE Repayment_Detail__c=: repaymentDetailList[0].Id AND Is_Active__c =true WITH SYSTEM_MODE ORDER BY Installment_Number__c];
                sanctionLetterDetails.repaySchedule = repaymentScheduleList;
                mapOfRepaymentSchedulelist = new Map<Integer, List<Repayment_Schedule__c>>();
                Integer key = 1;
                Integer recordCount = 0;
                if(!repaymentScheduleList.isEmpty()){
                    //Loop on main list
                    for(Repayment_Schedule__c rs: repaymentScheduleList){
                        //Populate Map with key
                        List<Repayment_Schedule__c> mapValue = mapOfRepaymentSchedulelist.get(key);
                        if(mapValue == null){
                            mapValue = new List<Repayment_Schedule__c>();
                        }
                        mapValue.add(rs);
                        mapOfRepaymentSchedulelist.put(key, mapValue);
                        recordCount++;
                        if(recordCount == repaymentScheduleList.size()/2){
                            key += 1;
                            mapOfRepaymentSchedulelistforsecondaryrecords = mapOfRepaymentSchedulelist;
                            mapOfRepaymentSchedulelist = new Map<Integer, List<Repayment_Schedule__c>>();
                        } 
                    }
                }
            }
        	
        	Decimal totalAmount = repaymentDetailList[0].Total_Amount__c;
            Decimal totalInterest = repaymentDetailList[0].Total_Interest__c;
            sanctionLetterDetails.totalAmounttobePaidbyBorrower = ((Decimal)totalAmount.round()).setscale(2);
            sanctionLetterDetails.totalInterestToBePaidByBorrower = ((Decimal)totalInterest.round()).setscale(2);

            
            if (addrssList != NULL && !addrssList.isEmpty()) {
                for(Address__c address:addrssList){
                    if(address.Applicant__r.Applicant_Type__c == GlobalConstants.APPLICANT){
                        sanctionLetterDetails.applicantAddress = address?.Address_Line_1__c+' '+address?.Address_Line_2__c+' '+address?.Related_Taluk__r.Name+' '+address?.Related_City__r.Name+' '+address?.District__c+' '+address?.Related_City__r.District__r.State__c+' '+address?.Zip_Code_Value__c;
                    }
                    if(address.Applicant__r.Applicant_Type__c == GlobalConstants.CO_APPLICANT){
                        sanctionLetterDetails.coApplicantAddress = address?.Address_Line_1__c+' '+address?.Address_Line_2__c+' '+address?.Related_Taluk__r.Name+' '+address?.Related_City__r.Name+' '+address?.District__c+' '+address?.Related_City__r.District__r.State__c+' '+address?.Zip_Code_Value__c;
                    }
                    if(address.Applicant__r.Applicant_Type__c == GlobalConstants.GUARANTOR){
                        sanctionLetterDetails.guarantorAddress = address?.Address_Line_1__c+' '+address?.Address_Line_2__c+' '+address?.Related_Taluk__r.Name+' '+address?.Related_City__r.Name+' '+address?.District__c+' '+address?.Related_City__r.District__r.State__c+' '+address?.Zip_Code_Value__c;
                    }
                }
            }
            
            sanctionLetterDetails.loanReferenceNumber = opp.Application_Id__c;     
            sanctionLetterDetails.branchAddress = opp.Branch__r.Name+' - '+opp.Branch__r.Branch_Code__c;
            
            if(opp.Loan_Sanction_Date__c !=NULL){
                String sanctionLetterApplicationDate;
                DateTime sanctionDateTime = opp.Loan_Sanction_Date__c;
                Integer year = sanctionDateTime.yearGmt();
                Integer month = sanctionDateTime.monthGmt();
                Integer day = sanctionDateTime.dayGmt();
                sanctionLetterApplicationDate = DateTime.newInstance(year,month,day).format('dd/MM/yyyy');
                sanctionLetterDetails.applicationDate = sanctionLetterApplicationDate;
            } 
            if (loanAsstList != NULL && !loanAsstList.isEmpty()) {
                sanctionLetterDetails.dealerNameandCode = loanAsstList[0].Dealer_Broker_Name__r.Name+' and '+loanAsstList[0].Dealer_Broker_Name__r.Dealer_Code__c;
                sanctionLetterDetails.sellerNameAndAddress= loanAsstList[0].Dealer_Broker_Name__r.Name;
                sanctionLetterDetails.loanAssetCost= loanAsstList[0].Asset_Cost__c + opp.Total_Add_on_Asset_Cost__c; 
                sanctionLetterDetails.netFinanceAmountOnProductFinanced= loanAsstList[0].Asset_Finance_Amount__c; 
                sanctionLetterDetails.loanAsset=loanAsstList[0].Name;
                
                
                if(!addOnProductDetailsLoan.isEmpty()){
                    sanctionLetterDetails.addOns = new List<String>();
                    Integer addOnProductCount = 0;
                    for(Add_On_Product__c addonProd: addOnProductDetailsLoan){
                        if(addOnProductCount < 3){
                            if(addonProd.Add_on_Funding_Amount__c != NULL || addonProd.Premium__c != NULL){
                                String Amount = addonProd.Add_On_Product_Type__c == 'Insurance' ? String.valueOf(addonProd.Premium__c) : String.valueOf(addonProd.Add_on_Funding_Amount__c);
                                sanctionLetterDetails.addOns.add(String.valueOf(addonProd.Name) + ' : ' + Amount);
                            }
                            addOnProductCount++;
                        }
                        if(opp.Cash_Flow_Collectible__c == 'No' && 
                        	addonProd.Add_On_Product_Type__c == 'Insurance'){

                              if(addonProd.Name == GlobalConstants.MAHINDRA_AROGYA_SURAKSHA){
                                 sanctionLetterDetails.masPremium = addonProd.Premium__c;
                              }
                              else if(addonProd.Name == GlobalConstants.MAHINDRA_LOAN_SURAKSHA){
                                 sanctionLetterDetails.mlsPremium = addonProd.Premium__c;
                             }     
                         }
                    }
                    if(addOnProductCount < 3){
                        for(Integer i = addOnProductCount ; i <=3 ; i++){
                            sanctionLetterDetails.addOns.add('');
                        }
                    }
                }
                else{
                    sanctionLetterDetails.addOn='N/A';
                    sanctionLetterDetails.addOns = new List<String>();
                    for(Integer i = 0 ; i < 3 ; i++){
                    	sanctionLetterDetails.addOns.add('');
                    }
                }
            }//loanAsset IF ended
            
            //sanctionLetterDetails.dealerName = loanAsst.Dealer_Broker_Name__r.Name;
            //sanctionLetterDetails.dealerCode = loanAsst.Dealer_Broker_Name__r.Dealer_Code__c;
            
            if (breOutputList != NULL && !breOutputList.isEmpty()) {
                sanctionLetterDetails.loanAmount = breOutputList[0].Sanctioned_Loan_Amount__c;
                sanctionLetterDetails.loanTenure = integer.valueOf(breOutputList[0].Tenure__c);
                sanctionLetterDetails.processingCharges = breOutputList[0].Processing_Fee__c;
                sanctionLetterDetails.documentCharges = breOutputList[0].Documentation_Charge__c;
                sanctionLetterDetails.stampDutyCharges = breOutputList[0].Stamp_Duty__c;
            }
            
            system.debug('loanAsset IF ended');
            if (repaymentDetailList != NULL && !repaymentDetailList.isEmpty()) {
                sanctionLetterDetails.repaymentFrequency = repaymentDetailList[0].Repayment_Frequency__c;
                sanctionLetterDetails.rate = repaymentDetailList[0].Rate__c;
                sanctionLetterDetails.noOfInstalmentsForRepayment = repaymentDetailList[0].Installments__c; 
                for(Loan_Charge__c loanCharge : relatedLoanCharges){
                    if(loanCharge.Name == GlobalConstants.ADVANCE_EMI ){  // 'Advance EMI'
                        sanctionLetterDetails.advanceEmiAmount=loanCharge.Charge_Amount__c;
                    }
                    else if(loanCharge.Loan_Charge_Master__r.Charge_Id__c == Document_Generation_Template_Constant__mdt.getInstance('CD_MAS_Charge_Code')?.Value__c  && loanCharge.Charge_Amount__c != NULL){
                        sanctionLetterDetails.masPremium = loanCharge.Charge_Amount__c;
                    }
                    else if(loanCharge.Loan_Charge_Master__r.Charge_Id__c == Document_Generation_Template_Constant__mdt.getInstance('CD_MLS_Charge_Code')?.Value__c  && loanCharge.Charge_Amount__c != NULL){
                        sanctionLetterDetails.mlsPremium = loanCharge.Charge_Amount__c;
                    }
                    else if(loanCharge.Loan_Charge_Master__r.Charge_Id__c == Document_Generation_Template_Constant__mdt.getInstance('CD_Vehicle_Charge_Code')?.Value__c  && loanCharge.Charge_Amount__c != NULL){
                        sanctionLetterDetails.advanceEmiAmount = loanCharge.Charge_Amount__c;
                    }
                    else if(loanCharge.Loan_Charge_Master__r.Charge_Id__c == Document_Generation_Template_Constant__mdt.getInstance('CD_Service_Charge_Code')?.Value__c  && loanCharge.Charge_Amount__c != NULL){
                        sanctionLetterDetails.otherCharges = loanCharge.Charge_Amount__c;
                    }
                } 
            }
            if (repaymentScheduleList != NULL && !repaymentScheduleList.isEmpty()) {
                    sanctionLetterDetails.installmentAmount = Document_Generation_Template_Constant__mdt.getInstance('CD_Each_Installment_Amount')?.Value__c;  
            }
    } 
    
    public class SanctionLetterWrapper {
        
        public String applicantName {get; set;}
        public String applicantAddress {get; set;}
        public String coApplicantName {get; set;}
        public String coApplicantAddress {get; set;}
        public String guarantorName {get; set;}
        public String guarantorAddress {get; set;}
        public String loanReferenceNumber {get; set;}
        public String dealerNameandCode {get; set;}
        public String sellerNameAndAddress {get; set;} 
        public Decimal loanAmount {get; set;}
        public Integer loanTenure {get; set;}
        public Decimal rate {get; set;}
        public String repaymentFrequency {get; set;}
        public Decimal noOfInstalmentsForRepayment {get; set;} 
        public Decimal processingCharges {get; set;} 
        public Decimal documentCharges {get; set;}
        public Decimal stampDutyCharges {get; set;} 
        public String installmentAmount {get; set;}
        public Decimal mlsPremium {get; set;} 
        public Decimal masPremium {get; set;}
        public Decimal otherCharges {get; set;}
        public String applicationDate {get; set;}
        public String branchAddress {get; set;}
        public string loanAsset {get; set;}
        public Decimal loanAssetCost {get; set;} 
        public Decimal downPaymentOrMarginAmount {get; set;} 
        public Decimal netFinanceAmountOnProductFinanced {get; set;} 
        public String addOn {get; set;} 
        public List<String> addOns {get; set;}  
        public Decimal grossFinanceAmount {get; set;} 
        public Decimal advanceEmiAmount {get; set;} 
        public String netDisbursement {get; set;} 
        public Decimal totalAmounttobePaidbyBorrower {get; set;}
        public Decimal totalInterestToBePaidByBorrower {get; set;}
        public string registeredPlaceOfBusinessForGst {get; set;}
        Public String chequeEcsNachBounceCharges {get; set;}
        Public String repaymentInstrumentSwapCharges {get; set;}
        public String collectionVisit {get; set;}
        Public String rateOfAdditionalInterest {get; set;}
        Public String statementOfAccount {get; set;}
        public String tollFreeNumber {get; set;}
        public String website {get; set;}
        public List<Repayment_Schedule__c> repaySchedule {get; set;} 
    }
}