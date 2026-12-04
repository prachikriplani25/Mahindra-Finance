/**
** @author        Abdul
** @date          15/06/2023
** @description   This is a controller class for LoanApplicationForm VF Page
** Modification Log:
** Test class : LoanApplicationFormControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Abdul           	15/06/2023      Initial Version
**
*/
public with sharing class LoanApplicationFormController {
    
    /**
    * @description To store the applicationId
    */
    public String applicationId {get; set;}

    /**
    * @description  Wrapper instance to fetch data
    */
    public LoanApplicationFormWrapper loanAppFormDetails {get; set;}
    
    /**
    * @description  Contructor
    */
    public LoanApplicationFormController(){
        applicationId = apexPages.currentPage().getParameters().get('id');
        
        
    }
    /********************************************************
*  Method Name: getWrapperData
*  Author Name: Abdul Hussain
* @description To create loan application form wrapper data
*/
    public void getWrapperData(){
        if(applicationId!=null){
            loanAppFormDetails = new LoanApplicationFormWrapper();
            Opportunity loanApplication = [SELECT Id,Application_Id__c,DateTimeCreated__c,Insurance_Premium__c, 
                                           Sector__c,toLabel(Contract_Type__c),MMFSL_Executive_Name__c,Sanctioned_Loan_Amount__c ,
                                           Total_Add_On_Finance_Amount__c ,Gross_Finance_Amount__c,
                                           BE_Code__c,Branch__r.Name,Branch__r.Branch_City__c,toLabel(EMI_Frequency__c),
                                           Repayment_Mode__c,
                                           (SELECT Id,Asset_Usage__c,Name,Dealer_Broker_Name__r.Name,
                                            Asset_Finance_Amount__c,Asset_Cost__c
                                            FROM Loan_Assets__r LIMIT 1),
                                           (SELECT Id,Name ,Add_On_Product_Type__c,Add_on_Funding_Amount__c,Premium__c  
                                            From Add_On_Products__r
                                            WHERE Add_to_Loan__c ='Yes' and 
                                            Is_Active__c = true)
                                           
                                           FROM Opportunity Where Id=:applicationId
                                           WITH SECURITY_ENFORCED
                                          ];
            //to create a placeholder for AddOn Products
            if(loanApplication.Add_On_Products__r.size() < 10){
                List<Add_On_Product__c> addOnProducts = loanApplication.Add_On_Products__r;
                for(Integer i=loanApplication.Add_On_Products__r.size();i<10;i++){
                    Add_On_Product__c adprod = new Add_On_Product__c();
                    addOnProducts.add(adprod);
                }
                loanAppFormDetails.addOnProducts =addOnProducts;
            }
            
            loanAppFormDetails.loanApplication = loanApplication;
            List<Applicant__c> applicantRecords = [SELECT Id,toLabel(Constitution__c),toLabel(Title__c),First_Name__c,Middle_Name__c,
                                                   Last_Name__c,Gender__c,Date_of_Birth__c,Age__c,Marital_Status__c,
                                                   Father_Name__c,Spouse_Name__c,Mother_Name__c,Politically_Exposed_Person__c,
                                                   Nationality__c,Alternate_Mobile_Number__c,Mobile_Number__c,Email_Id__c,
                                                   // Id Details
                                                   PAN_ID__c,Use_Form_60__c,PAN_Availability__c,POI_Type__c,POA_Type__c,POA_ID__c,
                                                   POI_ID__c,Business_Stability_In_Years__c,Date_of_Incorporation__c,
                                                   // Profile/Employment Details
                                                   toLabel(Customer_Segment__c),toLabel(Customer_Sub_Segment__c),Declared_Annual_Gross_Income__c,
                                                   Total_Employment__c,Religion__c,Category__c, toLabel(Education_Qualification__c),
                                                   Entity_Name__c,Entity_Type__c,
                                                   //Customer Profile
                                                   Landholding__c,Agriculture_Category__c,PSL_Category__c,Purpose_of_Loan__c, 
                                                   Applicant_Type__c,
                                                   (SELECT Id, Address_Line_1__c, Address_Line_2__c, Same_as_Registered_Address__c,
                                                    Address_Line_3__c,Address_Type__c, Communication_Address__c,
                                                    Same_as_Residence_Address__c,City__c ,Zip_Code_Value__c,
                                                    Related_City__c,Related_Taluk__c,
                                                    toLabel(Related_City__r.District__r.State__c),toLabel(Related_Taluk__r.District__r.State__c),
                                                    District__c,State__c,Same_as_Permanent_address__c,
                                                    Ownership__c, Residence_Type__c,No_of_Years_in_Current_Address__c                                                     		
                                                    From Addresses__r WHERE Is_Active__c =true),
                                                   (SELECT Id,Number_of_Dependents__c,Number_of_family_members__c,Number_of_earning_family_members__c
                                                    From Viability_Templates__r LIMIT 1),
                                                   (Select Id, Reference_Name_1__c, Reference_Name_2__c, Reference_Mobile_Number_1__c, Reference_Mobile_Number_2__c  From Query_Verifications__r)
                                                   FROM Applicant__c
                                                   WHERE Loan__c =:applicationId
                                                   WITH SECURITY_ENFORCED];
            ApplicantDetailsWrapper primaryApplicant = new ApplicantDetailsWrapper();
            ApplicantDetailsWrapper coApplicant = new ApplicantDetailsWrapper();
            ApplicantDetailsWrapper guarantor = new ApplicantDetailsWrapper();
            ApplicantDetailsWrapper reference1 = new ApplicantDetailsWrapper();
            ApplicantDetailsWrapper reference2 = new ApplicantDetailsWrapper();
			
            for(Applicant__c appli:applicantRecords){
                
                String fullName;
                ApplicantDetailsWrapper appdetailWrapper = new ApplicantDetailsWrapper();
                if( appli.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL){
                    fullName =appli.Entity_Name__c;
                }else{
                    if(appli.Middle_Name__c != NULL){
                        fullName = appli.Title__c+'. '+ appli.First_Name__c+' '+appli.Middle_Name__c+' '+appli.Last_Name__c;
                    }
                    else{
                        fullName = appli.Title__c+'. '+appli.First_Name__c+' '+appli.Last_Name__c;
                    }
                }
                appdetailWrapper.fullName = fullName;
                appdetailWrapper.details = appli;
                if( appli.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL && appli.Constitution__c!=GlobalConstants.SOLE_PROPRIETORSHIP){
                    appdetailWrapper.permanentAddress = getAddressByType('Registered Office Address',appli.Addresses__r);
                    if(checkCommuSameAsPermanent(appli.Addresses__r)){
                        appdetailWrapper.currentAddress = appdetailWrapper.permanentAddress;
                    }else{
                        appdetailWrapper.currentAddress = getAddressByType('Principal Place of Business',appli.Addresses__r);
                    }
                }else{
                    appdetailWrapper.permanentAddress = getAddressByType('Permanent',appli.Addresses__r);
                    if(checkCommuSameAsPermanent(appli.Addresses__r)){
                        appdetailWrapper.currentAddress = appdetailWrapper.permanentAddress;
                    }else{
                        appdetailWrapper.currentAddress = getAddressByType('Current',appli.Addresses__r);
                    }
                }
                appdetailWrapper.viabilityTemplate = appli.Viability_Templates__r !=null && !appli.Viability_Templates__r.isEmpty() 
                    ? appli.Viability_Templates__r[0] : null;
                
                if(!String.isblank(appli.Father_Name__c) && String.isblank(appli.Spouse_Name__c)){
                    appdetailWrapper.fatherSpouseName = appli.Father_Name__c  ;
                }else  if(String.isblank(appli.Father_Name__c) && !String.isblank(appli.Spouse_Name__c)){
                    appdetailWrapper.fatherSpouseName = appli.Spouse_Name__c  ;
                }else  if(!String.isblank(appli.Father_Name__c) && !String.isblank(appli.Spouse_Name__c)){
                    appdetailWrapper.fatherSpouseName = appli.Father_Name__c + ' / ' + appli.Spouse_Name__c;
                }
               
                if(appli.Applicant_Type__c =='Applicant'){
                    primaryApplicant = appdetailWrapper;
                }else if(appli.Applicant_Type__c =='Co-Applicant'){
                    coApplicant = appdetailWrapper;
                }else if(appli.Applicant_Type__c =='Guarantor'){
                    guarantor = appdetailWrapper;
                }else if(appli.Applicant_Type__c =='Reference'){
                    if(reference1.details ==null){
                        reference1 = appdetailWrapper;
                    }else if(reference2.details ==null){
                        reference2 = appdetailWrapper;
                    }
                }
            }
            
            loanAppFormDetails.primaryApplicant = primaryApplicant;
            loanAppFormDetails.coApplicant = coApplicant;
            loanAppFormDetails.guarantor = guarantor;
            loanAppFormDetails.reference1 = reference1;
            loanAppFormDetails.reference2 = reference2;
            if(!primaryApplicant.details.Query_Verifications__r.isEmpty()){
                loanAppFormDetails.reference = primaryApplicant.details.Query_Verifications__r;
            }
            if(primaryApplicant.viabilityTemplate != null && primaryApplicant.viabilityTemplate.Number_of_Dependents__c != null){
                 loanAppFormDetails.dependentMembers = String.valueOf(primaryApplicant.viabilityTemplate.Number_of_Dependents__c);  
            }
            
            String customerProfile;

            if(primaryApplicant.details.PSL_Category__c == GlobalConstants.PSL_CATEGORY_AGRICULTURE_WITH_LANDHOLDING){
                customerProfile = primaryApplicant.details.Landholding__c;
            }
            else if(primaryApplicant.details.PSL_Category__c == GlobalConstants.PSL_CATEGORY_DISTRESS){
                customerProfile = GlobalConstants.OTHERS_VALUE;
            }
            else if(primaryApplicant.details.PSL_Category__c == GlobalConstants.PSL_CATEGORY_NON_PSL){
                customerProfile = GlobalConstants.PSL_CATEGORY_NON_PSL;
            }
            
            loanAppFormDetails.customerProfile = customerProfile;
            
            loanAppFormDetails.fax = Document_Generation_Template_Constant__mdt.getInstance('LAF_fax')?.value__c;
            loanAppFormDetails.website = Document_Generation_Template_Constant__mdt.getInstance('LAF_Website')?.value__c;
            loanAppFormDetails.phoneNumber = Document_Generation_Template_Constant__mdt.getInstance('LAF_Phone')?.value__c;
            loanAppFormDetails.companyRegisteredOffice = Document_Generation_Template_Constant__mdt.getInstance('LAF_Registered_Address')?.Value__c;
            loanAppFormDetails.corporateOfficeAddress = Document_Generation_Template_Constant__mdt.getInstance('LAF_Corporate_Office_Address')?.value__c;
            loanAppFormDetails.cinNumber = Document_Generation_Template_Constant__mdt.getInstance('LAF_CIN')?.value__c;
        }
    }
    
    /**
    * @description  Main Wrapper class
    */
    
    public class LoanApplicationFormWrapper{

         /** @description  To populate the loan application record */
        public Opportunity loanApplication {get;set;}
        /** @description  To populate addOnProducts records */
        public List<Add_On_Product__c> addOnProducts {get;set;}
        /** @description  To populate addOnProducts records */
        public List<Query_Verification__c> reference {get;set;}
        /** @description  To populate primaryApplicant record */
        public ApplicantDetailsWrapper primaryApplicant {get;set;}
        /** @description  To populate coApplicant record */
        public ApplicantDetailsWrapper coApplicant {get;set;}
         /** @description  To populate guarantor record */
        public ApplicantDetailsWrapper guarantor {get;set;}
         /** @description  To populate reference1 record */
        public ApplicantDetailsWrapper reference1 {get;set;}
        /** @description  To populate reference2 record */
        public ApplicantDetailsWrapper reference2 {get;set;}
        /** @description  To populate customerProfile details */
        public String customerProfile {get;set;}
        /** @description  To populate dependentMembers details */
        public String dependentMembers {get;set;} 
        /** @description  To populate fax value */
        public String fax {get;set;}
        /** @description  To populate website value */
        public String website {get;set;}
        /** @description  To populate Phone number value */
        public String phoneNumber {get;set;}
        /** @description  To populate Registered Office value */
        public String companyRegisteredOffice {get;set;}
        /** @description  To populate corporate address value */
        public String corporateOfficeAddress {get;set;}
        /** @description  To populate cin Number value */
        public String cinNumber {get;set;}
    }
    
    /**
    * @description ApplicantDetailsWrapper wrapper class
    */
    public class ApplicantDetailsWrapper{
        /** @description  To populate applicant fullName details */
        public String fullName {get;set;}
        /** @description  To populate fatherSpouseName details */
        public String fatherSpouseName {get;set;}      
         /** @description  To populate applicant details */
        public Applicant__c details {get;set;} 
        /** @description  To populate applicant permanent details */
        public AddressWrapper permanentAddress {get;set;}
        /** @description  To populate applicant currentAddress details */
        public AddressWrapper currentAddress {get;set;}
        /** @description  To populate applicant viabilityTemplate details */
        public Viability_Template__c viabilityTemplate {get;set;}
    }
    
    /** 
    * @description AddressWrapper wrapper class
    */
    public class AddressWrapper{
        /** @description  To populate applicant addressLine details */
        public String addressLine {get;set;} 
        /** @description  To populate applicant city details */
        public String city {get;set;} 
         /** @description  To populate applicant pincode details */
        public String pincode {get;set;} 
        /** @description  To populate applicant state details */
        public String state {get;set;} 
        /** @description  To populate applicant district details */
        public String district {get;set;} 
        /** @description  To populate applicant ownership details */
        public String ownership {get;set;}
        /** @description  To populate applicant residenceType details */
        public String residenceType {get;set;}
        /** @description  To populate applicant noOfYears details */
        public Decimal noOfYears {get;set;}
        
        
    }
    /********************************************************
    * Method Name: getAddressByType
    * Author Name: Abdul Hussain
    * @description To get specific addres type record from the list of address records
    * @param addressType type of address
    * @param addressList List<Address__c>
    * @return AddressWrapper
    */
    private AddressWrapper getAddressByType(String addressType,List<Address__c> addressList){
        AddressWrapper addrWrap = new AddressWrapper();
        Address__c address = new Address__c();
        for(Address__c addr:addressList){
            if(addr.Address_Type__c == addressType){
                address = addr;
                break;
            }
        }

        addrWrap.addressLine = address.Address_Line_1__c;
        if(address.Address_Line_2__c!=null){
            addrWrap.addressLine += ' , '+address.Address_Line_2__c;
        }
        if(address.Address_Line_3__c!=null){
            addrWrap.addressLine += ' , '+address.Address_Line_3__c;
        }
        
        addrWrap.city = address.City__c;
        addrWrap.pincode = address.Zip_Code_Value__c;
        String stateName;
        if (address.Related_City__c!= null) {
            stateName = address.Related_City__r.District__r.State__c;
        } else if (address.Related_Taluk__c!= null) {
            stateName = address.Related_Taluk__r.District__r.State__c;
        } else {
            stateName = null;
        }
        addrWrap.state = stateName;
        addrWrap.district = address.District__c;
        addrWrap.ownership = address.Ownership__c;
        addrWrap.residenceType = address.Residence_Type__c;
        addrWrap.noOfYears = address.No_of_Years_in_Current_Address__c;
        return addrWrap;
    }
    /********************************************************
    * Method Name: checkCommuSameAsPermanent
    * Author Name: Abdul Hussain
    * @description To check whether communication address is same as permanent address
    * @param addressList list of address records
    * @return Boolean
    */
    private Boolean checkCommuSameAsPermanent(List<Address__c> addressList){
        Boolean result = false;
        for(Address__c addr:addressList){
            if(addr.Communication_Address__c == 'Yes' && (addr.Same_as_Permanent_address__c || addr.Same_as_Registered_Address__c)){
                result = true;
                break;
            }
        }
        return result;
    }
}