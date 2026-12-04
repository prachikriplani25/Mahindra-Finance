/**
* @author Salesforce.com Foundation
* @date 2014
*
* @description TriggerHandler Handler class for LoanTrigger
*/
public without sharing class LoanTriggerHandler extends TriggerHandler {
    public static String LOAN_RECORD_TYPE_LABEL = GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_LABEL;
    public static String LOAN_APPLICATION_RECORD_TYPE_ONEAPP_LABEL = GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_ONEAPP_LABEL;
    
	public override void beforeInsert(){
        updateDefaultRecordType((List<Opportunity>)Trigger.New);
    }    

    public override void afterInsert() {




        List<sObject> newRecordList = this.getBusinessUnitNewList(LOAN_RECORD_TYPE_LABEL);
        Map<Id, sObject> newRecordMap = this.getBusinessUnitNewMap(LOAN_RECORD_TYPE_LABEL);
        if(newRecordList != null){
        //generateDocumentChecklists(newRecordList);
        // Create track History records
        TATGenericHelper.trackHistorySync(newRecordMap, 'Opportunity');
        Map<Id, sObject> oldRecordMap = new Map<Id, sObject>();
        Map<String, Map<Id, sObject>> filteredMaps = buildFilteredMapsForTVRAndQC(newRecordMap, oldRecordMap, false);
        createTVRTask(filteredMaps.get('tvrOld'), filteredMaps.get('tvrNew'));
    }
    }
    
    public override void afterUpdate() {
        List<sObject> newRecordList = this.getBusinessUnitNewList(LOAN_RECORD_TYPE_LABEL);
        Map<Id, sObject> newRecordMap = this.getBusinessUnitNewMap(LOAN_RECORD_TYPE_LABEL);
        Map<Id, sObject> oldRecordMap = this.getBusinessUnitOldMap(LOAN_RECORD_TYPE_LABEL);
        List<Opportunity> loanForCheckList = new List<Opportunity>();
        if(newRecordList != null){
        for(Opportunity newLoan : (List<Opportunity>)newRecordList)
        {
           
            Opportunity oldLoan = (Opportunity)oldRecordMap.get(newLoan.Id);
            if(newLoan.StageName != oldLoan.StageName || newLoan.Sub_Stage__c != oldLoan.Sub_Stage__c)
            {
                loanForCheckList.add(newLoan);
            }else if(newLoan.DO_Issuance_Date__c != oldLoan.DO_Issuance_Date__c)
            {
                if(oldLoan.DO_Issuance_Date__c == null){
                    loanForCheckList.add(newLoan);
                }
            }
        
        }
        if(loanForCheckList != null && !loanForCheckList.isEmpty()){
            //generateDocumentChecklists(loanForCheckList);
        }
        // Create track History records
        TATGenericHelper.trackHistorySync(newRecordMap,oldRecordMap, 'Opportunity');
        // Build filtered maps for TVR and QC, excluding PL opportunities where CPC Verification is not required
        Map<String, Map<Id, sObject>> filteredMaps = buildFilteredMapsForTVRAndQC(newRecordMap, oldRecordMap, true);
        createTVRTask(filteredMaps.get('tvrOld'), filteredMaps.get('tvrNew'));
        sampligLogicToUpdateQCFlag(filteredMaps.get('qcOld'), filteredMaps.get('qcNew'));
        }
        // Assign RCU Manager along with the underwriter when FOS sends RCU Required = true (OneApp and Vehicle Loan).
        RCUManagerAssignmentService.assignRcuManagers((List<Opportunity>) Trigger.new, (Map<Id, Opportunity>) Trigger.oldMap);
    }
    
    /*******************************************************************************************************
* @description generateDocumentChecklists 
* @param loans
*/
    /*public void generateDocumentChecklists(List<Opportunity> loans) {
        Map<Id,Id> loanIdsBySobjectIds = new Map<Id,Id>();
        for(Opportunity loan : loans){
            loanIdsBySobjectIds.put(loan.Id, loan.Id);
        }
        createChecklists('Opportunity', loans, loanIdsBySobjectIds);
        if(Trigger.isUpdate){
            
            List<Applicant__c> applicants = [Select Id,Name, Loan__c  From Applicant__c where Loan__c In :loans WITH SYSTEM_MODE];
            for(Applicant__c applicant : applicants){
                loanIdsBySobjectIds.put(applicant.Id, applicant.Loan__c);
            }
            createChecklists('Applicant__c', applicants, loanIdsBySobjectIds);
            
            List<Loan_Asset__c> loanAsssets = [Select Id,Name, Loan__c, Loan__r.DO_Issuance_Date__c,Loan__r.StageName  From Loan_Asset__c where Loan__c In :loans WITH SYSTEM_MODE];
            for(Loan_Asset__c asset : loanAsssets){
                loanIdsBySobjectIds.put(asset.Id, asset.Loan__c);
            }
            createChecklists('Loan_Asset__c', loanAsssets, loanIdsBySobjectIds);
        }
        
    }*/
    
    /*******************************************************************************************************
* @description testSetup 
* @param sobjectName
* @param sobjectRecords
*/
    /*public void createChecklists(String sobjectName, List<Sobject> sobjectRecords, Map<Id,Id> loanIdBySobjectId) {
        RuleEngineHandler getDocChecklists = new RuleEngineHandler();
        Set<String> sObjectIds = new Set<String>();
        List<Document_Checklist__c> checklistsToInsert = new List<Document_Checklist__c>();
        for (Sobject each : sobjectRecords) {
            sObjectIds.add(each.Id);
        }
        
        if (sObjectIds.isEmpty()) {
            return;
        }
        
        Map<Id, Sobject> sobjectsById;
        sobjectsById = new Map<Id, sObject>(sobjectRecords);
        
        Map<Id, Set<String>> documentMasterIdsByApplicant = getDocumentIds(getDocChecklists.main(sobjectName, sObjectIds, new Set<String>(), 'Document Checklist'));
        Map<String,Document_Master__c> docMasterMap = new Map<String,Document_Master__c>();
        Set<String> masterids = new Set<String>();
        for(Set<String> mastersSet : documentMasterIdsByApplicant.values())
        {
            masterids.addAll(mastersSet);
        }
        for(Document_Master__c each : [SELECT Id,Name,Document_ID__c ,
                                       Document_Sub_Category__c, Document_Name__c, Document_Category__c, 
                                       PDD__c ,Physical_Copy_Required__c
                                       FROM Document_Master__c
                                       WHERE Document_ID__c IN: masterids And Active__c = true WITH SYSTEM_MODE ]){
                                           
                                           docMasterMap.put(each.Document_ID__c,each);                                 
                                       }
        Map<Id, Set<String>> existingMap = getExistingMasters(sobjectName, loanIdBySobjectId);
        for (Id each : documentMasterIdsByApplicant.keySet()) {
            for (String eachMasterId : documentMasterIdsByApplicant.get(each)) {
                if(!existingMap.containsKey(loanIdBySobjectId.get(each)) || !(existingMap.get(loanIdBySobjectId.get(each)).contains(eachMasterId))){
                    Document_Master__c currentRec = docMasterMap.containsKey(eachMasterId) ? docMasterMap.get(eachMasterId) : null; 
                    Id opportunityId = loanIdBySobjectId.get(each);
                    if(currentRec != null && ((Opportunity)trigger.newmap.get(opportunityId)).StageName != 'DO Issuance')
                    {
                        Document_Checklist__c newRecord = createDocumentChecklist(each, eachMasterId, sobjectName, sobjectRecords, loanIdBySobjectId, currentRec, sobjectsById); 
                        checklistsToInsert.add(newRecord);
                    }else if(currentRec != null && ((Opportunity)trigger.newmap.get(opportunityId)).StageName == 'DO Issuance' ){
                        if(((Opportunity)trigger.newmap.get(opportunityId)).DO_Issuance_Date__c != null &&
                           currentRec.PDD__c  ){
                               Document_Checklist__c newRecord = createDocumentChecklist(each, eachMasterId, sobjectName, sobjectRecords, loanIdBySobjectId, currentRec, sobjectsById); 
                               checklistsToInsert.add(newRecord);
                           }else if(currentRec.Physical_Copy_Required__c == 'Yes'){
                               Document_Checklist__c newRecord = createDocumentChecklist(each, eachMasterId, sobjectName, sobjectRecords, loanIdBySobjectId, currentRec, sobjectsById); 
                               checklistsToInsert.add(newRecord);
                           }
                    }
                }
            }
        }
        if ( !checklistsToInsert.isEmpty()){
            insert AS SYSTEM checklistsToInsert;
        }
        
    }*/
    
    public document_Checklist__c createDocumentChecklist(Id each, String eachMasterId, String sobjectName, List<Sobject> sobjectRecords, 
                                                         Map<Id,Id> loanIdBySobjectId, Document_Master__c currentRec, Map<Id, Sobject> sobjectsById){
                                                             Document_Checklist__c newRecord = new Document_Checklist__c
                                                                 ( Document_Master__r = new Document_Master__c(Document_ID__c = eachMasterId),
                                                                  Sub_Category__c = currentRec.Document_Sub_Category__c,
                                                                  Document_Name__c = currentRec.Document_Name__c,
                                                                  Category__c = currentRec.Document_Category__c
                                                                 );
                                                             if(sobjectName == 'Applicant__c'){
                                                                 newRecord.Applicant__c = each;
                                                                 newRecord.Loan__c = ((Applicant__c)sobjectsById.get(each)).Loan__c;
                                                             }
                                                             if(sobjectName == 'Loan_Asset__c'){
                                                                 newRecord.Loan__c = ((Loan_Asset__c)sobjectsById.get(each)).Loan__c;
                                                             }if(sobjectName == 'Opportunity'){
                                                                 newRecord.Loan__c = each;
                                                             }if(sobjectName == 'Loan_Asset__c' && 
                                                                 ((Loan_Asset__c)sobjectsById.get(each)).Loan__r.StageName == 'DO Issuance' && 
                                                                 ((Loan_Asset__c)sobjectsById.get(each)).Loan__r.DO_Issuance_Date__c != Null){
                                                                     newRecord.Deferred_Till_Date__c = ((Loan_Asset__c)sobjectsById.get(each)).Loan__r.DO_Issuance_Date__c + 
                                                                         GlobalConstants.DEFERRAL_TILL_DATE;
                                                                 }
                                                             return newRecord;
                                                         }
    
    private Map<Id, Set<String>> getDocumentIds(String breJSONString) {
        Map<Id, Set<String>> returnValue = new Map<Id, Set<String>>();
        Map<String, Object> applicantChecklists = (Map<String, Object>) JSON.deserializeUntyped(breJSONString);
        Map<String, Object> checklists = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(applicantChecklists.get('Value')));
        if(checklists != Null && checklists.keySet().size() > 0){
            for (String each : checklists.keySet()) {
                Set<String> masterIds = new Set<String>();
                List<Object> checklistsOfApp = (List<Object>) JSON.deserializeUntyped(JSON.serialize(checklists.get(each)));
                for (Object eachObject : checklistsOfApp) {
                    Map<String, Object> objProperties = (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(eachObject));
                    masterIds.add((String) objProperties.get('TV'));
                }
                returnValue.put(each, masterIds);
            }
        }
        return returnValue;
    }
    
    private Map<Id, Set<String>> getExistingMasters(String sobjectName, Map<Id, Id> loanIdBySobjectId){
        List<Document_Checklist__c> lstRecords = [Select Loan__c ,Document_Master__r.Document_Id__c
                                                  From Document_Checklist__c
                                                  WHERE Loan__c In :loanIdBySobjectId.values()
                                                  WITH SYSTEM_MODE];
        
        Map<Id, Set<String>> existingMap = new Map<Id, Set<String>>();
        for(Document_Checklist__c checklist : lstRecords){
            if(existingMap.containsKey(checklist.Loan__c)){
                existingMap.get(checklist.Loan__c).add(checklist.Document_Master__r.Document_Id__c);
            }else{
                existingMap.put(checklist.Loan__c,new Set<String>{checklist.Document_Master__r.Document_Id__c});
            }
        }
        return existingMap;
    }
    
    
    /**
* @description : Builds filtered record maps for TVR and QC by excluding PL opportunities
*                where CPC Verification is not required.
*                TVR  — skips Personal Loan records in Pre-DO stage with Pre-DO CPC Verification Required = No
*                QC   — additionally skips Personal Loan records in Post Sanction stage with Post Sanction CPC Verification Required = No
* @param newRecordMap - new records map
* @param oldRecordMap - old records map (may be empty for insert context)
* @return Map with keys: tvrNew, tvrOld, qcNew, qcOld
*/
    private Map<String, Map<Id, sObject>> buildFilteredMapsForTVRAndQC(
        Map<Id, sObject> newRecordMap,
        Map<Id, sObject> oldRecordMap,
        Boolean buildQCMaps
    ) {
        Map<Id, Schema.RecordTypeInfo> oppRTInfoMap = Opportunity.sObjectType.getDescribe().getRecordTypeInfosById();
        Map<Id, sObject> tvrNewRecordMap = new Map<Id, sObject>();
        Map<Id, sObject> tvrOldRecordMap = new Map<Id, sObject>();
        Map<Id, sObject> qcNewRecordMap  = new Map<Id, sObject>();
        Map<Id, sObject> qcOldRecordMap  = new Map<Id, sObject>();
        for (Id oppId : newRecordMap.keySet()) {
            Opportunity newOpp    = (Opportunity) newRecordMap.get(oppId);
            String      rtDevName = oppRTInfoMap.get(newOpp.RecordTypeId).getDeveloperName();
            Boolean isPlPreDoNoCPC = rtDevName == 'Personal_Loan'
                && newOpp.StageName == GlobalConstants.STAGE_PRE_DO
                && newOpp.Pre_DO_CPC_Verification_Required__c == GlobalConstants.NO;

            // Checks to skip TVR case creation for Internal BT Vehicle Loan in Pre-DO stage with WL Product Type = PAIBT
            Boolean isPaibtInternalBtVehicleLoan = rtDevName == GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_API_NAME
                                                    && newOpp.StageName == GlobalConstants.STAGE_PRE_DO
                                                    && newOpp.Contract_Type__c == GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE
                                                    && (newOpp.WL_Product_Type__c == GlobalConstants.WL_PRODUCT_TYPE_PAIBT || newOpp.WL_Product_Type__c == GlobalConstants.WL_PRODUCT_TYPE_PAIBTWA);

            Boolean skipTvr = isPlPreDoNoCPC || isPaibtInternalBtVehicleLoan;
            // TVR: skip Pre-DO + No CPC
            // if (!isPlPreDoNoCPC) { commented this condition to add additional condition to skip tvy cases for IBT Vehicle Loan in Pre-DO stage with WL Product Type = PAIBT
            if (!skipTvr) {
                tvrNewRecordMap.put(oppId, newRecordMap.get(oppId));
                if (!oldRecordMap.isEmpty()) {
                    tvrOldRecordMap.put(oppId, oldRecordMap.get(oppId));
                }
            }
            // QC: skip Pre-DO + No CPC and Post Sanction + No CPC (only built for afterUpdate)
            if (buildQCMaps && !isPlPreDoNoCPC) {
                Boolean isPlPostSanctionNoCPC = rtDevName == 'Personal_Loan'
                    && newOpp.StageName == GlobalConstants.STAGE_POST_SANCTION
                    && newOpp.Post_Sanction_CPC_Verification_Required__c == GlobalConstants.NO;
                if (!isPlPostSanctionNoCPC) {
                    qcNewRecordMap.put(oppId, newRecordMap.get(oppId));
                    if (!oldRecordMap.isEmpty()) {
                        qcOldRecordMap.put(oppId, oldRecordMap.get(oppId));
                    }
                }
            }
        }
        return new Map<String, Map<Id, sObject>>{
            'tvrNew' => tvrNewRecordMap,
            'tvrOld' => tvrOldRecordMap,
            'qcNew'  => qcNewRecordMap,
            'qcOld'  => qcOldRecordMap
        };
    }

    /**
* @description : createTVRTask method for creating task when Opp Stage is Post Sanction, Manual TVR is done and no existing Task already
* @param oldLoan - old records
* @param newLoan - new records
* @return
*/
    public void createTVRTask(Map<Id, sObject> oldLoan, Map<Id, sObject> newLoan){
        Boolean createTask;
        List<Opportunity> newOppts = new List<Opportunity>();
        newOppts = newloan.values();
        List<Opportunity> oldOppts = new List<Opportunity>();
        oldOppts = oldloan.values();
        
        Map<Id, Opportunity> oldMapOppty = new Map<Id, Opportunity>();
        oldMapOppty.putAll(oldOppts);
        Map<Id, Opportunity> newMapOppty = new Map<Id, Opportunity>();
        newMapOppty.putAll(newOppts);
        Opportunity oldOpptyRecord; 
        Opportunity newOpptyRecord;
        List<Case> cases =new List<Case>();
        List<Opportunity> oppList = new List<Opportunity>();
        Set<TVR_Sampling_Logic__c> samplingLogicRecordsSet = new Set<TVR_Sampling_Logic__c>();
        List<TVR_Sampling_Logic__c> samplingLogicRecordsList = new List<TVR_Sampling_Logic__c>();
        //List<Group> cpcTaskOwner = [Select Id from Group Where DeveloperName =: GlobalConstants.CPC_EXECUTIVES AND Type = 'Queue' WITH SYSTEM_MODE];
        //Getting Record Types and All Sampling Custom Setting records.
        Map<ID,Schema.RecordTypeInfo> opportunityRecordTypesMap = Opportunity.sObjectType.getDescribe().getRecordTypeInfosById();
        Map<String, TVR_Sampling_Logic__c> samplingLogic = TVR_Sampling_Logic__c.getAll();
        Id activityRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
        try{
            for (Opportunity opp : newMapOppty.values()) 
            {   
                if(!oldMapOppty.isEmpty() && oldMapOppty.Keyset().contains(opp.id)){
                oldOpptyRecord = oldMapOppty.get(opp.id);
                }
                newOpptyRecord = newMapOppty.get(opp.id);
                /**
* In case of Opportunity insertion, Checking Stage, Substage, Manual TVR flag, CPC TVR Task Status
* In case of Opportunity updation, If Stage, Substage, Is_PreDO_Resubmitted__c is updated, Checking Stage, Substage, Manual TVR flag, CPC TVR Task Status
*/
                if(((!oldMapOppty.isEmpty() 
                    && (oldOpptyRecord.Sub_Stage__c != 'QC Audit' && (oldOpptyRecord.Stagename != newOpptyRecord.Stagename|| oldOpptyRecord.Sub_Stage__c != newOpptyRecord.Sub_Stage__c || ((oldOpptyRecord.Is_PreDO_Resubmitted__c != newOpptyRecord.Is_PreDO_Resubmitted__c && newOpptyRecord.Is_PreDO_Resubmitted__c == true))))) || oldMapOppty.isEmpty()) 
                   && (newOpptyRecord.Stagename == 'Pre-DO' && newOpptyRecord.Sub_Stage__c == 'CPC Verification' 
                    && newOpptyRecord.Manual_TVR__c == true && (newOpptyRecord.CPC_TVR_Task_Status__c == NULL || newOpptyRecord.CPC_TVR_Task_Status__c == 'Send Back') ))
                {
                    if(newOpptyRecord.Is_PreDO_Resubmitted__c == TRUE && newOpptyRecord.CPC_TVR_Task_Status__c != null){
                        if(newOpptyRecord.CPC_TVR_Task_Status__c == GlobalConstants.SEND_BACK){
                            createTask = TRUE;
                        }
                    }else{
                        for(TVR_Sampling_Logic__c testSamplingLogic : samplingLogic.values()){
                            // Getting appropriate Custom setting record
                            
                            //if(testSamplingLogic.Product__c == opportunityRecordTypesMap.get(opp.RecordTypeId).getName() 
                            //   && opp.Sector__c == testSamplingLogic.Vertical__c
                            if((testSamplingLogic.Vertical__c == GlobalConstants.All || testSamplingLogic.Vertical__c == opp.Sector__c)
                              && testSamplingLogic.Sampling_Type__c == GlobalConstants.Sampling_Type_CPC){
                                   
                                   //Checking value of current counter. Only when current counter == cut off counter, creating task. 
                                   if(testSamplingLogic.Current_Counter__c < (testSamplingLogic.Cut_Off_Counter__c-1)){
                                       testSamplingLogic.Current_Counter__c++;
                                   }else if(testSamplingLogic.Current_Counter__c == (testSamplingLogic.Cut_Off_Counter__c-1)){
                                       createTask = TRUE;
                                       //Resetting custom setting records current counter back to 0
                                       testSamplingLogic.Current_Counter__c = testSamplingLogic.Start_Count__c ;
                                   }
                                   samplingLogicRecordsList.add(testSamplingLogic);  
                               }
                        }
                    }
                    if(createTask == TRUE){
                        Case caseRec = new Case();
                        caseRec =CaseService.getCaseRec(opp,newOpptyRecord,activityRecordTypeId);
                        cases.add(caseRec);
                      	system.debug('cases-->'+cases);  
                        //Setting up CPC TVR Task status on opportunity
                        Opportunity TVRTaskStatusToUpdate = new Opportunity(Id = opp.Id, CPC_TVR_Task_Status__c = GlobalConstants.POSIDEX_TASK_STATUS_OPEN);
                    	oppList.add(TVRTaskStatusToUpdate);
                    }
                    
                    
                } 
            }
            if (cases != NULL && cases.size()>0){
                insert AS SYSTEM cases;
                if (oppList != NULL && oppList.size()>0){
                    update AS SYSTEM oppList;
                }  
            }
            if(samplingLogicRecordsList != NULL && !samplingLogicRecordsList.isEmpty()){
                samplingLogicRecordsSet.addAll(samplingLogicRecordsList);
                samplingLogicRecordsList.clear();
                samplingLogicRecordsList.addAll(samplingLogicRecordsSet);
                update AS SYSTEM samplingLogicRecordsList;
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High); 
            Log.saveLogs(); 
        }
        
        
    }
    
    /**
* @description : sampligLogicToUpdateQCFlag method for updating Opportunity QC_Required__c to true for every Cut_Off_Counter__c opportunity
* @param oldLoan - old records 
* @param newLoan - new records
* @return 
*/     
    public void sampligLogicToUpdateQCFlag(Map<Id, sObject> oldLoan, Map<Id, sObject> newLoan){       
        List<Opportunity> newOppts = new List<Opportunity>();
        newOppts = newloan.values();
        List<Opportunity> oldOppts = new List<Opportunity>();
        oldOppts = oldloan.values();
        Map<Id, Opportunity> oldMapOppty = new Map<Id, Opportunity>();
        oldMapOppty.putAll(oldOppts);
        Map<Id, Opportunity> newMapOppty = new Map<Id, Opportunity>();
        newMapOppty.putAll(newOppts);
        Opportunity oldOpptyRecord; 
        Opportunity newOpptyRecord;
        List<Opportunity> oppList = new List<Opportunity>();
        Set<TVR_Sampling_Logic__c> samplingLogicRecordsSet = new Set<TVR_Sampling_Logic__c>();
        List<TVR_Sampling_Logic__c> samplingLogicRecordsList = new List<TVR_Sampling_Logic__c>();
        //Getting Record Types and All Sampling Custom Setting records.
        Map<ID,Schema.RecordTypeInfo> opportunityRecordTypesMap = Opportunity.sObjectType.getDescribe().getRecordTypeInfosById();
        Map<String, TVR_Sampling_Logic__c> samplingLogic = TVR_Sampling_Logic__c.getAll();
        Boolean isQCNeededForSBA = App_Constants__mdt.getInstance('Skip_QC_SBA_Assignment').Value__c == 'true'? false : true;
        try{
            
            Set<Id> sbaOpportunities = getSBALoanApplications(newMapOppty.values());
            
            for (Opportunity opp : newMapOppty.values()) 
            {   
                oldOpptyRecord = oldMapOppty.get(opp.id);
                newOpptyRecord = newMapOppty.get(opp.id);
                /*** In case of Opportunity updation, If Stage is updated, Checking Stage,QC Required flag */
                if((!oldMapOppty.isEmpty() && (oldOpptyRecord.Stagename != newOpptyRecord.Stagename || oldOpptyRecord.Sub_Stage__c != newOpptyRecord.Sub_Stage__c))
                   && ((newOpptyRecord.Stagename == GlobalConstants.STAGE_POST_SANCTION && newOpptyRecord.Sub_Stage__c == GlobalConstants.STAGE_CPC_VERIFICATION) 
                       || (newOpptyRecord.Stagename == GlobalConstants.STAGE_PRE_DO && newOpptyRecord.Sub_Stage__c == GlobalConstants.STAGE_CPC_VERIFICATION))
                   && (!opp.QC_Required__c)){
                       if(!sbaOpportunities.contains(opp.Id) || (sbaOpportunities.contains(opp.Id) && isQCNeededForSBA)){
                        for(TVR_Sampling_Logic__c qcSamplingLogic : samplingLogic.values()){
                                //if(qcSamplingLogic.Product__c == opportunityRecordTypesMap.get(opp.RecordTypeId).getName() 
                            //&& qcSamplingLogic.Sampling_Type__c == GlobalConstants.Sampling_Type_QC
                            //&& opp.Sector__c == qcSamplingLogic.Vertical__c 
                                Boolean isVerticalMatch = qcSamplingLogic.Vertical__c == GlobalConstants.All || qcSamplingLogic.Vertical__c == opp.Sector__c;
                                Boolean isSamplingTypeMatch = qcSamplingLogic.Sampling_Type__c == GlobalConstants.Sampling_Type_QC;
                                Boolean isContractTypeMatch = opp.Contract_Type__c == qcSamplingLogic.Contract_Type__c;
                                Boolean isStageNameMatch = opp.Stagename == qcSamplingLogic.StageName__c;
                                if (isVerticalMatch && isSamplingTypeMatch && isContractTypeMatch && isStageNameMatch) {
                                //Checking value of current counter. Only when current counter == cut off counter, updating opportunity.
                                if(qcSamplingLogic.Current_Counter__c < (qcSamplingLogic.Cut_Off_Counter__c-1)){
                                    qcSamplingLogic.Current_Counter__c++;
                                }else if(qcSamplingLogic.Current_Counter__c == (qcSamplingLogic.Cut_Off_Counter__c-1)){
                                    //To make the QC Enabled for every Cut_Off_Counter__c opportunity 
                                    Opportunity QcRequiredToUpdate = new Opportunity(Id = opp.Id, QC_Required__c = true);
                                    oppList.add(QcRequiredToUpdate); 
                                    //Resetting custom setting records current counter back to 0
                                    qcSamplingLogic.Current_Counter__c = qcSamplingLogic.Start_Count__c ;
                                }
                                samplingLogicRecordsList.add(qcSamplingLogic);  
                            }
                        }
                    }
                
                }
            }
            if (oppList != NULL && oppList.size()>0){
                update AS SYSTEM oppList;
            }  
            if(samplingLogicRecordsList != NULL && !samplingLogicRecordsList.isEmpty()){
                samplingLogicRecordsSet.addAll(samplingLogicRecordsList);
                samplingLogicRecordsList.clear();
                samplingLogicRecordsList.addAll(samplingLogicRecordsSet);
                update AS SYSTEM samplingLogicRecordsList;
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High); 
            Log.saveLogs(); 
        }
    }
    
    /**
    * @description : Default Record Type assignment
    * @param opportunityList 
    * @return 
    */     
    public void updateDefaultRecordType(List<Opportunity> opportunityList){       
        String vlRecordTypeID = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Vehicle_Loan').getRecordTypeId();
        try{
            App_Constants__mdt fosIntegrationUser = App_Constants__mdt.getInstance('IntegrationUser');
            if(UserInfo.getUserName() == fosIntegrationUser.Value__c){
                for(Opportunity opp : opportunityList){
                    opp.RecordTypeId = vlRecordTypeID;
                }
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High); 
            Log.saveLogs(); 
        }
    }
    /**
    * @description : getSBALoanApplications method for getting sba application
    * @param oppList 
    * @return Set<Id>
    */  
    public Set<Id> getSBALoanApplications(List<Opportunity> oppList){
        Map<Id, String> applicationWithDealerCodeMAp = new Map<Id, String>();
		Set<Id> oppWithSBAMapping = new Set<Id>();
       
        List<Loan_Asset__c> loanAssetList = [Select Id, Dealer_Broker_Name__r.Dealer_Code__c,Loan__c
                                               From Loan_Asset__c 
                                               where Loan__c in : oppList WITH SYSTEM_MODE];
        for(Loan_Asset__c la: loanAssetList){
            applicationWithDealerCodeMAp.put(la.Loan__c, la.Dealer_Broker_Name__r.Dealer_Code__c);
        }
        List<Branch_Logical_Group_Mapping__c> branchLogicalGroupConfiguration = [SELECT Id,Dealer__r.Dealer_Code__c
                                                                                FROM Branch_Logical_Group_Mapping__c
                                                                                WHERE Unique_Key__c IN : applicationWithDealerCodeMAp.values()
                                                                                and Is_Active__c = true
                                                                                WITH SYSTEM_MODE];
       Set<String> dealerCodeInSetting = new Set<String>();                                                                  
       for(Branch_Logical_Group_Mapping__c logicalGroupConfiguration : branchLogicalGroupConfiguration){
           dealerCodeInSetting.add(logicalGroupConfiguration.Dealer__r.Dealer_Code__c);
       }
       
        for(Opportunity opp: oppList){
            if(applicationWithDealerCodeMAp.containsKey(opp.Id)){
                  
              String dealerCode = applicationWithDealerCodeMAp.get(opp.Id);
              if(dealerCodeInSetting.contains(dealerCode)){
                  oppWithSBAMapping.add(opp.Id);
              }
            }
            
        }
		return oppWithSBAMapping;
    }
    
    
   }