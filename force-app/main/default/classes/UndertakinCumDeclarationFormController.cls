/**
* @author Apoorva Agrawal
* @date 15/06/2023
* @description Controller for UndertakinCumDeclarationForm pdf VF page
*/
public with sharing class UndertakinCumDeclarationFormController {
    
    public String appExtId {get; set;}

    //Created Wrapper instance to fetch data
    public UndertakinCumDeclarationWrapper undertakinCumDetails {get; set;}

    public UndertakinCumDeclarationFormController(){
        appExtId = apexPages.currentPage().getParameters().get('applicantId');
        System.debug(LoggingLevel.INFO, 'appExtId:' +appExtId);
        
    }
    
    /*******************************************************************************************************
    * @description Setting up Wrapper Data
    */
    public void getWrapperData(){
        
        undertakinCumDetails = new UndertakinCumDeclarationWrapper();
        // objApplicant
        // // UDBTEY 2860 : Changed from Applicant_Id__c to Id in where clause
        List<Applicant__c> applicantList = new List<Applicant__c>([SELECT Id,Spouse_Name__c,Name_as_per_POI__c ,Name_as_per_POA__c ,POI_Type__c ,POA_Type__c , Father_Name__c,Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c,Age__c,Loan__c,Loan__r.Branch__r.Name, Loan__r.Branch__r.Branch_Code__c,Loan__r.DateTimeCreated__c 
                                    FROM Applicant__c 
                                    WHERE Id=: appExtId
                                    WITH SYSTEM_MODE]);
        
        Applicant__c objApplicant= applicantList.size() > 0 ? applicantList[0] : null;
        // UDBTEY 2860 : Throwing error on no records.
        if(objApplicant == null){
            throw new GenericException('ER0022', true); 
        }
        List<Address__c> addrssList = [SELECT Id, Applicant__c,District__c, City__c, State__c, Zip_Code__r.Name 
                                        FROM Address__c 
                                            WHERE Applicant__c =: objApplicant.Id and Communication_Address__c = 'Yes' and Address_Type__c = 'Current' AND Is_Active__c =true
                                        WITH SYSTEM_MODE];
        // UDBTEY 2860 : Throwing error on no records.
        if(addrssList.size() == 0){
            throw new GenericException('Address record not found', true); 
        }
        
        DateTime dateTimeValue = objApplicant.Loan__r.DateTimeCreated__c; // Replace with your DateTime value
        String dateValue = dateTimeValue.format('dd/MM/yyyy');
        String strMiddleName = '';
        
        if(objApplicant.Middle_Name__c != null){
            strMiddleName = objApplicant.Middle_Name__c;
        }
        if(!String.isblank(objApplicant.Name_as_per_POI__c)){
        undertakinCumDetails.namePOI = objApplicant.Name_as_per_POI__c;
            }
        if(!String.isblank(objApplicant.Name_as_per_POA__c)){
        undertakinCumDetails.namePOA = objApplicant.Name_as_per_POA__c;
            }
        
        if(objApplicant.POI_Type__c == 'Aadhar_No'){
        undertakinCumDetails.nameAadhaar = objApplicant.Name_as_per_POI__c;
        } else if(objApplicant.POA_Type__c == 'Aadhar_No'){
          undertakinCumDetails.nameAadhaar = objApplicant.Name_as_per_POA__c;  
        }else{
             undertakinCumDetails.nameAadhaar = '';
        }
        
        
        undertakinCumDetails.applicantCreatedDate = dateValue;
        undertakinCumDetails.applicantAge = objApplicant.Age__c;
        undertakinCumDetails.applicantName = objApplicant.First_Name__c+' '+strMiddleName+' '+objApplicant.Last_Name__c;
        undertakinCumDetails.branchAddress = objApplicant.Loan__r.Branch__r.Name+' - '+objApplicant.Loan__r.Branch__r.Branch_Code__c;
        
        if(!String.isblank(objApplicant.Father_Name__c) && String.isblank(objApplicant.Spouse_Name__c)){
         undertakinCumDetails.applicantFatherSpouseName = objApplicant.Father_Name__c  ;
        }else  if(String.isblank(objApplicant.Father_Name__c) && !String.isblank(objApplicant.Spouse_Name__c)){
         undertakinCumDetails.applicantFatherSpouseName = objApplicant.Spouse_Name__c  ;
        }else  if(!String.isblank(objApplicant.Father_Name__c) && !String.isblank(objApplicant.Spouse_Name__c)){
         undertakinCumDetails.applicantFatherSpouseName = objApplicant.Father_Name__c + '/' + objApplicant.Spouse_Name__c;
            }
        
       
        
        for(Address__c objAddress : addrssList){
            if (addrssList != NULL && !addrssList.isEmpty() && objAddress.Applicant__c == objApplicant.Id ) {
                undertakinCumDetails.applicantAddress = objAddress.District__c+' '+ objAddress.City__c+' '+ objAddress.State__c+' '+ objAddress.Zip_Code__r.Name;
            }
        }
    }
    
 
    
    /*******************************************************************************************************
    * @description Declaration of variables in wrapper
    */   
    public class UndertakinCumDeclarationWrapper {
        
        public String applicantName {get; set;}
        public String namePOI {get; set;}
        public String namePOA {get; set;}
        public String nameAadhaar {get; set;}
        public String applicantFatherSpouseName {get; set;}
        public String applicantCreatedDate {get; set;}
        public Decimal applicantAge {get; set;}
        public String applicantAddress {get; set;}
        public String branchAddress {get; set;}
        
    }
    
}