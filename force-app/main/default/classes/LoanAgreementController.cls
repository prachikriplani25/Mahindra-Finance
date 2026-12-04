/**
** @author        Abdul Hussain
** @date          14/11/2023
** @description   This class is used as a controller for LoanAgreement PDF
** Test class :   LoanAgreementControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         14/11/2023     UDBTEY-4132      Initial Version
**
*/
public with sharing class LoanAgreementController {

      
    /**
    * @description To store the applicationId
    */
    public String applicationId {get; set;}

    /**
    * @description  Wrapper instance to fetch data
    */
    public LoanAgreementWrapper loanAgreementDetails {get; set;}
    
    /**
    * @description  Contructor
    */
    public LoanAgreementController(){
        applicationId = apexPages.currentPage().getParameters().get('id');        
    }
    
    /********************************************************
    *  Method Name: getWrapperData
    *  Author Name: Abdul Hussain
    * @description To create loan agreement form wrapper data
    */
    public void getWrapperData(){
        if(applicationId!=null){
            loanAgreementDetails = new LoanAgreementWrapper();
            Opportunity loanApplication = [SELECT Id,Application_Id__c,MMFSL_Executive_Name__c,Loan_Account_Number__c,
                                           BE_Code__c,Branch__r.Name,Branch__r.Branch_City__c,Branch__r.Branch_Flat__c,
                                           Branch__r.Branch_Pincode__c,Branch__r.Branch_Address_Line_2__c,
                                           Branch__r.Branch_State__c,Branch__r.Branch_District__c,
                                           Branch__r.Branch_Address_Line_3__c,Sector__c,loan_asset__r.name,
                                           (SELECT Id,Title__c,First_Name__c,Middle_Name__c,Applicant_Type__c,Applicant_Full_Name__c, 
                                           	Last_Name__c FROM Applicants__r)
                                           FROM Opportunity Where Id=:applicationId
                                           WITH SYSTEM_MODE
                                          ];
            List<String> coApplicantsNameList = new List<String>();
            List<String> guarantorsNameList = new List<String>();

            // to populate the fullnames of the applicants
            for(Applicant__c applicant : loanApplication.Applicants__r){
               
                String fullName;
                if(applicant.Middle_Name__c != NULL){
                    fullName = applicant.Title__c+' '+ applicant.First_Name__c+' '+applicant.Middle_Name__c+' '+applicant.Last_Name__c;
                }
                else{
                    fullName = applicant.Title__c+' '+applicant.First_Name__c+' '+applicant.Last_Name__c;
                }
                if(applicant.Applicant_Type__c == GlobalConstants.APPLICANT ){
                    loanAgreementDetails.applicantfullName = fullName;
                }
                if(applicant.Applicant_Type__c == GlobalConstants.CO_APPLICANT ){
                     coApplicantsNameList.add(fullName);
                    
                }
                if(applicant.Applicant_Type__c == GlobalConstants.GUARANTOR ){
                    guarantorsNameList.add(fullName);
                }
            }
            loanAgreementDetails.loanApplication = loanApplication;
            loanAgreementDetails.coApplicantsNameList = coApplicantsNameList.isEmpty() ? new List<String>{' '} : coApplicantsNameList;
            loanAgreementDetails.guarantorsNameList = guarantorsNameList.isEmpty() ? new List<String>{' '} : guarantorsNameList;
            
            // to populate date fields
            DateTime currentDate = System.today();
            loanAgreementDetails.todaysDate = currentDate.format('dd/MM/yyyy');
            loanAgreementDetails.day = currentDate.format('dd');
            loanAgreementDetails.month = currentDate.format('MMMM');
            loanAgreementDetails.year = currentDate.format('yy');
             // to populate branch address
            String branchAddress = '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Flat__c) ? loanApplication.Branch__r.Branch_Flat__c : '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Address_Line_2__c) ?  ' ' + loanApplication.Branch__r.Branch_Address_Line_2__c : '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Address_Line_3__c) ?  ' ' + loanApplication.Branch__r.Branch_Address_Line_3__c : '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_City__c) ?  ' ' + loanApplication.Branch__r.Branch_City__c : '';
            branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Pincode__c) ?  '-' + loanApplication.Branch__r.Branch_Pincode__c : '';
            loanAgreementDetails.branchAddress = branchAddress;
            
            loanAgreementDetails.tollFreeNumber = Document_Generation_Template_Constant__mdt.getInstance('LA_Toll_Free_Number')?.value__c;
            loanAgreementDetails.website = Document_Generation_Template_Constant__mdt.getInstance('LA_Website')?.value__c;
            loanAgreementDetails.landlineNumber = Document_Generation_Template_Constant__mdt.getInstance('LA_Landline_Number')?.value__c;
            loanAgreementDetails.companyfullAddress = Document_Generation_Template_Constant__mdt.getInstance('LA_Company_Full_Address')?.Value_Long__c;
            loanAgreementDetails.corporateOfficeAddress = Document_Generation_Template_Constant__mdt.getInstance('LA_Corporate_Office_Address')?.value__c;
        }
    }
    
    
    
    /**
    * @description  Main Wrapper class
    */
    public class LoanAgreementWrapper{
        /** @description  To populate the loan application record */
        public Opportunity loanApplication {get;set;}
        
        /** @description  To populate applicant fullName details */
        public String applicantfullName {get;set;}
        
         /** @description  To populate co-applicant details details */
        public List<String> coApplicantsNameList {get;set;}
            
        /** @description  To populate guarantor name details */
        public List<String> guarantorsNameList {get;set;}
        
        /** @description  To populate day value */
        public String day {get;set;}
        
        /** @description  To populate month value */
        public String month {get;set;}
        
         /** @description  To populate year value */
        public String year {get;set;}
        
        /** @description  To populate year value */
        public String todaysDate {get;set;}
        
        /** @description  To populate branchAddress value */
        public String branchAddress {get;set;}
        
        /** @description  To populate tollFreeNumber value */
        public String tollFreeNumber {get;set;}
        
        /** @description  To populate website value */
        public String website {get;set;}
        
        /** @description  To populate landline number value */
        public String landlineNumber {get;set;}
        
        /** @description  To populate company fulladdree value */
        public String companyfullAddress {get;set;}
        
        /** @description  To populate corporate address value */
        public String corporateOfficeAddress {get;set;}
    }
    
}