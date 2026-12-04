/**
** @author        Abdul
** @date          18/05/2025
** @description   This class is used as JSON Parser for DocumentRestServiceHandler class
** Modification Log:
** Test class : FOSIntegrationRestServiceTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain          18/05/2023      UDBTEY-1186      Initial Version
**
*/
public class DocumentRestServiceParser {
     public String applicationId;
     public String documentChecklistId;
     public String eSignType;
     public Integer isCloudSignOnly;
    
     /*******************************************************************************************************
    * @description Returns the prased JSON
    * @param  json structure to parse
    * @return DocumentRestServiceParser
    */
     public static DocumentRestServiceParser parse(String json) {    
        
		return (DocumentRestServiceParser) System.JSON.deserialize(json, DocumentRestServiceParser.class);     
	}

}