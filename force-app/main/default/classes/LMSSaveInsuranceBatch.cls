/**
 * @description       : This is a batch class for LMSSaveInsuranceHandler
 * @author            : Krishna Chandra
 * @group             : 
 * @last modified on  : 13-08-2025
 * @last modified by  : Krishna Chandra
**/
public with sharing class LMSSaveInsuranceBatch implements  Database.Batchable<sObject>,System.Schedulable,Database.AllowsCallouts{
    public Database.QueryLocator start(Database.BatchableContext bc) {

        LMS_Mappings__mdt cutOffDateConfiguration = LMS_Mappings__mdt.getInstance('PDD_Loan_Application_DO_Cut_Off_Date');
        Date cutOffDate = Date.valueOf(cutOffDateConfiguration.Value__c);

        // Build base query with specified criteria
        String query = 'SELECT Id, PDD_Integration_Status__c, Sector__c, Contract_Type__c, Sub_Stage__c, DO_Issuance_Date__c \n' +
                       'FROM Opportunity \n' +
                       'WHERE Contract_Type__c != \'New\' \n' +
            		   'AND (Sub_Stage__c =\'DO Issued\')  \n' +
                       'AND (Sector__c =\'BRE\' OR Sector__c =\'BFE\') \n' +
            		   'AND (LMS_Integration_Status__c =\'Create Instrument API successful\') \n' +
                       'AND (PDD_Integration_Status__c = null \n' +
                       'OR PDD_Integration_Status__c =\'Insurance API Error\' \n' +
                       'OR PDD_Integration_Status__c =\'Not Started\')';

        query += ' AND DO_Issuance_Date__c >= ' + String.valueOf(cutOffDate);
        
        return Database.getQueryLocator(query);
    }
    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Opportunity> opps = (List<Opportunity>)scope;
        for (Opportunity opp : opps) {
            try {
                LMSSaveInsuranceIntegrationHandler lms = new LMSSaveInsuranceIntegrationHandler(opp.Id);
                lms.saveInsuranceDetails();
            } catch (Exception e) {
                Log.error('Error processing Opportunity Id: ' + opp.Id + ' Error: ' + e.getMessage(),Log.SeverityType.HIGH);
            }
        }
    }
    public void finish(Database.BatchableContext bc) {
        
    }
    /**
    * @description execute method of schedulable interface
    * @author Krishna Chandra | 13-08-2025 
    * @param sc 
    **/
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this, 1);
    }
}