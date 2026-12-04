/**
** @author        Sayalee Kulkarni
** @date          24/07/2023
** @description   This class is used for updating Posidex Task
** Test class : PosidexTaskUpdateRestHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      24/07/2023     UDBTEY-1889      Initial VersionO
** Abdul Hussain         22/08/2023     UDBTEY-2378      updated the logic as per the story
**
*/
public Without Sharing class PosidexTaskUpdateRestHandler implements IIntegrationCallback {
    
    /*******************************************************************************************************
    * @description Returns Integration_Checklist__c
    * @param  RestRequest
    * @param  RestResponse
    * @param  Integration_Checklist__c
    * @return Integration_Checklist__c
    */
    public Integration_Checklist__c  execute(RestRequest request,
                                             RestResponse response, 
                                             Integration_Checklist__c callbackChecklist){
        
        String action;
        String requestBody;
        String apiResponseMessage;
        List<Task> posidexTask = new List<Task>();
        List<String> taskStatusPicklistValues = new List<String>();
        
        if(request != NULL){
            requestBody = request.requestBody.toString(); 
            action = Utility.getAction(request.requestURI);
        }
        if(!String.isBlank(action) && action == GlobalConstants.POSIDEX_TASK_UPDATE){
            Map<String, Object> posidexTaskCreationMap = (Map<String, Object>)JSON.deserializeUntyped(requestBody);       
            
            String posidexTaskRequestId = posidexTaskCreationMap.containsKey('posidexRequestId') ? 
                (String) posidexTaskCreationMap.get('posidexRequestId') : NULL;

            Boolean isNewUCIC = posidexTaskCreationMap.containsKey('isNewUCIC') ? 
            (Boolean) posidexTaskCreationMap.get('isNewUCIC') : NULL;

            String cpcSelectedUCIC = posidexTaskCreationMap.containsKey('cpcSelectedUCIC') ? 
            (String) posidexTaskCreationMap.get('cpcSelectedUCIC') : NULL;
      
            if(!String.isBlank(posidexTaskRequestId) && !String.isBlank(cpcSelectedUCIC)
                && isNewUCIC!=null){       

                   Applicant__c applicantRecord;
                   List<Applicant__c> applicantList = [SELECT Id,Posidex_Match_Status__c,
                                                              BE_Selected_UCIC__c,
                                                                 (SELECT Id, Status FROM Tasks 
                                                                  WHERE Status!=:GlobalConstants.COMPLETED AND 
                                                                        Type ='Posidex Probable Match Review'
                                                                  ORDER BY CreatedDate DESC
                                                                  LIMIT 1) 
                                                       From Applicant__c 
                                                       WHERE Posidex_Request_Id__c =: posidexTaskRequestId 
                                                       WITH SYSTEM_MODE];

                   if(applicantList !=null && applicantList.size() > 0 ){
                        posidexTask = applicantList[0].Tasks;
                        if(posidexTask != null && posidexTask.size() > 0){

                            updateApplicantPosidexMatchStatus(applicantList[0],isNewUCIC,cpcSelectedUCIC);

                            posidexTask[0].Status = GlobalConstants.COMPLETED;
                            update AS SYSTEM posidexTask;
                            apiResponseMessage =GlobalConstants.POSIDEX_TASK_UPDATE_SUCCESSFULLY;
                            
                            //Crafting Custom API Response with Status  
                            CustomAPIResponse.RequestInfo reqInfo = new CustomAPIResponse.RequestInfo();
                            
                            reqInfo.action = GlobalConstants.POSIDEX_TASK_UPDATE;
                            reqInfo.posidexRequestId = posidexTaskRequestId;
                            reqInfo.cpcSelectedUCIC = cpcSelectedUCIC;
                            reqInfo.isNewUCIC = isNewUCIC;
                            
                            Map<String, String> posidexTaskMap = new Map<String, String>();    
                            posidexTaskMap.put('Status',posidexTask[0].Status);
                            posidexTaskMap.put('posidexRequestId',posidexTaskRequestId);
                            
                            CustomAPIResponse posidexTaskCustomResponse = new CustomAPIResponse(GlobalConstants.SUCCESS, new CustomAPIResponse.Data(reqInfo,
                                                                                                                                                    apiResponseMessage,
                                                                                                                                                    posidexTaskMap, true));
                            response.responseBody  = Blob.valueof(posidexTaskCustomResponse.toString()); 
                            response.statusCode = 200;
                        }else{
                            throw new GenericException('ER0035', true); 
                        }
                   }else{
                     throw new GenericException('ER0035', true); 
                   }
            }else{
                throw new GenericException('ER0047', true);
            }
        }
        return callbackChecklist;   
    }

    /*******************************************************************************************************
    * @description To update Applicant PosidexMatch Status
    * @param  applicant
    * @param  isNewUCIC
    * @param  cpcSelectedUCIC
    */
    private static void updateApplicantPosidexMatchStatus(Applicant__c applicant,
                                                          Boolean isNewUCIC,
                                                          String cpcSelectedUCIC){
       String posidexMatchStatus;
       if(isNewUCIC){
        posidexMatchStatus = GlobalConstants.NEW_UCIC_CREATED;
       }else if(cpcSelectedUCIC == applicant.BE_Selected_UCIC__c){
        posidexMatchStatus = GlobalConstants.UCIC_ASSIGNED;
       }else if(cpcSelectedUCIC != applicant.BE_Selected_UCIC__c){
        posidexMatchStatus = GlobalConstants.UCIC_MODIFIED;
       }          
       applicant.Posidex_Match_Status__c = posidexMatchStatus;
       update as System applicant;
    }

}