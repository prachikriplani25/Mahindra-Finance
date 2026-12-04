/**
** @description   SN-12738 - Helper to identify SALPL Web loans and pick the notification master.
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Bayineni Krishna        01/12/2026      SN-12738       Initial Version
*/
public without sharing class SALPLWebUtility {

    public static final String SALPL_WEB_VALUE = 'SALPL_Web';
    @TestVisible
    private static Map<Id, Boolean> salplWebLoanCache = new Map<Id, Boolean>();

    /**
    * @description Returns true if the loan is a SALPL Web loan
    * @param loanId Opportunity Id
    * @return Boolean
    */
    public static Boolean isSalplWebLoan(Id loanId){
        if(loanId == null){
            return false;
        }
        if(!salplWebLoanCache.containsKey(loanId)){
            List<Opportunity> loans = [SELECT Id, PL_Product_Type__c, Contract_Type__c
                                       FROM Opportunity
                                       WHERE Id = :loanId
                                       WITH SYSTEM_MODE
                                       LIMIT 1];
            salplWebLoanCache.put(loanId, !loans.isEmpty() && isSalplWebLoan(loans[0]));
        }
        return salplWebLoanCache.get(loanId);
    }

    /**
    * @description Returns true if the loan record (with PL_Product_Type__c and Contract_Type__c queried) is SALPL Web
    * @param loan Opportunity
    * @return Boolean
    */
    public static Boolean isSalplWebLoan(Opportunity loan){
        return loan != null && (loan.PL_Product_Type__c == SALPL_WEB_VALUE || loan.Contract_Type__c == SALPL_WEB_VALUE);
    }

    /**
    * @description Underwriter notification master for the loan
    * @param loanId Opportunity Id
    * @return String Integration Master name
    */
    public static String getUnderwriterNotificationMaster(Id loanId){
        return isSalplWebLoan(loanId) ? GlobalConstants.SALPL_WEB_NOTIFICATION_MASTER : GlobalConstants.FOSNotificationMaster;
    }

    /**
    * @description FCU notification master for the loan
    * @param loanId Opportunity Id
    * @return String Integration Master name
    */
    public static String getFCUNotificationMaster(Id loanId){
        return isSalplWebLoan(loanId) ? GlobalConstants.SALPL_WEB_FCU_NOTIFICATION_MASTER : GlobalConstants.FCU_NOTIFICATION_FOR_PV;
    }
}