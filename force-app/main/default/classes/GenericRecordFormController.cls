/**
** @author       		Arvind Kumar Srivastava
** @date          		08/01/2026
** @description   		This class is used to get the field set fields for the object
** @param         		objectApiName
** @param         		fieldSetName
**/

public with sharing class GenericRecordFormController {
    @AuraEnabled(cacheable=true)
    public static List<String> getFieldSetFields(String objectApiName, String fieldSetName) {
        if (String.isBlank(objectApiName) || String.isBlank(fieldSetName)) {
            return new List<String>();
        }

        if (Type.forName(objectApiName) == null) {
            return new List<String>();
        }
        Schema.SObjectType objType = ((SObject)Type.forName(objectApiName).newInstance()).getSObjectType();
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        Map<String, Schema.FieldSet> fieldSetMap = describeResult.fieldSets.getMap();

        if (!fieldSetMap.containsKey(fieldSetName)) {
            return new List<String>();
        }

        List<String> fieldApiNames = new List<String>();
        for (Schema.FieldSetMember f : fieldSetMap.get(fieldSetName).getFields()) {
            fieldApiNames.add(f.getFieldPath());
        }

        return fieldApiNames;
    }
}