/**
** @author        Mukund Mundada
** @date          21/02/2024
** @description   This class is used as handler for QC Validations framework
** Modification Log:
** Test class : QCValidationFrameworkHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Mukund Mundada        21/02/2024      UDBTEY-2236      Initial Version
**
*/
public with sharing class QCValidationFrameworkHandler {
    private static ValidationFrameworkService.PopulateDetailsForQC_CPC populateDetail;
    private static List<CPC_QC_Validation_Object_Configuration__mdt> validationObjtConfigurationMetadata = ValidationFrameworkService.validationObjtConfigurationMetadata;
    
    /*******************************************************************************************************
* @description To validate the fields of the objects
* @param  opprtunityIds
* @param  actionName
* @param  stage
* @param  subStage
* @return ValidationFrameworkService.PopulateDetailsForQC_CPC
*/
    public static ValidationFrameworkService.PopulateDetailsForQC_CPC validateSendBackFeilds(List<Id> opprtunityIds,String actionName,String stage,String subStage){
        populateDetail = new ValidationFrameworkService.PopulateDetailsForQC_CPC();                                                      
        List<String> result= new List<String>();
        Map<Id,List<String>> opprtErrorMessageMap = new Map<Id,List<String>>();
        Set<Id> validSendBackOpprtIds = new Set<Id>();
        
        populateDetail.stageName = stage;
        populateDetail.subStageName = subStage;

        List<Opportunity> opptyList = [SELECT RecordType.DeveloperName FROM Opportunity
                                       WHERE Id IN :opprtunityIds WITH SYSTEM_MODE LIMIT 1];
        if(!opptyList.isEmpty()){
            populateDetail.businessUnit = opptyList[0].RecordType.DeveloperName;
        }
        
        // to populate details                                                       
        populateDetail= ValidationFrameworkService.populateDetails(populateDetail);
        
        String stageSubStageKey = populateDetail.stageName+'-'+populateDetail.subStageName;
        Map<String,List<CPC_Validation_Framework__mdt>> sectionconfigurationMap = populateDetail.stageSubstageObjtconfigurationMap.get(stageSubStageKey);
        for(String configKey : sectionconfigurationMap.keySet()){
            if(populateDetail.objectConfigurationMap.containsKey(configKey)){
                String objectName = configKey.split('-')[0];
                // to get the relationship field details
                CPC_QC_Validation_Object_Configuration__mdt objtValiMtd = populateDetail.objectConfigurationMap.get(configKey);
            
                String key =objectName+'-'+populateDetail.stageName+'-'+populateDetail.subStageName;
                List<SObject> sobjList = ValidationFrameworkService.getSObjectRecords(objtValiMtd,objectName,opprtunityIds,populateDetail.objectFeildsMap.get(key));
                if(sobjList!=null && !sobjList.isEmpty()){
                    for(SObject sobj :sobjList){
                        
                        Id opportunityId = ValidationFrameworkService.getOpportunityId(objtValiMtd, sobj);
                        result= new List<String>();
                       
                        for(CPC_Validation_Framework__mdt validMetada : sectionconfigurationMap.get(key)){
                           
                            if(String.isNotBlank(validMetada.Filter_Condition__c)){
                                Boolean evalResult = DynamicExpressionEvaluator.formatExpressionAndEvaluate(validMetada.Filter_Condition__c,sobj);
                                if(!evalResult){
                                    continue;
                                }
                            }
                            String fieldValue = (String)sobj.get(validMetada.Multi_Picklist_Field_Api_Name__c);
                            String errorMessage = objtValiMtd.Object_Label_Name__c;
                            String displayFieldValue = objtValiMtd.Field_To_Display_In_Error_Message__c !=null ? 
                                (String)sobj.get(objtValiMtd.Field_To_Display_In_Error_Message__c) : null;
                            if(String.isNotBlank(displayFieldValue)){
                                errorMessage+=' - '+ displayFieldValue;
                            }
                            errorMessage +=' : '+validMetada.Section_Name__c ;
                            populateDetail.objectWiseExternalIdValues.put((String)sobj.get('Id'),(String)sobj.get(objtValiMtd.External_Id_Field__c));
                            if(fieldValue !=null && fieldValue.split(';').size() > 0)
                            {
                                List<String> picklistValues = fieldValue.split(';');
                                //Setting Object and Section wise Fields Map to Send Back to FOS
                                Map<String,Map<String, List<String>>> objectSectionWiseMap = new Map<String,Map<String, List<String>>>();
                                
                                // to fetch the opportunity wise related object section details
                                if(populateDetail.fieldsToSendBack.containsKey(opportunityId)){
                                    objectSectionWiseMap = populateDetail.fieldsToSendBack.get(opportunityId);
                                }
                                Map<String, List<String>> sectionLevelMap = new Map<String, List<String>>();
                                String objectKey = objectName+'-'+(String)sobj.get('Id');
                                // to fetch the object and record specific details
                                if(objectSectionWiseMap.containsKey(objectKey)){
                                    sectionLevelMap = objectSectionWiseMap.get(objectKey);
                                }
                                List<String> fieldList = new List<String>();
                                String sectionKey =  validMetada.Section_Name__c;
                                // to fetch the section field details
                                if(sectionLevelMap.containsKey(sectionKey)){
                                    fieldList = sectionLevelMap.get(sectionKey);
                                }
                                fieldList.addAll(picklistValues);
                                String qcremarks = (String)sobj.get(validMetada.Comment_Field_API_Name__c);
                                if(String.isNotBlank(qcremarks)){
                                    fieldList.add(qcremarks);
                                }
                                // adding section wise fields
                                sectionLevelMap.put(sectionKey,fieldList);
                                // adding object and record wise section details
                                objectSectionWiseMap.put(objectKey,sectionLevelMap);
                                // adding opportunity specfic object and section details
                                populateDetail.fieldsToSendBack.put(opportunityId,objectSectionWiseMap);
                                
                                if(actionName.equalsIgnoreCase(GlobalConstants.PROCEED_ACTION) && !(picklistValues.size() == 1 && picklistValues[0] == GlobalConstants.AGREED_WITH_CPC)){
                                    if(picklistValues.size() > 1 && picklistValues.contains(GlobalConstants.AGREED_WITH_CPC)){
                                        String tempErrMessage = errorMessage;
                                        tempErrMessage +=' : '+ Label.QC_MSG_SendBack_Selected_With_Other_Error;
                                        result.add(tempErrMessage);
                                    }
                                    errorMessage +=' : '+ Label.QC_MSG_Proceed_Error;
                                    result.add(errorMessage);
                                }
                                if(actionName.equalsIgnoreCase(GlobalConstants.SEND_BACK_ACTION) && 
                                   (picklistValues.size() > 1 || !(picklistValues.size() == 1 && picklistValues[0] == GlobalConstants.AGREED_WITH_CPC))){
                                       validSendBackOpprtIds.add(opportunityId);
                                       if(picklistValues.size() > 1 && picklistValues.contains(GlobalConstants.AGREED_WITH_CPC)){
                                           String tempErrMessage = errorMessage;
                                           tempErrMessage +=' : '+ Label.QC_MSG_SendBack_Selected_With_Other_Error;
                                           result.add(tempErrMessage);
                                       }
                                       if(String.isEmpty((String)sobj.get(validMetada.Comment_Field_API_Name__c))){
                                           errorMessage +=' : '+ Label.QC_MSG_SendBack_Comment_Field_Required;
                                           result.add(errorMessage);
                                       }
                                   }
                            }else{
                                errorMessage+=' : ' + Label.QC_MSG_SendBack_NoOption_Selected_Err;
                                result.add(errorMessage);
                            }
                        }
                        
                        if(opprtErrorMessageMap.containsKey(opportunityId)){
                            opprtErrorMessageMap.get(opportunityId).addAll(result);
                        }else{
                            opprtErrorMessageMap.put(opportunityId,result);
                        } 
                    }
                }
            }
        }
        
        if(actionName.equalsIgnoreCase(GlobalConstants.SEND_BACK_ACTION)){
            for(Id opprtId : opprtunityIds){
                if(opprtErrorMessageMap.containsKey(opprtId) && !validSendBackOpprtIds.contains(opprtId)){
                    opprtErrorMessageMap.get(opprtId).add(Label.QC_MSG_SendBack_No_Fields_Marked_Error);
                }else if(!validSendBackOpprtIds.contains(opprtId)){
                    opprtErrorMessageMap.put(opprtId,new List<String>{Label.QC_MSG_SendBack_No_Fields_Marked_Error});
                }
            }
        }  
        populateDetail.opprtErrorMessageMap = opprtErrorMessageMap;
        return populateDetail;
    }
    
    
    /** 
* 
    /** 
* @description To initiate proceed/sendback for QC
* @param inputVariables
* @return List<OutputVariables>
*/
    @InvocableMethod(label='Proceed/Sendback for QC' 
                     description='To initiate proceed/sendback for QC' category='Opportunity')
    public static List<ValidationFrameworkService.OutputVariables> intitiateAction(List<ValidationFrameworkService.InputVariables> inputVariables) {

        return ValidationFrameworkService.initiateAction(inputVariables);
    }
    
}