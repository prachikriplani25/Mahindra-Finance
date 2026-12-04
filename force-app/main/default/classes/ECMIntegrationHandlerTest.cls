/**
** @author        Dattatray Tanpure
** @date          22/12/2023
** @description   Test class for ECMIntegrationHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Dattatray Tanpure      22/12/2023     UDBTEY-5837      Initial Version
*/
@isTest
public class ECMIntegrationHandlerTest {
    
    /********************************************************
* @description To created test data
*/
    @testSetup
    public static void testSetup(){
        System.runas(new User(Id = Userinfo.getUserId())){
            List<User> lstSysAdminUser = TestDataFactory.createTestUsers('System Administrator', 1);
            lstSysAdminUser[0].IsActive = true;
            insert lstSysAdminUser;
            
            // Permission Set Assignment data
            List<PermissionSetAssignment> permAssignList = new List<PermissionSetAssignment>();
            List<PermissionSetAssignment> newAssignments = new List<PermissionSetAssignment>();
            // Check and assign missing permission sets to users
            List<User> usersWithoutPermissionSets = [SELECT Id FROM User WHERE Id NOT IN (
                SELECT AssigneeId FROM PermissionSetAssignment 
                WHERE PermissionSet.Name IN ('Underwriter', 'Apex_Metadata_Permission_Set','All_Objects_Fields_Write_Access','Admin_Permissions') 
            ) and (ID =:lstSysAdminUser)];
            
            
            for (User user : usersWithoutPermissionSets) {
                permAssignList.add(TestDataFactory.assignPermissionSet('Underwriter', user.Id));
                permAssignList.add(TestDataFactory.assignPermissionSet('Apex_Metadata_Permission_Set', user.Id));               
                permAssignList.add(TestDataFactory.assignPermissionSet('All_Objects_Fields_Write_Access', user.Id)); 
                permAssignList.add(TestDataFactory.assignPermissionSet('Admin_Permissions', user.Id)); 
            }
            insert permAssignList; 
        }   
        // Create test data
        List<Account> accList = TestDataFactory.createAccountRecords(1);
        accList[0].Dealer_Code__c = '9001';
        insert accList;
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Pre-DO';
        oppList[0].Sub_Stage__c = 'CPC Verification';
        oppList[0].AccountId = accList[0].Id;
        insert oppList;
        List<Applicant__c> lstApplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id );
        insert lstApplicant;
        
        List<Document_Master__c> lstDocMaster = TestDataFactory.createDocumentMasters(1);
        lstDocMaster[0].Document_Name__c = 'Delivery Order';
        lstDocMaster[0].Active__c = true;
        insert lstDocMaster;
        
        List<Document_Checklist__c> lstDocChecklistDel = TestDataFactory.createDocumentChecklist(3,lstApplicant[0].Id,lstDocMaster[0].Id);
        lstDocChecklistDel[0].DMS_Identifier__c = '789009';
        lstDocChecklistDel[0].Loan__c = oppList[0].Id;
        lstDocChecklistDel[0].Document_Master__c = lstDocMaster[0].Id;
        
        lstDocChecklistDel[1].DMS_Identifier__c = '789010';
        lstDocChecklistDel[1].Loan__c = oppList[0].Id;
        lstDocChecklistDel[1].Document_Master__c = lstDocMaster[0].Id;
        lstDocChecklistDel[1].Content_Type__c = 'image/jpeg';
        
        lstDocChecklistDel[2].DMS_Identifier__c = '789099';
        lstDocChecklistDel[2].Loan__c = oppList[0].Id;
        lstDocChecklistDel[2].Document_Master__c = lstDocMaster[0].Id;
        lstDocChecklistDel[2].Content_Type__c = 'image/png';
        
        insert lstDocChecklistDel;
        
        oppList[0].StageName = 'DO Issuance';
        oppList[0].Sub_Stage__c = 'DO Generation';
        
        update oppList;
        //lstDocChecklistDel[0].Loan__c = oppList[0].Id;
        //update lstDocChecklistDel;
        List<Integration_Master__c> lstIntegrationMaster = TestDataFactory.createIntegrationMastereECM(1);
        insert lstIntegrationMaster;
        
        List<Integration_Checklist__c> lstIntegrationChecklist = TestDataFactory.createIntegrationChecklistECM(1,lstIntegrationMaster[0].Id);
        lstIntegrationChecklist[0].Loan__c = oppList[0].Id; 
        insert lstIntegrationChecklist;
    }
    
    /********************************************************
* @description To test Positive sceanrio covering Successfull ECM Integration to get ECM.
*/
    @isTest
    public static void testECMIntegration(){

        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        
        Test.startTest();
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity LIMIT 1];
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Document_Checklist__c> lstDoc = [SELECT Id,Document_Name__c, Content_Type__c , DMS_Identifier__c,ECM_Identifier__c ,Checklist_ID__c,Loan__c, Loan__r.Application_Id__c,Stage__c, Document_Generation_Status__c,eStamp_Status__c, eSign_Status__c FROM Document_Checklist__c where Loan__c =: currentOpportunity[0].Id and Document_Name__c != 'Delivery Order'  ];
       
        
        Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE New Key","MasterLabel":"APIGEE New Key","Private_Key__c":"ab86fa22aa44abba12e4473b54690172","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_New_Key","DeveloperName":"APIGEE_New_Key","Managed_IV__c":true}', 
                                                                                              Encryption_Detail__mdt.class); 
        EncryptionUtility.encryptMetaData = testEncryptMetaData;
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
        
        List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
           
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 200;
            mockResponse.response =  '{"data": [ {"groupDocumentId": "","documentDetails": [{"externalFileReference": "789009","ecmID": "1111111","status": "SUCCESS"}]}]}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            Opportunity objOpp =  ECMIntegrationHandler.getECMDetailsCallout(currentOpportunity[0].Id);
            Test.stopTest();
        }
        List<Document_Checklist__c>lstDoc1 = [SELECT Id,Document_Name__c,DMS_Identifier__c,ECM_Identifier__c ,Checklist_ID__c,Loan__c, Loan__r.Application_Id__c,Stage__c, Document_Generation_Status__c,eStamp_Status__c, eSign_Status__c FROM Document_Checklist__c where Loan__c =: currentOpportunity[0].Id and Document_Name__c != 'Delivery Order'  ];
        System.assertNotEquals(0,lstDoc1.size(), 'Document list should not empty'); 
    }
    
    /********************************************************
* @description To test Negative sceanrio covering error ECM Integration to get ECM.
*/
    @isTest
    public static void testECMIntegrationNegative(){
        Test.startTest();
        List<Opportunity> currentOpportunity = [Select Id,Branch__r.Branch_State__c from Opportunity  WHERE CreatedDate = TODAY LIMIT 1];
        System.assertNotEquals(0,currentOpportunity.size(), 'opportunity list should not empty'); 
        List<Loan_Charge__c> lstLoanCharge = [Select Id, Charge_Amount__c ,Charge_excluding_GST__c ,GST_Amount__c ,Loan__c ,External_Id__c  from Loan_Charge__c where Loan__c =:currentOpportunity[0].Id ];
        List<Applicant__c> lstApplicant = [Select Id, Applicant_Full_Name__c from Applicant__c where Loan__c =:currentOpportunity[0].Id and Applicant_Type__c =: GlobalConstants.APPLICANT LIMIT 1];
        List<Document_Checklist__c> lstDoc = [SELECT Id,Document_Name__c,DMS_Identifier__c,ECM_Identifier__c ,Checklist_ID__c,Loan__c, Loan__r.Application_Id__c,Stage__c, Document_Generation_Status__c,eStamp_Status__c, eSign_Status__c FROM Document_Checklist__c where Loan__c =: currentOpportunity[0].Id and Document_Name__c != 'Delivery Order'  ];
        User objSysAdminUser = [Select Id,SAP_ID__c from User where Profile.Name='System Administrator' and username like 'test@test%' LIMIT 1];
        objSysAdminUser.IsActive = true;
        update objSysAdminUser;
        Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE New Key","MasterLabel":"APIGEE New Key","Private_Key__c":"ab86fa22aa44abba12e4473b54690172","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_New_Key","DeveloperName":"APIGEE_New_Key","Managed_IV__c":true}', 
                                                                                              Encryption_Detail__mdt.class); 
        EncryptionUtility.encryptMetaData = testEncryptMetaData;
        List<Integration_Master__c> lstIntegrationMaster = [Select Id, Mock_Response__c from Integration_Master__c  WHERE CreatedDate = TODAY LIMIT 1];
        List<Integration_Checklist__c> lstIntegrationChecklist = [Select Id,Reference_ID__c from Integration_Checklist__c LIMIT 1];
        
        List<User> currentUser = [SELECT Id, SAP_ID__c FROM User WHERE Id =: UserInfo.getUserId() WITH SYSTEM_MODE];
        System.runAs(objSysAdminUser){
            
            IntegrationUtility.ResponseWrapper mockResponse = new IntegrationUtility.ResponseWrapper();
            mockResponse.statusCode = 401;
            mockResponse.response ='{"status":"ERROR","responseEncryptedData":"85db94ecf5333b3c6fc71ca26021f0cd.vzAtNCqr4fg1WWY0QmoobgzrKXFvHw5PKzWjji0bqtwOjaQr5Gplj6h4jTSWmZyuvPlEWqOSqcOOk5XzPvDBU4+AxWiF7+40rpdednEX+Zkkr/8u9sLfoM+AgypufBDV/qfTniqnQNHwT6u7JzaKlqxLpdtoi4xkX69PtLumuWZadnjdbs7RwMx7bH4f5J3JEKDkgwmRiWjngBXRMZjuR0CKxTzq7AkadMKBHrnxuJyKvXTGX2B06wa9fy9uB1IooGZAqG/jkQgE4s/BmQHhbsK/2er/EWUytlxfwF+rcBVjcQTciSYDK+MezpkB2hJrnyG6MKVakKGK/cH8IEIOxJGY4HpyZWUBfDYLtun2X2hwbmM+G5EAA7QnFk4gw07KXTuGm42VWYc1f1XegVvu747bMdQNcbL1kN42T0zAAeUihjNvIDCovlz7mjJqBS6afHFi7DUOt1G4ff9dyKraYLkEE0IwZ6sNpSaeRaV9UeHIq5r4vz6EM6Y6PBWOSEianLJ24AohQvwSXS8ZId1wjFT7V7F5VIanb1vEXz6/86PYSHn/oFtzsbaK59xYNoQmKtKwEonXn0JaE+/XJJFJQUFErixOXNbzXE0d6/FCLYy2uwXIWUzX/95upHNfiEISm8BVUEY/frc80Di6d6jXh3zh7sBObGBJLQFc/nFPgKVdDEGZ/xHrQdHYfpJcFdhfszZTlbUS84J3A2EZmEbLF973wug0OnVmNd7sfYPYQSeF0SkC6+QvNNJz7XglMKJJWm3Bms9W4zsyXF0rZgs9TW/VvG4/mRlpxoXLyxvYYk0=","errorCode":"","messages":[],"data":null}';
            Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(mockResponse));
            
            try{
                Opportunity objOpp =  ECMIntegrationHandler.getECMDetailsCallout(currentOpportunity[0].Id);
            }catch(Exception ex){
                System.debug('exception occured');
            }
            Test.stopTest();
        }
    }
}