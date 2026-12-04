/**
** @author        Sayalee 
** @date         26/02/2024
** @description   Test class of GetRepaymentSchedulerHandlerQueueble
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer              			 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee           				26/02/2024     	UDBTEY-9583		Initial Version
*/
@isTest
private class GetRepaymentSchedulerHandlerQueuebleTest {
     /*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Branch__c> branchList = TestDataFactory.createBranch(1);
        insert branchList;
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        Opportunity opp = loanApplication[0];
        opp.Application_Number__c ='11221';
        opp.Branch__c = branchList[0].Id;
        Insert opp;
        Repayment_Detail__c repaymentRec =new Repayment_Detail__c();
        repaymentRec.Installment_Based_On__c ='REPAYMENT_RATE_BASED';
        repaymentRec.Installment_Type__c  ='Equated installment/Rentals';
        repaymentRec.Installment_Mode__c ='Arrear';
        repaymentRec.Finance_Amount__c = 40000;
        repaymentRec.Repayment_Frequency__c = 'Yearly';
        repaymentRec.Tenure_in_months__c = 60;
        repaymentRec.Rate__c = 10;
        repaymentRec.Broken_Period_Adjustment__c = 'Yes';
        repaymentRec.Moratorium__c = 'No';
        repaymentRec.Due_Day__c = 25;
        repaymentRec.First_Installment_Month__c = System.today()+1;
        repaymentRec.Finance_Charges__c = 4000;
        repaymentRec.Interest_Charge_Type__c = 'Adjust in first installment/rental';
        repaymentRec.RecordTypeId =Schema.SObjectType.Repayment_Detail__c.getRecordTypeInfosByDeveloperName().get('V_Repayment_Detail').getRecordTypeId();
        repaymentRec.Loan_Application__c =opp.Id;
        insert repaymentRec;
        List<Repayment_Schedule__c> repaymentScheduleList =TestDataFactory.createRepaymentScheduleRecords(1,repaymentRec.Id);
        Insert repaymentScheduleList;
        
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterLMS(false);
        intgMaster.Name = GlobalConstants.LMS_UPDATE_MASTER;
        intgMaster.End_Point_URL__c ='callout:APIGee_Credentials/finnone/v1/getRepaymentSchedule';
        insert intgMaster;
        
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        List<Applicant__c> applicants = TestDataFactory.createLoanApplicant(1, opp.Id);
        insert applicants;
        Id appId = applicants[0].Id;
        
        List<Document_Master__c> dmList = TestDataFactory.createDocumentMasters(1);
        dmList[0].Is_System_Generated__c = true;
        dmList[0].Active__c = true;
        insert dmList;
        Id dm = dmList[0].Id;
        
        List<Document_Checklist__c> dcList = TestDataFactory.createDocumentChecklist(1,appId,dm);
        dcList[0].Document_Master__c = dm;
        dcList[0].Loan__c = opp.Id;
        dcList[0].Document_Generation_Status__c = GlobalConstants.INITIATED;
        dcList[0].Is_System_Generated__c = true;
        insert dcList;
        
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        Insert accountRecords;
        
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].Id;
        loanAssetRecords[0].Loan__c = opp.Id;
        Insert loanAssetRecords;
        
        System.runAs(new User(Id=UserInfo.getUserId())){
            User testUser = TestDataFactory.createTestUser('System Administrator','test'+DateTime.now().getTime()+'@test.com');
            Insert testUser;
            List<PermissionSetAssignment> permissionList = new List<PermissionSetAssignment>();
            permissionList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access',testUser.Id));
            permissionList.add(TestDataFactory.assignPermissionSet('Master_Data_Write_Permission', testUser.Id));
            insert permissionList;
        }
        
    }
    
    /********************************************************
    * @description To test GetRepaymentSchedulerHandlerQueueble
    */
    @isTest
    static void testupdateApplication() {
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            
            // Configure mocked responses using Integration Master metadata for both Update and Get Repayment APIs
            Integration_Master__c updateMaster = [SELECT Id, Name, Is_Mocked_Response__c, Success_Code__c, Mock_Response__c FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            updateMaster.Is_Mocked_Response__c = true;
            updateMaster.Success_Code__c = 200;
            updateMaster.Http_Method__c = 'POST';
            updateMaster.Content_Type__c = 'application/json';
            updateMaster.End_Point_URL__c = 'callout:Dummy/updateApp';
            updateMaster.Mock_Response__c = '{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {"currencyCode": "INR", "value": 150000.0000000, "baseCurrencyCode": "INR", "baseValue": 150000.0000000, "validCurrency": true},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {"currencyCode": "INR", "value": 5292.0000000, "baseCurrencyCode": "INR", "baseValue": 5292.0000000, "validCurrency": true},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {"limitReferenceNumber": null, "customerLimit": null, "maxCustomerLimit": null, "isLimitExpired": null, "expiryDate": null, "customerProductLimitResponse": null, "emiCardNumber": null},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
            update updateMaster;

            // Create/Get Integration Master for Repayment Schedule and set mocked success response
            Integration_Master__c repayMaster = new Integration_Master__c();
            repayMaster.Name = GlobalConstants.LMS_GET_REPAYMENT_SCHEDULE;
            repayMaster.Is_Mocked_Response__c = true;
            repayMaster.Success_Code__c = 200;
            repayMaster.Http_Method__c = 'POST';
            repayMaster.Content_Type__c = 'application/json';
            repayMaster.End_Point_URL__c = 'callout:Dummy/repaymentSchedule';
            repayMaster.Mock_Response__c = '{'+
                '"errorCode": null,'+
                '"errorDesc": null,'+
                '"repaymentScheduleAPIResponse": {'+
                    '"irrDetails": {"APR_WITH_INS": "10 %", "APR_WITHOUT_INS": "9 %", "INSTAL_MNTH_IRR": "10 %"},'+
                    '"repaymentScheduleAPIDetails": ['+
                        '{"installmentNo": 1, "installmentDate": "12/31/2024", "installmentAmount": "INR 1,000", "principalAmount": "INR 800", "interestAmount": "INR 200", "closingBalance": "INR 10,000", "interestDays": "30", "tdsAmount": "0", "netOffTds": "0"}'+
                    ']'+
                '}'+
            '}';
            insert repayMaster;
            Test.startTest();
            Id applicationId = repaymentDetailRec[0].Loan_Application__c;
            Document_Checklist__c dc = [SELECT Id FROM Document_Checklist__c WHERE Loan__c = :applicationId LIMIT 1];
            // Call the method being tested
            GetRepaymentSchedulerHandlerQueueble queueableInstance = new GetRepaymentSchedulerHandlerQueueble(applicationId, 'generatedocuments', dc);
        	System.enqueueJob(queueableInstance);
            
            //System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();
        }
    }


    /********************************************************
    * @description To test GetRepaymentSchedulerHandlerQueueble
    */
    @isTest
    static void testupdateApplicationNoDML() {
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            List<Repayment_Detail__c>repaymentDetailRec =[SELECT Id, Loan_Application__c FROM Repayment_Detail__c LIMIT 1];
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id LIMIT 1];
            
            objIntgChecklist.Loan__c = repaymentDetailRec[0].Loan_Application__c;
            update objIntgChecklist;
            
            // Configure mocked responses using Integration Master metadata for both Update and Get Repayment APIs
            Integration_Master__c updateMaster = [SELECT Id, Name, Is_Mocked_Response__c, Success_Code__c, Mock_Response__c FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            updateMaster.Is_Mocked_Response__c = true;
            updateMaster.Success_Code__c = 200;
            updateMaster.Http_Method__c = 'POST';
            updateMaster.Content_Type__c = 'application/json';
            updateMaster.End_Point_URL__c = 'callout:Dummy/updateApp';
            updateMaster.Mock_Response__c = '{'+
                    '"applicationNumber": "001000000793",'+
                    '"applicationId": 500814,'+
                    '"successMessage": "Repayment Parameter Details updated successfully",'+
                    '"failureMessage": "",'+
                    '"customerNumber": "CUST00500811",'+
                    '"collateralNumber": null,'+
                    '"collateralNumberList": null,'+
                    '"cifNumber": "GLBCUST00000000916",'+
                    '"sanctionedAmount": {"currencyCode": "INR", "value": 150000.0000000, "baseCurrencyCode": "INR", "baseValue": 150000.0000000, "validCurrency": true},'+
                    '"interestRate": null,'+
                    '"tenure": 36,'+
                    '"installmentAmount": {"currencyCode": "INR", "value": 5292.0000000, "baseCurrencyCode": "INR", "baseValue": 5292.0000000, "validCurrency": true},'+
                    '"vapDetailResponse": [],'+
                    '"omniLoanInfoResponses": null,'+
                    '"appChargesResponse": [],'+
                    '"groupId": null,'+
                    '"noteIds": [],'+
                    '"instrumentDetailsResponse": [],'+
                    '"customerCreatedDetails": [],'+
                    '"errorCode": null,'+
                    '"errorDesc": null,'+
                    '"status": "SUCCESS",'+
                    '"mandatoryDocMessage": null,'+
                    '"updateTentativeDisbursalResponse": [],'+
                    '"ruleFailMessage": null,'+
                    '"commonRepaymentDetailsResponse": null,'+
                    '"customerLimitResponse": {"limitReferenceNumber": null, "customerLimit": null, "maxCustomerLimit": null, "isLimitExpired": null, "expiryDate": null, "customerProductLimitResponse": null, "emiCardNumber": null},'+
                    '"warningMessage": null,'+
                    '"appReferenceNumber": null'+
                '}';
            update updateMaster;

            // Create/Get Integration Master for Repayment Schedule and set mocked success response
            Integration_Master__c repayMaster = new Integration_Master__c();
            repayMaster.Name = GlobalConstants.LMS_GET_REPAYMENT_SCHEDULE;
            repayMaster.Is_Mocked_Response__c = true;
            repayMaster.Success_Code__c = 200;
            repayMaster.Http_Method__c = 'POST';
            repayMaster.Content_Type__c = 'application/json';
            repayMaster.End_Point_URL__c = 'callout:Dummy/repaymentSchedule';
            repayMaster.Mock_Response__c = '{'+
                '"errorCode": null,'+
                '"errorDesc": null,'+
                '"repaymentScheduleAPIResponse": {'+
                    '"irrDetails": {"APR_WITH_INS": "10 %", "APR_WITHOUT_INS": "9 %", "INSTAL_MNTH_IRR": "10 %"},'+
                    '"repaymentScheduleAPIDetails": ['+
                        '{"installmentNo": 1, "installmentDate": "12/31/2024", "installmentAmount": "INR 1,000", "principalAmount": "INR 800", "interestAmount": "INR 200", "closingBalance": "INR 10,000", "interestDays": "30", "tdsAmount": "0", "netOffTds": "0"}'+
                    ']'+
                '}'+
            '}';
            insert repayMaster;
            Test.startTest();
            Id applicationId = repaymentDetailRec[0].Loan_Application__c;
            Document_Checklist__c dc = [SELECT Id FROM Document_Checklist__c WHERE Loan__c = :applicationId LIMIT 1];
            // Call the method being tested
            Utility.RepaymentResponseWrapper response = Utility.getRepaymentScheduleNoDML(applicationId);
            
            //System.assertEquals(mockResponse.statusCode, actualResponse.statusCode);
            Test.stopTest();
        }
    }
    
    /********************************************************
    * @description To test GetRepaymentSchedulerHandlerQueueble
    */
    @isTest
    static void testCoverExeption() {
        // Use the same loan as the checklist to avoid mismatches
        Document_Checklist__c docChecklistRec = [SELECT Id, Loan__c FROM Document_Checklist__c LIMIT 1];
		Id oppId = docChecklistRec.Loan__c;
            
        Test.startTest();
        GetRepaymentSchedulerHandlerQueueble queueableInstance = new GetRepaymentSchedulerHandlerQueueble(oppId, 'generatedocuments', docChecklistRec);
        System.enqueueJob(queueableInstance);
        Test.stopTest();
        
    }
    /********************************************************
    * @description To test generateDocument
    */
    @isTest
    static void testUpdateFailureSendsNotification() {
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            // Use loan tied to existing system-generated checklist
            Document_Checklist__c dcRef = [SELECT Id, Loan__c FROM Document_Checklist__c LIMIT 1];
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Id = :dcRef.Loan__c LIMIT 1];
            // Ensure Integration Checklist for Update API is linked to this loan so Update API executes
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id ORDER BY CreatedDate DESC LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            update objIntgChecklist;
            // Ensure document checklist is in INITIATED state for this loan and is system-generated
            List<Document_Checklist__c> dcs = [SELECT Id, Loan__c, Document_Generation_Status__c FROM Document_Checklist__c WHERE Loan__c = :opp.Id AND Is_System_Generated__c = true LIMIT 1];
            if(!dcs.isEmpty()){
                dcs[0].Document_Generation_Status__c = GlobalConstants.INITIATED;
                update dcs;
            }

            // Mock Update API failure via Integration Master (non-200 triggers failure path)
            Integration_Master__c updateMaster = [SELECT Id, Name FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            updateMaster.Is_Mocked_Response__c = true;
            updateMaster.Success_Code__c = 400;
            updateMaster.Http_Method__c = 'POST';
            updateMaster.Content_Type__c = 'application/json';
            updateMaster.End_Point_URL__c = 'callout:Dummy/updateApp';
            updateMaster.Mock_Response__c = '{"errorDesc":"Update failed"}';
            update updateMaster;

            Test.startTest();
            GetRepaymentSchedulerHandlerQueueble q = new GetRepaymentSchedulerHandlerQueueble(opp.Id, 'generatedocuments', dcs.isEmpty() ? null : dcs[0]);
            System.enqueueJob(q);
            Test.stopTest();

            // Fetch with same criteria used by the handler
            List<Document_Checklist__c> dcAfterList = DocumentService.getDocumentChecklistByAction(opp.Id, DocumentService.getIsRequiredFieldByAction(GlobalConstants.ACTION_GENERATE_DOCUMENTS));
            System.assert(!dcAfterList.isEmpty(), 'Expected at least one system-generated checklist');
            Boolean anyFailed = false;
            for(Document_Checklist__c d : dcAfterList){
                if(d.Document_Generation_Status__c == GlobalConstants.DOCUMENT_GENERATION_FAILED){ anyFailed = true; break; }
            }
            System.assert(anyFailed, 'Doc generation status should be marked Failed on update API failure');
        }
    }

    /********************************************************
    * @description To test failure in repayment schedule triggers notification
    */
    @isTest
    static void testRepaymentFailureSendsNotification() {
        User objSysAdminUser = [Select Id from User where Profile.Name='System Administrator' and username like '%@test.com' LIMIT 1];
        System.runas(objSysAdminUser){
            // Use loan tied to existing system-generated checklist
            Document_Checklist__c dcRef = [SELECT Id, Loan__c FROM Document_Checklist__c LIMIT 1];
            Opportunity opp = [SELECT Id FROM Opportunity WHERE Id = :dcRef.Loan__c LIMIT 1];
            // Ensure Integration Checklist for Update API is linked to this loan so Update API executes
            Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c 
                                                   WHERE Name=:GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            Integration_Checklist__c objIntgChecklist = [Select Id,Name,Loan__c from Integration_Checklist__c
                                                         WHERE Integration_Master__c=:objIntgMaster.Id ORDER BY CreatedDate DESC LIMIT 1];
            objIntgChecklist.Loan__c = opp.Id;
            update objIntgChecklist;
            // Ensure document checklist is in INITIATED state for this loan and is system-generated
            List<Document_Checklist__c> dcs = [SELECT Id, Loan__c, Document_Generation_Status__c FROM Document_Checklist__c WHERE Loan__c = :opp.Id AND Is_System_Generated__c = true LIMIT 1];
            if(!dcs.isEmpty()){
                dcs[0].Document_Generation_Status__c = GlobalConstants.INITIATED;
                update dcs;
            }

            // Mock Update API success
            Integration_Master__c updateMaster = [SELECT Id, Name FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_UPDATE_MASTER LIMIT 1];
            updateMaster.Is_Mocked_Response__c = true;
            updateMaster.Success_Code__c = 200;
            updateMaster.Mock_Response__c = '{"status":"SUCCESS"}';
            update updateMaster;

            // Mock Repayment API failure (200 with errorCode -> failure)
            Integration_Master__c repayMaster;
            List<Integration_Master__c> existingRepay = [SELECT Id, Name FROM Integration_Master__c WHERE Name = :GlobalConstants.LMS_GET_REPAYMENT_SCHEDULE LIMIT 1];
            if(!existingRepay.isEmpty()){
                repayMaster = existingRepay[0];
            }else{
                repayMaster = new Integration_Master__c(Name = GlobalConstants.LMS_GET_REPAYMENT_SCHEDULE);
                insert repayMaster;
            }
            repayMaster.Is_Mocked_Response__c = true;
            repayMaster.Success_Code__c = 400;
            repayMaster.Http_Method__c = 'POST';
            repayMaster.Content_Type__c = 'application/json';
            repayMaster.End_Point_URL__c = 'callout:Dummy/repaymentSchedule';
            repayMaster.Mock_Response__c = '{"errorCode":"ERR","errorDesc":"Repayment failed"}';
            update repayMaster;

            Test.startTest();
            GetRepaymentSchedulerHandlerQueueble q = new GetRepaymentSchedulerHandlerQueueble(opp.Id, 'generatedocuments', dcs.isEmpty() ? null : dcs[0]);
            System.enqueueJob(q);
            Test.stopTest();

            // Fetch with same criteria used by the handler
            List<Document_Checklist__c> dcAfterList = DocumentService.getDocumentChecklistByAction(opp.Id, DocumentService.getIsRequiredFieldByAction(GlobalConstants.ACTION_GENERATE_DOCUMENTS));
            System.assert(!dcAfterList.isEmpty(), 'Expected at least one system-generated checklist');
            Boolean anyFailed = false;
            for(Document_Checklist__c d : dcAfterList){
                if(d.Document_Generation_Status__c == GlobalConstants.DOCUMENT_GENERATION_FAILED){ anyFailed = true; break; }
            }
            System.assert(anyFailed, 'Doc generation status should be marked Failed on repayment API failure');
        }
    }    
}