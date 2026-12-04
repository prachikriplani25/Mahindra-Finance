/**
   * @description Response Wrapper for Estamp
   */
public with sharing class EStampResponseWrapper {
    
    
    public String status;
    public String content;
    public String reference_id;
    public String transaction_id;
    public String message;
    public String error_code;
    public List<List<String>> stamp_paper_number;
    
    /**
     * @description Returns the parsed JSON
     * @param  json structure to parse
     * @return response wrapper
     */
    public static EStampResponseWrapper parse(String json) {
        return (EStampResponseWrapper) System.JSON.deserialize(json, EStampResponseWrapper.class);
    }
    
}