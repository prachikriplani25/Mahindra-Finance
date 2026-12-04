/**
* @description       : Callback for EMandate
* @author            : Pragya Awasthi
* @createdDate       : 09-08-2023
**/
public inherited sharing class EMandateIntegrationCallback implements IIntegrationCallback{

    static List<String> eMandateStatus = new List<String>(); 
    /**
    * @description : execute method
    * @param request 
    * @param response 
    * @param callbackChecklist 
    * @return
    */ 
    public Integration_Checklist__c  execute(RestRequest request, RestResponse response,
                                             Integration_Checklist__c callbackChecklist){
        Integration_Checklist__c checklist = new Integration_Checklist__c();
        Map<String, String> responseMap = new Map<String, String>(); 
        
        try{
            EMandateResponseWrapper eMandateResponse = (EMandateResponseWrapper)JSON.deserialize(request.requestBody.toString(), EMandateResponseWrapper.class);            
            processEMandateResponse(eMandateResponse, checklist);
            response.headers.put('Content-Type', 'application/json');
            responseMap.put('responseCode', 'EM200');  
            responseMap.put('responseMessage', 'Details updated successfully');  
            
            String convertedMaptoJSON = JSON.serialize(responseMap);                                       
            response.responseBody  = blob.valueOf(convertedMaptoJSON);
            response.statusCode = 200; 
        }
        catch(Exception e){
            System.debug(LoggingLevel.Info,'@@@stack trace' + e.getStackTraceString());
            System.debug(LoggingLevel.Info,'@@@stack trace' + e.getMessage());
            String errorCode ;
            if(e.getTypeName() == 'GenericException'){
                GenericException ex = (GenericException)e;
                errorCode = ex.errorCode;
            }
            API_Response_Mapping__mdt responseMapping = API_Response_Mapping__mdt.getInstance(errorCode);
            responseMap.put('responseCode', responseMapping.MasterLabel);  
            responseMap.put('responseMessage', responseMapping.Error_Message__c);  
            String convertedMaptoJSON = JSON.serialize(responseMap);                                       
            response.responseBody  = blob.valueOf(convertedMaptoJSON); 
            response.statusCode = 200; 
        }
        return checklist;        
    } 

    /**
    * @description : This method process the enach response
    * @param eNachResponse 
    * @return
    */ 
    public  static void processEMandateResponse(EMandateResponseWrapper eMandateResponse, Integration_Checklist__c checklist){

        App_Constants__mdt eMandateMetadataStatus = [ SELECT Id,DeveloperName,Value__c
    												  FROM App_Constants__mdt
    												  WHERE DeveloperName = 'eMandate_CallBack_Status'
    												  LIMIT 1];
        eMandateStatus = eMandateMetadataStatus.Value__c.Split(',');
        // RG Added field Mode_for_ACH_Mandate__c UDBTEY-3819
        List<Banking_Detail__c> bankingDetailList = [SELECT Id,Banking_Detail_Id__c,Applicant__c,
                                                    	    Applicant__r.Applicant_Id__c,
                                                            Applicant__r.Loan__c,Mode_for_ACH_Mandate__c,
                                                     		Applicant__r.Loan__r.Repayment_Mode__c 
                                                    FROM Banking_Detail__c 
                                                    WHERE Applicant__r.Loan__r.Loan_Account_Number__c =: eMandateResponse.requestNo AND
					  									  Mandate_Status__c IN : eMandateStatus
                                                    WITH SYSTEM_MODE
                                                    ORDER BY CreatedDate desc]; 

        if(!bankingDetailList.isEmpty()){   
            checklist.Banking_Detail__c = bankingDetailList[0].Id;
            checklist.Applicant__c = bankingDetailList[0].Applicant__c;
            checklist.Loan__c = bankingDetailList[0].Applicant__r.Loan__c;
 			if(bankingDetailList[0].Applicant__r.Loan__r.Repayment_Mode__c == GlobalConstants.REPAYMENT_MODE_ACH && 
                bankingDetailList[0].Mode_for_ACH_Mandate__c != GlobalConstants.SCANNED_NACH){
                Banking_Detail__c bankDetail = new Banking_Detail__c(ID = bankingDetailList[0].Id);
                bankDetail.UMRN_Number__c = eMandateResponse.umn;
bankDetail.Mandate_Status_Description__c =  eMandateResponse.statusDescription;
               
                //bankDetail.Mandate_Status__c = eMandateResponse.requestStatus == GlobalConstants.ACTIVE ? GlobalConstants.ACCEPTED : eMandateResponse.requestStatus;
                if(String.isNotBlank(eMandateResponse.aggregatorResponse)){
                map<String, Object> innerJson =(map<String, Object>) JSON.deserializeUntyped(eMandateResponse.aggregatorResponse);
                bankDetail.CP_Mandate_Reference_Number__c  =innerJson.containskey('cp_mandate_ref_no') ? (String)innerJson.get('cp_mandate_ref_no') :null;
bankDetail.Mandate_Status_Description__c = innerJson.containskey('status_desc') ? (String)innerJson.get('status_desc') : eMandateResponse.statusDescription;
                }
                bankDetail.Mandate_Status__c = eMandateResponse.requestStatus;
                
                bankDetail.ENach_Authentication_Mode__c = eMandateResponse.modeOfAuthentication;
                bankDetail.VPAID__c = eMandateResponse.vpaID;
                // added as part of UDBTEY-10329 story
                if(bankDetail.Mandate_Status__c == GlobalConstants.ACTIVE || bankDetail.Mandate_Status__c == GlobalConstants.ACCEPTED){
                    bankDetail.Mandate_Registration_Date__c = system.today();
                }
                bankDetail.Custodian_Code__c  =  eMandateResponse.custodianCode;
                if(Schema.sObjectType.Banking_Detail__c.isUpdateable()){
                    update as system bankDetail;
                }
                // Notify FOS 
                // RG : Added as part of UDBTEY-3819
                CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(bankingDetailList[0].Applicant__r.Applicant_Id__c, bankingDetailList[0].Banking_Detail_Id__c, GlobalConstants.ACTION_INITIATE_ENACH, bankingDetailList[0].Mode_for_ACH_Mandate__c);
                
                FOSNotificationQueueable fosNotificationJob = new FOSNotificationQueueable(bankingDetailList[0].Applicant__r.Loan__c,new CustomAPIResponse('Success', new CustomAPIResponse.Data(requestInfo, 
                                                                                                                                                                                                 '',bankDetail, 
                                                                                                                                                                                                 false)));
                System.enqueueJob(fosNotificationJob); 
            }
            else{
                throw new GenericException('EM400_v1',true);
            }
        }
        else{
            throw new GenericException('EM004', true); 
        }
        
     
    }

     public  class EMandateResponseWrapper {
    
        public String requestNo;
        public String requestType;
        public String requestStatus;
        public String requestCode;
        public String aggregatorName;
        public String trxnNumber;
        public String statusDescription;
        public String UMN;
        public String BankAccountNo;
        public String bankCode;
        public String modeOfAuthentication;
        public String vpaID;
        public String aggregatorResponseTime;
        public String aggregatorResponse;
        public String status;
        public String aggregatorResponseString;
        public String custodianCode;
    }
}