/**
 * @description       : This class is created for encrypting and decrypting document checklist data
 * @author            : Snehil Jaiswal
 * @group             : 
 * @last modified on  : 11-09-2024
 * @last modified by  : Snehil Jaiswal
**/
public with sharing class DocumentChecklistEncodingController {
    /**
     * @description This method is used to decrypt is password
     * @param encryptedRequest
     * @return String
     */
    @AuraEnabled
    public static String getDecryptedPassword(String encryptedRequest){
        return EncryptionUtility.decryptRequest(encryptedRequest, GlobalConstants.DOCUMENT_PASSWORD_ENCRYPTION_NAME);
    }
}