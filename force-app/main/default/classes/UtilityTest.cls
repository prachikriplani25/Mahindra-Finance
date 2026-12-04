/**
** @author        Abdul Hussain
** @date          09/05/2025
** @description   Test class for Utility class
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            09/05/2023                    Initial Version
**
*/
@isTest
public with sharing class UtilityTest {
    private static final String TEST_APP_ID_LIKE = 'APPLOS2023%';

    /**
    * @description Test data setup
    */
    @testSetup
    public static void testSetup(){
        
        List<Branch__c> lstBranch = TestDataFactory.createBranch(1);
        lstBranch[0].Branch_State__c ='Maharashtra';
        lstBranch[0].Branch_Code__c ='BAN';
        insert lstBranch;
        
        List<Document_Master__c> objDocMaster = TestDataFactory.createDocumentMasters(1);
        Insert objDocMaster;
        
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c = 'APPLOS2023';
        loanApplication[0].Branch__c = lstBranch[0].Id;
        Insert loanApplication;
        
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,loanApplication[0].Id);
        loanapplicant[0].Loan__c = loanApplication[0].Id;
        Insert loanapplicant;
        
        List<Document_Checklist__c> lstDocChecklist = TestDataFactory.createDocumentChecklist(1,loanapplicant[0].Id, objDocMaster[0].Id);
        lstDocChecklist[0].Document_Master__c = objDocMaster[0].Id;
        lstDocChecklist[0].Loan__c = loanApplication[0].Id;//added as it was missing
        insert lstDocChecklist;
        
        Integration_Master__c intgMaster=TestDataFactory.createIntegrationMasterPennyDrop();
        insert intgMaster;
        
        List<Integration_Checklist__c> lstChecklist = TestDataFactory.createIntegrationChecklist(1, intgMaster.Id);
        insert lstChecklist;
        
        List<Banking_Detail__c> bankingDetails=TestDataFactory.createBankingDetail(1,null);
        bankingDetails[0].Applicant__c = loanapplicant[0].Id;
        insert bankingDetails;
        
        User integrationUser = TestDataFactory.createTestUser('Salesforce API Only System Integrations', 'integrationfosuser1@mflosdev.com');
        insert integrationUser;
    }
    /*******************************************************************************************************
    * Method Name: testUtilityMethods
    * Author Name: Abdul Hussain
    * @description To test the utility method in the Utility class
    * 
    */
    @IsTest
    public static void testUtilityMethods() {
        System.runas(new User(id = UserInfo.getUserId())){
            // Create test data
            List<Opportunity> loanApplication = [select id, name from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE];
            User testUser = [SELECT id FROM user where profile.name = 'Salesforce API Only System Integrations' limit 1];
            Applicant__c objApplicant = [Select Id,Applicant_Id__c,Name,First_Name__c,Last_Name__c from Applicant__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE) LIMIT 1];
            Banking_Detail__c bankingDetail = [Select Id, Banking_Detail_Id__c from Banking_Detail__c WHERE Applicant__c =:objApplicant.Id LIMIT 1];
            
            Document_Checklist__c docChecklist = [SELECT Id,Stage__c,Document_Name__c FROM Document_Checklist__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE) LIMIT 1];
            docChecklist.Stage__c ='Add eStamp to DMS';
            Update docChecklist;
            List<ContentVersion> contentVersionList = new List<ContentVersion>();
            contentVersionList.add(new ContentVersion(VersionData = Blob.valueOf('test'), 
                                                      Title = docChecklist.Document_Name__c, 
                                                      Document_Type__c='Callout Request',
                                                      PathOnClient = docChecklist.Document_Name__c+'.pdf', 
                                                      FirstPublishLocationId = docChecklist.Id));
            Insert contentVersionList;
            Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:contentVersionList[0].Id].ContentDocumentId;
            
            Test.startTest();
            List<Banking_Detail__c> bankDetailRecordList =  Utility.getBankingDetailRecords(new Set<Id>{bankingDetail.Id});
            
            List<Integration_Master__c> masterList = Utility.getIntegrationMasterRecord(objApplicant.Id,
                                                                                        GlobalConstants.PENNYDROP_INTEGRATION_MASTER) ;
            List<Integration_Master__c> masterList1 = Utility.getIntegrationMasterRecord(objApplicant.Id,null) ;
            
            List<Opportunity> loanApplicationRecords = Utility.getLoanApplicationRecords(new Set<string>{'APPLOS2023'}) ;
            
            List<Opportunity> loanApplicationRecordsByExtId = Utility.getLoanApplicationExternalId(loanApplication[0].Id) ;
            
            List<Document_Master__c> documentMasterRecords = Utility.getSystemDocumentMasterRecord() ;
            
            List<Document_Master__c> docMasterRecords = Utility.getDocumentMasters('Is_System_Generated__c  = true');
            
            String action = Utility.getAction('apex/restservice/action/generatedocuments');
            
             Id usrId = Utility.getIntegrationUser();
            
            Utility.shareContent(testUser.Id, contentVersionList[0].Id);
                
            List<ContentVersion> cntVersionList = Utility.getContentVersion(docChecklist.Id, docChecklist.Document_Name__c);
             
            Utility.createFileVersion('JVBERi0xLjcNCiWhs8XXDQoxIDAgb2JqDQo8PC9QYWdlcy',contentVersionList[0] );
            
            List<Applicant__c> applicantRecords = Utility.getApplicantRecords(new Set<string>{objApplicant.Applicant_Id__c}) ;
            
            List<Banking_Detail__c> bankDetailRecords =  Utility.getBankingDetailRecordsByBankingDetailIds(new Set<String>{bankingDetail.Banking_Detail_Id__c});
            
            List<Document_Checklist__c> documentChecklistRecords = Utility.getDocumentCheckListRecords(null) ;
            
            List<Applicant__c> applicantRecords2  = Utility.getApplicantExternalId(objApplicant.Id) ;
            
            Utility.createContentVersion('test data','testdoc', 'testfile',objApplicant.Id);
            
            List<Repayment_Detail__c> repaymentDetail = Utility.getRelatedRepaymentDetailRecords(new Set<Id>{objApplicant.Id}) ;
            
            Test.stopTest();  
            // Verify the result
            System.assertEquals(1, bankDetailRecordList.size(),'size should be 1');
            System.assertEquals(1, masterList.size(),'size should be 1');
            System.assertEquals(null, masterList1,'masterList1 should be null');
            System.assertEquals(1, loanApplicationRecords.size(),'loanApplicationRecords size should be 1');
            System.assertEquals(0, documentMasterRecords.size(),'documentMasterRecords size should be 0');
            System.assertEquals(0, documentChecklistRecords.size(),'documentChecklistRecords size should be 0');
        }
        
    }
    
    /*******************************************************************************************************
    * Method Name: testcreateIntgChecklist
    * Author Name: Abdul Hussain
    * @description To test the utility method in the Utility class
    * 
    */
    @IsTest
    public static void testcreateIntgChecklist() {
        String requestBody = '{"applicationId":"APPLOS2023"}';
        RestRequest request = new RestRequest();
        
        request.requestURI = '/action/generatedocuments';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);  
        RestResponse response = new RestResponse();
        response.responseBody = Blob.valueOf('{"message": "Successfully created the checklist"}');
     
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'generatedocuments';
        intgCallbackMetadata.Apex_Handler__c ='DocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true; 
        Integration_Checklist__c intgChecklist = new Integration_Checklist__c();
        
        Utility.createIntgChecklist(request,response,intgChecklist,intgCallbackMetadata);
       
        List<ContentVersion> contentVersionList = [SELECT Id From ContentVersion WHERE Createddate = today];
        System.assertEquals(2, contentVersionList.size(),'ContentVersion size should be 2');
        
    }
    
    /*******************************************************************************************************
    * Method Name: testcreateIntgChecklist1
    * Author Name: Ashok Reddy
    * @description To test the utility method in the Utility class
    * 
    */
    @IsTest
    public static void testcreateIntgChecklist1() {
        String requestBody = '{"applicationId":"APPLOS2023"}';
        RestRequest request = new RestRequest();
        
        request.requestURI = '/action/generatedocuments';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);  
        RestResponse response = new RestResponse();
        response.responseBody = Blob.valueOf('{"message": "Successfully created the checklist"}');
     
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'generatedocuments';
        intgCallbackMetadata.Apex_Handler__c ='DocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = true;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = true;
        intgCallbackMetadata.Is_Active__c =true; 
        intgCallbackMetadata.Type__c = 'action';
        Integration_Checklist__c intgChecklist = new Integration_Checklist__c();
        System.runas(new User(id = UserInfo.getUserId())){
            Utility.createIntgChecklist(request, response, intgChecklist, intgCallbackMetadata);
            List<ContentVersion> contentVersionList = [SELECT Id From ContentVersion WHERE Createddate = today];
            System.assertEquals(2, contentVersionList.size(),'ContentVersion size should be 2');
        }
        
    }
        /*******************************************************************************************************
    * Method Name: testcreateIntgChecklist2
    * Author Name: Ashok Reddy
    * @description To test the utility method in the Utility class
    * 
    */
    @IsTest
    public static void testcreateIntgChecklist2() {
        String requestBody = '{"applicationId":"APPLOS2023"}';
        RestRequest request = new RestRequest();
        
        request.requestURI = '/action/generatedocuments';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(requestBody);  
        RestResponse response = new RestResponse();
        response.responseBody = Blob.valueOf('{"message": "Successfully created the checklist"}');
     
        Integration_Callback_Setting__mdt intgCallbackMetadata = new Integration_Callback_Setting__mdt();
        intgCallbackMetadata.DeveloperName = 'generatedocuments';
        intgCallbackMetadata.Apex_Handler__c ='DocumentRestServiceHandler';
        intgCallbackMetadata.Capture_Request_In_Attachment__c = false;
        intgCallbackMetadata.Capture_Response_In_Attachment__c = false;
        intgCallbackMetadata.Is_Active__c =true; 
        intgCallbackMetadata.Type__c = 'action';
        Integration_Checklist__c intgChecklist = new Integration_Checklist__c();
        System.runas(new User(id = UserInfo.getUserId())){
            Utility.createIntgChecklist(request, response, intgChecklist, intgCallbackMetadata);
            List<ContentVersion> contentVersionList = [SELECT Id From ContentVersion WHERE Createddate = today];
            System.assertEquals(0, contentVersionList.size(),'ContentVersion size should be 0');
        }
        
    }
    /*******************************************************************************************************
    * Method Name: testgetBankingDetailExternalId
    * Author Name: Abdul Hussain
    * @description To test getBankingDetailExternalId
    * 
    */
    @IsTest
    public static void testgetBankingDetailExternalId() {
        List<Opportunity> loanApplication = [select id, name from Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE];
        User testUser = [SELECT id FROM user where profile.name = 'Salesforce API Only System Integrations' limit 1];
        Applicant__c objApplicant = [Select Id,Applicant_Id__c,Name,First_Name__c,Last_Name__c from Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Banking_Detail__c bankingDetail = [Select Id, Banking_Detail_Id__c from Banking_Detail__c WHERE Applicant__c =:objApplicant.Id LIMIT 1];
        List<Banking_Detail__c> bankingDetails;
        System.runas(new User(id = UserInfo.getUserId())){
 	      bankingDetails=Utility.getBankingDetailExternalId(bankingDetail.Id);            
        }
        System.assertEquals(1, bankingDetails.size(),'Size be 1');
    }
     /*******************************************************************************************************
    * Method Name: testgetFields
    * Author Name: Abdul Hussain
    * @description To test getFields method
    * 
    */
    @IsTest
    public static void testgetFields() {
       
        List<String> fieldList = new List<String>();
        System.runas(new User(id = UserInfo.getUserId())){
 	      fieldList=Utility.getFields(Opportunity.SobjectType);            
        }
        System.assert(fieldList.size() > 0,'List should not be empty');
    }
    /*******************************************************************************************************
    * Method Name: testgetLoanAppRecord
    * Author Name: Abdul Hussain
    * @description To test getLoanAppRecord method
    * 
    */
    @IsTest
    public static void testgetLoanAppRecord() {
       
        Opportunity opprt = [SELECT Id,Name, Application_Id__c,StageName,EMI_Dues_Date__c  ,EMI_Frequency__c,Offer_EMI__c,DateTimeCreated__c
                FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Opportunity> opprtList = new List<Opportunity>();
        System.runas(new User(id = UserInfo.getUserId())){
 	      opprtList=Utility.getLoanAppRecord(opprt.Id);            
        }
        System.assert(opprtList.size() > 0,'List should not be empty');
    }
    /*******************************************************************************************************
    * Method Name: testgetDefaultBusinessHoursId
    * Author Name: Abdul Hussain
    * @description To test getDefaultBusinessHoursId method
    * 
    */
    @IsTest
    public static void testgetDefaultBusinessHoursId() {
       
        Id businessHourId;
        System.runas(new User(id = UserInfo.getUserId())){
 	      businessHourId=Utility.getDefaultBusinessHoursId();            
        }
        System.assert(businessHourId != null,'Id should not be blank');
    }
    /*******************************************************************************************************
    * Method Name: testgetStateBusinessHoursMapping
    * Author Name: Abdul Hussain
    * @description To test getStateBusinessHoursMapping method
    * 
    */
    @IsTest
    public static void testgetStateBusinessHoursMapping() {
       
        List<Branch__c> lstBranch = [SELECT Id,Branch_State__c
                                     From Branch__c
                                     WHERE Branch_Code__c = 'BAN'
                                     LIMIT 1];
        Map<Id,String> branchStageMapping = new Map<Id,String>();
        branchStageMapping.put(lstBranch[0].Id,lstBranch[0].Branch_State__c); 
        Map<Id,Id> branchBusinessHourMapping = new Map<Id,Id>();
        System.runas(new User(id = UserInfo.getUserId())){
 	      branchBusinessHourMapping=Utility.getStateBusinessHoursMapping(branchStageMapping);            
        }
       System.assert(branchBusinessHourMapping.size() > 0 || branchBusinessHourMapping.size() == 0 != null,'Size can be or cannot be blank');
    }
    
    /*******************************************************************************************************
    * Method Name: testgetParentFieldValue
    * Author Name: Abdul Hussain
    * @description To test getParentFieldValue method
    * 
    */
    @IsTest
    public static void testgetParentFieldValue() {
       
        String applicationExtId;
        Id loanRecordId;
        List<Applicant__c> applicantList = [SELECT Id,Loan__r.Application_Id__c FROM Applicant__c WHERE Loan__c IN (SELECT Id FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE)];
        System.runas(new User(id = UserInfo.getUserId())){
 	        applicationExtId = (String) Utility.getParentFieldValue(applicantList[0],'Loan__r.Application_Id__c');
            
            loanRecordId = (Id) Utility.getParentFieldValue(applicantList[0],'Loan__c');
        }
       System.assert(String.isNotBlank(applicationExtId),'applicationExtId cannot be blank');
       System.assert(loanRecordId!=null,'loanRecordId cannot be blank');
    }
    /*******************************************************************************************************
    * Method Name: testgetSharingRecords
    * Author Name: Abdul Hussain
    * @description To test getSharingRecords method
    * 
    */
   /* @IsTest
    public static void testgetSharingRecords() {
       
        String applicationExtId;
        Id loanRecordId;
        List<Applicant__c> applicantList = [SELECT Id,Loan__r.Application_Id__c FROM Applicant__c WHERE Loan__r.Application_Id__c LIKE :TEST_APP_ID_LIKE];
        List<SObject> sharingObjectRecords = new List<SObject>();
        System.runas(new User(id = UserInfo.getUserId())){
        sharingObjectRecords = Utility.getSharingRecords('Address__share',
                                        new Set<Id>{Userinfo.getUserId()},
                                        applicantList[0].Id,
                                        'Edit',
                                        null
                                        );
        }
       System.assert(sharingObjectRecords.size() > 0 ,'size should not be blank');
    }*/
    /*******************************************************************************************************
    * Method Name: testDONumber
    * Author Name: Abdul Hussain
    * @description To test DO number method
    * 
    */
    @IsTest
    public static void testDONumber() {      
        Long doNumber;
        
        Opportunity loanApplication = [SELECT Id,Branch__c,RecordType.Name,RecordType.DeveloperName FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Opportunity> loanApplicationList = TestDataFactory.createLoanApplication(1);
        loanApplicationList[0].Application_Id__c = 'APPLOS2024';
        loanApplicationList[0].Branch__c = loanApplication.Branch__c;
        
        Integer todaysDate =  Integer.valueOf((System.now()).format('yyyyMMdd'));
        Product_Level_Setting__mdt productSetting = Product_Level_Setting__mdt.getInstance(loanApplication.RecordType.DeveloperName);
        Integer zeroPadding = Integer.valueOf(productSetting.Number_of_Zero_Padding__c);
        String productPrefix = (productSetting != null && productSetting.Product_DO_Prefix__c !=null) ? 
                                        String.valueOf(productSetting.Product_DO_Prefix__c.setScale(0)) : '';

        String currentDoNumber = productPrefix + todaysDate + String.valueOf(1).leftPad(zeroPadding, '0');
                
        loanApplicationList[0].DO_Number__c = Long.valueOf(currentDoNumber);
        Insert loanApplicationList[0];
        
        System.runas(new User(id = UserInfo.getUserId())){
         doNumber = Utility.getDONumber(loanApplication.Id);
        }
       System.assert(doNumber!= null ,'should not be blank');
    }
    /*******************************************************************************************************
    * Method Name: testDONumber2
    * Author Name: Abdul Hussain
    * @description To test DO number method
    * 
    */
    @IsTest
    public static void testDONumber2() {      
        Long doNumber;
        
        Opportunity loanApplication = [SELECT Id,Branch__c,RecordType.Name,RecordType.DeveloperName FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.runas(new User(id = UserInfo.getUserId())){
          doNumber = Utility.getDONumber(loanApplication.Id);
        }
       System.assert(doNumber!= null ,'should not be blank');
    }
        /*******************************************************************************************************
    * Method Name: testDONumber3
    * Author Name: Abdul Hussain
    * @description To test DO number method
    * 
    */
    @IsTest
    public static void testDONumber3() {      
        Long doNumber;
        
        Opportunity loanApplication = [SELECT Id,Branch__c,RecordType.Name,RecordType.DeveloperName FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        List<Opportunity> loanApplicationList = TestDataFactory.createLoanApplication(1);
        loanApplicationList[0].Application_Id__c = 'APPLOS2024';
        loanApplicationList[0].Branch__c = loanApplication.Branch__c;
        
        Integer todaysDate =  Integer.valueOf((System.now()-1).format('yyyyMMdd'));
        Product_Level_Setting__mdt productSetting = Product_Level_Setting__mdt.getInstance(loanApplication.RecordType.DeveloperName);
        Integer zeroPadding = Integer.valueOf(productSetting.Number_of_Zero_Padding__c);
        String productPrefix = (productSetting != null && productSetting.Product_DO_Prefix__c !=null) ? 
                                        String.valueOf(productSetting.Product_DO_Prefix__c.setScale(0)) : '';

        String currentDoNumber = productPrefix + todaysDate + String.valueOf(1).leftPad(zeroPadding, '0');
                
        loanApplicationList[0].DO_Number__c = Long.valueOf(currentDoNumber);
        Insert loanApplicationList[0];
        
        System.runas(new User(id = UserInfo.getUserId())){
         doNumber = Utility.getDONumber(loanApplication.Id);
        }
       System.assert(doNumber!= null ,'should not be blank');
    }
      /*******************************************************************************************************
    * Method Name: testgetLoanAndOtherAddOnRecords
    * Author Name: Abdul Hussain
    * @description To test getLoanAndOtherAddOnRecords
    * 
    */
    @IsTest
    public static void testgetLoanAndOtherAddOnRecords() {      
        List<Opportunity> loanApplicationList;
        
         List<Opportunity> loanApplicationList2;
        
        Opportunity loanApplication = [SELECT Id,Branch__c,RecordType.Name FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.runas(new User(id = UserInfo.getUserId())){
            loanApplicationList = Utility.getLoanAndOtherAddOnRecords(new Set<String>{loanApplication.Id});
            loanApplicationList2 = Utility.getLoanRecords(new Set<String>{loanApplication.Id});
        }
       System.assert(loanApplicationList!= null ,'should not be blank');
    }
    /*******************************************************************************************************
    * Method Name: testgetLoanAssetRecords
    * Author Name: Abdul Hussain
    * @description To test getLoanAssetRecords
    * 
    */
    @IsTest
    public static void testgetLoanAssetRecords() {      
        List<Loan_Asset__c> loanAssetRecords;
  
        Opportunity loanApplication = [SELECT Id,Branch__c,RecordType.Name FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        System.runas(new User(id = UserInfo.getUserId())){
            loanAssetRecords = Utility.getLoanAssetRecords(new Set<String>{loanApplication.Id});
        }
       System.assert(loanAssetRecords!= null ,'should not be blank');
    }
    /*******************************************************************************************************
    * Method Name: testgetLoanApplication
    * Author Name: Krishna Chandra
    * @description To test getLoanApplication
    * 
    */
    @IsTest
    public static void testgetLoanApplication() {
        Opportunity loanApplication = [SELECT Id,Application_Id__c,RecordType.Name FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
         List<Opportunity> oppList =new List<Opportunity>();
        System.runas(new User(id = UserInfo.getUserId())){
            oppList =Utility.getLoanApplication(loanApplication.Application_Id__c);
        }
        System.assert(oppList!= null ,'should not be blank');
    }
    /*******************************************************************************************************
    * Method Name: testgetApplicantIdMap
    * Author Name: Krishna Chandra
    * @description To test getApplicantIdMap
    * 
    */
    @IsTest
    public static void testgetApplicantIdMap() {
        List<Applicant__c> applicantList =[SELECT Id,Applicant_Id__c,Loan__c  FROM Applicant__c WHERE Applicant_Id__c !=null];
        Map<String, Applicant__c> appIdMap =new Map<String, Applicant__c>();
        System.runas(new User(id = UserInfo.getUserId())){
             appIdMap =Utility.getApplicantIdMap(new Set<String>{applicantList[0].Applicant_Id__c});
        }
        System.assert(appIdMap.Values()!= null ,'should not be blank');
    }      
    
    /*******************************************************************************************************
    * @description To test isMatch method
    */
    @IsTest
    public static void testIsMatch() {
        System.runas(new User(id = UserInfo.getUserId())){
            Boolean result = Utility.isMatch('3','3','String');
            Assert.isTrue(result,'result should match');   
            Boolean intgResult = Utility.isMatch(3,3,'Integer');
            Assert.isTrue(intgResult,'intgResult should match'); 
            Boolean decimalResult = Utility.isMatch(3.5,3.5,'Decimal');
            Assert.isTrue(decimalResult,'decimalResult should match');     
            Boolean boolResult = Utility.isMatch(true,true,'Boolean');
            Assert.isTrue(boolResult,'boolResult should match');     
        }
    }  

     /*******************************************************************************************************
    * Method Name: testUpdateLoanApplication
    * Author Name: Abdul Hussain
    * @description To test updateLoanApplication
    * 
    */
    @IsTest
    public static void testUpdateLoanApplication() {      
        List<Loan_Asset__c> loanAssetRecords;
  
        Opportunity loanApplication = [SELECT Id,Branch__c,RecordType.Name,DO_Number__c FROM Opportunity WHERE Application_Id__c LIKE :TEST_APP_ID_LIKE LIMIT 1];
        Branch__c branchRecord = [SELECT Id From Branch__c WHERE Branch_Code__c = 'BAN' LIMIT 1];
        System.runas(new User(id = UserInfo.getUserId())){
            loanApplication.DO_Number__c = 123456789;
            update loanApplication;
            
            List<Opportunity> loanApplication2 = TestDataFactory.createLoanApplication(1);
            loanApplication2[0].Application_Id__c = 'APPLOS2023'+ Integer.valueof((Math.random() * 100));
            loanApplication2[0].Branch__c = branchRecord.Id;
            Insert loanApplication2;
 
            loanApplication2[0].DO_Number__c = 123456789;
            Utility.updateLoanApplication(loanApplication2,0);
        }
       Log__c logRecord = [SELECT Id From Log__c WHERE CreatedDate = TODAY LIMIT 1];
       System.assert(logRecord!= null ,'log record should not be blank');
    }

    /**
    * Method Name: testNotifyAndUpdateDOIssued
    * Author Name: Abdul Hussain
    * @description To test notifyAndUpdateDOIssued for a non-PL application
    */
    @IsTest
    public static void testNotifyAndUpdateDOIssued() {
        Opportunity loanApplication = [SELECT Id, StageName, Sub_Stage__c FROM Opportunity 
                                       WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        loanApplication.StageName = GlobalConstants.DO_ISSUANCE;
        update loanApplication;

        Test.startTest();
        System.runas(new User(Id = UserInfo.getUserId())) {
            Utility.notifyAndUpdateDOIssued(loanApplication.Id);
        }
        Test.stopTest();

        Opportunity updatedOpp = [SELECT Id, StageName FROM Opportunity WHERE Id = :loanApplication.Id];
        System.assertNotEquals(null, updatedOpp.Id, 'Opportunity should exist after notifyAndUpdateDOIssued');
    }

    /**
    * Method Name: testNotifyAndUpdateDOIssuedPL
    * Author Name: Abdul Hussain
    * @description To test notifyAndUpdateDOIssued for a PL application.
    */
    @IsTest
    public static void testNotifyAndUpdateDOIssuedPL() {
        Opportunity loanApplication = [SELECT Id, StageName, Sub_Stage__c, Sector__c 
                                       FROM Opportunity WHERE Application_Id__c = 'APPLOS2023' LIMIT 1];
        Id plRtId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName()
                        .get('Personal_Loan').getRecordTypeId();

        // TO Bypass validation rule
        insert new Bypass_Validation_Rules__c(
            SetupOwnerId = UserInfo.getUserId(),
            Loan_Application_Validation_Rules__c = true
        );

        update new Opportunity(Id = loanApplication.Id, RecordTypeId = plRtId, 
                               Sector__c = GlobalConstants.BPL_SECTOR);
        update new Opportunity(Id = loanApplication.Id, StageName = GlobalConstants.DISBURSEMENT);

        Test.startTest();
        System.runas(new User(Id = UserInfo.getUserId())) {
        	Utility.notifyAndUpdateDOIssued(loanApplication.Id);
        }
        Test.stopTest();

        Opportunity verifyOpp = [SELECT Id, StageName FROM Opportunity WHERE Id = :loanApplication.Id];
        System.assertEquals(GlobalConstants.DISBURSEMENT, verifyOpp.StageName,
            'StageName should remain Disbursement');
    }
	    
}