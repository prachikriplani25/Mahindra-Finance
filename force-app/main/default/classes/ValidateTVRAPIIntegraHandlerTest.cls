@isTest
public class ValidateTVRAPIIntegraHandlerTest {
    private static final String TEST_APP_ID = 'TVRVAL-TEST-001';
    private static final String TEST_APP_ID_LIKE = 'TVRVAL-TEST-001%';
	
    @testSetup
    public static void testSetup(){

        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;

        // Only 1 Sales user is required (used as case owner)
        List<User> lstSalesUser = TestDataFactory.createTestUsers('Sales', 1);
        lstSalesUser[0].isActive = true;
        insert lstSalesUser;

        System.runAs(lstSysAdminUser[0]) {
            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();

            // Fetch all required permission sets in ONE query instead of one query per set
            Map<String, Id> permSetIdMap = new Map<String, Id>();
            for (PermissionSet ps : [
                SELECT Id, Name FROM PermissionSet
                WHERE Name IN ('Underwriter', 'Apex_Metadata_Permission_Set',
                               'All_Objects_Fields_Write_Access', 'Admin_Permissions')
            ]) {
                permSetIdMap.put(ps.Name, ps.Id);
            }

            List<User> usersWithoutPermissionSets = [
                SELECT Id FROM User
                WHERE Id NOT IN (
                    SELECT AssigneeId FROM PermissionSetAssignment
                    WHERE PermissionSet.Name IN (
                        'Underwriter', 'Apex_Metadata_Permission_Set',
                        'All_Objects_Fields_Write_Access', 'Admin_Permissions'
                    )
                )
                AND (Id = :lstSysAdminUser OR Id = :lstSalesUser)
            ];

            for (User usr : usersWithoutPermissionSets) {
                for (String psName : permSetIdMap.keySet()) {
                    permAssignList.add(new PermissionSetAssignment(
                        AssigneeId      = usr.Id,
                        PermissionSetId = permSetIdMap.get(psName)
                    ));
                }
            }
            insert permAssignList;
        }

        List<Opportunity> oppList;
        System.runAs(lstSysAdminUser[0]) {
            
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'Validate_TVR_API';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1.1/api/validate_tvr';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.User_Friendly_Label__c = 'Validate TVR API';
            insert objIntMaster;
            
            oppList = TestDataFactory.createLoanApplication(1);
            // createLoanApplication upserts a Branch internally; re-use that record
            Branch__c branchRec = [SELECT Id FROM Branch__c WHERE Branch_Code__c = 'BAN0' LIMIT 1];
            oppList[0].Application_Id__c = TEST_APP_ID;
            oppList[0].StageName = 'Sanction';
            oppList[0].Sub_Stage__c = 'Credit decision';
            oppList[0].Branch__c = branchRec.Id;
            oppList[0].Credit_Underwriting__c = true;
            oppList[0].Group_Exposure__c = 8000000;
            oppList[0].New_Business_Unit_Name__c = 'BAU';
            oppList[0].BE_Code__c = '30210';
            insert  oppList;  
            
            IHM_Receipt__c sobj = new IHM_Receipt__c(
              Receipt_Number__c = 'ABCD123411',                            // Receipt Number
              Loan__c = oppList[0].Id,                                         // Loan Application
              Reference_type__c = 'string',                                  // Reference Type
              Total_IHM_Amount__c = 2300,                                    // Total IHM Amount
              Payment_Mode__c = 'CHEQUE',                                    // Payment Mode
              Total_Receipt_Amount__c = 2300,                                // Total Receipt Amount
              IFSC_code__c = 'ABNA0100335',                                  // IFSC code
              Balance_Amount__c = 0,                                         // Balance Amount
              Drawee_bank__c = 'ABNA',                                       // Drawee bank
              Amount_in_words__c = 'TwoThousandThreeHundred',                // Amount in words
              Drawee_Place__c = '109',                                       // Drawee Place
              TC_code__c = '33213212',                                       // TC code
              UTR_number__c = '333316',                                      // UTR number
              Receipt_Id__c = '5003742'                                   // LMS Receipt Id
            );
            insert sobj;
            
            List<Repayment_Detail__c> rpd = TestDataFactory.createRepaymentDetailRecords(1, oppList[0].Id);
             insert rpd;
            List<Loan_Asset__c> lstLoanAsset = TestDataFactory.createloanAssetRecords(1);
            lstLoanAsset[0].Loan__c = oppList[0].Id;
            insert lstLoanAsset;
            
            List<City_Village_Taluk__c> city = TestDataFactory.createCity(1);
            insert City;
            
            
            List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(3,oppList[0].Id);
            
            applicants[1].Applicant_Type__c = 'Co-Applicant';
            applicants[1]. Consider_for_Financial_Eligibility__c = false;
            
            
            applicants[2].Applicant_Type__c = 'Guarantor';
            applicants[2].Consider_for_Financial_Eligibility__c = false;
            insert applicants;
            
            string recordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
            List<Address__c> addrsApp = TestDataFactory.createLoanApplicantAdd(1,applicants[0].Id);
            addrsApp[0].Address_Type__c = 'Permanent';
            insert addrsApp;
            List<Address__c> addrsCOapp = TestDataFactory.createLoanApplicantAdd(1,applicants[1].Id);
            addrsCOapp[0].Address_Type__c  = 'Permanent';
            insert addrsCOapp;
            Case caseRec = new Case();
            caseRec.Loan_Application__c = oppList[0].Id;
            caseRec.Type = 'TVR';
            caseRec.OwnerId = lstSalesUser[0].Id;
			insert caseRec;
        }
    }
    
    @isTest
    public static void testTvrAPI(){
        List<Opportunity> oppList = [SELECT Id,StageName,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,Credit_Approver__r.User_Level__c,
                                    Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c,CPC_TVR_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"reference_number":"1000000051242","call_transcription":"Hello Mr. Santosh Hello, talk to him","validation_score":0.0,"re_tvr":"false"}';
        
        Test.startTest();
        // Create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        oppList[0].CPC_TVR_Task_Status__c = 'Completed';
        update oppList;
        //ValidateTVRAPIIntegraHandler.callTVRAPI(oppList[0]);
        Test.stopTest();
    	} 
    
    @isTest
    public static void testTvrAPIContentVersion(){
        List<Opportunity> oppList = [SELECT Id,StageName,Sector__c,Asset_finance_Amount__c,Total_Invoice_Amount__c,Credit_Approver__r.User_Level__c,
                                    Asset_LTV__c,Tenure__c,Offer_EMI__c,EMI_Frequency__c,Primary_Applicant__c,CPC_TVR_Task_Status__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"reference_number":"1000000051242","call_transcription":"Hello Mr. Santosh Hello, talk to him","validation_score":0.0,"re_tvr":"false"}';
        
        Integration_Master__c intmstr = [SELECT id,Capture_Response_In_File__c FROM Integration_Master__c WHERE Name = 'Validate_TVR_API' Limit 1];
        intmstr.Capture_Response_In_File__c = true;
        update intmstr;
        Test.startTest();
        // Create the mock response
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
        oppList[0].CPC_TVR_Task_Status__c = 'Completed';
        update oppList;
        Test.stopTest();
    	} 
    
}