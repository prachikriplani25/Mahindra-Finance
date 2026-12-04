/**
** @author        Bhavesh Sharma
** @date          16/08/2023
** @description   This class is used as handler for CPC Validations framework
** Modification Log:
** Test class : CPCValidationFrameworkHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain        16/08/2023      UDBTEY-2236      Initial Version
**
*/
public with sharing class CPCValidationFrameworkHandler {
    
     private static ValidationFrameworkService.PopulateDetailsForQC_CPC populateDetail;
     private static Map<String,QCVariables> qcSendBackFieldConfigurationMap = new Map<String,QCVariables>();
    
     private static List<CPC_QC_Validation_Object_Configuration__mdt> validationObjtConfigurationMetadata = ValidationFrameworkService.validationObjtConfigurationMetadata;
    
    /*******************************************************************************************************
    * @description To validate the fields of the objects
    * @param  opprtunityIds
    * @param  actionName
    * @param  stage
    * @param  subStage
    * @return Map<Id,List<String>>
    */
    public static ValidationFrameworkService.PopulateDetailsForQC_CPC validateSendBackFeilds(List<Id> opprtunityIds,
                                                              String actionName,
                                                              String stage,
                                                              String subStage){
        qcSendBackFieldConfigurationMap = new Map<String,QCVariables>();
        populateDetail = new ValidationFrameworkService.PopulateDetailsForQC_CPC();                                                            
        List<String> result= new List<String>();
        Map<Id,List<String>> opprtErrorMessageMap = new Map<Id,List<String>>();
        Set<Id> validSendBackOpprtIds = new Set<Id>();
        
        Map<Id, Opportunity> opportunityMap = new Map<Id, Opportunity>([SELECT Id,StageName,Sub_Stage__c,QC_Status__c,QC_Required__c,
                                                                               RecordType.DeveloperName
                                                                        FROM Opportunity
                                                                        WHERE Id IN :opprtunityIds WITH SYSTEM_MODE]);
        populateDetail.stageName = stage;
        populateDetail.subStageName = subStage;
        if(!opportunityMap.isEmpty()){
            populateDetail.businessUnit = opportunityMap.get(opprtunityIds[0]).RecordType.DeveloperName;
        }
       
                 
        // to populate details                                                       
        populateDetail = ValidationFrameworkService.populateDetails(populateDetail);
        
        if(opportunityMap.get(opprtunityIds[0]).QC_Status__c=='QC Failed' && opportunityMap.get(opprtunityIds[0]).QC_Required__c){
            
            String stageSubStageQCAuditKey = populateDetail.stageName+'-'+GlobalConstants.STAGE_QC_AUDIT;
            Map<String,List<CPC_Validation_Framework__mdt>> qcObjectConfigurationMap = populateDetail.stageSubstageObjtconfigurationMap.get(stageSubStageQCAuditKey);

            qcSendBackFieldConfigurationMap = ValidationFrameworkService.validateQCSendBackFeilds(opprtunityIds,opportunityMap,qcObjectConfigurationMap,populateDetail.objectConfigurationMap,populateDetail.objectFeildsMap);
        }
        
        String stageSubStageKey = populateDetail.stageName+'-'+populateDetail.subStageName;
        Map<String,List<CPC_Validation_Framework__mdt>> sectionconfigurationMap = populateDetail.stageSubstageObjtconfigurationMap.get(stageSubStageKey);
        for(String configKey : sectionconfigurationMap.keySet()){
         if(sectionconfigurationMap.containsKey(configKey)){
            String objectName = configKey.split('-')[0];
            
            CPC_QC_Validation_Object_Configuration__mdt objtValiMtd = populateDetail.objectConfigurationMap.get(configKey);
            String key =objectName+'-'+populateDetail.stageName+'-'+populateDetail.subStageName;
            List<SObject> sobjList = ValidationFrameworkService.getSObjectRecords(objtValiMtd,objectName,opprtunityIds,populateDetail.objectFeildsMap.get(key));
      
            if(sobjList!=null && !sobjList.isEmpty()){
              for(SObject sobj :sobjList){
               Id opportunityId = ValidationFrameworkService.getOpportunityId(objtValiMtd, sobj);
               Opportunity opprtRecord = opportunityMap.get(opportunityId);
                  
                result= new List<String>();
                    for(CPC_Validation_Framework__mdt validMetada : sectionconfigurationMap.get(key)){

                        // call section level filter to skip the records which are not matching
                        if(String.isNotBlank(validMetada.Filter_Condition__c)){
                            Boolean evalResult = DynamicExpressionEvaluator.formatExpressionAndEvaluate(validMetada.Filter_Condition__c,sobj);
                            if(!evalResult){
                                continue;
                            }
                        }
                       
                        String qcKey =sobj.get('Id')+'-'+objectName+'-'+opprtRecord.StageName+'-'+GlobalConstants.STAGE_QC_AUDIT;
                        string sectionName=validMetada.Section_Name__c;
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
                           // fieldsToSendBack.get(key).get(validMetada.Section_Name__c ).addAll(picklistValues);
                            String cpcremarks = (String)sobj.get(validMetada.Comment_Field_API_Name__c);
                            if(String.isNotBlank(cpcremarks)){
                                fieldList.add(cpcremarks);
                            }
                            // adding section wise fields
                            sectionLevelMap.put(sectionKey,fieldList);
                            // adding object and record wise section details
                            objectSectionWiseMap.put(objectKey,sectionLevelMap);
                             // adding opportunity specfic object and section details
                            populateDetail.fieldsToSendBack.put(opportunityId,objectSectionWiseMap);

                            if(actionName.equalsIgnoreCase(GlobalConstants.PROCEED_ACTION) && !(picklistValues.size() == 1 && picklistValues[0] == GlobalConstants.NO_SEND_BACK)){
                                    if(picklistValues.size() > 1 && picklistValues.contains(GlobalConstants.NO_SEND_BACK)){
                                        String tempErrMessage = errorMessage;
                                        tempErrMessage +=' : '+ Label.CPC_MSG_SendBack_Selected_With_Other_Error;
                                        result.add(tempErrMessage);
                                    }
                                    if(sectionKey == GlobalConstants.ADDITIONAL_VALIDATION_SECTION_NAME && !Disable_Additional_Validations__c.getInstance().Disable_PostSanction_Additional_Validatn__c){
                                        errorMessage +=' : '+ 'There are Additional Validation Failures - '+(String)sobj.get(validMetada.Multi_Picklist_Field_Api_Name__c)+'. Please Send Back';
                                    }else{
                                        errorMessage +=' : '+ Label.CPC_MSG_Proceed_Error;
                                    }
                                   
                                    result.add(errorMessage);
                            }
                            if(actionName.equalsIgnoreCase(GlobalConstants.SEND_BACK_ACTION) && 
                                (picklistValues.size() > 1 || !(picklistValues.size() == 1 && picklistValues[0] == GlobalConstants.NO_SEND_BACK))){
                                    validSendBackOpprtIds.add(opportunityId);
                                    if(picklistValues.size() > 1 && picklistValues.contains(GlobalConstants.NO_SEND_BACK)){
                                        String tempErrMessage = errorMessage;
                                        tempErrMessage +=' : '+ Label.CPC_MSG_SendBack_Selected_With_Other_Error;
                                        result.add(tempErrMessage);
                                    }
                                    if(String.isEmpty((String)sobj.get(validMetada.Comment_Field_API_Name__c))){
                                        errorMessage +=' : '+ Label.CPC_MSG_SendBack_Comment_Field_Required;
                                        result.add(errorMessage);
                                    }
                                }
                            if(opprtRecord.QC_Status__c=='QC Failed' && opprtRecord.QC_Required__c && 
                               actionName.equalsIgnoreCase(GlobalConstants.SEND_BACK_ACTION) && qcSendBackFieldConfigurationMap.get(qcKey)!=null){
                                   Boolean isQCFields=true;
                                   for (String item : qcSendBackFieldConfigurationMap.get(qcKey).picklistValues) {
                                       if (!picklistValues.contains(item)) {
                                           isQCFields= false;
                                       }
                                   }
                                   if(!isQCFields && sectionName==qcSendBackFieldConfigurationMap.get(qcKey).sectionName){
                                       errorMessage+=' : '+Label.QC_Fields_Missing;
                                       result.add(errorMessage);
                                   }
                               }
                        }else{
                            errorMessage+=' : ' + Label.CPC_MSG_SendBack_NoOption_Selected_Err;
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
                    opprtErrorMessageMap.get(opprtId).add(Label.CPC_MSG_SendBack_No_Fields_Marked_Error);
                }else if(!validSendBackOpprtIds.contains(opprtId)){
                    opprtErrorMessageMap.put(opprtId,new List<String>{Label.CPC_MSG_SendBack_No_Fields_Marked_Error});
                }
            }
        }  
        populateDetail.opprtErrorMessageMap = opprtErrorMessageMap;
        return populateDetail;
    }
       
     /** 
    * @description To initiate proceed/sendback for CPC
    * @param inputVariables
    * @return List<OutputVariables>
    */
    @InvocableMethod(label='Proceed/Sendback' 
    description='To initiate proceed/sendback for CPC' category='Opportunity')
    public static List<ValidationFrameworkService.OutputVariables> intitiateAction(List<ValidationFrameworkService.InputVariables> inputVariables) {
        return ValidationFrameworkService.initiateAction(inputVariables);
    }

    /** @description wrapper for QC Fields Data */
    public class QCVariables{
        public String sectionName;
        public list<String> picklistValues;
    }
        
    
}