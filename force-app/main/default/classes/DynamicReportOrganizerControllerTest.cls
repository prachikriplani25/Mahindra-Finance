/**========================================================================================
* @author : Deepesh Bansal
* @description Test Class for DynamicReportOrganizerController
* Created Date: [01/10/2024]
* Created By: Deepesh Bansal 
* 
* Date Modified                Modified By                  Description of the update
*  01/10/2024                  Deepesh Bansal                Created Test Class
===========================================================================================*/
@isTest
public class DynamicReportOrganizerControllerTest {
     /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');

        Insert testUser;
        
        // Permission Set Assignment data
        List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
        List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
        // Check and assign missing permission sets to users
        List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
            SELECT AssigneeId FROM PermissionSetAssignment 
            WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions','All_Objects_Fields_Read_Access','FCU_OneApp_Permission') ) AND Email = 'test@mmfsl.com'];
        
        System.runAs( testUser){
            UserRole testRole = new UserRole(
                Name = 'Test Role'
            );
            insert testRole;
        	testUser.UserRoleId = testRole.Id;
            testUser.SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
            update testUser;
            List<PermissionSet> permissionSets = [Select Id from PermissionSet where Name in ('All_Objects_Fields_Write_Access',
                                                                                                 'Master_Data_Write_Permission',
                                                                                                 'Admin_Permissions',
                                                                                                 'Apex_Metadata_Permission_Set','FCU_OneApp_Permission')];
                
              
                
            for (User user : usersWithoutPermissionSets) {
                for(PermissionSet pSet: permissionSets){
                    PermissionSetAssignment assignment = new PermissionSetAssignment();
                    assignment.AssigneeId = user.Id;
                    assignment.PermissionSetId = pSet.Id;
                    permAssignList.add(assignment);
                }
            }
            Database.SaveResult[] srList = Database.insert(permAssignList, false);
        
        }   
        System.runAs(testUser){
            Id addressRecordTypeId = Schema.SObjectType.Address__c.getRecordTypeInfosByDeveloperName().get('V_Address').getRecordTypeId();
            List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            lstAddress[0].Address_Type__c ='Current';
            lstAddress[0].RecordTypeId =addressRecordTypeId;
            insert lstAddress;
            
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c, Branch__c, Sector__c FROM Opportunity  WHERE CreatedDate = TODAY LIMIT 1]; 
            objOpportunity.Application_Number__c ='FINAPP0001';
            update objOpportunity;

            List<Applicant__c> applicantsList = new List<Applicant__c>();
            
            Applicant__c primaryApplicant = [Select Id From Applicant__c 
                                            Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];
            
            List<Applicant__c> appList =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
            appList[0].Applicant_Type__c = 'Applicant';
            appList[0].Father_Name__c = 'Mr. Ramesh Kumar';
            appList[0].Spouse_Name__c = null;
            appList[0].Consider_for_Financial_Eligibility__c = true;
            appList[0].PSL_Category__c = 'Agriculture - With Land Holding';
            appList[0].Agriculture_Category__c= 'Farmer (Own Land)'; // RG : Changed as part of UDBTEY-4111
            appList[0].Landholding__c = 'Above 5 Acre (2 ha)';
            appList[0].Id =primaryApplicant.Id;
            update appList;
            
            //applicantsList.add(appList[0]);
            
            List<Applicant__c> appList1 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
            appList1[0].Applicant_Type__c = 'Co-Applicant';
            appList1[0].Father_Name__c = null;
            appList1[0].Spouse_Name__c = 'Mrs. Ramya';
            appList1[0].Party_Relationship__c = 'Brother';
            applicantsList.add(appList1[0]);
            
            List<Applicant__c> appList2 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
            appList2[0].Applicant_Type__c = 'Guarantor';
            appList2[0].Father_Name__c = 'Mr. Ramesh Kumar';
            appList2[0].Spouse_Name__c = 'Mrs. Ramya';
            appList2[0].Middle_Name__c = null;
            appList2[0].Party_Relationship__c = 'Relative';
            appList2[0].Consider_for_Financial_Eligibility__c = false;
            applicantsList.add(appList2[0]);
            
            List<Applicant__c> appList3 =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);
            appList3[0].Applicant_Type__c = 'Reference';
            appList3[0].Middle_Name__c = null;
            //appList3[0].Party_Relationship__c = 'DIRECTOR';
            appList3[0].Consider_for_Financial_Eligibility__c = false;
            applicantsList.add(appList3[0]);

            Insert applicantsList;
            Integration_Master__c objIntMaster = new Integration_Master__c();
            objIntMaster.Name = 'CustomerSearchAPI';
            objIntMaster.Http_Method__c = 'POST';
            objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/services/v1/get_data';
            objIntMaster.Content_Type__c = 'application/json';
            objIntMaster.Apex_Class_Name__c='ECCIntegrationAPIHandler';
            insert objIntMaster;
        }
    }

    /*
    * Method Name: testGetApplicantData
    * Author Name: Deepesh Bansal
    * @description To test getApplicantsDetail Action
    */
    @isTest
    static void testGetApplicantData(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM User WHERE Username = 'test@mmfsl.com' LIMIT 1];
        Applicant__c Applicant = [SELECT Id From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        
        System.runAs(testUser){
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response = '{"data": [{"HPA_NO": "3185977","NPA_IND": "N","NAME": "VIJAYSINH CHHATRASINH PARMAR","BILL1": "0.0","REFINANCE": "N","AGE": "0.0","EMAIL_ID": null,"MAX_AGE_PRVMON": "1","OD_AMOUNT": "0.0","BRANCH_NAME": "GOH","SOH": "0.0","SOH_DT": "2022-08-31 00:00:00","LST_RCPTDT": "2020-07-15 00:00:00","TENURE": "60.0","REGNO": "GJ17BA4213","ENGNO": "1359SWE04481","CHSNO": "WYTE29428127485","ACC_IRR": "19.8698","LST_RCPTNO": "42509030","RCPT_TYPE": "CASH","PRDCTY": "H","AFC_RECEIVABLE": "4540.49","AFC_RECEIVED": "4540.00","FUTCNT": "0","ACCT_YYYYMM": "201606","MIS_SECTOR": "FES","BUS_VERTICAL": "BFE","BUS_VERTICAL_NAME": "FES",'+
                '"COLL_VERTICAL": "CLOSED","ASSET_CD": "69343","LSTDATE": "2022-01-14 00:00:00","INST_CD": "PDC","MKTG_EXEC": "24007987","Sector": null,"LOSS_BOOKED": "0.00","HPA_DATE": "2016-06-20 00:00:00","STATUS": "C","INV_VALUE": "525000.0","DUE_DATE": "15-10-2024","Latest_Repo_Release_DT": null,"Latest_Bad_Dept_DT": null,"REPO": "0","REPO_RELESE": "0","Number_of_Instalment_Pending": "0.0","MOBILE_NO": "9909248111","Sub_Status_Desc": "CLOSED","ENTITY_TYPE": "CUSTOMER","CONTRACT_STATUS": "C","CLUSTER_ID": "60001157366","PARENT_LOAN_REPAYMENT_ACCOUNT": "CUSTOMER","Role_in_existing_contract": "APPLICANT","kyc_applicable": null,"APPL_NO": "1001336471","GENDER": "MALE","DATE_OF_BIRTH": "01/06/1958","MARITAL_STATUS": "MARRIED","CONSTITUTION": "INDIVIDUAL","PREFERED_LANGUAGE": "GUJARATI","CUSTOMER_SEGMENT": "FARMER",'+
                '"CUSTOMER_INDUSTRY": null,"NUM_OF_CHILDREN_OR_PARTNERS": null,"EDUCATIONAL_QUALIFICATION": "AGRICULTURIST","NO_OF_DEPENDENTS": "4","NO_OF_EARNING_MEMBERS": "2","Customer_code": "9938612","INCOME_SOURCE": "AGRI TRANSPORT","Total_Loan_account_linked": "2","Linked_Loan": "1","Size_Of_Fleet": "2","NPA_INDICATOR_DPD": null,"MAX_AGE_12MON": "0","MAX_DPD": "0","MAX_AGE_6MON": "0","MAX_AGE": "1.0","CD": null,"Disposal_Flag": "Yes","CHILD_CONTRACT": "7340763","PARENT_CONTRACT": "4257866","REFINANCE_AMOUNT": "2356","CONTRACT_TYPE": "Parent","APPLICATION_DATE": "2016-06-16 00:00:00","APPLICATION_NUMBER": "1001336471","acct_irr": "19.8698","FIN_AMOUNT": "500000.0","FIN_CHARGE": "248000.0","WSERIAL_NO": "1.001336471E9","remaining_soh": "1.0","Minimum_Instalment": "0.0","BAD_DEPT": "no","AGGREGATOR_NAME": null,"PARENT_CLOSURE_VALUE": null,"TXN_AMT_12_MON": null,'+
                '"AVG_TXN_AMT_12_MON": null,"CHILD_LOAN_SOH": "0.0","CHILD_LOAN_TENURE": "48.0","CHILD_LOAN_LSTDATE": "2025-06-05 00:00:00","CHILD_LOAN_LST_RCPTDT": "2024-06-05 00:00:00","CHILD_LOAN_FIN_AMOUNT": "320000.0","Number_of_Instalment_Pending_in_the_Child_Loan": "0.0","CD_Child_Loan": "62000.0","Child_CLOSURE_VALUE": null,"Child_Loan_TXN_AMT_12_MON": "125700","Child_Loan_AVG_TXN_AMT_12_MON": "41900","VAL_PRICE": null,"MANUFACT_MON_YEAR": null,"REG_LOCATION": null,"AADHAR_CARD_NO": null,"PAN_CARD_NO": null,"DRIVING_LICENCE_NO": null,"PASSPORT_NO": null,"VOTER_ID_NO": "GJ18118303021","GST_NO": null,"ID_PROOF_NAME": "None","ID_PROOF_NUMBER": "None","ADDR_PROOF_NUMBER": "None","address_field": [{"PINCODE": "389350","TOWN_OR_CITY_OR_VILLAGE": "KANSARIVAV","ADDRESS_TYPE": "COMMUNICATION ADDRESS","TALUK": "HALOL TLK","DISTRICT": "PANCHMAHALS DIST","STATE": "GUJARAT "}],"Communication_Flag": "Yes","AGE_CNT_DPD": null,"OTSTD_AFC_CHR": "0.49","CO_APPLICANT_FLAG": "0","GUARANTOR_FLAG": "0","AST_CATEGORY": "VEHICLES","MAKE": "MAHINDRA & MAHINDRA LTD (FES) ","ENERGY": "DIESEL",'+
                '"MIS_GROUP_MM": "SWARAJ TRACTOR","MIS_PRODUCT": "FES - M&M SWARAJ","MIS_SUB_PRODUCT": "TRACTOR ","AST_STYPE": "735 XT","OEM": "MAHINDRA & MAHINDRA LTD (FES) "}]}';
            
            MockHttpResponseGenerator mockResponseGen = new MockHttpResponseGenerator(mockResponse);
            IntegrationUtility mockIntegrationUtility = new IntegrationUtility();
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        
            Test.startTest();    
            DynamicReportOrganizerController.ResponeWrapper rw = DynamicReportOrganizerController.getApplicantsDetail(application.Id);
            DynamicReportOrganizerController.getLoanApplication(Applicant.Id);
            DynamicReportOrganizerController.getContracts(Applicant.Id);
            Test.stopTest();
            
            Assert.areEqual(true,rw.isSuccess,'Expected Success as True');
            Assert.areEqual(4,rw.applicantList.size(),'Expected Total Number of applicants is 4');
        }    
    }

    /*
    * Method Name: testGetApplicantData
    * Author Name: Deepesh Bansal
    * @description To test getApplicantsDetail Action
    */
    @isTest
    static void testGetApplicantDataNoApplicant(){
        Opportunity application = [SELECT Id From Opportunity Limit 1];
        User testUser = [SELECT id FROM User WHERE Username = 'test@mmfsl.com' LIMIT 1];
        Applicant__c Applicant = [SELECT Id From Applicant__c  WHERE CreatedDate = TODAY Limit 1];
        
        System.runAs(testUser){
            delete [Select Id From Applicant__c WHERE CreatedDate = TODAY ];
            Test.startTest();    
            DynamicReportOrganizerController.ResponeWrapper rw = DynamicReportOrganizerController.getApplicantsDetail(application.Id);
            CustomerService.getCustomerContracts(Applicant.Id);
            Test.stopTest();
            
            Assert.areEqual(false,rw.isSuccess,'Expected Success as False');
            Assert.areEqual(0,rw.applicantList.Size(),'Expected Total Number of applicants is 0');
        }    
    }
    
    
}