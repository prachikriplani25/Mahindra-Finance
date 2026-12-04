/**
 * @description       : Schedulable Batch class to execute PushPDDApiIntegrationHandler daily
 * @author            : Abinash Moharana
 * @last modified on  : 06-10-2026
 * @last modified by  : Abinash Moharana
**/
public with sharing class PushPDDAPIBatchScheduler implements Database.Batchable<sObject>, System.Schedulable, Database.AllowsCallouts {

    /**
    * @description start method of batchable interface
    * @author Abinash Moharana | 06-10-2026 
    * @param bc 
    * @return Database.QueryLocator
    **/
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Fetch comma-separated configurations from App_Constants__mdt
        String excludedRecTypes = App_Constants__mdt.getInstance('Excluded_Rec_Types_PDD_API')?.Value__c;
        String excludedContractTypes = App_Constants__mdt.getInstance('Excluded_Contract_Types_PDD_API')?.Value__c;

        Set<String> setExcludedRecTypes = new Set<String>();
        if (String.isNotBlank(excludedRecTypes)) {
            for (String recType : excludedRecTypes.split(',')) {
                setExcludedRecTypes.add(recType.trim());
            }
        } 

        Set<String> setExcludedContracts = new Set<String>();
        if (String.isNotBlank(excludedContractTypes)) {
            for (String contractType : excludedContractTypes.split(',')) {
                setExcludedContracts.add(contractType.trim());
            }
        }

        Set<String> pddIntegrationStatuses = new Set<String>{
            null, 
            GlobalConstants.PUSH_PDD_API_ERROR, 
            GlobalConstants.PUSH_PDD_API_NOT_STARTED
        };

        // Assign static constants to local variables to guarantee safe dynamic SOQL binding
        String lmsSuccessStatus = GlobalConstants.LMS_CREATE_INSTRUMENT_API_SUCCESSFUL;
        String doIssuedStage = GlobalConstants.DO_ISSUED_SUB_STAGE;

        // Build base query string with specified criteria using bind variables
        String query = 'SELECT Id \n' +
                       'FROM Opportunity \n' +
                       'WHERE RecordType.DeveloperName NOT IN :setExcludedRecTypes \n' +
                       'AND Contract_Type__c NOT IN :setExcludedContracts \n' +
                       'AND LMS_Integration_Status__c = :lmsSuccessStatus \n' +
                       'AND Sub_Stage__c = :doIssuedStage \n' +
                       'AND Push_PDD_Integration_Status__c IN :pddIntegrationStatuses';

        return Database.getQueryLocator(query);
    }

    /**
    * @description execute method of batchable interface
    * @author Abinash Moharana | 06-10-2026 
    * @param bc 
    * @param scope 
    **/
    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Opportunity> opps = (List<Opportunity>)scope;
        List<Opportunity> oppsToUpdate = new List<Opportunity>();

        for (Opportunity loan : opps) {
            try {
                PushPDDApiIntegrationHandler apiHandler = new PushPDDApiIntegrationHandler(loan.Id);
                IntegrationUtility.ResponseWrapper response = apiHandler.initiatePDDDetailsCallout();
                
                // Construct Opportunity record for DML update based on successful callout
                Opportunity objOppUpdate = new Opportunity(Id = loan.Id);
                objOppUpdate.Push_PDD_Integration_Status__c = GlobalConstants.PUSH_PDD_API_SUCCESSFUL;
                objOppUpdate.Retry_Count__c = 0;
                objOppUpdate.Retry_LMS_Integration__c = false;
                
                oppsToUpdate.add(objOppUpdate);
                
            } catch (Exception e) {
                Log.error('Error processing Opportunity Id: ' + loan.Id + ' Error: ' + e.getMessage(), Log.SeverityType.HIGH);
            }
        }

        if (!oppsToUpdate.isEmpty()) {
            update as system oppsToUpdate;
        }
    }

    /**
    * @description finish method of batchable interface
    * @author Abinash Moharana | 06-10-2026 
    * @param bc 
    **/
    public void finish(Database.BatchableContext bc) {
        
    }

    /**
    * @description execute method of schedulable interface
    * @author Abinash Moharana | 06-10-2026 
    * @param sc 
    **/
    public void execute(SchedulableContext sc) {
        Boolean isPDDEnabled = false;
        try {
            isPDDEnabled = Boolean.valueOf(App_Constants__mdt.getInstance('Enable_Push_PDD_API')?.Value__c);
        } catch (Exception e) {
            Log.error('Failed to parse Enable_Push_PDD_API metadata. Error: ' + e.getMessage(), Log.SeverityType.HIGH);
        }

        if (isPDDEnabled) {
            // CRITICAL: Batch size set to 1 to prevent "Uncommitted Work Pending" exception from mixed DML/Callouts
            Database.executeBatch(this, 1); 
        } else {
            System.debug(LoggingLevel.INFO, 'Push PDD API is disabled. Batch aborted.');
        }
    }
}