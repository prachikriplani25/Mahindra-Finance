/**========================================================================================
* @author Apoorva Agrawal
* @date 24/04/2023
* @description EsignResponseWrapper class for Esign
*/
public inherited sharing class ESignResponseWrapper {
    public String status;
    public String message;
    public String docket_id;
    public List<SignerInfo> signer_info;
    public String api_response_id;
    public Datetime response_time_stamp;

    /*******************************************************************************************************
    * @description SignerInfo array
    */
    public class SignerInfo {
        public String signer_ref_id;
        public String signer_id;
        public String document_id;
        public String reference_doc_id;
        public String status;
    }
    
     /*******************************************************************************************************
    * @description This method is for parsing
    * @param json string
    * @return EsignResponseWrapper
    */
    
       public static EsignResponseWrapper parse(String json) {
        return (EsignResponseWrapper) System.JSON.deserialize(json, EsignResponseWrapper.class);
    }
}