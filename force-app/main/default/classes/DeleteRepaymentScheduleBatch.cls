/**
 * @description       : This class is used to delete the repayment schdeule records
 * @author            : Krishna Chandra Talluri
 * @group             : 
 * @last modified on  : 28-02-2025
 * @last modified by  : Krishna Chandra Talluri
 **/
public class DeleteRepaymentScheduleBatch  implements Database.Batchable<SObject>{
    public Database.QueryLocator start(Database.BatchableContext context){
        // Query all Repayment Schdeule records which are not active
        String query = 'SELECT Id FROM Repayment_Schedule__c  WHERE Is_Active__c  =false';
        return Database.getQueryLocator(query);
    }
    public void execute(Database.BatchableContext context, List<SObject> scope) {
        delete scope; 
    }
    public void finish(Database.BatchableContext bc) {
        system.debug('Batch execution is completed');
    }
}