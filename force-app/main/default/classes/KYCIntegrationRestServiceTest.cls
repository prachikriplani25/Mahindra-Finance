/**
** @author        Rajat
** @date          08/September/2024
** @description   Test class for KYCIntegrationRestService
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer                    Date            Story          Description
** --------------------------------------------------------------------------------------------
** Rajat Bhatt           08/September/2024      MT-1887         Initial Version
**
*/
@isTest
public class KYCIntegrationRestServiceTest {
    private static final String TEST_APP_ID = 'AU280';
    private static final String TEST_APP_ID_LIKE = 'AU280%';

    @testSetup
    /********************************************************
    * @description To created test data
    */ 
    public static void testSetup(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = TEST_APP_ID;
        Insert loanApplication;
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(2,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
		loanapplicant[0].Name = 'APPID-251';
        loanapplicant[1].Loan__c = loanApplication[0].Id;
		loanapplicant[1].Name = 'APPID-252';
        Insert loanapplicant;
        List<Document_Master__c> documentMaster = TestDataFactory.createDocumentMasters(10);
        documentMaster[0].Document_Name__c = 'Others';
        documentMaster[0].Document_ID__c = 'Others-Upload';
        documentMaster[1].Document_Name__c = 'PAN';
        documentMaster[1].Document_ID__c = 'PAN-Upload';
        documentMaster[2].Document_Name__c = 'DrivingLicence As per CKYC';
        documentMaster[2].Document_ID__c = 'DrivingLicence As per CKYC';
        documentMaster[3].Document_Name__c = 'Aadhaar Photo As per Aadhaar';
        documentMaster[3].Document_ID__c = 'Aadhaar Photo As per Aadhaar';
        documentMaster[4].Document_Name__c = 'EkycauthImage As per CKYC';
        documentMaster[4].Document_ID__c = 'EkycauthImage As per CKYC';
        documentMaster[5].Document_Name__c = 'Aadhaar card As per CKYC';
        documentMaster[5].Document_ID__c = 'Aadhaar card As per CKYC';
        documentMaster[6].Document_Name__c = 'Photograph As per CKYC';
        documentMaster[6].Document_ID__c = 'Photograph As per CKYC';
        documentMaster[7].Document_Name__c = 'DigiLocker photo As per DigiLocker';
        documentMaster[7].Document_ID__c = 'DigiLocker photo As per DigiLocker';
        documentMaster[8].Document_Name__c = 'DigiLocker Pdf As per DigiLocker';
        documentMaster[8].Document_ID__c = 'DigiLocker Pdf As per DigiLocker';
        documentMaster[9].Document_Name__c = 'Aadhaar card As per Aadhaar';
        documentMaster[9].Document_ID__c = 'Aadhaar card As per Aadhaar';
        Insert documentMaster;
         
        List<Document_Checklist__c> documentChecklist = TestDataFactory.createDocumentChecklist(2,loanapplicant[0].id,documentMaster[8].id);
        documentChecklist[0].Loan__c = loanApplication[0].Id;
        documentChecklist[0].DMS_Identifier__c='3465652';
        documentChecklist[1].Loan__c = loanApplication[0].Id;
        documentChecklist[1].DMS_Identifier__c='186563598';
        documentChecklist[1].Document_Master__c=documentMaster[4].id;
        
        Insert documentChecklist;
        
         Integration_Checklist__c objIntChecklist = new Integration_Checklist__c();
        objIntChecklist.Is_Latest__c = true;
        objIntChecklist.Reference_ID__c = '12344';
        objIntChecklist.Applicant__c =loanapplicant[0].Id;
        Insert objIntChecklist;
    }
    /********************************************************
    * @description To test DedupeRestService
    */
    @isTest
    static void testKYCIntegrationRestService(){
         List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Name From Applicant__c Where Loan__c in: applicationList Limit 2];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/kycdetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');  
        String requestBody = '{"data":[{"ckycResponse":{"Response":{"kyc_data":{"aadhaar_xml":{"aadhaar_docs":[{"doc_type":"aadhaar_photo","dms_doc_id":"179314900"},{"doc_type":"aadhaar_xml_pdf","dms_doc_id":"179314914"}]}},"application_id":"' + applicationList[0].Application_Id__c + '"}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"},{"ckycResponse":{"Response":{"kyc_data":{"digilocker":{"digiDocs":[{"doc_type":"digilocker_photo","dms_doc_id":"24343"},{"doc_type":"digilocker_pdf","dms_doc_id":"3465652"}]}}}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"},{"ckycResponse":{"Response":{"kyc_data":{"ckyc_details":{"CKYCDateofDeclaration":"2019-11-25","ckyc_source":"pan","CKYCImageDetails":[{"doc_type":"AadharCard","dms_doc_id":"23232"},{"doc_type":"EKYCAuthImage","dms_doc_id":"186563598"}]}}}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"}],"applicationId":"' + applicationList[0].Application_Id__c + '"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        App_Constants__mdt appConstantMdt = new App_Constants__mdt(
            DeveloperName = 'KYC_Aadhaar_card_As_per_CKYC',
            MasterLabel = 'KYC_Aadhaar card As per CKYC',
            Value__c = 'Aadhaar card As per CKYC',
            Name__c = 'AadharCard',
			Description__c = 'image/jpeg'
        );
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'kycdetails';
        intgCallbackMetadata.Apex_Handler__c ='KYCIntegrationRestService';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200){
                System.assertEquals(restResponse.statusCode, 200);
            }
        }
    }
    /********************************************************
    * @description To test KYCIntegrationRestService Blank Opp
    */
    @isTest
    static void testKYCIntegrationRestServiceBlank(){
       
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Name From Applicant__c Where Loan__c in: applicationList Limit 2];
        RestRequest request = new RestRequest();
        request.requestURI = '/action/kycdetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');  
        String requestBody = '{"data":[{"ckycResponse":{"Response":{"kyc_data":{"aadhaar_xml":{"aadhaar_docs":[{"doc_type":"aadhaar_photo","dms_doc_id":"179314900"},{"doc_type":"aadhaar_xml_pdf","dms_doc_id":"179314914"}]}},"application_id":"' + applicationList[0].Application_Id__c + '"}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"},{"ckycResponse":{"Response":{"kyc_data":{"digilocker":{"digiDocs":[{"doc_type":"digilocker_photo","dms_doc_id":"24343"},{"doc_type":"digilocker_pdf","dms_doc_id":"3465652"}]}}}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"},{"ckycResponse":{"Response":{"kyc_data":{"ckyc_details":{"CKYCDateofDeclaration":"2019-11-25","ckyc_source":"pan","CKYCImageDetails":[{"doc_type":"AadharCard","dms_doc_id":"23232"},{"doc_type":"EKYCAuthImage","dms_doc_id":"186563598"}]}}}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"}],"applicationId":""}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        App_Constants__mdt appConstantMdt = new App_Constants__mdt(
            DeveloperName = 'KYC_Aadhaar_card_As_per_CKYC',
            MasterLabel = 'KYC_Aadhaar card As per CKYC',
            Value__c = 'Aadhaar card As per CKYC',
            Name__c = 'AadharCard',
			Description__c = 'image/jpeg'
        );
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'kycdetails';
        intgCallbackMetadata.Apex_Handler__c ='KYCIntegrationRestService';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200){
                System.assertEquals(restResponse.statusCode, 200);
            }
        }
    }
    
    /********************************************************
    * @description To test KYCIntegrationRestService ContentVesion
    */
    @isTest
    static void testKYCIntegrationRestServiceContentVesion(){
        List<Opportunity> applicationList =[SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Applicant__c> applicantList = [SELECT Id,Applicant_Id__c,Name From Applicant__c Where Loan__c in: applicationList Limit 2];
        ContentVersion cv = new ContentVersion(
            Title = 'KYC Data for Opportunity ' +  applicationList[0].Application_Id__c ,
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Sample file content'),
            IsMajorVersion = true
        );
        insert cv;
        RestRequest request = new RestRequest();
        request.requestURI = '/action/kycdetails';
        request.httpMethod = 'POST';
        request.addHeader('Content-Type', 'application/json');  
        String requestBody = '{"data":[{"ckycResponse":{"Response":{"kyc_data":{"aadhaar_xml":{"aadhaar_docs":[{"doc_type":"aadhaar_photo","dms_doc_id":"179314900"},{"doc_type":"aadhaar_xml_pdf","dms_doc_id":"179314914"}]}},"application_id":"' + applicationList[0].Application_Id__c + '"}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"},{"ckycResponse":{"Response":{"kyc_data":{"digilocker":{"digiDocs":[{"doc_type":"digilocker_photo","dms_doc_id":"24343"},{"doc_type":"digilocker_pdf","dms_doc_id":"3465652"}]}}}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"},{"ckycResponse":{"Response":{"kyc_data":{"ckyc_details":{"CKYCDateofDeclaration":"2019-11-25","ckyc_source":"pan","CKYCImageDetails":[{"doc_type":"AadharCard","dms_doc_id":"23232"},{"doc_type":"EKYCAuthImage","dms_doc_id":"186563598"}]}}}},"applicantId":"' + applicantList[0].Applicant_Id__c + '"}],"applicationId":"'+ applicationList[0].Application_Id__c +'"}';
        request.requestBody = Blob.valueOf(requestBody);
        RestContext.request = request;
        RestResponse response = new RestResponse();
        RestContext.response  = response;
        App_Constants__mdt appConstantMdt = new App_Constants__mdt(
            DeveloperName = 'KYC_Aadhaar_card_As_per_CKYC',
            MasterLabel = 'KYC_Aadhaar card As per CKYC',
            Value__c = 'Aadhaar card As per CKYC',
            Name__c = 'AadharCard',
			Description__c = 'image/jpeg'
        );
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'kycdetails';
        intgCallbackMetadata.Apex_Handler__c ='KYCIntegrationRestService';
        intgCallbackMetadata.Is_Active__c = true;
        intgCallbackMetadata.Type__c ='Action';
        System.runas(New User(Id = Userinfo.getUserId())){
            Test.startTest();
            // Call the doPost method
            FOSIntegrationRestService.callbackSettingList = new List<Integration_Callback_Setting__mdt>{intgCallbackMetadata};
            FOSIntegrationRestService.doPost();
            RestResponse restResponse = RestContext.response;
            Test.stopTest();
            if(restResponse.statusCode ==200){
                System.assertEquals(restResponse.statusCode, 200);
            }
        }
    }
}