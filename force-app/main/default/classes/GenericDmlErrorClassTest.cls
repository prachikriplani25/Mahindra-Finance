/**
** @author        Snehil Jaiswal
** @date         
** @description   Test class for GenericDmlErrorClass
** Modification Log:
** Test class : 
*/
@isTest
public with sharing class GenericDmlErrorClassTest {
    @isTest
    public static void testPositiveError(){

        String testError = GlobalConstants.FLOW_ERROR_START + ' Test Error ' + GlobalConstants.FLOW_ERROR_END;
        Test.startTest();
            List<String> returnError = GenericDmlErrorClass.getExactError(new List<String>{testError});
            System.assertEquals(returnError[0], ' Test Error ');
            
        Test.stopTest();
    }
    @isTest
    public static void testNegativeError(){
        Test.startTest();
            List<String> returnError = GenericDmlErrorClass.getExactError(new List<String>{'Test Error'});
            System.assertEquals(returnError[0], 'Test Error');
        Test.stopTest();
    }
}