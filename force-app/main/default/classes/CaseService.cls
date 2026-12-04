/**
** @author        Krishna Chandra Talluri
** @date          29/11/2023
** @description   This class is used by case related methods
** Test class : CaseServiceTest
**
*/
public without sharing class CaseService {
     /**
    * @description This method return list of Cases 
    * @param applicationId case applicantion Id
    * @param recTypeId case record type Id
    * @param caseStatusSet set of case status
    * @param caseType case type
    * @return List of Cases
    */
    public static List<case> getApplicationRelatedCase(String applicationId, String recTypeId, Set<String> caseStatusSet,String caseType ){
        return [SELECT Id, Is_Resubmitted__c, Status, Loan_Application__c, OwnerId FROM Case WHERE Loan_Application__c =:applicationId and Type =:caseType and RecordTypeId =:recTypeId and Status NOT IN :caseStatusSet with SYSTEM_MODE order by createddate desc];
    }
    
    /**
    * @description This method return latest case related to Loan Application
    * @param applicationId case applicantion Id
    * @param recTypeId case record type Id
    * @param caseStatusSet set of case status
    * @param caseType case type
    * @return Case
    */
    public static Case getApplicationRelatedLatestCase(String applicationId, String recTypeId, Set<String> caseStatusSet,String caseType ){
        Case caseRecord;
        List<Case> caselist =  [SELECT Id, Is_Resubmitted__c, Status, Loan_Application__c,Loan_Application__r.Regional_TVR_User__r.Name, OwnerId,
                                Loan_Application__r.Regional_TVR_User__r.Email,Loan_Application__r.Regional_TVR_User__c, Loan_Application__r.CPC_TVR_Task_Status__c, 
                                Owner.Profile.Name 
                                FROM Case WHERE Loan_Application__c =:applicationId and Type =:caseType 
                                and RecordTypeId =:recTypeId and Status NOT IN :caseStatusSet 
                                with SYSTEM_MODE
                                Order By CreatedDate DESC LIMIT 1];
        if(caselist!=null && !caselist.isEmpty()){
            caseRecord = caselist[0];
        }
        return caseRecord;
    }
    
     /**
    * @description This method is used to get case instance
    * @param opp old opp instance
    * @param newOpp new opp instance
    * @param recTypeId case record type Id
    * @return Case
    */
    public static Case getCaseRec(Opportunity opp, Opportunity newOpp, String recTypeId){
        Case caseRec = new Case();
        caseRec.Loan_Application__c =opp.Id;
        caseRec.Subject = opp.Application_Id__c+' - TVR';
        caseRec.Status ='In Queue';
        caseRec.Type ='TVR';
        if(newOpp.Is_PreDO_Resubmitted__c && newOpp.CPC_TVR_Task_Status__c =='Send Back'){
            caseRec.Is_Resubmitted__c =true; 
        }
        if(recTypeId != NULL){
            caseRec.RecordTypeId =recTypeId;
        } 
        return caseRec;
    }
     /**
    * @description This method return case record
    * @param opp case related applicantion record
    * @param docCheckList related Document checklist record
    * @param recTypeId case record type Id
    * @return List of Cases
    */
    public static Case getEntryCaseRec(Opportunity opp,Document_Checklist__c docCheckList, String recTypeId){
        Case newCase = new Case();
        newCase.Subject =opp.Application_Id__c+' - SPDC Checker Activity';
        newCase.Status ='In Queue';
        newCase.Loan_Application__c =opp.Id;
        newCase.Type ='SPDC Checker Activity';
        newCase.RecordTypeId =recTypeId;
        if(docCheckList.SPDC_Entry_Checker_Status__c ==GlobalConstants.SEND_BACK_ACTION){
            newCase.Is_Resubmitted__c =true;
        }
        else{
            newCase.Is_Resubmitted__c =false;
        }
        return newCase;
    }
    
     /**
    * @description Get the Case Owner
    * @param oppId Opportunity Id
    * @param caseType 
    * @return Owner
    */
    public static User getLatestCaseOwner(Id oppId, String caseType){
         List<Case> caseList = [SELECT TYPEOF Owner
                                       WHEN User THEN Name, SAP_Id__c 
                                       END
                                       FROM Case 
                                       WHERE Loan_Application__c =: oppId AND 
                                             Type =: caseType WITH SYSTEM_MODE
                                       ORDER BY CaseNumber desc limit 1]; 
        if(!caseList.isEmpty()){
            Case caseInstance = caseList[0];
            if(caseInstance.Owner instanceof User){
                return (User)caseInstance.Owner;
            }
        } 
        return null;
    }

    /**
    * @description This method return list of Cases 
    * @param applicationId Loan Application Id
    * @param stageName Loan Application Stage
    * @param currentOppty Current Loan Application record
    * @return List of Cases
    */
    public static List<Case> getApplicationRelatedCaseStageWise(String applicationId, String stageName,Opportunity currentOppty){
        // DateTime cpcEntryTimeStamp;
         List<Case> caseList = new List<Case>();
         Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
         if(stageName == GlobalConstants.POST_SANCTION_STAGE){
            //Reducing seconds from Entry DateTime field because there is upto 2 seconds of difference between CPC Cases createdate and Entry TimeStamp 
            DateTime exactEntryDateTime = (currentOppty.CPC1_Entry_TimeStamp__c).addSeconds(-60);
            caseList = [SELECT Id, Is_Resubmitted__c, Type,Status, Loan_Application__c, OwnerId, Idle_Time_Spent_In_Mins__c, Total_Time_Spent_In_Mins__c, Actual_Time_Spent_In_Mins__c,In_Progress_Date__c,ClosedDate,Queuing_TAT_in_Business_Hours__c,Processing_TAT_in_Business_Hours__c FROM Case WHERE Loan_Application__c =:applicationId AND Loan_Application_Stage__c =: stageName AND createddate >=: exactEntryDateTime AND RecordTypeId =:caseRecordTypeId with SYSTEM_MODE];
         	System.debug('SVK caseList : '+caseList);
         }else if(stageName == 'Pre-DO'){
            //Reducing seconds from Entry DateTime field because there is upto 2 seconds of difference between CPC Cases createdate and Entry TimeStamp 
            DateTime exactEntryDateTime = (currentOppty.CPC2_Entry_TimeStamp__c).addSeconds(-60);
            caseList = [SELECT Id, Is_Resubmitted__c, Type,Status, Loan_Application__c, OwnerId, Idle_Time_Spent_In_Mins__c, Total_Time_Spent_In_Mins__c, Actual_Time_Spent_In_Mins__c, In_Progress_Date__c,ClosedDate,Queuing_TAT_in_Business_Hours__c,Processing_TAT_in_Business_Hours__c FROM Case WHERE Loan_Application__c =:applicationId AND Loan_Application_Stage__c =: stageName AND createddate >=: exactEntryDateTime AND RecordTypeId =:caseRecordTypeId with SYSTEM_MODE];
         }
         return caseList;
         
     }
}