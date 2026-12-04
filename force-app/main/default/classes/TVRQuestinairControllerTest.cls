/**========================================================================================
* Name: TVRQuestinairControllerTest
* @description : Test class for TVRQuestinairController
* Created Date: [27/09/2023]
* Created By: Yogesh Aidasani 
* 
* Date Modified                Modified By                  Description of the update
*  27/09/2023                    Yogesh                          Created Test Class
===========================================================================================*/
@IsTest
public class TVRQuestinairControllerTest {
    private static final String TEST_APP_ID = 'TVR-QUEST-TEST-001';
    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
    
    /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){
        // Create test data
        UserRole testRole = new UserRole(Name = 'CPC Executive', DeveloperName = 'CPCExecutive');
        insert testRole;
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        testUser.UserRoleId = testRole.Id;
        Insert testUser;
        List<Address__c> lstAddress;
        System.runAs(testUser){
            lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
            lstAddress[0].Address_Type__c ='Permanent';
            insert lstAddress;
            Applicant__c tmpApplicant = [SELECT Id, Loan__c FROM Applicant__c WHERE Id = :lstAddress[0].Applicant__c LIMIT 1];
            
            Opportunity objOpportunity = [SELECT Id, DateTimeCreated__c,Application_Number__c, Application_Id__c, Branch__r.Name, Branch__r.Branch_Code__c FROM Opportunity WHERE Id = :tmpApplicant.Loan__c LIMIT 1]; 
            objOpportunity.Application_Number__c ='FINAPP0001';
            update objOpportunity;
            List<Applicant__c> applicantsList = new List<Applicant__c>();
            
            Applicant__c primaryApplicant = [Select Id From Applicant__c 
                                             Where Loan__c = :objOpportunity.Id And Applicant_Type__c = 'Applicant' Limit 1];
            
            List<Applicant__c> appList =  TestDataFactory.createLoanApplicant(1, objOpportunity.Id);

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
            appList1[0].Party_Relationship__c = 'Self';
            applicantsList.add(appList1[0]);
            
            Insert applicantsList;
            
            Address__c coApplicantAddress = lstAddress[0].clone(false, false, false, false);
            coApplicantAddress.Applicant__c = applicantsList[0].Id;
            insert coApplicantAddress;
            
            List<Loan_Asset__c> loanAsstList =  TestDataFactory.createloanAssetRecords(1);
            loanAsstList[0].Loan__c = objOpportunity.Id;
            insert loanAsstList;
            
            List<Add_On_Product__c> insuranceProducts = TestDataFactory.createAddOnRecords(2,objOpportunity.Id,primaryApplicant.Id);
            insuranceProducts[0].Name = 'MLS';
            Insert insuranceProducts;
            
            Charge_Master__c cm = new Charge_Master__c(
                Charge_Code_Id__c = 'test',
                Charge_Id__c = 'test',
                Charge_Type__c = 'Payable',
                Maximum_Charge_Amount__c = 2000,
                Minimum_Charge_Amount__c = 1000,
                Module_Type__c = 'CAS',
                Transaction_Type__c = 'Disbursal Initiation'
            );
            insert cm;
            
            List<Loan_Charge__c> loanChargeList = TestDataFactory.createLoanCharRecords(2,objOpportunity.Id,cm.Id);
            loanChargeList[0].Name = 'Processing Fee';
            loanChargeList[1].Name = 'margin amount';
            insert loanChargeList;
            
            Case caseRec =new Case();
            caseRec.Loan_Application__c =objOpportunity.Id;
            caseRec.Subject = objOpportunity.Application_Id__c+' - TVR';
            caseRec.Status ='In Queue';
            caseRec.Type ='TVR';
            caseRec.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Insert caseRec;
            // MT-18911: CIAR call history integration master
            insert new Integration_Master__c(Name = 'TVRCallHistoryAPI', User_Friendly_Label__c = 'TVRCallHistoryAPI',
                                             Http_Method__c = 'POST', Content_Type__c = 'application/json',
                                             End_Point_URL__c = 'callout:APIGee_Credentials/ciar/v1/callHistory',
                                             Success_Code__c = 200, Log_Level__c = 'Log with Request and Response');
        }
    }

    /**
    * @description MT-18911: helper to call TVR Complete with the given remarks and CIAR mock response
    **/
    private static String completeTvr(String strRemarks, Integer intStatusCode, String strCiarResponse) {
        Opportunity objOpp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Case objCaseRecord = [Select Id from Case limit 1];
        if (strCiarResponse != null) {
            IntegrationUtility.ResponseWrapper objWrapper = new IntegrationUtility.ResponseWrapper();
            objWrapper.statusCode = intStatusCode;
            objWrapper.response = strCiarResponse;
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(objWrapper));
        }
        String strTvrData = '[{"sectionName":"Applicant","detailWrapperList":[{"APIName":"Applicant_Full_Name__c","Value":"Test","Label":"Applicant Full Name","tvrVerified":"Verified"}]}]';
        Test.startTest();
        String strResult = TVRQuestionairController.saveTvrData(objOpp.Id, strTvrData, 'Completed', null, strRemarks, objCaseRecord.Id, '');
        // read results before stopTest: async jobs fired by Loan/Case automation at stopTest exhaust the outer SOQL limit
        objSavedCase = [Select Status, Loan_Application__r.TVR_Comments__c from Case where Id = :objCaseRecord.Id];
        intSavedLogCount = [Select COUNT() from Integration_Checklist__c];
        Test.stopTest();
        return strResult;
    }
    private static Case objSavedCase;
    private static Integer intSavedLogCount;

    private static String ciarHistory(String strStatus, String strDuration) {
        // initiation far in the future so it is always after the test Case creation
        return '{"status":"Success","CallHistory":[{"unique_Call_Id":"C1","call_Status":"' + strStatus
            + '","call_Initiation_Time":"31-Dec-2099 10:00:00","call_Duration":"' + strDuration + '"}]}';
    }

    private static void enableMt18911() {
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.REMARKS_MANDATORY_ON_COMPLETE, 'true');
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.CALL_VALIDATION_ENABLED, 'true');
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.MIN_CONNECTED_CALL_SECONDS, '90');
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.ANSWERED_CALL_STATUSES, 'answered');
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.CALL_HISTORY_TIMEZONE, 'Asia/Kolkata');
    }

    @isTest
    static void testCompleteBlockedWhenRemarksBlank() {
        enableMt18911();
        // no callout mock on purpose: remarks must be checked before any CIAR callout
        String strResult = completeTvr('', null, null);
        Assert.areEqual(new GenericException('ER0093', true).getMessage(), strResult, 'Complete must be blocked with the TVR Remarks message');
        Assert.areEqual(0, intSavedLogCount, 'No CIAR callout (no integration checklist) when TVR Remarks are blank');
        Assert.areNotEqual('Completed', objSavedCase.Status);
    }

    @isTest
    static void testCompleteBlockedWithoutQualifyingCall() {
        enableMt18911();
        String strResult = completeTvr('Customer confirmed details', 200, ciarHistory('Answered', '00:01:29'));
        Assert.areEqual(new GenericException('ER0094', true).getMessage(), strResult, 'Complete must be blocked for a call shorter than 90 seconds');
        Assert.areNotEqual('Completed', objSavedCase.Status);
        Assert.areEqual(1, intSavedLogCount, 'API log must be kept when blocked');
    }

    @isTest
    static void testCompleteBlockedWhenCiarDown() {
        enableMt18911();
        String strResult = completeTvr('Customer confirmed details', 500, '{"message":"error"}');
        Assert.areEqual(new GenericException('ER0095', true).getMessage(), strResult, 'Complete must be blocked when call history cannot be verified');
        Assert.areNotEqual('Completed', objSavedCase.Status);
    }

    @isTest
    static void testCompleteAllowedWithQualifyingCall() {
        enableMt18911();
        String strResult = completeTvr('Customer confirmed details', 200, ciarHistory('Answered', '00:01:30'));
        Assert.isNull(strResult, 'Complete must succeed with a 90 second answered call');
        Assert.areEqual('Completed', objSavedCase.Status);
        Assert.areEqual('Customer confirmed details', objSavedCase.Loan_Application__r.TVR_Comments__c,
                        'TVR Remarks must be saved on Complete');
    }

    private static void switchOffMt18911() {
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.REMARKS_MANDATORY_ON_COMPLETE, 'false');
        TVRCallHistoryHandler.mapConfigOverrides.put(TVRCallHistoryHandler.CALL_VALIDATION_ENABLED, 'false');
    }

    @isTest
    static void testCompleteAllowedWhenSwitchesOff() {
        switchOffMt18911();
        String strResult = completeTvr('', null, null);
        Assert.isNull(strResult, 'Rollback switches OFF must behave as before MT-18911');
        Assert.areEqual('Completed', objSavedCase.Status);
    }
    
    
    /**
    * @description
    * This method is used to test getTvrData with no data existing for TVR
    **/
    @isTest
    static void testGetTvrData() {
        Opportunity op = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Test.startTest();
            List<TVRQuestionairController.SectionWrapper> sectionWrapperList = TVRQuestionairController.getTVRData(op.Id);
            Test.stopTest();
            System.assertEquals(3, sectionWrapperList.size(),'sectionWrapperList size should be 3');
        }
    }
    
    /**
    * @description Test setup for test methods
    * This method is used to test getTvrData with data existing for TVR
    **/
    @isTest
    static void testGetTvrData2() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity op = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            op.TVR_Data__c = '[{"sectionName":"Applicant","detailWrapperList":[{"APIName":"Applicant_Full_Name__c","Value":"Test  Applicant","Label":"Applicant Full Name","tvrVerified":"Yes"},{"APIName":"Father_Name__c","Label":"Father\'s Name","tvrVerified":"Yes"},{"Value":"204-A, Esteem Emblem, Near Fruit Market, Bengaluru, 29","Label":"Permanent Address","tvrVerified":"Yes"},{"APIName":"Date_of_Birth__c","Value":"1966/9/6","Label":"Date of Birth","tvrVerified":"Yes"},{"APIName":"Alternate_Mobile_Number__c","Value":"9876543210","Label":"Alternate Mobile Number","tvrVerified":"Yes"}]}]';
            Test.startTest();
            update op;
            List<TVRQuestionairController.SectionWrapper> sectionWrapperList = TVRQuestionairController.getTVRData(op.Id);
            Test.stopTest();
            System.assertEquals(1, sectionWrapperList.size(),'sectionWrapperList size should be 1');
        }
    }
    /**
    * @description Test setup for test methods
    * This method is used to test getTvrData for generating permanent address of Co-Applicant
    **/
    @isTest
    static void testGetTvrData3() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Applicant__c applicant = [Select Id from Applicant__c where Applicant_Type__c='Co-Applicant'];
            List<Address__c> addressList = [Select Applicant__c from Address__c where Applicant__c =: applicant.Id limit 1];
            //addressList[0].Applicant__c = applicant.Id;
            Opportunity op = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Test.startTest();
            update addressList;
            List<TVRQuestionairController.SectionWrapper> sectionWrapperList = TVRQuestionairController.getTVRData(op.Id);
            Test.stopTest();
            System.assertEquals(3, sectionWrapperList.size(),'sectionWrapperList size should be 3');
        }
    }
    /**
    * @description Test setup for test methods
    * This method is used to test getApplicantData
    **/
    @isTest
    static void testGetApplicantData() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            List<TVRQuestionairController.ApplicantWrapper> applicanWrapperList = TVRQuestionairController.getApplicantData(opp.Id);
            List<TVRQuestionairController.ApplicantWrapper> applicanWrapperNeagtiveList = TVRQuestionairController.getApplicantData(null);
            System.assertEquals(2, applicanWrapperList.size(),'applicanWrapperList size should be 2');
            System.assertEquals(null, applicanWrapperNeagtiveList,'applicanWrapperList should be null');
        }
    }
    /**
    * @description Test setup for test methods
    * This method is used to test saveTvrData
    **/
    @isTest
    static void testSaveTvrData() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Case caseRecord =[Select Id from Case limit 1];
            String tvrdata = '[{"sectionName":"Applicant","detailWrapperList":[{"APIName":"Applicant_Full_Name__c","Value":"Test  Applicant","Label":"Applicant Full Name","tvrVerified":"Yes"},{"APIName":"Father_Name__c","Label":"Father\'s Name","tvrVerified":"Yes"},{"Value":"204-A, Esteem Emblem, Near Fruit Market, Bengaluru, 29","Label":"Permanent Address","tvrVerified":"Yes"},{"APIName":"Date_of_Birth__c","Value":"1966/9/6","Label":"Date of Birth","tvrVerified":"Yes"},{"APIName":"Alternate_Mobile_Number__c","Value":"9876543210","Label":"Alternate Mobile Number","tvrVerified":"Yes"}]}]';
            switchOffMt18911(); // this test covers the save without the MT-18911 checks
            Test.startTest();
            TVRQuestionairController.saveTvrData(opp.Id,tvrdata,'Completed', null, '',caseRecord.Id,'');
            Opportunity updatedOpp = [Select Id,TVR_Data__c from Opportunity where Id =: opp.Id];
            Test.stopTest();
            Assert.areEqual(tvrData,updatedOpp.TVR_Data__c );
        }
        
    }
    /**
    * @description Test setup for test methods
    * This method is used to test saveTvrData in cases of TVR Hold
    **/
    @isTest
    static void testSaveTvrData2() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Case caseRecord =[Select Id from Case limit 1];
            List<String> reasonList = new List<String>{'Applicant Not Reachable/Not Available'};
                String tvrdata = '[{"sectionName":"Applicant","detailWrapperList":[{"APIName":"Applicant_Full_Name__c","Value":"Test  Applicant","Label":"Applicant Full Name","tvrVerified":""},{"APIName":"Father_Name__c","Label":"Father\'s Name","tvrVerified":""},{"Value":"204-A, Esteem Emblem, Near Fruit Market, Bengaluru, 29","Label":"Permanent Address","tvrVerified":""},{"APIName":"Date_of_Birth__c","Value":"1966/9/6","Label":"Date of Birth","tvrVerified":""},{"APIName":"Alternate_Mobile_Number__c","Value":"9876543210","Label":"Alternate Mobile Number","tvrVerified":""}]}]';
            switchOffMt18911(); // this test covers the save without the MT-18911 checks
            Test.startTest();
            TVRQuestionairController.saveTvrData(opp.Id,tvrdata,'Completed', reasonList, '',caseRecord.Id,'');
            Opportunity updatedOpp = [Select Id,TVR_Data__c from Opportunity where Id =: opp.Id];
            Test.stopTest();
            Assert.areEqual(tvrData,updatedOpp.TVR_Data__c );
        }
        
    }
     /**
    * @description Test setup for test methods
    * This method is used to test getRelatedCaseRecord in TVRQuestionairController
    **/
     @isTest
    static void testgetRelatedCaseRecord() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        
            Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            List<Case> noCaseRecordList = TVRQuestionairController.getRelatedCaseRecord(testUser.Id,opp.Id);
            Test.startTest();
            Case tvrCase = New Case(Loan_Application__c = opp.Id,
                                    	Type = 'TVR', Status = 'In Progress',
                                    	RecordTypeId=caseRecordTypeId,
                                        OwnerId = testUser.Id);
        	Insert tvrCase;
            tvrCase.OwnerId = testUser.Id;
            update tvrCase;
            Test.stopTest();
        System.runAs(testUser){
            Case noCaseRecord = new Case();
            for(Case rec : noCaseRecordList){
                if(rec.OwnerId == testUser.Id && (rec.Status != 'Completed' || rec.Status != 'Closed' || rec.Status != 'Sent Back')){
                    noCaseRecord = rec;
                }
            }
            List<Case> caseRecord = TVRQuestionairController.getRelatedCaseRecord(testUser.Id,opp.Id);
            Assert.areEqual(noCaseRecord.Loan_Application__c,null,'No case exists');
            Assert.isTrue(caseRecord[0].Loan_Application__c!=null,'Case should exists');
        }
    }
    @isTest
    static void testupdateCaseStatusInProgress() {
        Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        case cs = [SELECT Id , Status FROM Case WHERE Loan_Application__c =: opp.Id limit 1];
        try{
            TVRQuestionairController.updateCaseStatusInProgress(cs.Id);
        }catch(Exception e){
            System.debug('Exception e :'+e);
        }
    }
    
    /**
    * @description
    * This method is used to test On Hold functionality
    **/
    @isTest
    static void testOnHoldSaveTvrData() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Case caseRecord =[Select Id from Case limit 1];
            List<String> tvrHoldReason = new List<String>{'Others'};
            String tvrdata = '[{"sectionName":"Applicant","detailWrapperList":[{"APIName":"Applicant_Full_Name__c","Value":"Test  Applicant","Label":"Applicant Full Name","tvrVerified":"Yes"},{"APIName":"Father_Name__c","Label":"Father\'s Name","tvrVerified":"Yes"},{"Value":"204-A, Esteem Emblem, Near Fruit Market, Bengaluru, 29","Label":"Permanent Address","tvrVerified":"Yes"},{"APIName":"Date_of_Birth__c","Value":"1966/9/6","Label":"Date of Birth","tvrVerified":"Yes"},{"APIName":"Alternate_Mobile_Number__c","Value":"9876543210","Label":"Alternate Mobile Number","tvrVerified":"Yes"}]}]';
            Test.startTest();
            TVRQuestionairController.saveTvrData(opp.Id,tvrdata,'On Hold', tvrHoldReason, '',caseRecord.Id,'');
            // read before stopTest: async jobs fired at stopTest use up the outer SOQL limit
            caseRecord =[Select Id,Status from Case Where Id=:caseRecord.Id];
            Opportunity updatedOpp = [Select Id,TVR_Data__c from Opportunity where Id =: opp.Id];
            Test.stopTest();
            Assert.areEqual(tvrData,updatedOpp.TVR_Data__c,'TVR data should not be blank');
            Assert.areEqual('On Hold',caseRecord.Status,'case status should be On Hold');
        }
        
    }
    /**
    * @description
    * This method is used to test GetCaseReminderTime method
    **/
    @isTest
    static void testGetCaseReminderTime() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Case caseRecord =[Select Id from Case limit 1];
            Test.startTest();
            List<String> tvrHoldReason = new List<String>{'Others'};
            String tvrdata = '[{"sectionName":"Applicant","detailWrapperList":[{"APIName":"Applicant_Full_Name__c","Value":"Test  Applicant","Label":"Applicant Full Name","tvrVerified":"Yes"},{"APIName":"Father_Name__c","Label":"Father\'s Name","tvrVerified":"Yes"},{"Value":"204-A, Esteem Emblem, Near Fruit Market, Bengaluru, 29","Label":"Permanent Address","tvrVerified":"Yes"},{"APIName":"Date_of_Birth__c","Value":"1966/9/6","Label":"Date of Birth","tvrVerified":"Yes"},{"APIName":"Alternate_Mobile_Number__c","Value":"9876543210","Label":"Alternate Mobile Number","tvrVerified":"Yes"}]}]';
            DateTime reminderTime = TVRQuestionairController.getCaseReminderTime(caseRecord.Id,opp.Id);
            Test.stopTest();
            Assert.isTrue(reminderTime!=null,'timer should not be blank');
        }
        
    }
    
    /**
     * @description Test TVR assignment with null case
     **/
    @isTest
    static void testAssignTvrToRegionalUserNullCase() {
        User testUser = [SELECT Id FROM User WHERE UserName = 'test@mmfsl.com' LIMIT 1];
        
        System.runAs(testUser) {
            Test.startTest();
            
            try {
                String result = TVRQuestionairController.assignTvrToRegionalUser(null, 'test@example.com');
                Assert.fail('Expected AuraHandledException for null case');
            } catch (AuraHandledException e) {
                System.debug('Exception e :'+e);
            }
            
            Test.stopTest();
        }
    }
    
    /**
     * @description Test TVR assignment with null case
     **/
    @isTest
    static void testgetCallHistoryDetails() {
        User testUser = [SELECT Id FROM User WHERE UserName = 'test@mmfsl.com' LIMIT 1];
         Opportunity opp = [Select Id from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                Map<String, String> result = new Map<String, String>();
                result = TVRQuestionairController.getCallHistoryDetails(opp.Id);
            } catch (AuraHandledException e) {
                System.debug('Exception e :'+e);
            }
            
            Test.stopTest();
        }
    }
    
    /**
     * @description Test TVR assignment with comprehensive data validation
     **/
    @isTest
    static void testAssignTvrToRegionalUserComprehensive() {
        Test.startTest(); // fresh limits: User/Case/Loan automation is query heavy
        // Create multiple users for testing
        List<User> testUsers = new List<User>();
        for (Integer i = 0; i < 3; i++) {
            User branchUser = TestDataFactory.createTestUser('System Administrator', 'branch' + i + '@mmfsl.com');
            branchUser.FirstName = 'Branch' + i;
            branchUser.LastName = 'User';
            branchUser.Email = 'branch' + i + '@mmfsl.com';
            testUsers.add(branchUser);
        }
        insert testUsers;
        
        User testUser = [SELECT Id FROM User WHERE UserName = 'test@mmfsl.com' LIMIT 1];
        
        System.runAs(testUser) {
            Opportunity opp = [SELECT Id, Regional_TVR_User__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
            Case caseRecord = [SELECT Id, Loan_Application__c, OwnerId FROM Case LIMIT 1];

            // Test assignment to first user
            Case caseToUpdate1 = new Case(
                Id = caseRecord.Id,
                OwnerId = testUsers[0].Id,
                Loan_Application__c = opp.Id
            );
            
            String result1 = TVRQuestionairController.assignTvrToRegionalUser(caseToUpdate1, testUsers[0].Email);
            Assert.areEqual('TVR successfully assigned', result1, 'First assignment should succeed');
            
            // Verify first assignment
            Case updatedCase1 = [SELECT Id, OwnerId, Status FROM Case WHERE Id = :caseRecord.Id];
            Assert.areEqual(testUsers[0].Id, updatedCase1.OwnerId, 'Case should be assigned to first user');
            
            Opportunity updatedOpp1 = [SELECT Id, Regional_TVR_User__c FROM Opportunity WHERE Id = :opp.Id];
            Assert.areEqual(testUsers[0].Id, updatedOpp1.Regional_TVR_User__c, 'Opportunity should reference first user');
            
            // Test reassignment to second user
            Case caseToUpdate2 = new Case(
                Id = caseRecord.Id,
                OwnerId = testUsers[1].Id,
                Loan_Application__c = opp.Id
            );
            
            String result2 = TVRQuestionairController.assignTvrToRegionalUser(caseToUpdate2, testUsers[1].Email);
            Assert.areEqual('TVR successfully assigned', result2, 'Reassignment should succeed');
            
            // Verify reassignment
            Case updatedCase2 = [SELECT Id, OwnerId, Status FROM Case WHERE Id = :caseRecord.Id];
            Assert.areEqual(testUsers[1].Id, updatedCase2.OwnerId, 'Case should be reassigned to second user');
            
            Opportunity updatedOpp2 = [SELECT Id, Regional_TVR_User__c FROM Opportunity WHERE Id = :opp.Id];
            Assert.areEqual(testUsers[1].Id, updatedOpp2.Regional_TVR_User__c, 'Opportunity should reference second user');
            
            Test.stopTest();
        }
    }
}