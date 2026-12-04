/**
** @author        Sayalee Kulkarni
** @date          13/09/2023
** @description   This class is used to fetch Posidex tasks related to Loan Application
** Test class : RelatedDataTableViewControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bhavesh Sharma      13/09/2023     UDBTEY-2704      Initial Version
**
*/
public with sharing class RelatedDataTableViewController {
    
    /**
    * @description getFieldsAndRecords
    * @param strObjectApiName
    * @param strfieldSetName
    * @param relatedFieldApiName
    * @param recordId
    * @param filterConditions
    * @return String
    */
    @AuraEnabled (cacheable=true)
    public static String getFieldsAndRecords(String strObjectApiName, String strfieldSetName,
                                             String relatedFieldApiName, String recordId, String filterConditions){
        Map<String, String> returnMap = new Map<String,String>();
        if(!String.isEmpty(strObjectApiName) && !String.isEmpty(strfieldSetName)){
            //get fields from FieldSet
            SObject sObj = (SObject)(Type.forName('Schema.'+ strObjectApiName).newInstance());
            List<Schema.FieldSetMember> lstFSMember = 
                sObj.getSObjectType().getDescribe().fieldSets.getMap().get(strfieldSetName).getFields();
		
	    //prepare SOQL query based on fieldAPIs	
        String fields = '';
	    for(Schema.FieldSetMember f : lstFSMember) {
	        fields += f.getFieldPath() + ', ';
        }
        fields += 'Id';
        String criteriaString = '';
        
        String queryTemplate = 'Select {0} From {1} WHERE ';
        if(relatedFieldApiName != null){
            queryTemplate = queryTemplate +' {2} =: recordId ';
        }
        queryTemplate = queryTemplate + ' {3} WITH USER_MODE';
        System.debug('SVK Query - '+String.format(queryTemplate,
                                            new List<String> {fields, strObjectApiName, relatedFieldApiName, String.isNotBlank(filterConditions) ? ' AND '+filterConditions: 'AND Id != null'}
                                           ));
        List<sObject> lstRecords = Database.query(String.format(queryTemplate,
                                            new List<String> {fields, strObjectApiName, relatedFieldApiName, String.isNotBlank(filterConditions) ? ' AND '+filterConditions: 'AND Id != null'}
                                           ));
	     returnMap.put('FIELD_LIST', JSON.serialize(lstFSMember));
	     returnMap.put('RECORD_LIST', JSON.serialize(lstRecords));
	     return JSON.serialize(returnMap);
        }
        return null;
    }
    /**
    * @description getFieldsAndRecords
    * @param strObjectApiName
    * @param strfieldSetName
    * @param relatedFieldApiName
    * @param recordId
    * @param filterConditions
    * @param orderBy
    * @return String
    */
    @AuraEnabled (cacheable=true)
    public static String getFieldsAndRecordsLwc(String strObjectApiName, String strfieldSetName,
                                             String relatedFieldApiName, String recordId, String filterConditions, String orderBy){
        Map<String, String> returnMap = new Map<String,String>();
         //prepare SOQL query based on fieldAPIs	
        String fields = '';
        if(!String.isEmpty(strObjectApiName) && !String.isEmpty(strfieldSetName)){
            //get fields from FieldSet
            SObject sObj = (SObject)(Type.forName('Schema.'+ strObjectApiName).newInstance());
            List<Schema.FieldSetMember> lstFSMember = 
                sObj.getSObjectType().getDescribe().fieldSets.getMap().get(strfieldSetName).getFields();
            List<Schema.FieldSetMember> finalFSMember = new List<Schema.FieldSetMember>();
		
            Integer i = 1;
            for(Schema.FieldSetMember f : lstFSMember) {
                if(i < 4 && f.getFieldPath() != 'Name' && f.getFieldPath() != 'Id'){
                    fields += f.getFieldPath() + ', ';
                    i += 1;
                    finalFSMember.add(f);
                }
            }
            returnMap.put('FIELD_LIST', JSON.serialize(finalFSMember));
        }
        fields += 'Id,Name';
        String criteriaString = '';
        
        String queryTemplate = 'Select {0} '+
            					 'From {1}'+
             						' WHERE {2} =: recordId '+
             					'{3}  ' +
                               ' WITH USER_MODE Order By {4}';
         
        List<sObject> lstRecords = Database.query(String.format(queryTemplate,
                                            new List<String> {fields, strObjectApiName, relatedFieldApiName, String.isNotBlank(filterConditions) ? ' AND '+filterConditions: '', orderBy }
                                           ));
	    returnMap.put('RECORD_LIST', JSON.serialize(lstRecords));
	    return JSON.serialize(returnMap);
    }
}