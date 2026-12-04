@IsTest
public class DocumentHistoryControllerTest {
    @testSetup
    public static void testSetup(){
        
        List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
        lstSysAdminUser[0].SAP_ID__c = String.valueOf(Math.round((Math.random() * (900000) + 100000)));
        lstSysAdminUser[0].IsActive = true;
        insert lstSysAdminUser;
        
        System.runAs(lstSysAdminUser[0]){
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE Loan__r.Application_Id__c LIKE 'ApplicationId-122%'];
        
        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Contract eStamp';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        
        Document_Checklist__c objDocChecklist = new Document_Checklist__c();
        objDocChecklist.Document_Master__c = objDocMaster.Id;
        objDocChecklist.Document_Name__c = 'Loan Contract eStamp';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Active__c = true;
        objDocChecklist.Loan__c = opprt.Id;
        objDocChecklist.Applicant__c = objApplicant.Id;
        objDocChecklist.Stage__c = 'Initiated Document Generation';
        objDocChecklist.Content_Type__c = 'application/pdf';
        Insert objDocChecklist;
        }
    }
    @IsTest
    public static void testDocumentHistoryController() {
        Document_Checklist__c objDocChecklist=[SELECT id FROM Document_Checklist__c where createddate = today];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c FROM Applicant__c Where createddate = today];
        Opportunity opprt = [SELECT Id From Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
        user lstSysAdminUser=[SELECT id FROM User WHERE IsActive=true LIMIT 1];
        Test.startTest();  
        System.runAs( lstSysAdminUser){ 
            Document_Checklist__History mockHistory = new Document_Checklist__History();
            DocumentHistoryController.getDocumentHistory(objDocChecklist.Id);
            DocumentHistoryController.getChangeType(mockHistory);
            DocumentHistoryController.getQueryString(objApplicant.Id);
            DocumentHistoryController.getQueryString(opprt.ID);
        }
        Test.stopTest();
    }
    @IsTest
    public static void testExceptionDocumentHistoryController() {
        List<Account> accRec = TestDataFactory.createAccountRecords(1);
        accRec[0].Type = 'Sampler';
        Insert accRec;
        DocumentHistoryController.getDocumentHistory(accRec[0].ID);
    }
    
    // Helper method to create mock history records
    @IsTest
    public static void testGetChangeType() {
        Document_Checklist__c objDocChecklist=[SELECT id,Name, Document_Name__c,Upload_Source__c,Applicant__r.Id,Applicant__r.Name,Document_Master__r.Document_Name__c,DMS_Identifier__c, OSV__c FROM Document_Checklist__c WHERE Document_Name__c = 'Loan Contract eStamp'];
        Document_Checklist__History mockHistory = new Document_Checklist__History(
            ParentId = objDocChecklist.Id,
            Field = 'Created'
        );
        DocumentHistoryController.getChangeType(mockHistory);
        DocumentHistoryController.getDocumentHistoryDetials(objDocChecklist,mockHistory);
    }
    @IsTest
    public static void testGetChangeTypeCreated() {
        Document_Checklist__History h1 = 
            (Document_Checklist__History)JSON.deserialize(
                '{"Field":"Created","Parent":{"DMS_Identifier__c":"123"}}', 
                Document_Checklist__History.class
            );
        DocumentHistoryController.getChangeType(h1);
    }

    @IsTest
    public static void testGetChangeTypeActiveDeactivated() {
        Document_Checklist__c objDocChecklist = [SELECT Id, Active__c FROM Document_Checklist__c Where createddate = today];
        User lstSysAdminUser = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];

        Test.startTest();
        System.runAs(lstSysAdminUser) {
            objDocChecklist.Active__c = false;
            update objDocChecklist;

            objDocChecklist.Active__c = true;
            update objDocChecklist;
        }
        Test.stopTest();

        List<Document_Checklist__History> historyRecords = [
            SELECT Id, Field, NewValue, OldValue, CreatedDate, ParentId
            FROM Document_Checklist__History
            WHERE ParentId = :objDocChecklist.Id
            AND Field = 'Active__c'
        ];

        for (Document_Checklist__History history : historyRecords) {
            String changeType = DocumentHistoryController.getChangeType(history);
            System.assert(changeType != null, 'Change type should not be null for Active__c field changes');
        }
    }

    /**
    * @description Exercises getDocumentHistory end-to-end on a Document_Checklist__c whose
    * GCP_Identifier__c and Document_Received_Date__c are populated at creation (not via a later
    * update, since field-history rows written by DML are not queryable within the same test
    * transaction in this org). Covers the 'Created' + GCP_Identifier__c branch (including the
    * receivedDateMap.put line, since firstUploadDateTime gets set from the checklist's own
    * Document_Received_Date__c before the 'Created' history row is processed) and the
    * "no prior Document_Received_Date__c history" fallback (firstUploadDateTime == null check).
    */
    @IsTest
    public static void testGetDocumentHistory_CreatedWithGCPAtCreation() {
        Applicant__c objApplicant = [SELECT Id FROM Applicant__c WHERE createddate = today LIMIT 1];
        Opportunity opprt = [SELECT Id FROM Opportunity WHERE Application_Id__c LIKE 'ApplicationId-122%'];
        Document_Master__c objDocMaster = [SELECT Id FROM Document_Master__c WHERE Document_Id__c = 'DM-00000052' LIMIT 1];
        User lstSysAdminUser = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];

        Test.startTest();
        System.runAs(lstSysAdminUser) {
            Document_Checklist__c newChecklist = new Document_Checklist__c();
            newChecklist.Document_Master__c = objDocMaster.Id;
            newChecklist.Document_Name__c = 'Loan Contract eStamp';
            newChecklist.Active__c = true;
            newChecklist.Loan__c = opprt.Id;
            newChecklist.Applicant__c = objApplicant.Id;
            newChecklist.Stage__c = 'Initiated Document Generation';
            newChecklist.Content_Type__c = 'application/pdf';
            newChecklist.GCP_Identifier__c = 'GCP-INITIAL';
            newChecklist.Document_Received_Date__c = System.now();
            insert newChecklist;

            List<DocumentHistoryController.DocumentWrapper> results = DocumentHistoryController.getDocumentHistory(newChecklist.Id);
            System.assertNotEquals(null, results, 'Result list should not be null');
        }
        Test.stopTest();
    }

    /**
    * @description Directly exercises getChangeType's 'Created' + GCP_Identifier__c branch when
    * firstUploadDateTime is already populated, covering the receivedDateMap.put line inside that
    * branch. Uses a directly-constructed history record (JSON.deserialize) rather than real DML,
    * since Document_Checklist__History rows written by DML are not synchronously queryable within
    * the same test transaction.
    */
    @IsTest
    public static void testGetChangeType_CreatedWithGCPAndPriorFirstUpload() {
        DocumentHistoryController.receivedDateMap = new Map<String, String>();
        DocumentHistoryController.firstUploadDateTime = '2023-01-01 10:00:00';

        Document_Checklist__History h = (Document_Checklist__History) JSON.deserialize(
            '{"Field":"Created","Parent":{"GCP_Identifier__c":"GCP-123"}}',
            Document_Checklist__History.class
        );
        String changeType = DocumentHistoryController.getChangeType(h);
        System.assertEquals('First Time Upload', changeType, 'Change type should be First Time Upload');
    }

    /**
    * @description Directly exercises getChangeType's 'Created' + DMS_Identifier__c branch when
    * firstUploadDateTime is already populated, covering the receivedDateMap.put line that is
    * otherwise never reached (existing 'Created'+DMS tests run with firstUploadDateTime still null).
    */
    @IsTest
    public static void testGetChangeType_CreatedWithDMSAndPriorFirstUpload() {
        DocumentHistoryController.receivedDateMap = new Map<String, String>();
        DocumentHistoryController.firstUploadDateTime = '2023-01-01 10:00:00';

        Document_Checklist__History h = (Document_Checklist__History) JSON.deserialize(
            '{"Field":"Created","Parent":{"DMS_Identifier__c":"DMS-123"}}',
            Document_Checklist__History.class
        );
        String changeType = DocumentHistoryController.getChangeType(h);
        System.assertEquals('DMS First Time Upload', changeType, 'Change type should be DMS First Time Upload');
    }

}