/**
** @author        
** @date          03/05/2024
** @description   This Class will be used to modify flow error message
** Test class : GenericDmlErrorClassTest
**
*/
public with sharing class GenericDmlErrorClass {
    /*******************************************************************************************************
    * @description getExactError
    * @param  inputError 
    * @return List<String>
    */
	@InvocableMethod(callout=true label='Get Exact Error' description='Get exact error from flow error')
    public static List<String> getExactError(List<String> inputError){
            if(inputError != null &&  inputError[0].contains(GlobalConstants.FLOW_ERROR_START))
                return new List<String>{inputError[0].substringBetween(GlobalConstants.FLOW_ERROR_START, GlobalConstants.FLOW_ERROR_END)};
            else return inputError;
    }
}