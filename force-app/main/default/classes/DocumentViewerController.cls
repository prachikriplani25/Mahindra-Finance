/**
 * @description       : This class is controller class for VF page, we are calling Get DMS integration and deserializing response to return base 64 string to VF page to render as pdf
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 04-28-2023
 * @last modified by  : Rohit Goel
 * This class is global as it is used to call remote action
 **/
global with sharing class DocumentViewerController {

   /**
   * @description This variable hold document checklist instance
   */
   static Document_Checklist__c docChecklist;
    
   public Boolean isFCURole { get; set; }

   public DocumentViewerController() {
       User currentUser = [SELECT Id, Profile.Name FROM User Where Id =: UserInfo.getUserId()];
	   isFCURole = false;
       if(currentUser != null && currentUser.Profile.Name != null){
           if(currentUser.Profile.Name.contains('FCU') || currentUser.Profile.Name.contains('System Administrator')){
               isFCURole = true;
           }
       }
   }
    
   /**
   * @description This method do callout to get dms content of the passed document checklist id
   * @param  recordId document checklist id Id
   * @return  result wrapper
   */
    @RemoteAction
    global static ResultWrapper getDocument(String recordId){
        return fetchDocument(recordId,null);
    } 
   /**
   * @description This method do callout to get dms content of the passed document checklist id
   * @param  recordId document checklist id Id
   * @param  docType 
   * @return  result wrapper
   */
    @RemoteAction
    global static ResultWrapper fetchDocument(String recordId, String docType){
        ResultWrapper result;
        if(String.isNotBlank(docType)){
            result = doCallout(recordId,docType);
        }
        else{
            result = doCallout(recordId,'');
        }
        //ResultWrapper result = doCallout(recordId,'');
            try{
             docChecklist = getChecklist(recordId);
            result.contentDocumentId = getContentDocument(docChecklist, result,true);
        }
        catch(Exception ex){
            result.errorMessage = ex.getMessage();
        }
        return result;
    }
    
    /**
   * @description This method is used to get checklist
   * @param  recordId document checklist id 
   * @return  Document_Checklist__c
   */
    public static Document_Checklist__c getChecklist(String recordId){
        if(docChecklist == null){
        	docChecklist = [Select Id, Content_Type__c,Document_Password__c, Name, Document_Name__c,
                                              Loan__r.Credit_Approver__c,Is_Password_Protected__c,GCP_Identifier__c
                                              From Document_Checklist__c 
                                              Where Id = :recordId
                                              WITH USER_MODE];
        }
        return docChecklist;
    }
    
    /**
   * @description This method do callout to get dms content of the passed document checklist id
   * @param  recordId document checklist id Id
   * @return  result wrapper
   */
    global static ResultWrapper doCallout(String recordId){
        return doCallout(recordId,null);
    }
    
    /**
   * @description This method do callout to get dms content of the passed document checklist id
   * @param  recordId document checklist id Id
   * @param  docType
   * @return  result wrapper
   */
    @RemoteAction
    global static ResultWrapper doCallout(String recordId,string docType){
        system.debug('docType'+docType);
        Document_Checklist__c dc=[SELECT Id,Name,Loan__c,Is_Document_View__c, GCP_Identifier__c  FROM Document_Checklist__c WHERE Id=:recordId WITH SYSTEM_MODE];
        ResultWrapper result = new ResultWrapper();
        
		Document_Checklist__c docChecklist = getChecklist(recordId);
        // Making a callout 
        // 
        try{
            if(String.isNotBlank(docType)){
                result = getDMSDocument(recordId, docType);
            } else {
                result = getDMSDocument(recordId);
            }
            //result = getDMSDocument(recordId);
            result.contentType = docChecklist.Content_Type__c;
 
            List<Case> cases = [Select Id From Case Where Loan_Application__c = :docChecklist.Loan__c
                                And OwnerId  = :UserInfo.getUserId() 
                                And Type Not In ('SPDC Checker Activity', 'Quality_Control')
                                And Status Not In ('Completed','Cancelled','Skipped','Withdrawn') Limit 1];
            if(docChecklist.Is_Password_Protected__c == 'Yes' && (docChecklist.Loan__r.Credit_Approver__c == UserInfo.getUserId() ||
               cases.size() > 0 || FeatureManagement.checkPermission('VIEW_DOCUMENT_PASSWORD'))){
                result.password = EncryptionUtility.decryptAPIGeePayloadManagedIV(docChecklist.Document_Password__c, GlobalConstants.DOCUMENT_PASSWORD_ENCRYPTION_NAME);
            }            
            if(result.contentType == 'text/html'){
                result.content = EncodingUtil.base64Decode(result.base64).toString();
                result.base64 = null;
            }
            string profileName=[SELECT Id,ProfileId,Profile.Name FROM User WHERE Id=:UserInfo.getUserId() WITH SYSTEM_MODE].Profile.Name;
            list<OpportunityTeamMember> CPCUser=[SELECT Id,Name FROM OpportunityTeamMember WHERE OpportunityId=:dc.Loan__c AND UserId=:UserInfo.getUserId() AND OpportunityAccessLevel='Edit' WITH SYSTEM_MODE];
            if(profileName=='CPC User' && !CPCUser.isEmpty() && !dc.Is_Document_View__c){
                // Create event 
                /*View_Document_CheckList__e event = new View_Document_CheckList__e();
                // Set field values
                event.RecordId__c = docChecklist.Id;
                Database.SaveResult results = EventBus.publish(event);*/
            }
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
    public static  ResultWrapper getDMSDocument(Id recordId){
        return getDMSDocument(recordId, null);
    }
    /**
   * @description This method is used to get dms file
   * @param  recordId document checklist id 
   * @param  documentType
   * @return  ResultWrapper
   */
    public static  ResultWrapper getDMSDocument(Id recordId,String documentType){
        ResultWrapper result = new ResultWrapper();
        cls_NGOGetDocumentBDOResponse NGOGetDocumentBDOResponse;
        String pdf='';
        List<Document_CheckList__c> docCheckList = new List<Document_CheckList__c>([SELECT Id, DMS_Identifier__c, Previous_DMS_Identifier__c, Applicant__c, Loan__c,GCP_Identifier__c  
                                                                                    FROM Document_CheckList__c
                                                                                    WHERE ID =: recordId WITH SYSTEM_MODE]);
        //&& docCheckList[0].DMS_Identifier__c != null && 
        if(docCheckList.size() > 0 && docCheckList[0].DMS_Identifier__c != NULL){
            IntegrationUtility.ResponseWrapper response;
            if(String.isNotBlank(documentType)){
                response = DMSGetDocumentHandler.getDMSDocument(recordId,documentType);
            }
            else{
                response = DMSGetDocumentHandler.getDMSDocument(recordId);
            }
            //IntegrationUtility.ResponseWrapper response = DMSGetDocumentHandler.getDMSDocument(recordId);
            if(response.statusCode == 200){
                // Deserializing the response
                NGOGetDocumentBDOResponse = (DocumentViewerController.cls_NGOGetDocumentBDOResponse)JSON.deserialize(response.response,DocumentViewerController.cls_NGOGetDocumentBDOResponse.class);
                // Setting the doc content in pdf variable
                if(NGOGetDocumentBDOResponse?.NGOGetDocumentBDOResponse?.docContent !=null){
                    pdf = NGOGetDocumentBDOResponse.NGOGetDocumentBDOResponse.docContent;
                }
                result.base64 = pdf;
                result.fileTypeMap = (Map<String, String>)JSON.deserialize(App_Constants__mdt.getInstance('MagicNumber')?.Value_Long__c,Map<String, String>.class);
                
            }else{
                Map<String,Object> errorResponseMapping = (Map<String, Object>)JSON.deserializeUntyped(response.response);
                result.errorMessage = (String)errorResponseMapping.get('message').toString();
            }
            result.getFromGCS = false;
        } else if(docCheckList[0].GCP_Identifier__c != NULL){
            DMSGetDocumentHandler.deferDML();
           	IntegrationUtility.ResponseWrapper response = DMSGetDocumentHandler.getDocumentUsingGCPId(recordId);
            if(response.statusCode == 200){
                GCPResponseWrapper gcpResponse = (GCPResponseWrapper) JSON.deserialize((String)response.response, GCPResponseWrapper.class);
                String downloadSignedURL = gcpResponse.downloadSignedUrl;
                //Commented as will be using signed URL
                if(String.isNotEmpty(downloadSignedURL)){
                    IntegrationUtility.ResponseWrapper docResponse = DMSGetDocumentHandler.getDocumentUsingGCPLink(downloadSignedURL, recordId);
                    if(docResponse.statusCode == 200){
                     	result.base64 = EncodingUtil.base64Encode(docResponse.responseAsBlob);
                        result.fileTypeMap = (Map<String, String>)JSON.deserialize(App_Constants__mdt.getInstance('MagicNumber')?.Value_Long__c,Map<String, String>.class);
                        system.debug(EncodingUtil.base64Encode(docResponse.responseAsBlob));   
                    }
                } else{
                    result.errorMessage = 'Failed to Get Document!!!';
                }
                //result.docURL = downloadSignedURL;
                //result.fileTypeMap = (Map<String, String>)JSON.deserialize(App_Constants__mdt.getInstance('MagicNumber')?.Value_Long__c,Map<String, String>.class);
            } else{
                result.errorMessage = 'Failed to Get Document!!!';
            }
            //result.getFromGCS = true;
            IntegrationUtility.createChecklist();
        } else{
            result.errorMessage = 'Failed to Get Document!!!';
        }
        return result;
    }
    /** 
    * @description To generate the bureau report
    * @param recordId
    * return String
    */
    @Auraenabled
    public Static String generateBureauReport(String recordId){ 
        
        ResultWrapper result = new ResultWrapper();
        Id contDocId;
        try{
            Document_Checklist__c docChecklist = getChecklist(recordId);

            result = getDMSDocument(recordId);
            result.contentType = docChecklist.Content_Type__c;
            contDocId = getContentDocument(docChecklist, result,false);

            
        }catch(Exception e){
                Log.error(e, Log.SeverityType.High);
                throw new AuraHandledException(e.getMessage());
        }
        finally{
            log.saveLogs();
        }
        return contDocId;
    }    
    
    /**
   * @description This method is used to get file extension using content type
   * @param  contentType  
   * @return  extension
   */
    private static string getExtension(String contentType){
        string extension = '';
        
        if(contentType == 'image/jpeg'){
            extension = '.jpeg';
        }else if(contentType == 'image/png'){
            extension = '.png';
        }else if(contentType == 'application/pdf'){
            extension = '.pdf';
        }
        return extension;
    }
    
    /**
   * @description This method is used to get content document.
   * @param  docChecklist  
   * @param  result  
   * @return  content document id
   */
    private static Id getContentDocument(Document_Checklist__c docChecklist, ResultWrapper result,Boolean isMobileView){
         Id contDocId;
        String documentName = docChecklist.Document_Name__c;
        if(isMobileView){
            documentName = documentName + ' - View';
        }
        List<ContentVersion> contentVersionList = [SELECT ContentDocumentId 
                                                    FROM ContentVersion 
                                                    WHERE FirstPublishLocationId =: docChecklist.Id
                                                    AND Title =: documentName
                                                    WITH SYSTEM_MODE];
            ContentVersion conVer = new ContentVersion();
            conVer.PathOnClient = documentName + getExtension(docChecklist.Content_Type__c);
            conVer.Title = documentName;
        	
            conVer.VersionData = EncodingUtil.base64Decode(result.base64);
            
            if(contentVersionList.size() > 0){
                conVer.ContentDocumentId = contentVersionList[0].ContentDocumentId;
                insert as system conVer;
                contDocId = conVer.ContentDocumentId;
                
            }
            else{
                conVer.FirstPublishLocationId = docChecklist.Id;
                insert as system conVer;
                List<ContentVersion> contentVersion = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =:conVer.Id  WITH SYSTEM_MODE];
                contDocId = contentVersion[0].ContentDocumentId;
            }
        return contDocId;
    }
    
    /** 
    * @description This is dms response wrapper
    */
    public class cls_NGOGetDocumentBDOResponse{

        /** 
        * @description This is dms response
        */
        public ResponseWrapper NGOGetDocumentBDOResponse {get;set;}
    }

    /** 
    * @description This is dms response
    */
    public class ResponseWrapper {
        /** 
        * @description This is doc content
        */
        public String docContent{get;set;}
        public String documentName{get;set;} //MT-16723
        public String createdByAppName{get;set;} //MT-16723
    }
    
    /** 
    * @description This is dms response
    */
    public class GCPResponseWrapper {
        /** 
        * @description This is doc content
        */
        public String downloadSignedUrl{get;set;}
    }
    
    /** 
    * @description This is dms response
    */
    global class ResultWrapper {
        
        /** 
        * @description This is plain text content of a file
        */
        public String content{get;set;}
        
        /** 
        * @description This is plain text content of a file
        */
        public String password{get;set;}
        
        /** 
        * @description This is base64 content of a file
        */
        public String base64{get;set;}

        /** 
        * @description This is file content type
        */
        public String contentType{get;set;}
         /** 
        * @description This is fileTypeMap
        */
        public Map<String,String> fileTypeMap{get;set;}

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
        
        /** 
        * @description This is the content document id
        */
        public String docURL{get;set;}
        
        /** 
        * @description This is the content document id
        */
        public Boolean getFromGCS{get;set;}
        
        
    }  
}