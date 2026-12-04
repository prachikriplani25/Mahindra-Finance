/**
 * @description       : Batch class will pick the record Which are eligible for Retriggering based on Disbursal Check API
 * @author            : Deepesh Bansal
 * @group             : 
 * @last modified on  : 26-02-2026 
 * @last modified by  : Deepesh Bansal
**/
public with sharing class LMSCallInvokeableBatch implements Database.Batchable<Id>, Database.AllowsCallouts, Database.Stateful {
    
    public Set<Id> applicationIdSet = new Set<Id>();

    /**
     * @description Constructor to get the set of ids assigned.
     * @author Deepesh Bansal | 26-02-2026 
     **/
    public LMSCallInvokeableBatch(Set<Id> applicationIdSet){
        this.applicationIdSet = applicationIdSet;
    }


    /**
     * @description Start method
     * @author Deepesh Bansal | 26-02-2026 
     * @param bc 
     * @return Iterable<Id>
     **/
    public Iterable<Id> start(Database.BatchableContext bc){
        return applicationIdSet;
    }

    /**
     * @description Execute method
     * @author Deepesh Bansal | 26-02-2026 
     * @param bc 
     * @param scope 
     **/
    public void execute(Database.BatchableContext bc, List<Id> scope){ 
        try{
            if(scope.size() > 1){
               throw new GenericException('This Batch only Tasks one record at a time.');
            } else{
                InvokeLMSRetryService.validateApplicationStatus(scope[0]);
            }
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        } finally{
            Log.saveLogs();
        }
    }

    /**
     * @description Finish method with exit condition
     * @author Deepesh Bansal | 26-02-2026 
     * @param bc 
     **/
    public void finish(Database.BatchableContext bc){
        
    }
}