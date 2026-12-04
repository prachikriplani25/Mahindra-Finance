/**
 * @description       : This is a queueable class which will call Validate TVR API.
 * @author            : Nikhil kulkarni
 * @group             : 
 * @last modified on  : 06-02-2025
 * @last modified by  : Nikhil kulkarni
**/
public without sharing class ValidateTVRAPIController {
    /**
    * @description Execute method
    * @author Nikhil kulkarni | 06-02-2024
    * @param qtx 
    **/
     @InvocableMethod(label='TVR API Controller' description='Call invokeValidateTVRAPIQueuable API' category='API Callout')
    public static void callValidateTVRAPI(List<Opportunity> opp) {
        //Call TVR API Async
        System.enqueueJob(new InvokeValidateTVRAPIQueuable(opp[0]), 0); 
	}
}