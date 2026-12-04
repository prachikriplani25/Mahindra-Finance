/**
** @author         
** @date          17/12/2024
** @description   control the SoaReportVieer VF PAge
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**                     17/12/2024                       Initial Version
**
*/
public without sharing class SOAReportViewerController {
    /**
	* @description To store the applicationId
	*/
	public String recordId {get; set;}
    
    /**
	* @description  Contructor
	*/
	public SOAReportViewerController(){
    	recordId = apexPages.currentPage().getParameters().get('recordId');
        system.debug('-recordId-'+recordId);
    }
   /**
   * @description This method do callout to get dms content of the passed document checklist id
   * @param  recordId document checklist id Id
   * @return  result wrapper
   */
    @RemoteAction
    public static ResultWrapper getDocument(String recordId, string reportType, String contractNumber, string fromdate){
        ResultWrapper result = doCallout(recordId,reportType,contractNumber, fromdate);
            try{
             result.contentDocumentId = getContentDocument(recordId, result);
        }
        catch(Exception ex){
            result.errorMessage = ex.getMessage();
        }
        return result;
    }
    /**
   * @description This method do callout to get dms content of the passed document checklist id
   * @param  recordId document checklist id Id
   * @return  result wrapper
   */
    @RemoteAction
    public static ResultWrapper doCallout(String recordId,string reportType,String contractNumber, string fromdate){
        
        ResultWrapper result = new ResultWrapper();        
        // Making a callout 
        // 
        try{
            /*if(reportType == 'finone'){
                result = getSOAFinoneReport(recordId,contractNumber);
				System.debug('finone : '+result);
            }else if(reportType == 'autoFin'){
                result = getSOAAutoFinReport(recordId,contractNumber, fromdate);
				System.debug('autoFin : '+result);
            }*/
            result = getSOAReport(recordId,contractNumber);
            
        }catch(Exception e){
            result.errorMessage = 'Failed to get document';
            Log.error(e, Log.SeverityType.High);
        }
        finally{
            log.saveLogs();
        }
        
        /**Getting Toolbar value from metadata. If metadata not available. Default value would be 0*/
        App_Constants__mdt toolBarConfig = App_Constants__mdt.getInstance('PDF_Viewer_Toolbar_Configuration');
        if(toolBarConfig != NULL){
            result.showToolBar = toolBarConfig.Value__c; 
        }else{
            result.showToolBar = '0';
        }
        return result;
    }
	
    /**
   * @description This method is used to get dms file
   * @param  recordId document checklist id 
   * @return  ResultWrapper
   */
    public static  ResultWrapper getSOAReport(Id recordId, String contractNumber){
        ResultWrapper result = new ResultWrapper();
        IntegrationUtility.ResponseWrapper response =   SOAReportIntegrationHandler.getSOAReport(recordId, contractNumber);
        if(response.statusCode == 200){
            // Deserializing the response
            Map<String,Object> responseMapping = (Map<String, Object>)JSON.deserializeUntyped(response.response);
            system.debug('-responseMapping-'+responseMapping);
            if(responseMapping.keySet().contains('Result')){
                result.base64 = String.valueOf(responseMapping.get('Result'));
                result.contentType = 'application/pdf';
            }else if(responseMapping.get('message') !=null){
                result.errorMessage = String.valueOf(responseMapping.get('message'));
            }
        }else{
            Map<String,Object> errorResponseMapping = (Map<String, Object>)JSON.deserializeUntyped(response.response);
            result.errorMessage = (String)errorResponseMapping.get('message').toString();
        }
        return result;
    }
    
    /**
   * @description This method is used to get dms file
   * @param  recordId document checklist id 
   * @return  ResultWrapper
   */
    public static  ResultWrapper getSOAAutoFinReport(string recordId, String contractNumber, string fromdate){
        
        ResultWrapper result = new ResultWrapper();
        string signature = 'HRFhBomVNSPA1UNqB+d4LHSqyh8=';
        Opportunity loanApplication = [Select Id,Name,Application_Id__c,Application_Number__c,BE_Code__c,Branch__r.Branch_ID__c,createdDate
                                           FROM Opportunity 
                                           WHERE Id =: recordId WITH SYSTEM_MODE];
        
        String applicationNumber = App_Constants__mdt.getInstance('SOA_Application_Number').Value__c;
        // Convert Date to Datetime, then format
        ///Date dateValue = Date.valueOf(fromdate);
        //Datetime dt = Datetime.newInstance(dateValue, Time.newInstance(0, 0, 0, 0));
        string formattedDate = fromdate; // Formats date as "30-april-2025" 
		System.debug('Formatted Date: ' + formattedDate);
        System.debug('contractNumber: ' + contractNumber);
        System.debug('BECODE: ' + loanApplication.BE_Code__c);
       	IntegrationUtility.ResponseWrapper response = SOAAutoFinAPIHandler.getSOAReport(contractNumber, loanApplication.BE_Code__c,formattedDate,applicationNumber, signature, recordId);
         if(response.statusCode == 200){
           Map<String,Object> responseMapping = (Map<String, Object>)JSON.deserializeUntyped(response.response);
             system.debug('-responseMapping-'+responseMapping);
             if(responseMapping.get('imageurl') != ''){
                 result.base64 = String.valueOf(responseMapping.get('imageurl')).substringAfter('base64,');
                 result.contentType = 'application/pdf';
             }else{
                 string errorMsg = String.valueOf(responseMapping.get('status'));
                 if(errorMsg.contains('SOA not generated for given contract')){
                  result.errorMessage = String.valueOf(responseMapping.get('status')+', Please click on Generate first.');
                 }else{
                     result.errorMessage = String.valueOf(responseMapping.get('status'));
                 }
             }
        }
        else{
            Map<String,Object> errorResponseMapping = (Map<String, Object>)JSON.deserializeUntyped(response.response);
            result.errorMessage = (String)errorResponseMapping.get('message').toString();
        }
        return result;
    }
         
    /**
   * @description This method is used to get content document.
   * @param  loanId  
   * @param  result  
   * @return  content document id
   */
    private static Id getContentDocument(Id loanId, ResultWrapper result){
        Id contDocId;
        
        if(result.base64 !=null){
            ContentVersion conVer = new ContentVersion();
            conVer.PathOnClient = 'SOA Finone Report.pdf';
            conVer.Title = 'SOA Finone Report';
            conVer.VersionData = EncodingUtil.base64Decode(result.base64);
            insert as system conVer;
            
            // First get the content document Id from ContentVersion
            contDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:conVer.Id].ContentDocumentId;
    
            //Create ContentDocumentLink
            ContentDocumentLink cDe = new ContentDocumentLink();
            cDe.ContentDocumentId = contDocId;
            cDe.LinkedEntityId = loanId; 
            cDe.ShareType = 'I';
            cDe.Visibility = 'AllUsers';
            insert cDe;
             
            return contDocId;
        }else{
            return null;
        }
    }
    
        
    /** 
    * @description This is dms response
    */
    public class ResultWrapper {
        
        /** 
        * @description This is plain text content of a file
        */
        public String content{get;set;}
        
        /** 
        * @description This is base64 content of a file
        */
        public String base64{get;set;}

        /** 
        * @description This is file content type
        */
        public String contentType{get;set;}

		/** 
        * @description This will have show toolbar value.
        */
        public String showToolBar{get;set;}    
        
        /** 
        * @description This will have errorMessage value.
        */
        public String errorMessage{get;set;}
        
        /** 
        * @description This is the content document id
        */
        public String contentDocumentId{get;set;}
        
    } 
}