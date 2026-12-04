/**
* @author Nikhil
* @date 23/08/2024
* @description Class written to control the logic for ObjectRelatedListComponent
* @testClass ObjectDetailSectionCmpCtrlTest
**/
public with sharing class ObjectDetailSectionComponentController {
    
     /**
    * @description Returns the name of field set from fieldset Mappings metadata.
    * @param objectApiName
    * @param recordTypeName
    * @return string
    */ 
    @AuraEnabled(cacheable=true)
    public static string getFieldsetMappingsMdt(string objectApiName, string recordTypeName){
        try {
            list<FieldSet_Mapping__mdt>  fieldSetMappingList =  [SELECT Field_Set_Name__c 
                                                                FROM FieldSet_Mapping__mdt 
                                                                WHERE Object_Api_Name__c=:objectApiName 
                                                                AND RecordType_Name__c LIKE :('%'+recordTypeName+'%') WITH SYSTEM_MODE];
            return JSON.serialize(fieldSetMappingList[0]);
        	} catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    /**
    * @description Returns the list of fields present in Field Sets.
    * @param objectApiName
    * @param tabName
    * @return string
    */ 
    @AuraEnabled(cacheable=true)
    public static string getObjectDetailsSectionMdt(string objectApiName, string tabName){
        
            list<Object_Detail_Section_setting__mdt>  sectionDetailsList =  [SELECT Child_Object_Api_Name__c,child_Relationship_Name_of_Object__c,Field_Set_Name_2__c,No_Record_types__c,Child_Record_Filter_Condition__c,
            	                                                    	Parent_Object_Api_Name__c,Section_Label__c,Index__c,Section_Label_2__c,Display_field__c,Editable_Stage__c,Stage_Field_Name__c,
                                                                    	Is_Editable_Section_2__c, Is_Editable_Section_1__c
                                                                    	FROM Object_Detail_Section_setting__mdt 
                                                                     	WHERE Parent_Object_Api_Name__c=:objectApiName AND Tab_Name__c=:tabName WITH SYSTEM_MODE ORDER BY Index__c];
            system.debug('sectionDetailsList : '+JSON.serialize(sectionDetailsList));
            return JSON.serialize(sectionDetailsList);
        	
    }
    
    /**
    * @description Returns the list of fields present in Field Sets.
    * @param objectApiName
    * @param recordId
    * @param relatedListId
    * @param displayField
    * @param noRecordType
    * @param filterCondition
    * @return string
    */ 
     @AuraEnabled(cacheable=true)
    public static string getRelatedListRecords(string objectApiName,string recordId,string relatedListId,string displayField,boolean noRecordType,string filterCondition){
         string returnString;
        try {
            String childQuery;
            if(noRecordType){
                if(filterCondition != '' && filterCondition != null){
                    childQuery = '(SELECT id,'+displayField+' FROM '+relatedListId+' WHERE '+filterCondition+')';
                }else{
                    childQuery = '(SELECT id,'+displayField+' FROM '+relatedListId+')';
                }
            }else{
                if(filterCondition != '' && filterCondition != null){
                    childQuery = '(SELECT id,RecordType.DeveloperName,'+displayField+' FROM '+relatedListId+' WHERE '+filterCondition+')';
                }else{
                 childQuery = '(SELECT id,RecordType.DeveloperName,'+displayField+' FROM '+relatedListId+')';
                }
            }
            String queryTemplate = 'SELECT id,{0} childRecords '+
             							'FROM {1} '+
                               			'WHERE Id =: recordId '+
                               			'WITH SYSTEM_MODE ';
            List<sObject> objList = Database.Query(String.format(queryTemplate, new List<String>{childQuery,ObjectApiName}));
            if(!objList.isEmpty()){
            	List<Sobject> childList = objList[0].getSObjects(relatedListId);
                returnString = JSON.serialize(childList);
            	}
            return returnString;
        	} catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    
    /**
    * @description This method is used to update the records from LWC.
    * @param sobjectList 
    * @return string
    */ 

    @auraEnabled
    public static string updateRecords(List<sObject> sobjectList){
        string result;
        try{   
            sobjectList.sort();
            Database.SaveResult[] updateResults = Database.update(sobjectList, true);
            result =  JSON.serialize(updateResults);
        }catch (Exception e) {
            result =e.getMessage();
        }
        return result;
    }

    /**
    * @description wrapper to store fieldNamd And Permission.
    */ 
    public class FieldAndFslWrapper{
         /** @description variable to store fieldName*/
        @auraEnabled public string fieldName {get; set;}
         /** @description variable to store permission*/
        @AuraEnabled public boolean isEditable {get; set;}
    }


    /**
    * @description Returns the list of fields present in Field Sets.
    * @param fieldSetName 
    * @param objectApiName
    * @param recordId
    * @return List<FieldAndFslWrapper> 
    */ 
    @AuraEnabled(cacheable=true)
    public static  list<FieldAndFslWrapper> getFieldSetData(string fieldSetName,string objectApiName,string recordId){
        try {
            boolean canEditRecord = hasRecordEditAccess(recordId);
            list<FieldAndFslWrapper> fieldAndFslWrapperList = new list<FieldAndFslWrapper>();
            Type t = Type.forName(objectApiName);
            SObject sobj = (SObject)t.newInstance();
            Schema.SObjectType sObjectTypeObj = sobj.getSObjectType();
            Schema.DescribeSObjectResult describeSObjectResultObj = sObjectTypeObj.getDescribe();
            Schema.FieldSet fieldSetObj = describeSObjectResultObj.FieldSets.getMap().get(fieldSetName);
            List<Schema.FieldSetMember> fieldSetMemberList =  fieldSetObj.getFields();
            if (fieldSetMemberList != null){
                    for (Schema.FieldSetMember field : fieldSetMemberList){
                        FieldAndFslWrapper fls = new FieldAndFslWrapper();
                        fls.fieldName = field.getFieldPath();
                        fls.isEditable = canEditRecord ? hasEditAccess(field.getFieldPath(),describeSObjectResultObj) : false;
                        fieldAndFslWrapperList.add(fls);
                    }
                }
        return fieldAndFslWrapperList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
    * @description Returns the list of fields present in Field Sets.
    * @param recordId 
    * @param stageName 
    * @param stageFieldName
    * @param fieldSetName
    * @param objectApiName
    * @param parentObjApiName
    * @return List<FieldAndFslWrapper> 
    */ 
    @AuraEnabled(cacheable=true)
    public static  list<FieldAndFslWrapper> getFieldSetDataWithStageName(string recordId,string stageName,string stageFieldName,string fieldSetName,string objectApiName,string parentObjApiName){
        try {
            boolean canEditRecord = hasRecordEditAccess(recordId);
            list<FieldAndFslWrapper> fieldAndFslWrapperList = new list<FieldAndFslWrapper>();
            Type t = Type.forName(objectApiName);
            SObject sobj = (SObject)t.newInstance();
            Schema.SObjectType sObjectTypeObj = sobj.getSObjectType();
            Schema.DescribeSObjectResult describeSObjectResultObj = sObjectTypeObj.getDescribe();
            Schema.FieldSet fieldSetObj = describeSObjectResultObj.FieldSets.getMap().get(fieldSetName);
            List<Schema.FieldSetMember> fieldSetMemberList =  fieldSetObj.getFields();
            if (fieldSetMemberList != null){
                    for (Schema.FieldSetMember field : fieldSetMemberList){
                        FieldAndFslWrapper fls = new FieldAndFslWrapper();
                        fls.fieldName = field.getFieldPath();
                        fls.isEditable = canEditRecord ? hasEditAccess(field.getFieldPath(),describeSObjectResultObj) : false;
                        fieldAndFslWrapperList.add(fls);
                    }
                }
        return fieldAndFslWrapperList;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }



    /**
    * @description Checks whether the current user has edit access to the given record.
    * @param recordId
    * @return boolean
    */
    private static boolean hasRecordEditAccess(String recordId) {
        if (String.isBlank(recordId)) {
            return true;
        }
        try {
            List<UserRecordAccess> accessList = [SELECT HasEditAccess ,RecordId
                                                  FROM UserRecordAccess 
                                                  WHERE UserId = :UserInfo.getUserId() 
                                                  AND RecordId = :recordId 
                                                  WITH SYSTEM_MODE 
                                                  LIMIT 1];
            return !accessList.isEmpty() && accessList[0].HasEditAccess;
        } catch (Exception e) {
            return false;
        }
    }

     /**
    * @description Returns the the FLS for current user for the perticular field.
    * @param fieldName 
    * @param describeResult 
    * @return boolean
    */ 
    public static boolean hasEditAccess(String fieldName, Schema.DescribeSObjectResult describeResult) {
        boolean hasEditAccess;
        try{
            system.debug(hasEditAccess);
        	// Check if the field is updateable by the current user
        	Schema.DescribeFieldResult fieldDescribe = describeResult.fields.getMap().get(fieldName).getDescribe();
			hasEditAccess = fieldDescribe.isUpdateable();
        	} catch (Exception e) {
             	hasEditAccess = false;
            	throw new AuraHandledException(e.getMessage());
        }
        return hasEditAccess;
    }
    

    /**
    * @description to decide when the Fields should be Editable.
    * @param objectApiName 
    * @param recordId 
    * @param filter
    * @return boolean
    */ 
    @AuraEnabled(cacheable=true)
    public static boolean checkFilterCondition(String objectApiName,string recordId,string filter) {
        boolean isFilterAvailable = string.isNotBlank(filter);
        boolean returnValue = false;
        try{
            if(isFilterAvailable){
                String queryTemplate = 'SELECT Id '+
                                        'FROM {0} '+
                                        'WHERE Id =:recordId '+
                                        'AND {1} '+
                                        'WITH SYSTEM_MODE ';
            List<sObject> objList = Database.Query(String.format(queryTemplate, new List<String>{ObjectApiName,filter}));
            if(!objList.isEmpty()){
                returnValue =  true;
            }
            }
        }catch(exception ex){
            system.debug(logginglevel.INFO,'exception : '+ex);
            returnValue =  true; 
        }
        return returnValue;
    }
}