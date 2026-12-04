/**
* @author Salesforce.com Foundation
* @date 31/05/2024
* @testclass FOSNotificationRetryHandlerTest
* @description Class written retry Failed FOS Notification and refrences in Retry FOS notification Flow.
**/
public without sharing class RetryIntegrationHandler{
	
     /**
    * @description invoked from Retry FOS notification Flow.
    * @param inputvariable 
    */ 
    @InvocableMethod(label='Retry Integration scheduler' 
                    description='To retry the failed Integration' 
                    category='Integration')
    public static void SchedulenotifyFOS(list<InputVariables> inputvariable){
        
        InputVariables inputVar = new InputVariables();
        try{
            inputVar = inputvariable[0];
            
            
           List<Integration_Checklist__c> intChklst = [SELECT Id,Status__c,Name,Master_Name__c,Retry_Count__c,Stop_Retry__c,CreatedDate,
                                                        Http_Status_Code__c,End_Point__c,Request__c,Response__c ,Loan__c,Integration_Master__r.Encryption_Setting__c,
                                                        Integration_Master__r.Apex_Class_Name__c, Approval__c,Integration_Master__r.Encryption_Required__c 
                                                        FROM Integration_Checklist__c
                                                        where Status__c = 'Failed'
                                                      	and Id = :inputVar.recordId WITH SYSTEM_MODE];
            
           
            		
                    if(intChklst[0] != null){
                        
                        Retry_Integration_Setting__mdt retryMetadata = Retry_Integration_Setting__mdt.getInstance(intChklst[0].Master_Name__c.replace(' ','_'));
                       	if(intChklst[0].Retry_Count__c <= retryMetadata.Max_retries__c ){
                            IntegrationHandlerInterface intHandler = (IntegrationHandlerInterface)Type.forname(intChklst[0].Integration_Master__r.Apex_Class_Name__c).newInstance();
                            IntegrationUtility.ResponseWrapper response = intHandler.retry(intChklst[0]);
                           	if(response != NULL && (response.statusCode == 200 || response.statusCode == 202))
                            {
                                intChklst[0].Stop_Retry__c = true;
                            }
                            else{
                                intChklst[0].Retry_Count__c = intChklst[0].Retry_Count__c + 1;
                                if(intChklst[0].Retry_Count__c >= retryMetadata.Max_retries__c){
                                     intChklst[0].Stop_Retry__c = true;
                                }
                       	 	}
                        }
                        else{
                                intChklst[0].Stop_Retry__c = true;
                        }
                        update as system  intChklst;
                    }
            
        }
        catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
           // throw new AuraHandledException(ex.getMessage());
        }
        finally{
            log.saveLogs();
        }
        
    }
    
    /**
    * @description wrapper class for SchedulenotifyFOS
    */
    public class InputVariables{
        @InvocableVariable
        public string recordId;
    }
}