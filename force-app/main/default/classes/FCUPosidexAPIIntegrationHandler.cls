/**
** @author        Apoorva
** @date          10/02/2025
** @description   This class is for sending risk alert notification to Posidex
** Modification Log:
** Test class : FCUPosidexAPIIntegrationHandler
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Apoorva           	10/02/2025      Initial Version
** Pratik Patil         10/02/2025      MT-18350
**
*/
public with sharing class FCUPosidexAPIIntegrationHandler extends IntegrationHandler{
    
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstanceToDefer;
    /**
* @description Passing details of risk alert flag to Posidex
* @param currentLoanApplicationId
* @return void
* 
*/
    public static Set<String> sendPosidexFlag(Id currentLoanApplicationId) {
        Boolean isFailureResponseCode = FALSE;
        Set<String> mergeUCICFailedApplicants = new Set<String>();
        Set<Id> applicantIds = new Set<Id>();
        Map<Id,String> clusterIdsPerApplicant = new Map<Id,String>();
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        
        List<Applicant__c> relatedProbableMatchApplicants = [SELECT Id, Name, Posidex_Request_Id__c,Risk_Alert__c, BE_Selected_UCIC__c, CIF_Number__c,Contract_number__c,Entity_Name__c,Entity_Type__c,Posidex_Entity_Code__c,//Added By Pratik Patil for MT-18350 
                                                             Hexadecimal_Request_Id__c, Applicant_Id__c,BE_Remarks__c, CPC_Remarks__c,
                                                             Posidex_Customer_Unique_Id__c 
                                                             FROM Applicant__c 
                                                             WHERE Loan__c =: currentLoanApplicationId AND 
                                                             Risk_Alert__c  = true 
                                                             
                                                             WITH SYSTEM_MODE];  
        for(Applicant__c testApplicant : relatedProbableMatchApplicants){
            applicantIds.add(testApplicant.Id);
        }
        
        for(Applicant__c testApplicant : relatedProbableMatchApplicants){  
            
            IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.FCU_POSIDEX_API);
            
            Uuid uuId = new Uuid();  
            
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),
                                                                                         Is_Latest__c = true,
                                                                                         Loan__c = currentLoanApplicationId) ;
            
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
            
            FCUPosidexAPIIntegrationHandler.RequestBodyWrapper requestBody = new FCUPosidexAPIIntegrationHandler.RequestBodyWrapper();
            requestBody.ModuleCode = App_Constants__mdt.getInstance('ModuleCode').Value__c;
            requestBody.Status = 'F';
            requestBody.RequestId = testApplicant.Posidex_Request_Id__c;
            requestBody.Ucic = testApplicant.CIF_Number__c;
            //Added By Pratik Patil for MT-18350 STart
            requestBody.ContractNumber = testApplicant.Contract_number__c;
            requestBody.EntityName = testApplicant.Entity_Name__c;
            requestBody.EntityType = testApplicant.Entity_Type__c;
            requestBody.EntityCode = testApplicant.Posidex_Entity_Code__c;
            requestBody.UserID = Userinfo.getUserId(); 
            //Added By Pratik Patil for MT-18350 End
            
            
            utilityInstance.requestInstance.request = JSON.serialize(requestBody);  
            IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();
            system.debug('response:::'+response);
            if(response.statusCode == 200){  
                Map<String,Object> responseStringMap = (Map<String,Object>)JSON.deserializeUntyped(response.response);
            }else{  
                mergeUCICFailedApplicants.add(testApplicant.Name);
                testApplicant.Risk_Alert__c = false;
            }
            integrationChecklists.add(response.checklistRecord);  
            
        }    
        if(!relatedProbableMatchApplicants.isEmpty()){
            update as system relatedProbableMatchApplicants;
            upsert as system integrationChecklists;  
            
        }  
        return mergeUCICFailedApplicants;
    }
    
    /** 
* 
* @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
* @param  recordList pass a list of objects
* @return : List<sObject>
*/
    public List<Object> generateRequest(List<Object> recordList){
        return NULL;
    }
    
    /** 
* 
* @description : This is wrapper class which is consolidating all the params need to pass to API
*/
    public class RequestBodyWrapper{
        
        
        String RequestId;
        String ModuleCode;
        String Status;
        String Ucic; 
        //Added By Pratik Patil for MT-18350 STart
        String ContractNumber;
        String EntityType;
        String EntityCode;
        String EntityName; 
        String UserID; 
        //Added By Pratik Patil for MT-18350 End
    }
    
}