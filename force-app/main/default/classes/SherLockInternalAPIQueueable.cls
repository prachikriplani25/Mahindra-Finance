/*******************************************************************************************
* @Name         SherLockInternalAPIQueueable
* @author       Kavithanbabu
* @description  This class used as handler for the Sherlock Issue API
*******************************************************************************************/
/* MODIFICATION LOG
* Version          Developer            Date             Story                  Description
*-------------------------------------------------------------------------------------------
*  1.0            Nikhil Kulkarni         23/04/2023      MT-7672         Initial Creation                                                      
*******************************************************************************************/
public without sharing class SherLockInternalAPIQueueable implements System.Queueable,Database.AllowsCallouts  {
	
    public final String SHERLOCKS_INTERNAL_API  ='Sherlock Internal API';
    public final String SHERLOCKS_INTERNAL_API_SUCCESS  ='Sherlock Internal API Success';
    public final String SHERLOCKS_INTERNAL_API_ERROR  ='Sherlock Internal API Error';
    public final String SHERLOCKS_API_ERROR  ='Sherlock API Error';
    public final String SHERLOCKS_ISSUE_API  ='Sherock Issue API';
    public final String SHERLOCKS_ISSUE_API_SUCCESS  ='Sherlock Issue API Success';
    public final String SHERLOCKS_ISSUE_API_ERROR  ='Sherlock Issue API Error';
    
     Id opportunityId;
    Integer count ;
    Opportunity opp; // Stores the Opportunity instance
    Boolean endSequenceFlag = false ;
     /**
    * @description constructor
    * @author Nikhil | 21-03-2025
    * @param opportunityId 
    * @param count 
    **/
    public SherLockInternalAPIQueueable(Id opportunityId,Integer count){
        this.opportunityId = opportunityId;
        this.count = count;
    }
    
    /**
    * @description 
    * @author Rohit Goel | 08-11-2023 
    * @param qtx 
    **/
    public void execute(QueueableContext qtx) {
        String apiName ;
         try{
         Opportunity oppRec =getOpportunityInfo();
            //OneApp Loan Application and Sherlocks API will be handled here 
            if(oppRec.RecordType.Name =='OneApp'){
                 if(oppRec.Sherlock_Integration_Status__c ==SHERLOCKS_INTERNAL_API_ERROR && oppRec.Application_Number__c !=null){
                        System.debug(LoggingLevel.INFO,'@@ Call SherLock Internal API');
                        apiName = SHERLOCKS_INTERNAL_API;
                        this.endSequenceFlag = true;
                        FCUSherlocksAPIInternalHandler sherlockInternal =new FCUSherlocksAPIInternalHandler(oppRec.Id);
                        sherlockInternal.sherlocksInternalAPI();
                        Opportunity opp =getOpportunityInfo();
                        if(opp.Sherlock_Integration_Status__c  == SHERLOCKS_INTERNAL_API_ERROR || String.isBlank(opp.Sherlock_Integration_Status__c )){
                            throw new GenericException('Sherlocks Internal API Failed, please check integration checklist for more details');
                        }
                    } 
                    else if(oppRec.Sherlock_Integration_Status__c ==SHERLOCKS_ISSUE_API_ERROR && oppRec.Application_Number__c !=null){
                        System.debug(LoggingLevel.INFO,'@@ Call SherLock Issue API');
                        apiName = SHERLOCKS_ISSUE_API;
                        this.endSequenceFlag = true;
                        FCUSherlockAPIIssueHandler sherlockIssue =new FCUSherlockAPIIssueHandler(oppRec.Id);
                        sherlockIssue.sherlockIssueAPI();
                        Opportunity opp = getOpportunityInfo();
                        if(opp.Sherlock_Integration_Status__c  == SHERLOCKS_ISSUE_API_ERROR || String.isBlank(opp.Sherlock_Integration_Status__c )){
                            throw new GenericException('Sherlocks Issue API Failed, please check integration checklist for more details');
                        }
                    }
                 }
           }catch(Exception Ex){
             Log.error(ex, Log.SeverityType.High);
         }finally{
            Log.saveLogs();
        }
    }
    
    /**
    * @description Querying Opportunity
    * @author Nikhl | 21-03-2025
    * @return Opportunity 
    **/
    private Opportunity getOpportunityInfo(){
        // We will query everytime.
       	opp = [SELECT Id,DO_Issuance_Date__c,Disbursement_Type__c,Retry_Count__c,Application_Number__c,LMS_Integration_Status__c,TA_Adjustment_Enquiry_ID__c,RecordType.Name, Sherlock_Integration_Status__c,Type,Contract_Type__c  from Opportunity where Id =: opportunityId WITH SYSTEM_MODE];
        return opp;
    }
}