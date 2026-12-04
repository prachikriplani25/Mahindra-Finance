/**
** @author        Abdul
** @date          09/05/2025
** @description   This class is used as callback service for all integrations
** Modification Log:
** Test class : InterationCallBackServiceTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            08/05/2023     UDBTEY-1105      Initial Version
**
*/
@RestResource(urlMapping='/callback/*')
global with sharing class IntegrationCallBackService {
    public static String serviceName;
    
    /** 
    * @description  This is used to get the metadata records
    */
    public static List<Integration_Callback_Setting__mdt> callbackSettingList{
        get{ 
            if(callbackSettingList == null && String.isNotBlank(serviceName)){ 
                callbackSettingList = [SELECT Id,Is_Active__c,Apex_Handler__c, MasterLabel,
                                       Capture_Response_In_Attachment__c,Capture_Request_In_Attachment__c
                                       From Integration_Callback_Setting__mdt 
                                       WHERE DeveloperName=:serviceName.toLowerCase() 
                                       AND Is_Active__c =true AND Type__c =:GlobalConstants.CALLBACK]; 
            } 
            return callbackSettingList; 
        } 
        set;
    }

    /**
    * @description To handle the callback request initiated by the external system
    */
    @HttpPost
    global static void doPost() {

        RestRequest req = RestContext.request;
        RestResponse response = RestContext.response;
        Integration_Checklist__c callbackChecklist = new Integration_CheckList__c();
        Integration_Callback_Setting__mdt callbackSetting = new Integration_Callback_Setting__mdt();
        try{
            if(req.requestURI!=null && (req.requestURI.length() >= req.requestURI.lastIndexOf('/') + 1)){
            	serviceName = req.requestURI.substring(req.requestURI.lastIndexOf('/')+1);    
            }        
            System.debug(System.LoggingLevel.DEBUG, 'serviceName *** ' + serviceName);          
            callbackSetting = (callbackSettingList!=null && !callbackSettingList.isEmpty()) ? callbackSettingList[0] : null;	
            if(callbackSetting == null || callbackSetting.Is_Active__c == false){
                response.statusCode = 400;
                IntegrationService.createErrorResponse('ER0003');
            }
            else if(callbackSetting.Is_Active__c == true){
                IIntegrationCallback callbackHandler = (IIntegrationCallback)(Type.forName(callbackSetting.Apex_Handler__c)).newInstance();
                Integration_checklist__c checklist = callbackHandler.execute(RestContext.request, RestContext.response,callbackChecklist);
                callbackChecklist.Loan__c = checklist.Loan__c;
                callbackChecklist.Applicant__c = checklist.Applicant__c;
                callbackChecklist.Parent__c = checklist.Id;
                callbackChecklist.Action_Name__c = callbackSetting.MasterLabel;
                callbackChecklist.Response_Received_At__c = System.now();
                
            }
           callbackChecklist.Request__c = String.valueof(req.requestBody);
           callbackChecklist.End_Point__c = RestContext.request.requestURI;
           Utility.createIntgChecklist(req,response,callbackChecklist,callbackSetting);
        }
        catch(GenericException ex){   
            String errorCode = ex.errorCode;
            
            if(errorCode != null){
            	IntegrationService.createErrorResponse(errorCode);
            }
            else{
                IntegrationService.createErrorResponse('ER0004');
            }
            Log.error(ex, Log.SeverityType.High);
        } 
        catch(Exception ex){   
            
            IntegrationService.createErrorResponse('ER0004');
            Log.error(ex, Log.SeverityType.High);
        }      
        finally{
            Log.saveLogs();
        }     
  }  
}