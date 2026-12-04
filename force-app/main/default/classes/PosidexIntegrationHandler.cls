/**
** @author        Sayalee
** @date          25/10/2023
** @description   Passing details of Dedupe Match Result per Applicant, and updating MergeUCIC on Applicant which we are getting from response
** Test Class : DedupeScreenControllerTest
** Modification Log:
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee               25/10/2023      UDBTEY-3385      Initial Version
** 
*/ 
public with sharing class PosidexIntegrationHandler extends IntegrationHandler{
   
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstanceToDefer;
    /**
    * @description Passing details of Dedupe Match Result per Applicant, and updating MergeUCIC on Applicant which we are getting from response
    * @param currentLoanApplicationId
    * @return void
    * 
    */
        public static Map<Id,String> getMergedUCICFromPosidex(Id currentLoanApplicationId) {
       
        Boolean isFailureResponseCode = FALSE;
        Map<Id,String> mergeUCICFailedApplicants = new Map<Id,String>();
        Set<Id> applicantIds = new Set<Id>();
        Map<Id,String> clusterIdsPerApplicant = new Map<Id,String>();
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        List<ContentVersion> contentVersionList = new List<ContentVersion>();
        
        List<Applicant__c> relatedProbableMatchApplicants = [SELECT Id, Name, Posidex_Request_Id__c, BE_Selected_UCIC__c, CIF_Number__c, 
                                                             Hexadecimal_Request_Id__c, Applicant_Id__c,BE_Remarks__c, CPC_Remarks__c,
                                                             Posidex_Customer_Unique_Id__c 
                                                             FROM Applicant__c 
                                                             WHERE Loan__c =: currentLoanApplicationId AND 
                                                             Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH
                                                             AND (
                                                                (Loan__r.Is_PostSanction_Resubmitted__c = true AND ( Is_Dedupe_Rerun__c = true OR Is_Dedupe_SentBack__c = true OR CIF_Number__c = null )) OR 
                                                                (Loan__r.Is_PostSanction_Resubmitted__c = false ))
                                                             WITH SYSTEM_MODE];            
        for(Applicant__c testApplicant : relatedProbableMatchApplicants){
            applicantIds.add(testApplicant.Id);
        }
        List<Dedupe_Match_Result__c> matchRecordsList = [SELECT Id, Applicant__c, CIF_Cluster_ID__c, Entity_Code__c, Entity_type__c 
                                                         FROM Dedupe_Match_Result__c 
                                                         WHERE Applicant__c IN : applicantIds AND Is_Selected__c = TRUE AND Is_Active__c = TRUE 
                                                         WITH SYSTEM_MODE];
        for(Dedupe_Match_Result__c testDedupeRecord : matchRecordsList){
            
            if(clusterIdsPerApplicant.keySet().contains(testDedupeRecord.Applicant__c)){
                String clusterIdsString = clusterIdsPerApplicant.get(testDedupeRecord.Applicant__c);
                if(clusterIdsString != NULL && !clusterIdsString.contains(testDedupeRecord.CIF_Cluster_ID__c)){
                    clusterIdsString = clusterIdsString + ',' + testDedupeRecord.CIF_Cluster_ID__c;
                }
                clusterIdsPerApplicant.put(testDedupeRecord.Applicant__c,clusterIdsString);
            }else{
                String clusterIdsString = testDedupeRecord.CIF_Cluster_ID__c;
                clusterIdsPerApplicant.put(testDedupeRecord.Applicant__c, clusterIdsString);
            }
        }
       	
        for(Applicant__c testApplicant : relatedProbableMatchApplicants){
            
            IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.POSIDEX_API);
           
            Uuid uuId = new Uuid();  
            
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),
                                                                                         Is_Latest__c = true,
                                                                                         Loan__c = currentLoanApplicationId) ;
           
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
            
            PosidexIntegrationHandler.RequestBodyWrapper requestBody = new PosidexIntegrationHandler.RequestBodyWrapper();
            requestBody.CustUnqId = testApplicant.Posidex_Customer_Unique_Id__c;
        	requestBody.HexaDecimalNumber = testApplicant.Hexadecimal_Request_Id__c;
        	requestBody.RequestId = testApplicant.Posidex_Request_Id__c;
        	requestBody.SourceAuthenticationToken = GlobalConstants.SOURCE_AUTHENTICATION_TOKEN;
        	requestBody.SourceSystemName = GlobalConstants.SOURCE_SYSTEM_NAME;
            
            if(String.isBlank(testApplicant.BE_Selected_UCIC__c)){
                requestBody.Ucic = GlobalConstants.DEFAULT_UCIC; 
                requestBody.UcicComment = GlobalConstants.UCIC_COMMENT_NEW;
                requestBody.UcicType = GlobalConstants.UCIC_TYPE_NEW; 
            }else{
                requestBody.Ucic = clusterIdsPerApplicant.get(testApplicant.Id); 
                requestBody.UcicComment = GlobalConstants.UCIC_COMMENT_EXISTING;
                requestBody.UcicType = GlobalConstants.UCIC_TYPE_EXISTING; 
            }
        	requestBody.UniqueRefNumber = uuId.getValue();

            utilityInstance.requestInstance.request = JSON.serialize(requestBody);
            
            IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();
            
            if(response.statusCode == 200){
                Map<String,Object> responseStringMap = (Map<String,Object>)JSON.deserializeUntyped(response.response);
                
                if(responseStringMap != NULL && responseStringMap.keySet().contains('Ucic')){
                    testApplicant.CIF_Number__c = String.valueOf(responseStringMap.get('Ucic'));
                }else{
                    mergeUCICFailedApplicants.put(testApplicant.Id, testApplicant.Name);
                }  
            }else{
                mergeUCICFailedApplicants.put(testApplicant.Id, testApplicant.Name);
            }
            integrationChecklists.add(response.checklistRecord);
            for(ContentVersion version: response.versionList){
                version.FirstPublishLocationId = response.checklistRecord.id;
                contentVersionList.add(version);
            }
        }    
        if(!relatedProbableMatchApplicants.isEmpty()){
            update as system relatedProbableMatchApplicants;
            upsert as system integrationChecklists;
            insert as system contentVersionList;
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
        
        String CustUnqId;
        String HexaDecimalNumber;
        String RequestId;
        String SourceAuthenticationToken;
        String SourceSystemName;
        String Ucic; 
        String UcicComment;
        String UcicType; 
        String UniqueRefNumber;
        
    }
   
}