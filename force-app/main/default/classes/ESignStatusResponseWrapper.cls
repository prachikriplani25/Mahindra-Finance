/**
** @author        Abdul
** @date          04/07/2023
** @description   This class is used to parse the response for Esign Status
** Test class : ESignStatusRestServiceHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            04/07/2023     UDBTEY-1530    Initial Version
**
*/
public with sharing class ESignStatusResponseWrapper {
    public String status;
    public List<SignerInfo> signer_info;

    /*******************************************************************************************************
    * @description SignerInfo array
    */
    public class SignerInfo {
        public String signer_id;
        public String signature_sequence;
        public String status;
        public String signed_at;
    }

     /*******************************************************************************************************
    * @description This method is for parsing
    * @param json string
    * @return ESignStatusResponseWrapper
    */
    
    public static ESignStatusResponseWrapper parse(String json) {
        return (ESignStatusResponseWrapper) System.JSON.deserialize(json, ESignStatusResponseWrapper.class);
    }
}