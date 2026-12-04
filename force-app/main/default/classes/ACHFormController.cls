/**
** @author        Yogesh Aidasani
** @date          27/10/2023
** @description   This is a controller class for ACH Form VF Page
** Modification Log:
** Test class : ACHFormControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Yogesh Aidasani        27/10/2023      Initial Version
**
*/
public without sharing class ACHFormController {
    
    /**
* @description To store the applicationId
*/
    public String applicationId {get; set;}
    
    /**
* @description  Wrapper instance to fetch data
*/
    public ACHFormWrapper achDetails {get; set;}
    
    /**
* @description  Contructor
*/
    public ACHFormController(){
        applicationId = apexPages.currentPage().getParameters().get('id');
        
    }
    
/**
* @description
* This method is used to prepare wrapper data
**/    
    public void getWrapperData(){
        if(applicationId!=null){
            achDetails = new ACHFormWrapper();
            List<Opportunity> loanApplicationList = [Select Id, EMI_Start_Date__c, EMI_Frequency__c,Application_Number__c,Offer_EMI__c,
                                                     Repayment_Account_From__c,Sanctioned_Loan_Amount__c,Branch__r.Branch_State_Code__c
                                                     from Opportunity 
                                                     where Id =: applicationId WITH SYSTEM_MODE];
            
            if(loanApplicationList!=null && !loanApplicationList.isEmpty()){
               
                achDetails.repaymentFrequency = loanApplicationList[0].EMI_Frequency__c;
                achDetails.applicationNumber = loanApplicationList[0].Application_Number__c;
                if(loanApplicationList[0].Branch__c != null){
                    State_Sponsor_Mapping__mdt stateSponsorMapping = State_Sponsor_Mapping__mdt.getInstance('SC_'+loanApplicationList[0].Branch__r.Branch_State_Code__c);
                    if(stateSponsorMapping != null){
                        achDetails.sponsorName = stateSponsorMapping.Sponsor_Name__c;
                        achDetails.utilityCode = stateSponsorMapping.Utility_Code__c;
                    }
                }  
            }
            achDetails.currentDate = Utility.getCharacterList(System.now().format('ddMMyyyy')); 
            
            List<Repayment_Detail__c> repaymentDetailList = [SELECT Id, First_Installment_Month__c, Installment_End_Date__c,
                                                             (Select Id,Amount__c From Repayment_Schedules__r WHERE Is_Active__c = TRUE ORDER BY Installment_Number__c ASC limit 2) 
                                                             FROM Repayment_Detail__c 
                                                             WHERE Loan_Application__c =: applicationId
                                                             WITH SYSTEM_MODE];
            if(repaymentDetailList != null && !repaymentDetailList.isEmpty()){
                if(repaymentDetailList[0].First_Installment_Month__c != null){
                    achDetails.emiStartDate = Utility.getCharacterList(DateTime.newInstance(repaymentDetailList[0].First_Installment_Month__c, Time.newInstance(0,0,0,0)).format('ddMMyyyy')); 
                    achDetails.emiEndDate = Utility.getCharacterList(DateTime.newInstance(repaymentDetailList[0].First_Installment_Month__c.addMonths(120), Time.newInstance(0,0,0,0)).format('ddMMyyyy')); 
                }else{
                    achDetails.emiStartDate = new List<String>{'d','d','m','m','y','y','y','y'};
                    achDetails.emiEndDate = new List<String>{'d','d','m','m','y','y','y','y'};
                }
                if(!loanApplicationList.isEmpty()){
                	achDetails.emiAmount =  loanApplicationList[0].Sanctioned_Loan_Amount__c != null ? loanApplicationList[0].Sanctioned_Loan_Amount__c : 0;
                }
                if(achDetails.emiAmount != null){
                    achDetails.amountInWords = NumberToWordConversion.convertToText((Long)achDetails.emiAmount);  
                }
            }
            /*List<BRE_Output__c> breList = [Select Id, Installment_Final_EMI__c from BRE_Output__c where loan__c =: applicationId WITH SYSTEM_MODE];
            if(breList!=null && !breList.isEmpty()){
                achDetails.emiAmount = breList[0].Installment_Final_EMI__c != null ? Math.ceil(breList[0].Installment_Final_EMI__c) : 0;
                if(achDetails.emiAmount!=null){
                    achDetails.amountInWords = NumberToWordConversion.convertToText((Long)achDetails.emiAmount);  
                }
                
            }*/
            List<Applicant__c> applicantList = [Select Id from Applicant__c where Loan__c =: applicationId WITH SYSTEM_MODE];
            if(applicantList!=null && !applicantList.isEmpty()){
                List<Banking_Detail__c> bankDetailList;
                if(loanApplicationList[0].Repayment_Account_From__c == null)
                {
                    bankDetailList = [Select Id, Applicant__r.Applicant_Full_Name__c, Applicant__r.Mobile_Number__c,Account_Holders_Name__c,Account_Status__c,
                                             Account_Type__c, Account_Number__c, IFSC_Code__c, Bank_Name__c,Bank_Branch_Master__r.Branch_Code__c  
                                      from Banking_Detail__c 
                                      where Applicant__r.Applicant_Type__c =: GlobalConstants.APPLICANT AND
                                            Applicant__r.Loan__c =: applicationId
                                      WITH SYSTEM_MODE];
                }else{
                    bankDetailList = [Select Id, Applicant__r.Applicant_Full_Name__c, Applicant__r.Mobile_Number__c,Account_Holders_Name__c,Account_Status__c,
                                      Account_Type__c, Account_Number__c, IFSC_Code__c, Bank_Name__c,Bank_Branch_Master__r.Branch_Code__c
                                      from Banking_Detail__c 
                                      where Applicant__c =: loanApplicationList[0].Repayment_Account_From__c AND
                                            Applicant__r.Loan__c =: applicationId
                                      WITH SYSTEM_MODE];
                }
                if(bankDetailList!=null && !bankDetailList.isEmpty()){
                    if( bankDetailList[0].Bank_Branch_Master__r != null ){
                        achDetails.branchCode = bankDetailList[0].Bank_Branch_Master__r.Branch_Code__c;
                        /*Branch__c branch = [Select Id, Name,Branch_State_Code__c from Branch__c where Branch_Code__c =: achDetails.branchCode WITH SYSTEM_MODE];
                        if(branch != null){
                            State_Sponsor_Mapping__mdt stateSponsorMapping = State_Sponsor_Mapping__mdt.getInstance('SC_'+branch.Branch_State_Code__c);
                            if(stateSponsorMapping != null){
                                achDetails.sponsorName = stateSponsorMapping.Sponsor_Name__c;
                                achDetails.utilityCode = stateSponsorMapping.Utility_Code__c;
                            }
                        }*/
                    }
                    achDetails.accountType = bankDetailList[0].Account_Type__c;  
                    achDetails.accountNumber = Utility.getCharacterList(bankDetailList[0].Account_Number__c);
                    achDetails.bankName = bankDetailList[0].Bank_Name__c;
                    achDetails.ifscCode = Utility.getCharacterList(bankDetailList[0].IFSC_Code__c);
                    if(bankDetailList[0].Account_Status__c=='VALID'){
                     	achDetails.applicantName = bankDetailList[0].Account_Holders_Name__c;
                    }else{
                        achDetails.applicantName = '_______________________';
                    }
                    achDetails.applicantMobileNumber = bankDetailList[0].Applicant__r.Mobile_Number__c;
                }
            }
        }
        
    }   
    public Class ACHFormWrapper{
         /**
* @description applicantName
* @return String 
*/
        public String applicantName {get; set;}
 /**
* @description accountType
* @return String 
*/        
        public String accountType {get; set;}
 /**
* @description ifscCode
* @return List 
*/        
        public List<String> ifscCode {get; set;}
 /**
* @description accountNumber
* @return List 
*/        
        public List<String> accountNumber {get; set;}
 /**
* @description bankName
* @return String 
*/        
        public String bankName {get; set;}
 /**
* @description applicantMobileNumber
* @return String 
*/        
        public String applicantMobileNumber {get; set;}
 /**
* @description emiAmount
* @return Decimal 
*/        
        public Decimal emiAmount {get; set;}
 /**
* @description amountInWords
* @return String 
*/        
        public String amountInWords {get; set;}
 /**
* @description repaymentFrequency
* @return String 
*/        
        public String repaymentFrequency {get; set;}
 /**
* @description emiStartDate
* @return List 
*/        
        public List<String> emiStartDate {get; set;}
 /**
* @description applicationNumber
* @return String 
*/        
        public String applicationNumber {get; set;}
 /**
* @description emiEndDate
* @return List 
*/        
        public List<String> emiEndDate {get; set;}
    /**
    * @description currentDate
    * @return List 
    */ 
        public List<String> currentDate {get; set;}
    /**
    * @description branchCode
    * @return String 
    */ 
        public String branchCode {get; set;}
    /**
    * @description branchCode
    * @return String 
    */ 
        public String sponsorName {get; set;}
    /**
    * @description branchCode
    * @return String 
    */ 
        public String utilityCode {get; set;}
        
    }
}