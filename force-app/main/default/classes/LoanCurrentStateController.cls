/**
* @description       : Class to get current state of Loan Application 
* @author            : Sayalee Kulkarni
* @createdDate       : 26-06-1993
**/
public class LoanCurrentStateController implements IIntegrationCallback{
    
    /**
* @description : execute method
* @param request 
* @param response 
* @param callbackChecklist 
* @return
*/ 
    public static Integration_Checklist__c  execute(RestRequest request, RestResponse response,Integration_Checklist__c callbackChecklist){
        
     	String responseDataMessage;
        Boolean isSuccess;
        CurrentApplicationStateResponseWrapper wrap;
        CustomAPIResponse.Data responseData;
        List<Opportunity> currentLoanApplication;
        try{
            String requestBody = request.requestBody.toString();
            CurrentApplicationStateWrapper loanWrapper = (CurrentApplicationStateWrapper)JSON.deserialize(requestBody, CurrentApplicationStateWrapper.class);
         	
            if(!String.isBlank(loanWrapper.applicationId)){
                currentLoanApplication = Utility.getLoanApplicationRecords(new Set<String>{loanWrapper.applicationId });
               
                if(!currentLoanApplication.isEmpty()){
                    Opportunity currentOppty = currentLoanApplication[0];
                    String finalResult = OppHighlightsPanelController.getStageWiseData(currentOppty.StageName, currentOppty.Sub_Stage__c, currentOppty.Id);                                         
                    wrap = new CurrentApplicationStateResponseWrapper(currentOppty.StageName, currentOppty.Sub_Stage__c, finalResult);
                    responseDataMessage = GlobalConstants.LOAN_APPLICATION_CURRENT_STATE_SUCCESS;
            		isSuccess = TRUE;
                }else{
 				    responseDataMessage = GlobalConstants.LOAN_APPLICATION_FAILURE_APP_ID_BLANK;
            		isSuccess = FALSE;
                }
               
            }else{
                responseDataMessage = GlobalConstants.LOAN_APPLICATION_FAILURE_APP_NOT_AVAIL;
                isSuccess = FALSE;
            }
            CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(loanWrapper.applicationId , GlobalConstants.ACTION_GET_LOAN_CURRENT_STATE);
            if(wrap == NULL){
                responseData = new CustomAPIResponse.Data(requestInfo, responseDataMessage, NULL, true);
            }else{
                responseData = new CustomAPIResponse.Data(requestInfo, responseDataMessage, wrap, true);
            }
            CustomAPIResponse responseBody = new CustomAPIResponse(isSuccess ? 'Success' :'Failure', responseData);  
            response.responseBody  = Blob.valueof(responseBody.toString());
            response.statusCode = isSuccess ? 200 : 400;
        }catch(Exception ex){ 
            
                throw new GenericException('ER0002', true);
          
        }                                         

        return callbackChecklist;
    }
    
    Public class CurrentApplicationStateWrapper{
        public String applicationId;
    }
    Public class CurrentApplicationStateResponseWrapper{
        public String stage;
        public String subStage;
        public String currentState;
        
        public CurrentApplicationStateResponseWrapper(String stage, String subStage, String currentState){
            this.stage = stage;
            this.subStage = subStage;
            this.currentState = currentState;
        }
    }
       
    
}