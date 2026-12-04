/**
** @description : This class is used for enach callback
** @author : Salesforce     
** @date : 28/06/2023     
** @testclass : IntegrationCallbackServiceTest
*/
public without sharing class ENachIntegrationCallback implements IIntegrationCallback{
    
    /**
    * @description : execute method
    * @param request 
    * @param response 
    * @param callbackChecklist 
    * @return
    */ 
	public Integration_Checklist__c  execute(RestRequest request, RestResponse response,
                                            Integration_Checklist__c callbackChecklist){
       
        ENachResponseWrapper eNachResponse = (ENachResponseWrapper)JSON.deserialize(request.requestBody.toString(), ENachResponseWrapper.Class);
        
        Integration_Checklist__c checklist = processeNachResponse(eNachResponse);
        response.headers.put('Content-Type', 'application/json');
        response.responseBody  = Blob.valueof(new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data(new CustomAPIResponse.RequestInfo(checklist.Banking_Detail__r.Applicant__r.Applicant_Id__c,
                                                                                                          checklist.Banking_Detail__r.Banking_Detail_Id__c,
                                                                                                          'enach'),
                                                                                                          'Succesfully processed enach callback', false)).toString());
        response.statusCode = 200; 
        if(checklist == null){                                            
            throw new GenericException('Integration Checklist not found for enach callback for '+eNachResponse.trxn_no);
        }
        return checklist;        
    } 

    /**
    * @description : This method process the enach response
    * @param eNachResponse 
    * @return
    */ 
    public  static Integration_Checklist__c processeNachResponse(ENachResponseWrapper eNachResponse){
        
        List<Integration_Checklist__c> checklist = [SELECT Id, Banking_Detail__c, Banking_Detail__r.Banking_Detail_Id__c,
                                                           Banking_Detail__r.Applicant__r.Applicant_Id__c, Loan__c, Applicant__c
                                                      FROM Integration_Checklist__c 
                                                      WHERE Reference_ID__c =: eNachResponse.trxn_no 
                                                      WITH SYSTEM_MODE];                                       
        if(!checklist.isEmpty()){   
            if(checklist[0].Banking_Detail__c != null){
                Banking_Detail__c bankDetail = new Banking_Detail__c(ID = checklist[0].Banking_Detail__c);
                bankDetail.UMRN_Number__c = eNachResponse.umn;
                bankDetail.Mandate_Status__c = eNachResponse.status;
                /*if(eNachResponse.status_desc != null){
                    List<String> resp = eNachResponse.status_desc.split('\\|');
                	bankDetail.Mandate_Failure_reason__c = resp.size() == 2 ? resp[1]:'';
                }*/ //changed Label and API for Mandate_Failure_reason__c to Mandate_Status_Description__c
                if(Schema.sObjectType.Banking_Detail__c.isUpdateable()){
                    update AS SYSTEM bankDetail;
                }
                return checklist[0];
            }
        }
        return null;
    }

}