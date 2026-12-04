/**
   * @description This class is used as JSON Parser for ESignJsonParser class
   */
public class ESignJsonParser {

	public String status;
	public String document_id;
	public String documentId;
	public String documentStatus;
	public Signer_info signer_info;
	public String docket_id;
	public String completed_at;
	public Custom custom;
	public String file_content;
	public List<String> files;
	public List<String> tiff_data;
	public String error;
	public String error_code;
    
    public class ESignFullJsonParser{
        public String status;
        public String document_id;
        public List<Signer_info> signer_info;
        public String docket_id;
        public Custom custom;
        public String file_content;
        public List<String> tiff_data;
    }

/**
* @description Signer_info array
*/    
	public class Signer_info {
		public String name;
		public String City;
		public String vehicle;
		public String Segment;
		public String signer_id;
		public String signer_reference_id;
		public String status;
	}

/**
* @description Wrapper for Custom
*/
	public class Custom {
		public String parameter_name;
	}

		    /*******************************************************************************************************
   * @description Returns the parsed JSON
   * @param  json structure to parse
   * @return ESignJsonParser
   */
	public static ESignJsonParser parse(String json) {
        
        System.debug(LoggingLevel.INFO, 'jsonData *** ' + json);
        System.debug(LoggingLevel.INFO, 'Parseed Response *** ' + System.JSON.deserialize(json, ESignJsonParser.class));
        
		return (ESignJsonParser) System.JSON.deserialize(json, ESignJsonParser.class);
        
	}
    
    	    /*******************************************************************************************************
   * @description Returns the parsed JSON
   * @param  json structure to parse
   * @return ESignJsonParser
   */
	public static ESignFullJsonParser parseEsignCallback(String json) {
        
        System.debug(LoggingLevel.INFO, 'jsonData *** ' + json);
        System.debug(LoggingLevel.INFO, 'Parseed Response *** ' + System.JSON.deserialize(json, ESignFullJsonParser.class));
        
		return (ESignFullJsonParser) System.JSON.deserialize(json, ESignFullJsonParser.class);
        
	}
}