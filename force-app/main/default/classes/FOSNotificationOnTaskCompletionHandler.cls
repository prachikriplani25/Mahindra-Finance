/**
** @author        Sayalee Kulkarni
** @date          04/10/2023
** @description   This class is used to notify FOS after task completion
** Test class : FOSNotificationTaskCompletionHandlerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain      04/10/2023     UDBTEY-1889      Initial Version
** Amit Sagar         13/11/2026     PL-2010          BOT PL (Personal_Loan + PL_Product_Type__c or Contract_Type__c PQXPL): hold Pre-DO completion until the Dedupe task is
**                                                    Completed, send Dedupe CIFs (dedupeVerification) in the Pre-DO FOS payload,
**                                                    null-safe check on Disbursement_Details_Send_Back__c. Send back of other Pre-DO tasks is
**                                                    not held by an Open Dedupe task, the Dedupe task is sent back along with it
**                                                    (as in Post Sanction AI / FCU send back)
**
*/
public without sharing class FOSNotificationOnTaskCompletionHandler {

    public static Map<String,List<Party_Relationship__c>> applicantWithRelatedPartyRelationships;

    @InvocableMethod(label='FOS Notification On Task Completion' description='To notify FOS after task completion'  category='Notifications')
    /**
    * @description To Check the Tasks status and Send Notification
    * @param inputVariables  List of InputVariables
    */
    public static void validateTaskStatusAndNotifyFOS(List<InputVariables> inputVariables) {
        try{
            Opportunity oldRecord  = (Opportunity) inputVariables[0].oldRecord;
            Opportunity newRecord = (Opportunity) inputVariables[0].newRecord;

            List<FOSNotificationTaskStatusFieldsSettings__mdt> fosNotificationSettings = getStageConfiguration(newRecord);
            if(fosNotificationSettings!=null && !fosNotificationSettings.isEmpty()){
                Boolean isFieldChanges = checkFieldChanges(oldRecord,newRecord,fosNotificationSettings); 
                Boolean isQCStatusChanged=oldRecord.QC_Status__c==newRecord.QC_Status__c?false:true;
                // PL-2010 - Start
                // only CPC Proceed (Dedupe -> Completed) re-evaluates; Dedupe Send Back is set by this handler itself
                Boolean isBotDedupeChanged = oldRecord.CPC_Dedupe_Tasks_Status__c != newRecord.CPC_Dedupe_Tasks_Status__c
                                             && newRecord.CPC_Dedupe_Tasks_Status__c == GlobalConstants.COMPLETED
                                             && isBotPLLoan(newRecord);
                // PL-2010 - End
                if(isFieldChanges || isQCStatusChanged || inputVariables[0].validationNotRequired || isBotDedupeChanged){   // PL-2010
                    if(newRecord.StageName == GlobalConstants.STAGE_PRE_DO &&  
                        (newRecord.Sub_Stage__c == GlobalConstants.STAGE_CPC_VERIFICATION || newRecord.Sub_Stage__c == GlobalConstants.STAGE_QC_AUDIT)){
                        validatePreDOAndNotfiyFOS(newRecord,fosNotificationSettings);
                    }
                    if(newRecord.StageName == GlobalConstants.STAGE_POST_SANCTION &&
                        (newRecord.Sub_Stage__c == GlobalConstants.STAGE_CPC_VERIFICATION || newRecord.Sub_Stage__c == GlobalConstants.STAGE_QC_AUDIT)){
                        validatePostSanctionAndNotfiyFOS(newRecord,fosNotificationSettings, inputVariables[0].validationNotRequired);
                    }
                }
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }finally{
            Log.saveLogs();
        }
    }

    /** @description wrapper for input variable from flow */
    public class InputVariables{
        @InvocableVariable public Sobject oldRecord;
        @InvocableVariable public Sobject newRecord;
        @InvocableVariable public Boolean validationNotRequired;
    }
   
     /** @description To get the FOSNotification configuration settings
     * @param newRecord  opportunity record
     * @return List<FOSNotificationTaskStatusFieldsSettings__mdt>
     */
    private static List<FOSNotificationTaskStatusFieldsSettings__mdt> getStageConfiguration(Opportunity newRecord){

        List<FOSNotificationTaskStatusFieldsSettings__mdt> fosNotificationSettings = [ SELECT Id,Stage__c,Sub_Stage__c,Task_Status_Field__c,
                                                                                              Task_Type__c
                                                                                       FROM FOSNotificationTaskStatusFieldsSettings__mdt
                                                                                       WHERE IsActive__c = TRUE AND Stage__c=:newRecord.StageName
                                                                                       // AND Sub_Stage__c=:newRecord.Sub_Stage__c - Commented as part of QC Changes
                                                                                       WITH SYSTEM_MODE];
        System.debug('SVK fosNotificationSettings  :'+fosNotificationSettings);
        return fosNotificationSettings;
    }
    /** @description To check the field changes
     * @param oldRecord  opportunity record
     * @param newRecord  opportunity record
     * @param fosNotificationSettings 
     * @return Boolean
     */
    private static Boolean checkFieldChanges(Opportunity oldRecord,
                                            Opportunity newRecord,
                                            List<FOSNotificationTaskStatusFieldsSettings__mdt> fosNotificationSettings){
        Boolean result = false;
        for(FOSNotificationTaskStatusFieldsSettings__mdt configMetd : fosNotificationSettings){
            if(oldRecord.get(configMetd.Task_Status_Field__c) != newRecord.get(configMetd.Task_Status_Field__c)){
                result = true;
                break;
            }
        }
        return result;
    }
    /** @description To validate Pre-DO task status
     * @param newRecord  opportunity record
     * @param fosNotificationSettings 
     */
    private static void validatePreDOAndNotfiyFOS(Opportunity newRecord, List<FOSNotificationTaskStatusFieldsSettings__mdt> fosNotificationSettings){
        Boolean isAllCompleted = true;
        Boolean isSendBackExists = false;
        Boolean isTaskPending = false;
        Integer actualWorkingTimeInMinutes = 0;
        List<Case> preDOCases = CaseService.getApplicationRelatedCaseStageWise(newRecord.Id,GlobalConstants.STAGE_PRE_DO,newRecord);
        List<String> sendBackTaskTypes = new List<String>();

        // Getting the IBT verticals and contract types from LMS Mapping custom metadata. Added as part of MT-12247
        List<String> ibtVerticals = Utility.getLMSMappingMetadataValue('IBT_Verticals')?.split(',') ?? new List<String>();       
        List<String> ibtContractTypes = Utility.getLMSMappingMetadataValue('IBT_Contract_Types')?.split(',') ?? new List<String>();      
        
        for(FOSNotificationTaskStatusFieldsSettings__mdt configMetd : fosNotificationSettings){
            String taskStatus = (String) newRecord.get(configMetd.Task_Status_Field__c);
            // to skip incase of TVR task, the status field can be blank if no TVR performed
            if((String.isNotBlank(taskStatus) || (String.isBlank(taskStatus) && configMetd.Task_Type__c !=GlobalConstants.TVR_TASK_TYPE))
                && taskStatus != GlobalConstants.COMPLETED && taskStatus != GlobalConstants.SEND_BACK_ACTION && taskStatus != GlobalConstants.ON_HOLD_ACTION){
                isAllCompleted = false;
                isTaskPending = true;
            }
            else if(taskStatus == GlobalConstants.SEND_BACK_ACTION || (taskStatus == GlobalConstants.ON_HOLD_ACTION && configMetd.Task_Type__c ==GlobalConstants.TVR_TASK_TYPE)){
                isSendBackExists = true;
                sendBackTaskTypes.add(configMetd.Task_Type__c);
            }
        }
        
        // PL-2010 - Start : Dedupe task of BOT PL at Pre-DO
        //  - blank      : no Dedupe task (no Probable Match), nothing to wait for
        //  - Open       : success path (FOS notification + move to Disbursement) waits for it.
        //                 If another Pre-DO task is sent back, the Dedupe task is sent back along with it
        //                 (as in Post Sanction AI / FCU send back) and FOS is notified as it is today
        //  - Send Back  : send back task
        Boolean sendBackBotDedupe = false;
        if(isBotPLLoan(newRecord) && String.isNotBlank(newRecord.CPC_Dedupe_Tasks_Status__c)){
            if(newRecord.CPC_Dedupe_Tasks_Status__c == GlobalConstants.SEND_BACK_ACTION){
                isSendBackExists = true;
                sendBackTaskTypes.add(GlobalConstants.DEDUPE_TASK_TYPE);
            }else if(newRecord.CPC_Dedupe_Tasks_Status__c != GlobalConstants.COMPLETED){
                if(isSendBackExists && !isTaskPending){
                    newRecord.CPC_Dedupe_Tasks_Status__c = GlobalConstants.SEND_BACK_ACTION;
                    sendBackTaskTypes.add(GlobalConstants.DEDUPE_TASK_TYPE);
                    sendBackBotDedupe = true;
                }else{
                    isAllCompleted = false;
                    isTaskPending = true;
                }
            }
        }
        if(sendBackBotDedupe){
            sendBackOpenDedupeCases(newRecord.Id);
        }
        // PL-2010 - End
        if(!isTaskPending){
        
            newRecord.CPC2_Actual_Time_Spent_In_Mins__c = getCaseActualWorkingTime(preDOCases);
            newRecord.CPC2_Exit_Timestamp__c = System.now();
                    if(isAllCompleted && !isSendBackExists){
                    newRecord.CPC2_Sendback_Count__c = 0;
                    // notify to FOS
                    PreDOnotificationToFOS(newRecord,sendBackTaskTypes,preDOCases);       
                    
                    if(PLUtility.isPersonalLoanApplication(newRecord)){
                        newRecord.StageName = GlobalConstants.STAGE_DISBURSEMENT;
                        newRecord.FOS_Stage__c = GlobalConstants.STAGE_DISBURSEMENT;
                        newRecord.Sub_Stage__c = GlobalConstants.SUB_STAGE_DISBURSEMENT_IN_PROGRESS;
                    }else{
                        newRecord.StageName = GlobalConstants.DO_ISSUANCE;
                        newRecord.FOS_Stage__c = GlobalConstants.DO_ISSUANCE;
                        // Setting Sub-Stage based on IBT verticals and contract types. Added as part of MT-12247
                        if(ibtVerticals.contains(newRecord.Sector__c) && ibtContractTypes.contains(newRecord.Contract_Type__c)){
                            newRecord.Sub_Stage__c = GlobalConstants.IBT_PROCESSING_SUB_STAGE;
                        }else{
                            newRecord.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
                            newRecord.DO_Number__c = Utility.getDONumber(newRecord.Id); // this needs to update based on format
                            // Updated as part of MT-4606 story to avoid duplicate do number issue
                        }
                    }
                    
            }else if(isSendBackExists){
                newRecord.CPC2_Sendback_Count__c = (newRecord.CPC2_Sendback_Count__c == NULL) ? 1 : ++newRecord.CPC2_Sendback_Count__c;
                // notify to FOS
                PreDOnotificationToFOS(newRecord,sendBackTaskTypes,preDOCases);
            }
            createLoanTATRecords(newRecord,preDOCases);
            // update as System newRecord;
            Utility.updateLoanApplication(new List<Opportunity>{newRecord},0);
        }       
    }
      
    // PL-2010 - Start
    /** @description Sends back the open Dedupe case(s) of the loan when another Pre-DO task is sent back */
    private static void sendBackOpenDedupeCases(Id loanId){
        List<Case> dedupeCases = new List<Case>();
        for(Case dedupeCase : [SELECT Id FROM Case WHERE Loan_Application__c = :loanId AND Type = :GlobalConstants.DEDUPE_CASE_TYPE
                               AND IsClosed = false WITH SYSTEM_MODE]){
            dedupeCases.add(new Case(Id = dedupeCase.Id, Status = GlobalConstants.SENT_BACK));
        }
        if(!dedupeCases.isEmpty()){
            for(Database.SaveResult result : Database.update(dedupeCases, false, AccessLevel.SYSTEM_MODE)){
                if(!result.isSuccess()){
                    Log.error(result.getErrors()[0].getMessage() + '-' + loanId, Log.SeverityType.High);
                }
            }
        }
    }

    private static Boolean isBotPLLoan(Opportunity loan){
        Id plRecordTypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal_Loan').getRecordTypeId();
        Id recordTypeId;
        String productType;
        String contractType;
        try{
            recordTypeId = loan.RecordTypeId;
            productType = loan.PL_Product_Type__c;
            contractType = loan.Contract_Type__c;
        }catch(SObjectException ex){ // fields not queried by the caller
            Opportunity loanRec = [SELECT RecordTypeId, PL_Product_Type__c, Contract_Type__c FROM Opportunity WHERE Id = :loan.Id WITH SYSTEM_MODE LIMIT 1];
            recordTypeId = loanRec.RecordTypeId;
            productType = loanRec.PL_Product_Type__c;
            contractType = loanRec.Contract_Type__c;
        }
        return recordTypeId == plRecordTypeId && (productType == 'PQXPL' || contractType == 'PQXPL');
    }
    // PL-2010 - End

    /** @description To validate Pre-DO task status
     * @param newRecord  opportunity record
     * @param fosNotificationSettings 
     */
    private static void validatePostSanctionAndNotfiyFOS(Opportunity newRecord,
                                                 List<FOSNotificationTaskStatusFieldsSettings__mdt> fosNotificationSettings, Boolean validationNotRequired){
        Boolean isAllCompleted = true;
        Boolean isSendBackExists = false;
        Integer ActualWorkingTimeInMinutes = 0; 
                                                   
        List<Case> postSanctionCases = CaseService.getApplicationRelatedCaseStageWise(newRecord.Id, GlobalConstants.POST_SANCTION_STAGE,newRecord);                                           
        applicantWithRelatedPartyRelationships = ApplicantService.getApplicantsAndPartyRelationships(newRecord.Id);
                                              
        List<String> sendBackTaskTypes = new List<String>();
        if(newRecord.CPC1_Sendback_Count__c == NULL){
            newRecord.CPC1_Sendback_Count__c = 0;
        }                                             
        for(FOSNotificationTaskStatusFieldsSettings__mdt configMetd : fosNotificationSettings){
            String taskStatus = (String) newRecord.get(configMetd.Task_Status_Field__c);

            // to skip incase of Dedpupe task, the status field can be blank if no Dedupe task is performed
            if((String.isNotBlank(taskStatus) || (String.isBlank(taskStatus) && configMetd.Task_Type__c !=GlobalConstants.DEDUPE_TASK_TYPE))
            && taskStatus != GlobalConstants.COMPLETED && taskStatus != GlobalConstants.SEND_BACK_ACTION){
                isAllCompleted = false;
            }
            else if(taskStatus == GlobalConstants.SEND_BACK_ACTION){
                isSendBackExists = true;
                newRecord.CPC1_Sendback_Count__c = (newRecord.CPC1_Sendback_Count__c == NULL) ? 1 : ++newRecord.CPC1_Sendback_Count__c;
                sendBackTaskTypes.add(configMetd.Task_Type__c);
            }
        }
        if(isAllCompleted){
                newRecord.CPC1_Actual_Time_Spent_In_Mins__c = getCaseActualWorkingTime(postSanctionCases);
                newRecord.CPC1_Exit_Timestamp__c = System.now();
                PostSanctionNotificationToFOS(newRecord,sendBackTaskTypes, validationNotRequired,postSanctionCases);
                createLoanTATRecords(newRecord,postSanctionCases);
                Utility.updateLoanApplication(new List<Opportunity>{newRecord},0);                                        
        }else if(validationNotRequired){
            	PostSanctionNotificationToFOS(newRecord,sendBackTaskTypes, validationNotRequired,postSanctionCases);
        }
    }

    /** @description To notify on Pre-DO task completion
     * @param newRecord - Opportunity record
     * @param sendBackTaskTypes
     */
    public static void PreDOnotificationToFOS(Opportunity newRecord,
                                               List<String> sendBackTaskTypes,
                                               List<Case> preDOCases){
        CustomAPIResponse customAPIresp;
        Object statusCompleted = JSON.deserializeUntyped('{"status":'+'"'+GlobalConstants.COMPLETED+'"}');
        PreDOWrapper preDOwrap = new PreDOWrapper();
        Case preDOVerificationCase; 
        Case tvrVerification; 
        Case disbursementVerification;   
        // PL-2010 - Start
        Case dedupeVerificationCase;
        // PL-2010 - End
        for(Case tempCase : preDOCases){
            if(tempCase.Type == GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE){
                preDOVerificationCase = tempCase;
            }else if(tempCase.Type == GlobalConstants.DISBURSEMENT_CASE_TYPE){
                disbursementVerification = tempCase;
            }else if(tempCase.Type == GlobalConstants.TVR_CASE_TYPE){
                tvrVerification = tempCase;
            }       
            // PL-2010 - Start
            else if(tempCase.Type == GlobalConstants.DEDUPE_CASE_TYPE){
                dedupeVerificationCase = tempCase;
            }
            // PL-2010 - End                             
        }
                                                  
        // to form structure based on task type
        User tvrCaseOwner = CaseService.getLatestCaseOwner(newRecord.Id, GlobalConstants.TVR_CASE_TYPE);
            String cpcName = '';
            String cpcCode = '';
            if(tvrCaseOwner != null){
                cpcName = tvrCaseOwner.Name;
                cpcCode = !String.isBlank(tvrCaseOwner.SAP_Id__c) ? tvrCaseOwner.SAP_Id__c : '';
            }

        User preDOcaseOwner = CaseService.getLatestCaseOwner(newRecord.Id, GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE);
        if(tvrVerification != null){
            VerificationResponseWrapper tvrVerificationWrapper = new VerificationResponseWrapper();
        
        tvrVerificationWrapper.caseTAT = populateCaseTAT(tvrVerification);                                           
            if(sendBackTaskTypes.contains(GlobalConstants.TVR_TASK_TYPE)){
            
                if(newRecord.CPC_TVR_Task_Status__c == GlobalConstants.SEND_BACK_ACTION){
                 
                    tvrVerificationWrapper.Status = GlobalConstants.SEND_BACK_ACTION;
                    tvrVerificationWrapper.tvrSectionWrapperList = (List<TVRQuestionairController.SectionWrapper>)JSON.deserialize(newRecord.TVR_Data__c, List<TVRQuestionairController.SectionWrapper>.class);
                    tvrVerificationWrapper.tvrCPCRemarks = newRecord.TVR_Comments__c;  
                }
                // This is commented as per MT-10604 : Notification is now sent on Sentback Status only
                /*else if(newRecord.CPC_TVR_Task_Status__c == GlobalConstants.ON_HOLD_ACTION){
                    
                    tvrVerificationWrapper.Status = GlobalConstants.ON_HOLD_ACTION;
                    tvrVerificationWrapper.tvrHoldReason = newRecord.TVR_Hold_Reason__c;
				    tvrVerificationWrapper.tvrCPCRemarks = newRecord.TVR_Comments__c;                
                }*/
            
        }else if(newRecord.CPC_TVR_Task_Status__c == GlobalConstants.COMPLETED){
            tvrVerificationWrapper.Status = GlobalConstants.COMPLETED;
        }
        tvrVerificationWrapper.cpcName = cpcName;
        tvrVerificationWrapper.cpcCode = (String)cpcCode;                                           
     
        preDOwrap.tvrVerification = tvrVerificationWrapper;  
}
                                                   
        VerificationResponseWrapper verificationWrapper  = new VerificationResponseWrapper();                                          
        // Pre-DO Case TAT Calculation                                          
        verificationWrapper.caseTAT = populateCaseTAT(preDOVerificationCase);
        
        String preDOcpcName = '';
        String preDOcpcCode = '';
        if(preDOcaseOwner != null){
            preDOcpcName = preDOcaseOwner.Name;
            preDOcpcCode = !String.isBlank(preDOcaseOwner.SAP_Id__c) ? preDOcaseOwner.SAP_Id__c : '';
        }                                           
        verificationWrapper.cpcName = preDOcpcName;
        verificationWrapper.cpcCode = preDOcpcCode;                                           
        if(sendBackTaskTypes.contains(GlobalConstants.PRE_DO_TASK_TYPE)){
            ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
            inputvar.actionName = GlobalConstants.SEND_BACK_ACTION;
            inputvar.recId = newRecord.Id;
            inputvar.stage =  GlobalConstants.STAGE_PRE_DO;
            inputvar.subStage = GlobalConstants.STAGE_CPC_VERIFICATION;
            
            verificationWrapper.status = GlobalConstants.SEND_BACK_ACTION;
            verificationWrapper.objectWrapperList = getbjectWrapper(inputvar);
            
        }else{
            verificationWrapper.status = GlobalConstants.COMPLETED;    
        }
            preDOwrap.preDOVerification = verificationWrapper;                                           
                                                   
        // dusbursement task only have completed status, no send back
        User disbursementCaseOwner = CaseService.getLatestCaseOwner(newRecord.Id, GlobalConstants.DISBURSEMENT_CASE_TYPE);
        String disbCpcName = '';
        String disbCpcCode = '';
        if(disbursementCaseOwner != null){
           disbCpcName = disbursementCaseOwner.Name;
           disbCpcCode = !String.isBlank(disbursementCaseOwner.SAP_Id__c) ? disbursementCaseOwner.SAP_Id__c : '' ;
        }

        VerificationResponseWrapper disbursementVerificationWrapper = new VerificationResponseWrapper();
        //Disbursement Case TAT Calculation    
        disbursementVerificationWrapper.caseTAT = populateCaseTAT(disbursementVerification);
        disbursementVerificationWrapper.cpcName = disbCpcName;
        disbursementVerificationWrapper.cpcCode = disbCpcCode;
        // disbursement case structure                                           
        if(sendBackTaskTypes.contains(GlobalConstants.DISBURSEMENT_TASK_TYPE)){

            ObjectWrapper disObjWrapper = new ObjectWrapper();
            disObjWrapper.recordId = newRecord.Application_Id__c;
            disObjWrapper.objectName = GlobalConstants.OPPORTUNITY_OBJECT_NAME;

            SectionWrapper  disSectionWrapper = new SectionWrapper();
            disSectionWrapper.sectionName = GlobalConstants.DISBURSEMENT_DETAILS;
            disSectionWrapper.CPCRemarks = newRecord.Disbursement_Details_CPC_Remarks__c;
            disSectionWrapper.fieldsList = newRecord.Disbursement_Details_Send_Back__c?.split(';');

            disObjWrapper.sectionDetails = new list<SectionWrapper>{disSectionWrapper};

                        disbursementVerificationWrapper.status = GlobalConstants.SEND_BACK_ACTION;
            disbursementVerificationWrapper.objectWrapperList = new List<ObjectWrapper>{disObjWrapper};
                        
        }else{
            disbursementVerificationWrapper.status = GlobalConstants.COMPLETED;
        }
        preDOwrap.disbursementVerification = disbursementVerificationWrapper;                                           
        // PL-2010 - Start : Dedupe details of BOT PL, same structures as the Post Sanction payload
        if(sendBackTaskTypes.contains(GlobalConstants.DEDUPE_TASK_TYPE)){
            // Dedupe send back - CPC remarks per applicant
            List<Applicant__c> probableMatchApplicants = [SELECT Id, Applicant_Id__c, CPC_Remarks__c, CIF_Number__c, External_Customer_Id__c
                                                          FROM Applicant__c
                                                          WHERE Loan__c = :newRecord.Id AND Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH
                                                          WITH SYSTEM_MODE];
            User dedupeCaseOwner = CaseService.getLatestCaseOwner(newRecord.Id, GlobalConstants.DEDUPE_CASE_TYPE);
            preDOwrap.dedupeVerification = getDedupeVerificatonWrapper(newRecord.Id, dedupeCaseOwner, probableMatchApplicants,
                                                                       dedupeVerificationCase != null ? dedupeVerificationCase : new Case());
        }else if(isBotPLLoan(newRecord) && newRecord.CPC_Dedupe_Tasks_Status__c == GlobalConstants.COMPLETED){
            // Dedupe completed - merged CIFs
            preDOwrap.dedupeVerification = buildPreDODedupeVerification(newRecord, dedupeVerificationCase);
        }
        // PL-2010 - End
		preDOwrap.cpcOverallTAT = calculateOverallTATPreDO(newRecord);                                                    
          
        //Insert Sendback history
        System.enqueueJob(new SendBackHistoryController(JSON.Serialize(preDOwrap), GlobalConstants.STAGE_PRE_DO,newRecord.Id));
                                                   
        // forming response wrapper
        CustomAPIResponse.RequestInfo requestInfo;
        if(newRecord.Disbursement_Details_Send_Back__c?.contains(GlobalConstants.LOAN_DISCOVERY_DEVIATION_WARNING) == true){ // MT-17364 Neha warning // PL-2010 null-safe
            requestInfo = new CustomAPIResponse.RequestInfo(newRecord.Application_Id__c,newRecord.StageName,true); // MT-17364 Neha
        }else{
            requestInfo = new CustomAPIResponse.RequestInfo(newRecord.Application_Id__c,newRecord.StageName);
        }
        CustomAPIResponse.Data custrespData =  new CustomAPIResponse.Data(requestInfo, preDOwrap, false);
        customAPIresp = new CustomAPIResponse(GlobalConstants.SUCCESS,custrespData);
        // call the FOS notification queueable job
        FOSNotificationQueueable fosNotifiQueueJob = new FOSNotificationQueueable(newRecord.Id,customAPIresp);
        System.enqueueJob(fosNotifiQueueJob); 

        // call the AI PS notification queueable job
        MFAIPSNotificationQueueable mfAIPSNotifiQueueJob = new MFAIPSNotificationQueueable(newRecord.Id,customAPIresp, GlobalConstants.STAGE_PRE_DO);
        System.enqueueJob(mfAIPSNotifiQueueJob); 
    }

    // PL-2010 - Start
    /** @description Dedupe verification (Completed) structure for the Pre-DO FOS payload - same as Post Sanction */
    @TestVisible
    private static Object buildPreDODedupeVerification(Opportunity newRecord, Case dedupeCase){
        List<Applicant__c> probableMatchApplicants = [SELECT Id, Applicant_Id__c, CIF_Number__c, External_Customer_Id__c
                                                      FROM Applicant__c
                                                      WHERE Loan__c = :newRecord.Id AND Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH
                                                      WITH SYSTEM_MODE];
        User dedupeCaseOwner = CaseService.getLatestCaseOwner(newRecord.Id, GlobalConstants.DEDUPE_CASE_TYPE);

        JSONGenerator jsonGen = JSON.createGenerator(true);
        jsonGen.writeStartObject();
        jsonGen.writeStringField('status', GlobalConstants.COMPLETED);
        jsonGen.writeFieldName('applicantDetails');
        jsonGen.writeStartArray();
        for(Applicant__c applicant : probableMatchApplicants){
            jsonGen.writeStartObject();
            jsonGen.writeStringField('applicantId', applicant.Applicant_Id__c);
            if(String.isNotBlank(applicant.External_Customer_Id__c)){
                jsonGen.writeStringField('recordId', applicant.External_Customer_Id__c);
            }
            if(String.isNotBlank(applicant.CIF_Number__c)){
                jsonGen.writeStringField('cifNumber', applicant.CIF_Number__c);
            }
            jsonGen.writeEndObject();
        }
        jsonGen.writeEndArray();
        jsonGen.writeStringField('cpcName', dedupeCaseOwner != null ? dedupeCaseOwner.Name : '');
        jsonGen.writeStringField('cpcCode', (dedupeCaseOwner != null && String.isNotBlank(dedupeCaseOwner.SAP_Id__c)) ? dedupeCaseOwner.SAP_Id__c : '');
        jsonGen.writeFieldName('caseTAT');
        jsonGen.writeStartObject();
        jsonGen.writeNumberField('TotalInMins',  (dedupeCase == null || dedupeCase.Total_Time_Spent_In_Mins__c == null)  ? 0 : (Integer) dedupeCase.Total_Time_Spent_In_Mins__c);
        jsonGen.writeNumberField('ActualInMins', (dedupeCase == null || dedupeCase.Actual_Time_Spent_In_Mins__c == null) ? 0 : (Integer) dedupeCase.Actual_Time_Spent_In_Mins__c);
        jsonGen.writeNumberField('IdleInMins',   (dedupeCase == null || dedupeCase.Idle_Time_Spent_In_Mins__c == null)   ? 0 : (Integer) dedupeCase.Idle_Time_Spent_In_Mins__c);
        jsonGen.writeEndObject();
        jsonGen.writeEndObject();
        return JSON.deserializeUntyped(jsonGen.getAsString());
    }
    // PL-2010 - End

    /** @description To notify on Pre-DO task completion
     * @param newRecord - Opportunity record
     * @param sendBackTaskTypes
     */
    public static void PostSanctionNotificationToFOS(Opportunity newRecord,
                                               List<String> sendBackTaskTypes, Boolean validationNotRequired,List<Case> postSanctionCases){
        CustomAPIResponse customAPIresp;
        PostSanctionWrapper postSanWrapper= new PostSanctionWrapper();
        Case postSanctionCase = new Case();
        Case dedupeCase = new Case(); 
        Boolean isAllCompleted = TRUE;                                           
        for(Case currentCase : postSanctionCases){
            if(currentCase.Type == GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE){
                postSanctionCase = currentCase;
            }else if(currentCase.Type == GlobalConstants.DEDUPE_CASE_TYPE){
                dedupeCase = currentCase;
            }
            
            }
   
        Map<String,String> applicantIdWithCIFNumber = new Map<String,String>();
		List<Applicant__c> probableMatchApplicants = [SELECT Id,Applicant_Id__c,CPC_Remarks__c,CIF_Number__c,External_Customer_Id__c FROM Applicant__c WHERE Loan__c=:newRecord.Id AND Posidex_Output__c=:GlobalConstants.PROBABLE_MATCH WITH SYSTEM_MODE];
        // to form structure based on task type
        User dedupeCaseOwner = CaseService.getLatestCaseOwner(newRecord.Id, GlobalConstants.DEDUPE_CASE_TYPE);
        if(sendBackTaskTypes.contains(GlobalConstants.DEDUPE_TASK_TYPE)){
            postSanWrapper.dedupeVerification = getDedupeVerificatonWrapper(newRecord.Id,dedupeCaseOwner,probableMatchApplicants,dedupeCase);
        }else if(newRecord.CPC_Dedupe_Tasks_Status__c == GlobalConstants.COMPLETED){
            String cpcName = '';
            String cpcCode = '';
            if(dedupeCaseOwner != null){
                cpcName = dedupeCaseOwner.Name;
                cpcCode = !String.isBlank(dedupeCaseOwner.SAP_Id__c) ? dedupeCaseOwner.SAP_Id__c : '';
            }
            for(Applicant__c testApplicant : probableMatchApplicants){
                applicantIdWithCIFNumber.put(testApplicant.Applicant_Id__c,testApplicant.CIF_Number__c);
            }
            //Send Back Structure when Dedupe Task is Completed
            JSONGenerator jsonGen = JSON.createGenerator(true);
            jsonGen.writeStartObject();
            jsonGen.writeStringField('status', GlobalConstants.COMPLETED);
            jsonGen.writeFieldName('applicantDetails');
            jsonGen.writeStartArray();
            for(Applicant__c applicant : probableMatchApplicants){
                jsonGen.writeStartObject();
                jsonGen.writeStringField('applicantId',applicant.Applicant_Id__c);
                if(String.isNotBlank(applicant.External_Customer_Id__c)){
                    jsonGen.writeStringField('recordId',applicant.External_Customer_Id__c);
                }
                if(String.isNotBlank(applicant.CIF_Number__c)){
                    jsonGen.writeStringField('cifNumber',applicant.CIF_Number__c);
                }
                jsonGen.writeEndObject();
             }
            jsonGen.writeEndArray();
            jsonGen.writeStringField('cpcName', cpcName);
            jsonGen.writeStringField('cpcCode', cpcCode);
            jsonGen.writeFieldName('caseTAT');
            jsonGen.writeStartObject();
            jsonGen.writeNumberField('TotalInMins', dedupeCase.Total_Time_Spent_In_Mins__c == NULL ? 0 : (Integer)dedupeCase.Total_Time_Spent_In_Mins__c);
            jsonGen.writeNumberField('ActualInMins', dedupeCase.Actual_Time_Spent_In_Mins__c == NULL ? 0 : (Integer)dedupeCase.Actual_Time_Spent_In_Mins__c);
            jsonGen.writeNumberField('IdleInMins', dedupeCase.Idle_Time_Spent_In_Mins__c == NULL ? 0 : (Integer) dedupeCase.Idle_Time_Spent_In_Mins__c);
            jsonGen.writeEndObject();
            jsonGen.writeEndObject();

            postSanWrapper.dedupeVerification = JSON.deserializeUntyped(jsonGen.getAsString());
        }
        
        if(newRecord != null){
            LoanApplicationWrapper law = new LoanApplicationWrapper();
            law.Id = newRecord.Id;
            law.Application_Id = newRecord.Application_Id__c;
            law.FCU_Status = newRecord.FCU_Status__c;
            law.FCU_Sampled_Status = newRecord.FCU_Sampled_Status__c;
            law.FCU_Sampler_Remarks = newRecord.FCU_Sampler_Remarks__c;
            law.FCU_Vendor_Remarks = newRecord.FCU_Vendor_Remarks__c;
            law.CPC1_Sendback_Count = Integer.valueOf(newRecord.CPC1_Sendback_Count__c);
            law.FCU_Manager_Remarks = newRecord.FCU_Manager_Remarks__c;
            law.FCU_Action_Date_Time = datetime.now().format('yyyy-MM-dd\'T\'HH:mm:ss.SSSZ');
            law.FCU_Approver_Remarks = null;
            List<Loan_Approval_Comments__c> approvalCommentsList = [Select Comments__c from Loan_Approval_Comments__c where 
                                                                    Loan__c =: newRecord.Id and Approval__r.Type__c = 'FCU' WITH SYSTEM_MODE 
                                                                    order by CreatedDate desc limit 1];
            if(approvalCommentsList != null && approvalCommentsList.size() > 0){
                law.FCU_Approver_Remarks = approvalCommentsList[0].Comments__c;
            }
            
            postSanWrapper.loanApplication = JSON.deserializeUntyped(JSON.serialize(law).replace('Application_Id', 'Application_Id__c').replace('FCU_Status', 'FCU_Status__c').replace('FCU_Sampled_Status', 'FCU_Sampled_Status__c')
                                            .replace('FCU_Sampler_Remarks', 'FCU_Sampler_Remarks__c').replace('FCU_Vendor_Remarks', 'FCU_Vendor_Remarks__c').replace('FCU_Manager_Remarks', 'FCU_Manager_Remarks__c')
                                            .replace('FCU_Action_Date_Time', 'FCU_Action_Date_Time__c').replace('CPC1_Sendback_Count', 'CPC1_Sendback_Count__c'));
        }
        User postSanctionCaseOwner = CaseService.getLatestCaseOwner(newRecord.Id, GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE);

        //Calculating Post Sanction Case TAT.
		CaseTAT postSanctionCaseTAT = populateCaseTAT(postSanctionCase);
                                                   
        // Create verification wrapper and set common properties
        VerificationResponseWrapper verificationWrapper = new VerificationResponseWrapper();
        verificationWrapper.caseTAT = postSanctionCaseTAT;

        // Set CPC details if owner exists
        if(postSanctionCaseOwner != null) {
            verificationWrapper.cpcName = postSanctionCaseOwner.Name;
            verificationWrapper.cpcCode = String.isNotBlank(postSanctionCaseOwner.SAP_Id__c) 
                ? postSanctionCaseOwner.SAP_Id__c 
                : '';
        }

        // Determine if this is a send back scenario
        Boolean isSendBack = (sendBackTaskTypes.contains(GlobalConstants.POST_SANCTION_TASK_TYPE) && !validationNotRequired)
                     || (validationNotRequired && (newRecord.FCU_Status__c == 'FCU Send Back' || newRecord.FCU_Status__c == 'FCU Rejected'));
        // Set the Wrapper's Post Sanction Task Status based on send back task types
        verificationWrapper.status =isSendBack ? GlobalConstants.SEND_BACK_ACTION : GlobalConstants.COMPLETED;

        // Determine status and set conditional properties, if it is send back task, then get the send back fields
        if(isSendBack) {
            ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
            inputvar.actionName = GlobalConstants.SEND_BACK_ACTION;
            inputvar.recId = newRecord.Id;
            inputvar.stage = GlobalConstants.STAGE_POST_SANCTION;
            inputvar.subStage = GlobalConstants.STAGE_CPC_VERIFICATION;
            
            verificationWrapper.objectWrapperList = getbjectWrapper(inputvar);
        }
        // Final Wrapper for Post Sanction Verification
        postSanWrapper.postSanctionVerification = verificationWrapper;

        // Overall TAT Calculation                                                                                                
        postSanWrapper.cpcOverallTAT = calculateOverallTATPostSanction(newRecord); 
        
		//Insert Sendback history
        System.enqueueJob(new SendBackHistoryController(JSON.Serialize(postSanWrapper), GlobalConstants.STAGE_POST_SANCTION,newRecord.Id));
                                                                                                          
        // forming response wrapper
        CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(newRecord.Application_Id__c,GlobalConstants.POST_SANCTION_FOS_INTEGRATION);
        CustomAPIResponse.Data custrespData =  new CustomAPIResponse.Data(requestInfo,postSanWrapper, false);
        customAPIresp = new CustomAPIResponse(GlobalConstants.SUCCESS,custrespData);

        // call the FOS notification queueable job
        FOSNotificationQueueable fosNotifiQueueJob = new FOSNotificationQueueable(newRecord.Id,customAPIresp);
        System.enqueueJob(fosNotifiQueueJob); 

        // call the AI PS notification queueable job
        MFAIPSNotificationQueueable mfAIPSNotifiQueueJob = new MFAIPSNotificationQueueable(newRecord.Id,customAPIresp, GlobalConstants.STAGE_POST_SANCTION);
        System.enqueueJob(mfAIPSNotifiQueueJob); 
    }
    
     /** @description To Send Notification to FOS and Set the Stage and Substage
     * @param Opportunity 
     * @param List<String> 
     * @return  List<Opportunity>
     */
    /*  public static List<Opportunity> sendNotificationAndUpdateStage(Opportunity oppty, List<String> sendBackTypes){
         // notify to FOS
        FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(oppty,sendBackTypes);       
                                
        oppty.StageName = GlobalConstants.DO_ISSUANCE;
        oppty.FOS_Stage__c = GlobalConstants.DO_ISSUANCE;
        oppty.Sub_Stage__c = GlobalConstants.DO_GEN_SUB_STAGE;
        oppty.DO_Number__c = Utility.getDONumber(oppty.Id); // this needs to update based on format
        
        return new List<Opportunity>{oppty};
    }*/

    /** @description To get sendback fields objectwrapper based on the input variable
     * @param inputvar 
     * @return  List<ObjectWrapper>
     */
    public static List<ObjectWrapper> getbjectWrapper(ValidationFrameworkService.InputVariables inputvar){

        List<ObjectWrapper> objectWrapperList = new List<ObjectWrapper>();
       
        List<ValidationFrameworkService.OutputVariables> outputvariables =
                                                                 CPCValidationFrameworkHandler.intitiateAction(
                                                                        new List<ValidationFrameworkService.InputVariables>{inputvar});
        
        if(outputvariables!=null && !outputvariables.isEmpty()){
           
            ValidationFrameworkService.OutputVariables outputVariable = outputvariables[0];
            objectWrapperList = getSendBackFieldWrapper(inputvar.recId,
                                                            outputVariable.fieldsToBeSentToFOS,
                                                            outputVariable.objectWiseExternalIdValues);     
        }
        return objectWrapperList;
    }

    /** @description To get dedupe verification wrapper
     * @return  List<ObjectWrapper>
     */
    public static Object getDedupeVerificatonWrapper(Id opportunityId,User caseOwner,List<Applicant__c> probableMatchApplicants,Case dedupeCase){
        Object result;
		String cpcRemarkToBeReturned = '';
        String actualRemark = '';
        List<Applicant__c> applicantList =  new List<Applicant__c>();
        Map<String,String> parsingMetadata = DedupeScreenController.getDifferentiatorMetadata(); 
        for(Applicant__c testApplicant : probableMatchApplicants){
             if(testApplicant.CPC_Remarks__c != NULL){
                 applicantList.add(testApplicant);
             }
        }
        if(applicantList!=null && !applicantList.isEmpty()){
            JSONGenerator jsonGen = JSON.createGenerator(true);
            jsonGen.writeStartObject();
            jsonGen.writeStringField('status', GlobalConstants.SEND_BACK_ACTION);
            if(caseOwner != null){
                jsonGen.writeStringField('cpcName', caseOwner.Name);
                if(caseOwner.SAP_Id__c != null){
                	jsonGen.writeStringField('cpcCode', caseOwner.SAP_Id__c);
                }
            }
                
            jsonGen.writeFieldName('objectWrapperList');
            jsonGen.writeStartArray();
            for(Applicant__c applicant : applicantList){
                jsonGen.writeStartObject();
                if(String.isNotBlank(applicant.External_Customer_Id__c)){
                jsonGen.writeStringField('recordId',applicant.External_Customer_Id__c);
                }
                jsonGen.writeStringField('applicantId',applicant.Applicant_Id__c);
                if(String.isNotBlank(applicant.CPC_Remarks__c)){
                    String cpcRemarks = applicant.CPC_Remarks__c;
                    if(cpcRemarks.contains(parsingMetadata.get('Differentiator Between Two Remarks'))){
                        List<String> cpcRemarksList = cpcRemarks.split(parsingMetadata.get('Differentiator Between Two Remarks'));
                        actualRemark = '';
                        for(String testRemark : cpcRemarksList){
                            if(testRemark.contains(parsingMetadata.get('Differentiator Between Timestamp&Remarks'))){
                                actualRemark = testRemark.substringAfterLast(parsingMetadata.get('Differentiator Between Timestamp&Remarks'));
                                cpcRemarkToBeReturned = cpcRemarkToBeReturned + '\n' + actualRemark;
                            }
                        }  
                    }
                    jsonGen.writeStringField('cpcRemarks',cpcRemarkToBeReturned);
                }
                jsonGen.writeEndObject();
            }
            jsonGen.writeEndArray();
            jsonGen.writeFieldName('caseTAT');
            jsonGen.writeStartObject();
            CaseTAT dedupeCaseTAT = populateCaseTAT(dedupeCase);
            jsonGen.writeNumberField('TotalInMins', dedupeCaseTAT.TotalInMins);
            jsonGen.writeNumberField('ActualInMins', dedupeCaseTAT.ActualInMins);
            jsonGen.writeNumberField('IdleInMins', dedupeCaseTAT.IdleInMins);
            jsonGen.writeEndObject();
            jsonGen.writeEndObject();
            result = JSON.deserializeUntyped(jsonGen.getAsString());
                }
        return result;
        
    }

    /** @description To form the sendbackfields wrapper
     * @param oppId 
     * @param fieldsToBeSentToFOS 
     * @param objectWiseExternalIdValuesString 
     * @return  List<ObjectWrapper>
     */
    public static List<ObjectWrapper> getSendBackFieldWrapper(String oppId,
                                               String fieldsToBeSentToFOS,
                                                String objectWiseExternalIdValuesString){
      
        Map<String,String> objectWiseExternalIdValues = new Map<String,String>();
        Map<String,Map<String, List<String>>> objectSectionWiseMap = new Map<String,Map<String, List<String>>>();
        List<ObjectWrapper> objectWrapperList = new List<ObjectWrapper>();
        
        if(String.isNotBlank(fieldsToBeSentToFOS)){
            if(String.isNotBlank(objectWiseExternalIdValuesString)){
                objectWiseExternalIdValues = (Map<String,String>)JSON.deserialize(objectWiseExternalIdValuesString,Map<String,String>.class);
            }
            objectSectionWiseMap = (Map<String,Map<String, List<String>>>)JSON.deserialize(fieldsToBeSentToFOS,Map<String,Map<String, List<String>>>.class);
            if(objectSectionWiseMap !=null){
                for(String key : objectSectionWiseMap.keyset()){
                    String objectName = key.split('-')[0];
                    Map<String, List<String>> sectionMap = new Map<String, List<String>>();
                    sectionMap = objectSectionWiseMap.get(key);
                    List<SectionWrapper> sectionWrapList = new List<SectionWrapper>();
                    for(String sectionkey : sectionMap.keyset()){
                        SectionWrapper sectionWrap = new SectionWrapper();
                        sectionWrap.sectionName = sectionkey;
                        sectionWrap.fieldsList = sectionMap.get(sectionkey);
                        if(!sectionWrap.fieldsList.isEmpty() && sectionWrap.fieldsList.size() > 1){
                           sectionWrap.CPCRemarks = sectionWrap.fieldsList.get(sectionWrap.fieldsList.size()-1); 
                           sectionWrap.fieldsList.remove(sectionWrap.fieldsList.size()-1);
                        }
                        sectionWrapList.add(sectionWrap);
                    }
                    ObjectWrapper objWrap = new ObjectWrapper();
                    objWrap.objectName = objectName;
                    objWrap.sectionDetails = sectionWrapList;
                    objWrap.recordId = objectWiseExternalIdValues.get(key.split('-')[1]);
                    if(objWrap.objectName == GlobalConstants.APPLICANT || objWrap.objectName == GlobalConstants.APPLICANT_OBJECT){
                        objWrap = enhanceObjectWrapperList(objWrap,objWrap.recordId);
                    }
                    objectWrapperList.add(objWrap);
                }
            }
        }
        return objectWrapperList;
        }
        
    
    
    /**
     * @description This method will add 2 parameters in Objectwrapper
     * @param ObjectWrapper currentObjectWrapper,String currentApplicantId
     * @return ObjectWrapper
     */
    private static ObjectWrapper enhanceObjectWrapperList(ObjectWrapper currentObjectWrapper,String currentApplicantId){
        
        if(applicantWithRelatedPartyRelationships != NULL && applicantWithRelatedPartyRelationships.keyset().contains(currentApplicantId)){
            for(Party_Relationship__c partyRelation : applicantWithRelatedPartyRelationships.get(currentApplicantId)){
                if(partyRelation.Is_Primary__c){
                    currentObjectWrapper.primaryApplicantId = partyRelation.Applicant__r.External_Customer_Id__c;
                    currentObjectWrapper.primaryRole = partyRelation.Type__c;
                }
            }
        }
      
        return currentObjectWrapper;  
    }
    

private static Integer getCaseActualWorkingTime(List<Case> caseList){
        Integer actualWorkingTimeInMinutes = 0;
        for(Case currentCase : caseList){
            if(currentCase.Actual_Time_Spent_In_Mins__c != null){
                actualWorkingTimeInMinutes =  Integer.valueOf(actualWorkingTimeInMinutes + currentCase.Actual_Time_Spent_In_Mins__c);  
            }                            
        }
        return actualWorkingTimeInMinutes;
    }
    
    /**
     * To populate TAT variables
     * @param caseInstance to populate TAT
     * @return
     */
     private static CaseTAT populateCaseTAT(Case caseInstance){
        // TVR Case TAT Calculation                                           
        CaseTAT caseTATInstance = new CaseTAT();
        caseTATInstance.TotalInMins = caseInstance.Total_Time_Spent_In_Mins__c == NULL ? 0 : (Integer)caseInstance.Total_Time_Spent_In_Mins__c;
        caseTATInstance.ActualInMins = caseInstance.Actual_Time_Spent_In_Mins__c == NULL ? 0 : (Integer)caseInstance.Actual_Time_Spent_In_Mins__c;
        caseTATInstance.IdleInMins = caseInstance.Idle_Time_Spent_In_Mins__c == NULL ? 0 : (Integer)caseInstance.Idle_Time_Spent_In_Mins__c;  
        return caseTATInstance;   
    }

    /**
     * To calculate overall TAT
     * @param oppInstance Opportunity instance
     * @return
     */
    private static OverAllTATWrapper calculateOverallTATPreDO(Opportunity oppInstance){
        OverAllTATWrapper overAllTAT = new OverAllTATWrapper();
        
        if(oppInstance.CPC2_Exit_Timestamp__c != null && oppInstance.CPC2_Entry_TimeStamp__c != null){
            overAllTAT.totalTimeSpentInMins = (Integer)(((oppInstance.CPC2_Exit_Timestamp__c).getTime() - (oppInstance.CPC2_Entry_TimeStamp__c).getTime())/ (1000 * 60));
        }
        if(oppInstance.CPC2_Actual_Time_Spent_In_Mins__c != null){
            overAllTAT.actualTimeSpentInMins = (Integer)oppInstance.CPC2_Actual_Time_Spent_In_Mins__c;
        }
        if(overAllTAT.totalTimeSpentInMins != null && overAllTAT.actualTimeSpentInMins != null){
            overAllTAT.IdleTimeSpentInMins = (Integer)(overAllTAT.totalTimeSpentInMins - overAllTAT.actualTimeSpentInMins);
        }
        overAllTAT.CPC2EntryTime = oppInstance.CPC2_Entry_TimeStamp__c != null ? DateTime.valueOf(oppInstance.CPC2_Entry_TimeStamp__c).format('HH:mm:ss','Asia/Kolkata'): '';
        overAllTAT.CPC2ExitTime = oppInstance.CPC2_Exit_Timestamp__c != null ? DateTime.valueOf(oppInstance.CPC2_Exit_Timestamp__c).format('HH:mm:ss','Asia/Kolkata'):''; 
      
        return overAllTAT;  
    }

    /**
     * To calculate overall TAT
     * @param oppInstance Opportunity instance
     * @return
     */
    private static OverAllTATWrapper calculateOverallTATPostSanction(Opportunity newRecord){
        OverAllTATWrapper overAllTAT = new OverAllTATWrapper();
        
            if(newRecord.CPC1_Exit_Timestamp__c != null && newRecord.CPC1_Entry_TimeStamp__c != null){
                overAllTAT.totalTimeSpentInMins = (Integer)(((newRecord.CPC1_Exit_Timestamp__c).getTime() - (newRecord.CPC1_Entry_TimeStamp__c).getTime())/ (1000 * 60));
            }
            if(newRecord.CPC1_Actual_Time_Spent_In_Mins__c != null){
                overAllTAT.actualTimeSpentInMins = (Integer)newRecord.CPC1_Actual_Time_Spent_In_Mins__c;
            }
            if(overAllTAT.totalTimeSpentInMins != null && overAllTAT.actualTimeSpentInMins != null){
                overAllTAT.IdleTimeSpentInMins = (Integer)(overAllTAT.totalTimeSpentInMins - overAllTAT.actualTimeSpentInMins);
            }
            overAllTAT.CPC1EntryTime = newRecord.CPC1_Entry_TimeStamp__c != null ? DateTime.valueOf(newRecord.CPC1_Entry_TimeStamp__c).format('HH:mm:ss','Asia/Kolkata'): '';
            overAllTAT.CPC1ExitTime = newRecord.CPC1_Exit_Timestamp__c != null ? DateTime.valueOf(newRecord.CPC1_Exit_Timestamp__c).format('HH:mm:ss','Asia/Kolkata'): '';
        
       
        return overAllTAT;  
    }

    /** @description To form the cormExpression with delay //Added as a part of MT-3013
     * @return  String
     */    
    public static String createCronExp() {
        App_Constants__mdt delayMdt = App_Constants__mdt.getInstance('PreDORetryDelayDuration');

        Integer minutesFromNow = Integer.valueOf(delayMdt.value__c);
        Datetime scheduledTime = Datetime.now().addMinutes(minutesFromNow);

        // Format the time into a CRON expression
        String cronExpression = String.format(
            '0 {0} {1} {2} {3} ?', 
            new String[] {
                String.valueOf(scheduledTime.minute()),
                String.valueOf(scheduledTime.hour()),
                String.valueOf(scheduledTime.day()),
                String.valueOf(scheduledTime.month())
            }
        );

        return cronExpression;
    }
    
           /**
         * Creates Loan_TAT__c records based on Case data
         * @param cases List of Cases to process
         * @return List<Loan_TAT__c> List of created TAT records
         */
        public static List<Loan_TAT__c> createLoanTATRecords(Opportunity currentOppty, List<Case> cases) {
            List<Loan_TAT__c> tatRecordsToInsert = new List<Loan_TAT__c>();
            String tatType;
            
            // Group cases by some related field, assuming there's a Loan__c lookup on Case
            Map<Id, List<Case>> casesByLoanId = new Map<Id, List<Case>>();
            System.debug('SVK cases : '+cases);
            for (Case caseRecord : cases) {
                // Assuming there's a Loan__c field on Case - replace with your actual field
                Id loanId = caseRecord.Loan_Application__c;
                
                if (loanId != null) {
                    if (!casesByLoanId.containsKey(loanId)) {
                        casesByLoanId.put(loanId, new List<Case>());
                    }
                    casesByLoanId.get(loanId).add(caseRecord);
                }
            }
            
            // Process each loan's cases
            for (Id loanId : casesByLoanId.keySet()) {
                List<Case> loanCases = casesByLoanId.get(loanId);
                
                // Calculate Queuing TAT (minimum idle time across cases)
                Decimal queuingTAT = null;
            Decimal queuingTATInBusinessHours = null;
                for (Case caseRecord : loanCases) {
                    Decimal idleTime = caseRecord.Idle_Time_Spent_In_Mins__c;
                    if (idleTime != null) {
                        if (queuingTAT == null || idleTime < queuingTAT) {
                            queuingTAT = idleTime;
                        }
                    }
                
                // Calculate Queuing TAT in Business Hours (minimum across cases)
                Decimal idleTimeInBusinessHours = caseRecord.Queuing_TAT_in_Business_Hours__c;
                if (idleTimeInBusinessHours != null) {
                    if (queuingTATInBusinessHours == null || idleTimeInBusinessHours < queuingTATInBusinessHours) {
                        queuingTATInBusinessHours = idleTimeInBusinessHours;
                    }
                }
                }
                
                // Default to 0 if no idle time found
                queuingTAT = queuingTAT == null ? 0 : queuingTAT;
            queuingTATInBusinessHours = queuingTATInBusinessHours == null ? 0 : queuingTATInBusinessHours;
                
                // NEW LOGIC: Calculate Processing TAT as MAX(ClosedDate) - MIN(In_Progress_Date__c)
                DateTime earliestInProgressDate = null;
                DateTime latestClosedDate = null;
            Decimal processingTATInBusinessHours = 0;
                
                for (Case caseRecord : loanCases) {
                    // Find earliest In_Progress_Date__c
                    if (caseRecord.In_Progress_Date__c != null) {
                        if (earliestInProgressDate == null || caseRecord.In_Progress_Date__c < earliestInProgressDate) {
                            earliestInProgressDate = caseRecord.In_Progress_Date__c;
                        }
                    }
                    
                    // Find latest ClosedDate
                    if (caseRecord.ClosedDate != null) {
                        if (latestClosedDate == null || caseRecord.ClosedDate > latestClosedDate) {
                            latestClosedDate = caseRecord.ClosedDate;
                        }
                    }
                
                // Calculate Processing TAT in Business Hours (sum across cases)
                Decimal caseProcessingTATInBusinessHours = caseRecord.Processing_TAT_in_Business_Hours__c;
                if (caseProcessingTATInBusinessHours != null) {
                    processingTATInBusinessHours += caseProcessingTATInBusinessHours;
                }
                }
                
                Decimal processingTAT = 0;
                if (earliestInProgressDate != null && latestClosedDate != null) {
                    // Calculate the difference in minutes
                    Long diffInMillis = latestClosedDate.getTime() - earliestInProgressDate.getTime();
                processingTAT = diffInMillis / (1000.0 * 60); // Convert milliseconds to minutes
                }
                
                // Calculate Case TAT (sum of Queueing TAT + Processing TAT)
                Decimal caseTAT = queuingTAT + processingTAT;
                
                if(currentOppty.StageName == GlobalConstants.STAGE_POST_SANCTION){
                    tatType = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE;
                }else{
                    tatType = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE;
                }
                
                // Create the Loan_TAT__c record
                Loan_TAT__c tatRecord = new Loan_TAT__c(
                    Loan__c = currentOppty.Id,
                    Queuing_TAT__c = queuingTAT,
                    Processing_TAT__c = processingTAT,
                    Queuing_TAT_in_Business_Hours__c = queuingTATInBusinessHours,
                    Processing_TAT_in_Business_Hours__c = processingTATInBusinessHours,
                    TAT_Type__c = tatType,
                    From__c = Datetime.now()
                );
                System.debug('SVK tatRecord : '+tatRecord);
                tatRecordsToInsert.add(tatRecord);
            }
            
            // Insert records if not being called in a test context
            if (!Test.isRunningTest()) {
                insert AS SYSTEM tatRecordsToInsert;
            }
            
            return tatRecordsToInsert;
        }


    
     /** @description wrapper class for Pre-DO verification */
    public class PreDOWrapper{
        
        /*property for holding preDOVerification details*/
        public Object preDOVerification;
        
        /*property for tvrVerification details*/
        public Object tvrVerification;
        
        /*property for disbursementVerification details*/
        public Object disbursementVerification;
        
        /*property for Other details*/
        public Object rcLimitVerification;
        
         /* List of system validations */
        public Object systemValidations;

        // PL-2010 - Start
        /* Dedupe verification details (BOT PL) */
        public Object dedupeVerification;
        // PL-2010 - End
        
        /* Overall CPC TAT Information */
        public Object cpcOverallTAT ;
    }
    
    /** @description wrapper class for Post Sanction verification */
      public class PostSanctionWrapper{
          
        /*property for holding preDOVerification details*/
        public Object postSanctionVerification;
          
        /*property for tvrVerification details*/
        public Object dedupeVerification;
          
           /* List of system validations */
        public Object systemValidations;

        /* Loan Application Record */
        public Object loanApplication;

        /* Overall CPC TAT Information */
        public Object cpcOverallTAT ;
    }

     /**
    * @description wrapper for details for Object
    */
    public class VerificationResponseWrapper{
        
        /*property for holding  objectWrapperList*/
        public List<ObjectWrapper> objectWrapperList;
        
        /*property for holding  status*/
        public String status;
        
        /*property for holding  cpc name*/
        public String cpcName;
        
        /*property for holding  cpc code*/
        public String cpcCode;
        
        /*property for holding cpc hold reason*/
        public String tvrHoldReason;
        
        /*property for holding cpc remarks*/
        public String tvrCPCRemarks;

        /*property for holding Case Level TAT*/
        public Object caseTAT;

        public List<TVRQuestionairController.SectionWrapper> tvrSectionWrapperList;
       
    }

    /**
    * @description wrapper for details for Object
    */
    public class ObjectWrapper{

        /*property for holding object external Id*/
        public String recordId;

        /*property for holding Object Name*/
        public String objectName;

        /*property for holding list section details */
        public List<SectionWrapper> sectionDetails;
        
        //ADDED AS PART OF AS & BO
        /*property for holding Primary Applicant with with BO/AS is associated*/
        public String primaryApplicantId;

        /*property for holding Primary role with above Primary Applicant*/
        public String primaryRole;
    }

    /**
    * @description wrapper for holding section details
    */
    private class SectionWrapper{

        /*property for holding section name*/
        String sectionName;

        /*property for holding CPC Remarks for a section*/
        String CPCRemarks;

        /*property for holding section wise Send Back fields list*/
        List<String> fieldsList;
    }

    /**
    * @description wrapper for holding Loan details
    */
    private class LoanApplicationWrapper{
            
        /*property for holding Id*/
        String Id;

        /*property for holding Application Id*/
        String Application_Id;

        /*property for holding FCU Status*/
        String FCU_Status;

        /*property for holding FCU Sampled Status*/
        String FCU_Sampled_Status;

        /*property for holding FCU Sampler Remarks*/
        String FCU_Sampler_Remarks;

        /*property for holding FCU Vendor Remarks*/
        String FCU_Vendor_Remarks;

        /*property for holding CPC1 Sendback Count*/
        Integer CPC1_Sendback_Count;
        
        /*property for holding FCU Manager Remarks*/
        String FCU_Manager_Remarks;
        
        /*property for holding FCU Action Date Time*/
        String FCU_Action_Date_Time;
        
        /*property for holding FCU Approver Remarks*/
        String FCU_Approver_Remarks;
    }

    /**
    * @description wrapper for holding Overall TAT details
    */
    private class OverAllTATWrapper{

        /*property for TotalInMins*/
        Integer totalTimeSpentInMins;

        /*property for ActualInMins*/
        Integer actualTimeSpentInMins;

        /*property for IdleInMins*/
        Integer IdleTimeSpentInMins;

        /*property for holding CPC1 Entry Time*/
        String CPC1EntryTime;

        /*property for holding CPC1 Exit Time*/
        String CPC1ExitTime;

        /*property for holding CPC2 Entry Time*/
        String CPC2EntryTime;
        
        /*property for holding CPC2 Exit Time*/
        String CPC2ExitTime;
    }
    
    /**
    * @description wrapper for holding Case TAT details
    */
    private class CaseTAT{

        /*property for TotalInMins*/
        Integer TotalInMins;

        /*property for ActualInMins*/
        Integer ActualInMins;

        /*property for IdleInMins*/
        Integer IdleInMins;

    }
}