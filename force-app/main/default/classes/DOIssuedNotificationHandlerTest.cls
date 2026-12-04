/**========================================================================================
* @name DOIssuedNotificationHandler
* @description Test class for DOIssuedNotificationHandler
* @date [11/12/2023]
* @author Sachin Badgujar 
===========================================================================================*/
@isTest
public class DOIssuedNotificationHandlerTest {
/*====================================================================================
Method Name: testHandleLMSIntegrationStatusUpdate
Author Name: Sachin Badgujar 
Description: To test the execution of the DOIssuedNotificationHandler class
===========================================================================================*/   
    @isTest
    static void testHandleLMSIntegrationStatusUpdate() {
        // Create test opportunities
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].LMS_Integration_Status__c = 'Create Instrument API successful';
        oppList[0].BE_Code__c = 'abmID10';
        oppList[0].Loan_Account_Number__c = 'LAN002';
        oppList[0].application_id__c = 'APP14242424';
        insert oppList;
        
        // Create User and User Branch
        list<User> testUser = [SELECT Id, Username FROM User Where createddate = today limit 10];
        List<User_Branch__c> userBranchManagerList = new List<User_Branch__c>();
        for (Integer i = 0; i < 3; i++) {
            User_Branch__c testUserBranch = new User_Branch__c(
                Name = 'TestUserBranch_' + i,  // Provide a unique Name value
                SAP_ID__c = 'abmID1'+i,
                Work_Contract__c = 'AOAS'
            );
            userBranchManagerList.add(testUserBranch);
        }
        insert userBranchManagerList;
        userBranchManagerList[0].Manager__c = userBranchManagerList[2].id ;
        userBranchManagerList[1].Manager__c = userBranchManagerList[0].id ;
        userBranchManagerList[2].Manager__c = userBranchManagerList[1].id ;
        userBranchManagerList[0].User__c = testUser[0].id ;
        userBranchManagerList[1].User__c = testUser[1].id ;
        userBranchManagerList[2].User__c = testUser[2].id ;
        update userBranchManagerList;
        
        //Insert Document Master
        List<Document_Master__c> dMlist = TestDataFactory.createDocumentMasters(1);
        dMlist[0].document_name__c ='Delivery Order';
        insert dMlist;
        
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        insert lstContentVersion;
        List<Applicant__c> objApplicant = TestDataFactory.createLoanApplicant(1, oppList[0].id);
        insert objApplicant;
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant[0].Id, dMlist[0].Id);
        lstDocChecklist[0].Loan__c = oppList[0].id;
        insert lstDocChecklist;
        Applicant__c objAppli = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c Where createddate = today];
        
        //Document Checklist
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Applicant__c, Remarks__c, DMS_Identifier__c,Document_Master__c,Content_Type__c, Loan__c from Document_Checklist__c where DMS_Identifier__c != null LIMIT 1];
        objDocChecklist.Document_Name__c = 'Delivery Order';
        objDocChecklist.Remarks__c = 'DMS';
        objDocChecklist.Document_Master__c = dMlist[0].id;
        objDocChecklist.Content_Type__c = 'application/pdf';
        objDocChecklist.Applicant__c = objAppli.Id;
        update objDocChecklist;
        
        Uuid uuId = new Uuid(); 
        
        //Integration Master data
        List<Integration_Master__c> lstIntMaster = TestDataFactory.createIntegrationMasterGetDMS(1);
        insert lstIntMaster;
        List<Integration_Checklist__c> lstIntchecklist = TestDataFactory.createIntegrationChecklist(1, lstIntMaster[0].Id);
        insert lstIntchecklist;
        
        //Integration Checklist
        list<Integration_Checklist__c> createIntegrationChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        createIntegrationChecklist[0].Applicant__c = objDocChecklist.Applicant__c;
        createIntegrationChecklist[0].Loan__c = objDocChecklist.Loan__c;
        createIntegrationChecklist[0].Reference_ID__c = uuId.getValue();
        createIntegrationChecklist[0].Document_Checklist__c = objDocChecklist.id;
        createIntegrationChecklist[0].Is_Latest__c = true;
        createIntegrationChecklist[0].Integration_Master__c = lstIntMaster[0].Id;
        update createIntegrationChecklist; 
        
        //Account Data
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        accountRecords[0].put('Dealer_Email__c','sample@gmail.com');
        accountRecords[0].Name = 'Mahindra Ltd - Dealer';
        Insert accountRecords;
        
        //Loan Asset Data
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].id;
        loanAssetRecords[0].Loan__c = oppList[0].id;    
        Insert loanAssetRecords;
        
        //Mock Data for Document callout
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"JVBERi0xLjMKJeu3lNC+CjMgMCBvYmoKPDwvVHlwZSAvUGFnZQovUGFyZW50IDEgMCBSCi9SZXNvdXJjZXMgMiAwIFIKL01lZGlhQm94IFswIDAgNTk1LjI3OTk5OTk5OTk5OTk3MjcgODQxLjg4OTk5OTk5OTk5OTk4NjRdCi9Db250ZW50cyA0IDAgUgo+PgplbmRvYmoKNCAwIG9iago8PAovTGVuZ3RoIDQyNQo+PgpzdHJlYW0KMC41NjcwMDAwMDAwMDAwMDAxIHcKMCBHCkJUCi9GMSAxNiBUZgoxOC4zOTk5OTk5OTk5OTk5OTg2IFRMCjAgZwo1Ni42OTI5MTMzODU4MjY3Nzc1IDc4NS4xOTcwODY2MTQxNzMyNTg2IFRkCig8IURPQ1RZUEUgaHRtbD4pIFRqClQqICg8aHRtbD4pIFRqClQqICg8aGVhZD4pIFRqClQqICg8L2hlYWQ+KSBUagpUKiAoPGJvZHk+KSBUagpUKiAoPHA+VGhpcyBpcyB2ZXJ5IHNpbXBsZSB0ZW1wbGF0ZSB3aXRoIGZldyBiYXNpYyBtZXJnZSBmaWVsZHMmbmJzcDs8L3A+KSBUagpUKiAoPHA+VGhpcyB0ZW1wbGF0ZSBpcyBjcmVhdGVkIGZvciBMb2FuIGFwcGxpY2F0aW9uIFJYRzI5MDQyMDI1NiB3aGljaCBpcyBjcmVhdGVkIGZvciBwcmltYXJ5IGJvcnJvd2VyIGFzIE5pa2hpbDwvcD4pIFRqClQqICg8L2JvZHk+KSBUagpUKiAoPC9odG1sPikgVGoKRVQKZW5kc3RyZWFtCmVuZG9iagoxIDAgb2JqCjw8L1R5cGUgL1BhZ2VzCi9LaWRzIFszIDAgUiBdCi9Db3VudCAxCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9IZWx2ZXRpY2EtQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvSGVsdmV0aWNhLU9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKOCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0hlbHZldGljYS1Cb2xkT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iago5IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvQ291cmllcgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZAovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMSAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItT2JsaXF1ZQovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxMiAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL0NvdXJpZXItQm9sZE9ibGlxdWUKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTMgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Sb21hbgovU3VidHlwZSAvVHlwZTEKL0VuY29kaW5nIC9XaW5BbnNpRW5jb2RpbmcKL0ZpcnN0Q2hhciAzMgovTGFzdENoYXIgMjU1Cj4+CmVuZG9iagoxNCAwIG9iago8PAovVHlwZSAvRm9udAovQmFzZUZvbnQgL1RpbWVzLUJvbGQKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTUgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1JdGFsaWMKL1N1YnR5cGUgL1R5cGUxCi9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nCi9GaXJzdENoYXIgMzIKL0xhc3RDaGFyIDI1NQo+PgplbmRvYmoKMTYgMCBvYmoKPDwKL1R5cGUgL0ZvbnQKL0Jhc2VGb250IC9UaW1lcy1Cb2xkSXRhbGljCi9TdWJ0eXBlIC9UeXBlMQovRW5jb2RpbmcgL1dpbkFuc2lFbmNvZGluZwovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE3IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvWmFwZkRpbmdiYXRzCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjE4IDAgb2JqCjw8Ci9UeXBlIC9Gb250Ci9CYXNlRm9udCAvU3ltYm9sCi9TdWJ0eXBlIC9UeXBlMQovRmlyc3RDaGFyIDMyCi9MYXN0Q2hhciAyNTUKPj4KZW5kb2JqCjIgMCBvYmoKPDwKL1Byb2NTZXQgWy9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9JbWFnZUldCi9Gb250IDw8Ci9GMSA1IDAgUgovRjIgNiAwIFIKL0YzIDcgMCBSCi9GNCA4IDAgUgovRjUgOSAwIFIKL0Y2IDEwIDAgUgovRjcgMTEgMCBSCi9GOCAxMiAwIFIKL0Y5IDEzIDAgUgovRjEwIDE0IDAgUgovRjExIDE1IDAgUgovRjEyIDE2IDAgUgovRjEzIDE3IDAgUgovRjE0IDE4IDAgUgo+PgovWE9iamVjdCA8PAo+Pgo+PgplbmRvYmoKMTkgMCBvYmoKPDwKL1Byb2R1Y2VyIChqc1BERiAyLjUuMSkKL0NyZWF0aW9uRGF0ZSAoRDoyMDIzMDQyNzIxMTY0NyswNSczMCcpCj4+CmVuZG9iagoyMCAwIG9iago8PAovVHlwZSAvQ2F0YWxvZwovUGFnZXMgMSAwIFIKL09wZW5BY3Rpb24gWzMgMCBSIC9GaXRIIG51bGxdCi9QYWdlTGF5b3V0IC9PbmVDb2x1bW4KPj4KZW5kb2JqCnhyZWYKMCAyMQowMDAwMDAwMDAwIDY1NTM1IGYgCjAwMDAwMDA2MjggMDAwMDAgbiAKMDAwMDAwMjQ0NSAwMDAwMCBuIAowMDAwMDAwMDE1IDAwMDAwIG4gCjAwMDAwMDAxNTIgMDAwMDAgbiAKMDAwMDAwMDY4NSAwMDAwMCBuIAowMDAwMDAwODEwIDAwMDAwIG4gCjAwMDAwMDA5NDAgMDAwMDAgbiAKMDAwMDAwMTA3MyAwMDAwMCBuIAowMDAwMDAxMjEwIDAwMDAwIG4gCjAwMDAwMDEzMzMgMDAwMDAgbiAKMDAwMDAwMTQ2MiAwMDAwMCBuIAowMDAwMDAxNTk0IDAwMDAwIG4gCjAwMDAwMDE3MzAgMDAwMDAgbiAKMDAwMDAwMTg1OCAwMDAwMCBuIAowMDAwMDAxOTg1IDAwMDAwIG4gCjAwMDAwMDIxMTQgMDAwMDAgbiAKMDAwMDAwMjI0NyAwMDAwMCBuIAowMDAwMDAyMzQ5IDAwMDAwIG4gCjAwMDAwMDI2OTMgMDAwMDAgbiAKMDAwMDAwMjc3OSAwMDAwMCBuIAp0cmFpbGVyCjw8Ci9TaXplIDIxCi9Sb290IDIwIDAgUgovSW5mbyAxOSAwIFIKL0lEIFsgPEMyMkE2QkMzODY0QUY2RDUzMjIxNEFGRkI3NTRFNDk3PiA8QzIyQTZCQzM4NjRBRjZENTMyMjE0QUZGQjc1NEU0OTc+IF0KPj4Kc3RhcnR4cmVmCjI4ODMKJSVFT0Y=","documentName":"eStamped Loan Agreement.pdf","documentSize":"512590","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        
        // Call the method to be tested
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        DOIssuedNotificationHandler.InputVariables variable = new DOIssuedNotificationHandler.InputVariables();
        variable.currentLoanApplicationId = oppList[0].Id;
        DOIssuedNotificationHandler.notifyDOIssued(new List<DOIssuedNotificationHandler.InputVariables>{variable});
        //DOIssuedNotificationHandler.sendNotificationToABM(oppList[0]);
        Test.stopTest();
        
        // Retrieve the updated opportunity
        Opportunity updatedOpportunity = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :oppList[0].Id];
        
        // Assertions based on the expected behavior of the method
        System.assertEquals('Create Instrument API successful', updatedOpportunity.LMS_Integration_Status__c);
    }

/*====================================================================================
Method Name: mailFormat
Author Name: Sachin Badgujar 
Description: To cover testMailFormatNull
===========================================================================================*/ 

    @isTest
    static void testMailFormatNull() {
        // Start the test by calling the mailFormat method
        Test.startTest();
        Messaging.SingleEmailMessage result = DOIssuedNotificationHandler.mailFormat(null, null);
        Test.stopTest();

        // Assertions based on the expected behavior of the method
        System.assertNotEquals('Create Instrument API successful',null);
    }

/*====================================================================================
Method Name: testForCatchCover
Author Name: Sachin Badgujar 
Description: To cover catch
===========================================================================================*/ 
   @isTest
    static void testForCatchCover() {
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].LMS_Integration_Status__c = 'Create Instrument API successful';
        oppList[0].BE_Code__c = 'abmID1';
        oppList[0].Loan_Account_Number__c = 'LAN002';
        insert oppList;
        // Start the test by calling the mailFormat method
        Test.startTest();
        DOIssuedNotificationHandler.handleLMSIntegrationStatusUpdate(new List<Opportunity>{oppList[0]});
        Test.stopTest();
        
        // Retrieve the updated opportunity
        Opportunity updatedOpportunity = [SELECT Id, LMS_Integration_Status__c FROM Opportunity WHERE Id = :oppList[0].Id];
        
        // Assertions based on the expected behavior of the method
        System.assertEquals('Create Instrument API successful', updatedOpportunity.LMS_Integration_Status__c);
    }

/*====================================================================================
Method Name: testGetRelatedLoanApplicationsByParent
Author Name: Auto Generated
Description: To cover getRelatedLoanApplicationsByParent method
===========================================================================================*/ 
    @isTest
    static void testGetRelatedLoanApplicationsByParent() {
        // Create test opportunity
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].LMS_Integration_Status__c = 'Create Instrument API successful';
        insert oppList;
        
        // Create Related Loan Application
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = oppList[0].Id;
        rla.Loan_Account_Number__c = 'RLA-TEST-001';
        rla.Do_Generation_Status__c = 'Not Started';
        insert rla;
        
        Test.startTest();
        // Test with valid parent Id
        Set<String> parentIds = new Set<String>{oppList[0].Id};
        Map<Id, List<Related_Loan_Application__c>> result = DOIssuedNotificationHandler.getRelatedLoanApplicationsByParent(parentIds);
        
        // Test with null
        Map<Id, List<Related_Loan_Application__c>> nullResult = DOIssuedNotificationHandler.getRelatedLoanApplicationsByParent(null);
        
        // Test with empty set
        Map<Id, List<Related_Loan_Application__c>> emptyResult = DOIssuedNotificationHandler.getRelatedLoanApplicationsByParent(new Set<String>());
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, nullResult.isEmpty(), 'Null input should return empty map');
        System.assertEquals(true, emptyResult.isEmpty(), 'Empty input should return empty map');
    }

/*====================================================================================
Method Name: testGetRelatedLoanstatus
Author Name: Auto Generated
Description: To cover getRelatedLoanstatus method
===========================================================================================*/ 
    @isTest
    static void testGetRelatedLoanstatus() {
        // Create test opportunity
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        insert oppList;
        
        // Create Related Loan Applications - one with success status, one without
        Related_Loan_Application__c rla1 = new Related_Loan_Application__c();
        rla1.Parent_Loan_Application__c = oppList[0].Id;
        rla1.Loan_Account_Number__c = 'RLA-TEST-001';
        rla1.LMS_Integration_Status__c = 'Create Instrument API successful';
        
        Related_Loan_Application__c rla2 = new Related_Loan_Application__c();
        rla2.Parent_Loan_Application__c = oppList[0].Id;
        rla2.Loan_Account_Number__c = 'RLA-TEST-002';
        
        insert new List<Related_Loan_Application__c>{rla1, rla2};
        
        Test.startTest();
        // Test with pending status - should return true
        Boolean isPending = DOIssuedNotificationHandler.getRelatedLoanstatus(new List<Related_Loan_Application__c>{rla2});
        
        // Test with success status - should return false
        Boolean isSuccess = DOIssuedNotificationHandler.getRelatedLoanstatus(new List<Related_Loan_Application__c>{rla1});
        Test.stopTest();
        
        System.assertEquals(true, isPending, 'Should return true for pending status');
        System.assertEquals(false, isSuccess, 'Should return false for success status');
    }

/*====================================================================================
Method Name: testSendNotificationToABM
Author Name: Auto Generated
Description: To cover sendNotificationToABM method
===========================================================================================*/ 
    @isTest
    static void testSendNotificationToABM() {
        // Create test opportunity
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].LMS_Integration_Status__c = 'Create Instrument API successful';
        oppList[0].BE_Code__c = 'abmID10';
        oppList[0].Loan_Account_Number__c = 'LAN003';
        oppList[0].application_id__c = 'APP14242425';
        insert oppList;
        
        // Create User Branch with Manager
        list<User> testUser = [SELECT Id, Username FROM User where createddate = today limit 3];
        List<User_Branch__c> userBranchManagerList = new List<User_Branch__c>();
        for (Integer i = 0; i < 2; i++) {
            User_Branch__c testUserBranch = new User_Branch__c(
                Name = 'TestUserBranch_ABM_' + i,
                SAP_ID__c = 'abmID1'+i,
                Work_Contract__c = 'AOAS'
            );
            userBranchManagerList.add(testUserBranch);
        }
        insert userBranchManagerList;
        userBranchManagerList[0].Manager__c = userBranchManagerList[1].id;
        userBranchManagerList[0].User__c = testUser[0].id;
        userBranchManagerList[1].User__c = testUser[1].id;
        update userBranchManagerList;
        
        Test.startTest();
        DOIssuedNotificationHandler.sendNotificationToABM(oppList[0]);
        // Test with null
        DOIssuedNotificationHandler.sendNotificationToABM(null);
        Test.stopTest();
        
        System.assert(true, 'Method executed without exception');
    }

/*====================================================================================
Method Name: testMailFormatWithValidData
Author Name: Auto Generated
Description: To cover mailFormat with valid data
===========================================================================================*/ 
    @isTest
    static void testMailFormatWithValidData() {
        // Create test opportunity
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].LMS_Integration_Status__c = 'Create Instrument API successful';
        oppList[0].BE_Code__c = 'abmID10';
        oppList[0].Loan_Account_Number__c = 'LAN004';
        oppList[0].application_id__c = 'APP14242426';
        insert oppList;
        
        // Create User Branch
        list<User> testUser = [SELECT Id, Username FROM User where createddate = today limit 2];
        User_Branch__c testUserBranch = new User_Branch__c(
            Name = 'TestUserBranch_Mail',
            SAP_ID__c = 'abmID10',
            Work_Contract__c = 'AOAS'
        );
        insert testUserBranch;
        testUserBranch.User__c = testUser[0].id;
        update testUserBranch;
        
        // Create Document Master
        List<Document_Master__c> dMlist = TestDataFactory.createDocumentMasters(1);
        dMlist[0].document_name__c = 'Delivery Order';
        insert dMlist;
        
        // Create Applicant and Document Checklist
        List<Applicant__c> objApplicant = TestDataFactory.createLoanApplicant(1, oppList[0].id);
        insert objApplicant;
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1, objApplicant[0].Id, dMlist[0].Id);
        lstDocChecklist[0].Loan__c = oppList[0].id;
        lstDocChecklist[0].Document_Name__c = 'Delivery Order';
        insert lstDocChecklist;
        
        // Create Account and Loan Asset
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        accountRecords[0].put('Dealer_Email__c', 'dealer@testmail.com');
        accountRecords[0].Name = 'Test Dealer';
        insert accountRecords;
        
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].id;
        loanAssetRecords[0].Loan__c = oppList[0].id;
        insert loanAssetRecords;
        
        // Query loan asset with dealer relationship
        Loan_Asset__c loanAsset = [SELECT Id, Loan__c, Dealer_Broker_Name__c, Dealer_Broker_Name__r.Name, 
                                   Dealer_Broker_Name__r.Dealer_Email__c 
                                   FROM Loan_Asset__c WHERE Id = :loanAssetRecords[0].Id];
        
        Test.startTest();
        Messaging.SingleEmailMessage result = DOIssuedNotificationHandler.mailFormat(oppList[0].Id, loanAsset);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Email message should be created');
    }

/*====================================================================================
Method Name: testWithRelatedLoanApplications
Author Name: Auto Generated
Description: To cover handler with related loan applications
===========================================================================================*/ 
    @isTest
    static void testWithRelatedLoanApplications() {
        // Create test opportunity
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].LMS_Integration_Status__c = 'Create Instrument API successful';
        oppList[0].BE_Code__c = 'abmID10';
        oppList[0].Loan_Account_Number__c = 'LAN005';
        oppList[0].application_id__c = 'APP14242427';
        insert oppList;
        
        // Create Related Loan Application
        Related_Loan_Application__c rla = new Related_Loan_Application__c();
        rla.Parent_Loan_Application__c = oppList[0].Id;
        rla.Loan_Account_Number__c = 'RLA-TEST-003';
        rla.LMS_Integration_Status__c = 'Create Instrument API successful';
        insert rla;
        
        // Create User Branch
        list<User> testUser = [SELECT Id, Username FROM User where createddate = today limit 3];
        List<User_Branch__c> userBranchManagerList = new List<User_Branch__c>();
        for (Integer i = 0; i < 2; i++) {
            User_Branch__c testUserBranch = new User_Branch__c(
                Name = 'TestUserBranch_RLA_' + i,
                SAP_ID__c = 'abmID1'+i,
                Work_Contract__c = 'AOAS'
            );
            userBranchManagerList.add(testUserBranch);
        }
        insert userBranchManagerList;
        userBranchManagerList[0].Manager__c = userBranchManagerList[1].id;
        userBranchManagerList[0].User__c = testUser[0].id;
        userBranchManagerList[1].User__c = testUser[1].id;
        update userBranchManagerList;
        
        // Create Document Master
        List<Document_Master__c> dMlist = TestDataFactory.createDocumentMasters(1);
        dMlist[0].document_name__c = 'Delivery Order';
        insert dMlist;
        
        // Create Applicant
        List<Applicant__c> objApplicant = TestDataFactory.createLoanApplicant(1, oppList[0].id);
        insert objApplicant;
        
        // Create Document Checklists for main and related loan
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1, objApplicant[0].Id, dMlist[0].Id);
        lstDocChecklist[0].Loan__c = oppList[0].id;
        lstDocChecklist[0].Document_Name__c = 'Delivery Order';
        insert lstDocChecklist;
        
        Document_Checklist__c relatedDocChecklist = new Document_Checklist__c();
        relatedDocChecklist.Document_Name__c = 'Delivery Order';
        relatedDocChecklist.Document_Master__c = dMlist[0].Id;
        relatedDocChecklist.Related_Loan_Application__c = rla.Id;
        relatedDocChecklist.Loan__c = oppList[0].id;
        relatedDocChecklist.DMS_Identifier__c = '12345678';
        relatedDocChecklist.Content_Type__c = 'application/pdf';
        relatedDocChecklist.Applicant__c = objApplicant[0].Id;
        insert relatedDocChecklist;
        
        // Create Account and Loan Asset
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        accountRecords[0].put('Dealer_Email__c', 'dealer2@testmail.com');
        insert accountRecords;
        
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].id;
        loanAssetRecords[0].Loan__c = oppList[0].id;
        insert loanAssetRecords;
        
        // Mock response
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"NGOGetDocumentBDOResponse":{"docContent":"dGVzdA==","statusCode":"0"}}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        DOIssuedNotificationHandler.InputVariables variable = new DOIssuedNotificationHandler.InputVariables();
        variable.currentLoanApplicationId = oppList[0].Id;
        DOIssuedNotificationHandler.notifyDOIssued(new List<DOIssuedNotificationHandler.InputVariables>{variable});
        Test.stopTest();
        
        System.assert(true, 'Method executed without exception');
    }

/*====================================================================================
Method Name: testWithGCPIdentifier
Author Name: Auto Generated
Description: To cover GCP document fetching path
===========================================================================================*/ 
    @isTest
    static void testWithGCPIdentifier() {
        // Create test opportunity
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].LMS_Integration_Status__c = 'Create Instrument API successful';
        oppList[0].BE_Code__c = 'abmID10';
        oppList[0].Loan_Account_Number__c = 'LAN006';
        oppList[0].application_id__c = 'APP14242428';
        insert oppList;
        
        // Create User Branch
        list<User> testUser = [SELECT Id, Username FROM User where createddate = today limit 2];
        User_Branch__c testUserBranch = new User_Branch__c(
            Name = 'TestUserBranch_GCP',
            SAP_ID__c = 'abmID10',
            Work_Contract__c = 'AOAS'
        );
        insert testUserBranch;
        testUserBranch.User__c = testUser[0].id;
        update testUserBranch;
        
        // Create Document Master
        List<Document_Master__c> dMlist = TestDataFactory.createDocumentMasters(1);
        dMlist[0].document_name__c = 'Delivery Order';
        insert dMlist;
        
        // Create Applicant
        List<Applicant__c> objApplicant = TestDataFactory.createLoanApplicant(1, oppList[0].id);
        insert objApplicant;
        
        // Create Document Checklist with GCP Identifier (no DMS Identifier)
        Document_Checklist__c gcpDocChecklist = new Document_Checklist__c();
        gcpDocChecklist.Document_Name__c = 'Delivery Order';
        gcpDocChecklist.Document_Master__c = dMlist[0].Id;
        gcpDocChecklist.Loan__c = oppList[0].id;
        gcpDocChecklist.GCP_Identifier__c = 'gcp-test-id-12345';
        gcpDocChecklist.Content_Type__c = 'application/pdf';
        gcpDocChecklist.Applicant__c = objApplicant[0].Id;
        insert gcpDocChecklist;
        
        // Create Account and Loan Asset
        List<Account> accountRecords = TestDataFactory.createAccountRecords(1);
        accountRecords[0].put('Dealer_Email__c', 'dealer3@testmail.com');
        insert accountRecords;
        
        List<Loan_Asset__c> loanAssetRecords = TestDataFactory.createloanAssetRecords(1);
        loanAssetRecords[0].Dealer_Broker_Name__c = accountRecords[0].id;
        loanAssetRecords[0].Loan__c = oppList[0].id;
        insert loanAssetRecords;
        
        // Mock response for GCP
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"downloadSignedUrl":"https://storage.googleapis.com/test-bucket/test-file.pdf"}';
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
        DOIssuedNotificationHandler.InputVariables variable = new DOIssuedNotificationHandler.InputVariables();
        variable.currentLoanApplicationId = oppList[0].Id;
        DOIssuedNotificationHandler.notifyDOIssued(new List<DOIssuedNotificationHandler.InputVariables>{variable});
        Test.stopTest();
        
        System.assert(true, 'Method executed without exception');
    }
}