/*******************************************************************************************
* @Name         RuleEngineHandler
* @Author       Bhavesh Sharma 
* @description  The main RuleEngineHandler class contains main methods for Rule Engine.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Bhavesh Sharma      05/03/2023           Initial Creation                                                      
*******************************************************************************************/
public WITHOUT SHARING class RuleEngineHandler {
    
    Map<String,Object> response = new Map<String,Object>();
    Set<String> stringOperatorSet = new Set<String> {
        'Equals', 'Not Equals', 'Starts With', 'Contains', 'Does not Contains', 'Includes', 'Excludes'
    };
    public static final String PICKLIST_DELIMITER = ';';    
    List<Rule_Driver__c > ruleDriverLst;
    List<Rule_Driver__c > matchingruleDriverLst;
    List<Rule_Definition__c > matchingruleDefinition;
    Set<String> objectToFields;
    String objectName = '';
    Set<String> sObjectIds;
    public static final String FIELD_VALUE = 'Field';
    public static final String VALUE = 'Value';
    public List<Map<String,Object>> returnValue;
    public Map<String, List<Map<String,Object>>> finalReturnValue;
    public static final String FIRSTMATCH = 'First Match';
    public static final String ALLMATCH = 'All Match';
    
    /**
    * @description main method to run rule engine with criteria strings
    * @param sObjectName
    * @param sObjectIds
    * @param criteriaStrings
    * @param configurationFor
    * @return String
    */
    public String main(String sObjectName, Set<String> sObjectIds, Set<String> criteriaStrings,String configurationFor){
        try{
            if(String.isBlank(sObjectName) || sObjectIds.isEmpty()) {
                return 'sObjectName or sObjectId can\'\t be blank';
            }            
            this.objectName = sObjectName;
            this.sObjectIds = sObjectIds;
            identifyActiveRules(getQueryStringForRuleDriver(sObjectName,criteriaStrings,configurationFor)); 
          	identifyMatchingRules();
            response.put('Status','Success');
            response.put('Value',finalReturnValue);
            
        }catch(Exception e){
            response.put('Status','Error');
            response.put('Reason',e.getMessage() + 'Line Number==='+ e.getLineNumber());
        }    
        return JSON.serialize(response);
    }
    
    /**
    * @description constructor main method to run rule engine with rule drivers
    * @param sObjectName
    * @param sObjectIds
    * @param ruleDriverIds
    * @param configurationFor
    * @return String
    */
    public String main(String sObjectName,Set<String> sObjectIds,Set<Id> ruleDriverIds,String configurationFor){
        try{
            if(ruleDriverIds.isEmpty()) {
                return 'Please provide the rule driver Ids'; 
            }
            
            this.objectName = sObjectName;
            this.sObjectIds = sObjectIds;
            identifyActiveRules(getQueryStringForRuleDriver(ruleDriverIds,configurationFor)); 
            identifyMatchingRules();
            response.put('Status','Success');
            response.put('Value',finalReturnValue);
            
        }catch(Exception e){
            response.put('Status','Error');
            response.put('Reason',e.getMessage() + 'Line Number==='+ e.getLineNumber());
        }    
        return JSON.serialize(response);
    }
    
    /**
    * @description getQueryStringForRuleDriver
    * @param ruleDriverIds
    * @param configurationFor
    * @return List<Rule_Driver__c>
    */
  	private List<Rule_Driver__c> getQueryStringForRuleDriver(Set<Id> ruleDriverIds,String configurationFor ){
        Date todaysDate = Date.today();
        String setString = '(';
        for(Id each :  ruleDriverIds){
            setString+= '\''+each+'\',';
        }
        String rdIdString = setString.removeEnd(',');
        rdIdString+= ')';
        System.debug(LoggingLevel.DEBUG ,'setString -->'+rdIdString);
        
        String queryTemplate = 'SELECT Id,Logical_Expression__c,Match_Criteria__c,Target_Value__c,'+
            						   '(SELECT Id,Rule_ID__r.Rule_Name__c,Rule_ID__r.Sequence__c,'+
                                            'Rule_ID__r.Subject_Field__c, Rule_ID__r.Rule_Condition__c, '+
                                            'Rule_ID__r.Value_Field__c, Rule_ID__r.Attribute_Fixed_Value__c, '+
                                            'Rule_ID__r.Attribute_Lower_Limit__c, Rule_ID__r.Attribute_Upper_Limit__c,'+
                                            'Rule_ID__r.Target_Object__c,Rule_ID__r.Target_Object_Record_Type__c,'+
                                            'Rule_ID__r.Target_Owner__c,Target_Owner__c '+
            				    		'FROM Rule_Definition_Driver_Mappings__r Order By Rule_ID__r.Sequence__c )'+ 
            					' FROM Rule_Driver__c '+
            					' WHERE Id IN: ruleDriverIds'+
            					' {0}'+
            					' AND Effective_From__c  <= :todaysDate AND Effective_To__c  >= :todaysDate'+' WITH SYSTEM_MODE';
        
        return Database.query(String.format(queryTemplate,
            					new List<String> {!String.isBlank(configurationFor) ? ' AND Configuring_For__c='+'\''+configurationFor+'\'' : ''}
                              ));
        /*String queryString = 'SELECT Id,Logical_Expression__c,Match_Criteria__c,Target_Value__c,(SELECT Id,Rule_ID__r.Rule_Name__c,Rule_ID__r.Sequence__c,Rule_ID__r.Subject_Field__c, Rule_ID__r.Rule_Condition__c, Rule_ID__r.Value_Field__c, Rule_ID__r.Attribute_Fixed_Value__c, Rule_ID__r.Attribute_Lower_Limit__c, Rule_ID__r.Attribute_Upper_Limit__c,Rule_ID__r.Target_Object__c,Rule_ID__r.Target_Object_Record_Type__c,Rule_ID__r.Target_Owner__c,Target_Owner__c FROM Rule_Definition_Driver_Mappings__r Order By Rule_ID__r.Sequence__c ) FROM Rule_Driver__c ';
        String whereClause = 'WHERE Id IN '+rdIdString;
        System.debug(LoggingLevel.DEBUG ,'whereClause-->'+whereClause);
        whereClause += ;
      	whereClause += ' AND Effective_From__c  <= :todaysDate AND Effective_To__c  >= :todaysDate';
        return Database.query(queryString+whereClause);*/
    }
    
    /**
    * @description getQueryStringForRuleDriver
    * @param sObjectName
    * @param criteriaStrings
    * @param configuringFor
    * @return List<Rule_Driver__c>
    */
    private List<Rule_Driver__c> getQueryStringForRuleDriver(String sObjectName, Set<String> criteriaStrings,String configuringFor){
        Date todaysDate = Date.today(); 
        Set<String> values = new Set<String>();
        
        for(String each :  criteriaStrings){
            values.add('%'+each+'%');
        }
        
        system.debug(LoggingLevel.DEBUG ,values);
        String queryString = 'SELECT Id,Logical_Expression__c,Match_Criteria__c,Target_Value__c,'+
            						'(SELECT Id,Rule_ID__r.Rule_Name__c,Rule_ID__r.Sequence__c,'+
            								 'Rule_ID__r.Subject_Field__c, Rule_ID__r.Rule_Condition__c, '+
            								 'Rule_ID__r.Value_Field__c, Rule_ID__r.Attribute_Fixed_Value__c,'+ 
            								 'Rule_ID__r.Attribute_Lower_Limit__c, Rule_ID__r.Attribute_Upper_Limit__c,'+
            								 'Rule_ID__r.Target_Object__c,Rule_ID__r.Target_Object_Record_Type__c,'+
            								 'Rule_ID__r.Target_Owner__c,Target_Owner__c '+
            						 'FROM Rule_Definition_Driver_Mappings__r Order By Rule_ID__r.Sequence__c ) '+
            				 'FROM Rule_Driver__c '+
            				 'WHERE Object_Name__c=: sObjectName'+
            				 		' {0}'+
        							' {1}'+
            						' AND Effective_From__c  <= :todaysDate AND Effective_To__c  >= :todaysDate'+' WITH SYSTEM_MODE';
        
        return Database.query(String.format(queryString,
            					new List<String> {!criteriaStrings.isEmpty() ? ' AND Combine_Key__c LIKE: values':'',
                                                  !String.isBlank(configuringFor) ? ' AND Configuring_For__c=: configuringFor' : ''}
                                                  
                              ));
        /*String whereClause = 'WHERE Object_Name__c='+'\''+sObjectName+'\'';
        system.debug(LoggingLevel.DEBUG ,'whereClause=='+whereClause);
        whereClause += !criteriaStrings.isEmpty() ? ' AND Combine_Key__c LIKE: values':'';
        whereClause += !String.isBlank(configuringFor) ? ' AND Configuring_For__c='+'\''+configuringFor+'\'' : '';
        whereClause += ' AND Effective_From__c  <= :todaysDate AND Effective_To__c  >= :todaysDate';
        system.debug(LoggingLevel.DEBUG ,queryString+whereClause);
        system.debug(LoggingLevel.DEBUG ,'result=='+Database.query(queryString+whereClause));
        return Database.query(queryString+whereClause);*/
    }
    
    /**
    * @description Fetch discount rules that are still active. If a discount rule is exclusive, only use that
    * @param ruleDriverList
    */
    private void identifyActiveRules(List<Rule_Driver__c> ruleDriverList) {
        Date todaysDate = Date.today();
        ruleDriverLst = new List<Rule_Driver__c>();
        objectToFields = new Set<String>();
      
        for(Rule_Driver__c  each : ruleDriverList){
          	ruleDriverLst.add(each);
            system.debug(LoggingLevel.DEBUG , 'each==='+each);                          
            for(Rule_Definition_Driver_Mapping__c itr : each.Rule_Definition_Driver_Mappings__r){
                system.debug(LoggingLevel.DEBUG ,'field==='+itr?.Rule_ID__r?.Subject_Field__c);  
                if(!String.isBlank(itr?.Rule_ID__r?.Subject_Field__c)){
                    objectToFields.add(itr?.Rule_ID__r?.Subject_Field__c);
                }                                      
            }                           
            system.debug(LoggingLevel.DEBUG ,'objectToFields==='+objectToFields);                                                              
        }
        system.debug(LoggingLevel.DEBUG ,'objectToFields==='+objectToFields); 
    }  

    
    /**
    * @description  Rule_ID__r.Attribute_Fixed_Value__c,
    */
    public void identifyMatchingRules(){
        List<sObject> objLst = getsObjectRecords();
        matchingruleDriverLst = new List<Rule_Driver__c>();
        matchingruleDefinition = new List<Rule_Definition__c>();
        returnValue = new List<Map<String,Object>>();
        finalReturnValue = new Map<String,List<Map<String,Object>>>();
        Map<Integer, Boolean> booleanMap = new Map<Integer,Boolean>();
        
        for(sObject obj : objLst){
            for (Rule_Driver__c each: ruleDriverLst) {
                Boolean meetsCriteria = true;
                Boolean logicalFilter = String.isEmpty(each.Logical_Expression__c) ? true : false;
                for (Rule_Definition_Driver_Mapping__c eachCriteria : each.Rule_Definition_Driver_Mappings__r) {
                    meetsCriteria = evaluateRule(eachCriteria, obj);
                    Map<String,Object> tempVal = new Map<String,Object>();
                    tempVal.put('TO',eachCriteria.Rule_ID__r.Target_Object__c);
                    tempVal.put('TR',eachCriteria.Rule_ID__r.Target_Object_Record_Type__c);
                    //String targetVal = 
                    tempVal.put('TV',!String.isEmpty(eachCriteria?.Target_Owner__c) ? eachCriteria.Target_Owner__c : eachCriteria?.Rule_ID__r?.Target_Owner__c); 
                    tempVal.put('RD',eachCriteria.Id);
                    if(logicalFilter && meetsCriteria){
                       system.debug(LoggingLevel.DEBUG,'each.Match_Criteria__c==='+each.Match_Criteria__c);
                        if(each.Match_Criteria__c == FIRSTMATCH){
                            returnValue.add(tempVal);
                            break;
                        }else if(each.Match_Criteria__c == ALLMATCH ){
                            returnValue.add(tempVal);
                        }
                    }else if(!logicalFilter){
                        booleanMap.put(Integer.valueOf(eachCriteria?.Rule_Id__r?.Sequence__c),meetsCriteria);  
                        if(String.isBlank(each.Target_Value__c)){
                            returnValue.add(tempVal);
                        }
                        
                    }
                }
                
                if(!logicalFilter){
                    system.debug(LoggingLevel.DEBUG, each.Target_Value__c +' : ' +booleanMap);
                    system.debug(LoggingLevel.DEBUG, each.Logical_Expression__c);
                    meetsCriteria = RuleEngineHandlerUtility.evaluateAdvanceLogic(each.Logical_Expression__c,booleanMap);
                    if(meetsCriteria && String.isNotBlank(each.Target_Value__c)){
                        Map<String,Object> tempVal = new Map<String,Object>();
                        tempVal.put('TV',each.Target_Value__c);
                        returnValue.add(tempVal);
                    }
                }
            }

            finalReturnValue.put((String)obj.get('Id'),new List<Map<String,Object>>(returnValue));
            returnValue.clear();
    	}
        system.debug(LoggingLevel.DEBUG, 'finalReturnValue==='+finalReturnValue);
    }
    
    private Boolean evaluateRule(Rule_Definition_Driver_Mapping__c criteriaRec,sObject obj) {
        Boolean doesRuleEvaluateToTrue = false;
        Object targetValue;
        Object sourceValue;
        sourceValue = getValueFromSObject(criteriaRec, obj);
        system.debug(LoggingLevel.DEBUG, 'sourceValue=='+sourceValue);
        system.debug(LoggingLevel.DEBUG, 'criteriaRec=='+criteriaRec);

        if (criteriaRec.Rule_ID__r?.Value_Field__c == VALUE) {
            if(criteriaRec?.Rule_ID__r?.Rule_Condition__c == 'Between' ){
                targetValue = criteriaRec?.Rule_ID__r?.Attribute_Lower_Limit__c + '|' + criteriaRec?.Rule_ID__r?.Attribute_Upper_Limit__c ;
            }else{
                targetValue = criteriaRec?.Rule_ID__r?.Attribute_Fixed_Value__c;
            }
        }
        else if (criteriaRec?.Rule_ID__r?.Value_Field__c == FIELD_VALUE) {
                targetValue = getValueFromSObject(criteriaRec, obj);
        }
        system.debug(LoggingLevel.DEBUG, 'targetValue=='+targetValue);         
        boolean bl = evaluateWithOperator(sourceValue, criteriaRec?.Rule_ID__r?.Rule_Condition__c, targetValue);
        system.debug(LoggingLevel.DEBUG, 'bl=='+bl);
        return bl;
    }
    
    private Object getValueFromSObject(Rule_Definition_Driver_Mapping__c criteriaRec , sObject objectInstance){
        Object fldValue = null;//sObj.get(filterObj.field_name__c);
        List<String> parentList = criteriaRec?.Rule_ID__r?.Subject_Field__c.split('\\.');
        SObject intSObj;
        system.debug(LoggingLevel.DEBUG, 'criteriaRec==='+criteriaRec.id);
        system.debug(LoggingLevel.DEBUG, 'parentList==='+parentList);
        system.debug(LoggingLevel.DEBUG, 'objectInstance==='+objectInstance);
        if(parentList.size() == 1){
            return objectInstance.get(parentList[0]);
        }else if(parentList.size() > 1 && objectInstance.getSObject(parentList[0]) != null){
            return objectInstance.getSObject(parentList[0]).get(parentList[1]);
        }
        return null;
        
    }
     // This method gets all field names and builds query string. Also adds mandatory fields such as ID and other quote line fields required
    // for discount calculation
    private String getQueryString() {
        String queryString;
        List<String> allFields = new List<String>();
        allFields.addAll(objectToFields);
        
        queryString = 'SELECT ';
        queryString += allFields.isEmpty() ?'Id': String.join(allFields, ',');
        queryString += ' FROM ' + objectName;
       // system.debug('queryString=='+queryString);
        return queryString;
    }

    //getsObject Record 
    private List<sObject> getsObjectRecords() {
        String queryString = getQueryString()  + ' WHERE Id IN: sObjectIds';
        system.debug(LoggingLevel.DEBUG, 'queryString=='+queryString);
        List<sObject> obj = Database.query(
            String.escapeSingleQuotes(queryString)
        );
        system.debug(LoggingLevel.DEBUG, 'queryString=='+queryString);
        system.debug(LoggingLevel.DEBUG, 'obj=='+obj);
		return obj;
       
    }
     /* Utility method used by evaluateRule method. This method accepts source, target and operator to evaluate the expression. Uses switch
     * statement to evaluate the rule. Converts the source and target values depending on the operator type. For multi picklist specific
     * operators, uses set methods to evaluate the rules and returns result
     */
    @TestVisible
    private Boolean evaluateWithOperator(Object sourceValue, String operator, Object targetValue) {
        Boolean meetsCriteria = false;
        String sourceStringVal = sourceValue != null ? String.valueOf(sourceValue) : null;
        String targetStringVal = targetValue != null ? String.valueOf(targetValue) : null;
        system.debug(LoggingLevel.DEBUG, 'sourceStringVal=='+sourceStringVal);
        system.debug(LoggingLevel.DEBUG, 'operator=='+operator);
        system.debug(LoggingLevel.DEBUG, 'targetStringVal=='+targetStringVal);
        if (stringOperatorSet.contains(operator)) {
            switch on operator {
                when 'Equals' {
                    meetsCriteria = sourceStringVal == targetStringVal;
                    system.debug(LoggingLevel.DEBUG, 'meetsCriteria=='+meetsCriteria);
                } when 'Not Equals' {
                    meetsCriteria = sourceStringVal != targetStringVal;
                } when 'Starts With' {
                    meetsCriteria = String.isNotBlank(targetStringVal) && String.isNotBlank(sourceStringVal) && targetStringVal.startsWith(sourceStringVal);
                } when 'Contains' {
                    meetsCriteria = String.isNotBlank(targetStringVal) && String.isNotBlank(sourceStringVal) && targetStringVal.contains(sourceStringVal);
                    system.debug(LoggingLevel.DEBUG, 'contains : meetsCriteria=='+meetsCriteria);
                } when 'Does not Contains' {
                    meetsCriteria = String.isNotBlank(sourceStringVal) && String.isNotBlank(sourceStringVal) && !targetStringVal.contains(sourceStringVal);
                } when else {
                    if (operator == 'Includes' || operator == 'Excludes') {
                        Set<String> sourceValueSet = new Set<String>();
                        if (String.isNotBlank(sourceStringVal)) {
                            sourceValueSet.addAll(sourceStringVal.split(PICKLIST_DELIMITER));
                        }
                        Set<String> targetValueSet = new Set<String>();
                        if (String.isNotBlank(targetStringVal)) {
                            targetValueSet.addAll(targetStringVal.split(PICKLIST_DELIMITER));
                        }
                        meetsCriteria = (operator == 'Includes' && sourceValueSet.size() > 0) || operator == 'Excludes' ? true : false;
                        for (String each : targetValueSet) {
                            if ((operator == 'Includes' && !sourceValueSet.contains(each))
                               || (operator == 'Excludes' && sourceValueSet.contains(each))) {
                                meetsCriteria = false;
                                break;
                            }
                        }
                    }
                }
            }
        } else {
            Decimal sourceDecimalVal = String.isNotBlank(sourceStringVal) ? Decimal.valueOf(sourceStringVal) : 0;
            System.debug(LoggingLevel.DEBUG, String.isNotBlank(targetStringVal));
            System.debug(LoggingLevel.DEBUG, !String.isNotBlank('|'));
            Decimal targetDecimalVal = String.isNotBlank(targetStringVal) && !targetStringVal.contains('|') ? Decimal.valueOf(targetStringVal) : 0;
            System.debug(LoggingLevel.DEBUG, 'sourceDecimalVal==>'+sourceDecimalVal);
            System.debug(LoggingLevel.DEBUG, 'targetDecimalVal==>'+targetDecimalVal);            
            switch on operator {
                when 'Less Than' {
                    meetsCriteria = sourceDecimalVal < targetDecimalVal;
                } when 'Greater Than' {
                    meetsCriteria = sourceDecimalVal > targetDecimalVal;
                } when 'Less or equal' {
                    meetsCriteria = sourceDecimalVal <= targetDecimalVal;
                } when 'Greater or equal' {
                    meetsCriteria = sourceDecimalVal >= targetDecimalVal;
                }when 'Between' {
                   	List<String> values =  targetStringVal.split('\\|');
                    Decimal lowerValue = values.size() == 2 ? Decimal.valueOf(values[0]) : 0; 
                    Decimal upperValue = values.size() == 2 ? Decimal.valueOf(values[1]) : 0; 
                    meetsCriteria = (lowerValue <= sourceDecimalVal)&&(sourceDecimalVal<=upperValue);
                } 
                when else {
                    meetsCriteria = false;
                }
            }
        }
        return meetsCriteria;
    }
    
   
 }