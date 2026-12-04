/**
 * @description Helper class for memory-efficient JSON parsing to avoid heap size issues
 * @author System Generated
 * @date 2025-09-30
 */
public inherited sharing class JSONStreamingHelper {
    
    /**
     * @description Extract specific field from large JSON without full deserialization
     * @param jsonString The JSON string to parse
     * @param fieldPath Dot-notation path to the field (e.g., 'NGOGetDocumentBDOResponse.docContent')
     * @return String The extracted field value
     */
    public static String extractFieldFromJSON(String jsonString, String fieldPath) {
        if (String.isBlank(jsonString) || String.isBlank(fieldPath)) {
            return null;
        }
        
        JSONParser parser = JSON.createParser(jsonString);
        List<String> pathParts = fieldPath.split('\\.');
        Integer currentLevel = 0;
        String result = null;
        
        try {
            while (parser.nextToken() != null) {
                if (parser.getCurrentToken() == JSONToken.FIELD_NAME) {
                    String currentField = parser.getText();
                    
                    if (currentLevel < pathParts.size() && currentField.equals(pathParts[currentLevel])) {
                        parser.nextToken(); // Move to value
                        
                        if (currentLevel == pathParts.size() - 1) {
                            // Found target field
                            result = parser.getText();
                            break;
                        } else if (parser.getCurrentToken() == JSONToken.START_OBJECT) {
                            currentLevel++;
                        }
                    }
                } else if (parser.getCurrentToken() == JSONToken.END_OBJECT && currentLevel > 0) {
                    currentLevel--;
                }
            }
        } catch (Exception e) {
            System.debug('Error parsing JSON: ' + e.getMessage());
            return null;
        }
        
        return result;
    }
    
    /**
     * @description Extract document content from DMS response without full deserialization
     * @param dmsResponse The DMS response JSON string
     * @return String The base64 document content
     */
    public static String extractDMSContent(String dmsResponse) {
        return extractFieldFromJSON(dmsResponse, 'NGOGetDocumentBDOResponse.docContent');
    }
    
    /**
     * @description Extract eStamp content from response without full deserialization
     * @param eStampResponse The eStamp response JSON string
     * @return String The base64 content
     */
    public static String extractEStampContent(String eStampResponse) {
        return extractFieldFromJSON(eStampResponse, 'content');
    }
    
    /**
     * @description Extract status from eStamp response without full deserialization
     * @param eStampResponse The eStamp response JSON string
     * @return String The status
     */
    public static String extractEStampStatus(String eStampResponse) {
        return extractFieldFromJSON(eStampResponse, 'status');
    }
    
    /**
     * @description Extract message from eStamp response without full deserialization
     * @param eStampResponse The eStamp response JSON string
     * @return String The message
     */
    public static String extractEStampMessage(String eStampResponse) {
        return extractFieldFromJSON(eStampResponse, 'message');
    }

    /**
     * @description Extract vendor error code from eStamp response without full deserialization.
     *              Maps to the error_code field returned by the eStamp vendor (e.g. SH-145, DS-226).
     * @param eStampResponse The eStamp response JSON string
     * @return String The vendor error code, or null if absent
     */
    public static String extractEStampErrorCode(String eStampResponse) {
        return extractFieldFromJSON(eStampResponse, 'error_code');
    }
}