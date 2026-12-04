/**
** @author        Abdul
** @date          17/07/2023
** @description   This class is a handler used to create the track history
** Test class : TATGenericHelperTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            17/07/2023    UDBTEY-1805    Initial Version
**
*/
public with sharing class TATGenericHelper {
    
    private static TAT_Configure__mdt  tatConfigure;
 
    private static List<TAT_Field_Mappings__mdt> fieldsMetadataList;
 
    private static String objectApiName;
 
 
     /**
      * @description : To create TAT records
      * @param triggerNewMap 
      * @param objectName
     */ 
     public static void trackHistorySync(Map<Id,Sobject> triggerNewMap, 
                                         String objectName){
         try{                
          objectApiName = objectName;                    
          if(tatConfigure == null ) {
             tatConfigure = isTATEnabledForObject(objectName); 
         } 
         Map<Id,Id> branchBusinessHourMapping = new Map<Id,Id>();
             if(tatConfigure != null){
                 set<Id> recordIds = triggerNewMap.keyset();
               
                 if(objectName == 'Opportunity'){
                     branchBusinessHourMapping = getBrachBusinessHoursMapping(triggerNewMap.values());
                  }
                 // incase for branch state business hours not available we will use this default business hours
                 Id businessHourId = Utility.getDefaultBusinessHoursId();
                 //fire dynamic SOQL and get previous TAT records.
                 String previousTATSOQL = 'Select Id,From__c, {0} From {1} '+
                                         'WHERE To__c = null AND {2} in :recordIds Order By CreatedDate Desc ';
 
                 List<Sobject> previousTATRecords =  Database.query(
                                         String.format(
                                             previousTATSOQL,
                                             new List<String> {
                                                 String.escapeSingleQuotes(tatConfigure.Target_field_Reference__c),
                                                 String.escapeSingleQuotes(tatConfigure.targetObjectName__c),
                                                 String.escapeSingleQuotes(tatConfigure.Target_field_Reference__c)
                                                     }
                                         ));
                 
                 Map<String,String> previousTATMap = new Map<String,String>();
                 Map<String,DateTime> previousTATIDFromMap = new Map<String,DateTime>();
 
                 for(Sobject s:previousTATRecords ){
                         //load only first record
                         String sourceRecId = (String)s.get(tatConfigure.Target_field_Reference__c);
                         if (previousTATMap.get(sourceRecId) == null){
                             previousTATMap.put(sourceRecId,(String)s.get('Id'));   
                             previousTATIDFromMap.put(sourceRecId,(DateTime)s.get('From__c')); 
                         }
                 }
                 createAndUpdateRecords(triggerNewMap,previousTATMap,previousTATIDFromMap);
             }    
         }catch(Exception ex){   
             Log.error(ex, Log.SeverityType.High);
         }                                                
     }
     /**
      * @description : To create TAT records
      * @param triggerNewMap
      * @param previousTATMap 
      * @param previousTATIDFromMap
     */ 
     public static void createAndUpdateRecords(Map<Id,Sobject> triggerNewMap,
                                              Map<String,String> previousTATMap,
                                              Map<String,DateTime> previousTATIDFromMap
                                              ){
         if(fieldsMetadataList == null){
             fieldsMetadataList = getFieldsWhichNeedstracking(tatConfigure.id);
         }
         List<Sobject> tatRecordToUpdateList = new List<Sobject>();
         List<Sobject> tatRecordToInsertList = new List<Sobject>();
         Map<Id,Id> branchBusinessHourMapping = new Map<Id,Id>();
         // for Opportunity we need to drive the business hours based on branch
         if(objectApiName == 'Opportunity'){
             branchBusinessHourMapping = getBrachBusinessHoursMapping(triggerNewMap.values());
          }
         // incase for branch state business hours not available we will use this default business hours
         Id businessHourId = Utility.getDefaultBusinessHoursId();
         for(Sobject newData: triggerNewMap.values()){
             Id recordId = (Id)newData.get('Id');
             Sobject newMap = triggerNewMap.get(recordId);
             Type t = Type.forName(tatConfigure.targetObjectName__c);
             SObject oldRecordToUpdate = (SObject)t.newInstance();
             SObject runningRecordTocreate = (SObject)t.newInstance();
             //TODO. get this from Historic record. previos TAT record to value becomes this from
             runningRecordTocreate.put('From__c',system.now());
             //populate targetreference Id on TAT object to have reference id. 
             runningRecordTocreate.put(tatConfigure.Target_field_Reference__c,
                                       newData.get(tatConfigure.Source_Field_Reference__c));
             //only when previous record is found ,do Update of previous record. 
             //During first Insert , TAT will not be found, hence this defensive check 
             if (previousTATMap.get(recordId) != null){
                 //set record id. we will be updating 
                 oldRecordToUpdate.put('Id',previousTATMap.get(recordId)); 
                     //get previous TAT from
                     DateTime d1 = (DateTime)previousTATIDFromMap.get((String)newMap.get('Id'));
                     DateTime d2 = system.now();
                     if(objectApiName == 'Opportunity'){
                         Id branchId = (Id)newData.get('Branch__c');
                         if(branchId!=null && branchBusinessHourMapping!=null 
                             && branchBusinessHourMapping.containsKey(branchId)
                             && branchBusinessHourMapping.get(branchId)!= null){
                             businessHourId = branchBusinessHourMapping.get(branchId);
                         }
                     }
                     if(businessHourId!=null){
                         Long difference = BusinessHours.diff(businessHourId, d1, d2);
                         Double diffInMinutes = (difference/60000);
                         oldRecordToUpdate.put('Duration_In_Business_Minutes__c',Integer.valueof(diffInMinutes));
                     }
                     oldRecordToUpdate.put('To__c',d2);
                     // to update existing TAT record with new values from the current record
                     for(TAT_Field_Mappings__mdt fieldsMetadata : fieldsMetadataList){
                         if(fieldsMetadata.Previous_Record_Update__c){
                             String fieldAPIName = fieldsMetadata.Source_Field__c;
                             Object newFieldValue = newMap.get(fieldAPiName);
                             oldRecordToUpdate.put(fieldsMetadata.Target_Field__c,newFieldValue);
                         }
                     }
             }
             for(TAT_Field_Mappings__mdt fieldsMetadata : fieldsMetadataList){
                 if(!fieldsMetadata.Previous_Record_Update__c){
                 String fieldAPIName = fieldsMetadata.Source_Field__c;
                 Object newFieldValue = newMap.get(fieldAPiName);
                 runningRecordTocreate.put(fieldsMetadata.Target_Field__c,newFieldValue);
                 }
             }
         
             if (oldRecordToUpdate.get('Id') != null){
                 tatRecordToUpdateList.add(oldRecordToUpdate);
             }
             tatRecordToInsertList.add(runningRecordTocreate);
     } 
     //here insert happens 
     //
     List<Sobject> upsertObjectList = new List<Sobject>();
     if(tatRecordToUpdateList!=null && !tatRecordToUpdateList.isEmpty()){
         upsertObjectList.addAll(tatRecordToUpdateList) ; 
     }
     if(tatRecordToInsertList!=null && !tatRecordToInsertList.isEmpty()){
         upsertObjectList.addAll(tatRecordToInsertList) ; 
     }
    if(tatRecordToInsertList!=null && !tatRecordToInsertList.isEmpty() ){
         Schema.DescribeSObjectResult result = null;
         try {
             List<Schema.DescribeSObjectResult> describes = Schema.describeSObjects(new String[]{ objectApiName }, SObjectDescribeOptions.DEFERRED);
             result = describes[0];
         } catch (InvalidParameterValueException ipve) {
             result = null;
         }
         if (result != null && result.isCreateable()) {
            Upsert as system upsertObjectList;
         }
    }
 
     }
 
     /**
      * @description : To create TAT records
      * @param triggerNewMap
      * @param triggerOldMap 
      * @param objectName
     */ 
     public static void trackHistorySync(Map<Id,Sobject> triggerNewMap,
                                         Map<Id,Sobject> triggerOldMap, 
                                         String objectName){
         try{           
             objectApiName = objectName;                            
             Map<Id,Sobject> updatedSobjectList = new  Map<Id,Sobject>();                                   
             tatConfigure =  isTATEnabledForObject(objectName);  
             if(tatConfigure!=null){
             fieldsMetadataList = getFieldsWhichNeedstracking(tatConfigure.id);
                 for(Id recId : triggerNewMap.keySet()){
                     for(TAT_Field_Mappings__mdt fieldsMetadata : fieldsMetadataList){
                         if(!fieldsMetadata.Previous_Record_Update__c){
                             String fieldAPIName = fieldsMetadata.Source_Field__c;
                             if(triggerNewMap.get(recId).get(fieldAPIName) != triggerOldMap.get(recId).get(fieldAPIName)){
                                 updatedSobjectList.put(recId,triggerNewMap.get(recId));
                                 break;
                             }
                         }
                     }
                 }
                 if(updatedSobjectList.size() >  0 ){
                     trackHistorySync(updatedSobjectList,objectName);
                 }
             }
         }catch(Exception ex){   
             Log.error(ex, Log.SeverityType.High);
         } 
     }
 
     /**
      * @description : To check TAT configuration is avaialble for the givemn object
      * @param objectName
      * @return TAT_Configure__mdt
     */ 
     private static TAT_Configure__mdt isTATEnabledForObject(String objectName){
         TAT_Configure__mdt tatConfig;
         List<TAT_Configure__mdt> tatConfigureList = [SELECT Id,
                                                             targetObjectName__c,
                                                             Source_Field_Reference__c,
                                                             Target_field_Reference__c
                                                     FROM TAT_Configure__mdt
                                                     WHERE Source_Object__c = :objectName
                                                     AND Active__c = true 
                                                     WITH SECURITY_ENFORCED
                                                     LIMIT 1
                                                    ];
         if(tatConfigureList != null && !tatConfigureList.isEmpty()){
                 tatConfig = tatConfigureList.get(0);
         } 
         return tatConfig;                                           
     }
     /**
      * @description : To get TAT field configuration
      * @param configureId
      * @return List<TAT_Field_Mappings__mdt>
     */
     private static  List<TAT_Field_Mappings__mdt> getFieldsWhichNeedstracking(String configureId){
         List<TAT_Field_Mappings__mdt> tatFieldList = [SELECT Source_Field__c,
                                                             Target_Field__c,
                                                             Previous_Record_Update__c
                                                     FROM TAT_Field_Mappings__mdt
                                                     WHERE TAT_Configure__c = :configureId 
                                                     WITH SECURITY_ENFORCED
                                                      ];
        return tatFieldList;
     }
 
     /**
      * @description : To get BrachBusinessHours Mapping
      * @param opprtList
      * @return Map<Id,Id>
     */
     private static Map<Id,Id> getBrachBusinessHoursMapping(List<Opportunity> opprtList){
 
         Set<Id> branchIds = new Set<Id>();
         for(Opportunity opprt : opprtList){
             if(opprt.Branch__c != null){
                 branchIds.add(opprt.Branch__c);
             }
         }
 
         Map<Id,String> branchStageMapping = new  Map<Id,String>();
 
         Map<Id,Id> branchBusinessHourMapping = new  Map<Id,Id>();
 
         List<Branch__c> branchesList = [SELECT Id,Branch_State__c
                                         FROM Branch__c 
                                         WHERE Id IN:branchIds
                                         WITH SYSTEM_MODE
                                         ];
 
         for(Branch__c branch : branchesList){
             if(branch.Branch_State__c != null){
                 branchStageMapping.put(branch.Id,branch.Branch_State__c);
             }
         }     
         if(branchStageMapping.size() > 0 ){
             branchBusinessHourMapping = Utility.getStateBusinessHoursMapping(branchStageMapping);
         }
 
        return branchBusinessHourMapping;
     }
 }