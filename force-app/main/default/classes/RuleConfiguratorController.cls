/*******************************************************************************************
* @Name         RuleConfiguratorController
* @Author       Bhavesh Sharma 
* @description  The main RuleConfiguratorController class contains main methods for Rule Configuration Page.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Bhavesh Sharma      05/03/2023           Initial Creation                                                      
*******************************************************************************************/
public with sharing class RuleConfiguratorController {
    
    /**
    * @description ruleDriverObj
    */
    public Rule_Driver__c ruleDriverObj{get;set;}
    /**
    * @description ruleDefs
    */
    public List<Rule_Definition__c> ruleDefs {get;set;}
    /**
    * @description allObjects
    */
    public List<SelectOption> allObjects {get;set;}
    /**
    * @description allObjectsSelect
    */
    public List<SelectOption> allObjectsSelect {get;set;}
    /**
    * @description selectField
    */
    public  List<SelectOption> selectField {get;Set;}
    /**
    * @description selectFieldFirst
    */
    public  List<SelectOption> selectFieldFirst {get;Set;}
    /**
    * @description constructor
    */
    public  List<SelectOption> selectFieldSecond {get;Set;}
    /**
    * @description selectFieldThird
    */
    public  List<SelectOption> selectFieldThird {get;Set;}
    /**
    * @description selectFieldFourth
    */
    public  List<SelectOption> selectFieldFourth {get;Set;}
    /**
    * @description selectFieldFifth
    */
    public  List<SelectOption> selectFieldFifth {get;Set;}
    /**
    * @description objectName
    */
    public String objectName {get;set;}
    /**
    * @description rowdelIndex
    */
    public Integer rowdelIndex {get;set;}
    /**
    * @description fieldTypeMap
    */
    public String fieldTypeMap {get;set;}
    /**
    * @description driverWithDefLst
    */
    public List<Rule_Definition_Driver_Mapping__c> driverWithDefLst {get;set;}
    /**
    * @description definationLst
    */
    public List<Rule_Definition__c > definationLst {get;set;}
    /**
    * @description isEditMode
    */
    public boolean isEditMode {get;set;}
    /**
    * @description RuleConfiguratorController
    */
    public RuleConfiguratorController(){
        System.debug(LoggingLevel.INFO, 'Putting debug for empty block'); //as part of PMD fix
    }
    /**
    * @description errorIndexes
    */
    Map<Integer,String> errorIndexes;
    public Id stdControllerId {get;set;}
    public static boolean isInitialized = true;
    
    /**
    * @description RuleConfiguratorController
    * @param stdController
    */
    public RuleConfiguratorController(ApexPages.StandardController stdController) {
        stdControllerId = stdController.getId();
        driverWithDefLst = new List<Rule_Definition_Driver_Mapping__c>();
        ruleDriverObj = new Rule_Driver__c();
        definationLst = new List<Rule_Definition__c>();
        allObjects = getAllObjectDetails();
        errorIndexes = new Map<Integer,String>();
        allObjectsSelect = new List<SelectOption>();
        allObjectsSelect.addAll(allObjects);
        selectField = new List<System.SelectOption>();
        selectField.add(new SelectOption('','-- None --'));
        
        if(stdControllerId != null){
            ruleDriverObj = [ SELECT Id,
                                     Customer_Category__c,
                                     Asset_Category__c,
                                     Employment_Category__c,
                                     Residence_Type__c,
                                     Territory__c,
                                     Object_Name__c,
                                     Product__c,
                                     Process_Stage__c,
                                     Logical_Expression__c,
                                     Match_Criteria__c,
                             		 Target_Value__c,
                             		 Effective_From__c,
                                     Effective_To__c,
                             		 Configuring_For__c,
                                     (SELECT Id,Target_Owner__c,
                                             Rule_ID__r.Subject_Field__c,
                                             Rule_ID__r.Rule_Condition__c,
                                             Rule_ID__r.Value_Field__c,
                                             Rule_ID__r.Attribute_Fixed_Value__c,
                                             Rule_ID__r.Sequence__c,
                                             Rule_ID__r.Target_Object__c ,
                                             Rule_ID__r.Target_Object_Record_Type__c,
                                             Rule_ID__r.Attribute_Lower_Limit__c,
                                             Rule_ID__r.Attribute_Upper_Limit__c,
                                             Rule_ID__r.Target_Owner__c
                                      FROM Rule_Definition_Driver_Mappings__r
                                      Order By Rule_ID__r.Sequence__c asc)
                                FROM Rule_Driver__c
                                WHERE Id =: stdControllerId
                                WITH SECURITY_ENFORCED
                                LIMIT 1 ];
            ruleDefs = new List<Rule_Definition__c>();
            for(Rule_Definition_Driver_Mapping__c each : ruleDriverObj.Rule_Definition_Driver_Mappings__r){
                definationLst.add(each.Rule_ID__r);
            }
            
            isEditMode = !definationLst.isEmpty()?true:false;
            this.objectName = ruleDriverObj.Object_Name__c;
            initiateRelatedObjectDetails();
            
        }else{
            isEditMode = false;
            //initiateRelatedObjectDetails();
         }
        
        
    }
    
    /**
    * @description getAllObjectDetails
    * @return List<SelectOption>
    */
    public List<SelectOption> getAllObjectDetails(){
        
      
        Map <String, Schema.SObjectType> schemaMap = Schema.getGlobalDescribe();
           
        List<Schema.SObjectType> objectList = schemaMap.Values(); 
        List<SelectOption> options = new List<SelectOption>();
        options.add(new SelectOption(' ','--None--'));
        for(Schema.SObjectType sObjType : objectList){
            Schema.DescribeSObjectResult descObj = sObjType.getDescribe();
            if(descObj.isCreateable() 
               && descObj.isQueryable() 
               && descObj.isAccessible() 
               && descObj.isSearchable()
               && descObj.isUpdateable()
               && !descObj.isDeprecatedAndHidden()) {
                   options.add(new SelectOption(descObj.getName(),descObj.getLabel()));
                 //  Map <String, Schema.SObjectField> fieldMap =
                 //      schemaMap.get(descObj.getName()).getDescribe().fields.getMap();
                   /*for(Schema.SObjectField sfield : fieldMap.Values()) {
                       if(sfield.getDescribe().getname() == 'OwnerId') {
                           options.add(new SelectOption(descObj.getName(),descObj.getLabel()));
                       }
                   }*/
               }
            
        }
        options.sort();
        return options;
    }
    
    /**
    * @description initiateRelatedObjectDetails
    */
    public void initiateRelatedObjectDetails(){ 
        selectField = new List<System.SelectOption>();
        selectFieldFirst = new List<System.SelectOption>();
        selectFieldSecond = new List<System.SelectOption>();
        selectFieldThird = new List<System.SelectOption>();
        selectFieldFourth = new List<System.SelectOption>();
        selectFieldFifth = new List<System.SelectOption>();
        selectField.add(new SelectOption('','-- None --'));
        String objectName = ruleDriverObj.Object_Name__c;
        if(objectName != null 
          ){
              Schema.DescribeSObjectResult sObjDesc = null;
              try {
                  List<Schema.DescribeSObjectResult> describes = Schema.describeSObjects(new String[]{ objectName }, SObjectDescribeOptions.DEFERRED);
                  sObjDesc = describes[0];
              } catch (InvalidParameterValueException ipve) {
                  sObjDesc = null;
              }
          
            if (sObjDesc != null) {
                //Owner Related Settings
                Map<String,FieldDetail> fieldTypeMap = new Map<String,FieldDetail>();
                getSObjectFields(sObjDesc,selectField,fieldTypeMap,sObjDesc.getLabel(),'',false,true);
                this.fieldTypeMap = JSON.serialize(fieldTypeMap);
            }
          }
          if(!isEditMode && isInitialized)
          {
            definationLst.addAll(initializeDefaultRows(2));
            isInitialized = false;
          }
    }
    
    /**
    * @description generateSelectionOption
    * @param value
    * @param label
    * @param selectField
    */
    public void generateSelectionOption(String value, String label,List<System.SelectOption> selectField){
         if(selectFieldSecond.size() == 1000 && selectFieldThird.size() != 1000){
            selectFieldThird.add(new SelectOption(value,label));
         }else if(selectFieldFirst.size() == 1000 && selectFieldSecond.size() != 1000){
            selectFieldSecond.add(new SelectOption(value,label));
         }
         else if(selectField.size() == 1000 && selectFieldFirst.size() != 1000){
            selectFieldFirst.add(new SelectOption(value,label));
         }else if(selectField.size() != 1000){
            selectField.add(new SelectOption(value,label));
         }
    }    
    
    /**
    * @description getSObjectFieldss
    * @param sObjDesc
    * @param selectField
    * @param fieldTypeMap
    * @param objectLabel
    * @param relationshipName
    * @param isCustom
    * @param isChild
    */
    public void getSObjectFields(Schema.DescribeSObjectResult sObjDesc,
                                        List<System.SelectOption> selectField,
                                        Map<String,FieldDetail> fieldTypeMap,
                                        String objectLabel,
                                        String relationshipName,
                                        Boolean isCustom,
                                        Boolean isChild){
                                            Map<String,Schema.SObjectField> fieldMap = sObjDesc.fields.getMap();
                                            List<Schema.DescribeFieldResult> referenceList = new List<Schema.DescribeFieldResult>();
                                            for(Schema.SObjectField sfield : fieldMap.Values()){
                                                schema.describefieldresult dfield = sfield.getDescribe();
                                                if(dfield.getReferenceTo().size() > 0 
                                                   && isChild 
                                                   && dfield.relationshipname != 'Parent'){
                                                       referenceList.add(dfield);
                                                      // system.debug(dfield);
                                                   }else{
                                                       if(relationshipName == ''){
                                                          // selectField.add(new SelectOption(dfield.getName(),objectLabel + ': ' + dfield.label));
                                                           generateSelectionOption(dfield.getName(),
                                                                                   objectLabel + ': ' 
                                                                                   + dfield.label,selectField);
                                                           FieldDetail detailObj = new FieldDetail();
                                                           detailObj.fieldType = String.valueOf(dfield.getType());
                                                           detailObj.objName = sObjDesc.getName();
                                                           
                                                           fieldTypeMap.put(dfield.getName(),detailObj);
                                                       }else{
                                                           if(isCustom){
                                                               //selectField.add( new SelectOption(relationshipName + '__r.' +dfield.getName(),objectLabel + ': ' + dfield.label));
                                                               generateSelectionOption(relationshipName 
                                                                                       + '.' +dfield.getName(),
                                                                                       objectLabel + ': ' 
                                                                                       + dfield.label,selectField);

                                                               FieldDetail detailObj = new FieldDetail();
                                                               detailObj.fieldType = String.valueOf(dfield.getType());
                                                               detailObj.objName = sObjDesc.getName();
                                                               fieldTypeMap.put(dfield.getName(),detailObj);
                                                               fieldTypeMap.put(relationshipName +'.'+dfield.getName(),detailObj);
                                                           }
                                                           else{
                                                               FieldDetail detailObj = new FieldDetail();
                                                               detailObj.fieldType = String.valueOf(dfield.getType());
                                                               detailObj.objName = sObjDesc.getName();
                                                               fieldTypeMap.put(dfield.getName(),detailObj);
                                                               //selectField.add( new SelectOption(relationshipName + '.' +dfield.getName(),objectLabel + ': ' + dfield.label));
                                                               generateSelectionOption(relationshipName + '.' 
                                                                                       +dfield.getName(),
                                                                                       objectLabel + ': ' 
                                                                                       + dfield.label,selectField);

                                                               fieldTypeMap.put(relationshipName + '.' +dfield.getName(),detailObj);
                                                           }
                                                       }
                                                       
                                                   }
                                            }
                                            for(Schema.DescribeFieldResult dfield:referenceList){
                                                if(dfield != null 
                                                   && dfield.getReferenceTo() != null 
                                                   && !dfield.getReferenceTo().isEmpty()){
                                                        getSObjectFields(dfield.getReferenceTo()[0].getDescribe(),
                                                        selectField,fieldTypeMap,dfield.getLabel(),
                                                        dfield.relationshipname,dfield.isCustom(),
                                                        false);
                                                   }
                                            }
                                        }
    
    /**
    * @description addRows
    */
    public void addRows(){
        try{
            if(driverWithDefLst != null){
                Rule_Definition__c ruleDef = new Rule_Definition__c();
                definationLst.add(ruleDef);
            }
        }catch(Exception e){
            system.debug(LoggingLevel.DEBUG, e.getMessage() + ':' + e.getLineNumber());
            ApexPages.addMessage(new ApexPages.Message(ApexPages.severity.ERROR, e.getMessage()));
        }
    }
    
    /**
    * @description initializeDefaultRows
    * @param counter
    * @return List<Rule_Definition__c>
    */
    public List<Rule_Definition__c> initializeDefaultRows(Integer counter){
        List<Rule_Definition__c> filterList = new List<Rule_Definition__c>();
        for(Integer i=0;i<counter;i++){
            Rule_Definition__c filterObj = new Rule_Definition__c();
            filterList.add(filterObj);
        }
        return filterList;
    }
    
    /**
    * @description deleteRow
    */
    public void deleteRow(){ 
        try{
            system.debug(LoggingLevel.DEBUG,'rowdelIndex==='+rowdelIndex);
            Rule_Definition__c fielterObj = definationLst.remove(rowdelIndex - 1);
            
        } catch (DMLException dmlEx) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.severity.ERROR, dmlEx.getMessage()));
        } catch (Exception ex) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.severity.ERROR, ex.getMessage()));
        }
    }
    
    /**
    * @description saveData
    * @return PageReference
    */
    public PageReference saveData(){
        
       // validateRules();
        
        system.debug(LoggingLevel.DEBUG, 'ruleDriverObj=='+ruleDriverObj);
        List<Rule_Definition_Driver_Mapping__c> junctionLst = new List<Rule_Definition_Driver_Mapping__c>();
        if (Rule_Driver__c.SObjectType.getDescribe().isCreateable() && Rule_Driver__c.SObjectType.getDescribe().isUpdateable()){
            upsert ruleDriverObj;
        }
        
        Integer i = 1; 
        for(Rule_Definition__c each : definationLst){
            each.Sequence__c = i++;
            each.Rule_Name__c = !String.isEmpty(each.Subject_Field__c) ? each.Subject_Field__c + ' Rule' : 'Default Rule';       
        }
        Database.UpsertResult[] results = Database.upsert(definationLst);
        for(Integer index = 0,
         size = results.size(); index < size; index++) {
            if(results[index].isSuccess()) {
                if(results[index].isCreated()) {
                    junctionLst.add(new Rule_Definition_Driver_Mapping__c(Rule_Id__c=results[index].Id,Rule_Driver_ID__c = ruleDriverObj.Id));
                } else {
                    System.debug(LoggingLevel.DEBUG,'was updated');
                }
            }
        }
        if (Rule_Definition_Driver_Mapping__c.SObjectType.getDescribe().isCreateable()){
            insert junctionLst;
        }
        
        ApexPages.addMessage(new ApexPages.Message(ApexPages.severity.Confirm ,'The configuration is saved successfully'));
        system.debug(LoggingLevel.DEBUG ,junctionLst);
        stdControllerId = ruleDriverObj.id;
        return new PageReference('/apex/RuleConfigurator?id='+ruleDriverObj.id);
    }
    
    /**
    * @description validateRuless
    */
    public void validateRules(){
        for(Integer index = 0
        , size = definationLst.size(); index < size; index++) {
            if(String.isBlank(definationLst.get(index).Subject_Field__c) ||
               String.isBlank(definationLst.get(index).Rule_Condition__c) ||
               String.isBlank(definationLst.get(index).Attribute_Fixed_Value__c)){
                   errorIndexes.put(index+1,'Value is blank');definationLst.remove(index);
                   ApexPages.addMessage(new ApexPages.Message(ApexPages.severity.ERROR ,'Atleast one filter criteria must be entered.'));
               }
                              
                                             
        }
    }
    /**
    * @description FieldDetail
    */
    public class FieldDetail{
        
        /**
         * @description fieldType
        */
        public string fieldType{get;set;}
        /**
         * @description objName
        */
        public string objName{get;set;}
    }
}