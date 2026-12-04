/**
** @author        Ashok
** @date          01/06/2023
** @description   This class is used as JSON Parser for PennyDropRestServiceHandler class
** Modification Log:
** Test class : PennyDropRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Ashok Reddy          01/06/2023      UDBTEY-1341     Initial Version
**
*/
public class PennyDropInitiateJsonParser {
    public String applicantId;
    public String bankDetailId;

    /**
    * @description : To parse the JSON
    * @param  json
    * @return : PennyDropInitiateJsonParser
    */
    public static PennyDropInitiateJsonParser parse(String json) {    
        
		return (PennyDropInitiateJsonParser) System.JSON.deserialize(json, PennyDropInitiateJsonParser.class);     
	}
}