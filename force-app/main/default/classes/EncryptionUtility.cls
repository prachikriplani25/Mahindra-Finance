/**
 * @description       : This class is created for encrypting and decrypting the data
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 08-11-2023
 * @last modified by  : Rohit Goel
**/
public with sharing class EncryptionUtility {    

    private static String encryptionSetting;

     /** @description To get the configuration records */
     @testVisible
     private static Encryption_Detail__mdt encryptMetaData{
        get{
            // to set the metadata from test class avoiding the actual metadata
            if(!Test.isRunningTest()){
                encryptMetaData = Encryption_Detail__mdt.getInstance(encryptionSetting);
            }
            return encryptMetaData;
        }
        set;
    }
    
    /**
    * @description This method is created to encrypt the data
    * @author Rohit Goel | 08-11-2023 
    * @param request 
    * @param encryptionSettingName 
    * @return Blob 
    **/
    public static String encryptRequest(String request, String encryptionSettingName){
        encryptionSetting = encryptionSettingName;
        Blob encryptedData;
        if(encryptMetaData != null){
            Boolean isManagedIV = encryptMetaData.Managed_IV__c;
            Blob key = EncodingUtil.base64decode(encryptMetaData.Private_Key__c);
            Blob data = Blob.valueOf(request);
            if(isManagedIV){
                encryptedData = Crypto.encryptWithManagedIV(encryptMetaData.Algorithm__c, key, data);
            }else{
                key = Blob.valueOf(encryptMetaData.Private_Key__c);
                Blob randomIV = Blob.valueOf(encryptMetaData.Initialization_Vector__c);
                encryptedData = Crypto.encrypt(encryptMetaData.Algorithm__c, key, randomIV, data);
            }
        }else{
            throw new GenericException('Metadata not found for the provided algorithm'+ encryptionSettingName);
        }
        return EncodingUtil.base64encode(encryptedData);
        
    }
    /**
    * @description This method is created to decrypt the data 
    * @author Rohit Goel | 08-11-2023 
    * @param encryptedRequest : This want in base64encoded encrypted text
    * @param encryptionSettingName
    * @return String 
    **/
    public static String decryptRequest(String encryptedRequest,String encryptionSettingName){
        encryptionSetting = encryptionSettingName;
        Blob decryptedData;
        if(encryptMetaData!=null){
            Boolean isManagedIV = encryptMetaData.Managed_IV__c;
            Blob key = EncodingUtil.base64decode(encryptMetaData.Private_Key__c);           
            if(isManagedIV){
                decryptedData = Crypto.decryptWithManagedIV(encryptMetaData.Algorithm__c, key, Encodingutil.base64Decode(encryptedRequest));
            }else{
                key = Blob.valueOf(encryptMetaData.Private_Key__c);
                Blob randomIV = Blob.valueOf(encryptMetaData.Initialization_Vector__c);
                decryptedData = Crypto.decrypt(encryptMetaData.Algorithm__c, key, randomIV, Encodingutil.base64Decode(encryptedRequest));
            }
        }else{
            throw new GenericException('Metadata not found for the provided algorithm'+ encryptionSettingName);
        }
        return decryptedData.toString();
    }

    /**
    * @description Encrypting using managed IV for APIGee System.
    * @param request 
    * @param encryptionSettingName
    * @return String 
    **/
    public static String encryptAPIGeePayloadManagedIV(String request, String encryptionSettingName){
            encryptionSetting = encryptionSettingName;
            String encHexData;
            String iv;
            if(encryptMetaData !=null){
                String key =encryptMetaData.Private_Key__c;
                String hexKey = EncodingUtil.ConverttoHex(Crypto.generateDigest(GlobalConstants.SHA_256, Blob.valueof(key)));
                Blob blobKey = Blob.valueOf(hexKey.substring(0, 32));
                Blob data = Blob.valueOf(request);
                Blob encryptedData = Crypto.encryptWithManagedIV(encryptMetaData.Algorithm__c, blobKey, data);
                String hexContent = EncodingUtil.converttohex(encryptedData);
                iv = hexContent.substring(0, 32);
                encHexData = hexContent.substring(32, hexContent.length());
            }else{
                throw new GenericException('Metadata not found for the provided algorithm'+ encryptionSettingName);
            }
        // return EncodingUtil.convertToHex(randomIV)+'.'+EncodingUtil.base64encode(encryptedData);
            return iv+'.'+ EncodingUtil.base64encode(EncodingUtil.convertfromhex(encHexData));
        
    }
     /**
    * @description Decrypting using managed IV for APIGee System.
    * @param request 
    * @param encryptionSettingName
    * @return String 
    **/
    public static String decryptAPIGeePayloadManagedIV(String request, String encryptionSettingName){
        encryptionSetting = encryptionSettingName;
        Blob decryptedData;
        if(encryptMetaData !=null){
            String iv= request.subString(0,request.indexOf('.'));
            String encryptedText = EncodingUtil.convertToHex(EncodingUtil.base64Decode(request.subString(request.indexOf('.')+1)));
            Blob blobIV = EncodingUtil.convertFromHex(iv);            
            String key =encryptMetaData.Private_Key__c;
            String hexKey = EncodingUtil.ConverttoHex(Crypto.generateDigest(GlobalConstants.SHA_256, Blob.valueof(key)));
            Blob blobKey = Blob.valueOf(hexKey.substring(0, 32));
            Blob data = EncodingUtil.ConvertFromHex(iv+encryptedText);
            decryptedData = Crypto.decryptWithManagedIV(encryptMetaData.Algorithm__c, blobKey, data);
            
        }else{
            throw new GenericException('Metadata not found for the provided algorithm'+ encryptionSettingName);
        }
        return decryptedData.toString();
    }
}