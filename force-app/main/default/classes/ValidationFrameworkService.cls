/**
** @author        Abdul Hussain
** @date          18/09/2024
** @description   This is a service class used for CPC/QC Validation framework
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story            Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain        18/09/2024         MT-2273      Initial Version
**
*/
public with sharing class ValidationFrameworkService {
    
    /*******************************************************************************************************
 * @description To validate the fields of the QC Executive
 * @param  opprtunityIds
 * @param  opportunityMap
 * @param  qcObjectConfigurationMap
 * @param  objectConfigurationMap
* @param  qcObjectFeildsMap
* @return Map<String,CPCValidationFrameworkHandler.QCVariables>
 */
 public static Map<String,CPCValidationFrameworkHandler.QCVariables> validateQCSendBackFeilds(List<Id> opprtunityIds,Map<Id, Opportunity> opportunityMap, 
                                             Map<String,List<CPC_Validation_Framework__mdt>> qcObjectConfigurationMap,
                                             Map<String,CPC_QC_Validation_Object_Configuration__mdt> objectConfigurationMap,
                                             Map<String,Set<String>> qcObjectFeildsMap){
    
     Map<String,CPCValidationFrameworkHandler.QCVariables> qcSendBackFieldConfigurationMap = new Map<String,CPCValidationFrameworkHandler.QCVariables>();    
    
     for(String configKey : qcObjectConfigurationMap.keySet()){
             String objectName = configKey.split('-')[0];
           
             CPC_QC_Validation_Object_Configuration__mdt objtValiMtd = objectConfigurationMap.get(configKey);

             String queryKey =objectName+'-'+objtValiMtd.Stage__c+'-'+GlobalConstants.STAGE_QC_AUDIT;
             List<SObject> sobjList = ValidationFrameworkService.getSObjectRecords(objtValiMtd,objectName,opprtunityIds,qcObjectFeildsMap.get(queryKey));
         
             if(sobjList!=null && !sobjList.isEmpty()){
                 for(SObject sobj :sobjList){
                     Id opportunityId = ValidationFrameworkService.getOpportunityId(objtValiMtd, sobj);
                    
                     Opportunity opprtRecord = opportunityMap.get(opportunityId);
                     String key =objectName+'-'+opprtRecord.StageName+'-'+GlobalConstants.STAGE_QC_AUDIT;
                     for(CPC_Validation_Framework__mdt qcValidMetada : qcObjectConfigurationMap.get(key)){
                         String fieldValue = (String)sobj.get(qcValidMetada.Multi_Picklist_Field_Api_Name__c);
                         CPCValidationFrameworkHandler.QCVariables qcList=new CPCValidationFrameworkHandler.QCVariables();
                         List<String> picklistValues= new List<String>();
                         if(fieldValue !=null && fieldValue.split(';').size() > 0)
                         {
                             qcList.picklistValues = fieldValue.split(';');
                             qcList.sectionName=qcValidMetada.Section_Name__c;
                         }
                         if(qcList != NULL && qcList.picklistValues != NULL && (qcList.picklistValues.size() > 1 || !(qcList.picklistValues.size() == 1 && qcList.picklistValues[0] == GlobalConstants.AGREED_WITH_CPC))){
                             String newKey=sobj.get('Id')+'-'+key;
                             qcSendBackFieldConfigurationMap.put(newKey,qcList);
                         }
                     }
                 }
             }
         }
         return qcSendBackFieldConfigurationMap;
     
 }

    /** @description To get the configuration records */
    public static List<CPC_QC_Validation_Object_Configuration__mdt> validationObjtConfigurationMetadata{
        get{
            if(validationObjtConfigurationMetadata == null){
                validationObjtConfigurationMetadata = [ SELECT 
                                                        Id,Application_Relationship_Field_API_Name__c,Stage__c,
                                                        Sub_Stage__c,Field_To_Display_In_Error_Message__c,
                                                        External_Id_Field__c,Object_Label_Name__c,
                                                        Filter_Condition__c, Object_API_Name__c,
                                                        Business_Unit__c,
                                                        (SELECT DeveloperName,
                                                        Multi_Picklist_Field_Api_Name__c, 
                                                        Comment_Field_API_Name__c,
                                                        Section_Name__c,
                                                        Filter_Condition__c
                                                        FROM CPC_Validations_Framework__r
                                                        WHERE IsActive__c = true )
                                                    FROM CPC_QC_Validation_Object_Configuration__mdt
                                                    WHERE IsActive__c = true 
                                                    WITH SYSTEM_MODE];
            }
            return validationObjtConfigurationMetadata;
        }
        set;
    }
    
   /** 
 * @description To get the records based on config metadata
 * @param objectConfigMet
 * @param objectName
* @param opprtunityIds
 * @param fieldList
 * @return List<SObject>
 */
 public static List<SObject> getSObjectRecords(CPC_QC_Validation_Object_Configuration__mdt objectConfigMet,
                                                 String objectName,
                                                 List<Id> opprtunityIds,
                                                 Set<String> fieldList){
     String queryTemplate = 'Select {0} '+
                              'From {1}'+
                                  ' WHERE  {2} IN :opprtunityIds'+
                                      '{3} '+
                            'WITH SYSTEM_MODE '; 
     String query = String.format(queryTemplate,
                                         new List<String> {String.join(fieldList,','), objectName, 
                                             String.isNotBlank(objectConfigMet.Application_Relationship_Field_API_Name__c) ? objectConfigMet.Application_Relationship_Field_API_Name__c: 'Id',
                                             String.isNotBlank(objectConfigMet.Filter_Condition__c) ? ' AND '+objectConfigMet.Filter_Condition__c : ''}
                                        );                                               
     System.debug(LoggingLevel.INFO,'query'+ query);
   
     List<SObject> sobjList = Database.query(query);

     return sobjList;
 }
 
 /*******************************************************************************************************
* @description To populate the initial values from metadata
* @param detailsPopulated
* @return PopulateDetailsForQC_CPC
*/
 public static PopulateDetailsForQC_CPC populateDetails(PopulateDetailsForQC_CPC detailsPopulated){
     //PopulateDetailsForQC_CPC detailsPopulated= new PopulateDetailsForQC_CPC();
     for(CPC_QC_Validation_Object_Configuration__mdt objValidationConfig :  validationObjtConfigurationMetadata){

         // Skip records that don't match the loan application's business unit
         if(String.isNotBlank(detailsPopulated.businessUnit) && 
            String.isNotBlank(objValidationConfig.Business_Unit__c) &&
            objValidationConfig.Business_Unit__c != detailsPopulated.businessUnit){
             continue;
         }

         String key = objValidationConfig.Object_API_Name__c+'-'+objValidationConfig.Stage__c+'-'+objValidationConfig.Sub_Stage__c;
         String stageSubStage = objValidationConfig.Stage__c+'-'+objValidationConfig.Sub_Stage__c;
         
         SObjectType soType = ((SObject) Type.forName(objValidationConfig.Object_API_Name__c).newInstance()).getSObjectType();
         
         List<String> fields = Utility.getFields(soType);
         Set<String> fieldList = new Set<String>();
         fieldList.addAll(fields);
         if(String.isNotBlank(objValidationConfig.Application_Relationship_Field_API_Name__c) && objValidationConfig.Application_Relationship_Field_API_Name__c.contains('.') ){
             fieldList.add(objValidationConfig.Application_Relationship_Field_API_Name__c);
         }
         
         detailsPopulated.objectFeildsMap.put(key,fieldList);

         detailsPopulated.objectConfigurationMap.put(key,objValidationConfig);
         Map<String,List<CPC_Validation_Framework__mdt>> tempSectionConfigMap = new Map<String,List<CPC_Validation_Framework__mdt>>();
         if(detailsPopulated.stageSubstageObjtconfigurationMap.containsKey(stageSubStage)){    
             tempSectionConfigMap = detailsPopulated.stageSubstageObjtconfigurationMap.get(stageSubStage);
         }

         tempSectionConfigMap.put(key,objValidationConfig.CPC_Validations_Framework__r);
         detailsPopulated.stageSubstageObjtconfigurationMap.put(stageSubStage,tempSectionConfigMap);
     }
     return detailsPopulated;
 }
 
    /** 
     * @description wrapper for input variable from flow 
     * */
    public class PopulateDetailsForQC_CPC{
        public Map<String,Map<String,List<CPC_Validation_Framework__mdt>>> stageSubstageObjtconfigurationMap = new  Map<String,Map<String,List<CPC_Validation_Framework__mdt>>>();
        public Map<String,Set<String>> objectFeildsMap = new Map<String,Set<String>>();
        public Map<String,CPC_QC_Validation_Object_Configuration__mdt> objectConfigurationMap = new Map<String,CPC_QC_Validation_Object_Configuration__mdt>();
        public Map<Id,Map<String,Map<String, List<String>>>> fieldsToSendBack = new Map<Id,Map<String,Map<String, List<String>>>>();
        public Map<String,String> objectWiseExternalIdValues = new Map<String,String>();
        public String stageName;
        public String subStageName;
        /** RecordType.DeveloperName of the loan application (e.g. Vehicle_Loan / Personal_Loan).
         *  When populated, populateDetails will only load config records whose Business_Unit__c matches. */
        public String businessUnit;
        public Map<Id,List<String>> opprtErrorMessageMap;
    }

     /** 
    * @description To get the opportunityid from the sobject record
    * @param objtValiMtd
    * @param sobj
    * @return Id
    */
    public static Id getOpportunityId(CPC_QC_Validation_Object_Configuration__mdt objtValiMtd, Sobject sobj){
        Id opportunityId;
        String realtionShipField = objtValiMtd.Application_Relationship_Field_API_Name__c;
        
        if(String.isNotBlank(realtionShipField)){
            if(realtionShipField.contains('.')){
                opportunityId = (Id)Utility.getParentFieldValue(sobj,realtionShipField);
            }else{
                opportunityId = (Id)sobj.get(realtionShipField);
            }
        }else{
            opportunityId = (Id)sobj.get('Id'); 
        }  
        return opportunityId;
    }

    /** 
    * @description To initiate proceed/sendback for CPC/QC
    * @param inputVariables
    * @return List<OutputVariables>
    */
    public static List<OutputVariables> initiateAction(List<InputVariables> inputVariables){
        Map<Id,List<String>> resultMap = new  Map<Id,List<String>>();
        Opportunity currentOppty = new Opportunity();
        list<AdditionalValidationService.Validation> additionalValidationResponse = new List<AdditionalValidationService.Validation>();
        AdditionalValidationService addVarService = new AdditionalValidationService();
        List<String> result = new List<String>();
        InputVariables inputVar = new InputVariables();
        OutputVariables flowResult = new OutputVariables();
        ValidationFrameworkService.PopulateDetailsForQC_CPC populateDetail;
        App_Constants__mdt addValFlag = App_Constants__mdt.getInstance('CPC_Additional_Validation');
        try{
            inputVar = inputVariables[0];

            if(inputVar.subStage == GlobalConstants.STAGE_CPC_VERIFICATION){
                Boolean skipAdditionalValidation = AdditionalValidationService.wasValidatedInCurrentTransaction(inputVar.recId); //Fix-MT-19075
                //Added as a part of MT-2949
                if(!Disable_Additional_Validations__c.getInstance().Disable_PostSanction_Additional_Validatn__c  && inputVar.stage == 'Post Sanction'){
                    //currentOppty = AdditionalValidationService.validateLoanApplication(inputVar.recId);
                    //update currentOppty;
                    // Fix-MT-19075-Starts: Skip additional validation if the loan has already been validated
                    if (!skipAdditionalValidation) {
                        currentOppty = AdditionalValidationService.validateLoanApplication(inputVar.recId);
                        update currentOppty;
                    } else {
                        currentOppty = AdditionalValidationService.getCurrentTransactionResult(inputVar.recId);
                    }
                    // Fix-MT-19075-Ends
                    flowResult.validationErrorMessage = currentOppty.Post_Sanction_Additional_Send_Back__c;
                    populateDetail = CPCValidationFrameworkHandler.validateSendBackFeilds(new List<Id>{currentOppty.Id},
                                                                                                inputVar.actionName,
                                                                                                inputVar.stage,
                                                                                                inputVar.subStage);
                }else{
                    populateDetail = CPCValidationFrameworkHandler.validateSendBackFeilds(new List<Id>{inputVar.recId},
                                                                                                inputVar.actionName,
                                                                                                inputVar.stage,
                                                                                                inputVar.subStage); 
                    flowResult.validationErrorMessage = '';
                }

            }else{
                populateDetail = QCValidationFrameworkHandler.validateSendBackFeilds(new List<Id>{inputVar.recId},
                                                                                                inputVar.actionName,
                                                                                                inputVar.stage,
                                                                                                inputVar.subStage);
                flowResult.validationErrorMessage = '';
            }
            //  flowResult.validationErrorMessage = '';
            resultMap = populateDetail.opprtErrorMessageMap;
            result = resultMap.get(inputVar.recId);
            Integer i=1;
            //Added as a part of MT-2949
            /*  if(inputVar.actionName.equalsIgnoreCase(GlobalConstants.SEND_BACK_ACTION)){
                for(Integer j =  0; j < additionalValidationResponse.size(); j++){
                    flowResult.validationErrorMessage += +(j+1)+'. '+additionalValidationResponse[j].description+'\n';
                }
            } else if(inputVar.actionName.equalsIgnoreCase(GlobalConstants.PROCEED_ACTION)){
                for(AdditionalValidationService.Validation addValid : additionalValidationResponse){
                    result.add(addValid.description);
                }
            }*/
            resultMap = populateDetail.opprtErrorMessageMap;
            result = resultMap.get(inputVar.recId);
            flowResult.isSucsess = !(result!= null && result.size() > 0) ;
            flowResult.fieldsToBeSentToFOS = JSON.serialize(populateDetail.fieldsToSendBack.get(inputVar.recId));
            flowResult.objectWiseExternalIdValues = JSON.serialize(populateDetail.objectWiseExternalIdValues);
            flowResult.recId = inputVar.recId;
            String resultMessage='';
            for(String msg : result){
                resultMessage+=+i+'. '+ msg+'\n';
                i++;
            }
            
            flowResult.errorMessage = resultMessage;
        }catch(Exception ex) {
            flowResult.errorMessage = ex.getMessage()+'----- '+ex.getLineNumber();
        }
        return new List<ValidationFrameworkService.OutputVariables>{flowResult};
    }
    

     /** @description wrapper for output variable to flow */
     public class OutputVariables{
        @InvocableVariable public String errorMessage;
        @InvocableVariable public String validationErrorMessage;
        @InvocableVariable public Boolean isSucsess;
        @InvocableVariable public String fieldsToBeSentToFOS;
        @InvocableVariable public Id recId;
    	@InvocableVariable public String objectWiseExternalIdValues;
    }

    /** @description wrapper for input variable from flow */
    public class InputVariables{
        @InvocableVariable
        public Id recId;
        @InvocableVariable
        public String actionName;
        @InvocableVariable
        public String stage;
        @InvocableVariable
        public String subStage;

    }


}