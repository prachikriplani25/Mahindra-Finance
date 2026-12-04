/**
** @author        
** @date          12/06/2023
** @description   The class contains methods related to integration master and integration checklist
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** 
**
*/
public with sharing class IntegrationService {
    
    /**
    * @description To get the given integration master record
    * @param masterName 
    * @return List<Integration_Master__c> 
    **/
    public static List<Integration_Master__c> getIntegrationMaster(String masterName){
        List<String> fields = Utility.getFields(Integration_Master__c.SobjectType);
         String queryTemplate = ' SELECT {0} '+
             					' FROM {1} '+
                               'WHERE Name =: masterName '+
                               'WITH SYSTEM_MODE ';
        return Database.query(String.format(queryTemplate,
                                            new List<String> {String.join(fields, ','), 'Integration_Master__c'}));
    }
    
    /**
    * @description Created the function to query the master records with latest checklist.
    * @author Deepesh Bansal | 11-04-20205 
    * @param applicantIdList 
    * @param loanIdList
    * @param masterName 
    * @return List<Integration_Master__c> 
    **/
    public static List<Integration_Master__c> getIntegrationMasterWithChecklist(Set<String> applicantIdList, Set<String> loanIdList, String masterName){
        List<String> intgMasterObjectFields = Utility.getFields(Integration_Master__c.SobjectType);
         List<String> intgChecklistObjectFields = Utility.getFields(Integration_Checklist__c.SobjectType);
        String queryTemplate = 'SELECT {0} '+
            				',(Select {1} FROM Integration_Checklists__r'+
            				  ' WHERE Is_Latest__c = true AND {2})'+
             				  ' FROM {3} '+
                               'WHERE Name =: masterName '+
                               'WITH SYSTEM_MODE ';
        String query = String.format(queryTemplate,
                                            new List<String> {String.join(intgMasterObjectFields, ','),
                                                	String.join(intgChecklistObjectFields, ','),
                                                     applicantIdList != null ? ' Applicant__c IN: applicantIdList ' : ' Loan__c IN: loanIdList ',
                                                	'Integration_Master__c'});      
                                                    System.debug('@@@ query ' + query);
        return Database.query(query);                        
    }
    
    /**
    * @description Created the function to query the master records with latest checklist.
    * @author Deepesh Bansal | 15-01-2026
    * @param applicantIdList 
    * @param loanIdList
    * @param masterName 
    * @param relatedLoanApplicationId 
    * @return List<Integration_Master__c> 
    **/
    public static List<Integration_Master__c> getIntegrationMasterWithChecklist(Set<String> applicantIdList, Set<String> loanIdList, String masterName, Id relatedLoanApplicationId){
        List<String> intgMasterObjectFields = Utility.getFields(Integration_Master__c.SobjectType);
        List<String> intgChecklistObjectFields = Utility.getFields(Integration_Checklist__c.SobjectType);
        String filterString = '';
        if(applicantIdList != null){
            filterString += ' Applicant__c IN: applicantIdList ';
        } else{
            filterString += ' Loan__c IN: loanIdList ';
        }
        if(relatedLoanApplicationId != null){
            filterString += ' AND Related_Loan_Application__c =: relatedLoanApplicationId ';
        }
        String queryTemplate = 'SELECT {0} '+
            				',(Select {1} FROM Integration_Checklists__r'+
            				  ' WHERE Is_Latest__c = true AND {2})'+
             				  ' FROM {3} '+
                               'WHERE Name =: masterName '+
                               'WITH SYSTEM_MODE ';
        String query = String.format(queryTemplate,
                                            new List<String> {String.join(intgMasterObjectFields, ','),
                                                	String.join(intgChecklistObjectFields, ','),
                                                      filterString ,
                                                	'Integration_Master__c'});      
        return Database.query(query);                        
    }

    /**
    * @description Created the function to query the master records with latest checklist.
    * @author Deepesh Bansal | 15-01-2026
    * @param applicantIdList 
    * @param loanIdList
    * @param masterName 
    * @param relatedLoanApplicationId 
    * @return List<Integration_Master__c> 
    **/
    public static List<Integration_Master__c> getIntegrationMasterWithChecklist(Id applicantId, Id loanId, String masterName, Id relatedLoanApplicationId){
        List<String> intgMasterObjectFields = Utility.getFields(Integration_Master__c.SobjectType);
        List<String> intgChecklistObjectFields = Utility.getFields(Integration_Checklist__c.SobjectType);
        String filterString = '';
        if(applicantId != null){
            filterString += ' Applicant__c =: applicantId ';
        } else{
            filterString += ' Loan__c =: loanId ';
        }
        if(relatedLoanApplicationId != null){
            filterString += ' AND Related_Loan_Application__c =: relatedLoanApplicationId ';
        }
        String queryTemplate = 'SELECT {0} '+
            				',(Select {1} FROM Integration_Checklists__r'+
            				  ' WHERE Is_Latest__c = true AND {2})'+
             				  ' FROM {3} '+
                               'WHERE Name =: masterName '+
                               'WITH SYSTEM_MODE ';
        String query = String.format(queryTemplate,
                                            new List<String> {String.join(intgMasterObjectFields, ','),
                                                	String.join(intgChecklistObjectFields, ','),
                                                      filterString ,
                                                	'Integration_Master__c'});      
        return Database.query(query);                        
    }

    /**
    * @description Created the function to query the master records with latest checklist.
    * @author Rohit Goel | 06-16-2023 
    * @param applicantId 
    * @param loanId 
    * @param masterName 
    * @return List<Integration_Master__c> 
    **/
     public static List<Integration_Master__c> getIntegrationMasterWithChecklist(Id applicantId, Id loanId, String masterName){
        List<String> intgMasterObjectFields = Utility.getFields(Integration_Master__c.SobjectType);
         List<String> intgChecklistObjectFields = Utility.getFields(Integration_Checklist__c.SobjectType);
        String queryTemplate = 'SELECT {0} '+
            				',(Select {1} FROM Integration_Checklists__r'+
            				  ' WHERE Is_Latest__c = true AND {2} limit 1)'+
             				  ' FROM {3} '+
                               'WHERE Name =: masterName '+
                               'WITH SYSTEM_MODE ';
        String query = String.format(queryTemplate,
                                            new List<String> {String.join(intgMasterObjectFields, ','),
                                                	String.join(intgChecklistObjectFields, ','),
                                                     applicantId != null ? ' Applicant__c =: applicantId ' : ' Loan__c =: loanId ',
                                                	'Integration_Master__c'});      
                                                    System.debug('@@@ query ' + query);
        return Database.query(query);                        
    }
    /**
    * @description To get the integration master record with checklist records
    * @param documentId 
    * @param masterName 
    * @return List<Integration_Master__c> 
    **/
    public static List<Integration_Master__c> getIntegrationMasterWithChecklist(Id documentId, String masterName){       
         List<String> intgMasterObjectFields = Utility.getFields(Integration_Master__c.SobjectType);
         List<String> intgChecklistObjectFields = Utility.getFields(Integration_Checklist__c.SobjectType);
         String queryTemplate = 'SELECT {0} '+
            				',(Select {1} FROM Integration_Checklists__r'+
                             ' WHERE Is_Latest__c = true AND Document_Checklist__c=: documentId Order by CreatedDate desc limit 1)'+
             				  ' FROM {2} '+
                               'WHERE Name =: masterName '+
                               'WITH SYSTEM_MODE ';
         String query = String.format(queryTemplate,
                                            new List<String> {String.join(intgMasterObjectFields, ','),
                                                	String.join(intgChecklistObjectFields, ','),
                                                	'Integration_Master__c'});      
        return Database.query(query);                   
    }
     /**
    * @description To create error response based in metadat configuration
    * @param settingName 
    **/
    public static void createErrorResponse(String settingName){
        RestResponse response = RestContext.response;
        API_Response_Mapping__mdt mapping = API_Response_Mapping__mdt.getInstance(settingName);
        if(mapping == null){
            throw new GenericException('Error Mapping not defined');
        }
        response.statusCode = Integer.valueof(mapping.Http_Status_Code__c);
        response.responseBody = Blob.valueof((new CustomAPIResponse('Failure', mapping.MasterLabel, new List<String>{mapping.Error_Message__c})).toString());
    }
      /**
    * @description To create error response based on setting name and request body in metadat configuration
    * @param settingName 
    * @param requestBody 
    **/
    
    public static void createErrorResponse(String settingName, Blob requestBody){
        
        RestResponse response = RestContext.response;
        try{
        API_Response_Mapping__mdt mapping = API_Response_Mapping__mdt.getInstance(settingName);
        if(mapping == null){
            throw new GenericException('Error Mapping not defined');
        }
        response.statusCode = Integer.valueof(mapping.Http_Status_Code__c);
        CustomAPIResponse.RequestInfo request = null;
        if(!String.isBlank(requestBody.toString()) ){
            request = (CustomAPIResponse.RequestInfo)JSON.deserialize(requestBody.toString(), CustomAPIResponse.RequestInfo.class);
        }
        response.responseBody = Blob.valueof((new CustomAPIResponse('Failure', mapping.DeveloperName, new CustomAPIResponse.Data(request))).toString());
    }
        Catch(Exception e)
        {
            API_Response_Mapping__mdt mapping = API_Response_Mapping__mdt.getInstance('ER00010');
            response.responseBody = Blob.valueof((new CustomAPIResponse('Failure', mapping.DeveloperName,  new List<String>{mapping.Error_Message__c,''})).toString()); //ex.getMessage()
            System.debug('@@@@exception' + e.getMessage());
        }
    }
    public static void createErrorResponse(String settingName, Blob requestBody, Exception ex){
        
        RestResponse response = RestContext.response;
        try{
        API_Response_Mapping__mdt mapping = API_Response_Mapping__mdt.getInstance(settingName);
        if(mapping == null){
            throw new GenericException('Error Mapping not defined');
        }
        response.statusCode = Integer.valueof(mapping.Http_Status_Code__c);
        CustomAPIResponse.RequestInfo request = null;
        if(!String.isBlank(requestBody.toString()) ){
            request = (CustomAPIResponse.RequestInfo)JSON.deserialize(requestBody.toString(), CustomAPIResponse.RequestInfo.class);
        }
        response.responseBody = Blob.valueof((new CustomAPIResponse('Failure', mapping.DeveloperName,  new List<String>{mapping.Error_Message__c,ex.getMessage()})).toString());
    }
        catch(Exception e)
        {
            API_Response_Mapping__mdt mapping = API_Response_Mapping__mdt.getInstance('ER00010');
            response.responseBody = Blob.valueof((new CustomAPIResponse('Failure', mapping.DeveloperName,  new List<String>{mapping.Error_Message__c,ex.getMessage()})).toString());           
            //System.debug('@@@@exception' + e.getMessage());
            //System.debug('@@@@exception' + e.getStackTraceString());
        }
    }
    
    public static void createErrorResponse(Exception ex){
        RestResponse response = RestContext.response;
        response.statusCode = Integer.valueof(400);
        try{
            response.responseBody = Blob.valueof((new CustomAPIResponse('Failure', 'System Error',  new List<String>{ex.getMessage()})).toString());
        }
        catch(Exception e)
        {
            response.responseBody = Blob.valueof((new CustomAPIResponse('Failure', 'System Error',  new List<String>{ex.getMessage()})).toString());           
        }
    }
    
     /**
    * @description To get the latest integration checklist record based on the given paramters
    * @param applicantId 
    * @param bankDetailId 
    * @param masterName 
    * @return Integration_Checklist__c
    **/

    public static Integration_Checklist__c getLatestIntegrationChecklist(Id applicantId,Id bankDetailId, String masterName){
    	List<Integration_Checklist__c> integrationChecklist = [SELECT Id, Status__c,Banking_Detail__c, Identifier_Number__c , 
                                                                  		 Applicant__c, Loan__c, Reference_ID__c, CreatedDate, 
                                                                  		Banking_Detail__r.ENach_Authentication_Mode__c,
                                                               			Response__c
                                                                  FROM Integration_Checklist__c
                                                   				  WHERE Banking_Detail__c =: bankDetailId And 
                                                                      Is_Latest__c = true And 
                                                                      Integration_Master__r.Name =: masterName AND 
                                                               		  Applicant__c = :applicantId WITH SYSTEM_MODE];
    	if(!integrationChecklist.isEmpty()){
            return integrationChecklist[0];
        } 
        return null;
    }
    
     /**
    * @description To get the latest integration checklist record based on the given paramters
    * @param documentChecklistId 
    * @param masterName 
    * @return Integration_Checklist__c
    **/
    public static Integration_Checklist__c getLatestIntegrationChecklist(Id documentChecklistId, String masterName){
        List<Integration_Checklist__c> integrationChecklist = [Select Id, Status__c, Loan__c, Document_Id__c, Response__c
                                                               FROM Integration_Checklist__c 
                                                               WHERE Document_Checklist__c =: documentChecklistId AND
                                                               		 Integration_Master__r.Name =: masterName
                                                                     WITH SYSTEM_MODE
                                                               		 Order by CreatedDate desc limit 1];
        if(!integrationChecklist.isEmpty()){
            return integrationChecklist[0];
        } 
        return null;
    }
}