/*******************************************************************************************
* @Name         RuleEngineHandlerUtility
* @Author       Bhavesh Sharma 
* @Description  This is the Utility for RuleEngineHandler
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Bhavesh Sharma      05/03/2023           Initial Creation                                                      
*******************************************************************************************/
public class RuleEngineHandlerUtility {
    
    static Map<String, Map<String, String>> expressionLogic = new Map<String, Map<String, String>>();

/**
* @description This method checks if expression evaluated is correct or not
* @param expression prepare Expression Logic 
* @param booleanValMap Map of Integer and boolean value
* @return true
*/
    public boolean getComplexCriteriaEvaluation(String expression, Map<Integer, Boolean> booleanValMap){
        expression = substituteValues(expression, booleanValMap);
        expression = trimExpression(expression);
        expression = expression.toUpperCase();
        prepareExpressionLogic();
        
        return true;
    }  

/**
* @description This method evaluates Advance logic
* @param expression prepare Expression Logic 
* @param values Map of Integer and boolean value
* @return false
*/   
    public static Boolean evaluateAdvanceLogic(String expression, Map<Integer, Boolean> values) {
        System.debug(LoggingLevel.INFO, 'expression'+expression);
        System.debug(LoggingLevel.INFO, 'evaluateAdvanceLogic-values -->'+values);
        if(String.isNotBlank(expression)){
            expression = substituteValues(expression, values);
            expression = trimExpression(expression);
            expression = expression.toUpperCase();
            prepareExpressionLogic();
         
            do{
         		if(expression.contains('AND')){
                    Map<String,String> andLogicMap = expressionLogic.get('AND');
                    for(String replaceableStr : andLogicMap.keySet()){
                        expression = expression.replace(replaceableStr,andLogicMap.get(replaceableStr));
                    }
                }
                if(expression.contains('OR')){
                    Map<String,String> orLogicMap = expressionLogic.get('OR');
                    for(String replaceableStr : orLogicMap.keySet()){
                        expression = expression.replace(replaceableStr,orLogicMap.get(replaceableStr));
                    }
                }
                if(expression.contains('(') ){
                    Map<String,String> braceLogicMap = expressionLogic.get('BRACES');
                   
                    for(String replaceableStr : braceLogicMap.keySet()){
						expression = expression.replace(replaceableStr,braceLogicMap.get(replaceableStr));
                        
                    }
                }
               
                expression = trimExpression(expression);
                if(expression.equals('TRUE') || expression.equals('FALSE')){
                break;
                }
              
            }while(true);  
            return Boolean.valueOf(expression);
        }
        return false;
        
    }
    
    private static String substituteValues(String expression, Map<Integer, Boolean> booleanValMap) {
        if(expression != null){
            for(Integer i = 1;i<=booleanValMap.keySet().size();i++){
                expression = expression.replaceAll(''+(i), ''+booleanValMap.get(i));
            }
        }
        
        return expression;
    }
    private static string trimExpression(String expression){
        if(expression != null){
            expression = expression.replaceAll(' ','');
            expression = expression.replaceAll('OR',' OR ');
            expression = expression.replaceAll('AND',' AND ');
        }
        return expression;
    }
    
/**
* @description This method evaluates Expression logic
*/     
    public static void prepareExpressionLogic() {
        Map<String, String> andLogic = new Map<String, String>();
        Map<String, String> orLogic = new Map<String, String>();
        Map<String, String> braceLogic = new Map<String, String>();
        
        // AND Logic
        andLogic.put('TRUE AND TRUE', 'TRUE');
        andLogic.put('TRUE AND FALSE', 'FALSE');
        andLogic.put('FALSE AND TRUE', 'FALSE');
        andLogic.put('FALSE AND FALSE', 'FALSE');
        expressionLogic.put('AND', andLogic);
        
        // OR Logic
        orLogic.put('TRUE OR TRUE', 'TRUE');
        orLogic.put('TRUE OR FALSE', 'TRUE');
        orLogic.put('FALSE OR TRUE', 'TRUE');
        orLogic.put('FALSE OR FALSE', 'FALSE');
        expressionLogic.put('OR', orLogic);
        
        // Braces Logic
        braceLogic.put('(TRUE)', 'TRUE');
        braceLogic.put('(FALSE)', 'FALSE');
        expressionLogic.put('BRACES', braceLogic);
    }
}