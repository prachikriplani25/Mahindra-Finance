/**
** @author        Snehil
** @date          10/09/2024
** @description   Test class for DocumentChecklistEncodingController
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Snehil Jaiswal         10/09/2024     MT-2077          Initial Version
**
*/
@isTest
private class DocumentChecklistEncodingControllerTest {

    /**
    * @description To test  Decryption methods
    */  
    @isTest
    static void testEncryptionDecryptionManagedIV(){
        String request = '{'+
        '"callingSystem": "Salesforce",'+
        '"requestType": "PREDO"'+
        '}';
        System.runAs(new User(ID = Userinfo.getUserId())){
            Test.startTest();
            Encryption_Detail__mdt testEncryptMetaData = (Encryption_Detail__mdt)Json.deserialize('{"Initialization_Vector__c":"Example IV","Label":"'+GlobalConstants.DOCUMENT_PASSWORD_ENCRYPTION_NAME+'","MasterLabel":"'+GlobalConstants.DOCUMENT_PASSWORD_ENCRYPTION_NAME+'","Private_Key__c":"KW9MiHCOZFhSMplJUrOXa6IZ6iL0F4HScjL4IqoJwFs=","Algorithm__c":"AES256","Language":"en_US","QualifiedApiName":"'+GlobalConstants.DOCUMENT_PASSWORD_ENCRYPTION_NAME+'","DeveloperName":"'+GlobalConstants.DOCUMENT_PASSWORD_ENCRYPTION_NAME+'","Managed_IV__c":true}', 
                                                                Encryption_Detail__mdt.class); 
       		EncryptionUtility.encryptMetaData = testEncryptMetaData;
            String output = EncryptionUtility.encryptRequest(request, GlobalConstants.DOCUMENT_PASSWORD_ENCRYPTION_NAME);
            String str = DocumentChecklistEncodingController.getDecryptedPassword(output);
            System.assertEquals(request,str,'should be matched');
            Test.stopTest();
        }
    }
}