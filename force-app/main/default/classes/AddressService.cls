/**
 * @description       : Its a service class to get Address object data where requried. 
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 24-02-2024
 * @last modified by  : Rohit Goel
**/
public without sharing class AddressService {
    /**
    * @description Function is created with fields that are required for LMS mapping
    * @author Rohit Goel | 06-08-2023 
    * @param loanId 
    * @return List<Address__c> 
    RG : Removed Landmark
    **/
    public static List<Address__c> getAddressLMS(Id loanId){
        List<Address__c> addressList =[SELECT Id,Zip_Code_Value__c,Related_City__r.Code__c,applicant__c,Applicant__r.Mobile_Number__c,Residence_Type__c,
                                                                                                Address_Type__c,Address_Line_1__c,Address_Line_2__c,
                                                                                                Address_Line_3__c,Zip_Code__r.Name,State__c,Residential_Status__c,
                                                                                                No_of_Years_in_Current_Address__c,City__c,District__c,Taluk__c,
                                                                                                Zip_Code__r.Area_Code__c,Zip_Code__r.City_Village__r.Code__c,Related_City__r.District__r.District_Code__c,Related_Taluk__r.Code__c,Ownership__c,
                                                                                                Applicant__r.Representative_Mobile_Number__c 
                                                                                        FROM Address__c 
                                                                                        WHERE Applicant__r.loan__c =: loanId AND Is_Active__c =true];

        return  addressList;
    }
}