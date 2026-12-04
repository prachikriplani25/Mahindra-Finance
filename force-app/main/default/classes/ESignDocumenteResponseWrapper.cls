/**
** @author        Abdul
** @date          05/07/2023
** @description   This class is used to parse the ESignDocument response
** Test class : ESignDocumentRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            05/07/2023     UDBTEY-1530    Initial Version
**
*/
public with sharing class ESignDocumenteResponseWrapper {
    public String status;
	public String error;
	public String error_code;
	public String message;
    public List<DocketInfo> docket_info;

    /**
	** @description   DocketInfo class 
    */
	public class DocketInfo {
		public String content;
		public String content_type;
		public String document_id;
	}

	/** 
	* @description  To parse the string into wrapper
	* @param json
	* @return ESignDocumenteResponseWrapper
    */
	public static ESignDocumenteResponseWrapper parse(String json) {
		return (ESignDocumenteResponseWrapper) System.JSON.deserialize(json, ESignDocumenteResponseWrapper.class);
	}
}