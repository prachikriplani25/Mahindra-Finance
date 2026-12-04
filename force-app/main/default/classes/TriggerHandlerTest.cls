/*******************************************************************************************
* @name         TriggerHandlerTest 
* @description  This is test class of TriggerHandler
*******************************************************************************************/
@IsTest
public class TriggerHandlerTest {
    public static String LOAN_RECORD_TYPE_LABEL = GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_LABEL;

	@IsTest
    public static void setMaxLoopCountTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        TriggerHandler.LoopCount loopCount = new TriggerHandler.LoopCount();
        loopCount.setMax(20);
        loopCount.increment();
        loopCount.exceeded();
        loopCount.getMax();
        System.AssertEquals(loopCount.getCount(), 1);
    }
    
    @IsTest
    public static void clearMaxLoopCountTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.setMaxLoopCount(20);
        triggerInstence.setMaxLoopCount(30);
        triggerInstence.addToLoopCount();
        triggerInstence.clearMaxLoopCount();
        System.Assert(!TriggerHandler.loopCountMap.keySet().isEmpty());
    }
    
    @IsTest
    public static void bypassTest()
    {
        Test.startTest();
        TriggerHandler.bypass('Test Class');
        System.Assert(TriggerHandler.isBypassed('Test Class'));
        TriggerHandler.clearBypass('Test Class');
        TriggerHandler.clearAllBypasses();
        Test.stopTest();
    }
    
    @IsTest
    public static void getBusinessUnitDataTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.businessUnitDataList = [SELECT Id, Apex_Class__c, BU_Logic_Fields__c, BU_Logic_Values__c, Business_Unit_Name__c,Object__c
                                        FROM Business_Unit_Data__mdt Where Business_Unit_Name__c = :LOAN_RECORD_TYPE_LABEL LIMIT 1];
        TriggerHandler.businessUnitDataMap = new Map<String,List<Business_Unit_Data__mdt>>();
        TriggerHandler.businessUnitDataMap.put(triggerInstence.businessUnitDataList[0].Object__c,triggerInstence.businessUnitDataList);
        triggerInstence.serviceClassMap=new Map<String,String>();
        triggerInstence.oldBusinessRecordMap=new Map<String,Map<Id,sObject>>();
        triggerInstence.newBusinessRecordMap=new Map<String,Map<Id,sObject>>();
        triggerInstence.businessMap=new Map<String,List<sObject>>();
        Test.startTest();
        triggerInstence.beforeInsert();
        triggerInstence.beforeUpdate();
        triggerInstence.beforeDelete();
        triggerInstence.afterDelete();
        triggerInstence.afterInsert();
        triggerInstence.afterUpdate();
        triggerInstence.afterUndelete();
        triggerInstence.handleDefaultType();
        List<Business_Unit_Data__mdt> resultDataList = triggerInstence.getBusinessUnitData();
        List<Business_Unit_Data__mdt> resultList = triggerInstence.getBusinessUnitNewList(triggerInstence.businessUnitDataList[0].Business_Unit_Name__c);
        Map<Id,sObject> resultNew = triggerInstence.getBusinessUnitNewMap(triggerInstence.businessUnitDataList[0].Business_Unit_Name__c);
        Map<Id,sObject> resultOld = triggerInstence.getBusinessUnitOldMap(triggerInstence.businessUnitDataList[0].Business_Unit_Name__c);
        String resultClass = triggerInstence.getServiceClassName(triggerInstence.businessUnitDataList[0].Business_Unit_Name__c);
        Set<String> resultNames = triggerInstence.getBusinessUnitNames();
        System.Assert(resultList.isEmpty());
        System.Assert(resultNew.keySet().isEmpty());
        System.Assert(resultOld.keySet().isEmpty());
        System.Assert(!resultDataList.isEmpty());
        System.Assert(String.isNotBlank(resultClass));
        System.Assert(!resultNames.isEmpty());
        Test.stopTest();
        
    }
    
    @IsTest
    public static void getBusinessUnitWithoutDataTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.businessUnitDataList = new List<Business_Unit_Data__mdt>();
        TriggerHandler.businessUnitDataMap = new Map<String,List<Business_Unit_Data__mdt>>();
        triggerInstence.serviceClassMap=new Map<String,String>();
        triggerInstence.oldBusinessRecordMap=new Map<String,Map<Id,sObject>>();
        triggerInstence.newBusinessRecordMap=new Map<String,Map<Id,sObject>>();
        triggerInstence.businessMap=new Map<String,List<sObject>>();
        Test.startTest();
        List<Business_Unit_Data__mdt> resultDataList = triggerInstence.getBusinessUnitData();
        List<Business_Unit_Data__mdt> resultList = triggerInstence.getBusinessUnitNewList('test');
        Map<Id,sObject> resultNew = triggerInstence.getBusinessUnitNewMap('test');
        Map<Id,sObject> resultOld = triggerInstence.getBusinessUnitOldMap('test');
        //String resultClass = triggerInstence.getServiceClassName('test');
        System.Assert(resultList.isEmpty());
        System.Assert(resultNew.keySet().isEmpty());
        System.Assert(resultOld.keySet().isEmpty());
        System.Assert(resultDataList.isEmpty());
        //System.Assert(String.isNotBlank(resultClass));
        Test.stopTest();
        
    }
    
    @IsTest
    public static void getServiceClassNameNegetiveTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.serviceClassMap=new Map<String,String>();
        Test.startTest();
        try {
            String resultClass = triggerInstence.getServiceClassName('test');
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Business Unit not found.'), 'message=' + e.getMessage());
        }
        Test.stopTest();
    }
    
    
    @IsTest
    public static void getRecordTypeNameTest()
    {
        Id recordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByName().get(LOAN_RECORD_TYPE_LABEL).getRecordTypeId();
        Test.startTest();
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.objectName = 'Opportunity';
        String developerName = triggerInstence.getRecordTypeName('RecordType.DeveloperName', recordTypeId);
        String name = triggerInstence.getRecordTypeName('RecordType.Name', recordTypeId);
        String other = triggerInstence.getRecordTypeName('Test', recordTypeId);
        Test.stopTest();
        System.Assert(String.isBlank(other));
        System.Assert(String.isNotBlank(developerName));
        System.Assert(String.isNotBlank(name));
    }
    
    @IsTest
    public static void triggerValidationtest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.serviceClassMap=new Map<String,String>();
        Test.startTest();
        try {
            triggerInstence.run('Opportunity', '');
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('Trigger handler called outside of Trigger execution'), 'message=' + e.getMessage());
        }
        Test.stopTest();
    }
    
    
    @IsTest
    public static void populateBusinessUnitMapsWithouDataTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.serviceClassMap=new Map<String,String>();
        triggerInstence.businessUnitDataList = new List<Business_Unit_Data__mdt>();
        Test.startTest();
        try {
            triggerInstence.populateBusinessUnitMaps();
        } catch (Exception e) {
            String message = e.getMessage();
            System.assert(e.getMessage().contains('No business units present.'), 'message=' + e.getMessage());
        }
        Test.stopTest();
    }
    
    @IsTest
    public static void populateBusinessUnitMapsWithDataTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        triggerInstence.serviceClassMap=new Map<String,String>();
        triggerInstence.businessUnitDataList = [SELECT Id, Apex_Class__c, BU_Logic_Fields__c, BU_Logic_Values__c, Business_Unit_Name__c,Object__c
                                        FROM Business_Unit_Data__mdt Where Business_Unit_Name__c = 'Auto Loan' LIMIT 1];
        Test.startTest();
            triggerInstence.populateBusinessUnitMaps();
        Test.stopTest();
        System.Assert(triggerInstence.getBusinessUnitOldMap('Auto Loan').Keyset().Size() == 0);
    }
    
    
    @IsTest
    public static void fetchBusinessUnitDataTest()
    {
        TriggerHandler triggerInstence = new TriggerHandler();
        TriggerHandler.businessUnitDataMap = new Map<String,List<Business_Unit_Data__mdt>>();
        Test.startTest();
            triggerInstence.fetchBusinessUnitData();
        Test.stopTest();
        System.Assert(triggerInstence.businessUnitDataList != null);
    }
}