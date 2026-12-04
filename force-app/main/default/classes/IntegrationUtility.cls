/**
* @author        Joshna Palla
* @date          09/08/2022
* @description   Utility class that provides methods for encryption & header generation
* Modification Log:
  --------------------------------------------------------------------------------------------
  Developer            Date            Description
  --------------------------------------------------------------------------------------------
  Joshna Palla         09/08/2022      Initial Version
  Suresh Kumar V       15/08/2022     Updated to support blob request
*/
public with sharing class IntegrationUtility {
    
    ResponseWrapper responseInstance;
    public RequestWrapper requestInstance;
    boolean skipDML = false;
    
    String loanApplicationSFId; 
    String LoanApplicationId;
    public Boolean performLstResponseWrapper = true;
    public Static List<ResponseWrapper> lstResponseWrapper = new List<ResponseWrapper>();
    private Static String LOG_WITH_REQUEST_RESPONSE = 'Log with Request and Response';
    private Static String LOG_WITH_REQUEST = 'Log with Request';
    private Static String LOG_WITH_RESPONSE = 'Log with Response';
    private Static String NO_LOGS = 'No Logs';

    /**
    * @description constructor
    **/
    public IntegrationUtility(){
        responseInstance = new ResponseWrapper();
        requestInstance = new RequestWrapper();
    }
    
    /**
    * @description constructor with argument
    * @param integrationMasterName
    **/
    public IntegrationUtility(String integrationMasterName){
        this();
                List<Integration_Master__c> masterList = IntegrationService.getIntegrationMaster(integrationMasterName);
                if(masterList.isEmpty()){
            throw new GenericException('Master record not found with name '+integrationMasterName);
        }
        initializeRequest(masterList[0]);
    }
    
    /**
    * @description constructor accepting the integration master record
     * @param integrationMaster
    **/
    public IntegrationUtility(Integration_Master__c integrationMaster){
        this();
        if(integrationMaster == null){
            throw new GenericException('Master record is null ');
        }
        initializeRequest(integrationMaster);
    }

     /**
    * @description To initialize the values based
    * @param masterRecord
    **/
    private void initializeRequest(Integration_Master__c masterRecord){
        requestInstance.masterRecord = masterRecord;
        requestInstance.method = masterRecord.Http_Method__c;
        requestInstance.contentType = masterRecord.Content_Type__c;
        requestInstance.endpointURL = masterRecord.End_Point_URL__c;
        requestInstance.captureRequestInAttachment = masterRecord.Capture_Request_In_File__c;
        requestInstance.captureResponseInAttachment = masterRecord.Capture_Response_In_File__c;
        requestInstance.timeOut = masterRecord.Timeout__c != null ? Integer.Valueof(masterRecord.Timeout__c): null;
        requestInstance.logLevel = masterRecord.Log_Level__c;
    }

     /**
    * @description To set skip DML
    **/
    public void deferDML(){
        skipDML = true;
    }
    /*******************************************************************************************************
    * @description This method is to perform an initiate callout
    * @param requestInstance
    * @return ResponseWrapper
    */
    public ResponseWrapper initiateCallout(RequestWrapper requestInstance) {
        this.requestInstance = requestInstance;
        return initiateCallout();
    }
    
    /*******************************************************************************************************
    * @description This method is to perform an initiate callout
    * @return ResponseWrapper
    */

    public ResponseWrapper initiateCallout() {
        if (requestInstance.masterRecord == null) {
            throw new HandledException('Integration Master details are mandatory for initiating an interface');
        }
        if (String.isBlank(requestInstance.method)) {
            throw new HandledException('Method is mandatory for initiating an interface');
        }
        if (String.isBlank(requestInstance.endpointURL) && String.isBlank(requestInstance.masterRecord.End_Point_URL__c)) {
            throw new HandledException('Endpoint URL is mandatory. Update these details in master or in the input parameters');
        }
           
        HTTPResponse response;
        Boolean isBlobRequest = false;
        Integration_Checklist__c checklistRecord = requestInstance.checklistRecord;
        checklistRecord.Is_Latest__c = true;
        if(requestInstance.masterRecord.Name != GlobalConstants.LEEGALITY_ESIGN_DOCUMENT_API)
            checklistRecord.Integration_Master__c = requestInstance.masterRecord.Id;
        try {
            HttpRequest request = new HttpRequest();
            request.setMethod(requestInstance.method);
            if(requestInstance.masterRecord != null){
                requestInstance.logLevel = requestInstance.masterRecord.Log_Level__c;
                requestInstance.timeOut = requestInstance.masterRecord.Timeout__c != null ? 
                    					  Integer.Valueof(requestInstance.masterRecord.Timeout__c): null;
                if(requestInstance.timeOut != null){
            		request.setTimeout(requestInstance.timeOut);
                }
            }
            if(String.isNotBlank(requestInstance.endpointURL)){
                request.setEndPoint(requestInstance.endpointURL);
            }else{
                request.setEndPoint(requestInstance.masterRecord.End_Point_URL__c);
            }
            
            if (String.isNotBlank(requestInstance.contentType)) {
                request.setHeader('content-type', requestInstance.contentType);
            }

            loanApplicationId = Utility.storeAndGetLoanApplicationId(requestInstance.checklistRecord.Loan__c);
            if (String.isNotBlank(loanApplicationId)){
                     request.setHeader('x-session-id', loanApplicationId);
            }  
            if(requestInstance.headersMap != null && !requestInstance.headersMap.isEmpty())        
            {
                for(String header : requestInstance.headersMap.keySet() ) 
                {                        
                    request.setHeader( header, requestInstance.headersMap.get(header));
                }
            }          
            if(requestInstance.request != null) {
                // check if encryption rquired is true
                System.debug('requestInstance.masterRecord.Encryption_Setting__c' + requestInstance.masterRecord.Encryption_Setting__c);
                if(requestInstance.masterRecord.Encryption_Required__c ){
                    if(requestInstance.externalSystem == GlobalConstants.APIGEE_EXTERNAL_SYSTEM_NAME){
                        String encryptedRequest;
                        
                        if(checklistRecord.Stop_Retry__c == true){
                        	encryptedRequest = requestInstance.request;
                        }else{
                        	encryptedRequest = EncryptionUtility.encryptAPIGeePayloadManagedIV(requestInstance.request, 
                                                                                        requestInstance.masterRecord.Encryption_Setting__c);
                        }
                        requestInstance.request = '{ "requestEncryptedData":"'+encryptedRequest+'"}';
                    }else{
                        requestInstance.request = EncryptionUtility.encryptRequest(requestInstance.request,
                                                                         requestInstance.masterRecord.Encryption_Setting__c);
                    }
                }
                System.debug('requestInstance.request Enc - '+requestInstance.request);
                request.setBody(requestInstance.request);
            }
            if(requestInstance.requestBlob != null) {            
                request.setBodyAsBlob(requestInstance.requestBlob);
                isBlobRequest = true;
            }
            checklistRecord.End_Point__c = requestInstance.endpointURL?.left(255);
            checklistRecord.Request_Initiated_At__c = System.now();
            if (requestInstance.captureRequestInAttachment) {
                checklistRecord.Is_Request_In_Attachment__c = true;
            } else {
                checklistRecord.Request__c = requestInstance.request;
            }
                System.debug('SVK Reached here while initiating');
            Http http = new Http();
            if(requestInstance.masterRecord.Is_Mocked_Response__c){
                response = new HttpResponse();
                response.setStatusCode(Integer.Valueof(requestInstance.masterRecord.Success_Code__c));
                if(requestInstance.masterRecord.Mock_Response__c != null){
                	response.setBody(requestInstance.masterRecord.Mock_Response__c);
                    System.debug('SVK Setting mock body :'+response);
                }
            }
            else{
                    System.debug(LoggingLevel.DEBUG,'request.getBody : ' + request.getBody());
                    System.debug(LoggingLevel.DEBUG,'request.getEndpoint : ' + request.getEndpoint());
                    System.debug(LoggingLevel.DEBUG,'request.getMethod : ' + request.getMethod());
                    System.debug(LoggingLevel.DEBUG,'request.getHeader : ' + request.getHeader('Content-Type'));
                response = http.send(request);
                checklistRecord.Http_Status_Code__c = String.valueof(response.getStatusCode());
                
            }
            if(response.getStatus() == 'OK' || response.getStatusCode() == requestInstance.masterRecord.Success_Code__c  ){
                checklistRecord.Status__c = 'Completed';
            }
            else{
                //response = new HTTPResponse();
                //response.setBody('{"status":"success","message":"Saved Successfully"}');
                    checklistRecord.Status__c = 'Failed'; // trigger layer uses callback service to set this to failed if response is not intact
            }
            
        } catch(CalloutException ex) {
            // no logging required here because we're already capturing this in Integration Checklist
            checklistRecord.Status__c = 'Failed';
            responseInstance.calloutErrorMessage = ex.getMessage(); // MT-18911: exposed to handlers, no behaviour change
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.valueOf('High'));
            throw ex;
        }
        finally{
            checklistRecord.Response_Received_At__c = System.now();
            if (requestInstance.captureResponseInAttachment) {
                checklistRecord.Is_Response_In_Attachment__c = true;
            } else {
                checklistRecord.Response__c = response != null? response.getBody(): '';
            }
            
            if(!skipDML && requestInstance.logLevel != NO_LOGS){
                upsert as system checklistRecord;
            }
            responseInstance.checklistRecord = checklistRecord;
            responseInstance.masterRecord = requestInstance.masterRecord;
            
            if(response != null){
                
                responseInstance.statusCode = response.getStatusCode();
                if(requestInstance.masterRecord.Encryption_Required__c ){
                    if(requestInstance.externalSystem == GlobalConstants.APIGEE_EXTERNAL_SYSTEM_NAME){
                        String plainResponse = response.getBody();
                        try{
                        Map<String, Object> responseMap =  (Map<String, Object>)JSON.deserializeUntyped(response.getBody());
                        plainResponse = EncryptionUtility.decryptAPIGeePayloadManagedIV((String)responseMap.get('responseEncryptedData'), 
                                                                                        requestInstance.masterRecord.Encryption_Setting__c);     
                    

                        }
                        Catch(Exception ex){
                            system.debug('Parse Error'+ex.getmessage());
                        }
                        responseInstance.response = plainResponse;
                        //system.debug('plainResponse: '+plainResponse);
                    }else{
                        responseInstance.response = EncryptionUtility.decryptRequest(response.getBody(),
                                                                         			requestInstance.masterRecord.Encryption_Setting__c);
                    }
                }
                else{
                    system.debug('Initial Size--->'+Limits.getHeapSize());
                    responseInstance.response = response.getBody();
                    responseInstance.responseAsBlob = response.getBodyAsBlob();
                }
                
                //System.debug(LoggingLevel.DEBUG,'responseInstance.response : ' + responseInstance);
                /*if(retryStatusCodes.contains(responseInstance.statusCode)){
                	responseInstance.needRetry = true;
            	}*/
                    
                    if (requestInstance.captureRequestInAttachment || requestInstance.captureResponseInAttachment) {
                    Id userId = UserInfo.getUserId();
                    String networkId = NULL;

                    // Fetch the Network Id for the given user
                        NetworkMember[] networkMemberData = [SELECT NetworkId FROM NetworkMember WHERE MemberId = :userId and Member.UserType != 'Standard'];
                        
                    if(networkMemberData != null && !networkMemberData.isEmpty()){
                        networkId = networkMemberData[0].NetworkId;
                    }
                        List<ContentVersion> calloutDetails = new List<ContentVersion>();
                        if (requestInstance.captureRequestInAttachment && New Set<String>{LOG_WITH_REQUEST_RESPONSE, LOG_WITH_REQUEST}.contains(requestInstance.logLevel)) {
                            calloutDetails.add(new ContentVersion(VersionData = (isBlobRequest ? requestInstance.requestBlob : Blob.valueOf(requestInstance.request)), Title = 'Request', Document_Type__c = 'Callout Request', PathOnClient = 'Request.txt', FirstPublishLocationId = checklistRecord.Id, NetworkId = networkId));
                        }
                        if (requestInstance.captureResponseInAttachment && New Set<String>{LOG_WITH_REQUEST_RESPONSE, LOG_WITH_RESPONSE}.contains(requestInstance.logLevel)) {
                            calloutDetails.add(new ContentVersion(VersionData = Blob.valueOf(response.getBody()), Title = 'Response', Document_Type__c = 'Callout Response', PathOnClient = 'Response.txt', FirstPublishLocationId = checklistRecord.Id, NetworkId = networkId));
                        }
                        if(skipDML){
                            responseInstance.versionList.addall(calloutDetails);
                        }
                        else if(calloutDetails.size() > 0){
                            upsert as system calloutDetails;
                        }
                        
                }                 
            } 
        }
        if(responseInstance != null && skipDML == true && performLstResponseWrapper == true){
            lstResponseWrapper.add(responseInstance);
        } else if(performLstResponseWrapper == false){
            requestInstance = null; 
        }
        return responseInstance;
    }
    
    /*******************************************************************************************************
    * @description This method is to wrapper class for Response
    * @param N/A
    * @param N/A
    * @return N/A
    */

    public class ResponseWrapper {
        public String response;
        public Blob responseAsBlob;
        public Integer statusCode;
        public Integration_Checklist__c checklistRecord;
        public Integration_Master__c masterRecord;
        public List<ContentVersion> versionList;
        public boolean isSuccess;
        public boolean needRetry;
        public String calloutErrorMessage; // MT-18911: CalloutException message (timeout, unreachable endpoint)

        /**
         * @description wrapper constructor
         */
        public ResponseWrapper(){
            versionList = new List<ContentVersion>();
            isSuccess = false;
            needRetry = false;
        }
        
    }
    
   /*******************************************************************************************************
    * @description This method is to wrapper class for Request
    * @param N/A
    * @param N/A
    * @return N/A
    */
    
    public class RequestWrapper {
        public String request;
        public Blob requestBlob;
        public Map<String,String> headersMap;        
        public String contentType;
        public Integer timeOut;
        public String method;
        public String logLevel = NO_LOGS;
        public Integration_Master__c masterRecord;
        public Boolean captureResponseInAttachment = false;
        public Boolean captureRequestInAttachment = false;
        // use this when URL should include request parameters. If this is not set, the method will use URL in master
        public String endpointURL;
        public String externalSystem = GlobalConstants.APIGEE_EXTERNAL_SYSTEM_NAME;
        public Integration_Checklist__c checklistRecord;
        public RequestWrapper()
        {
            headersMap = new Map<String, String>();
        }
    }
    
    //Addedby Pragya
	/*public class UserDetail {
		public String userCode;
		public Integer branchId;
	}
	public RequestHeader requestHeader;
	public String applicationFileNumber;
	public String requestChannel;
	public class RequestHeader {
		public Integer tenantId;
		public UserDetail userDetail;
	}*/
    //End
    /**
    * @description To perform DML operations
    */
    public void save(){
        if(responseInstance != null  && responseInstance.checklistRecord !=null && requestInstance.logLevel != NO_LOGS){
            upsert as system responseInstance.checklistRecord;
            for(ContentVersion version: responseInstance.versionList){
                version.FirstPublishLocationId = responseInstance.checklistRecord.id;
            }
            if(responseInstance.versionList.size() > 0){
                insert as system responseInstance.versionList;
                responseInstance.versionList = new List<ContentVersion>();
            }
        }
    }

     /**
    * @description To create integration checklist records in a bulkified manner. The creation of Integration checklist is currently not bulkified.
    * @param lstIntegChecklist
    */   
    
    public static void createChecklist() {
        Map<String, Integration_Checklist__c> upsertMapIC = new Map<String, Integration_Checklist__c>();
        Map<String, List<ContentVersion>> insertMapCVList = new Map<String, List<ContentVersion>>();
        List<ContentVersion> cvList = new List<ContentVersion>();

        if(lstResponseWrapper != null && lstResponseWrapper.size() > 0){
            for(ResponseWrapper responseWrapperRec : lstResponseWrapper){
                if(responseWrapperRec.checklistRecord != null && responseWrapperRec.masterRecord.Log_Level__c != NO_LOGS){
                    upsertMapIC.put(responseWrapperRec.checklistRecord.Reference_ID__c, responseWrapperRec.checklistRecord);
                }
                if(responseWrapperRec.versionList.size() > 0){
                    insertMapCVList.put(responseWrapperRec.checklistRecord.Reference_ID__c, responseWrapperRec.versionList);
                }
            }
            if(!upsertMapIC.values().isEmpty()){
                Database.upsert(upsertMapIC.values(),false, AccessLevel.SYSTEM_MODE);
            }
            if(!insertMapCVList.keySet().isEmpty()){
                List<ContentVersion> tempContentVersionList = new List<ContentVersion>();
                for(String tempMapKey : insertMapCVList.keySet()){
                    tempContentVersionList = insertMapCVList.get(tempMapKey);
                    for(ContentVersion tempContentVersion : tempContentVersionList){
                        tempContentVersion.FirstPublishLocationId = upsertMapIC.get(tempMapKey).Id;
                        cvList.add(tempContentVersion);
                    }
                }
            }
            if(!cvList.isEmpty() && cvList.size() > 0){
                insert as system cvList;
            }
        }
    }
}