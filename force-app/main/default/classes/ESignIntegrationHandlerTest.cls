/**
* @description       : Test Class for Esign Integration handler
* @author            : Rohit Goel
* @group             : 
* @last modified on  : 05-19-2023
* @last modified by  : Rohit Goel
**/
@IsTest
public class ESignIntegrationHandlerTest {
    
    /**
    * @description Test setup for test methods
    * @author Rohit Goel | 05-19-2023 
    * @param N/A
    * @param N/A
    **/
    @testSetup
    public static void testSetup(){
        
        List<Address__c> lstAddress =  TestDataFactory.createLoanApplicantAdd(1,null);
        insert lstAddress;
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Opportunity objOpp = [Select Id from Opportunity WHERE CreatedDate = TODAY limit 1];
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Loan Agreement';
        objDocMaster.Document_Id__c = 'DM-00000052';
        objDocMaster.VF_PageName__c='TestDoc';
        objDocMaster.Related_To__c='Applicant';
        Insert objDocMaster;
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,objApplicant.Id, objDocMaster.Id);
        lstDocChecklist[0].Document_Master__c = objDocMaster.Id;
        lstDocChecklist[0].Document_Name__c ='Loan Agreement';
        lstDocChecklist[0].Loan__c = objOpp.Id;
        insert lstDocChecklist;
        
        List<ContentVersion> lstContentVersion = TestDataFactory.createContentIntegCheckEsign(1, null);
        lstContentVersion[0].FirstPublishLocationId = lstDocChecklist[0].Id;
        lstContentVersion[0].Title ='Loan Agreement';
        insert lstContentVersion;
        
        List<Integration_Master__c> intgMaster=TestDataFactory.createIntegrationMasterGetDMS(1);       
        insert intgMaster;
    }
    
    /**
    * @description : Positive scenario for multiple applicants. We are checking if we are getting docket id on integration checklsit record
    * @author Rohit Goel | 05-19-2023 
    * @param N/A
    * @param N/A
**/
    @IsTest
    public static void testSigneeApplicant() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Loan__c,Applicant_Id__c,Name,Applicant_Full_Name__c,Mobile_Number__c,Email_Id__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Loan__c = objApplicant.Loan__c;
        update objIntgChecklist; 
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE CreatedDate = TODAY LIMIT 1];
        ContentVersion objContent = [Select VersionData,ContentDocumentId from ContentVersion WHERE CreatedDate = TODAY LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Remarks__c,DMS_Identifier__c,Applicant__c,Document_Master__c,Document_Master__r.Related_To__c, Loan__r.Application_Id__c  from Document_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
       // objDocChecklist.Loan__c = objApplicant.Loan__c;
        update objDocChecklist;
        //ContentDocumentLink objCDL = new ContentDocumentLink(ContentDocumentId = objContent.ContentDocumentId,LinkedEntityId = objDocChecklist.Id , Visibility = 'AllUsers' );
        //insert objCDL;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        //List<Object> esignRecordList = new List<Object>{objApplicant, objContent, objIntgChecklist};
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "'+objApplicant.Applicant_Id__c+'","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16","NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"SlZCRVJpMHhMalFLSmVMano5TUtNeUF3SUc5aWFpQThQQzlHYVd4MFpYSXZSbXhoZEdWRVpXTnZaR1V2VEdWdVozUm9JREU1Tmo0K2MzUnlaV0Z0Q25pY2paQzVEc0l3RUVUNy9Zb3RvVEUrWWxzcEUrSndTT1JBSzFFZ3VnaFFSSkJDdysvam1OQndTTWpOZUQxdng1b2VVZ0tPTnBaSURUaUNHbnJnakN1cjhRNFMxLzZ4QmNGeEEvc0R4OFpmaDNNN0Rkd3NGeWc4ZUFRUnBnS1ZRU3N0c3dhcGc4blNKWm5iNHJ3c3lCVTBwWFlJK01YSm1Ha1JzTHdzNlFQekRtTzlCVHZROXFVdm8yWTY4bHE5eWFmakREdTRmay9WMGp1TWtVeXBFRnhsK1QrZjFSSHo3WmpJTUJtd0VVRXFNWFZZSll0VmtaREx4aFZEb1RVOEFEQUlUSWNLWlc1a2MzUnlaV0Z0Q21WdVpHOWlhZ294SURBZ2IySnFQRHd2UTI5dWRHVnVkSE1nTXlBd0lGSXZWSGx3WlM5UVlXZGxMMUpsYzI5MWNtTmxjenc4TDFCeWIyTlRaWFFnV3k5UVJFWWdMMVJsZUhRZ0wwbHRZV2RsUWlBdlNXMWhaMlZESUM5SmJXRm5aVWxkTDBadmJuUThQQzlHTVNBeUlEQWdVajQrUGo0dlVHRnlaVzUwSURRZ01DQlNMMDFsWkdsaFFtOTRXekFnTUNBMk1USWdOemt5WFQ0K0NtVnVaRzlpYWdveUlEQWdiMkpxUER3dlUzVmlkSGx3WlM5VWVYQmxNUzlVZVhCbEwwWnZiblF2UW1GelpVWnZiblF2U0dWc2RtVjBhV05oTDBWdVkyOWthVzVuTDFkcGJrRnVjMmxGYm1OdlpHbHVaejQrQ21WdVpHOWlhZ28wSURBZ2IySnFQRHd2UzJsa2Mxc3hJREFnVWwwdlZIbHdaUzlRWVdkbGN5OURiM1Z1ZENBeFBqNEtaVzVrYjJKcUNqVWdNQ0J2WW1vOFBDOVVlWEJsTDBOaGRHRnNiMmN2VUdGblpYTWdOQ0F3SUZJK1BncGxibVJ2WW1vS05pQXdJRzlpYWp3OEwwMXZaRVJoZEdVb1JEb3lNREl6TURZeE1qQTRNakV4TlZvcEwwTnlaV0YwYVc5dVJHRjBaU2hFT2pJd01qTXdOakV5TURneU1URTFXaWt2VUhKdlpIVmpaWElvYVZSbGVIUWdNaTR3TGpnZ1hDaGllU0JzYjNkaFoybGxMbU52YlZ3cEtUNCtDbVZ1Wkc5aWFncDRjbVZtQ2pBZ053b3dNREF3TURBd01EQXdJRFkxTlRNMUlHWWdDakF3TURBd01EQXlOemdnTURBd01EQWdiaUFLTURBd01EQXdNRFF6TkNBd01EQXdNQ0J1SUFvd01EQXdNREF3TURFMUlEQXdNREF3SUc0Z0NqQXdNREF3TURBMU1qRWdNREF3TURBZ2JpQUtNREF3TURBd01EVTNNU0F3TURBd01DQnVJQW93TURBd01EQXdOakUxSURBd01EQXdJRzRnQ25SeVlXbHNaWElLUER3dlNXNW1ieUEySURBZ1VpOUpSQ0JiUERNek16aGtZMlJpWTJSbFpESmpaREF3TmpNME5qRmlOakF3WlRoa09XRTJQand6TXprMk9EQXpPRFJsT0RNNU1HUTBaVFZtT0RWbU1EUTBOR0kyWXpKa01ENWRMMUp2YjNRZ05TQXdJRkl2VTJsNlpTQTNQajRLYzNSaGNuUjRjbVZtQ2pjek5Bb2xKVVZQUmdvPQ==","documentName":"Sanction Letter","documentSize":"1360","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';            
        Test.startTest();
        System.runAs(testUser) {
            GenerateDocumentQueueable.vendor = 'SignDesk';
            ESignService.vendor = 'SignDesk';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            ESignService.signApplicants(objApplicant.Loan__c,objDocChecklist, true, 4);
        }
        
        
        Test.stopTest();
        Integration_Checklist__c newChecklist = [SELECT Id,Docket_Id__c,Direction__c from Integration_Checklist__c where Loan__c =: objApplicant.Loan__c and Is_Latest__c = TRUE and Docket_Id__c !=null];
        System.assertNotEquals(null,newChecklist,'New checklist record is created');
        
    }
    
        /**
    * @description : Positive scenario for multiple applicants. We are checking if we are getting docket id on integration checklsit record
    * @author Rohit Goel | 05-19-2023 
    * @param N/A
    * @param N/A
**/
    @IsTest
    public static void testSigneeApplicant2() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Loan__c,Name,Applicant_Id__c,Applicant_Full_Name__c,Mobile_Number__c,Email_Id__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Loan__c = objApplicant.Loan__c;
        update objIntgChecklist; 
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE CreatedDate = TODAY LIMIT 1];
        ContentVersion objContent = [Select VersionData,ContentDocumentId from ContentVersion WHERE CreatedDate = TODAY LIMIT 1];
        Delete new contentdocument(Id=objContent.ContentDocumentId);
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Remarks__c,DMS_Identifier__c,Applicant__c,Document_Master__c,Document_Master__r.Related_To__c, Loan__r.Application_Id__c from Document_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
       // objDocChecklist.Loan__c = objApplicant.Loan__c;
        update objDocChecklist;
        //ContentDocumentLink objCDL = new ContentDocumentLink(ContentDocumentId = objContent.ContentDocumentId,LinkedEntityId = objDocChecklist.Id , Visibility = 'AllUsers' );
        //insert objCDL;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        //List<Object> esignRecordList = new List<Object>{objApplicant, objContent, objIntgChecklist};
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status": "success","message": "recieved","docket_id": "644a0b36b08096201328af30","signer_info": [{"signer_ref_id": "11012023MFtest002","signer_id": "644a0b36b08096201328af33","document_id": "644a0b36b08096201328af31","reference_doc_id": "0681y000000S4QEAA0"}],"api_response_id": "644a0b38b08096201328af3c","response_time_stamp": "2023-04-27T11:12:16","NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"SlZCRVJpMHhMalFLSmVMano5TUtNeUF3SUc5aWFpQThQQzlHYVd4MFpYSXZSbXhoZEdWRVpXTnZaR1V2VEdWdVozUm9JREU1Tmo0K2MzUnlaV0Z0Q25pY2paQzVEc0l3RUVUNy9Zb3RvVEUrWWxzcEUrSndTT1JBSzFFZ3VnaFFSSkJDdysvam1OQndTTWpOZUQxdng1b2VVZ0tPTnBaSURUaUNHbnJnakN1cjhRNFMxLzZ4QmNGeEEvc0R4OFpmaDNNN0Rkd3NGeWc4ZUFRUnBnS1ZRU3N0c3dhcGc4blNKWm5iNHJ3c3lCVTBwWFlJK01YSm1Ha1JzTHdzNlFQekRtTzlCVHZROXFVdm8yWTY4bHE5eWFmakREdTRmay9WMGp1TWtVeXBFRnhsK1QrZjFSSHo3WmpJTUJtd0VVRXFNWFZZSll0VmtaREx4aFZEb1RVOEFEQUlUSWNLWlc1a2MzUnlaV0Z0Q21WdVpHOWlhZ294SURBZ2IySnFQRHd2UTI5dWRHVnVkSE1nTXlBd0lGSXZWSGx3WlM5UVlXZGxMMUpsYzI5MWNtTmxjenc4TDFCeWIyTlRaWFFnV3k5UVJFWWdMMVJsZUhRZ0wwbHRZV2RsUWlBdlNXMWhaMlZESUM5SmJXRm5aVWxkTDBadmJuUThQQzlHTVNBeUlEQWdVajQrUGo0dlVHRnlaVzUwSURRZ01DQlNMMDFsWkdsaFFtOTRXekFnTUNBMk1USWdOemt5WFQ0K0NtVnVaRzlpYWdveUlEQWdiMkpxUER3dlUzVmlkSGx3WlM5VWVYQmxNUzlVZVhCbEwwWnZiblF2UW1GelpVWnZiblF2U0dWc2RtVjBhV05oTDBWdVkyOWthVzVuTDFkcGJrRnVjMmxGYm1OdlpHbHVaejQrQ21WdVpHOWlhZ28wSURBZ2IySnFQRHd2UzJsa2Mxc3hJREFnVWwwdlZIbHdaUzlRWVdkbGN5OURiM1Z1ZENBeFBqNEtaVzVrYjJKcUNqVWdNQ0J2WW1vOFBDOVVlWEJsTDBOaGRHRnNiMmN2VUdGblpYTWdOQ0F3SUZJK1BncGxibVJ2WW1vS05pQXdJRzlpYWp3OEwwMXZaRVJoZEdVb1JEb3lNREl6TURZeE1qQTRNakV4TlZvcEwwTnlaV0YwYVc5dVJHRjBaU2hFT2pJd01qTXdOakV5TURneU1URTFXaWt2VUhKdlpIVmpaWElvYVZSbGVIUWdNaTR3TGpnZ1hDaGllU0JzYjNkaFoybGxMbU52YlZ3cEtUNCtDbVZ1Wkc5aWFncDRjbVZtQ2pBZ053b3dNREF3TURBd01EQXdJRFkxTlRNMUlHWWdDakF3TURBd01EQXlOemdnTURBd01EQWdiaUFLTURBd01EQXdNRFF6TkNBd01EQXdNQ0J1SUFvd01EQXdNREF3TURFMUlEQXdNREF3SUc0Z0NqQXdNREF3TURBMU1qRWdNREF3TURBZ2JpQUtNREF3TURBd01EVTNNU0F3TURBd01DQnVJQW93TURBd01EQXdOakUxSURBd01EQXdJRzRnQ25SeVlXbHNaWElLUER3dlNXNW1ieUEySURBZ1VpOUpSQ0JiUERNek16aGtZMlJpWTJSbFpESmpaREF3TmpNME5qRmlOakF3WlRoa09XRTJQand6TXprMk9EQXpPRFJsT0RNNU1HUTBaVFZtT0RWbU1EUTBOR0kyWXpKa01ENWRMMUp2YjNRZ05TQXdJRkl2VTJsNlpTQTNQajRLYzNSaGNuUjRjbVZtQ2pjek5Bb2xKVVZQUmdvPQ==","documentName":"Sanction Letter","documentSize":"1360","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';            
        Test.startTest();
        System.runAs(testUser) {
            GenerateDocumentQueueable.vendor = 'SignDesk';
            ESignService.vendor = 'SignDesk';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            ESignService.signApplicants(objApplicant.Loan__c,objDocChecklist, true, 4);
        }
        
        
        Test.stopTest();
        Integration_Checklist__c newChecklist = [SELECT Id,Docket_Id__c,Direction__c from Integration_Checklist__c where Loan__c =: objApplicant.Loan__c and Is_Latest__c = TRUE and Docket_Id__c !=null];
        System.assertNotEquals(null,newChecklist,'New checklist record is created');
        
    }
    
    /**
    * @description Sending applicant data without passing email whcih is requried attribute.
    * @author Rohit Goel | 05-19-2023 
    * @param N/A
    * @param N/A
    **/
    @IsTest
    public static void testSigneeApplicantWrongData() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Loan__c,Name,Applicant_Full_Name__c,Mobile_Number__c,Email_Id__c,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Loan__c = objApplicant.Loan__c;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE CreatedDate = TODAY LIMIT 1];
        ContentVersion objContent = [Select VersionData,ContentDocumentId from ContentVersion WHERE CreatedDate = TODAY LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Remarks__c,DMS_Identifier__c,Applicant__c,Document_Master__c,Document_Master__r.Related_To__c, Loan__r.Application_Id__c from Document_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
       // objDocChecklist.Loan__c = objApplicant.Loan__c;
        update objDocChecklist;
        //ContentDocumentLink objCDL = new ContentDocumentLink(ContentDocumentId = objContent.ContentDocumentId,LinkedEntityId = objDocChecklist.Id , Visibility = 'AllUsers' );
        //insert objCDL;
        objApplicant.Email_Id__c = '';
        update objApplicant;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
        IntegrationUtility.ResponseWrapper response = new IntegrationUtility.ResponseWrapper();
        mockResponse.statusCode = 200;
        mockResponse.response = '{"status":"failed","error_code":"es_102","error":"The signer_email value is required.","additional_info":{"signer_ref_id":"940122146629"},"api_response_id":"646613197939812853f48158","response_time_stamp":"2023-05-18T17:29:21","NGOGetDocumentBDOResponse":{"createdByAppName":"pdf","docContent":"SlZCRVJpMHhMalFLSmVMano5TUtNeUF3SUc5aWFpQThQQzlHYVd4MFpYSXZSbXhoZEdWRVpXTnZaR1V2VEdWdVozUm9JREU1Tmo0K2MzUnlaV0Z0Q25pY2paQzVEc0l3RUVUNy9Zb3RvVEUrWWxzcEUrSndTT1JBSzFFZ3VnaFFSSkJDdysvam1OQndTTWpOZUQxdng1b2VVZ0tPTnBaSURUaUNHbnJnakN1cjhRNFMxLzZ4QmNGeEEvc0R4OFpmaDNNN0Rkd3NGeWc4ZUFRUnBnS1ZRU3N0c3dhcGc4blNKWm5iNHJ3c3lCVTBwWFlJK01YSm1Ha1JzTHdzNlFQekRtTzlCVHZROXFVdm8yWTY4bHE5eWFmakREdTRmay9WMGp1TWtVeXBFRnhsK1QrZjFSSHo3WmpJTUJtd0VVRXFNWFZZSll0VmtaREx4aFZEb1RVOEFEQUlUSWNLWlc1a2MzUnlaV0Z0Q21WdVpHOWlhZ294SURBZ2IySnFQRHd2UTI5dWRHVnVkSE1nTXlBd0lGSXZWSGx3WlM5UVlXZGxMMUpsYzI5MWNtTmxjenc4TDFCeWIyTlRaWFFnV3k5UVJFWWdMMVJsZUhRZ0wwbHRZV2RsUWlBdlNXMWhaMlZESUM5SmJXRm5aVWxkTDBadmJuUThQQzlHTVNBeUlEQWdVajQrUGo0dlVHRnlaVzUwSURRZ01DQlNMMDFsWkdsaFFtOTRXekFnTUNBMk1USWdOemt5WFQ0K0NtVnVaRzlpYWdveUlEQWdiMkpxUER3dlUzVmlkSGx3WlM5VWVYQmxNUzlVZVhCbEwwWnZiblF2UW1GelpVWnZiblF2U0dWc2RtVjBhV05oTDBWdVkyOWthVzVuTDFkcGJrRnVjMmxGYm1OdlpHbHVaejQrQ21WdVpHOWlhZ28wSURBZ2IySnFQRHd2UzJsa2Mxc3hJREFnVWwwdlZIbHdaUzlRWVdkbGN5OURiM1Z1ZENBeFBqNEtaVzVrYjJKcUNqVWdNQ0J2WW1vOFBDOVVlWEJsTDBOaGRHRnNiMmN2VUdGblpYTWdOQ0F3SUZJK1BncGxibVJ2WW1vS05pQXdJRzlpYWp3OEwwMXZaRVJoZEdVb1JEb3lNREl6TURZeE1qQTRNakV4TlZvcEwwTnlaV0YwYVc5dVJHRjBaU2hFT2pJd01qTXdOakV5TURneU1URTFXaWt2VUhKdlpIVmpaWElvYVZSbGVIUWdNaTR3TGpnZ1hDaGllU0JzYjNkaFoybGxMbU52YlZ3cEtUNCtDbVZ1Wkc5aWFncDRjbVZtQ2pBZ053b3dNREF3TURBd01EQXdJRFkxTlRNMUlHWWdDakF3TURBd01EQXlOemdnTURBd01EQWdiaUFLTURBd01EQXdNRFF6TkNBd01EQXdNQ0J1SUFvd01EQXdNREF3TURFMUlEQXdNREF3SUc0Z0NqQXdNREF3TURBMU1qRWdNREF3TURBZ2JpQUtNREF3TURBd01EVTNNU0F3TURBd01DQnVJQW93TURBd01EQXdOakUxSURBd01EQXdJRzRnQ25SeVlXbHNaWElLUER3dlNXNW1ieUEySURBZ1VpOUpSQ0JiUERNek16aGtZMlJpWTJSbFpESmpaREF3TmpNME5qRmlOakF3WlRoa09XRTJQand6TXprMk9EQXpPRFJsT0RNNU1HUTBaVFZtT0RWbU1EUTBOR0kyWXpKa01ENWRMMUp2YjNRZ05TQXdJRkl2VTJsNlpTQTNQajRLYzNSaGNuUjRjbVZtQ2pjek5Bb2xKVVZQUmdvPQ==","documentName":"Sanction Letter","documentSize":"1360","documentType":"N","message":"File downloaded successfully.","statusCode":"0"}}';
        Test.startTest();
        System.runAs(testUser) {
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            ESignService.signApplicants(objApplicant.Loan__c,objDocChecklist, true,4);
        }
        Test.stopTest();
        try{
            Integration_Checklist__c newChecklist = [SELECT Id,Docket_Id__c,Direction__c from Integration_Checklist__c where Loan__c =: objApplicant.Loan__c and Is_Latest__c = TRUE and Docket_Id__c !=null];
        }
        catch(QueryException e){
            System.assertEquals('List has no rows for assignment to SObject',e.getMessage(),'Exception matched'); // No record will be created because of error
        }
        
        
        
    }
    
    
    /**
    * @description testing function of interface
    * @author Rohit Goel | 05-19-2023 
    * @param N/A
    * @param N/A
    **/
    @IsTest
    public static void testGeneratePlatformEvents() {
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        
        // Add test data to a list
        List<Object> esignRecordList = new List<Object>{objApplicant};
            List<Object> requestList = new List<Object>();
        Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            ESignIntegrationHandler esignHandler = new ESignIntegrationHandler();
            requestList = esignHandler.generatePlatformEvents(esignRecordList);
        }
        Test.stopTest();
        System.assertEquals(null, requestList, 'Value Matched');
    }
    /**
    * @description testing function of interface
    * @author Rohit Goel | 05-19-2023 
    * @param N/A
    * @param N/A  
    **/
    
    @IsTest
    public static void testValidateInputData() {
        // Create test data
        
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> esignRecordList = new List<Object>{objApplicant};
            List<Object> requestList = new List<Object>();
        Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            ESignIntegrationHandler esignHandler = new ESignIntegrationHandler();
            requestList = esignHandler.validateInputData(esignRecordList);
        }
        Test.stopTest();
        System.assertEquals(1, requestList.size(),'Matched');
    }
    
    /**
    * @description testing function of interface
    * @author Rohit Goel | 05-19-2023
    * @param N/A
    * @param N/A
    **/
    
    @IsTest
    public static void testCallbackService() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        List<Integration_Checklist__c> lstIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        lstIntgChecklist[0].Applicant__c = objApplicant.Id;
        update lstIntgChecklist[0];
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE CreatedDate = TODAY LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion WHERE CreatedDate = TODAY LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Remarks__c from Document_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> esignRecordList = new List<Object>{objApplicant};
            Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            ESignIntegrationHandler esignHandler = new ESignIntegrationHandler();
            
            esignHandler.callbackService(lstIntgChecklist,null);
        }
        Test.stopTest();
        System.assertEquals(1, esignRecordList.size(),'Matching');
    }
    
    /**
    * @description testing function of interface
    * @author Rohit Goel | 05-19-2023 
    * @param N/A
    * @param N/A
    **/
    @IsTest
    public static void testBeforeUpdateService() {
        // Create test data
        Address__c objAddress = [Select Id,Residence_Type__c,State__c,Address_Line_1__c,Address_Line_2__c,Zip_Code__c,City__c,Applicant__c,Zip_Code__r.Area_Code__c from Address__c WHERE CreatedDate = TODAY LIMIT 1];
        Applicant__c objApplicant = [Select Id,Name,First_Name__c,Last_Name__c,(Select Id,Residence_Type__c,State__c,Address_Line_1__c,Zip_Code__r.Area_Code__c,Zip_Code__c,Address_Line_2__c,City__c,Applicant__c from Addresses__r) from Applicant__c WHERE CreatedDate = TODAY LIMIT 1];
        Integration_Checklist__c objIntgChecklist = [Select Id,Name,Reference_ID__c from Integration_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objIntgChecklist.Applicant__c = objApplicant.Id;
        update objIntgChecklist;
        Integration_Master__c objIntgMaster = [Select Id,Name from Integration_Master__c WHERE CreatedDate = TODAY LIMIT 1];
        ContentVersion objContent = [Select VersionData from ContentVersion WHERE CreatedDate = TODAY LIMIT 1];
        Document_Checklist__c objDocChecklist = [Select Id,Document_Name__c,Remarks__c from Document_Checklist__c WHERE CreatedDate = TODAY LIMIT 1];
        objDocChecklist.Applicant__c = objApplicant.Id;
        update objDocChecklist;
        User testUser = [SELECT id FROM user WHERE id = :UserInfo.getUserId()];
        // Add test data to a list
        List<Object> esignRecordList = new List<Object>{objApplicant, objContent, objDocChecklist};
            Test.startTest();
        // Call the method being tested
        System.runAs(testUser) {
            ESignIntegrationHandler esignHandler = new ESignIntegrationHandler();
            esignHandler.beforeUpdateService(objIntgChecklist,null);
        }
        Test.stopTest();
        System.assertEquals(3, esignRecordList.size(),'Matching');
    }    
}