/**
** @author        
** @date          12/06/2023
** @description   This class is used to generate custom api response in defined pattern
** Test class : 
**
*/
public class CustomAPIResponse {
    
    public class custom_parameter{
        public string appName;
        
        public custom_parameter(string appName){
            if(String.isBlank(appName)){
                this.appName = '';
            }else{
                this.appName = appName;
            }
        }
    }

    // Status of the API i.e. either Success or Failure
    public string status;
    
    // integration checklist reference id field
    public string refId;
    
    // This is used to send sector
    public string sector;

    // Response messages or list of data 
    public Data data;

    // Error Code
    public string errorCode;

    // List of error messages
    public List<String> errorMessages;
    
    //To Send NULLs or NOT
    public  static Boolean sendNullsOrNot=true; //To Send NULLs or NOT   
    
    public custom_parameter custom_parameter;
    
    /** 
    * @description Constructor for success response
    * @param status : Success
    * @param data  list of records
    */
    public CustomAPIResponse(string status, Data data){
        this.status = status;
        this.data = data;
    }

    /** 
    * @description Constructor for success response
    */
    public CustomAPIResponse(){

    }

   /** 
    * @description Constructor for failure response
    * @param status : Failure
    * @param errorCode : error code
    * @param errorMessages  list of error message
    */
    public CustomAPIResponse(string status, String errorCode, List<String> errorMessages){
        this.status = status;
        this.errorCode = errorCode;
        this.errorMessages = errorMessages;
    }
    
    /** 
    * @description Constructor for failure response
    * @param status : Failure
    * @param errorCode : error code
    * @param data 
    */
    public CustomAPIResponse(string status, String errorCode, Data data){
        this.status = status;
        this.errorCode = errorCode;
        this.data = data;
        API_Response_Mapping__mdt mapping = API_Response_Mapping__mdt.getInstance(errorCode);
        if(mapping == null){
            throw new GenericException('Error Mapping not defined');
        }
        else{
            this.errorMessages = new List<String>{mapping.Error_Message__c};
        }
    }
    
    /** 
    * @description this method return json of the current CustomAPIResponse
    * @return json of CustomAPIResponse
    */
    public override String toString(){
                return JSON.serialize(this, CustomAPIResponse.sendNullsOrNot);
    }
     /** 
    * @description RequestInfo wrapper class
    */
    public class RequestInfo{
        
        // Application_Id__c field reference
        public string applicationId;
        public string applicantId;
        public string bankDetailId;
        public string documentChecklistId;
        public string action;
        public string posidexRequestId;
        public String posidexURL;
        public string applicantName;
        public string status;
        public string clmsApplicationId;
        public string repayerName;
        public string Deviation_Details; // MT-17364 Neha
        
        /* Added as part of UDBTEY-2378 story*/
        public string cpcSelectedUCIC;
        public Boolean isNewUCIC;
        public String achMode;// RG : Added as part of UDBTEY-3819
        
        /** 
        * @description Default constructor
        */
        public RequestInfo(){
            System.debug(LoggingLevel.INFO,'Put debug to fix PMD Issue');// Since there is user defined constructor compiler wont provide default constructor.
        }
        
        /** 
        * @description Constructor to accept applicationId and action
        * @param applicationId
        * @param action
        */
        public RequestInfo(string applicationId, string action){
            this.applicationId = applicationId;
            this.action = action;
        }
        /** 
        * @description Constructor to accept applicationId and action // MT-17364 Neha
        * @param applicationId
        * @param action
        * @param deviationDetails
        */
        public RequestInfo(string applicationId, string action, boolean deviationDetails){
            this.applicationId = applicationId;
            this.action = action;
            this.Deviation_Details = GlobalConstants.LOAN_DISCOVERY_LDD;
        }
        /** 
        * @description Constructor to accept applicantId,bankDetailId and action
        * @param applicantId
        * @param bankDetailId
        * @param action
        */
        public RequestInfo(string applicantId, string bankDetailId, string action){
            this.applicantId = applicantId;
            this.bankDetailId = bankDetailId;
            this.action = action;
        }
        /** 
        * @description // RG : Added as part of UDBTEY-3819 : Constructor to accept applicantId,bankDetailId , action and ach mode
        * @param applicantId
        * @param bankDetailId
        * @param action
        * @param achMode
        */
        public RequestInfo(string applicantId, string bankDetailId, string action, String achMode){
            this.applicantId = applicantId;
            this.bankDetailId = bankDetailId;
            this.action = action;
            this.achMode = achMode;
        }
    }
    
    
    /** 
    * @description Inner Wrapper Data contains response
    */
    public class Data{
        public RequestInfo request;
        public string message;
        public Object records;
        public Object apiResponse;
      	public Boolean isEligible;
        public String responseCode;
      
         /** 
        * @description Constructor to accept request and message
        */
        public Data(){
           
        }
        
         /** 
        * @description Constructor to accept request and message
        * @param request
        * @param message
        */
        public Data(RequestInfo request, String message){
            this.request = request;
            this.message = message;
           
        }

         /** 
        * @description Constructor to accept request,objContent and isAPIResponse
        * @param request
        * @param objContent
        * @param isAPIResponse
        */
        public Data(RequestInfo request, Object objContent, boolean isAPIResponse){
            this.request = request;
            if(isAPIResponse){
                this.apiResponse = objContent;
            }
            else{
                this.records = objContent;
            }
        }
         /** 
        * @description Constructor to accept request,message, objContent and isAPIResponse
        * @param request
        * @param message
        * @param objContent
        * @param isAPIResponse
        */
        public Data(RequestInfo request, String message, Object objContent, boolean isAPIResponse){
            this.request = request;
            this.message = message;
            if(isAPIResponse){
                this.apiResponse = objContent;
            }
            else{
                if(objContent  instanceOf List<Object>){
                   
                	this.records = objContent;
                    
                }
                else{
                    this.records = new List<Object>{objContent};
                }
            }
        }

        /** 
        * @description Constructor to accept message
        * @param message
        */
        public Data(String message){
            this.message = message;
        }
        /** 
        * @description Constructor to accept request
        * @param request
        */
        public Data(RequestInfo request){
            this.request = request;
           
        }
        /** 
        * @description Constructor to accept request, message, and isAllowed
        * @param request
        * @param message
        * @param isAllowed
        */
        public Data(String message, Boolean isEligible, String responseCode){
            this.message = message;
            this.isEligible = isEligible;
            this.responseCode = responseCode;
        }
        public override String toString(){
            
            return JSON.serialize(this, CustomAPIResponse.sendNullsOrNot);  
        }
    }
}