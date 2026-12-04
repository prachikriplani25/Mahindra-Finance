/**
 * @description       : This is the test class for SendbackHistoryController
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 15-07-2025
 * @last modified by  : Deepesh Bansal
**/
@isTest
public class SendbackHistoryControllerTest {
    @TestSetup
    static void makeData(){
        List<User> testUsers= new List<User>();
        testUsers.addAll(TestDataFactory.createTestUsers('System Administrator', 1));
        insert testUsers;
        List<PermissionSet> ps = [SELECT Id 
                            FROM PermissionSet 
                            WHERE Name IN ('CPC_Permissions','Admin_Permissions', 'All_Objects_Fields_Read_Access','All_Objects_Fields_Write_Access') ];
        List<PermissionSetAssignment> psAssignmentList =new List<PermissionSetAssignment>();
        for(PermissionSet permissionRec :ps){
            PermissionSetAssignment assignmentRec =new PermissionSetAssignment();
            assignmentRec.AssigneeId =testUsers[0].Id;
            assignmentRec.PermissionSetId =permissionRec.Id;
            psAssignmentList.add(assignmentRec);
        }
        Insert psAssignmentList;
        System.runAs(testUsers[0]) {
            List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
            Insert loans;
        }
    } 

    @IsTest
    public static void createSendbackHistoryPreDo(){

        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
      
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Send back';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Send back';
        update existingApplications;
        
        List<Case> caseList = new List<Case>();
        Case tvrCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.TVR_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId());
        caseList.add(tvrCase);
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Sendback', OwnerId = UserInfo.getUserId());
        caseList.add(predoCase);
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Sendback', OwnerId = UserInfo.getUserId());
        caseList.add(disbursementCase);
        Insert caseList;
        
        String wrapper = '{"tvrVerification":{"tvrSectionWrapperList":[{"sectionName":"Applicant","detailWrapperList":[{"Value":"Janhvi Kapoor","tvrVerified":"Not Verified","Label":"Name","APIName":"Applicant_Full_Name__c"},{"Value":"Maala","tvrVerified":"Not Verified","Label":"Father\'s Name","APIName":"Father_Name__c"},{"Value":"Test ing now, No impact, null, Y.S.R. Dist, 28","tvrVerified":"Not Verified","Label":"Permanent Address"},{"Value":"12/07/2002","tvrVerified":"Not Verified","Label":"Date of Birth","APIName":"Date_of_Birth__c"},{"tvrVerified":"Not Verified","Label":"Alternate Mobile Number","APIName":"Alternate_Mobile_Number__c"}],"applicantId":"APPID-000027929"},{"sectionName":"Asset & Loan Details","detailWrapperList":[{"Value":"MAHINDRA 605 DI TRACTOR","tvrVerified":"Verified","Label":"Vehicle Model","APIName":"Name"},{"Value":"720000.00","tvrVerified":"Verified","Label":"Finance Amount","APIName":"Asset_Finance_Amount__c"},{"Value":"19131.00","tvrVerified":"Verified","Label":"EMI Amount","APIName":"Offer_EMI__c"},{"Value":"15th","tvrVerified":"Verified","Label":"Due Date","APIName":"EMI_Dues_Date__c"},{"Value":"2","tvrVerified":"Verified","Label":"Frequency","APIName":"EMI_Frequency__c"},{"Value":"60","tvrVerified":"Verified","Label":"Loan Tenure (in months)","APIName":"Tenure__c"},{"Value":"60","tvrVerified":"Verified","Label":"Installments (Total Count)","APIName":"Installments__c"},{"Value":"10400.00","tvrVerified":"Verified","Label":"IHM Amount","APIName":"Total_IHM__c"},{"tvrVerified":"Verified","Label":"IHM Amount Breakup","ihmList":[{"Name":"DEALER SUBVENTION","Amount":0},{"Name":"STAMP DUTY CHARGES","Amount":2200},{"Name":"PROCESSING FEE","Amount":7200},{"Name":"VALUATION CHARGES","Amount":0},{"Name":"DOCUMENT CHARGES","Amount":1000},{"Name":"Non PDC Charges","Amount":0},{"Name":"Total Payout Charges","Amount":0}]}]}],"status":"Send Back","cpcName":"Swati CPC User","cpcCode":"Admin","caseTAT":{"TotalInMins":2763,"IdleInMins":6,"ActualInMins":2757}},"preDOVerification":{"status":"Send Back","objectWrapperList":[{"sectionDetails":[{"sectionName":"Margin Amount Details","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["No Send Back"]},{"sectionName":"Cash Flow Details","fieldsList":["No Send Back"]}],"recordId":"MT25070700025584","objectName":"Opportunity"},{"sectionDetails":[{"sectionName":"Documents Verification Details","fieldsList":["No Send Back"]}],"recordId":"b7dce509-5be9-11f0-97cc-ed5faa13e1aa","objectName":"Applicant__c"},{"sectionDetails":[{"sectionName":"Documents Verification Details","fieldsList":["DOGH"],"CPCRemarks":"REQ APPLICANT AND GUARANTOR PHYSICAL CONSENT  DOCS SIGN"}],"recordId":"5fad0799-5b28-11f0-a72a-23799583bc68","objectName":"Applicant__c"}],"cpcName":"Vaishnavi naik","cpcCode":"4000069270","caseTAT":{"TotalInMins":12,"IdleInMins":6,"ActualInMins":6}},"disbursementVerification":{"status":"Send Back","objectWrapperList":[{"sectionDetails":[{"sectionName":"Disbursemnet Details","fieldsList":["Disbursement_To__c"],"CPCRemarks":"Sendback for Disbursment"}],"recordId":"MF25071200014609","objectName":"Opportunity"}],"cpcName":"Swati CPC User","cpcCode":"Admin","caseTAT":{"TotalInMins":2763,"IdleInMins":4,"ActualInMins":2760}}}';

        test.startTest();
        SendBackHistoryController.processSendbackHistory(wrapper, existingApplications.StageName, existingApplications.Id);
        test.stopTest();

        List<Sendback_Comment_History__c> getInsertedSendbackHistoryRecords = [SELECT Id FROM Sendback_Comment_History__c WHERE Loan_Application__c =: existingApplications.Id]; 
        system.assert(getInsertedSendbackHistoryRecords.size() > 0, 'Sendback History record should be inserted');
 
    }
    
    @IsTest
    public static void createSendbackHistoryWithHistory(){

        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
      
        existingApplications.StageName = 'Pre-DO';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Pre_DO_Verification_Task_Status__c = 'Sendback';
        existingApplications.CPC_TVR_Task_Status__c = 'Sendback';
        existingApplications.CPC_Disbursement_Task_Status__c = 'Sendback';
        
        List<Case> caseList = new List<Case>();
        Case tvrCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.TVR_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId());
        caseList.add(tvrCase);
        Case predoCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE, Status = 'Sendback', OwnerId = UserInfo.getUserId());
        caseList.add(predoCase);
        Case disbursementCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Pre-DO', Type = GlobalConstants.DISBURSEMENT_CASE_TYPE, Status = 'Sendback', OwnerId = UserInfo.getUserId());
        caseList.add(disbursementCase);
        Insert caseList;
        
        Sendback_Comment_History__c sendbackHistoryRecord = new Sendback_Comment_History__c();
        sendbackHistoryRecord.Loan_Application__c = existingApplications.Id;
        sendbackHistoryRecord.Case__c = tvrCase?.Id;
        sendbackHistoryRecord.Activity__c = tvrCase?.Type;
        sendbackHistoryRecord.From_Stage__c = tvrCase?.Loan_Application__r.StageName;
        sendbackHistoryRecord.Sendback_Fields__c = 'Testing';
        sendbackHistoryRecord.Sendback_Remark__c = 'Testing Commets';
        sendbackHistoryRecord.OwnerId = tvrCase?.OwnerId != null ? tvrCase?.OwnerId : UserInfo.getUserId() ;
        Insert sendbackHistoryRecord;
        
        String wrapper = '{"tvrVerification":{"tvrSectionWrapperList":[{"sectionName":"Applicant","detailWrapperList":[{"Value":"Janhvi Kapoor","tvrVerified":"Not Verified","Label":"Name","APIName":"Applicant_Full_Name__c"},{"Value":"Maala","tvrVerified":"Not Verified","Label":"Father\'s Name","APIName":"Father_Name__c"},{"Value":"Test ing now, No impact, null, Y.S.R. Dist, 28","tvrVerified":"Not Verified","Label":"Permanent Address"},{"Value":"12/07/2002","tvrVerified":"Not Verified","Label":"Date of Birth","APIName":"Date_of_Birth__c"},{"tvrVerified":"Not Verified","Label":"Alternate Mobile Number","APIName":"Alternate_Mobile_Number__c"}],"applicantId":"APPID-000027929"},{"sectionName":"Asset & Loan Details","detailWrapperList":[{"Value":"MAHINDRA 605 DI TRACTOR","tvrVerified":"Verified","Label":"Vehicle Model","APIName":"Name"},{"Value":"720000.00","tvrVerified":"Verified","Label":"Finance Amount","APIName":"Asset_Finance_Amount__c"},{"Value":"19131.00","tvrVerified":"Verified","Label":"EMI Amount","APIName":"Offer_EMI__c"},{"Value":"15th","tvrVerified":"Verified","Label":"Due Date","APIName":"EMI_Dues_Date__c"},{"Value":"2","tvrVerified":"Verified","Label":"Frequency","APIName":"EMI_Frequency__c"},{"Value":"60","tvrVerified":"Verified","Label":"Loan Tenure (in months)","APIName":"Tenure__c"},{"Value":"60","tvrVerified":"Verified","Label":"Installments (Total Count)","APIName":"Installments__c"},{"Value":"10400.00","tvrVerified":"Verified","Label":"IHM Amount","APIName":"Total_IHM__c"},{"tvrVerified":"Verified","Label":"IHM Amount Breakup","ihmList":[{"Name":"DEALER SUBVENTION","Amount":0},{"Name":"STAMP DUTY CHARGES","Amount":2200},{"Name":"PROCESSING FEE","Amount":7200},{"Name":"VALUATION CHARGES","Amount":0},{"Name":"DOCUMENT CHARGES","Amount":1000},{"Name":"Non PDC Charges","Amount":0},{"Name":"Total Payout Charges","Amount":0}]}]}],"status":"Send Back","cpcName":"Swati CPC User","cpcCode":"Admin","caseTAT":{"TotalInMins":2763,"IdleInMins":6,"ActualInMins":2757}},"preDOVerification":{"status":"Send Back","objectWrapperList":[{"sectionDetails":[{"sectionName":"Margin Amount Details","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["No Send Back"]},{"sectionName":"Cash Flow Details","fieldsList":["No Send Back"]}],"recordId":"MT25070700025584","objectName":"Opportunity"},{"sectionDetails":[{"sectionName":"Documents Verification Details","fieldsList":["No Send Back"]}],"recordId":"b7dce509-5be9-11f0-97cc-ed5faa13e1aa","objectName":"Applicant__c"},{"sectionDetails":[{"sectionName":"Documents Verification Details","fieldsList":["DOGH"],"CPCRemarks":"REQ APPLICANT AND GUARANTOR PHYSICAL CONSENT  DOCS SIGN"}],"recordId":"5fad0799-5b28-11f0-a72a-23799583bc68","objectName":"Applicant__c"}],"cpcName":"Vaishnavi naik","cpcCode":"4000069270","caseTAT":{"TotalInMins":12,"IdleInMins":6,"ActualInMins":6}},"disbursementVerification":{"status":"Send Back","objectWrapperList":[{"sectionDetails":[{"sectionName":"Disbursemnet Details","fieldsList":["Disbursement_To__c"],"CPCRemarks":"Sendback for Disbursment"}],"recordId":"MF25071200014609","objectName":"Opportunity"}],"cpcName":"Swati CPC User","cpcCode":"Admin","caseTAT":{"TotalInMins":2763,"IdleInMins":4,"ActualInMins":2760}}}';

        test.startTest();
        SendBackHistoryController.processSendbackHistory(wrapper, existingApplications.StageName, existingApplications.Id);
        test.stopTest();

        List<Sendback_Comment_History__c> getInsertedSendbackHistoryRecords = [SELECT Id FROM Sendback_Comment_History__c WHERE Loan_Application__c =: existingApplications.Id]; 
        system.assert(getInsertedSendbackHistoryRecords.size() > 1, 'New Sendback History record should be inserted Other than 1 already present');

    }
    
    @IsTest
    public static void createSendbackHistoryPostSanction(){

        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity  WHERE Application_Id__c LIKE 'ApplicationId-122%'];
      
        existingApplications.StageName = 'Post Sanction';
        existingApplications.Sub_Stage__c = 'CPC Verification';
        existingApplications.CPC_Post_Sanction_Task_Status__c = 'Send back';
        existingApplications.CPC_Dedupe_Tasks_Status__c = 'Send back';
        update existingApplications;
        
        List<Case> caseList = new List<Case>();
        Case dedupeCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Post Sanction', Type = GlobalConstants.DEDUPE_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId());
        caseList.add(dedupeCase);
        Case postSanctionCase = New Case(Loan_Application__c = existingApplications.Id, Loan_Application_Stage__c= 'Post Sanction', Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE, Status = 'Assigned', OwnerId = UserInfo.getUserId());
        caseList.add(postSanctionCase);
        Insert caseList;
        
        String wrapper = '{"postSanctionVerification":{"status":"Send Back","objectWrapperList":[{"sectionDetails":[{"sectionName":"Asset Details","fieldsList":["No Send Back"]}],"recordId":"LA-00614843","objectName":"Loan_Asset__c"},{"sectionDetails":[{"sectionName":"Post Sanction Additional Validations","fieldsList":["No Send Back"],"CPCRemarks":"No Send Back"},{"sectionName":"Cash Flow Details","fieldsList":["No Send Back"]},{"sectionName":"Margin Amount Details","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["OHP"],"CPCRemarks":"GUARNTOR POA AND POI TAB ADHAR PROPER MASKING REQ GURANTOR PHYSICAL CONSENT TAB CONSENT FORM REQ"}],"recordId":"MT25070900027695","objectName":"Opportunity"},{"sectionDetails":[{"sectionName":"Sanctioned Conditions Details","fieldsList":["No Send Back"]}],"recordId":"DC-00141815","objectName":"Deviations_Conditions__c"},{"sectionDetails":[{"sectionName":"Banking Details","fieldsList":["No Send Back"]}],"recordId":"aba2ce8b-5ca8-11f0-97cc-49a478ae0ed5","objectName":"Banking_Detail__c"},{"sectionDetails":[{"sectionName":"Personal & Contact Details","fieldsList":["No Send Back"]},{"sectionName":"KYC Details","fieldsList":["No Send Back"]},{"sectionName":"Basic Customer Profile","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["Physical consent","POI","POA"],"CPCRemarks":"GUARNTOR POA AND POI TAB ADHAR PROPER MASKING REQ GURANTOR PHYSICAL CONSENT TAB CONSENT FORM REQ"},{"sectionName":"Address Details","fieldsList":["No Send Back"]}],"recordId":"46d5eb24-5d70-11f0-86c4-510ce5779209","objectName":"Applicant__c"},{"sectionDetails":[{"sectionName":"Priority Sector Lending Detail","fieldsList":["No Send Back"]},{"sectionName":"Personal & Contact Details","fieldsList":["No Send Back"]},{"sectionName":"KYC Details","fieldsList":["No Send Back"]},{"sectionName":"Basic Customer Profile","fieldsList":["No Send Back"]},{"sectionName":"Documents Verification Details","fieldsList":["No Send Back"]},{"sectionName":"Address Details","fieldsList":["No Send Back"]}],"recordId":"aba2ce8b-5ca8-11f0-97cc-49a478ae0ed5","objectName":"Applicant__c"},{"sectionDetails":[{"sectionName":"Income Details","fieldsList":["No Send Back"]},{"sectionName":"Bank Details","fieldsList":["No Send Back"]}],"recordId":"aba2ce8b-5ca8-11f0-97cc-49a478ae0ed5","objectName":"Applicant_Financials__c"}],"cpcName":"KOUMUDI ARAVANDEKAR","cpcCode":"4000071913","caseTAT":{"TotalInMins":18,"IdleInMins":1,"ActualInMins":17}},"dedupeVerification":{"caseTAT":{"IdleInMins":63,"ActualInMins":0,"TotalInMins":0},"objectWrapperList":[{"cpcRemarks":"APPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCH","applicantId":"APPID-01135322","recordId":"e38a2162-57d0-11f0-98cd-c3b4a7293389"},{"cpcRemarks":"APPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCHAPPLICANT NAME,FATHER NAME,PAN NUMBER AND ADDRESS MISMATCH","applicantId":"APPID-01136421","recordId":"61256783-57df-11f0-be8d-7ba914ad2b1c"}],"cpcCode":"4000071249","cpcName":"SAMEER SAHOO","status":"Send Back"}}';

        test.startTest();
        SendBackHistoryController.processSendbackHistory(wrapper, existingApplications.StageName, existingApplications.Id);
        test.stopTest();

        List<Sendback_Comment_History__c> getInsertedSendbackHistoryRecords = [SELECT Id FROM Sendback_Comment_History__c WHERE Loan_Application__c =: existingApplications.Id]; 
        system.assert(getInsertedSendbackHistoryRecords.size() > 0, 'New Sendback History record should be inserted');

    }

    @IsTest
    public static void testGetDetailsFromWrapperFCU_NoExistingHistory(){
        Opportunity loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity LIMIT 1];
        loanRec.FCU_Sampler__c = UserInfo.getUserId();
        loanRec.FCU_Resubmission_Date_Time__c = DateTime.now();
        update loanRec;
        loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity WHERE Id =: loanRec.Id];

        Opportunity loanWrapperDetails = new Opportunity();
        loanWrapperDetails.FCU_Sampler_Remarks__c = 'FCU Sendback - No prior history';

        Test.startTest();
        List<Sendback_Comment_History__c> result = SendBackHistoryController.getDetailsFromWrapperFCU(loanWrapperDetails, loanRec);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should create 1 FCU history record when no prior history exists');
        System.assertEquals('FCU', result[0].Sendback_Type__c, 'Sendback_Type__c should be FCU');
        System.assertEquals('FCU', result[0].Activity__c, 'Activity__c should be FCU');
        System.assertEquals(loanRec.FCU_Resubmission_Date_Time__c, result[0].FCU_Resubmission_Timestamp__c, 'FCU_Resubmission_Timestamp__c should match the loan record');
    }

    @IsTest
    public static void testGetDetailsFromWrapperFCU_ExistingHistoryDifferentTimestamp(){
        Opportunity loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity LIMIT 1];
        loanRec.FCU_Sampler__c = UserInfo.getUserId();
        loanRec.FCU_Resubmission_Date_Time__c = DateTime.now();
        update loanRec;
        loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity WHERE Id =: loanRec.Id];

        Sendback_Comment_History__c existingFCUHistory = new Sendback_Comment_History__c();
        existingFCUHistory.Loan_Application__c = loanRec.Id;
        existingFCUHistory.Sendback_Type__c = 'FCU';
        existingFCUHistory.Activity__c = 'FCU';
        existingFCUHistory.FCU_Resubmission_Timestamp__c = DateTime.now().addDays(-2);
        insert existingFCUHistory;

        Opportunity loanWrapperDetails = new Opportunity();
        loanWrapperDetails.FCU_Sampler_Remarks__c = 'FCU Sendback - timestamp differs from history';

        Test.startTest();
        List<Sendback_Comment_History__c> result = SendBackHistoryController.getDetailsFromWrapperFCU(loanWrapperDetails, loanRec);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should create 1 new FCU history record when timestamp differs from existing history');
        System.assertEquals('FCU', result[0].Sendback_Type__c, 'Sendback_Type__c should be FCU');
        System.assertEquals(loanRec.FCU_Resubmission_Date_Time__c, result[0].FCU_Resubmission_Timestamp__c, 'FCU_Resubmission_Timestamp__c should reflect the latest resubmission');
    }

    @IsTest
    public static void testGetDetailsFromWrapperFCU_ExistingHistorySameTimestamp(){
        Opportunity loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity LIMIT 1];
        loanRec.FCU_Sampler__c = UserInfo.getUserId();
        loanRec.FCU_Resubmission_Date_Time__c = DateTime.now();
        update loanRec;
        loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity WHERE Id =: loanRec.Id];

        Sendback_Comment_History__c existingFCUHistory = new Sendback_Comment_History__c();
        existingFCUHistory.Loan_Application__c = loanRec.Id;
        existingFCUHistory.Sendback_Type__c = 'FCU';
        existingFCUHistory.Activity__c = 'FCU';
        existingFCUHistory.FCU_Resubmission_Timestamp__c = loanRec.FCU_Resubmission_Date_Time__c;
        insert existingFCUHistory;

        Opportunity loanWrapperDetails = new Opportunity();
        loanWrapperDetails.FCU_Sampler_Remarks__c = 'FCU Sendback - same timestamp as history';

        Test.startTest();
        List<Sendback_Comment_History__c> result = SendBackHistoryController.getDetailsFromWrapperFCU(loanWrapperDetails, loanRec);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list when FCU history already exists with the same timestamp');
    }

    @IsTest
    public static void testProcessSendbackHistoryFCU_ViaLoanApplication(){
        Opportunity loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity LIMIT 1];
        loanRec.FCU_Sampler__c = UserInfo.getUserId();
        loanRec.FCU_Resubmission_Date_Time__c = DateTime.now();
        update loanRec;

        String wrapper = '{"loanApplication":{"FCU_Status__c":"FCU Send Back","FCU_Sampler_Remarks__c":"FCU sendback via loanApplication path"}}';

        Test.startTest();
        SendBackHistoryController.processSendbackHistory(wrapper, loanRec.StageName, loanRec.Id);
        Test.stopTest();

        List<Sendback_Comment_History__c> fcuHistoryRecords = [SELECT Id, Sendback_Type__c FROM Sendback_Comment_History__c WHERE Loan_Application__c =: loanRec.Id AND Sendback_Type__c = 'FCU'];
        System.assertEquals(1, fcuHistoryRecords.size(), 'Should insert 1 FCU sendback history record via the loanApplication wrapper path');
    }

    @IsTest
    public static void testProcessSendbackHistoryFCU_ViaApprovalLoanRecWrap(){
        Opportunity loanRec = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity LIMIT 1];
        loanRec.FCU_Sampler__c = UserInfo.getUserId();
        loanRec.FCU_Resubmission_Date_Time__c = DateTime.now();
        update loanRec;

        String wrapper = '{"approval":{"Loan__r":{"FCU_Status__c":"FCU Send Back","FCU_Sampler_Remarks__c":"FCU sendback via approval loanRecWrap path"}}}';

        Test.startTest();
        SendBackHistoryController.processSendbackHistory(wrapper, loanRec.StageName, loanRec.Id);
        Test.stopTest();

        List<Sendback_Comment_History__c> fcuHistoryRecords = [SELECT Id, Sendback_Type__c FROM Sendback_Comment_History__c WHERE Loan_Application__c =: loanRec.Id AND Sendback_Type__c = 'FCU'];
        System.assertEquals(1, fcuHistoryRecords.size(), 'Should insert 1 FCU sendback history record via the approval.loanRecWrap wrapper path');
    }
}