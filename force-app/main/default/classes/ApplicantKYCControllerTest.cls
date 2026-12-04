/**
* @author Gutha Yashwanth
* @date 23/10/2024
* @description Test class for ApplicantKYCController
*/
@IsTest
public class ApplicantKYCControllerTest {

    private static final String TEST_APP_ID_LIKE = 'ApplicationId-122%';
	/*******************************************************************************************************
    * @description Test Data Setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Opportunity> applicationList = TestDataFactory.createLoanApplication(1);
        Insert applicationList;
        
        List<Applicant__c> applicantList = TestDataFactory.createLoanApplicant(2,applicationList[0].Id);
        applicantList[0].Loan__c = applicationList[0].Id;
		applicantList[0].Name = 'APPID-251';
        Insert applicantList;
        
        List<Applicant__c> applicant = [SELECT Id,Applicant_Id__c,Name From Applicant__c WHERE Loan__c =: applicationList[0].Id Limit 2];
        
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheck(1, null);
        lstContentVersion[0].Title = 'KYC Data for Opportunity '+applicationList[0].Application_Id__c;
        string resp = '{"applicationId": "'+applicationList[0].Application_Id__c+'","data": [{"applicantId": "'+ applicant[0].Applicant_Id__c+'","ckycResponse": {"response": {"req_status": "success","kyc_status": "online","kyc_mode": "digilocker","kyc_remarks": "","mobile_number": "7381262362","applicationId": "112233443322","customer_id": null,"pan": "","entity_type": "appl","kyc_data": {"ckyc_details": null,"aadhaar_xml": null,"digilocker": {"name": "DINESH KUMAR DALAI","gender": "M","dob": "1995-01-29","combined_address": "BADASALI BURUPADA Burupada Ganjam 761146 Odisha India","house_number": null,"street": "BADASALI","landmark": "BURUPADA","subdistrict": null,"district": "Ganjam","vtc_name": "Burupada","location": null,"post_office": "761146","state": "Odisha","country": "India","pincode": "761146","aadhar_no": "xxxxxxxx0907","digiDocs": [{"doc_type": "digilocker_photo","dms_doc_id": "7257324"},{"doc_type": "digilocker_pdf","dms_doc_id": "7257325"}]}}}}}]}';
        lstContentVersion[0].VersionData = Blob.valueOf(resp);
        insert lstContentVersion;
        
        // First get the content document Id from ContentVersion
        Id contDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:lstContentVersion[0].Id].ContentDocumentId;
        
        //Create ContentDocumentLink
        ContentDocumentLink cDe = new ContentDocumentLink();
        cDe.ContentDocumentId = contDocId;
        cDe.LinkedEntityId = applicationList[0].Id; 
        cDe.ShareType = 'I';
        cDe.Visibility = 'AllUsers';
        insert cDe;
    }
    /********************************************************
    * @description To test GetApplicantKYCDetails
    */
    @isTest
    static void testGetApplicantKYCDetails(){
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Name From Applicant__c Where Loan__r.Application_Id__c like: TEST_APP_ID_LIKE Limit 2];
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity  Where Application_Id__c like: TEST_APP_ID_LIKE Limit 1];
        Test.startTest();
        List<ApplicantKYCController.Response> lst = ApplicantKYCController.getKYCDetails(applicantList[0].Id);
        Test.stopTest();
        System.assert(lst.size() != 0);
    }
}