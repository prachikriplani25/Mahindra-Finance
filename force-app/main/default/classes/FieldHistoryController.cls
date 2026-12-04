/**
* @description       : Controller class for Field History Component
* @author            : Rohit Goel
* @group             : 
* @last modified on  : 22-03-2024
* @last modified by  : Snehil Jaiswal
**/
public without sharing class FieldHistoryController {
    public static Id parentId; // to store the record Id
    public static Boolean setMetadataData =  true;
    public static String objectAPIName ; // to store the parent object
    public static List<AuditWrapper> wrapperRecords = new List<AuditWrapper>();
    public static Map<String,String> apitoLabel = new Map<String,String>();
    public static String dataType = 'EntityId'; // We are skipping data type of entity ID
    public static Map<String, Map<String,Audit_History_Filter_Setting__mdt>> filterRecordMap = new Map<String, Map<String,Audit_History_Filter_Setting__mdt>>();
    /**
    * @description This method is created to retrieve all the audit history data
    * @author Rohit Goel | 09-07-2023 
    * @param recordId 
    * @param objectAPIName
    * @return List<AuditWrapper> 
    **/
    @AuraEnabled(cacheable = true)
    public static List<AuditWrapper> getAuditData(String recordId, String objectAPIName){
        try {
            getAuditFilterSettings();
            List<Audit_History_Setting__mdt> auditHistoryRecord = setMetadataData ? Audit_History_Setting__mdt.getall().values() : null;
            parentId = recordId;
            List<String> objectNames = new List<String>();
            for(Audit_History_Setting__mdt inp : auditHistoryRecord){
                objectNames.add(inp.Label);
            }
            // Calling the describe  result method to create a map with object and field api names to their corresponding label names.
            describeResult(objectNames);
            
            // Calling the method to query audit history object for each entryone by one and create list of sobject
            for(Audit_History_Setting__mdt input : auditHistoryRecord){
                queryHistoryObjectWithJSON(input);
            }
        } catch (Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
            throw e;
        }
        system.debug(wrapperRecords);
        return wrapperRecords;
    }
    /**
    * @description This method is used to query audit history object for each corresponding object passed in LWC
    * @author Rohit Goel | 09-07-2023 
    * @param input  
    **/
    public static void queryHistoryObjectWithJSON(Audit_History_Setting__mdt input){
        try{
            String objectName = input.Label;
            String relationshipField = input.Relationship_Field__c;
            String identifier = input.Identifier__c;
            String fieldsToSkip = input.Field_List__c;
            // We are using Test.isrunningTest because history objects are not available in test class
            Boolean flag = Test.isRunningTest() ? true :false;
            // parentId,ObjectNameId
            String obj = flag == false ? objectName != 'Opportunity' ? objectName.endsWith('__c') ?  objectName.removeEnd('__c') + '__History' : objectName+'History' : 'OpportunityFieldHistory' : objectName;
            String field = objectName.endsWith('__c') ? 'Parent.'+relationshipField : objectName+'Id';
            String identifierField = objectName.endsWith('__c') ? 'Parent.'+identifier : objectName+'.'+identifier;
            String getSobject = objectName.endsWith('__c') ? 'Parent' : objectName;
            String urlField = objectName.endsWith('__c') ? 'ParentId' : objectName+'Id' ;
            String query;
            List<String> profileName = App_Constants__mdt.getInstance('Activity_History_CPC_Profile').Value__c?.split(',') ;
            Set<String> cpcProfileID= new Set<String>(); // get the set of profile Id 
            for(Profile profileObj : [Select Id,Name from Profile where Name IN :profileName WITH SYSTEM_MODE]){
                cpcProfileID.add(profileObj.Id);
            }
            List<String> fieldsToSkipList = fieldsToSkip != null ? fieldsToSkip.split(',') : new List<String>();
            List<OpportunityFieldHistory> fieldHistoryList = [SELECT CreatedDate FROM 
                                                              OpportunityFieldHistory 
                                                              WHERE Field = 'Is_PostSanction_Resubmitted__c' OR 
                                                              Field = 'Is_PreDO_Resubmitted__c' 
                                                              WITH SYSTEM_MODE 
                                                              ORDER BY CreatedDate ASC LIMIT 1];
            
            DateTime isResubmittedDate = !fieldHistoryList.isEmpty() ? fieldHistoryList[0].CreatedDate : null;    
          
            if(flag == false){
                query = 'SELECT Id,CreatedDate, DataType, NewValue, OldValue,Field,CreatedById,  '+ identifierField  + ',' + urlField +
                    	' FROM ' + obj +
                        ' WHERE '+ field + '=: parentId' + ' AND  datatype != :dataType'+
                        ((!String.isBlank(input.Filter_Condition__c) && flag == false) ? ' AND '+input.Filter_Condition__c: '');   
            }
            else {
                query = 'SELECT Id,createdDate,CreatedById, '+ identifier +' FROM '  + obj;
                query += ((!String.isBlank(input.Filter_Condition__c) && flag == false) ? ' WHERE '+input.Filter_Condition__c: '');   
            }
            if(cpcProfileID.contains(userinfo.getProfileId()) && isResubmittedDate != null){
                query+= (query.contains('WHERE') ? ' AND ': ' WHERE ') + ' CreatedDate >=: isResubmittedDate AND Field NOT IN : fieldsToSkipList' ;
            }
            query+=' order by createdDate desc';
            
            System.debug(LoggingLevel.INFO, query);
            List<Sobject> objectData  = Database.query(String.escapeSingleQuotes(query),AccessLevel.SYSTEM_MODE);
            // Step 2: Collect all User IDs from the initial query result
			Set<Id> userIds = new Set<Id>();
			for (SObject s : objectData) {
   			 if (s.get('CreatedById') != null) {
      	     userIds.add((Id) s.get('CreatedById'));
    		}
 
		}

		// Step 3: Query the User object to get names for these User IDs
		Map<Id, User> userMap = new Map<Id, User>([SELECT Id, Name, FederationIdentifier, Profile.Name FROM User WHERE Id IN :userIds WITH SYSTEM_MODE]);

            for(Sobject s : objectData){
                AuditWrapper a = new AuditWrapper();
                SObject tempObj = flag == false ? s.getSObject(getSobject) : null;
                String name = tempObj != null ? (String) tempObj.get(identifier) : 'Test';
                a.objectName =apitoLabel.containsKey(objectName) ? apitoLabel.get(objectName) +' - ' + name : objectName; 
                a.id = s.Id;
                a.createdDate = String.valueOf(s.get('CreatedDate')+'Z'); // date conversion
                a.modifiedById = String.valueOf(s.get('CreatedById'));
                 
   			 // Fetch the CreatedBy name
   			 if (userMap.containsKey((Id) s.get('CreatedById'))) {
        		a.lastModifiedByName = userMap.get((Id) s.get('CreatedById')).Name;
                a.lastModifierSapId = userMap.get((Id) s.get('CreatedById')).FederationIdentifier;
                a.lastModifierProfileName = userMap.get((Id) s.get('CreatedById')).Profile.Name;
   			 }
                String fieldValue = flag == false ? String.valueOf(s.get('Field')) : String.valueOf(s.get('Name'));
                a.fieldName = apitoLabel.containsKey(fieldValue.toLowercase()) ? apitoLabel.get(fieldValue.toLowercase()) : fieldValue; 
                a.oldValue = flag == false ? returnDateOrString(String.valueOf(s.get('OldValue'))) : String.valueOf(s.get('Name')) ; 
                a.newValue = flag == false ? returnDateOrString(String.valueOf(s.get('NewValue'))) : String.valueOf(s.get('Name'));
                a.objectURL = flag == false ? '/'+String.valueOf(s.get(urlField)) : '/'+String.valueOf(s.get('Id'));
                a.objectAPIName = objectName.toLowercase();
                a.fieldAPIName = fieldValue.toLowerCase();
                //a.fieldType = filterRecordMap.get(objectName + '-' + fieldValue)?.Type__c != null ? filterRecordMap.get(objectName + '-' + fieldValue)?.Type__c : 'User';
                Audit_History_Filter_Setting__mdt filterMetadata = filterRecordMap.get(a.objectAPIName + '-' + a.fieldAPIName) != null ? getValueFromMetadata(filterRecordMap.get(a.objectAPIName + '-' + a.fieldAPIName), a.lastModifierSapId, a.lastModifierProfileName) : null;
                if(filterMetadata != null){
                    a.fieldType = filterMetadata.Type__c;
                    a.fieldOwner = filterMetadata.Owner__c;
                } else{
                    a.fieldType = 'User';
                    a.fieldOwner = '';
                }
                //a.fieldOwner = a.lastModifierSapId != null && (filterRecordMap.get(objectName + '-' + fieldValue)?.Modifier_SAP_ID__c?.contains(a.lastModifierSapId) == true || 
                                //filterRecordMap.get(objectName + '-' + fieldValue)?.Modifier_Profile_Developer_Name__c?.contains(a.lastModifierProfileName)  == true)
                                //? filterRecordMap.get(objectName + '-' + fieldValue).Owner__c : '';
                wrapperRecords.add(a);
            }
            wrapperRecords.sort();
        }
        catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
            throw e;
        } 
    }

	/**
    * @description Function to check the given string is Datetime or String
    * @param valueStr string value
    * @return Boolean
    **/    
    public static Boolean checkDatetimeString(String valueStr){
        Boolean result = false;
        if(valueStr != null && valueStr != ''){ 
            String regex = '[0-9]{4}-[0-9]{0,2}-[0-9]{0,2} [0-9]{0,2}:[0-9]{0,2}:[0-9]{0,2}';
            Matcher matcher = Pattern.compile(regex).matcher(valueStr);
            result = matcher.find();
        }
        return result;
    }

    /**
    * @description Function to Get Owner and Type of the audit history
    * @param filterRecordMap
    * @param sapId
    * @param profileName
    * @return Audit_History_Filter_Setting__mdt
    **/    
    public static Audit_History_Filter_Setting__mdt getValueFromMetadata(Map<String, Audit_History_Filter_Setting__mdt> filterRecordMap, String sapId, String profileName){
        system.debug(filterRecordMap);
        for(String key : filterRecordMap.keySet()){
            List<String> keyList = key.split(';');
            if( (sapId != null && keyList.contains(sapId)) || (profileName != null && keyList.contains(profileName))){
                return filterRecordMap.get(key);
            }
        } 
        return filterRecordMap.get('Default');
    }
    
    /**
    * @description Function to return date or string
    * @param valueStr string value
    * @return String
    **/
    public static String returnDateOrString(String valueStr){
        if(valueStr != null && valueStr != ''){ 
            DateTime dateValue = null; 
            if(checkDatetimeString(valueStr)) {
                valueStr = valueStr.replace('T', ' '); 
                valueStr = valueStr.replace('Z', ''); 
                dateValue = DateTime.valueOfGmt(valueStr);
                return String.valueOf(dateValue.format(GlobalConstants.DEFAULT_DATEFORMAT,GlobalConstants.DEFAULT_TIMEZONE));
            } else {
                return valueStr;
            }
        }
        return valueStr;
    }
    
    /**
    * @description Function to create map of api name to their corresponding labels
    * @author Rohit Goel | 09-07-2023 
    * @param objectNames 
    **/
    public static void describeResult(List<String> objectNames){
        Map<String , Schema.SObjectType> globalDescription = Schema.getGlobalDescribe();
        Map<String,Schema.SObjectField> fields = new Map<String,Schema.SObjectField> ();
        try{
            for(String obj : objectNames){
                Schema.sObjectType sObjType = globalDescription.get(obj);    
                Schema.DescribeSObjectResult sObjectResult = sObjType.getDescribe();
                apitoLabel.put(obj,sObjectResult.getLabel());
                fields.putAll(sObjectResult.fields.getMap());
            }
            for(String name : fields.keySet()){
                apitoLabel.put(name,fields.get(name).getDescribe().getlabel());
            }
        }
        catch(Exception ex){
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
            throw e;
        }
    }

    /**
    * @description This method is created to retrive filter settings for audit history
    * @author Deepesh Bansal | 06-08-2025
    * @return List<AuditWrapper> 
    **/
    @AuraEnabled(cacheable = true)
    public static void getAuditFilterSettings(){
        try {
            List<Audit_History_Filter_Setting__mdt> allFilterRecord = [SELECT Id, Field_Names__c, Modifier_SAP_ID__c, Modifier_Profile_Developer_Name__c, 
                                                                              Owner__c, Type__c, Audit_History_Setting__r.MasterLabel 
                                                                              FROM Audit_History_Filter_Setting__mdt WITH SYSTEM_MODE];

            for(Audit_History_Filter_Setting__mdt filterRecord : allFilterRecord){
                for(String fieldName : filterRecord.Field_Names__c.split(';')){
                    String key = (filterRecord.Audit_History_Setting__r.MasterLabel + '-' + fieldName.trim()).toLowerCase();
                    if(!filterRecordMap.containsKey(key)){
                        filterRecordMap.put(key, new Map<String, Audit_History_Filter_Setting__mdt>());
                        filterRecordMap.get(key).put(filterRecord.Modifier_SAP_ID__c != null? 
                                                    filterRecord.Modifier_SAP_ID__c : filterRecord.Modifier_Profile_Developer_Name__c != null ? 
                                                    filterRecord.Modifier_Profile_Developer_Name__c : 'Default', filterRecord);
                    } else{
                        filterRecordMap.get(key).put(filterRecord.Modifier_SAP_ID__c != null? 
                                                    filterRecord.Modifier_SAP_ID__c : filterRecord.Modifier_Profile_Developer_Name__c != null ? 
                                                    filterRecord.Modifier_Profile_Developer_Name__c : 'Default', filterRecord);
                    }
                }
            }
        } catch (Exception ex) {
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
            throw e;
        }
    }

    /**
    * @description       : Wrapper class for Field History Component
    * @author            : Rohit Goel
    **/
    public class AuditWrapper implements Comparable{
        @AuraEnabled public string objectName ;
        @AuraEnabled public string id ;
        @AuraEnabled public string createdDate ;
        @AuraEnabled public string fieldName ;
        @AuraEnabled public string oldValue ;
        @AuraEnabled public string newValue ;
        @AuraEnabled public String objectURL;
        @AuraEnabled public String lastModifiedByName;
        @AuraEnabled public String modifiedById;
        @AuraEnabled public String objectAPIName;
        @AuraEnabled public String fieldAPIName;
        @AuraEnabled public String lastModifierSapId;
        @AuraEnabled public String lastModifierProfileName;
        @AuraEnabled public String fieldType;
        @AuraEnabled public String fieldOwner;
        
        /**
        * @description This method is implemented because of interface, here we are comparing values to sort the list
        * @author Rohit Goel | 09-07-2023 
        * @param compareTo 
        * @return Integer 
        **/
        public Integer compareTo(Object compareTo) 
        {
            // We have removed the try catch as parent function already contains it.
            AuditWrapper audit = (AuditWrapper) compareTo;
            if (DateTime.valueOf(createdDate) < DateTime.valueOf(audit.createdDate))
            {
                return 1;
            }
            if (DateTime.valueOf(createdDate) > DateTime.valueOf(audit.createdDate))
            {
                return -1;
            }
            return 0;
        }
    }

}