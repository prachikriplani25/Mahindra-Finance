/**
* @author Salesforce.com Foundation
* @date 23/07/2023
* @testclass Form60Controller
* @description Class written to fetch data in Form60
**/
public without sharing class Form60Controller {
    
    /**
    * @description Created applicantExtId
    */
    public String applicantExtId {get; set;}
    /**
    * @description Created Wrapper instance to fetch data
    */   
    public Form60Wrapper form60Details {get; set;}
    
    /**
    * @description Return the wrapper for Approval record
    */
    public Form60Controller(){
        applicantExtId = apexPages.currentPage().getParameters().get('applicantId');
    }
    
    /**
    * @description to create wrapper data
    */
    public void getWrapperData(){
        form60Details = new Form60Wrapper();
        if(applicantExtId!=null){
            // UDBTEY 2860 : Changed from Applicant_Id__c to Id in where clause
            List<Applicant__c> applicantList = new List<Applicant__c>([SELECT Id,Applicant_Id__c, Last_Name__c, First_Name__c, Middle_Name__c, Applicant_Type__c, Father_Name__c,Date_of_Birth__c,Mobile_Number__c, Alternate_Mobile_Number__c, Loan__c, POI_Type__c , POA_Type__c, POI_ID__c,POA_ID__c,Customer_Segment__c,Declared_Annual_Gross_Income__c,Loan__r.Sanctioned_Loan_Amount__c FROM Applicant__c WHERE Id=: applicantExtId  WITH SYSTEM_MODE]);
            Applicant__c applicant= applicantList.size() > 0 ? applicantList[0] : null;
            List<Form60_Mapping__mdt> lstForm60 = [Select Id,Label,Issuing_Authority__c ,Document_Code__c from Form60_Mapping__mdt WITH SYSTEM_MODE];
            // UDBTEY 2860 : Throwing error on no records.
            if(applicant == null){
                throw new GenericException('ER0022', true); 
            }
            List<Address__c> applicantAddressList = new List<Address__c>([Select Id, Address_Line_1__c, Address_Line_2__c, Address_Line_3__c,  
                                                                          		 State__c, State_Label__c,
                                                                          		 Zip_Code__r.Name,City__c, District__c, Zip_Code_Value__c
                                                                          from Address__c 
                                                                          where Applicant__c =: applicant.Id AND 
                                                                          		Is_Active__c =true 
                                                                          WITH SYSTEM_MODE]);
            // UDBTEY 2860 : Throwing error on no records.
            if(applicantAddressList.size() == 0){
                throw new GenericException('Address record not found', true); 
            }
            //if(applicant!=null){
                form60Details.firstName = applicant.First_Name__c;
                form60Details.middleName = applicant.Middle_Name__c;
                form60Details.lastName = applicant.Last_Name__c;
                List<String> fatherName;
                if(!String.isBlank(applicant.Father_Name__c)){
                    fatherName = applicant.Father_Name__c.Split(' ');
                    form60Details.fatherSpouseFirstName = fatherName[0];  	
                    if(fatherName.size() >= 3){
                        String middleName = applicant.Father_Name__c.removeStart(fatherName[0]);
                        middleName = middleName.removeEnd(fatherName[fatherName.size() - 1]);
                        form60Details.fatherSpouseMiddleName = middleName;  
                    }
                    if(fatherName.size() >= 2){
                    	form60Details.fatherSpouseLastName= fatherName[fatherName.size() - 1]; 
                    }
                }
                form60Details.mobileNo = applicant.Mobile_Number__c;
                form60Details.telephoneNo = applicant.Alternate_Mobile_Number__c;
                List<BRE_Output__c > breList = [Select Id, Sanctioned_Loan_Amount__c  from BRE_Output__c where Loan__c =: applicant.Loan__c and Final_BRE_Output__c = true WITH SYSTEM_MODE];
                form60Details.amountOfTransaction = applicant.Loan__r.Sanctioned_Loan_Amount__c;
                form60Details.aadharNo = null;
                if(applicant.POI_Type__c == GlobalConstants.AADHAR_CARD){
                    form60Details.aadharNo = applicant.POI_ID__c ;
                }
                if(!lstForm60.isEmpty()){
                    for(Form60_Mapping__mdt objForm : lstForm60){
                        if(applicant.POI_Type__c != null){
                            if(applicant.POI_Type__c == objForm.Label){
                                form60Details.identityDocumentCode = objForm.Document_Code__c;
                                form60Details.identityIssuingAuthority = objForm.Issuing_Authority__c; 
                            }
                        }
                        
                        if(applicant.POA_Type__c != null){
                            if(applicant.POA_Type__c == objForm.Label){
                                form60Details.addressDocumentCode = objForm.Document_Code__c;
                                form60Details.addressIssuingAuthority = objForm.Issuing_Authority__c; 
                            }
                        }
                    }
                    
                    
                }
                
                if(applicant.POI_ID__c != null){
                    form60Details.documentIdentificationNumber = applicant.POI_ID__c;
                }
                
                if(applicant.POA_ID__c != null){
                    form60Details.documentAddressNumber = applicant.POA_ID__c;
                }
                
                if(applicant.Date_of_Birth__c!=null){
                    Integer temp = 0;
                    String newFormat = DateTime.newInstance(applicant.Date_of_Birth__c, Time.newInstance(12,0,0,0)).format('ddMMyyyy');
                    list<String> dateList = new List<String>();
                    For(Integer i=0; i<newFormat.length(); i++){
                        temp = newFormat.charAt(i);
                        dateList.add(String.fromCharArray( new List<integer> { temp } ));
                    }
                    form60Details.dob = dateList;
                }
                
                Integer temp1 = 0;
                String newFormat = DateTime.newInstance(System.today(), Time.newInstance(12,0,0,0)).format('ddMMyyyy');
                list<String> currentDateList = new List<String>();
                For(Integer i=0; i<newFormat.length(); i++){
                    temp1 = newFormat.charAt(i);
                    currentDateList.add(String.fromCharArray( new List<integer> { temp1 } ));
                }
                form60Details.dateOfTransaction = currentDateList;
                
                
                
                // Format the date as required (e.g., "August" for the month)
                Integer intMonth =  System.today().month();
                form60Details.strMonth = getMonthName(intMonth);
                form60Details.strDay = String.valueOf(System.today().day());
                form60Details.strYear = String.valueOf(System.today().year()).right(2);
                
                if(applicant.Customer_Segment__c != GlobalConstants.AGR_SEGMENT){
                    form60Details.income = applicant.Declared_Annual_Gross_Income__c ;
                }else{
                    form60Details.agricultureIncome = applicant.Declared_Annual_Gross_Income__c ;
                }
            //}
            
           // if(!applicantAddressList.isEmpty()){
                form60Details.flatRoomNo = applicantAddressList[0].Address_Line_1__c;
                form60Details.floorNo = applicantAddressList[0].Address_Line_2__c;
                form60Details.nameOfPremises = applicantAddressList[0].Address_Line_3__c;
                form60Details.city = applicantAddressList[0].City__c;
                form60Details.State = applicantAddressList[0].State_Label__c;
                form60Details.pincode = applicantAddressList[0].Zip_code_Value__c;
                form60Details.district = applicantAddressList[0].District__c;
            //}
        }
        
    }  
    
    /**
    * @description to create wrapper data
    * @return void 
    */  
    public class Form60Wrapper {        
        /**
        * @description firstName
        * @return String 
        */
        public String firstName {get; set;}
        /**
        * @description middleName
        * @return String 
        */
        public String middleName {get; set;}
        /**
        * @description lastName
        * @return String 
        */
        public String lastName {get; set;}
        /**
        * @description strDay
        * @return String 
        */
        public String strDay {get; set;}
        /**
        * @description strMonth
        * @return String 
        */
        public String strMonth {get; set;}
        /**
        * @description strYear
        * @return String 
        */
        public String strYear {get; set;}
        /**
        * @description dob
        * @return list<String> 
        */
        public list<String> dob {get; set;}
        /**
        * @description fatherSpouseFirstName
        * @return String 
        */
        public String fatherSpouseFirstName {get; set;}
        /**
        * @description fatherSpouseMiddleName
        * @return String 
        */
        public String fatherSpouseMiddleName {get; set;}
        /**
        * @description fatherSpouseLastName
        * @return String 
        */
        public String fatherSpouseLastName {get; set;}
        /**
        * @description flatRoomNo
        * @return String 
        */
        public String flatRoomNo {get; set;}
        /**
        * @description floorNo
        * @return String 
        */
        public String floorNo {get; set;}
        /**
        * @description nameOfPremises
        * @return String 
        */
        public String nameOfPremises {get; set;}
        /**
        * @description city
        * @return String 
        */
        public String city {get; set;}
        /**
        * @description state
        * @return String 
        */
        public String state {get; set;}
        /**
        * @description district
        * @return String 
        */
        public String district {get; set;}
        /**
        * @description pincode
        * @return String 
        */
        public String pincode {get; set;}
        /**
        * @description telephoneNo
        * @return String 
        */
        public String telephoneNo {get; set;}
        /**
        * @description mobileNo
        * @return String 
        */
        public String mobileNo {get; set;}
        /**
        * @description amountOfTransaction
        * @return String 
        */
        public Decimal amountOfTransaction {get; set;}
        /**
        * @description dateOfTransaction
        * @return String 
        */
        public list<String> dateOfTransaction {get; set;}  
        /**
        * @description aadharNo
        * @return String 
        */
        public String aadharNo {get; set;}
        /**
        * @description income
        * @return String 
        */
        public Decimal income {get; set;}
        /**
        * @description agricultureIncome
        * @return String 
        */
        public Decimal agricultureIncome {get; set;}
        /**
        * @description identityDocumentCode
        * @return String 
        */
        public String identityDocumentCode {get; set;}
        /**
        * @description addressDocumentCode
        * @return String 
        */
        public String addressDocumentCode {get; set;}
        /**
        * @description documentIdentificationNumber
        * @return String 
        */
        public String documentIdentificationNumber {get; set;}
        /**
        * @description documentAddressNumber
        * @return String 
        */
        public String documentAddressNumber {get; set;}
        /**
        * @description identityIssuingAuthority
        * @return String 
        */
        public String identityIssuingAuthority {get; set;}
        /**
        * @description addressIssuingAuthority
        * @return String 
        */
        public String addressIssuingAuthority {get; set;}
        /**
        * @description place
        * @return String 
        */
        public String place {get; set;}
    }
    
    /**
    * @description Helper method to get the full month name from the month number
    * @param monthNumber 
    * @return String 
    */    
    public  String getMonthName(Integer monthNumber) {
        String[] monthNames = new String[]{
            '', 'January', 'February', 'March', 'April', 'May', 'June',
                'July', 'August', 'September', 'October', 'November', 'December'
                };
                    
                    if (monthNumber >= 1 && monthNumber <= 12) {
                        return monthNames[monthNumber];
                    } else {
                        return '';
                    }
    }
}