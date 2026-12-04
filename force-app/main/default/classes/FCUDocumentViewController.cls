/**========================================================================================
* @name FCUDocumentViewController
* @description Controller for FCUDocumentView VFP
* @date [19/1/2024]
* @author Mukund Mundada 
===========================================================================================*/
public class FCUDocumentViewController {
    /**
* @description To get Document
* @param downloadURL
* @param jWTToken
* @return String 
**/
    @RemoteAction
    public static String getDocument(String downloadURL, String jWTToken){
        HttpRequest req = new HttpRequest();
        req.setEndpoint(downloadURL + '&jwt=' + JWTToken);
        req.setMethod('GET');
        
        // Specify the required user name and password to access the endpoint
        // As well as the header and header information
        
        //req.setHeader('jwt', JWTToken);
        // Create a new http object to send the request object
        // A response object is generated as a result of the request  
        Http http = new Http();
        HTTPResponse res = http.send(req);
        return EncodingUtil.base64Encode(res.getBodyAsBlob());
    }
    
  /**
* @description To get JWT Token
* @param documentId
* @return String 
**/
   @RemoteAction
    public static String getJWTToken(String documentId){
        IntegrationUtility.ResponseWrapper response = JWTTokenIntegrationHandler.getJWTToken(documentId);
        return Response.checkListrecord.Response__c;
    } 
}