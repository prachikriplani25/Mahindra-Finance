/**
 * @description       : This is a queueable class which will call all Validate TVR API.
 * @author            : Nikhil kulkarni
 * @group             : 
 * @last modified on  : 06-02-2025
 * @last modified by  : Nikhil kulkarni
**/
public Without sharing class InvokeValidateTVRAPIQueuable implements System.Queueable,Database.AllowsCallouts{
    opportunity opportunityRec;
    
    /**
    * @description Constructor method
    * @author Nikhil kulkarni | 06-02-2024
    * @param opportunityRecord 
    **/
    public InvokeValidateTVRAPIQueuable(opportunity opportunityRecord){
        this.opportunityRec = opportunityRecord;
    }
    
     /**
    * @description Execute method
    * @author Nikhil kulkarni | 06-02-2024
    * @param qtx 
    **/
	 public void execute(QueueableContext qtx) {
         
         try{
             // Call Validate TVR API.
              IntegrationUtility.ResponseWrapper responseWrap = ValidateTVRAPIIntegraHandler.callTVRAPI(opportunityRec);
              if(responseWrap != null && responseWrap.response != null && String.isNotBlank(responseWrap.response)){
                  //write Logic here
                  
              }
         }catch(Exception ex){Log.error(ex, Log.SeverityType.High);
             Log.saveLogs(); // to insert the logs
         }
     }
    
}