/**
** @authors:  Jerry Huang & Bobby White   
** @company:  Salesforce.com
** @description   Custom Auth Provider for Apigee API Gateway
** implements the Client Credentials flow which is intended for server-to-server integrations.
** Test class : 
**
*/
public with sharing class APIGeeAuthProvider extends Auth.AuthProviderPluginClass{

    public static final String RESOURCE_CALLBACK = '/services/authcallback/';
    public static final String DEFAULT_TOKEN_TYPE = 'BearerToken';
    public static final String ENCODING_XML = 'application/x-www-form-urlencoded;charset=UTF-8';
    public static final String ENCODING_JSON = 'application/json';
    public static final String DUMMY_CODE = '999';
    public static final String DOUBLEQUOTE = '"';

    // This class is dependant on this Custom Metadata Type created to hold custom parameters
    public static final String CUSTOM_MDT_NAME = 'Apigee_Auth_Provider__mdt'; 
    public static final String CMT_FIELD_CALLBACK_URL = 'Callback_URL__c';
    public static final String CMT_FIELD_PROVIDER_NAME = 'Auth_Provider_Name__c';
    public static final String CMT_FIELD_AUTHTOKEN_URL = 'Access_Token_URL__c';
    public static final String CMT_FIELD_CLIENT_ID = 'Client_Id__c';
    public static final String CMT_FIELD_CLIENT_SECRET = 'Client_Secret__c';
    public static final String CMT_FIELD_USE_JSON = 'Use_JSON_Encoding__c';
    public static final String CMT_FIELD_SCOPE = 'Scope__c';

    public static final String GRANT_TYPE_PARAM = 'grant_type';
    public static final String CLIENT_ID_PARAM = 'client_id';
    public static final String CLIENT_SECRET_PARAM = 'client_secret';
    public static final String SCOPE_PARAM = 'scope';
    public static final String GRANT_TYPE_CLIENT_CREDS = 'client_credentials';


    /**
    ** @description  : Added Constructor purely for debugging purposes to have visibility as to when the class
    ** is being instantiated.
    **/
    public ApigeeAuthProvider() {
        super();
    }
    
    
    /**
    ** @description : Name of custom metadata type to store this auth provider configuration fields
    **    This method is required by its abstract parent class.
    ** @return : custom metadata name
    **/
    public String getCustomMetadataType() {
        return CUSTOM_MDT_NAME;
    } 
    
    /**
    * @description Initiate callback. No End User authorization required in this flow so skip straight to the Token request.
    * The interface requires the callback url to be defined. 
    * Eg: https://test.salesforce.com/services/authcallback/<authprovidername>
    * @param config of config 
    * @param stateToPropagate
    * @return pagereference
    **/
    public PageReference initiate(Map<string,string> config, String stateToPropagate) {

        final PageReference pageRef = new PageReference(getCallbackUrl(config)); //NOSONAR
        pageRef.getParameters().put('state',stateToPropagate);
        pageRef.getParameters().put('code',DUMMY_CODE); // Empirically found this is required, but unused
     
        return pageRef;
    } 

    /**
    * @description : This method composes the callback URL automatically UNLESS it has been overridden through Configuration.
    *  Normally one should not override the callback URL, but it's there in case the generated URL doesn't work.
    * @param config
    * @return String
    **/
    private String getCallbackUrl(Map<string,string> config) {
        // https://{salesforce-hostname}/services/authcallback/{urlsuffix}
        final String overrideUrl = config.get(CMT_FIELD_CALLBACK_URL);
        final String generatedUrl = URL.getSalesforceBaseUrl().toExternalForm() + RESOURCE_CALLBACK + config.get('Auth_Provider_Name__c');

        return String.isEmpty(overrideUrl) ? generatedUrl : overrideUrl;
    }
    
    /**
    * @description Handle callback (from initial loop back "code" step in the flow).
    * In the Client Credentials flow, this method retrieves the access token directly.
    * Required by parent class.
    * Error handling here is a bit painful as the UI never displays the exception or error message 
    * supplied here.  The exception is thrown for Logging/Debugging purposes only. 
    * @param config  
    * @param state
    * @return AuthProviderTokenResponse
    */
    public Auth.AuthProviderTokenResponse handleCallback(Map<string,string> config, Auth.AuthProviderCallbackState state ) {
        final TokenResponse response = retrieveToken(config);

        if (response.isError()) {
            throw new TokenException(response.getErrorMessage());
        }
        return new Auth.AuthProviderTokenResponse(config.get(CMT_FIELD_PROVIDER_NAME)
                                                  , response.access_token
                                                  , config.get(CMT_FIELD_CLIENT_SECRET) // No Refresh Token
                                                  , state.queryParameters.get('state'));
    } 
    

    /**
    * @description Refresh is required by the parent class and it's used if the original Access Token has expired.
    *    In the Client Credentials flow, there is no Refresh token, so its implementation is exactly the
    *    same as the Initiate() step.
    * @param config  
    * @param refreshToken token
    * @return OAuthRefreshResult
    */
    public override Auth.OAuthRefreshResult refresh(Map<String,String> config, String refreshToken) {

        final TokenResponse response = retrieveToken(config);
        return new Auth.OAuthRefreshResult(response.access_token, response.token_type);
    }

       
    /**
    @description getUserInfo is required by the Parent class, but not fully supported by this provider.
        Effectively the Client Credentials flow is only useful for Server-to-Server API integrations
        and cannot be used for other contexts such as a Registration Handler for Communities.
    * @param config
    * @param response
    * @return UserData
    **/
    public Auth.UserData getUserInfo(Map<string,string> config, Auth.AuthProviderTokenResponse response) {

        final TokenResponse token = retrieveToken(config);

        final Auth.UserData userData = new Auth.UserData(
              token.application_name // identifier
            , null // firstName
            , null // lastName
            , null // fullName
            , token.developer_email // email
            , null // link
            , token.developer_email // userName
            , null  //locale
            , config.get(CMT_FIELD_PROVIDER_NAME) //provider
            , null // siteLoginUrl
            , new Map<String,String>());


        return userData;
    }
    
    /**
    * @description Private method that gets the Auth Token using the Client Credentials Flow.
    * @param config
    * @return tokenResponse obj
    */
     private TokenResponse retrieveToken(Map<String,String> config) {
         
        final Boolean useJSONEncoding = Boolean.valueOf(config.get(CMT_FIELD_USE_JSON));
        
        final HttpRequest req = new HttpRequest();

        final PageReference endpoint = new PageReference(config.get(CMT_FIELD_AUTHTOKEN_URL)); //NOSONAR -- Protected by RemoteSite Setting
        if (!useJSONEncoding) { // Including the Query String breaks JSON encoded OAuth
            endpoint.getParameters().put('grant_type',GRANT_TYPE_CLIENT_CREDS);            
        }

        // Determine whether or not to use JSON encoding
        final String encoding = useJSONEncoding ? ENCODING_JSON : ENCODING_XML;
        final String encodedParams = encodeParameters(config,encoding);
        //System.debug('Body:' + encodedParams);

        req.setEndpoint(endpoint.getUrl()); 
        req.setHeader('Content-Type',encoding); 
        req.setMethod('POST'); 
        req.setBody(encodedParams);

        final HTTPResponse res = new Http().send(req); 

        System.debug(System.LoggingLevel.DEBUG, 'Token Response Status: ' + res.getStatus() + ' ' + res.getStatusCode());
        final Integer statusCode = res.getStatusCode();

        if ( statusCode == 200) {
            TokenResponse token =  deserializeToken(res.getBody());
            // Ensure values for key fields
            token.token_type = (token.token_type == null) ? DEFAULT_TOKEN_TYPE : token.token_type;
            return token;

        } else  {
            return deserializeToken(res.getBody());
        }

    }
    
    /**
    * @description deserialise response and return token
    * @param responseBody body
    * @return tokenResponse obj
    */
    @testVisible
    private TokenResponse deserializeToken(String responseBody) {
        
        // use default parsing for everything we can.
        TokenResponse parsedResponse = (TokenResponse) System.JSON.deserialize(responseBody, TokenResponse.class);
        // explicitly parse out the developer.email property because it's an illegal identifier
        Map<String,Object> props = (Map<String,Object>) System.JSON.deserializeUntyped(responseBody);
        parsedResponse.developer_email = (String) props.get('developer.email');
       
        return parsedResponse;
    }

    /**
    * @description Conditionally encode parameters as URL-style or JSON
    * @param config parameters
    * @param encoding
    * @return string
    */
    @testVisible
    private String encodeParameters(Map<String,String> config, String encoding) {

        // Pull out the subset of configured parameters that will be sent
        Map<String,String> params = new Map<String,String>();
        params.put(GRANT_TYPE_PARAM,GRANT_TYPE_CLIENT_CREDS);
        params.put(CLIENT_ID_PARAM, config.get(CMT_FIELD_CLIENT_ID));
        params.put(CLIENT_SECRET_PARAM, config.get(CMT_FIELD_CLIENT_SECRET));
        final String scope = config.get(CMT_FIELD_SCOPE);
        if (!String.isEmpty(scope)) {
            params.put(SCOPE_PARAM,scope);
        }

        return encoding == ENCODING_JSON ? encodeAsJSON(params) : encodeAsURL(params);
    }

    /**
    * @description encodes parameters as json
    * @param params key value pair
    * @return json of parameters
    */
    private String encodeAsJSON(Map<String,String> params) {
        String output = '{';
        for (String key : params.keySet()) {
            output += (output == '{' ? '' : ', ');
            output += DOUBLEQUOTE + key + DOUBLEQUOTE + ':';
            output += DOUBLEQUOTE + params.get(key) + DOUBLEQUOTE;
        }
        output += '}';
        return output;
    }

    /**
    * @description encodes parameters for url
    * @param params key value pair
    * @return encoded string with url parameters
    */
    private String encodeAsURL(Map<String,String> params) {
        String output = '';
        for (String key : params.keySet()) {
            output += (String.isEmpty(output) ? '' : '&');
            output += key + '=' + params.get(key);
        }
        return output;
    }

    /**
     * @description TokenResponse wrapper
     */
    public class TokenResponse {
        public String refresh_token_expires_in {get;set;}
        public String api_product_list {get;set;}
        public List<String> api_product_list_json {get;set;}
        public String organization_name {get;set;}
        public String developer_email {get;set;}
        public String token_type {get;set;}
        public String issued_at {get;set;}
        public String client_id {get;set;}
        public String access_token {get;set;}
        public String application_name {get;set;}
        public String scope {get;set;}
        public String expires_in {get;set;}
        public String refresh_count {get;set;}
        public String status {get;set;}

        // Apigee Edge -- hosted version uses these fields for error handling
        public String ErrorCode {get; set;}
        public String Error {get; set;}

        // Apigee on premise version uses this Field for error handling
        public Fault fault {get; set;}

        /**
        * @description Is Error method
        * @author Rohit Goel | 07-21-2023 
        * @return Boolean 
        **/
        public Boolean isError() {
            return Error != null || fault != null;
        }

        /**
        * @description get error message
        * @return error message
        */
        public String getErrorMessage() {
            if (Error != null) {
                return ErrorCode;
            }

            if (fault != null) {
                // Substitute the error code to compose
                return fault.faultString.replace('{0}',fault.detail.errorcode);
            }
            return null;
        }
    }
    /**
     * @description Fault wrapper
     */
    public class Fault {
        public String faultstring {get;set;}
        public Detail detail {get;set;}
    }
    
     /**
     * @description Detail wrapper
     */
    public class Detail {
        public String errorcode {get;set;}
    }

    /**
    * @description Custom exception type so we can wrap and rethrow
    **/
    public class TokenException extends Exception {

    }
}