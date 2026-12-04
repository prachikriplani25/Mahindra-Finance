/**
** @author        Abdul Hussain
** @date          11/09/2024
** @description   This class is test class for DynamicExpressionEvaluator
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain           11/09/2024      MT-2163        Initial Version
** 
*/ 
@IsTest
private class DynamicExpressionEvaluatorTest {

    private static final String VALUE_TRUE = 'true';
    private static final String VALUE_FALSE = 'false';
    private static final String VALUE_VALID = 'valid';
    private static final String VALUE_INVALID = 'invalid';
    private static final String CONDITION_EQUALS = '=';
    private static final String CONDITION_NOT_EQUALS = '!=';
    private static final String CONDITION_IN = 'In';
    private static final String CONDITION_NOT_IN = 'Not In';
    private static final String LESS_THAN = '<';
    private static final String GREATER_THAN = '>';
    private static final String LESS_THAN_OR_EQUAL = '<=';
    private static final String GREATER_THAN_OR_EQUAL = '>=';
   

     /**
    * @description Test setup for test methods
    **/
    @testSetup
    public static void testSetup(){

        User testUser = TestDataFactory.createTestUser('System Administrator','test@mmfsl.com');
        Insert testUser;
        Opportunity opprt;
        System.runAs(testUser){
            Opportunity opp = TestDataFactory.createLoanApplication(1)[0];
            opp.Margin_Collectible__c = 'Yes';
            opp.StageName = 'Login';
            Insert opp;
        }

    }

    @IsTest
    static void testFormatExpressionAndEvaluate() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser){
        // create opportunity from test data factory

            Opportunity opprRecord = [SELECT Id,Margin_Collectible__c,StageName FROM Opportunity  WHERE CreatedDate = TODAY limit 1];

            String originalFilterCondition = 'Margin_Collectible__c = \'Yes\' AND StageName = \'Login\'';

            // Call the method to test
            Boolean result = DynamicExpressionEvaluator.formatExpressionAndEvaluate(originalFilterCondition, opprRecord);
            // Assert the expected result
            System.assertEquals(true, result, 'The filter condition should evaluate to true');
        
            originalFilterCondition = 'Margin_Collectible__c = \'Yes\' OR StageName = \'Login\'';
            Boolean result2 = DynamicExpressionEvaluator.formatExpressionAndEvaluate(originalFilterCondition, opprRecord);
            // Assert the expected result
            System.assertEquals(true, result2, 'The filter condition should evaluate to true');
            
            originalFilterCondition = 'Margin_Collectible__c NOT IN \'Yes\' OR StageName = \'Login\'';
            Boolean result3 = DynamicExpressionEvaluator.formatExpressionAndEvaluate(originalFilterCondition, opprRecord);
        }
    }

    @IsTest
    static void testEvaluateWithOperator() {
        User testUser = [Select Id From User Where UserName ='test@mmfsl.com' Limit 1];
        System.runAs(testUser) {
            // Test with string values
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(VALUE_VALID, CONDITION_EQUALS, VALUE_VALID));
            System.assertEquals(false, DynamicExpressionEvaluator.evaluateWithOperator(VALUE_VALID, CONDITION_NOT_EQUALS, VALUE_VALID));
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(VALUE_VALID, CONDITION_IN, VALUE_VALID + ',' + VALUE_INVALID));
            System.assertEquals(false, DynamicExpressionEvaluator.evaluateWithOperator(VALUE_VALID, CONDITION_NOT_IN, VALUE_VALID + ',' + VALUE_INVALID));

            // Test with boolean values
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(true, CONDITION_EQUALS, true));
            System.assertEquals(false, DynamicExpressionEvaluator.evaluateWithOperator(true, CONDITION_NOT_EQUALS, true));
            System.assertEquals(false, DynamicExpressionEvaluator.evaluateWithOperator(true, CONDITION_IN, VALUE_VALID + ',' + VALUE_INVALID));
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(true, CONDITION_NOT_IN, VALUE_VALID + ',' + VALUE_INVALID));

            // Test with decimal values
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(1.0, CONDITION_EQUALS, 1.0));
            System.assertEquals(false, DynamicExpressionEvaluator.evaluateWithOperator(1.0, CONDITION_NOT_EQUALS, 1.0));
            System.assertEquals(false, DynamicExpressionEvaluator.evaluateWithOperator(1.0, CONDITION_IN, VALUE_VALID + ',' + VALUE_INVALID));
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(1.0, CONDITION_NOT_IN, VALUE_VALID + ',' + VALUE_INVALID));
          
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(1, LESS_THAN, 2.0));
            System.assertEquals(false, DynamicExpressionEvaluator.evaluateWithOperator(1, GREATER_THAN, 2.0));
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(1, LESS_THAN_OR_EQUAL, 1.0));
            System.assertEquals(true, DynamicExpressionEvaluator.evaluateWithOperator(2, GREATER_THAN_OR_EQUAL, 1.0));

        }
    }
}