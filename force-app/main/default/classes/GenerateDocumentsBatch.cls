/**
 * @description       : Batch class will pick the record and trigger the Combined Document Generation.
 * @author            : Kavithanbabu
 * @group             : 
 * @last modified on  : 02-12-2025
 * @last modified by  : Kavithanbabu
**/
public with sharing class GenerateDocumentsBatch implements Database.Batchable<sObject>, Database.AllowsCallouts, Database.Stateful {
    
    public static Boolean useUniqueId = TRUE;
    private String nextBatchContext;
    private String batchConditionFlag;
    
    // Stateful variables to track progress
    private string documentName = '';
    private string actionName;
    
    /*
    List<String> BATCH_SEQUENCE = new List<String>{
        GlobalConstants.ACTION_GENERATE_DOCUMENTS,
        GlobalConstants.ACTION_INITIATE_ESTAMP,
        GlobalConstants.ACTION_INITIATE_ESIGN
    };
documentName = Combined Document - Vernacular'
*/
    // Define the sequence of actions
    private  List<String> batchSequence;
    
    public GenerateDocumentsBatch(String documentName, String actionName) {
        this.actionName = actionName;
        this.documentName = documentName;
    }
    
    /**
     * @description Start method
     * @author Kavithanbabu | 02-12-2025 
     * @param bc 
     * @return Database.QueryLocator 
     **/
    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, Application_Id__c, Primary_Applicant__r.Consent_Language_Preference__c,( '+DocumentService.generateDocumentChecklistQuery().replace('Document_Checklist__c', 'Document_Checklists__r')+'  where document_name__c =:documentName AND Active__c = true ) FROM Opportunity ';
        App_Constants__mdt generateDocBatchFilter = App_Constants__mdt.getInstance('Generate_Document_Batch_Filter');
        if(generateDocBatchFilter != null){
            query += generateDocBatchFilter.Value__c != null ? generateDocBatchFilter.Value__c : generateDocBatchFilter.Value_Long__c;
        }
        return Database.getQueryLocator(query);
    }

    /**
     * @description Execute method
     * @author Kavithanbabu | 02-12-2025
     * @param bc 
     * @param scope 
     **/
    public void execute(Database.BatchableContext bc, List<Opportunity> scope){ 
        try{
            // Set batch condition flag based on context
            //batchConditionFlag = getBatchConditionFlag(nextBatchContext);
            
            /*if(String.isBlank(batchConditionFlag)){
                System.debug('Invalid batch context: ' + nextBatchContext);
                return;
            }*/
            
            for(Opportunity opp : scope){
                try{
  					if(!opp.Document_Checklists__r.isEmpty()){
                        GenerateDocumentQueueable queuableIns = new GenerateDocumentQueueable(opp.Id, actionName, opp.Document_Checklists__r[0]); 
                        //GlobalConstants.skipFOSNotification = true;
                        queuableIns.execute(null);
                    }
                } catch(Exception innerEx){
                    Log.error(innerEx, Log.SeverityType.High);
                }
            }
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        } finally{
            Log.saveLogs();
        }
    }

    /**
     * @description Finish method with exit condition
     * @author Kavithanbabu | 02-12-2025
     * @param bc 
     **/
    public void finish(Database.BatchableContext bc){
       /* try{
            // Get next action in sequence
            //String nextAction = getNextBatchAction(nextBatchContext);
            
            // Check if there's a next action (exit condition)
            if(String.isNotBlank(nextAction)){
                System.debug('Starting next batch with context: ' + nextAction);
                
                // Get batch size from custom metadata
                App_Constants__mdt batchSizeMdt = App_Constants__mdt.getInstance('Generate_Document_Batch_Size');
                Integer batchSize = (batchSizeMdt?.Value__c != null) ? Integer.valueOf(batchSizeMdt.Value__c) : 1;
                
                Database.executeBatch(new GenerateDocumentsBatch(nextAction, documentName,batchSequence), batchSize);
            } else {
                System.debug('All sequential batches completed successfully!');
            }
        } catch(Exception ex){
            System.debug('Error in finish method: ' + ex.getMessage());
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
        }*/
    }
    
    /**
     * @description Get batch condition flag based on context
     * @author Kavithanbabu | 02-12-2025
     * @param context 
     * @return String 
     **/
    /*private String getBatchConditionFlag(String context){
        switch on context {
            when 'generatedocuments' {
                return 'Document_Generation_Status__c';
            }
            when 'initiateestamp' {
                return 'eStamp_Status__c';
            }
            when 'initiateesign' {
                return 'eSign_Status__c';
            }
            when else {
                return null;
            }
        }
    }*/
    
    /**
     * @description Get next batch action in sequence
     * @author Kavithanbabu | 02-12-2025
     * @param currentAction 
     * @return String - Next action or null if this is the last one
     **/
    /*private String getNextBatchAction(String currentAction){
        Integer currentIndex = batchSequence.indexOf(currentAction);
        
        // If current action not found or is the last one, return null (exit condition)
        if(currentIndex == -1 || currentIndex >= batchSequence.size() - 1){
            return null;
        }
        
        // Return next action in sequence
        return batchSequence[currentIndex + 1];
    }*/
}