/**
** @author        Abdul
** @date          18/05/2025
** @description   This class is used as action service for all FOS integrations
** https://[HOST]/services/apexrest/action/*
** For Document Generate Request: https://[HOST]/services/apexrest/action/generatedocuments
** For eStamp: https://[HOST]/services/apexrest/action/initiateestamp
** For eSign: https://[HOST]/services/apexrest/action/initiateesign
** For PennyDrop: https://[HOST]/services/apexrest/action/initiatepennydrop
** For eNACH: https://[HOST]/services/apexrest/action/initiateenach
** Modification Log:
** Test class : FOSIntegrationRestServiceTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            18/05/2023     UDBTEY-1186      Initial Version
**
*/
@RestResource(urlMapping='/action/*')
global with sharing class FOSIntegrationRestService {
    
    public static String serviceName;
    
    /**
     * @description  This is used to get the metadata records
     */
    public static List<Integration_Callback_Setting__mdt> callbackSettingList{
        get{ 
            if(callbackSettingList == null && String.isNotBlank(serviceName)){ 
                callbackSettingList = [SELECT Id,Is_Active__c,Apex_Handler__c,MasterLabel,
                                       Capture_Response_In_Attachment__c,Capture_Request_In_Attachment__c
                                       From Integration_Callback_Setting__mdt 
                                       WHERE DeveloperName=:serviceName.toLowerCase() 
                                       AND Is_Active__c =true AND Type__c =:GlobalConstants.ACTION]; 
            } 
            return callbackSettingList; 
        } 
        set;
    }
    
    /********************************************************
    * @description To handle the request by the FOS system
    */
    @HttpPost
    global static void doPost() {
        
        RestRequest req = RestContext.request;

        RestResponse response = RestContext.response;
        response.headers.put('Content-Type', 'application/json');
        Integration_Checklist__c intgChecklist = new Integration_CheckList__c();
        Integration_Callback_Setting__mdt callbackSetting = new Integration_Callback_Setting__mdt();
        try{
            if(req.requestURI!=null && (req.requestURI.length() >= req.requestURI.lastIndexOf('/') + 1)){
                serviceName = req.requestURI.substring(req.requestURI.lastIndexOf('/')+1);    
            }        
            System.debug(System.LoggingLevel.DEBUG, 'serviceName *** ' + serviceName);
            callbackSetting = (callbackSettingList!=null && !callbackSettingList.isEmpty()) ? callbackSettingList[0] : null;	
            if(callbackSetting == null || callbackSetting.Is_Active__c == false){
                IntegrationService.createErrorResponse('ER0001', req.requestBody);
            }
            else if(callbackSetting.Is_Active__c == true){
                IIntegrationCallback callbackHandler = (IIntegrationCallback)(Type.forName(callbackSetting.Apex_Handler__c)).newInstance();
                intgChecklist = callbackHandler.execute(RestContext.request, RestContext.response,intgChecklist);
            	intgChecklist.End_Point__c = RestContext.request.requestURI;
                intgChecklist.Action_Name__c = callbackSetting.MasterLabel;
                intgChecklist.Response_Received_At__c = System.now();
            }
            
            Utility.createIntgChecklist(req,response,intgChecklist,callbackSetting);

        }
        catch(GenericException ex){   
            String errorCode = ex.errorCode;
            
            IntegrationService.createErrorResponse(errorCode, req.requestBody);
            Log.error(ex, Log.SeverityType.High);
        } 
        catch(Exception ex){   
            IntegrationService.createErrorResponse(ex);
            Log.error(ex, Log.SeverityType.High);
        }      
        finally{
            Log.saveLogs();
        }
    }
}