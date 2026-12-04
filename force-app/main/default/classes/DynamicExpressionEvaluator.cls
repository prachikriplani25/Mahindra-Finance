/**
** @author        Abdul Hussain
** @date          11/09/2024
** @description   This class is used to evaluate the expressions dynamically
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain           11/09/2024      MT-2163        Initial Version
** 
*/ 
public without sharing class DynamicExpressionEvaluator  {
    
    private static final String CONDITION_NOT_IN = 'Not In';
    private static Set<String> stringOperatorSet = new Set<String> {
        '=', '!=','In', 'Not In'
    };
    public static final String PICKLIST_DELIMITER = ',';    
     /** 
     * @description Utility method used by evaluateRule method. This method accepts source, target and operator to evaluate the expression. 
              Uses switch statement to evaluate the rule. Converts the source and target values depending on the operator type.
     * @param sourceValue
     * @param operator
     * @param targetValue
     * @return Boolean
     */
    public static Boolean evaluateWithOperator(Object sourceValue, String operator, Object targetValue) {
        Boolean meetsCriteria = false;
        String sourceStringVal = sourceValue != null ? String.valueOf(sourceValue) : null;
        String targetStringVal = targetValue != null ? String.valueOf(targetValue) : null;
        system.debug(LoggingLevel.DEBUG, 'sourceStringVal=='+sourceStringVal);
        system.debug(LoggingLevel.DEBUG, 'operator=='+operator);
        system.debug(LoggingLevel.DEBUG, 'targetStringVal=='+targetStringVal);
        if (stringOperatorSet.contains(operator)) {
            switch on operator {
                when '=' {
                    meetsCriteria = sourceStringVal == targetStringVal;
                    system.debug(LoggingLevel.DEBUG, 'meetsCriteria=='+meetsCriteria);
                } when '!=' {
                    meetsCriteria = sourceStringVal != targetStringVal;
                }when else {
                    if (operator == 'In' || operator == CONDITION_NOT_IN) {
                        Set<String> sourceValueSet = new Set<String>();
                        if (String.isNotBlank(sourceStringVal)) {
                            sourceValueSet.addAll(sourceStringVal.split(PICKLIST_DELIMITER));
                        }
                        Set<String> targetValueSet = new Set<String>();
                        if (String.isNotBlank(targetStringVal)) {
                            targetValueSet.addAll(targetStringVal.split(PICKLIST_DELIMITER));
                        }
                        meetsCriteria = (operator == 'In' && sourceValueSet.size() > 0) || operator == CONDITION_NOT_IN    ? true : false;
                        for (String each : sourceValueSet) {
                            if ((operator == 'In' && !targetValueSet.contains(each))
                               || (operator == CONDITION_NOT_IN && targetValueSet.contains(each))) {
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
                when '<' {
                    meetsCriteria = sourceDecimalVal < targetDecimalVal;
                } when '>' {
                    meetsCriteria = sourceDecimalVal > targetDecimalVal;
                } when '<=' {
                    meetsCriteria = sourceDecimalVal <= targetDecimalVal;
                } when '>=' {
                    meetsCriteria = sourceDecimalVal >= targetDecimalVal;
                }
                when else {
                    meetsCriteria = false;
                }
            }
        }
        return meetsCriteria;
    }

     /** 
     * @description To format the expression and evaluate
     * @param originalFilterCondition
     * @param sobj 
     * @return Boolean 
     */
    public static Boolean formatExpressionAndEvaluate(String originalFilterCondition,SObject sobj){

        String logicalExpression = '';
        Boolean result = false;
        String formatExpression = originalFilterCondition;
        formatExpression = formatExpression.replaceAll(CONDITION_NOT_IN, 'NotIn');
        formatExpression = formatExpression.replaceAll('NOT IN', 'NotIn');
        formatExpression = formatExpression.replaceAll('IN', 'In');
        formatExpression = formatExpression.replaceAll('in', 'In');
        System.debug('originalFilterCondition:::'+ originalFilterCondition);
		System.debug('formatExpression:::'+ formatExpression);
        // split the originalFilterCondition with space and iterate through the split array
        List<String> splitExpression = formatExpression.split(' ');  
        String field;
        String operator;
        String targetValue;
        Integer counter = 1; 
        String condition;
        for(Integer i=0;i<splitExpression.size();i++) {

            if(splitExpression.size() > i+2){
                field = splitExpression[i];
                operator = splitExpression[i+1];
                targetValue = splitExpression[i+2];
                targetValue = targetValue.replaceAll('\'', '');
		System.debug('operator:::'+ operator);
            }else {
                throw new IllegalArgumentException('Invalid logical expression: '+ originalFilterCondition);
            }

            Object sourceValue = getValueFromSObject(sobj,field);
            if(operator == 'NotIn'){
                operator = 'Not In';
                targetValue = targetValue.replace('(', '').replace(')', '');
            }
            Boolean evalResult = evaluateWithOperator(sourceValue,operator,targetValue);
            if(counter == 1){
                result = evalResult;
                counter ++;
            }else{
                if (condition == 'AND' || condition == 'and') {
                    result &= evalResult;
                } else if (condition == 'OR' || condition == 'or') {
                    result |= evalResult;
                }else {
                    throw new IllegalArgumentException('Invalid logical operator: '+ condition);
                }
            }
            if(splitExpression.size() > i+3){
                condition  = splitExpression[i+3];
            }
            i = i+3;
        }
        return result;
    }

     /** @description To get field value from SObject
     * @param objectInstance
     * @param field 
     * @return Object
     */
    private static Object getValueFromSObject(sObject objectInstance,String field){

        Object fldValue = null;
        fldValue = objectInstance.get(field);
        return fldValue;
    }
    
}