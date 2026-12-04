/**========================================================================================
* @author : ChequeDetailsScreenController
* @description Controller Class of Branch Ops Screen
* Created Date: [11/10/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  11/10/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
public with sharing class ChequeDetailsScreenController {
    
    /**
* @description getCheques
* @param  checkListId
* @return List<Cheque_Detail__c>
*/
    @auraenabled
    public static List<Repayment_Schedule__C> getInstallments(Id applicationId){
        List<Repayment_Schedule__c> installments = [Select Id, Date__c  From Repayment_Schedule__C 
                                                    Where Repayment_Detail__r.Loan_Application__c =:applicationId AND Is_Active__c =true WITH USER_MODE];
        return installments;
    }
    
    /**
* @description getCheques
* @param  checkListId
* @return List<Cheque_Detail__c>
*/
    @auraenabled
    public static List<Document_Checklist__c> getChildChecklists(Id checklistId){
        List<Document_Checklist__c> checklists = [Select Id, Cheque_Number__c,Cheque_Date__c, DMS_Identifier__c  From Document_Checklist__c 
                                                  Where Related_Document_Checklist__c =:checklistId WITH SYSTEM_MODE];
        return checklists;
    }
    
    /**
* @description updateCheques
* @param  cheques
*/
    @auraenabled
    public static void updatePDCCheques(List<Document_Checklist__c> cheques){
        try{
            Document_Master__c otherMaster = [Select Id From Document_Master__c Where Document_Name__c = 'Others' WITH SYSTEM_MODE Limit 1];
            for(Document_Checklist__c cheque : cheques){
                cheque.Document_Master__c = otherMaster.Id;
            }
            upsert as system cheques;
        }catch(Exception e){
            throw new AuraHandledException(e.getMessage());
        }
        
    }
    
    
}