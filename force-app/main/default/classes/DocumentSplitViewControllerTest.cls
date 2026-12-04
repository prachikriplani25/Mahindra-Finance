@isTest
public with sharing class DocumentSplitViewControllerTest {
        /*******************************************************************************************************
* @description Test Data Setup
*/
    
    @testSetup
    public static void testSetup(){
        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        TestDataFactory.assignPermission();
        System.runAs(testUser){
            TestDataFactory.assignPermission();
        }
    }
    @isTest public static void testInit(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        
        System.runAs(testUser){
            System.debug('testUser == ' + testUser.Id);
            TestDataFactory.assignPermission();
        }
        Opportunity loan = testDataFactory.createLoanApplication(1)[0];
        insert loan;
         System.runAs(testUser){
            Applicant__c applicant = testDataFactory.createLoanApplicant(1, loan.Id)[0];
            insert applicant;
            Document_Master__c master = testDataFactory.createDocumentMasters(1)[0];
            insert master;
            Document_Checklist__c checklist = testDataFactory.createDocumentChecklist(1, applicant.Id, master.Id)[0];
             checklist.Loan__c = loan.Id;
            checklist.DMS_Identifier__c = '1122334455';
            insert checklist;
            System.debug([Select Id, Applicant__c from document_checklist__C where Applicant__c != null WITH User_mode]);
            Map<String, Object> requestMap = new Map<String, Object>(); 
            requestMap.put(DocumentSplitViewController.FIELDS_PARAM, 'Document_Name__c, Category__c');
            requestMap.put(DocumentSplitViewController.RELATED_FIELD_API_NAME_PARAM, 'Applicant__c');
            requestMap.put(DocumentSplitViewController.RECORD_ID_PARAM, applicant.Id);
            requestMap.put(DocumentSplitViewController.SOBJECT_API_NAME_PARAM, 'Document_Checklist__c');
            requestMap.put(DocumentSplitViewController.SORTED_BY_PARAM, 'Name');
            requestMap.put(DocumentSplitViewController.SORTED_DIRECTION_PARAM, 'ASC');
            
            String jsonData = DocumentSplitViewController.initData(JSON.serialize(requestMap));
            Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(jsonData);
            List<Object> records = (List<Object>)responseMap.get(DocumentSplitViewController.RECORDS_PARAM);
            System.assert(!records.isEmpty());
            String iconName = (String)responseMap.get(DocumentSplitViewController.ICON_NAME_PARAM);
            System.assert(String.isNotBlank(iconName));
        }
    }
    
    @isTest public static void testGetFieldsAndRecords(){
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
            System.debug('testUser == ' + testUser.Id);
            TestDataFactory.assignPermission();
            Test.startTest();        
            String jsonData = DocumentSplitViewController.getFieldsAndRecords('Document_Checklist__c', 'Document_Split_View');
            Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(jsonData);
            String fiedsName = (String)responseMap.get('FIELD_LIST');
            System.assert(String.isNotBlank(fiedsName));
            List<Object> records = (List<Object>)JSON.deserializeUntyped(fiedsName);
            System.assert(!records.isEmpty());
            Test.stopTest();  
        }
    }
    
}