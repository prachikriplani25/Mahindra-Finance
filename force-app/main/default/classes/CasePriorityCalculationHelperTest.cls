/**
** @author        Abdul Hussain
** @date          04/12/2023
** @description   Test class for CasePriorityCalculationHelper
** Modification Log:
** Test class : CasePriorityCalculationHelperTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story                  Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         04/12/2023     UDBTEY-4773            Initial Version
** 
*/
@isTest
public class CasePriorityCalculationHelperTest {
    
    /*******************************************************************************************************
    * Method Name testData
    * Author Name Pragya Awasthi
    * @description This method is to create test data
    */
    @testSetup
    static void testData(){
        List<Opportunity> loanApplication = TestDataFactory.createLoanApplication(1);
        loanApplication[0].Application_Id__c ='LA2023120310001';
        loanApplication[0].Pre_Approved__c = true;
        insert loanApplication; 
        
    }
    
    /********************************************************
    * Method Name testpopulateCasePriority
    * @description To test the case priority functionality
	*/
    @isTest
    public static void testpopulateCasePriority(){
        Opportunity loanApplication = [SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            TestDataFactory.assignPermission();
                      
            CasePriorityCalculationHelper.cpcCasePriorityConfiguration  = (List<Case_Priority_Configuration__mdt>) JSON.deserialize('[{"attributes":{"type":"Case_Priority_Configuration__mdt","url":"/services/data/v59.0/sobjects/Case_Priority_Configuration__mdt/m0U9H000000K0n3UAC"},"DeveloperName":"Pre_Approved","Field_API_Name__c":"Pre_Approved__c","Field_DataType__c":"Boolean","Value__c":"true","Priority__c":3,"Id":"m0U9H000000K0n3UAC"}]'
                                                                                                                                   , List<Case_Priority_Configuration__mdt>.class);
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            caseRecordList.add(newCase);
            
            Case case2 = new Case();
            case2.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            case2.Status ='In Queue';
            case2.Loan_Application__c = loanApplication.Id;
            case2.Type ='SPDC Checker Activity';
            case2.RecordTypeId =caseRecordTypeId;
            caseRecordList.add(case2);
          
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.Priority!=null, 'Priority should not be blank'); 
        }    
    }
    
        /********************************************************
    * Method Name testpopulateCasePriority2
    * @description To test the case priority functionality without provding test custom metadata
	*/
    @isTest
    public static void testpopulateCasePriority2(){
        Opportunity loanApplication = [SELECT Id,Application_Id__c FROM Opportunity WHERE Application_Id__c = 'LA2023120310001'];
        
        System.runas(new User(id= UserInfo.getUserId())){
            Test.startTest();
            TestDataFactory.assignPermission();                                                                                                                                  
            String caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
          
            List<Case> caseRecordList = new List<Case>();
            
            Case newCase = new Case();
            newCase.Subject =loanApplication.Application_Id__c+' - SPDC Entry Checker';
            newCase.Status ='In Queue';
            newCase.Loan_Application__c = loanApplication.Id;
            newCase.Type ='SPDC Checker Activity';
            newCase.RecordTypeId =caseRecordTypeId;
            caseRecordList.add(newCase);
          
            Insert caseRecordList;
            
            Test.stopTest();
            Case caseRecord = [SELECT Id,Priority FROM Case WHERE Id=:caseRecordList[0].Id LIMIT 1];
           	Assert.isTrue(caseRecord.Priority!=null, 'Priority should not be blank'); 
        }    
    }
    
}