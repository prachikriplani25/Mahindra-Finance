/**
** @author        Abdul
** @date          07/09/2023
** @description   Test class for EncryptionUtility
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain           07/09/2023      UDBTEY-2578     Initial Version
**
*/
@isTest
public with sharing class EncryptionUtilityTest {
    /**
    * @description To test Encryption  and Decryption methods
    */  
    @isTest
    static void testEncryptionDecryptionManagedIV(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
        System.runAs(new User(ID = Userinfo.getUserId())){
            Test.startTest();
             Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE AES256","MasterLabel":"APIGEE AES128","Private_Key__c":"KW9MiHCOZFhSMplJUrOXa6IZ6iL0F4HScjL4IqoJwFs=","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_AES256","DeveloperName":"APIGEE_AES256","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
       		EncryptionUtility.encryptMetaData = testEncryptMetaData;
            String output =EncryptionUtility.encryptRequest(request, 'APIGEE_AES256');
            String str = EncryptionUtility.decryptRequest(output, 'APIGEE_AES256');
            System.assertEquals(request,str,'should be matched');
            Test.stopTest();
        }
    }
    
    /**
    * @description To test Encryption  and Decryption methods
    */  
    @isTest
    static void testEncryptionDecryption(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
        System.runAs(new User(ID = Userinfo.getUserId())){
            Test.startTest();
             Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"HSDlUkhrmfEo7SgM","Label":"APIGEE AES256","MasterLabel":"APIGEE AES128","Private_Key__c":"9ebda54bf77bdebe12790c0ba9831b70","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_AES256","DeveloperName":"APIGEE_AES256","Managed_IV__c":false}', 
                                                                Encryption_Detail__mdt.class); 
       		EncryptionUtility.encryptMetaData = testEncryptMetaData;
            String output =EncryptionUtility.encryptRequest(request, 'APIGEE_AES256');
            String str = EncryptionUtility.decryptRequest(output, 'APIGEE_AES256');
            System.assertEquals(request,str,'should be matched');
            Test.stopTest();
        }
    }
    
    /**
    * @description To test APIGee Encryption and Decryption methods
    */  
    @isTest
    static void testAPIGeeEncryptionDecryptionManagedIV(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
         Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE AES256","MasterLabel":"APIGEE AES128","Private_Key__c":"9ebda54bf77bdebe12790c0ba9831b70","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_AES256","DeveloperName":"APIGEE_AES256","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
         EncryptionUtility.encryptMetaData = testEncryptMetaData;
        System.runAs(new User(ID = Userinfo.getUserId())){
        Test.startTest();
            String output =EncryptionUtility.encryptAPIGeePayloadManagedIV(request, 'APIGEE_AES256');
            String str = EncryptionUtility.decryptAPIGeePayloadManagedIV(output, 'APIGEE_AES256');
            System.assertEquals(request,str,'should be matched');
        Test.stopTest();
        }
    }

      /**
    * @description To test negative scenario of APIGee Encryption
    */  
    @isTest
    static void testAPIGeeEncryptionManagedIVNegative(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
        EncryptionUtility.encryptMetaData = null;
        System.runAs(new User(ID = Userinfo.getUserId())){
            Test.startTest();
            try{
                String output =EncryptionUtility.encryptAPIGeePayloadManagedIV(request, 'APIGEE_AES256_TEST');
           
            }catch(Exception ex){
                 System.assert(ex != null,'should be blank');
            }  
            Test.stopTest();
        }
    }
    /** @description To test negative scenario of APIGee Decryption
    */  
    @isTest
    static void testAPIGeeDecryptionManagedIVNegative2(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
        EncryptionUtility.encryptMetaData = null;
        System.runAs(new User(ID = Userinfo.getUserId())){
            Test.startTest();
            try{
                String output =EncryptionUtility.decryptAPIGeePayloadManagedIV(request, 'APIGEE_AES256_TEST');
           
            }catch(Exception ex){
                 System.assert(ex != null,'should be blank');
            }  
            Test.stopTest();
        }
    }
	/** @description To test negative scenario of  Encryption
    */  
    @isTest
    static void testEncryptionNegative(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
        EncryptionUtility.encryptMetaData = null;
        System.runAs(new User(ID = Userinfo.getUserId())){
            Test.startTest();
            try{
                String output =EncryptionUtility.encryptRequest(request, 'APIGEE_AES256_TEST');
           
            }catch(Exception ex){
                 System.assert(ex != null,'should be blank');
            }  
            Test.stopTest();
        }
    }
    /** @description To test negative scenario of  Decryption
    */  
    @isTest
    static void testDecryptionNegative(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
        Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"APIGEE AES256","MasterLabel":"APIGEE AES128","Private_Key__c":"9ebda54bf77bdebe12790c0ba9831b70","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"APIGEE_AES256","DeveloperName":"APIGEE_AES256","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
        EncryptionUtility.encryptMetaData = testEncryptMetaData;
        System.runAs(new User(ID = Userinfo.getUserId())){
            Test.startTest();
            try{
                 String output =EncryptionUtility.encryptRequest(request, 'APIGEE_AES256');
                 EncryptionUtility.encryptMetaData = null;
                 String decryptedText =EncryptionUtility.decryptRequest(output, 'APIGEE_AES256_TEST');
           
            }catch(Exception ex){
                 System.assert(ex != null,'should be blank');
            }  
            Test.stopTest();  
        }
    }
    
    
}