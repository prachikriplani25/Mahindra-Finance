/**========================================================================================
* @author : IntegrationHandler
* @description : The class is an abstract which integrationhandler will extends  
* Created Date: [20/07/2023]
===========================================================================================*/
public abstract class IntegrationHandler implements IntegrationHandlerInterface{

    
    /** 
    * @description the method implementation, this list can be typecasted to any inner class list or sObject list
    * This will allow more flexibility to pass parameters from multiple object entities wherever applicable
    * @param  recordList pass a list of objects
    * @return : List<sObject>
    */
    public virtual List<sObject> generatePlatformEvents(List<Object> recordList){
        return null;
    } 
    
    /** 
    * @description : This interface method should be called before every auto & manual interface is initiated
    * This method is responsible for validating if the minimal required inputs for that interface are already added
    * @param  recordList
    * @return List<String>
    */
    public virtual List<String> validateInputData(List<Object> recordList){
        List<String> validationErrorList = new List<String>();
        validationErrorList.add('');
        return validationErrorList;
    }
    
    /**
    * @description : This interface method is called after interface status changes - regardless of success or failure. In case
    * the response is a success, callback service will update the related records with information from the response.
    * For failure - this is optional in case previous callback data has to be cleared
    * @param  checklistRecords
    * @param  responseFiles
    */
    public virtual void callbackService(List<Integration_Checklist__c> checklistRecords, List<ContentVersion> responseFiles){
    	System.debug(LoggingLevel.INFO,'Put debug to fix PMD Issue');// Since there is user defined constructor compiler wont provide default constructor.
    }
    
    /** 
    * @description : This interface method is called whenever an interface is marked completed. 
    * @param  checklistRecord
    * @param  responseFile
    */
    public virtual void beforeUpdateService(Integration_Checklist__c checklistRecord, ContentVersion responseFile){
    	System.debug(LoggingLevel.INFO,'Put debug to fix PMD Issue');// Since there is user defined constructor compiler wont provide default constructor.
    }
     /** 
    * @description : This interface method is called whenever an interface is marked completed. 
    * @param  checklistRecord
    * @return IntegrationUtility.ResponseWrapper
    */
    public virtual IntegrationUtility.ResponseWrapper retry(Integration_Checklist__c checklistRecord){
        return null;
    }
}