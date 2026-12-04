@isTest
public with sharing class RuleConfiguratorControllerTest {
    @isTest
    static void configController() {
        TestDataFactory.assignPermission();
        
		
        System.runas(new User(id = UserInfo.getUserId())){
            Test.startTest();
            Rule_Definition__c rule = new Rule_Definition__c(Rule_Name__c='StageName Rule', Sequence__c = 1, Subject_Field__c = 'StageName',
                                                                Target_Object__c='Integration_Checklist__c',Rule_Condition__c='Equals',Value_Field__c='Value');
            Database.SaveResult rDef = Database.insert(rule);
            
            Rule_Driver__c ruleDriver = new Rule_Driver__c(Configuring_For__c='Integration Checklist', Logical_Expression__c='1 AND 2',
                                                            Match_Criteria__c='All Match', Object_Name__c='Opportunity', Target_Value__c='Get Hunter Details');
            Database.SaveResult rDriver = Database.insert(ruleDriver);
            Rule_Definition_Driver_Mapping__c rDD = new Rule_Definition_Driver_Mapping__c( Rule_Id__c=rDef.getId(), 
                                                                Rule_Driver_ID__c = rDriver.getId());
            Database.SaveResult rDefDriver = Database.insert(rDD);
    
            ApexPages.StandardController sc = new Apexpages.StandardController(ruleDriver);
            RuleConfiguratorController ruleConfigCtrl = new RuleConfiguratorController(sc);
            PageReference pageRef = Page.RuleConfigurator;
            Test.setCurrentPage(pageRef);
            pageRef.getParameters().put('Id', String.valueOf(rDriver.getId()));
            ruleConfigCtrl.saveData();
            List<Rule_Definition_Driver_Mapping__c> ruleDefList = [SELECT Id FROM Rule_Definition_Driver_Mapping__c WHERE CreatedDate = TODAY];
            System.assertEquals(1, ruleDefList.size(), 'Rule Definition Driver Mapping list should not be empty');
            ruleConfigCtrl.validateRules();
            ruleConfigCtrl.addRows();
            ruleConfigCtrl.deleteRow();
            ruleConfigCtrl.initializeDefaultRows(2);
            Test.stopTest();
        }
    }
    
    @isTest
    static void configController1() {
        boolean isEditMode = false;
        //List<System.SelectOption> selectField = new List<System.SelectOption>();
        //selectField.add(new SelectOption('','-- None --'));
        Rule_Definition__c rule = new Rule_Definition__c(Rule_Name__c='StageName Rule', Sequence__c = 1, Subject_Field__c = 'StageName',
                                                            Target_Object__c='Integration_Checklist__c',Rule_Condition__c='Equals',Value_Field__c='Value');
        Database.SaveResult rDef = Database.insert(rule);
        
        Rule_Driver__c ruleDriver = new Rule_Driver__c(Configuring_For__c='Integration Checklist', Logical_Expression__c='1 AND 2',
                                                        Match_Criteria__c='All Match', Object_Name__c='Opportunity', Target_Value__c='Get Hunter Details');
        Database.SaveResult rDriver; // = Database.insert(ruleDriver);
        Rule_Definition_Driver_Mapping__c rDD; //= new Rule_Definition_Driver_Mapping__c( Rule_Id__c=rDef.getId(), 
                                                           // Rule_Driver_ID__c = rDriver.getId());
        Database.SaveResult rDefDriver; // = Database.insert(rDD);
		Account obj = new Account();
        ApexPages.StandardController sc = new Apexpages.StandardController(obj);
        RuleConfiguratorController ruleConfigCtrl = new RuleConfiguratorController();
        PageReference pageRef = Page.RuleConfigurator;
        Test.setCurrentPage(pageRef);
        //pageRef.getParameters().put('Id','');
        //ruleConfigCtrl.saveData();
        //ruleConfigCtrl.validateRules();
        ruleConfigCtrl.addRows();
        List<Rule_Definition_Driver_Mapping__c> ruleDefList = [SELECT Id FROM Rule_Definition_Driver_Mapping__c WHERE CreatedDate = TODAY];
        System.assertEquals(0, ruleDefList.size(), 'Rule Definition Driver Mapping list is empty');
        ruleConfigCtrl.deleteRow();
        ruleConfigCtrl.initializeDefaultRows(2);

    }
    
    @isTest
    static void configController2() {
        Rule_Definition__c rule = new Rule_Definition__c(Rule_Name__c='StageName Rule', Sequence__c = 1, Subject_Field__c = 'StageName',
                                                            Target_Object__c='Integration_Checklist__c',Rule_Condition__c='Equals',Value_Field__c='Value');
        Database.SaveResult rDef;
        
        Rule_Driver__c ruleDriver = new Rule_Driver__c();
        

        ApexPages.StandardController sc = new Apexpages.StandardController(ruleDriver);
        RuleConfiguratorController ruleConfigCtrl = new RuleConfiguratorController(sc);
        PageReference pageRef = Page.RuleConfigurator;
        Test.setCurrentPage(pageRef);
        pageRef.getParameters().put('Id', ruleDriver.Id);
        ruleConfigCtrl.saveData();
        List<Rule_Definition_Driver_Mapping__c> ruleDefList = [SELECT Id FROM Rule_Definition_Driver_Mapping__c WHERE CreatedDate = TODAY];
        System.assertEquals(0, ruleDefList.size(), 'Rule Definition Driver Mapping list is empty');
        ruleConfigCtrl.validateRules();
        ruleConfigCtrl.addRows();
        ruleConfigCtrl.deleteRow();
        ruleConfigCtrl.initializeDefaultRows(2);

    }
    
    @isTest
    public static void initiateRelatedObjectDetailsTest(){
        Rule_Definition__c rule = new Rule_Definition__c(Rule_Name__c='StageName Rule', Sequence__c = 1, Subject_Field__c = 'StageName',
                                                            Target_Object__c='Integration_Checklist__c',Rule_Condition__c='Equals',Value_Field__c='Value');
        Database.SaveResult rDef = Database.insert(rule);
        
        Rule_Driver__c ruleDriver = new Rule_Driver__c(Configuring_For__c='Integration Checklist', Logical_Expression__c='1 AND 2',
                                                        Match_Criteria__c='All Match', Object_Name__c='Opportunity', Target_Value__c='Get Hunter Details');
        Database.SaveResult rDriver = Database.insert(ruleDriver);
        Rule_Definition_Driver_Mapping__c rDD = new Rule_Definition_Driver_Mapping__c( Rule_Id__c=rDef.getId(), 
                                                            Rule_Driver_ID__c = rDriver.getId());
        Database.SaveResult rDefDriver = Database.insert(rDD);
        
        RuleConfiguratorController reuleControll = new RuleConfiguratorController();
        reuleControll.ruleDriverObj = ruleDriver;
        reuleControll.isEditMode = false;
        RuleConfiguratorController.isInitialized = true;
        reuleControll.definationLst = new List<Rule_Definition__c>();
        List<Rule_Definition__c> ruleDefinitionList = [SELECT Id FROM Rule_Definition__c WHERE CreatedDate = TODAY];
        System.assertEquals(1, ruleDefinitionList.size(), 'Rule Definition list must not be empty');
        
        Test.startTest();
        reuleControll.initiateRelatedObjectDetails();
        Test.stopTest();
    }
}