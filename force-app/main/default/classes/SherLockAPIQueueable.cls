/*******************************************************************************************
* @Name         SherLockAPIQueueable
* @author       Khushboo Agrawal
* @description  This class used as handler for the Sherlock API
*******************************************************************************************/
public without sharing class SherLockAPIQueueable implements System.Queueable,Database.AllowsCallouts  {
    
    public final String SHERLOCKS_API_ERROR  ='Sherlock Issue API Error';
    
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
    public SherLockAPIQueueable(Id opportunityId,Integer count){
        this.opportunityId = opportunityId;
        this.count = count;
    }
    
    /**
* @description 
* @param qtx 
**/
    public void execute(QueueableContext qtx) {
        String apiName ;
        try{
            Opportunity oppRec =getOpportunityInfo();
            //OneApp Loan Application and Sherlocks API will be handled here 
            System.debug(' oppRec.RecordType.Name ' +oppRec.RecordType.Name);
            System.debug(' oppRec.Sherlock_Integration_Status__c ' +oppRec.Sherlock_Integration_Status__c);
            System.debug(' oppRec.Application_Number__c ' +oppRec.Application_Number__c);
            if(oppRec.RecordType.Name =='OneApp'){ 
                if(oppRec.Sherlock_Integration_Status__c ==SHERLOCKS_API_ERROR && oppRec.Application_Number__c !=null){
                    System.debug(LoggingLevel.INFO,'@@ Call SherLock API');
                    apiName = SHERLOCKS_API_ERROR;
                    this.endSequenceFlag = true;
                    SherlockAPIHandler sherlockInstance =new SherlockAPIHandler(oppRec.Id);
                    sherlockInstance.sherlockAPI();
                    Opportunity opp =getOpportunityInfo();
                    if(opp.Sherlock_Integration_Status__c  == SHERLOCKS_API_ERROR || String.isBlank(opp.Sherlock_Integration_Status__c )){
                        throw new GenericException('Sherlocks API Failed, please check integration checklist for more details');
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
    * @return Opportunity 
    **/
    private Opportunity getOpportunityInfo(){
        // We will query everytime.
       	opp = [SELECT Id,DO_Issuance_Date__c,Disbursement_Type__c,Retry_Count__c,Application_Number__c,LMS_Integration_Status__c,TA_Adjustment_Enquiry_ID__c,RecordType.Name, Sherlock_Integration_Status__c,Type,Contract_Type__c  from Opportunity where Id =: opportunityId WITH SYSTEM_MODE];
        return opp;
    }
}