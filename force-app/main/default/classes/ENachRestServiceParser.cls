/**
 * @description       : This class is used as JSON Parser for ENachRestServiceParser class
 * @author            : Pragya Awasthi 
 * @group             : 
 * @last modified on  : 05-31-2023
 * @last modified by  : Pragya Awasthi 
**/
public without sharing class ENachRestServiceParser {
    
    public String applicantId;
    public String bankDetailId;
    public String achMode;
 
    /**
    * @description Function created to parse the json
    * @author Rohit Goel | 07-21-2023 
    * @param json 
    * @return ENachRestServiceParser 
    **/
    public static ENachRestServiceParser parse(String json) {    
        return (ENachRestServiceParser) System.JSON.deserialize(json, ENachRestServiceParser.class);     
    }
}