/*******************************************************************************************
* @Name         RuleEngineHandlerTest
* @Author       Bhavesh Sharma 
* @description  The main RuleEngineHandlerTest class contains test methods for Rule Engine.
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date               Description
*-------------------------------------------------------------------------------------------
*  1.0          Bhavesh Sharma      05/03/2023           Initial Creation                                                      
*******************************************************************************************/
@isTest
public with sharing class RuleEngineHandlerTest {

    /**
    * @description main method to run rule engine with criteria strings
    */
       @testSetup
    public static void testSetup(){
        
        List<Document_Master__c> listDMs =  TestDataFactory.createDocumentMasters(2);
        insert listDMs;
        
        Rule_Driver__c newRuleDriver = new Rule_Driver__c(
            Target_Value__c = 'DM_0000',
            Object_Name__c = 'Opportunity',
            Logical_Expression__c = '1 AND 2',
            Effective_From__c  = Date.today(),
            Effective_To__c = Date.today() + 10,
            Match_Criteria__c  = 'All Match',
            Configuring_For__c  = 'Document Checklist'
        );
        Insert newRuleDriver;
        
        Rule_Driver__c newRuleDriver2 = new Rule_Driver__c(
            Target_Value__c = 'DM_0001',
            Object_Name__c = 'Opportunity',
            Logical_Expression__c = '',
            Effective_From__c  = Date.today(),
            Effective_To__c = Date.today() + 10,
            Match_Criteria__c  = 'First Match',
            Configuring_For__c  = 'Document Checklist'
        );
        Insert newRuleDriver2;
        
        Rule_Driver__c newRuleDriver3 = new Rule_Driver__c(
            Target_Value__c = 'DM_0001',
            Object_Name__c = 'Opportunity',
            Logical_Expression__c = '',
            Effective_From__c  = Date.today(),
            Effective_To__c = Date.today() + 10,
            Match_Criteria__c  = 'All Match',
            Configuring_For__c  = 'Document Checklist'
        );
        Insert newRuleDriver3;
        
        Rule_Definition__c  newRuleDef = new Rule_Definition__c (
            Rule_Name__c = 'StageName Rule',
            Sequence__c  = 1,
            Subject_Field__c  = 'StageName',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'Login'
        );
        Insert newRuleDef;
        
        Rule_Definition__c  newRuleDef2 = new Rule_Definition__c (
            Rule_Name__c = 'Sub_Stage__c Rule',
            Sequence__c  = 2,
            Subject_Field__c  = 'Sub_Stage__c',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'Consent Received'
        );
        Insert newRuleDef2;
        
        Rule_Definition__c  newRuleDef3 = new Rule_Definition__c (
            Rule_Name__c = 'StageName Rule',
            Sequence__c  = 1,
            Target_Owner__c  = 'DM_0001',
            Subject_Field__c  = 'StageName',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'KYC'
        );
        Insert newRuleDef3;
        
        Rule_Definition__c  newRuleDef4 = new Rule_Definition__c (
            Rule_Name__c = 'Sub_Stage__c Rule',
            Sequence__c  = 2,
            Target_Owner__c  = 'DM_0001',
            Subject_Field__c  = 'Sub_Stage__c',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'eKYC'
        );
        Insert newRuleDef4;
        
        Rule_Definition__c  newRuleDef5 = new Rule_Definition__c (
            Rule_Name__c = 'Sub_Stage__c Rule',
            Sequence__c  = 2,
            Target_Owner__c  = 'DM_0001',
            Subject_Field__c  = 'Sub_Stage__c',
            Value_Field__c   = 'Value',
            Rule_Condition__c   = 'Equals',
            Attribute_Fixed_Value__c  = 'eKYC'
        );
        Insert newRuleDef5;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap1 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver.Id,
            Rule_ID__c  = newRuleDef.Id
        );
        Insert newRuleMap1;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap2 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver.Id,
            Rule_ID__c  = newRuleDef2.Id
        );
        Insert newRuleMap2;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap3 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver2.Id,
            Rule_ID__c  = newRuleDef3.Id
        );
        Insert newRuleMap3;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap4 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver2.Id,
            Rule_ID__c  = newRuleDef4.Id
        );
        Insert newRuleMap4;
        
        Rule_Definition_Driver_Mapping__c  newRuleMap5 = new Rule_Definition_Driver_Mapping__c (
            Rule_Driver_ID__c  = newRuleDriver3.Id,
            Rule_ID__c  = newRuleDef5.Id
        );
        Insert newRuleMap5;
        
        
    }
    
    @isTest
    static void csSuccessScenarioTest() {
        //Criteria Strings are failed as argument
        Set<String> oppIds = new Set<String>();
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        loans[0].StageName = 'Login';
        loans[0].Sub_Stage__c = 'Consent Received';
        Insert loans;
        oppIds.add(loans[0].Id);

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        String response = ruleHandler.main('Opportunity', oppIds, new Set<String>(), 'Document Checklist');
        Map<String,Object> checklists = (Map<String,Object>)JSON.deserializeUntyped(response);
        System.assertEquals('Success',checklists.get('Status'),'Success Status scenario failed');
    }

    @isTest
    static void csNoSobjectIdScenarioTest(){
        //Criteria Strings are failed as argument
        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        String response = ruleHandler.main('Opportunity', new Set<String>(), new Set<String>(), 'Integration Checklist');
        System.assertEquals('sObjectName or sObjectId can\'\t be blank',response, 'No SObject Ids scenario failed');        
    }

    @isTest 
    static void csExceptionScenarioTest(){
        //Criteria Strings are failed as argument
        Set<String> oppIds = new Set<String>();
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        loans[0].StageName = 'Login';
        loans[0].Sub_Stage__c = 'Consent Received';
        Insert loans;
        oppIds.add(loans[0].Id); 
			
        List<Rule_Definition__c> ruleDefList = [SELECT Id FROM Rule_Definition__c WHERE CreatedDate = TODAY];
        for(Rule_Definition__c rd : ruleDefList){
            rd.Subject_Field__c = '';
        }
        update ruleDefList;
        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        String response = ruleHandler.main('Opportunity', oppIds, new Set<String>(), 'Document Checklist');
        Map<String,Object> checklists = (Map<String,Object>)JSON.deserializeUntyped(response);
        System.assertEquals('Error',checklists.get('Status'),'Error Status scenario failed');
    }

    @isTest 
    static void rdSuccessScenarioTest(){
        //Rule Driver Ids are failed as arguments
        Set<String> oppIds = new Set<String>();
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        loans[0].StageName = 'Login';
        loans[0].Sub_Stage__c = 'Consent Received';
        Insert loans;
        oppIds.add(loans[0].Id);

        Set<Id> ruleDriverIDs = new Set<Id>();
        List<Rule_Driver__c> ruleDriversList = [SELECT Id FROM Rule_Driver__c Where Object_Name__c = 'Opportunity'];
        for(Rule_Driver__c rd : ruleDriversList){
            ruleDriverIDs.add(rd.Id);
        }

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        String response = ruleHandler.main('Opportunity', oppIds, ruleDriverIDs, 'Document Checklist');
        Map<String,Object> checklists = (Map<String,Object>)JSON.deserializeUntyped(response);
        System.assertEquals('Success',checklists.get('Status'),'Success Status scenario failed');
    }
    
    @isTest 
    static void rdSuccessScenarioFirstMatchTest(){
        //Rule Driver Ids are failed as arguments
        Set<String> oppIds = new Set<String>();
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        loans[0].StageName = 'KYC';
        loans[0].Sub_Stage__c = 'eKYC';
        Insert loans;
        oppIds.add(loans[0].Id);

        Set<Id> ruleDriverIDs = new Set<Id>();
        List<Rule_Driver__c> ruleDriversList = [SELECT Id FROM Rule_Driver__c Where Object_Name__c = 'Opportunity'];
        ruleDriverIDs.add(ruleDriversList[1].Id);

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        String response = ruleHandler.main('Opportunity', oppIds, ruleDriverIDs, 'Document Checklist');
        Map<String,Object> checklists = (Map<String,Object>)JSON.deserializeUntyped(response);
        System.assertEquals('Success',checklists.get('Status'),'Success Status scenario failed');
    }

    @isTest
    static void rdNoSobjectIdScenarioTest(){
        //Rule Driver Ids are failed as argument

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        String response = ruleHandler.main('Opportunity', new Set<String>(), new Set<Id>(), 'Integration Checklist');
        System.assertEquals('Please provide the rule driver Ids',response, 'No Rule Driver Ids scenario failed');        
    }

    @isTest 
    static void rdExceptionScenarioTest(){
        //Rule Driver Ids are failed as argument
        Set<String> oppIds = new Set<String>();
        List<Opportunity> loans = TestDataFactory.createLoanApplication(1);
        loans[0].StageName = 'Login';
        loans[0].Sub_Stage__c = 'Consent Received';
        Insert loans;
        oppIds.add(loans[0].Id);

        List<Rule_Definition__c> ruleDefList = [SELECT Id FROM Rule_Definition__c WHERE CreatedDate = TODAY];
        for(Rule_Definition__c rd : ruleDefList){
            rd.Subject_Field__c = '';
        }
        update ruleDefList;
        
        Set<Id> ruleDriverIDs = new Set<Id>();
        List<Rule_Driver__c> ruleDriversList = [SELECT Id FROM Rule_Driver__c Where Object_Name__c = 'Opportunity'];
        for(Rule_Driver__c rd : ruleDriversList){
            ruleDriverIDs.add(rd.Id);
        }

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        String response = ruleHandler.main('Opportunity', oppIds, ruleDriverIDs, 'Document Checklist');
        Map<String,Object> checklists = (Map<String,Object>)JSON.deserializeUntyped(response);
        System.assertEquals('Error',checklists.get('Status'),'Error Status scenario failed');
    }
    
    @isTest
    static void notEqualOperatorTest(){
        Object sourceValue = 'Login Checklist';
        String operator = 'Not Equals';
        Object targetValue = 'QDE';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(true,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Not Equal scenario failed');
    }
    @isTest
    static void equalOperatorTest(){
        Object sourceValue = 'Login Checklist';
        String operator = 'Equals';
        Object targetValue = 'QDE';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(false,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Equal scenario failed');
    }    
    @isTest
    static void containsOperatorTest(){
        Object sourceValue = 'Indian';
        String operator = 'Contains';
        Object targetValue = '{"Indian","NRI"}';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(true,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Contains scenario failed');
    }
        
    @isTest
    static void doesNotContainsOperatorTest(){
        Object sourceValue = 'Indian';
        String operator = 'Does not Contains';
        Object targetValue = '{"Indian","NRI"}';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(false,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Does not Contains scenario failed');
    }
    @isTest
    static void startsWithOperatorTest(){
        Object sourceValue = 'In';
        String operator = 'Starts With';
        Object targetValue = 'Indian';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(true,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Starts With scenario failed');
    }
    @isTest
    static void includesOperatorTest(){
        Object sourceValue = 'Indian;NRI';
        String operator = 'Includes';
        Object targetValue = 'Indian';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(true,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Includes scenario failed');
    }
    @isTest
    static void excludesOperatorTest(){
        Object sourceValue = 'Indian';
        String operator = 'Excludes';
        Object targetValue = 'Indian;NRI';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(false,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Excludes scenario failed');
    }
    @isTest
    static void lessThanOperatorTest(){
        Object sourceValue = '10';
        String operator = 'Less Than';
        Object targetValue = '1000';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(true,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Less Than scenario failed');
    }
    @isTest
    static void greaterThanOperatorTest(){
        Object sourceValue = '10';
        String operator = 'Greater Than';
        Object targetValue = '1000';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(false,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Greater Than scenario failed');
    }
    @isTest
    static void lessOrEqualOperatorTest(){
        Object sourceValue = '10';
        String operator = 'Less or equal';
        Object targetValue = '1000';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(true,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Less or equal scenario failed');
    }
    @isTest
    static void greaterOrEqualOperatorTest(){
        Object sourceValue = '10';
        String operator = 'Greater or equal';
        Object targetValue = '1000';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(false,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Greater or equal scenario failed');
    }
    @isTest
    static void betweenOperatorTest(){
        Object sourceValue = '200';
        String operator = 'Between';
        Object targetValue = '100|400';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(true,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Between operator scenario failed');
    }
    @isTest
    static void invalidOperatorTest(){
        Object sourceValue = '10';
        String operator = 'Invalid';
        Object targetValue = '1000';

        RuleEngineHandler ruleHandler = new RuleEngineHandler();
        System.assertEquals(false,ruleHandler.evaluateWithOperator(sourceValue,operator,targetValue),'Invalid operator scenario failed');
    }
}