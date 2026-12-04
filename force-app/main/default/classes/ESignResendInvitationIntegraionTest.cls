@IsTest
public class ESignResendInvitationIntegraionTest {
	/**
    * @description Test setup for test methods
    * @author Bhavesh Sharma | 11-04-2024 
    **/
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id,Applicant_Id__c, Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Opportunity objOpp = [Select Id from Opportunity limit 1];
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
        esignChecklist[0].Response__c = '{"status":"success","message":"recieved","docket_id":"660e8013701b271f06e1be46","signer_info":[{"signer_ref_id":"'+objApplicant.Applicant_Id__c+'","signer_id":"660e8013701b271f06e1be4a","document_id":"660e8013701b271f06e1be47","reference_doc_id":"a0J9H000000T7FpUAK","invitation_link":"https://in.staging-signdesk.com/go-digital/esign/digital/495bb7eba18eb8e288dad0f61a730173905cf711e1334e7e855c47655e81098ed8fcea51102c233715e90b7fd246331da5e0b20e51538e752ff8052c224d88cda91180a51b95518bbab02cd1c31fad049f"}],"api_response_id":"660e8016701b271f06e1be4d","custom":[{"document_id":"660e8013701b271f06e1be47","appName":"MMFSL-Salesforce-UDAAN-UAT"}],"response_time_stamp":"2024-04-04T15:55:27"}';
        esignChecklist[0].Is_Latest__c = true;
        esignChecklist[0].Loan__c = objOpp.Id;
        esignChecklist[0].Document_Checklist__c = lstDocChecklist[0].Id;
        insert esignChecklist;
        
        Signer_Status__c signerStatus = new Signer_Status__c ();
        signerStatus.Applicant__c = objApplicant.Id;
        signerStatus.Document_Checklist__c  = lstDocChecklist[0].Id;
        signerStatus.Signer_Id__c = '7673675bmbfmbrgmgr37437482';
        insert signerStatus;
    }
    
    /**
    * @description : Positive scenario for multiple applicants. We are checking if we are getting docket id on integration checklsit record
    * @author Bhavesh Sharma | 11-04-2024 
	**/
    @IsTest
    public static void testSigneeApplicant() {
        // Create test datas
        Applicant__c objApplicant = [Select Id,Loan__c,Name,Applicant_Id__c,Applicant_Full_Name__c,Mobile_Number__c,Email_Id__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Remarks__c,DMS_Identifier__c from Document_Checklist__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
		system.debug(objApplicant.Applicant_Id__c);        
        Test.startTest();
        System.runAs(testUser) {
            List<IntegrationUtility.ResponseWrapper> responses = ESignResendInvitationIntegraionHandler.getEsignResendInvitation(objApplicant.Loan__c,objDocChecklist.Id);
        	System.assert(responses[0].statusCode == 200);
        }
        Test.stopTest();
        
    }
    
    /**
    * @description : Positive scenario for multiple applicants. We are checking if we are getting docket id on integration checklsit record
    * @author Bhavesh Sharma | 11-04-2024 
	**/
    @IsTest
    public static void testSigneeApplicantWithExistingChecklist() {
        // Create test datas
        List<Opportunity> opp = [Select Id From Opportunity];
        List<Integration_Master__c> master = [Select Id From Integration_Master__c Where Name = :GlobalConstants.ESIGN_RESEND_INVITATION_INTEGRATION_MASTER];
        List<Integration_Checklist__c> ic = TestDataFactory.createIntegrationChecklist(1, master[0].Id);
        ic[0].Loan__c = opp[0].Id;
        insert ic;
        Applicant__c objApplicant = [Select Id,Loan__c,Name,Applicant_Full_Name__c,Mobile_Number__c,Email_Id__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Remarks__c,DMS_Identifier__c from Document_Checklist__c LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];   
        
        Test.startTest();
        System.runAs(testUser) {
            List<IntegrationUtility.ResponseWrapper> responses = ESignResendInvitationIntegraionHandler.getEsignResendInvitation(objApplicant.Loan__c,objDocChecklist.Id);
        	System.assert(responses[0].statusCode == 200);
        }
        Test.stopTest();
        
    }
    
}