/*******************************************************************************************
* @Name         SherLockInternalAPIQueueableTest
* @author       Nikhil
* @description  This class is Used to cover SherLockInternalAPIQueueable
*******************************************************************************************/
@isTest
public class SherLockInternalAPIQueueableTest {
	
     /**
    * @description Setting up test data
    * @author  Nikhil | 51-03-2025
    **/
    @TestSetup
    static void makeData(){
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Branch__c = branchList[0].Id;
        opp.Tenure__c =1;
        opp.Requested_Loan_Amount__c = 2000000;
        opp.DO_Issuance_Date__c = System.today()+ 2;
        opp.Disbursement_Type__c= GlobalConstants.TA_DEALER_TA_ADJUSTMENT;
        opp.LMS_Integration_Status__c ='Not Started';
        opp.TA_Adjustment_Enquiry_ID__c ='';
        opp.Application_Number__c ='00100123456';
        Insert opp;
        List<Applicant__c> loanApplicant = TestDataFactory.createLoanApplicant(3,opp.Id);
        Applicant__c applicant  = loanapplicant[0];
        Applicant__c coApplicant = loanApplicant[1];
        Applicant__c guarantor = loanApplicant[2];
        coApplicant.Applicant_Type__c = 'Co-Applicant';
        guarantor.Applicant_Type__c = 'Guarantor';
        applicant.CIF_Number__c = '1';
        applicant.Constitution__c ='Indiv';
        coApplicant.CIF_Number__c = '2';
        coApplicant.Constitution__c = 'Indiv';
        guarantor.CIF_Number__c = '3';
        guarantor.Constitution__c = 'Indiv';
        applicant.Gender__c = 'MALE'; //RG : Updated as part of UDBTEY-3819
        coApplicant.Gender__c = 'MALE'; //RG :  Updated as part of UDBTEY-3819
        guarantor.Gender__c = 'MALE';//RG : Updated as part of UDBTEY-3819
        coApplicant.First_Name__c = 'Test';
        coApplicant.Last_Name__c ='Co-Applicant';
        guarantor.First_Name__c = 'Test';
        guarantor.Last_Name__c = 'Guarantor';
        // applicant.Resident_Type__c = 'Resident';
        // coApplicant.Resident_Type__c = 'Resident';
        // guarantor.Resident_Type__c = 'Resident';
        applicant.POI_Type__c = 'Aadhar_No';
        applicant.POI_ID__c = '1324';
        applicant.Aadhar_Card_Vault_Reference__c = '123456';
        coApplicant.POI_Type__c = 'Driving_Licence';
        coApplicant.POI_ID__c = '3321';
        guarantor.POI_Type__c = 'DL';
        guarantor.POI_ID__c = '5512';
        coApplicant.POI_Expiry_Date__c = System.today()+ 2;
        guarantor.POI_Expiry_Date__c = System.today()+ 2;
        applicant.Employment_Type__c = 'Permanent';
        applicant.Consider_for_Financial_Eligibility__c = true;
        guarantor.Consider_for_Financial_Eligibility__c = false;
        coApplicant.Employment_Type__c = 'Permanent';
        guarantor.Employment_Type__c = 'Permanent';
        applicant.Employee_Code__c = '123';
        coApplicant.Employee_Code__c = '321';
        guarantor.Employee_Code__c = '155523';
        coApplicant.Customer_Segment__c = GlobalConstants.SEP_SEGMENT;
        guarantor.Customer_Segment__c = GlobalConstants.AGR_SEGMENT;
        guarantor.Customer_Sub_Segment__c = 'FarmerLO';
        coApplicant.Customer_Sub_Segment__c = 'Doctor';
        applicant.loan__c = opp.Id;
        applicant.Party_Relationship__c = 'Self';
        coApplicant.Party_Relationship__c = 'Son';
        Id recTypeID = Schema.SObjectType.Applicant__c.getRecordTypeInfosByDeveloperName().get('Co_Applicant').getRecordTypeId(); // RG Added to create task of activity record type
        coApplicant.recordtypeId = recTypeID;
        guarantor.Party_Relationship__c = 'Daughter';
        List<Applicant__c> allApplicants = new List<Applicant__c>{applicant,coApplicant};
        insert allApplicants;
        System.runAs (new User(id= UserInfo.getUserId())) {
        User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
        Insert testUser;
        List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Read_Access',testUser.Id));
        permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
        permissionList.add(TestDataFactory.assignPermissionSet('Underwriter', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', testUser.Id));
		//permissionList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', testUser.Id));
		permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
        insert permissionList;
        }
        
    }
    
    /**
    * @description Test SherlocksInternalAPI
    * @author Nikhil | 51-03-2025
    **/
     @isTest
    static void testSherlocksInternalAPI(){
           User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
    	List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        loanApplication[0].RecordTypeId =Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
        loanApplication[0].Sherlock_Integration_Status__c ='Sherlock Internal API Error';
        loanApplication[0].Lead_Source_Type__c ='BROKER';
        //loanApplication[0].FCU_Manager__c =u.Id;
        loanApplication[0].FCU_Sampler__c =u.Id;
        loanApplication[0].FCU_Vendor__c =u.Id;
        loanApplication[0].FCU_Sampled_Status_Captured_By__c =u.Id;
        loanApplication[0].Application_Number__c ='1212312';
        Insert loanApplication;
        List<Integration_Master__c> integMasterlist = TestDataFactory.createICLSherlockInternal(1);
        insert integMasterlist;
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Sherlock Printable Response';
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c='Others';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response='{'+
                                       ' "RESPONSE": {'+
                                         ' "INQUIRY-STATUS": {'+
                                           ' "INQUIRY": {'+
                                             ' "APPLN-ID": "ONEAPP29042024NEW04",'+
                                              '"DATE-OF-REQUEST": "29-04-2024",'+
                                             ' "RESPONSE-DATE": "29-04-2024 15:05:27"'+
                                           ' }'+
                                         ' },'+
                                          '"SHERLOCK-REPORT": {'+
                                            '"HEADER": {'+
                                             ' "REQUEST-TYPE": "SHERLOCK|SHERLOCK-HTML",'+
                                              '"CUSTOMER-ID": "NBF0003347",'+
                                              '"CASE-ID": 38751854258,'+
                                              '"SHERLOCK-DECISION": "APPROVED",'+
                                              '"REQUEST-STATUS": "SUCCESS",'+
                                              '"DATE-OF-REQUEST": "29-04-2024",'+
                                              '"RESPONSE-FORMAT": "XML"'+
                                            '},'+
                                            '"SHERLOCK-DETAILS": {'+
                                              '"APPLICANT": {'+
                                                '"APPLICANT-TYPE": "O01",'+
                                                '"APPLICANT-ID": "APPL00102146",'+
                                                '"STATUS": "APPROVED",'+
                                                '"SCORE": "",'+
                                                '"RULES": {'+
                                                 ' "RULE-TYPE-FRiDAI": "",'+
                                                  '"RULE-TYPE-FULLBASE": ""'+
                                               ' },'+
                                                '"VERIFICATION-SUMMARY": {'+
                                                 ' "ID-VERIFICATION-SUMMARY": "",'+
                                                  '"LITIGATION-VERIFICATION-SUMMARY": "",'+
                                                 ' "AML-VERIFICATION-SUMMARY": ""'+
                                                '},'+
                                                '"PRINTABLE-RPRT":""'+
                                             ' }'+
                                            '}'+
                                          '}'+
                                       ' }'+
                                      '}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.runAs(u){
					System.enqueueJob(new SherLockInternalAPIQueueable(loanApplication[0].Id,0));
            }
            Test.stopTest();
            Assert.areEqual(null,[SELECT Id,Sherlock_Integration_Status__c From Opportunity Limit 1]?.Sherlock_Integration_Status__c );
    }
    /**
    * @description Test SherlocksIssueAPI
    * @author Nikhil | 51-03-2025
    **/
     @isTest
    static void testSherlocksIssueAPI(){
           User u = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
    	List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        loanApplication[0].RecordTypeId =Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('OneApp').getRecordTypeId();
        loanApplication[0].Sherlock_Integration_Status__c ='Sherlock Issue API Error';
        loanApplication[0].Lead_Source_Type__c ='BROKER';
        //loanApplication[0].FCU_Manager__c =u.Id;
        loanApplication[0].FCU_Sampler__c =u.Id;
        loanApplication[0].FCU_Vendor__c =u.Id;
        loanApplication[0].FCU_Sampled_Status_Captured_By__c =u.Id;
        loanApplication[0].Application_Number__c ='1212312';
        Insert loanApplication;
        List<Integration_Master__c> integMasterlist = TestDataFactory.createICLSherlockInternal(1);
        insert integMasterlist;
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Sherlock Printable Response';
        objDocMaster.Document_Category__c = 'Others Documents';
        objDocMaster.Document_Sub_Category__c='Others';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response='{'+
                                       ' "RESPONSE": {'+
                                         ' "INQUIRY-STATUS": {'+
                                           ' "INQUIRY": {'+
                                             ' "APPLN-ID": "ONEAPP29042024NEW04",'+
                                              '"DATE-OF-REQUEST": "29-04-2024",'+
                                             ' "RESPONSE-DATE": "29-04-2024 15:05:27"'+
                                           ' }'+
                                         ' },'+
                                          '"SHERLOCK-REPORT": {'+
                                            '"HEADER": {'+
                                             ' "REQUEST-TYPE": "SHERLOCK|SHERLOCK-HTML",'+
                                              '"CUSTOMER-ID": "NBF0003347",'+
                                              '"CASE-ID": 38751854258,'+
                                              '"SHERLOCK-DECISION": "APPROVED",'+
                                              '"REQUEST-STATUS": "SUCCESS",'+
                                              '"DATE-OF-REQUEST": "29-04-2024",'+
                                              '"RESPONSE-FORMAT": "XML"'+
                                            '},'+
                                            '"SHERLOCK-DETAILS": {'+
                                              '"APPLICANT": {'+
                                                '"APPLICANT-TYPE": "O01",'+
                                                '"APPLICANT-ID": "APPL00102146",'+
                                                '"STATUS": "APPROVED",'+
                                                '"SCORE": "",'+
                                                '"RULES": {'+
                                                 ' "RULE-TYPE-FRiDAI": "",'+
                                                  '"RULE-TYPE-FULLBASE": ""'+
                                               ' },'+
                                                '"VERIFICATION-SUMMARY": {'+
                                                 ' "ID-VERIFICATION-SUMMARY": "",'+
                                                  '"LITIGATION-VERIFICATION-SUMMARY": "",'+
                                                 ' "AML-VERIFICATION-SUMMARY": ""'+
                                                '},'+
                                                '"PRINTABLE-RPRT":""'+
                                             ' }'+
                                            '}'+
                                          '}'+
                                       ' }'+
                                      '}';
            Map<String,Object>  result = (Map<String,Object>) System.JSON.deserializeUntyped(mockResponse.response);
            Test.startTest();
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            System.runAs(u){
					System.enqueueJob(new SherLockInternalAPIQueueable(loanApplication[0].Id,0));
            }
            Test.stopTest();
            Assert.areEqual(null,[SELECT Id,Sherlock_Integration_Status__c From Opportunity Limit 1]?.Sherlock_Integration_Status__c );
    }
}