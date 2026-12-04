/**
** @author      Snehil Jaiswal  
** @date         29/07/2024
** @description  :  This test class is for ESignStatusCallback
***/
@isTest
private class ESignStatusCallbackTest {

    /**
    * @description Test setup for test methods
    * @author Snehil Jaiswal | 02-08-2024 
    **/
    @testSetup
    public static void testSetup(){ 
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id,Applicant_Id__c, Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Opportunity objOpp = [Select Id from Opportunity WHERE CreatedDate = TODAY limit 1];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Agreement';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        Insert objDocMaster;
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id, objDocMaster.Id);
        lstDocChecklist[0].Document_Master__c = objDocMaster.Id;
        lstDocChecklist[0].Document_Name__c ='Loan Agreement';
        lstDocChecklist[0].Loan__c = objOpp.Id;
        lstDocChecklist[0].Esign_Status__c = GlobalConstants.ESIGN_IN_PROGRESS;
        insert lstDocChecklist;
        
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheckEsign(1, null);
        lstContentVersion[0].FirstPublishLocationId = lstDocChecklist[0].Id;
        lstContentVersion[0].Title ='Loan Agreement';
        insert lstContentVersion;
        
        List<Integration_Master__c> intgMaster=TestDataFactory.createIntegrationMasterGetDMS(2);
        intgMaster[0].Name = GlobalConstants.ESIGN_INTEGRATION_MASTER;
        intgMaster[1].End_Point_Url__c = 'callout:APIGee_Credentials/services/v2/resendInvitation';
        intgMaster[1].Name = GlobalConstants.ESIGN_RESEND_INVITATION_INTEGRATION_MASTER;
        intgMaster[1].Http_Method__c = 'POST';
        intgMaster[1].Is_Mocked_Response__c = true;
        intgMaster[1].Mock_Response__c = '{"status": "Success","error_code": "NA","message": "Resend Invitation sent successfully","reference_id": "xxxx","resendInvitationLink": "xxxx"}';
        insert intgMaster;
        
        List<Integration_Checklist__c> esignChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster[0].Id);
        esignChecklist[0].Response__c = '{"status":"success","message":"recieved","docket_id":"660e8013701b271f06e1be46","signer_info":{"signer_reference_id":"'+objApplicant.Applicant_Id__c+'","document_id":"660e8013701b271f06e1be47","reference_doc_id":"a0J9H000000T7FpUAK","invitation_link":"https://in.staging-signdesk.com/go-digital/esign/digital/495bb7eba18eb8e288dad0f61a730173905cf711e1334e7e855c47655e81098ed8fcea51102c233715e90b7fd246331da5e0b20e51538e752ff8052c224d88cda91180a51b95518bbab02cd1c31fad049f"},"api_response_id":"660e8016701b271f06e1be4d","custom":[{"document_id":"660e8013701b271f06e1be47","appName":"MMFSL-Salesforce-UDAAN-UAT"}],"response_time_stamp":"2024-04-04T15:55:27"}';
        esignChecklist[0].Is_Latest__c = true;
        esignChecklist[0].Loan__c = objOpp.Id;
        esignChecklist[0].Document_Id__c = '660e8013701b271f06e1be47';
        esignChecklist[0].Docket_Id__c = '1234';
        esignChecklist[0].Document_Checklist__c = lstDocChecklist[0].Id;
        insert esignChecklist;
        
        Signer_Status__c signerStatus = new Signer_Status__c ();
        signerStatus.Applicant__c = objApplicant.Id;
        signerStatus.Document_Checklist__c  = lstDocChecklist[0].Id;
        signerStatus.Signer_Id__c = '660e8013701b271f06e1be47-'+objApplicant.Applicant_Id__c;
        insert signerStatus;
    }

    /********************************************************
        * Method Name: testEsignStatusCallback
        * @author  : Snehil Jaiswal
        * @description To test Esign status Callback service
    */
    @isTest
    static void testEsignStatusCallback() {
        Applicant__c objApplicant = [Select Id,Applicant_Id__c, Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esignstatus';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"completed_at":"2-02-2024","status": "success", "file_content": "Sample Request Body","document_id":"660e8013701b271f06e1be47","docket_id" : "1234","signer_info":{"signer_reference_id":"'+objApplicant.Applicant_Id__c+'","signer_id":"660e8013701b271f06e1be4a","document_id":"660e8013701b271f06e1be47","reference_doc_id":"a0J9H000000T7FpUAK"}}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            Test.stopTest();
        }
        
    }
    /********************************************************
        * Method Name: testEsignStatusCallback
        * @author  : Snehil Jaiswal
        * @description To test Esign status Callback service when no signer
    */
    @isTest
    static void testEsignStatusWithoutApplicant() {
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esignstatus';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"completed_at":"2-02-2024","status": "success", "file_content": "Sample Request Body","document_id":"660e8013701b271f06e1be47","docket_id" : "1234","signer_info":{}}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(200, RestContext.response.statuscode,'status code should be 200');
            Test.stopTest();
        }
        
    }
    /********************************************************
        * Method Name: testEsignStatusCallback
        * @author  : Snehil Jaiswal
        * @description To test Esign status Callback service when no document
    */
    @isTest
    static void testEsignStatusWithoutDocument() {
        
        // Create a mock request
        RestRequest request = new RestRequest();
        request.requestURI = '/callback/esignstatus';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{"completed_at":"2-02-2024","status": "success", "file_content": "Sample Request Body","docket_id" : "1234","signer_info":{}}');
        RestContext.request = request;
        // Set the mock request for the RestContext
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            IntegrationCallBackService.doPost();
            
            System.assertEquals(400, RestContext.response.statuscode,'status code should be 400');
            Test.stopTest();
        }
        
    }
    
}