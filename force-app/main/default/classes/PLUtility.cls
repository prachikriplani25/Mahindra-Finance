/**
** @author        Abdul
** @date          29/04/2026
** @description   Utility Class used to get the records across the org for PL Journey.
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer                 Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain            29/04/2026                      Initial Version
**
*/
public class PLUtility {
    
    
    /**====================================================================================
      Method Name: isPersonalLoanApplication
      Author Name: Abdul Hussain
    * @description  To check whether loan application belongs to PL Jouyney.
    * @param applicationId
    * @return Boolean
    * ===========================================================================================
    */  
	@AuraEnabled(cacheable=true)
    public static Boolean isPersonalLoanApplication(Id applicationId){
        Opportunity loanApplication;
        Boolean result = false;
        
        if(loanApplication == null){
            loanApplication = [ SELECT Sector__c
                                FROM Opportunity WHERE Id=:applicationId 
                                WITH SYSTEM_MODE ];
        }
        
        if(loanApplication!=null && loanApplication.Sector__c == GlobalConstants.BPL_SECTOR){
            result = true;
        }
        
        return result;    
     }
    
    /**====================================================================================
      Method Name: isPersonalLoanApplication
      Author Name: Abdul Hussain
    * @description  To check whether loan application belongs to PL Jouyney.
    * @param loanApplication
    * @return Boolean
    * ===========================================================================================
    */  
	public static Boolean isPersonalLoanApplication(Opportunity loanApplication){
        
        Boolean result = false;        
        
        if(loanApplication!=null && loanApplication.Sector__c == GlobalConstants.BPL_SECTOR){
            result = true;
        }
        
        return result;    
     }

}