/**
** @author        Snehil Jaiswal
** @date          29/11/2023
** @description   This class is used to generate the JSON
** Test class     CombinedDocumentIntegrationHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**
*/
public inherited sharing class JSONGeneratorHandler {
    /**
    *  @description JSONGenerator 
    */
    public static  JSONGenerator gen;

    /**
    *  @description sobjRecMap 
    */
    public static  Map<String, List<sObject>> sobjRecMap;

    /**
    *  @description constantMap 
    */
    public static Map<String, String> constantMap;

    /** @description to generate record map for given object recordId
    * @param jsonFieldMapping 
    * @param recordId
    * @param applicantId
    * @return Map<String, List<sObject>>
    */
    public static  Map<String, List<sObject>> genrateForm60ObjectAndRecordMap(List<JSONObjFieldMapping__mdt> jsonFieldMapping, String recordId, String applicantId) {
        Map<String, List<sObject>> objRecordMap = new Map<String, List<sObject>>();
        Map<String, JSONObjFieldMapping__mdt> objNameMetadata = new Map<String, JSONObjFieldMapping__mdt>();
        for(JSONObjFieldMapping__mdt metaRec : jsonFieldMapping){
            objNameMetadata.put(metaRec.Object_API_Name__c, metaRec);
        }
        List<Opportunity> oppList = (List<Opportunity>)getRecord(recordId, objNameMetadata.get('Opportunity'));
        if(!oppList.isEmpty()){
            objRecordMap.put('Opportunity', oppList);
            objRecordMap.put('Applicant__c', (List<Applicant__c>)getRecord(applicantId, objNameMetadata.get('Applicant__c')));
            objRecordMap.put('Address__c', (List<Address__c>)getRecord(applicantId, objNameMetadata.get('Address__c')));
            objRecordMap.put('Form60_Mapping__mdt', (List<Form60_Mapping__mdt>)getRecord(applicantId, objNameMetadata.get('Form60_Mapping__mdt')));
        }
        return objRecordMap;
    }  
    /** @description to get record against given object api name and fields 
    * @param id
    * @param jsonFieldMap
    * @return List<sObject>
    */
    public static List<sObject> getRecord(String id, JSONObjFieldMapping__mdt jsonFieldMap){
        String filter = jsonFieldMap.Filter_Condition__c != null ? jsonFieldMap.Filter_Condition__c + '\''+id+'\'': 'Id != null';
        List<sObject> recLIst = getRecords(jsonFieldMap.Object_API_Name__c, jsonFieldMap.Field_List_API_Name__c,filter);
        return recLIst != null && recLIst.size() > 0 ? recLIst : new List<sObject>();
    }
    /** @description to get metadata against object name
    * @param api
    * @return List<JSONObjFieldMapping__mdt>
    */
    public static List<JSONObjFieldMapping__mdt> getObjAndFieldMap(String api){
        return [Select API_Name__c, Field_List_API_Name__c,Filter_Condition__c,Object_API_Name__c FROM JSONObjFieldMapping__mdt Where API_Name__c =: api WITH SYSTEM_MODE];
    }
    /** @description to get record against given object api name and fields 
    * @param obj
    * @param fields
    * @param filter
    * @return List<sObject>
    */
    public static List<sObject> getRecords(String obj, String fields, String filter){
        String queryTemplate = 'SELECT {0}'+
                               ' FROM {1} WHERE {2}'+
                               ' WITH SYSTEM_MODE';
        return Database.query(String.format(queryTemplate,new List<String> {fields, obj, filter}));
    }
    /** @description to get json node mapping using api
    * @param api
    * @return Map<String, Map<String, List<JsonMapper__mdt>>> 
    */
    public static Map<String, Map<String, List<JsonMapper__mdt>>> getJSONAccNOde(String api){
        List<JsonMapper__mdt> jsonMapper = [SELECT Field_Api_Name__c, Field_Type__c,Json_Key__c,Json_Node_Level__c,No_of_Array_Items__c,Parent_Json_key__c,Salesforce_Object__c,Type__c,Value__c
                                            FROM JsonMapper__mdt WHERE API__c =: api and Active__c = true  WITH SYSTEM_MODE ORDER BY Json_Node_Level__c ASC];
        Map<String, Map<String, List<JsonMapper__mdt>>> jsonMapperMap = new Map<String, Map<String, List<JsonMapper__mdt>>>();
        for(JsonMapper__mdt jsonMapperRec : jsonMapper) {
            String parentKey = jsonMapperRec.Parent_Json_key__c != null ? jsonMapperRec.Parent_Json_key__c : 'ParentKey';
            if(!jsonMapperMap.containsKey(jsonMapperRec.Json_Node_Level__c)){
                jsonMapperMap.put(jsonMapperRec.Json_Node_Level__c, new Map<String, List<JsonMapper__mdt>>());
            }
            if( !jsonMapperMap.get(jsonMapperRec.Json_Node_Level__c).containsKey(parentKey)){
                jsonMapperMap.get(jsonMapperRec.Json_Node_Level__c).put(parentKey, new List<JsonMapper__mdt>());
            }
            jsonMapperMap.get(jsonMapperRec.Json_Node_Level__c).get(parentKey).add(jsonMapperRec);
        }
        return jsonMapperMap;
    }
    /**
     @description to get json generator with node and value field populated 
    * @param jsonRec
    * @param key    
    */
    public static void calculateJsonNodeWhenValuePopulated (JsonMapper__mdt jsonRec , String key){
        if(jsonRec.Salesforce_Object__c != null && sobjRecMap.containsKey(jsonRec.Salesforce_Object__c) && jsonRec.Salesforce_Object__c.contains('__mdt')){
            List<String> sobjAndFieldName = String.valueOf(jsonRec.Value__c).split(':');
            String sObjName = sobjAndFieldName[0];
            String fieldName = sobjAndFieldName[1];
            sObject rec = sobjRecMap.get(sObjName)[0];
            String value = rec.get(fieldName) != null ? String.valueOf(rec.get(fieldName)) : '';
            for(sObject metaRec : sobjRecMap.get(jsonRec.Salesforce_Object__c)){
                if(String.valueOf(metaRec.get('MasterLabel')) == value ){
                     generateStringForSobject(key,getFieldValue(metaRec, jsonRec.Field_Api_Name__c),jsonRec.Field_Type__c);
                }
            }
        }
        else if(jsonRec.Field_Type__c == 'Date' && jsonRec.Value__c == GlobalConstants.TODAY_DATE ){
            gen.writeStringField(key,getDate(Date.today()));
        } else if(constantMap.size() >0 && constantMap.containsKey(jsonRec.Value__c)){
            gen.writeStringField(key,constantMap.get(jsonRec.Value__c));
        } else {
            gen.writeStringField(key,jsonRec.Value__c);
        }
    }
    /** @description to get json generator with node and data
    * @param jsonRecList
    * @param jsonGeneratorParent
    * @return Map<String, Map<String, List<JsonMapper__mdt>>> 
    */
    public static JSONGenerator generateDataByParentNode( List<JsonMapper__mdt> jsonRecList, Map<String,Map<String,List<JsonMapper__mdt>>> jsonGeneratorParent){
        gen.writeStartObject();
        for(JsonMapper__mdt jsonRec : jsonRecList){
            String key = jsonRec.Json_Key__c;
            if(jsonRec.Value__c == 'null' && jsonRec.Type__c == 'Key-Value Pair'){
                gen.writeStringField(key, '');
            }
            else if(jsonRec.Value__c != null && jsonRec.Type__c == 'Key-Value Pair'){
                calculateJsonNodeWhenValuePopulated(jsonRec,key);
            }
            else if(sobjRecMap.containsKey(jsonRec.Salesforce_Object__c)){
                if(jsonRec.Field_Api_Name__c.contains('[')){
                    gen.writeStringField(key,'');
                } else {
                     generateStringForSobject(key, getFieldValue(sobjRecMap.get(jsonRec.Salesforce_Object__c)[0], jsonRec.Field_Api_Name__c),jsonRec.Field_Type__c);
                }
                
            }
            else if(jsonRec.Type__c == 'Object' ){
                gen.writeFieldName(key);
                String childNode = String.valueOf(Integer.valueOf(jsonRec.Json_Node_Level__c) + 1);
                if(jsonGeneratorParent.containsKey(childNode) && jsonGeneratorParent.get(childNode).containsKey(key)){
                    generateDataByParentNode(jsonGeneratorParent.get(childNode).get(key), jsonGeneratorParent);
                } else {
                    gen.writeStartObject();
                    gen.writeEndObject();
                }
            } else {
                gen.writeStringField(key, '');
            }
        }
        gen.writeEndObject();
        return gen;
    }
    /** @description this method is to generate the node according to data type
    * @param sobjList
    * @param fieldName
    * @return Object
    */
    public static Object getFieldValue(sObject sobjList, String fieldName){
        Object fieldValue = null;
        if(fieldName.contains('.')){
            List<string> splitedFields = fieldName.split('\\.');
            for(integer i=0;i<splitedFields.size()-1;i++){
                sobjList=sobjList.getSobject(splitedFields[i]);   
            }
            fieldValue = sobjList.get(splitedFields[splitedFields.size()-1]);
            
        } else {
            fieldValue = sobjList.get(fieldName);
        }
        return fieldValue;
    }
    /** @description this method is to generate the node according to data type
    * @param key
    * @param fieldValue
    * @param type
    */
    public static void generateStringForSobject( String key , Object fieldValue, String type ){
        if(fieldValue != null){
            if(type == 'Number'){
                gen.writeNumberField(key, Double.valueOf(fieldValue));
            }
            else if(type == 'Boolean'){
                gen.writeBooleanField(key, Boolean.valueOf(fieldValue));
            }
            else if(type == 'Date'){
                gen.writeStringField(key, getDate(Date.valueOf(fieldValue)));
            } else {
                gen.writeStringField(key, String.valueOf(fieldValue));
            }
        } else {
            gen.writeNullField(key);
        }
    }
    /**
    * @description This method used to return date format dd/mm/YYYY for the provided date
    * @param  dateTimeVal
    * @return String
    */
    public static String getDate(Date dateTimeVal){
        String formattedDate = DateTime.newInstance(dateTimeVal.year(),dateTimeVal.month(),dateTimeVal.day()).format('dd/MM/yyyy');
        return formattedDate;
    }
}