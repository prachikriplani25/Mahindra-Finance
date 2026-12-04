/**
 * @description Test class for JSONStreamingHelper
 * @author System Generated 
 * @date 2025-09-30
 */
@IsTest
private class JSONStreamingHelperTest {
    
    @IsTest
    static void testExtractFieldFromJSON_Simple() {
        String jsonString = '{"status": "success", "message": "Document processed"}';
        
        Test.startTest();
        String status = JSONStreamingHelper.extractFieldFromJSON(jsonString, 'status');
        String message = JSONStreamingHelper.extractFieldFromJSON(jsonString, 'message');
        Test.stopTest();
        
        System.assertEquals('success', status, 'Should extract status correctly');
        System.assertEquals('Document processed', message, 'Should extract message correctly');
    }
    
    @IsTest
    static void testExtractFieldFromJSON_Nested() {
        String jsonString = '{"NGOGetDocumentBDOResponse": {"docContent": "base64content", "status": "200"}}';
        
        Test.startTest();
        String content = JSONStreamingHelper.extractFieldFromJSON(jsonString, 'NGOGetDocumentBDOResponse.docContent');
        String status = JSONStreamingHelper.extractFieldFromJSON(jsonString, 'NGOGetDocumentBDOResponse.status');
        Test.stopTest();
        
        System.assertEquals('base64content', content, 'Should extract nested content correctly');
        System.assertEquals('200', status, 'Should extract nested status correctly');
    }
    
    @IsTest
    static void testExtractDMSContent() {
        String dmsResponse = '{"NGOGetDocumentBDOResponse": {"docContent": "testbase64content", "documentName": "test.pdf"}}';
        
        Test.startTest();
        String content = JSONStreamingHelper.extractDMSContent(dmsResponse);
        Test.stopTest();
        
        System.assertEquals('testbase64content', content, 'Should extract DMS content correctly');
    }
    
    @IsTest
    static void testExtractEStampContent() {
        String eStampResponse = '{"status": "success", "content": "stampedcontent", "message": "Stamped successfully"}';
        
        Test.startTest();
        String content = JSONStreamingHelper.extractEStampContent(eStampResponse);
        Test.stopTest();
        
        System.assertEquals('stampedcontent', content, 'Should extract eStamp content correctly');
    }
    
    @IsTest
    static void testExtractEStampStatus() {
        String eStampResponse = '{"status": "success", "content": "stampedcontent", "message": "Stamped successfully"}';
        
        Test.startTest();
        String status = JSONStreamingHelper.extractEStampStatus(eStampResponse);
        Test.stopTest();
        
        System.assertEquals('success', status, 'Should extract eStamp status correctly');
    }
    
    @IsTest
    static void testExtractEStampMessage() {
        String eStampResponse = '{"status": "failed", "content": "stampedcontent", "message": "Stamped successfully", "error_code": "SH-145"}';
        
        Test.startTest();
        String message   = JSONStreamingHelper.extractEStampMessage(eStampResponse);
        String errorCode = JSONStreamingHelper.extractEStampErrorCode(eStampResponse);
        Test.stopTest();
        
        System.assertEquals('Stamped successfully', message,  'Should extract eStamp message correctly');
        System.assertEquals('SH-145',              errorCode, 'Should extract eStamp error_code correctly');
    }
    
    @IsTest
    static void testExtractFieldFromJSON_InvalidJSON() {
        String invalidJson = '{invalid json}';
        
        Test.startTest();
        String result = JSONStreamingHelper.extractFieldFromJSON(invalidJson, 'status');
        Test.stopTest();
        
        System.assertEquals(null, result, 'Should return null for invalid JSON');
    }
    
    @IsTest
    static void testExtractFieldFromJSON_FieldNotFound() {
        String jsonString = '{"status": "success"}';
        
        Test.startTest();
        String result          = JSONStreamingHelper.extractFieldFromJSON(jsonString, 'nonexistent');
        String missingErrCode  = JSONStreamingHelper.extractEStampErrorCode(jsonString);
        Test.stopTest();
        
        System.assertEquals(null, result,         'Should return null for non-existent field');
        System.assertEquals(null, missingErrCode, 'extractEStampErrorCode should return null when error_code is absent');
    }
    
    @IsTest
    static void testExtractFieldFromJSON_BlankInputs() {
        Test.startTest();
        String result1 = JSONStreamingHelper.extractFieldFromJSON('', 'field');
        String result2 = JSONStreamingHelper.extractFieldFromJSON('{"test": "value"}', '');
        String result3 = JSONStreamingHelper.extractFieldFromJSON(null, 'field');
        Test.stopTest();
        
        System.assertEquals(null, result1, 'Should return null for blank JSON');
        System.assertEquals(null, result2, 'Should return null for blank field path');
        System.assertEquals(null, result3, 'Should return null for null JSON');
    }
}