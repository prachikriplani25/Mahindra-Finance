/**
** @author        
** @date          12/06/2023
** @description   This class is used for document related methods
** Test class : DocumentServiceTest
**
*/
public with sharing class DocumentService {
    
    public Static String whereClause = ' WHERE Loan__c =: applicationId AND ';
    /**
    * @description This method generated query for document checklist with all the fields
    * @return query 
    */
    public static String generateDocumentChecklistQuery(){
        List<String> fields = Utility.getFields(Document_Checklist__c.SobjectType);
        fields.add('Document_Master__r.VF_PageName__c');
        fields.add('Loan__r.Application_Id__c');
        fields.add('Loan__r.Lead_Id__c');
        fields.add('Loan__r.Loan_Account_Number__c');
        fields.add('Loan__r.StageName');
        fields.add('Document_Master__r.Data_Def_Name__c');
        fields.add('Document_Master__r.Data_Def_Index__c');
        fields.add('Document_Master__r.Lead_Id_Index__c');
        fields.add('Document_Master__r.Application_No_Index__c');
        fields.add('Document_Master__r.Doc_Type_Index__c');
        fields.add('Document_Master__r.Document_Sub_Category__c');
        fields.add('Document_Master__r.Folder_Index__c');
        fields.add('Document_Master__r.Document_Name__c');
        fields.add('Document_Master__r.Related_To__c');
        fields.add('Document_Master__r.Lan_No_Index__c');
        return 'SELECT '+ String.join(fields, ',')+ ' FROM '+String.Valueof(Document_Checklist__c.SobjectType);
    }
   
    /**
    * @description This method query document checklist
    * @param applicationId
    * @param checklistId
    * @return query 
    */
    public static List<Document_Checklist__c> getDocumentChecklist(Id applicationId, String checklistId){
        String queryTemplate = '{0} '+
                                whereClause+
            					'CheckList_Id__c =: checklistId '+
                               'WITH SYSTEM_MODE '+
            				   'ORDER BY Order__c ASC LIMIT 1';
        return Database.query(String.format(queryTemplate,
                                            new List<String> {generateDocumentChecklistQuery()}
                                           ));
    }
      /**====================================================================================
    Method Name: getDocumentChecklistByExtId
    Author Name: Abdul Hussain
    * @description  To get DocumentCheckList record using ext id
    * @param checklistId
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getDocumentChecklistByExtId(String checklistId){
        String queryTemplate = '{0} '+
            					'Where CheckList_Id__c =: checklistId '+
            				   ' WITH SYSTEM_MODE ORDER BY Order__c ASC LIMIT 1';
        System.debug('query==> ' + String.format(queryTemplate,
                                            new List<String> {generateDocumentChecklistQuery()}
                                           ));
        return Database.query(String.format(queryTemplate,
                                            new List<String> {generateDocumentChecklistQuery()}
                                           ));
    }
    /**====================================================================================
    Method Name: getDocumentChecklistByAction
    Author Name: Ashok Reddy
    * @description  To get DocumentCheckList rRecord
    * @param applicationId
    * @param actionField
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getDocumentChecklistByAction(Id applicationId, String actionField){
        String queryTemplate = '{0} '+
                                whereClause+
                                ' Active__c = true AND {1} = true ' +
                                ' WITH SYSTEM_MODE';
		return Database.query(String.format(
                                        queryTemplate,
                                        new List<String> {
                                            generateDocumentChecklistQuery(),
                                            String.escapeSingleQuotes(actionField)
                                        }));
    }

    /**====================================================================================
    Method Name: getDocumentChecklistByActionSuperApp
    Author Name: Ashok Reddy
    * @description  To get DocumentCheckList rRecord
    * @param applicationId
    * @param actionField
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getDocumentChecklistByActionSuperApp(Id applicationId, String actionField){
        List<String> documentChecklistFields = new List<String>();
        List<String> signerStatusFields = new List<String>();
        for(Schema.FieldSetMember fld : SObjectType.Document_CheckList__c.FieldSets.SuperApp_Esign_Initate_Request_Callback.getFields()) {
            documentChecklistFields.add(fld.getFieldPath());
        }
        for(Schema.FieldSetMember fld : SObjectType.Signer_Status__c.FieldSets.SuperApp_Esign_Initate_Request_Callback.getFields()) {
            signerStatusFields.add(fld.getFieldPath());
        }

        String queryTemplate = 'SELECT {0} , (SELECT {1} from Signer_Status__r) FROM Document_Checklist__c '+
                                whereClause+
                                ' Active__c = true AND {2} = true ' +
                                ' WITH SYSTEM_MODE';

        System.debug(String.format(
                                        queryTemplate,
                                        new List<String> {
                                            String.join(documentChecklistFields, ','),
                                            String.join(signerStatusFields, ','),
                                            String.escapeSingleQuotes(actionField)
                                        }));
		return Database.query(String.format(
                                        queryTemplate,
                                        new List<String> {
                                            String.join(documentChecklistFields, ','),
                                            String.join(signerStatusFields, ','),
                                            String.escapeSingleQuotes(actionField)
                                        }));
    }


     /**====================================================================================
    Method Name: getDocumentChecklistByStatus
    Author Name: Ashok Reddy
    * @description  To get DocumentCheckList rRecord
    * @param applicationId
    * @param statusField
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getInitiatedDocumentChecklist(Id applicationId, String statusField){
		String queryTemplate = '{0} '+
                                whereClause+
                                ' Active__c = true AND {1} = \'Initiated\' ' +
                                ' WITH SYSTEM_MODE';
 
		return Database.query(String.format(
                                        queryTemplate,
                                        new List<String> {
                                            generateDocumentChecklistQuery(),
                                            String.escapeSingleQuotes(statusField)
                                        }));
    }
    /**====================================================================================
    Method Name: getInitiatedAndInProgessDocumentChecklist
    Author Name: Snehil Jaiswal
    * @description  To get DocumentCheckList rRecord
    * @param applicationId
    * @param statusField
    * @param action
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getInitiatedAndInProgessDocumentChecklist(Id applicationId, String statusField, String action){
        String filter = action == GlobalConstants.ACTION_INITIATE_ESIGN ?  ' ({1} = \'Initiated\' OR {1} = \'eSign - In Progress\')' : ' {1} = \'Initiated\' ';
		String queryTemplate = '{0} '+
                                whereClause+
                                ' Active__c = true AND ' + filter +
                                ' WITH SYSTEM_MODE';
		return Database.query(String.format(
                                        queryTemplate,
                                        new List<String> {
                                            generateDocumentChecklistQuery(),
                                            String.escapeSingleQuotes(statusField)
                                        }));
    }
    
    /**====================================================================================
    Method Name: getDocumentMasters
    Author Name: Bhavesh Sharma
    * @description  This method returns all document masters
    * @return List<Document_Master__c>
    * ===========================================================================================
    */  
    public static List<Document_Master__c> getDocumentMasters(){
        List<Document_Master__c> documentMasterRecords = new List<Document_Master__c>();
        String query = 'SELECT ';
        List<String> fieldList = Utility.getFields(Document_Master__c.SobjectType);
        for(String field : fieldList) {
            query += field +',';
        }
        query = query.removeEnd(',');
        query+=' FROM Document_Master__c WHERE Active__c = true WITH SYSTEM_MODE';
        documentMasterRecords = Database.query(String.escapeSingleQuotes(query));
        return documentMasterRecords;
    }

     /**
    * @description get document checklist
    * @param  applicationId
    * @param  filterCondition
    * @param dummy
    * @return list of document checklist records
    */
   public static List<Document_Checklist__c> getDocumentCheckList(Id applicationId, String filterCondition, boolean dummy){

        String queryTemplate = '{0}'+
                             whereClause+
                             ' Active__c = true AND {1} ' +
                             ' WITH SYSTEM_MODE';
    
        return Database.query(String.format(
                                            queryTemplate,
                                            new List<String> {
                                                generateDocumentChecklistQuery(),
                                                String.escapeSingleQuotes(filterCondition)
                                            }
                                        ));
	}
      /**
    * @description get do document checklist
    * @param  applicationId
    * @param  documentName
    * @return List<Document_Checklist__c>
    */
    public static List<Document_Checklist__c> getDODocumentCheckList(Id applicationId,String documentName){

        String queryTemplate = '{0}'+
                             whereClause+
                             ' Active__c = true AND Document_Name__c =:documentName' +
                             ' WITH SYSTEM_MODE';
    
        return Database.query(String.format(
                                            queryTemplate,
                                            new List<String> {
                                                generateDocumentChecklistQuery()
                                            }
                                        ));
        }
    
    /**
    * @description get do document checklist
    * @param  applicationId
    * @param  documentName
    * @return List<Document_Checklist__c>
    */
    public static List<Document_Checklist__c> getDODocumentCheckList(Id applicationId,String documentName, Id relatedLoanApplicationId){

        String queryTemplate = '{0}'+
                             whereClause+
                             ' Active__c = true AND Document_Name__c =:documentName ' +
            				 ' AND Related_Loan_Application__c =:relatedLoanApplicationId ' +
                             ' WITH SYSTEM_MODE';
    
        return Database.query(String.format(
                                            queryTemplate,
                                            new List<String> {
                                                generateDocumentChecklistQuery()
                                            }
                                        ));
        }
    
    /**
    * @description This method return the status field curresponding to action
    * @param  action
    * @return field name
    */
    public static string getStatusFieldByAction(String action){
        String statusField;
        if(action == GlobalConstants.ACTION_GENERATE_DOCUMENTS){
            statusField = 'Document_Generation_Status__c';
        }
        else if(action == GlobalConstants.ACTION_INITIATE_ESTAMP){
            statusField = 'eStamp_Status__c';
        }
        else if(action == GlobalConstants.ACTION_INITIATE_ESIGN){
            statusField = 'eSign_Status__c';
        }
        return statusField; 
    }
    
    /**
    * @description This method returns field set name per action
    * @param  action
    * @return field set name
    */
    public static string getFieldSetByAction(String action){
        String fieldSetName;
        if(action == GlobalConstants.ACTION_GENERATE_DOCUMENTS){
            fieldSetName = 'DocumentGenerationResponse';
        }
        else if(action == GlobalConstants.ACTION_INITIATE_ESTAMP){
            fieldSetName = 'EStampResponse';
        }
        else if(action == GlobalConstants.ACTION_INITIATE_ESIGN){
            fieldSetName = 'ESignResponse';
        }
        return fieldSetName; 
    }
    
    /**
    * @description This method returns required field name by cction
    * @param  action
    * @return field name
    */
    public static string getIsRequiredFieldByAction(String action){
        String field;
        if(action == GlobalConstants.ACTION_GENERATE_DOCUMENTS){
            field = 'Is_System_Generated__c';
        }
        else if(action == GlobalConstants.ACTION_INITIATE_ESTAMP){
            field = 'Is_eStamp_Needed__C';
        }
        else if(action == GlobalConstants.ACTION_INITIATE_ESIGN){
            field = 'Is_eSign_Needed__C';
        }
        return field; 
    }
     /**====================================================================================
    Method Name: getDocCheckListRecordByFieldSetName
    Author Name: Abdul Hussain
    * @description  This method returns a list of document checklist records fields from fieldset
    * @param fieldSetName
    * @param documentChecklistIds   
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getDocCheckListRecordByFieldSetName(String fieldSetName,Set<Id> documentChecklistIds){
        List<Document_Checklist__c> documentChecklistRecords = new List<Document_Checklist__c>();
        if(String.isBlank(fieldSetName) || documentChecklistIds == null){
            return null;
        }
        String query = 'SELECT ';
        Schema.SObjectType documentChecklistSobjectType = ((SObject)Type.forName('Document_Checklist__c').newInstance()).getSObjectType();
           
        List<Schema.FieldSetMember>  fieldSetMemberList = documentChecklistSobjectType.getDescribe()
                                                             .FieldSets.getMap().get(fieldSetName)
                                                             .getFields();
        for(Schema.FieldSetMember field : fieldSetMemberList) {
            query += field.getFieldPath() +',';
        }
        query = query.removeEnd(',');
        query+=' FROM Document_Checklist__c WHERE Id IN:documentChecklistIds WITH SYSTEM_MODE';
        documentChecklistRecords = Database.query(String.escapeSingleQuotes(query));

        return documentChecklistRecords;

    }
     /**====================================================================================
    Method Name: getDocCheckListStatusByActionFOS
    Author Name: Abdul Hussain
    * @description  This method returns status of the document checklist for the specific action
    * @param documentChecklistRecs
    * @param action   
    * @return String
    * ===========================================================================================
    */  
    public static String getDocCheckListStatusByActionFOS(List<Document_Checklist__c> documentChecklistRecs,String action){
        
        if(documentChecklistRecs ==  null || String.isBlank(action)){
            return null;
        }
        String statusField = DocumentService.getStatusFieldByAction(action); 
        Boolean isAllFailed = true;
        Boolean isAllCompleted= true;
        String message ='';
        for(Document_Checklist__c docList: documentChecklistRecs){
          Object statusObj = docList.get(statusField);
          String statusValue = statusObj != null ? (String)statusObj : '';
          // If status is  completed or failed that means document checklist partially completed
         if(statusValue?.toLowerCase()?.contains('failed')){
            isAllCompleted = false;
          }
          else if(statusValue == GlobalConstants.COMPLETED || statusValue == GlobalConstants.SIGNED_BY_MAHINDRA_FINANCE){
            isAllFailed = false;
          }
        }
       
        if(!isAllFailed && isAllCompleted){
            message = GlobalConstants.ALL_COMPLETED;
        }else if(isAllFailed && !isAllCompleted){
            message = GlobalConstants.ALL_FAILED;
        }else if(!isAllFailed && !isAllCompleted){
            message = GlobalConstants.PARTIALLY_COMPLETED;
        }
       
        return message;
    }
     /**====================================================================================
    Method Name: getDocCheckListStatusByAction
    Author Name: Abdul Hussain
    * @description  This method returns status of the document checklist for the specific action
    * @param documentChecklistRecs
    * @param statusField   
    * @return String
    * ===========================================================================================
    */  
    public static String getDocCheckListStatusByAction(List<Document_Checklist__c> documentChecklistRecs,String statusField){
       

        if(documentChecklistRecs ==  null || String.isBlank(statusField)){
            return null;
        }
       
        Boolean isAllInitiated= true;
        Boolean isAllFailedToInitiate= true;
        String message ='';
        for(Document_Checklist__c docList: documentChecklistRecs){
          Object statusObj = docList.get(statusField);
          String statusValue = statusObj != null ? (String)statusObj : '';
          Boolean isResend = statusField == 'eSign_Status__c' && statusValue == GlobalConstants.ESIGN_IN_PROGRESS;
          // If status is not INITIATED that means document checklist partially completed
          if(statusValue != GlobalConstants.INITIATED && !isResend){
            isAllInitiated = false;
           }else if(statusValue == GlobalConstants.INITIATED || isResend){
             isAllFailedToInitiate = false;
           }
        }
       
        if(!isAllFailedToInitiate && isAllInitiated){
            message = GlobalConstants.ALL_INITIATED;
        }else if(isAllFailedToInitiate && !isAllInitiated){
            message = GlobalConstants.ALL_FAILED_TO_INITIATED;
        }else if(!isAllFailedToInitiate && !isAllInitiated){
            message = GlobalConstants.PARTIALLY_INITIATED;
        }
        return message;
    }
    /**====================================================================================
    Method Name: getDeferredDocumentChecklist
    Author Name: Abdul Hussain
    * @description  This method returns the deferral document checklist for the specific application Id
    * @param applicationId
    * @return List<Document_Checklist__c>
    * ===========================================================================================
    */  
    public static List<Document_Checklist__c> getDeferredDocumentChecklist(Id applicationId,
                                                                        Id approvalRecordId){
        List<String> fields = Utility.getFields(Document_Checklist__c.SobjectType);
        String queryTemplate = 'SELECT {0} '+
                                'FROM Document_Checklist__c WHERE Deferred__c = TRUE AND Loan__c=:applicationId '+
                                'AND Approval__c =:approvalRecordId '+
                                'WITH SYSTEM_MODE';
        return Database.query(String.format(queryTemplate,new List<String>{String.join(fields, ',')}));
    }
    /**
* @author Rajat Bhatt | 22-07-2024
* @description This method returns Document Template Id
* @param Applicant__c
* @param String
* @return String
* */        
    public DocumentTemplateId__mdt getDocumentTemplateId(Opportunity objLoan, Applicant__c objApplicant ,String documentMasterName) { //MT-17839
        Map<String, DocumentTemplateId__mdt> customMetadataMap = DocumentTemplateId__mdt.getAll();
        DocumentTemplateId__mdt selectedTemplate; //MT-17839
        //PL-19291: Match Combined Document metadata to the newest BRE output.
        Boolean isCoLending = false;
        if(documentMasterName == 'Combined Document'){
            List<BRE_Output__c> latestBREOutput = [SELECT Co_Lending_Flag__c FROM BRE_Output__c WHERE Loan__c = :objLoan.Id WITH SYSTEM_MODE ORDER BY CreatedDate DESC, Id DESC LIMIT 1];
            isCoLending = !latestBREOutput.isEmpty() && latestBREOutput[0].Co_Lending_Flag__c == true;
        }
        //PL-19291
        
        for (DocumentTemplateId__mdt template : customMetadataMap.values()) {
            // PAIBT is selected separately by the existing product check in the generation handler.
            //MT-17839
            if(template.DeveloperName == 'Combined_Document_PAIBT'){
                continue;
            }
            if(template.Document_Master_Name__c == documentMasterName){
                if(documentMasterName == 'Combined Document' && template.Co_Lending__c != isCoLending){ //PL-19291:
                    continue;
                }
                Boolean isApplicantMatching = isMatching(template.Filter_Criteria__c, objApplicant);
                Boolean isLoanAppMatching = template.Loan_Filter_Criteria__c == null
                    || isMatching(template.Loan_Filter_Criteria__c, objLoan);
                if(isApplicantMatching && isLoanAppMatching){
                    selectedTemplate = template;
                    break;
                }
            }
        }
        return selectedTemplate;
    }
    
    private boolean isMatching(String criteria, Sobject obj){
         String[] criteriaList = criteria.split(',');
         Boolean allCriteriaMatch = true;
        for (String criterion : criteriaList) {
            String[] parts;
            if(criterion.contains('!=')){
                parts = criterion.split('!=');
            }else{
                parts = criterion.split('=');
            } 
            if (parts.size() != 2) {
                continue;	// Invalid format, skiping this criterion
            }            
            String fieldName = parts[0].trim();
            String expectedValue = parts[1].trim();
            
            if (expectedValue.startsWith('\'') && expectedValue.endsWith('\'')) {
                expectedValue = expectedValue.substring(1, expectedValue.length() - 1);
            }
            Object fieldValue = obj.get(fieldName); 
            if (fieldValue == null || (criterion.contains('!=') ? (String.valueOf(fieldValue).equalsIgnoreCase(expectedValue)) : (!String.valueOf(fieldValue).equalsIgnoreCase(expectedValue) && criterion.contains('='))) ) { // Comparing the field value with the expected value
                allCriteriaMatch = false;
                break;
            }
        }
        return allCriteriaMatch;
    }
}