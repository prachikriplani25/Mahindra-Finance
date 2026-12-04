/**========================================================================================
* @author : BranchOpsPendingDocumentsController
* @description Controller Class for vf email template BranchOpsPendingDocuments
* Created Date: [10/26/2023]
* Created By: Bhavesh 
* 
* Date Modified                Modified By                  Description of the update
*  10/26/2023                  Bhavesh SHarma                 Created Test Class
===========================================================================================*/
public with sharing class BranchOpsPendingDocumentsController {

    /** @description Get opportunity id passed in from email template*/
    public static Id loanId { get; set; }
    /** @description Get opportunity LAN id passed in from email template*/
    public static String lanId { get; set; }
    /** @description Get opportunity application id passed in from email template*/
    public static String applicationId { get; set; }    
    /** @description Get opportunity BE Name passed in from email template*/
    public static String beName { get; set; } 
    /** @description Get opportunity BE Name passed in from email template*/
    public static Date  doDate{ get; set; }
	/** @description Get opportunity BE Name passed in from email template*/
    public static Date  completetionDate{ get; set; }
    /** @description Get opportunity BE Name passed in from email template*/
    public static String  branch{ get; set; }
    /** @description Get opportunity BE Name passed in from email template*/
    public static String  branchOpsPs{ get; set; }
    /** @description Get opportunity BE Name passed in from email template*/
    public static Boolean isPending{ get; set; }
    /**
    * @description Return a list of documents for the associated account
    * @return List<Approval__c> 
    */
    
    public BranchOpsPendingDocumentsController(){
        isPending = false;
    }
    public static List<Document_Checklist__c> getDocuments(){
        
        List<Document_Checklist__c> documents = [Select Id, Document_Name__c,Document__c,Category__c,Physical_Copy_Verification_Status__c, Physical_Copy_Verification_Date__c,Physical_Copy_Deferral_Date__c  From Document_Checklist__c
                Where Loan__c = :loanId And (( Document_Master__r.Physical_Copy_Required__c = 'Yes') OR (Is_Physical_Signed__c = true AND esign_Status__c != 'completed') )
                WITH USER_MODE];
        for(Document_Checklist__c document : documents){
            if(document.Physical_Copy_Verification_Status__c != 'Verified' && document.Physical_Copy_Verification_Status__c != 'Not applicable'){
                isPending = true;
                break;
            }
        }
        return documents;
    }
    
}