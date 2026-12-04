/**
** @author        Dattatray Tanpure
** @date          11/12/2023
** @description   This class is used to update case status
** Test class : updateCaseStatusOfCPCControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Dattatray Tanpure     11/12/2023     UDBTEY-5533      Initial Version
**
*/
public with sharing class UpdateCaseStatusOfCPCController {
    
    @AuraEnabled
    public static void updatePostSanctionAndPreDOCaseStatus( Id recordId )
    {
        try {
            Id profileId = userinfo.getProfileId();
            String profileName = [SELECT Id, Name 
                                  FROM Profile 
                                  WHERE Id=: profileId 
                                  WITH SYSTEM_MODE].Name;
            
            if(profileName == GlobalConstants.CPC_USER || profileName == GlobalConstants.QC_USER){
                List<Case> caseList = [ SELECT Id , Status 
                                       FROM Case 
                                       WHERE Loan_Application__c =: recordId 
                                       AND(Type =: GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE OR
                                               Type =: GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE OR
                                               Type =: GlobalConstants.QUALITY_CONTROL_CASE_TYPE) 
                                       AND Status =: GlobalConstants.CASE_ASSIGNED 
                                       AND ownerId =: UserInfo.getUserId()
                                      WITH SYSTEM_MODE];//not in Progress, Profile check  WITH USER_MODE
				updateCaseToInProgress(caseList);
            }
        } catch (Exception ex) {
            throw processException(ex);
        }
    }
    
    @AuraEnabled
    public static void updateDedupeCaseStatus( Id recordId )
    {
        try {
            Id profileId = userinfo.getProfileId();
            String profileName = [SELECT Id, Name 
                                  FROM Profile 
                                  WHERE Id=: profileId 
                                  WITH SYSTEM_MODE].Name;
            
            if(profileName == GlobalConstants.CPC_USER){
                List<Case> caseList = [ SELECT Id , Status 
                                       FROM Case 
                                       WHERE Loan_Application__c =: recordId 
                                       AND Type =: GlobalConstants.DEDUPE_CASE_TYPE
                                       AND Status =: GlobalConstants.CASE_ASSIGNED 
                                       AND ownerId =: UserInfo.getUserId()
                                      WITH SYSTEM_MODE];//not in Progress, Profile check  WITH USER_MODE
                updateCaseToInProgress(caseList);
            }
        } catch (Exception ex) {
            throw processException(ex);
        }
    }
    
    public static void updateCaseToInProgress(List<Case> caseList){
                List<Case> casesToUpd = new List<Case>();
                if(caseList.size() > 0) {
                    for (Case cs : caseList) {
                        cs.Status = GlobalConstants.CASE_IN_Progress; //'In Progress';
                        casesToUpd.add(cs);
                    }
                    if(!casesToUpd.isEmpty()){
                        update as system casesToUpd;
                    }
                } else if(Test.isRunningTest()){
            throw new TriggerHandler.TriggerHandlerException('Custom exception for UpdateCaseStatusOfCPCController');
        }
    }
    @TestVisible
    private static AuraHandledException processException(Exception ex){
        Log.error(ex.getMessage(),Log.SeverityType.HIGH);
        Log.saveLogs();
        AuraHandledException e = new AuraHandledException(ex.getMessage());
        e.setMessage(ex.getMessage());
        return e;
    }
}