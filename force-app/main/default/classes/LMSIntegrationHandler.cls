/**
 * @description       : This Class is created to make a post call to LMS System via APIGEE middleware. 
 * Only create Application function is exposed which can be used to do the ground work before making the call to external system.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 06-11-2023
 * @last modified by  : Rohit Goel
**/
public without sharing class LMSIntegrationHandler extends IntegrationHandler{
    Id loanApplicationId; // Stores the loan application Id
    String uuidValue; // Stores the reference number 
    Opportunity opp; // Stores the Opportunity instance
    Repayment_Detail__c rd;  // Stores the Repayment Detail Instance 
    Id primaryApplicantId;  //  Stores the primary applicant Id
    Banking_Detail__c bDetail; // Stores the banking detail instance 
    List<Applicant__c> allApplicants; // Stores the all applicant data
    List<Id> applicantsId; // Stores the list of applicant Id (Applicant and Co-Applicant only)
    Map<Id,List<LMSWrapper.AddressDetails>> apltoAddMap;
    Loan_Asset__c loanAsset;
    public LMSService service;//Service instance at class level
    String productCode;
    public LMSIntegrationHandler(Id loanApplication, Id primaryApplicant){
        this.loanApplicationId = loanApplication;
        this.primaryApplicantId = primaryApplicant; 
    }
/**
* @description Created this function to return metadata value on the basis of instance value passed.
* @author Rohit Goel | 06-08-2023 
* @param instanceName 
* @return String 
**/
private String getMetadataValue(String instanceName){
    // So that picklists with spaces in between are also matched with corresponding metadata record.
    String instance = instanceName.remove('/').remove('&').remove('-').remove('(').remove(')');
    //String instance = instanceName.replaceAll('[^a-zA-Z0-9/_]','');
    instance = instance.replaceAll('\\s+', '_');
    return LMS_Mappings__mdt.getInstance(instance) !=null ? LMS_Mappings__mdt.getInstance(instance)?.Value__c : null ;
}
/**
* @description This is the main method where all the mapping for LMS is taking place.
* @author Rohit Goel | 06-08-2023 
* @return String 
**/
private String dataGenerator(){
    LMSWrapper lmsWrapper= new LMSWrapper();
    lmsWrapper.productProcessor = getMetadataValue('Product_Processor');  
    lmsWrapper.userName = getMetadataValue('Username');
    lmsWrapper.branchCode =  getOpportunityInfo().Branch__r.Branch_Code__c ; 
    service =new LMSService(loanApplicationId,True);
   
    lmsWrapper.productTypeCode =  service.getProductCode().Product_Type_Code__c;
    lmsWrapper.moveToNextStageFlag = Boolean.valueOf(getMetadataValue('True_Flag'));
    lmsWrapper.uniqueIdentifier = uuidValue;
    LMSWrapper.executeChecklist = true;
    try{
        allApplicants = ApplicantService.getApplicantLMS(loanApplicationId);
    }
    catch(Exception e){
        throw new GenericException('ER0022',true);
    }
    lmsWrapper.applicantInformation = getApplicantInformation(allApplicants);
    lmsWrapper.loanDetails = getLoanDetails();
    //lmsWrapper.instrumentDetails= getInstrumentDetails();
    return JSON.serialize(lmsWrapper);
}
/**
* @description Function is created to return applicant JSON
* @author Rohit Goel | 06-08-2023 
* @param allApplicants 
* @return List<LMSWrapper.ApplicantInformation> 
**/
    private List<LMSWrapper.ApplicantInformation> getApplicantInformation(List<Applicant__c> allApplicants){
        apltoAddMap = getAddressDetails();
        applicantsId = new List<Id>();
        List<LMSWrapper.ApplicantInformation> applicantInformation = new List<LMSWrapper.ApplicantInformation>();
        for(Applicant__c app : allApplicants){
            If(app.Applicant_Type__c !='Other'){
                LMSWrapper.ApplicantInformation applicant = new LMSWrapper.ApplicantInformation();
                applicant.partyRelationship  = app.Applicant_Type__c == GlobalConstants.APPLICANT ? null : getMetadataValue(app.Party_Relationship__c) !=null ?  getMetadataValue(app.Party_Relationship__c) : app.Party_Relationship__c   ; 
                applicant.partyRole = Integer.valueOf(getMetadataValue(app.Applicant_Type__c)); 
                applicant.customerType = app.Entity_Type__c == GlobalConstants.NON_INDIVIDUAL ? getMetadataValue('Customer_Type_non_ind') : getMetadataValue('Customer_Type');
                applicant.isExistingCustomer = app.LMS_Customer_Number__c !=null ? 1 : 0 ; 
                applicant.customerReferenceNumber = app.Applicant_Id__c;  
                applicant.customerNumber = app.LMS_Customer_Number__c !=null  ? app.LMS_Customer_Number__c : null ; 
                // applicant.cifNumber = null; //  We are only storing customer number at our end.
                applicant.hostCifNumber = app.CIF_Number__c;
                    LMSWrapper.PersonInfo pi = new LMSWrapper.PersonInfo();
                    pi.gender = getMetadataValue(app.Gender__c) !=null ? getMetadataValue(app.Gender__c)  : app.Gender__c ; // RG : UDBTEY - 3819 Gender LOV's are chagned.
                    pi.salutation = getMetadataValue(app.Title__c) !=null ? getMetadataValue(app.Title__c)  : app.Title__c ; // Mx is added as Mx only in LMS rest values are added in upper case.
                    pi.firstName  = app.First_Name__c;
                    pi.middleName = app.Middle_Name__c;
                    pi.lastName = app.Last_Name__c;
                    pi.residentType =  getMetadataValue('Resident_Type'); // RG 11/07 US-1799 Marked resident type as a constant value.
                    pi.dateOfBirth = String.valueOf(app.Date_of_Birth__c); // YYYY-MM-DD
                    pi.maritalStatus =  app.Marital_Status__c !=null ? (getMetadataValue(app.Marital_Status__c) == null ? app.Marital_Status__c : getMetadataValue(app.Marital_Status__c)) : null ;  
                    pi.constitutionCode = getMetadataValue('Individual_Constitution_code'); // 'PROPFERM' ; 
                    pi.nationality = getMetadataValue('Nationality');
                    pi.customerCategoryCode = app.Category__c != null ? getMetadataValue(app.Category__c) : null;
                    pi.customerSegment = getMetadataValue('Customer_Segment') ;
                    pi.customerSegment = getMetadataValue('Customer_Segment') ;
                    pi.householdType ='SELF';
                    pi.householdNumber = getMetadataValue('House_Number');
                    // pi.religion = app.Religion__c;  TODO not sending this information non mandatory LOV not matching.
                    // pi.relationshipType = app.Relation_With_Applicant__c; // requires conversion // Field removed hence not mapping
                    // pi.bankEmpId = null;  //  remove from wrapper
                    // pi.bankEmpName = null;
                    // pi.dynamicFormDetails = getUCICDetails(app.CIF_Number__c);
                    applicant.personInfo = pi;
                List<LMSWrapper.IdentificationDetails> identificationDetails = new List<LMSWrapper.IdentificationDetails>(); //  its an array but we are sending details of only 1 
                LMSWrapper.IdentificationDetails identity = new LMSWrapper.IdentificationDetails();
                identity.identificationType = app.POI_Type__c ;  
                // identity.isRefNumber = '0';  // no need to send for all only required for aadhar number
                if(app.POI_Type__c == GlobalConstants.AADHAR_STRING && app.POI_ID__c !=null){
                    identity.isRefNumber = Boolean.valueOf(getMetadataValue('True_Flag'));
                    identity.referenceNumber  = app.Aadhar_Card_Vault_Reference__c !=null  ? app.Aadhar_Card_Vault_Reference__c : app.POI_ID__c ; // RG 1799 Sending poi id until vault reference is up and working
                    identity.identificationNumber = app.POI_ID__c.right(4); 
                }
                else{
                    identity.identificationNumber = app.POI_ID__c;     
                }
                identity.issuingCountry = getMetadataValue('Country');
                identificationDetails.add(identity);
                applicant.identificationDetails = identificationDetails;
                if(apltoAddMap.containsKey(app.Id)){
                    applicant.addressDetails = apltoAddMap.get(app.Id);
                }
                LMSWrapper.CommunicationDetails comm = new LMSWrapper.CommunicationDetails();
                comm.primaryEmailId = app.Email_Id__c;
                comm.phoneNumber = getPhoneDetails(app.Mobile_Number__c,true);
                applicant.communicationDetails = comm;
                applicant.occupationInfo = getOccupationInfo(app);
                applicantInformation.add(applicant);
                if(app.Applicant_Type__c != GlobalConstants.GUARANTOR){
                    applicantsId.add(app.Id);
                }
            }
        }
        
        return applicantInformation;
    }
/**
* @description This method returns instrumentdetails JSON
* @author Rohit Goel | 06-08-2023 
* @return List<LMSWrapper.InstrumentDetails> 
**//*
private  List<LMSWrapper.InstrumentDetails> getInstrumentDetails(){
    LMSWrapper.InstrumentDetails id = new LMSWrapper.InstrumentDetails();
    id.effectiveDate = String.valueOf(getRepaymentDetailInfo()?.First_Installment_Month__c);
    id.instrumentType =  getMetadataValue('Instrument_Type_NACH') ; //  defaulted getOpportunityInfo()?.Repayment_Mode__c;
    id.expiryDate = String.ValueOf(getRepaymentDetailInfo()?.Installment_End_Date__c); 
    id.receivedFromUri = getBankingDetailInfo()?.Applicant__r?.Applicant_Type__c ==GlobalConstants.APPLICANT ? GlobalConstants.URI_PRIMARY_APPLICANT : GlobalConstants.URI_CO_APPLICANT ;  // 'Primary Applicant'; // 
    //id.instrumentDetailAutoDebit = getInstrumentDetailAutoDebit();
    id.instrumentDetailNACH = getInstrumentDetailNACH();
    return new List<LMSWrapper.InstrumentDetails>{id};
}*/
/**
* @description This method returns instrumentdetailsAutoDebit JSON
* @author Rohit Goel | 06-08-2023 
* @return LMSWrapper.InstrumentDetailAutoDebit 
**/
// private LMSWrapper.InstrumentDetailAutoDebit getInstrumentDetailAutoDebit(){
//     LMSWrapper.InstrumentDetailAutoDebit autoDebit = new LMSWrapper.InstrumentDetailAutoDebit();
//     autoDebit.accountName = getBankingDetailInfo()?.Account_Holders_Name__c;
//     autoDebit.accountNumber = getBankingDetailInfo()?.Account_Number__c;
//     autoDebit.accountType = getBankingDetailInfo()?.Account_Type__c == 'Current' ? 'CurrentAccount' : 'SavingAccount'; // Defaulted as not all values are presnet
//     autoDebit.bankCode = 'B00001' ; // getBankingDetailInfo()?.Bank_Branch_Master__r.Bank_Code__c;  // Defaulted 
//     autoDebit.branchCode = getBankingDetailInfo()?.Bank_Branch_Master__r.Branch_Code__c;
//     autoDebit.ifscCode = getBankingDetailInfo()?.IFSC_Code__c;
//     autoDebit.custodianType= 'DEFAULT'; // defaulted
//     autoDebit.mandateNature ='Closed'; // defaulted
//     autoDebit.micrCode = getBankingDetailInfo()?.Bank_Branch_Master__r.MICR_Code__c;
//     autoDebit.repaymentContribution = 100; // need more discsussion on it.
//     autoDebit.repaymentTowards = 3 ;// defaulted
//     autoDebit.verificationStatus = 'COMPLETED'; // defaulted
//     autoDebit.autoDebitCollectedType = 1; // Defaulted
//     autoDebit.verifiedBy = 'INTERNAL'; // defaulted
//     autoDebit.mandateType ='NEW'; // defaulted
//     // LMSWrapper.SanctionedAmount capAmount = new LMSWrapper.SanctionedAmount();
//     // capAmount.currencyCode  = 'INR';
//     // capAmount.value =   10000;  //defaulted
//     // capAmount.baseValue = 10000;// Defaulted
//     // capAmount.validCurrency = 'INR';
//     autoDebit.capAmountInitiated = getSanctionedAmount(10000); // map it with mandate amount field. Check with Swati once 
//     return autoDebit;
// }
/*
private LMSWrapper.InstrumentDetailNACH getInstrumentDetailNACH(){
    LMSWrapper.InstrumentDetailNACH nach = new LMSWrapper.InstrumentDetailNACH();
    nach.accountName = getBankingDetailInfo()?.Account_Holders_Name__c;
    nach.accountNumber = getBankingDetailInfo()?.Account_Number__c;
    nach.accountType = getMetadataValue(getBankingDetailInfo()?.Account_Type__c); 
    nach.bankCode =  getBankingDetailInfo()?.Bank_Branch_Master__r.Bank_Code__c;  
    nach.branchCode = getBankingDetailInfo()?.Bank_Branch_Master__r.Branch_Code__c;
    nach.ifscCode = getBankingDetailInfo()?.Bank_Branch_Master__r.IFSC_Code__c; 
    nach.custodianType= getMetadataValue('Custodian_Type') ; 
    nach.mandateNature =getMetadataValue('Mandate_Nature'); 
    nach.micrCode = getBankingDetailInfo()?.Bank_Branch_Master__r.MICR_Code__c;
    nach.repaymentContribution = Integer.valueOf(getMetadataValue('Repayment_Contribution')); 
    nach.repaymentTowards = Integer.valueof(getMetadataValue('Repayment_Towards')) ; 
    nach.verificationStatus = getMetadataValue('Verification_Status'); 
    nach.nachCollectedType =  Integer.valueOf(getMetadataValue('Collected_Type')); 
    nach.verifiedBy = getMetadataValue('Verified_By'); 
    nach.mandateType =getMetadataValue('Mandate_Type'); 
    // LMSWrapper.SanctionedAmount capAmount = new LMSWrapper.SanctionedAmount();
    // capAmount.currencyCode  = 'INR';
    // capAmount.value =   10000;  //defaulted
    // capAmount.baseValue = 10000;// Defaulted
    // capAmount.validCurrency = 'INR';
    nach.referenceNumber = getBankingDetailInfo()?.UMRN_Number__c;
    nach.capAmountInitiated = getSanctionedAmount(Integer.valueOf(getMetadataValue('Mandate_Amount'))) ; // getSanctionedAmount(80000); 
    return nach;
} */
/**
* @description We will call this method to initiate the callout to APIGEE middleware then to LMS
* @author Rohit Goel | 06-08-2023 
* @return IntegrationUtility.ResponseWrapper 
**/
public  IntegrationUtility.ResponseWrapper createApplication(){
    LMSResponseJsonParser resParser; // variable for storing LMS Response
    IntegrationUtility.ResponseWrapper response; // variable for storing Integration Response
    Integration_Master__c masterRecord; // variable to store integration master query data
    try{
        masterRecord =IntegrationService.getIntegrationMasterWithChecklist(null,loanApplicationId,GlobalConstants.LMS_MASTER)[0];
        System.debug(LoggingLevel.Info,'@@@ master' + masterRecord );
    }
    
    catch(Exception e){
        System.debug(LoggingLevel.Info,'Exception ' + e.getMessage());
    }
        if(masterRecord !=null ){
            //Integration_Master__c masterRecord = masterList[0];
            Integration_checklist__c existingCheckListRecord = masterRecord.Integration_Checklists__r.size() > 0 ?
                masterRecord.Integration_Checklists__r[0]:null;
            // We will pass same to unique identifier in the request
            Uuid uuId = new Uuid();    
            uuidValue = uuId.getValue();
            Integration_Checklist__c newCheckListRecord = new Integration_Checklist__c(
                                                                                        Loan__c = loanApplicationId,
                                                                                        Integration_Master__c = masterRecord.Id,
                                                                                        Is_Latest__c = true,
                                                                                        Reference_ID__c = uuidValue);
            IntegrationUtility.RequestWrapper reqWrapper = new IntegrationUtility.RequestWrapper();
            reqWrapper.captureRequestInAttachment = false;
            reqWrapper.captureResponseInAttachment = true;         
            reqWrapper.method = masterRecord.Http_Method__c;
            reqWrapper.contentType = masterRecord.Content_Type__c;      
            reqWrapper.request = (String)dataGenerator();
            System.debug(LoggingLevel.Info,'@2 ' + reqWrapper.request);
            System.debug(LoggingLevel.Info,'@2 ' + reqWrapper.contentType);
            
            reqWrapper.checklistRecord = newCheckListRecord;
            reqWrapper.masterRecord = masterRecord;   
            IntegrationUtility utilityInstance = new IntegrationUtility();
            List<Sobject> updateRecords = new List<Sobject>();
            response = utilityInstance.initiateCallout(reqWrapper);
            system.debug('response'+response);
            if(existingCheckListRecord != null && Schema.sObjectType.Integration_checklist__c.isUpdateable()){
                update new Integration_checklist__c( Id= existingCheckListRecord.Id, Is_Latest__c = false);
            }
            String errorMessage =''; // RG : Added a common variable to store error message.
            if(response!=null &&  response.response !=null && response.statusCode == 200){
                System.debug(LoggingLevel.Info,'RESPNSE ' + response.response);
                Map<String, String> customerMap = new Map<String, String>();
                List<Applicant__c> applicantList = new List<Applicant__c>();
                try {
                resParser = LMSResponseJsonParser.parse(response.response); // response.response
                if(resParser !=null && resParser.customerCreatedDetails !=null){
                    System.debug(LoggingLevel.Info,' ## Coming');
                    System.debug(LoggingLevel.Info,' resParser' + resParser.customerCreatedDetails);
                    for(LMSResponseJsonParser.CustomerCreatedDetails loc : resParser.CustomerCreatedDetails){
                    customerMap.put( loc.customerReferenceNumber, loc.customerNumber);
                }
                }
                else{
                    System.debug(LoggingLevel.Info,' !@# Coming' +GlobalConstants.RESPONSE_ERROR);
                    throw new GenericException(GlobalConstants.RESPONSE_ERROR,true);
                }
                if(resParser.applicationNumber != null && customerMap.size() > 0){
                    updateRecords.add(new Opportunity(id = loanApplicationId, Application_Number__c	 = resParser.applicationNumber)); // RG Removed collateral number from opportunity
                    // updateRecords.add(new Loan_Asset__c(id = loanAsset.Id , LMS_Collateral_Number__c = resParser.collateralNumber)); // RG For now adding it from single asset perspective as actual insert will be done in FOS.
                    for(Applicant__c app : allApplicants){
                        //String name = app.Middle_Name__c !=null ? app.First_Name__c+' '+app.Middle_Name__c+' '+app.Last_Name__c : app.First_Name__c+' '+app.Last_Name__c;
                        updateRecords.add(new Applicant__c(id = app.Id, LMS_Customer_Number__c = customerMap.get(app.Applicant_Id__c)));
                    }
                    updateRecords.add(new Integration_Checklist__c (id = reqWrapper.checklistRecord.Id, Identifier_Number__c = resParser.applicationNumber));
                }
                    }
                catch(JSONException e){
                errorMessage = 'Response received is not correct ';
                    }
                catch(GenericException e){
                    System.debug(LoggingLevel.Info,'!@# Erorr ' + JSON.serialize(e));
                errorMessage = e.errorCode;
                    } 
                if(!String.isBlank(errorMessage)){
                    System.debug(LoggingLevel.Info,'errormessage' + errorMessage);
                updateRecords.add(new Integration_Checklist__c (id = reqWrapper.checklistRecord.Id, Status__c = 'Failed',Error_Description__c	 = errorMessage));
                    }

                    System.debug(LoggingLevel.INFO,
                    'List' + JSON.serialize(updateRecords));
            }
            else{
                try{
                    resParser = LMSResponseJsonParser.parse(response.response); // 
                    errorMessage = resParser.errorDesc;
                    }
                catch(JSONException e){
                    errorMessage = 'Response received is not correct ';
                    }
                    updateRecords.add(new Integration_Checklist__c (id = reqWrapper.checklistRecord.Id, Status__c = 'Failed',Error_Description__c	 = errorMessage));
                        // resParser = LMSResponseJsonParser.parse(response.response); // 
                        // updateRecords.add(new Integration_Checklist__c (id = reqWrapper.checklistRecord.Id, Status__c = 'Failed',Error_Description__c	 = resParser.errorDesc));
                        // System.debug('Response error ' + resParser.errorDesc);
                    }
                    if(updateRecords.size() > 0){
                        //System.debug('updateRecords ' + JSON.serialize(updateRecords));
                        update as system updateRecords;
                    }
                    else {
                            throw new GenericException(GlobalConstants.UPDATE_ERROR);
                        } 
                }
                return response;        
}
/**
* @description We are query address object for all types of applicant and creating a map with their all addresses
* @author Rohit Goel | 06-08-2023 
* @return Map<Id, List<LMSWrapper.AddressDetails>> 
**/
@testVisible
private  Map<Id, List<LMSWrapper.AddressDetails>> getAddressDetails(){
    System.debug('@3 ');
    Map<Id, List<LMSWrapper.AddressDetails>> apltoAddMap  = new Map<Id,List<LMSWrapper.AddressDetails>>();
    List<LMSWrapper.AddressDetails> addressDetails = new List<LMSWrapper.AddressDetails>();
    for(Address__c a : AddressService.getAddressLMS(loanApplicationId)){
        LMSWrapper.AddressDetails addr = new LMSWrapper.AddressDetails();
            addr.addressType = getMetadataValue(GlobalConstants.ADDRESS_TYPE_PREFIX + a.Address_Type__c); 
            addr.country = getMetadataValue('Country');
            addr.addressLine1 = a.Address_Line_1__c;
            addr.addressLine2 = a.Address_Line_2__c;
            addr.addressLine3 = a.Address_Line_3__c;
            addr.landmark =  a.Address_Line_2__c;  // RG 11/07 US-1799 Marked landmark to contain same value as address II.
            addr.zipcode  = a.Zip_Code_Value__c;  
            addr.state = a.State__c;  
            addr.accomodationType = a.Residential_Status__c;
            addr.yearsInCurrentCity = Integer.valueOf(a.No_of_Years_in_Current_Address__c);  // RG 11/07 US-1799 Marked years in current city same as current address
            addr.monthsInCurrentCity =  Integer.valueOf(getMetadataValue('Zero')); // RG 11/07 US-1799 Marked months as 0 
            addr.yearsInCurrentAddress = Integer.valueOf(a.No_of_Years_in_Current_Address__c);
            addr.monthsInCurrentAddress =   Integer.valueOf(getMetadataValue('Zero'));  // RG 11/07 US-1799 Marked months as 0 
            addr.city = a.Related_City__r.Code__c; 
            addr.primaryAddress = a.Address_Type__c == GlobalConstants.CURRENT_ADDRESS_TYPE ? 1 : 0;
            addr.residenceType = a.Residence_Type__c ; 
            addr.phoneNumber = getPhoneDetails(String.valueOf(a.Applicant__r.Mobile_Number__c),false); 
        if(apltoAddMap.containsKey(a.applicant__c)){
            apltoAddMap.get(a.applicant__c).add(addr);
        }
        else{
            apltoAddMap.put(a.applicant__c, new List<LMSWrapper.AddressDetails>{addr});
        }
    }
    return apltoAddMap;
}
/**
* @description Returns phone number JSON strucure using mobile number
* @author Rohit Goel | 06-08-2023 
* @param mobileNumber 
* @return List<LMSWrapper.PhoneNumber> 
**/
private  List<LMSWrapper.PhoneNumber> getPhoneDetails(String mobileNumber, Boolean flag){
    // if flag = true then we need to mark phone type as PRIMARY_MOBILE_NUMBER
    List<LMSWrapper.PhoneNumber> phoneNumber =  new List<LMSWrapper.phoneNumber>();
    LMSWrapper.PhoneNumber ph = new LMSWrapper.PhoneNumber();
    ph.phoneType = flag == true ? GlobalConstants.PRIMARY_MOBILE_NUMBER : GlobalConstants.MOBILE; // Defaulted error if not giving primary mobile number
    ph.extension = getMetadataValue('Extension'); ///'91'; // Defaulted
    ph.isdCode =  '+'+getMetadataValue('Extension');  // Defaulted
    ph.phoneNumber = mobileNumber; 
    ph.countryCode = 'IN'; // Defaulted
    phoneNumber.add(ph);
    return phoneNumber;
}
/**
* @description Thsi method returns occupationinfo JSON
* @author Rohit Goel | 06-08-2023 
* @param app 
* @return List<LMSWrapper.OccupationInfo> 
**/
// 
private  List<LMSWrapper.OccupationInfo> getOccupationInfo(Applicant__c app){
    List<LMSWrapper.OccupationInfo> listOI = new List<LMSWrapper.OccupationInfo>();
    LMSWrapper.occupationInfo oi = new LMSWrapper.occupationInfo();
        oi.occupationType =  app.Customer_Segment__c != null  ? getMetadataValue(app.Customer_Segment__c) : null ; // 'salaried' ;  
        oi.subIndustry = null;  // Defaulted 
        if(app.Customer_Segment__c == GlobalConstants.SALARIED_SEGMENT){
            // oi.employerCode = app.Employer_Code__r.Employer_Code__c ; // // RG : Removed Employer Code
            oi.employerCode = 'Others';
            //TODO RG  updated nature of business mapping after discussion  Business_
            //oi.natureOfBusiness = app.Nature_of_Employment__c != null ? getMetadataValue(app.Nature_of_Employment__c) != null ? getMetadataValue(app.Nature_of_Employment__c) : app.Nature_of_Employment__c : null ;  
            oi.natureOfBusiness = getMetadataValue('Business_'+app.Customer_Sub_Segment__c) != null ? getMetadataValue('Business_'+app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE ; 
            oi.industry = 'Others'; // DEfaulting need mapping for it.
            oi.employmentStatus = getMetadataValue('Employment_Status'); // Default no field present
            oi.departmentName =   getMetadataValue('NA_Others'); //  RG 11/07 US-1799 Marked departmentName as a constant value.
            oi.designation = getMetadataValue('NA_Others'); // RG 11/07 US-1799 Marked designation as a constant value.
            oi.employmentType = app.Employment_Type__c; // app.Employment_Type__c !=null ? getMetadataValue(app.Employment_Type__c)  : null ; // app.Employment_Type__c; Defaulted
            oi.yearsInJob = app.Total_Experience__c !=null ? Integer.valueOf(app.Total_Experience__c) : 0 ; // its a mandatory field
            oi.monthsInJob = app.Total_Experience__c !=null ?  Integer.valueOf(String.valueOf(app.Total_Experience__c).subStringAfter('.')) !=null ? Integer.valueOf(String.valueOf(app.Total_Experience__c).subStringAfter('.')) : 0 : 0; 
        }
        oi.industry = 'Others';
        oi.natureOfBusiness = 'Manufacturing';
        oi.employeeNumber = app.Employee_Code__c;
        oi.isMajorEmployment = 1;
        // SENP Self employed non professional and SEP selef employed professional 
        // Change conditions depending what all LOV's are included
        if(app.Customer_Segment__c == GlobalConstants.SEP_SEGMENT || app.Customer_Segment__c == GlobalConstants.SENP_SEGMENT){
            oi.organizationName  = getMetadataValue('NA_Others'); // RG 11/07 US-1799 Marked organizationName as a constant value.
            oi.natureOfProfession = getMetadataValue(app.Customer_Sub_Segment__c) != null ? getMetadataValue(app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE ; // this field we have
            oi.yearsInProfession = app.Customer_Segment__c == GlobalConstants.SEP_SEGMENT ? Integer.valueOf(app.Total_Experience__c) : null;
            oi.yearsInJob = app.Customer_Segment__c == GlobalConstants.SENP_SEGMENT ? Integer.valueOf(app.Total_Experience__c) : null;
        }
        else if(app.Customer_Segment__c == GlobalConstants.AGR_SEGMENT || oi.occupationType == GlobalConstants.OTHERS_VALUE.toLowerCase()){
            //TODO
            oi.natureOfOccupation = getMetadataValue('Occupation_'+app.Customer_Sub_Segment__c) != null ? getMetadataValue('Occupation_'+app.Customer_Sub_Segment__c) : GlobalConstants.OTHERS_VALUE ; 
        }
        oi.monthlyIncome = getMonthlyIncome(app);
        listOI.add(oi);
        return listOI;
}
/**
* @description This method returns monthlyincome json
* @author Rohit Goel | 06-08-2023 
* @param app 
* @return LMSWrapper.MonthlyIncome 
**/
private LMSWrapper.MonthlyIncome getMonthlyIncome(Applicant__c app){
    LMSWrapper.MonthlyIncome income = new LMSWrapper.MonthlyIncome();
    income.baseCurrencyCode = getMetadataValue('Currency_Code');
    income.baseValue = app.Declared_Annual_Gross_Income__c;
    income.currencyCode = getMetadataValue('Currency_Code');
    income.value = app.Declared_Annual_Gross_Income__c;
    return income;
}
/**
* @description This method is used to query Opportunity if variable opp is null else we return opp. Queryis done only once
* @author Rohit Goel | 06-08-2023 
* @return Opportunity 
**/
private Opportunity getOpportunityInfo(){
    System.debug(LoggingLevel.Info,'@6');
    if(opp==null){
        System.debug(LoggingLevel.Info,'@6.1');
        try{
            opp = [SELECT Id,Name,Branch__r.Branch_Code__c,Requested_Loan_Amount__c,Branch__r.Name,
                   Tenure__c,EMI_Start_Date__c,Repayment_Mode__c,MMFSL_Executive_Name__c,Application_Id__c,Sector__c
                   ,Service_Branch__r.Branch_Code__c
                   from Opportunity where Id =: loanApplicationId WITH USER_MODE];
        }
        catch(QueryException e){
            throw new GenericException('ER0018', true);// throwing generic exception with error code. 
        }  
    }
    return opp;
}
/**
* @description We are passing both applicant and co-applicant id in the query but we are picking only records where mandate is done, ideally it will be done against one record only ie against either applicant or co-applicant.
* @author Rohit Goel | 06-14-2023 
* @return Banking_Detail__c 
**/ /*
private Banking_Detail__c getBankingDetailInfo(){
    if(bDetail == null){
        try{
            bDetail = [SELECT Id,IFSC_Code__c,Applicant__r.Applicant_Type__c,Bank_Branch_Master__r.IFSC_Code__c,UMRN_Number__c,Account_Holders_Name__c,Account_Number__c,Account_Type__c,Bank_Branch_Master__r.Bank_Code__c,Bank_Branch_Master__r.Branch_Code__c,Bank_Branch_Master__r.MICR_Code__c 
                from Banking_Detail__c where Applicant__c in : applicantsId and UMRN_Number__c !=null WITH USER_MODE LIMIT 1];
        }
        catch(QueryException e){
            throw new GenericException('ER0019', true);// throwing generic exception with error code. 
        }       
    }
    return bDetail;
} */
/**
* @description This method is created to fetch repayment detail information
* @author Rohit Goel | 06-08-2023 
* @return Repayment_Detail__c 
**/
private Repayment_Detail__c getRepaymentDetailInfo(){
    if(rd==null){
        try{
        rd =[SELECT id,Due_Day__c,Installment_Mode__c,Installment_Type__c,Interest_Charge_Type__c,Installment_Based_On__c,Rate__c,First_Installment_Month__c,Repayment_Frequency__c,Tenure_in_months__c,Finance_Amount__c,Installment_End_Date__c from Repayment_Detail__c where Loan_Application__c = : loanApplicationId WITH USER_MODE order by lastmodifieddate desc limit 1];  
        }
        catch(QueryException e){
            throw new GenericException('ER0020', true); // throwing generic exception with error code. 
        }  
    }
    return rd;
}
/**
* @description This method returns loanDetails JSON.
* @author Rohit Goel | 06-08-2023 
* @return LMSWrapper.LoanDetails 
**/
private LMSWrapper.LoanDetails getLoanDetails(){
    LMSWrapper.LoanDetails ld = new LMSWrapper.LoanDetails();
    ld.sourcingDetail = getSourcingDetails();
    // ld.collateralDetails = getCollateralDetails();
    ld.loanParameterDetail = getLoanParameterDetail();
    // ld.applicationCharges = getApplicationCharges();
    return ld;
}
/**
* @description his method is used to return SourcingDetails JSON
* @author Rohit Goel | 06-08-2023 
* @return LMSWrapper.SourcingDetail 
**/
private LMSWrapper.SourcingDetail getSourcingDetails(){
    LMSWrapper.SourcingDetail sourcingDetail = new LMSWrapper.SourcingDetail();
    sourcingDetail.loanInfo = getLoanInfo();
    LMSWrapper.LoanApplication loanApp = new LMSWrapper.LoanApplication();
    loanApp.loanBranch = getOpportunityInfo().Branch__r?.Branch_Code__c; // needs to be changed// BAN
    sourcingDetail.loanApplication = loanApp;
    sourcingDetail.applicationDetails = getApplicationDetails();
    return sourcingDetail;
}
/**
* @description This method returns loanInfo JSON.
* @author Rohit Goel | 06-08-2023 
* @return LMSWrapper.LoanInfo 
**/
private LMSWrapper.LoanInfo getLoanInfo(){
    LMSWrapper.LoanInfo li = new LMSWrapper.LoanInfo();
    li.productCode = productCode!=null ? productCode : service.getProductCode().Value__c; // Updated as part of MT-2643
    li.schemeCode =  li.productCode; // Same as product Code
    // li.productCode = getMetadataValue('Product_Code');
    // li.schemeCode = getMetadataValue('Product_Code'); // Same as product Code
    li.requestedRate = getRepaymentDetailInfo().Rate__c;
    li.requestedTenure = Integer.valueof(getOpportunityInfo().Tenure__c);
    li.loanPurpose = service.getProductCode().Loan_Purpose__c; // getMetadataValue('Loan_Purpose'); // defaulted
    li.fundedFor = 'FBV';
    if(getOpportunityInfo()?.Sector__c ==GlobalConstants.BSO_SECTOR){
            li.fundedFor = GlobalConstants.FBV;
    }
    LMSWrapper.LoanAmountRequested lar = new LMSWrapper.LoanAmountRequested();
    lar.currencyCode = getMetadataValue('Currency_Code');
    lar.value = Integer.valueOf(getOpportunityInfo().Requested_Loan_Amount__c);
    li.loanAmountRequested = lar;
    return li;
}
/**
* @description This method returns ApplicationDetails JSON.
* @author Rohit Goel | 06-08-2023 
* @return LMSWrapper.ApplicationDetails 
**/
private LMSWrapper.ApplicationDetails  getApplicationDetails(){
    LMSWrapper.ApplicationDetails appDetails = new LMSWrapper.ApplicationDetails();
    appDetails.loanApplicationType =getMetadataValue('Loan_Application_Type'); // defaulted
    appDetails.officer =getMetadataValue('OFFICER'); // getOpportunityInfo()?.MMFSL_Executive_Name__c; // 'superadmin1'; // Need more info on it. defaulted .. We are mapping it with MMFSL_Executive_Name__c on Opportunity
    appDetails.sourcingChannel = GlobalConstants.BRANCH ;// Need discussion. // defaulted  
    appDetails.sourcingBranch = getOpportunityInfo().Service_Branch__r?.Branch_Code__c; // MT-18438: Service_Branch__c retains the original booking branch.
    appDetails.applicationFormNumber = getOpportunityInfo().Application_Id__c; // sending application id sent by FOS
    return appDetails;
}
/**
* @description This method is used to return CollateralDetails JSON. We are sending only 1 item in the list
* @author Rohit Goel | 06-08-2023 
* @return List<LMSWrapper.CollateralDetails> 
**/
    /*
private List<LMSWrapper.CollateralDetails> getCollateralDetails(){
    List<LMSWrapper.CollateralDetails> listCollateral = new List<LMSWrapper.CollateralDetails>(); // Because list is requried
    LMSWrapper.CollateralDetails cd = new LMSWrapper.CollateralDetails();
    cd.collateralType = getMetadataValue('Collateral_Type'); // defaulted
    cd.collateralRole = Integer.valueOf(getMetadataValue('Collateral_Role')); // defaulted
    cd.collateralSubType = getMetadataValue('Collateral_Sub_Type'); // defaulted
    cd.assetType = getMetadataValue('Asset_Type'); // defaulted
    cd.assetDetail = getAssetDetail();
    listCollateral.add(cd);
    return listCollateral;
} */
/**
* @description This method is used to return CollateralDetails JSON. There will be 1 asset only.
* @author Rohit Goel | 06-08-2023 
* @return LMSWrapper.AssetDetail 
**/ /*
private LMSWrapper.AssetDetail getAssetDetail(){
    LMSWrapper.AssetDetail ad = new LMSWrapper.AssetDetail();
    
    try{
        loanAsset = [SELECT Id,Dealer_Location__r.Location_Code__c,Variant__r.Asset_Type__c,Variant__r.Asset_Type_Code__c,Variant__r.Manufacturer_Code__c,Variant__r.Asset_Category_Code__c,Dealer_Location__r.Name,Dealer_Location__r.Dealer_Location_Code__c,Dealer_Broker_Name__r.Dealer_Code__c,Dealer_Broker_Name__r.Name,Asset_Cost__c,Variant__r.Name,Variant__r.Model__r.Name,Loan__r.Contract_Type__c,Variant__r.Model__r.Model_Code__c,Variant__r.Model__r.Make_Manufacturer__r.Dealer_Code__c,Variant__r.Model__r.Make_Manufacturer__r.Name,Variant__r.Model__r.Category__r.Name,Variant__r.Model__r.Category__r.Category_Code__c,Variant__r.Model__r.Make_Manufacturer__r.Business_Partner_Code__c FROM Loan_Asset__c where loan__c = : loanApplicationId WITH USER_MODE  LIMIT 1];
    }
    catch(QueryException e){
        throw new GenericException('ER0021', true); // throwing generic exception with error code. 
    }
    ad.financeMode = getMetadataValue('Finance_Mode') ; //loanAsset.loan__r.Contract_Type__c; // Defaulted
    // Rohit Goel 30.06 Changed mapping below  
    ad.assetModelCategory = loanAsset?.Variant__r?.Asset_Category_Code__c; 
    ad.make = loanAsset?.Variant__r?.Manufacturer_Code__c;
    ad.model = loanAsset?.Variant__r?.Asset_Type_Code__c;
    ad.modelName  = loanAsset?.Variant__r?.Asset_Type__c ;
    //ad.assetVarient = loanAsset.Variant__r.Name;
    ad.boughtFrom = getMetadataValue('Bought_From'); // Defaulted  
    LMSWrapper.AssetCost cost = new LMSWrapper.AssetCost();
    cost.currencyCode =getMetadataValue('Currency_Code');
    cost.value = Integer.valueOf(loanAsset.Asset_Cost__c); // We are sending double value as integer, need conversion ?
    ad.assetCost = cost;
    LMSWrapper.AssetCost downPayment = new LMSWrapper.AssetCost();
    downPayment.currencyCode = getMetadataValue('Currency_Code');
    downPayment.value = 0; // Defaulted to 0 
    ad.downPaymentAmount = downPayment;
    LMSWrapper.DealerDetails dealer = new LMSWrapper.DealerDetails();
    dealer.dealer = loanAsset.Dealer_Broker_Name__r.Dealer_Code__c;
    // Rohit Goel 30.06 Changed mapping below  
    dealer.showroomName = String.valueOf(loanAsset.Dealer_Location__r.Location_Code__c); 
    ad.dealerDetails = dealer;
    return ad;
} */
/**
* @description This method is used to return ApplicationCharges JSON.
* @author Rohit Goel | 06-08-2023 
* @return List<LMSWrapper.ApplicationCharges> 
**/ /*
private List<LMSWrapper.ApplicationCharges> getApplicationCharges(){
    Id loanId = loanApplicationId;
    List<LMSWrapper.ApplicationCharges> chargeList = new List<LMSWrapper.ApplicationCharges>();
    for(Loan_Charge__c lc : [SELECT Id,Charge_Amount__c,Loan_Charge_Master__r.Charge_Id__c,Loan_Charge_Master__r.Module_Type__c from Loan_Charge__c where Loan__c = : loanId and Is_Active__c = TRUE WITH USER_MODE ]){
        LMSWrapper.ApplicationCharges charges = new LMSWrapper.ApplicationCharges();
        charges.chargeId = Integer.valueOf(lc.Loan_Charge_Master__r?.Charge_Id__c);
        charges.isAmountBased  =  Boolean.valueOf(getMetadataValue('True_Flag')); // Defaulted
        LMSWrapper.effectiveChargeAmount chargeAmount = new LMSWrapper.effectiveChargeAmount();
        chargeAmount.baseValue = lc.Charge_Amount__c;
        chargeAmount.baseCurrencyCode= getMetadataValue('Currency_Code');
        chargeAmount.currencyCode = getMetadataValue('Currency_Code');
        chargeAmount.value = lc.Charge_Amount__c;
        charges.effectiveChargeAmount = chargeAmount;
        //charges.chargeNotApplicableInCAS = lc.Loan_Charge_Master__r?.Module_Type__c == 'LMS'? true : false ;
        chargeList.add(charges);
    }   
    return chargeList;
} */
/**
* @description This method is used to return LoanParameterDetail JSON.
* @author Rohit Goel | 06-08-2023 
* @return LMSWrapper.LoanParameterDetail 
**/
private LMSWrapper.LoanParameterDetail  getLoanParameterDetail(){
    LMSWrapper.LoanParameterDetail lpd = new LMSWrapper.LoanParameterDetail();
    Integer installmentType = 0; 
    Integer interestChargeType = 0;
    Repayment_Detail__c rd = getRepaymentDetailInfo();
    lpd.advanceEmiDeducted = Integer.valueOf(getMetadataValue('False_Flag'));  // defaulted
    lpd.disbursalTo = getMetadataValue('Disbursal_To');  // defaulted // Manufacturer
    lpd.disbursalType = Integer.valueOf(getMetadataValue('Disbursal_Type')); // defaulted
    lpd.dueDay = String.valueOf(rd.Due_Day__c); //  Temporary change
    lpd.installmentMode = rd.Installment_Mode__c == GlobalConstants.ARREAR_VALUE ?  1 :  2;
    System.debug(LoggingLevel.Info,'---' + lpd.installmentMode);
    System.debug(LoggingLevel.Info,'@@@' + rd.Installment_Type__c);
    lpd.installmentType = getMetadataValue(rd.Installment_Type__c) !=null ? Integer.valueOf(getMetadataValue(rd.Installment_Type__c)) : null ; //  use 11 for testing purpose //11 ; // getMetadataValue(rd.Installment_Type__c) == null ? 11 :  Integer.valueOf(getMetadataValue(rd.Installment_Type__c)); // not all values are present  defaulting in case no valuesfound // send value corresponding to 11
    //getInstallmentType(rd.Installment_Type__c);
    lpd.interestChargeType =  getMetadataValue(rd.Interest_Charge_Type__c) !=null ? Integer.valueOf(getMetadataValue(rd.Interest_Charge_Type__c)) : null ; // getInterestChargeType(rd.Interest_Charge_Type__c); // test with Charge separately lov's dont match // 
    lpd.interestChargeMethod = getMetadataValue('Interest_Charge_Method'); // defaulted
    lpd.interestRate = rd.Rate__c;
    lpd.interestRateType = Integer.valueOf(getMetadataValue('Interest_Rate_Type'));  // Defaulted
    lpd.interestStartDate = String.valueOf(system.today()); //  defaulting for now as per mail String.valueOf(Date.today()).split(' ')[0] ;//String.valueOf(rd.First_Installment_Month__c) ; // Sending date part of today's date // defautled
    //System.debug('@@@ '+ getMetadataValue(rd.Repayment_Frequency__c) + ' #### ' + rd.Repayment_Frequency__c + ' !!!! ' + rd) ;
    lpd.paymentFrequency = getMetadataValue(rd.Repayment_Frequency__c+GlobalConstants.PAYMENT_FREQUENCY_SUFFIX) == null ? 0 : Integer.valueOf(getMetadataValue(rd.Repayment_Frequency__c+GlobalConstants.PAYMENT_FREQUENCY_SUFFIX));
    //getPaymentFrequency(rd.Repayment_Frequency__c) ;
    lpd.repayScheduleBasedOn = rd.Installment_Based_On__c ; // rd.Installment_Based_On__c != null ? getMetadataValue(rd.Installment_Based_On__c) : null; // defaulted
    lpd.tenure = Integer.valueOf(rd.Tenure_in_months__c);
    lpd.sanctionedAmount = getSanctionedAmount(Integer.valueOf(rd.Finance_Amount__c));
    return lpd;
}
/**
* @description This method is used to return sanctionedAmount JSON.
* @author Rohit Goel | 06-08-2023 
* @param value 
* @return LMSWrapper.SanctionedAmount 
**/
private LMSWrapper.SanctionedAmount getSanctionedAmount(Integer value){
    LMSWrapper.SanctionedAmount sa = new LMSWrapper.SanctionedAmount();
    sa.baseValue = value;
    sa.currencyCode = getMetadataValue('Currency_Code');
    sa.value = value;
    return sa;
}
/**
* @description Created this function to send UCIC details to LMS. We are sending cif number as ucic id
* @author Rohit Goel | 06-30-2023 
* @param cifNumber 
* @return List<LMSWrapper.DynamicFormDetails> 
**/ /*
private  List<LMSWrapper.DynamicFormDetails> getUCICDetails(String cifNumber){
    LMSWrapper.DynamicFormDetails ucic = new LMSWrapper.DynamicFormDetails();
    ucic.dynamicFormName = getMetadataValue('UCIC_FORM');
    // Creating a map and then serializing it would be costly from performance perspective, hence directly creating the string below // JSON.serialize(JSON.serialize(Map<String,String>{ucic,ucicnumber}))
    //"{\"ucicno\":\"3\"}"
    // "\"{\"ucicno\": \"+cifNumber+\"}\""
    String ucicString = '{\"ucicno\": \"'+cifNumber+'\"}';
    ucic.dynamicFormData = ucicString;
    return new List<LMSWrapper.DynamicFormDetails>{ucic};
}
*/
/**
* @description This function is part of interface being implemented not used in our scenario.
* @author Rohit Goel | 06-12-2023 
* @param recordList 
* @return List<Object> 
**/
public List<Object> generateRequest(List<Object> recordList){
    return new List<String>();
    }
}