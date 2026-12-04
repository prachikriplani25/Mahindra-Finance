/**
** @author        Sayalee Kulkarni
** @date          09/10/2023
** @description   This class is used to all Applicants with Probable match related to current Loan Application
** Test class : DedupeScreenControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      27/010/2023     UDBTEY-3346      Initial Version
**
*/
public with sharing class DedupeScreenController {

    private static Set<String> statusSet = new Set<String>{GlobalConstants.CLOSED,//case status closed.
                                                            GlobalConstants.COMPLETED,//case status Completed.  
                                                            GlobalConstants.SENT_BACK,//case status Sent Back.
                                                            GlobalConstants.SKIPPED //case status Skipped.  
                                                        };
                                                        
    // PL-2010
    
    @TestVisible
    private static Boolean isCpcConfiguredContract(String contractType, String configuredTypes) {
        if (String.isBlank(contractType) || String.isBlank(configuredTypes)) return false;

        for (String item : configuredTypes.split(',')) {
            if (String.isNotBlank(item) && item.trim().equals(contractType.trim())) {
                return true;
            }
        }
        return false;
    }

    private static Boolean isCpcConfiguredApplication(Id applicationId) {
        if (applicationId == null) return false;

        List<Opportunity> applications = [
            SELECT Contract_Type__c FROM Opportunity WHERE Id = :applicationId WITH SYSTEM_MODE LIMIT 1
        ];

        return !applications.isEmpty() && isCpcConfiguredContract(
            applications[0].Contract_Type__c,
            System.Label.CPC_Dedupe_Selection_Contract_Types
        );
    }

    @AuraEnabled
    public static void saveCpcDedupeSelection(Id currentLoanApplicationId, List<Dedupe_Match_Result__c> recordsToSave) {
        if (!isCpcConfiguredApplication(currentLoanApplicationId)) {
            throw new AuraHandledException('CPC selection is not enabled for this contract type.');
        }

        if (recordsToSave == null || recordsToSave.isEmpty()) return;

        Map<Id, Boolean> requestedValues = new Map<Id, Boolean>();
        for (Dedupe_Match_Result__c rec : recordsToSave) {
            if (rec == null || rec.Id == null || rec.Is_Selected__c == null) {
                throw new AuraHandledException('Invalid Dedupe selection update.');
            }
            requestedValues.put(rec.Id, rec.Is_Selected__c);
        }

        Set<Id> recordIds = requestedValues.keySet();
        List<Dedupe_Match_Result__c> existingRecords = [
            SELECT Id, Is_Selected__c FROM Dedupe_Match_Result__c
            WHERE Id IN :recordIds AND Applicant__r.Loan__c = :currentLoanApplicationId
            AND Applicant__r.Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH
            AND Is_Active__c = true WITH SYSTEM_MODE
        ];

        if (existingRecords.size() != requestedValues.size()) {
            throw new AuraHandledException('Invalid Dedupe records for this application.');
        }

        List<Dedupe_Match_Result__c> recordsToUpdate = new List<Dedupe_Match_Result__c>();

        for (Dedupe_Match_Result__c rec : existingRecords) {
            Boolean selected = requestedValues.get(rec.Id);
            if (rec.Is_Selected__c != selected) {
                recordsToUpdate.add(new Dedupe_Match_Result__c(
                    Id = rec.Id,
                    Is_Selected__c = selected
                ));
            }
        }

        if (!recordsToUpdate.isEmpty()) {
            update as user recordsToUpdate;
        }
    }
    // PL-2010

    /**
    * @description getProbableMatchRecords - Getting Fields,Dedupe Records and Remarks
    * @param currentLoanApplicationId
    * @return String
    * for US4571 Case Assignement (Owner) is Yet to be decided once its confirmed we will fetch cases on the basis of Owner ID
    */
    @AuraEnabled(cacheable=true)
    public static String getProbableMatchRecords(Id currentLoanApplicationId){
        try{
           
            Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            List<Case> caseList = CaseService.getApplicationRelatedCase(currentLoanApplicationId, caseRecordTypeId, new Set<String>(), 'Dedupe');
            
            String finalResultString;
String isReadOnly = 'true'; 
            if(!caseList.isEmpty())
            {
                 
                for(Case caseRec : caseList){
                    if(!statusSet.contains(caseRec.Status) && caseRec.OwnerId == UserInfo.getUserId()){
                        isReadOnly= 'false';
                    }
                }
            }   
                List<Applicant__c> probableMatchApplicants = [SELECT Id, Applicant_Full_Name__c, Applicant_Type__c, BE_Remarks__c, CPC_Remarks__c,RecordType.Name,Entity_Type__c,
                                                                (SELECT ID,Type__c,Related_Party__r.Applicant_Full_Name__c,Related_Party__r.Applicant_Type__c From Party_Relationships__r Where Is_Primary__c = true and Is_Active__c = true)
                                                              FROM Applicant__c 
                                                              WHERE Loan__c =: currentLoanApplicationId AND 														      
                                                              Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH
                                                              AND (
                                                                Loan__r.CPC_Dedupe_Tasks_Status__c =: GlobalConstants.COMPLETED
                                                                OR (
                                                                    (Loan__r.Is_PostSanction_Resubmitted__c = true 
                                                                    AND (Is_Dedupe_Rerun__c = true OR Is_Dedupe_SentBack__c = true OR CIF_Number__c = null ))
                                                                    OR Loan__r.Is_PostSanction_Resubmitted__c = false
                                                                )
                                                              ) 
                                                              WITH SYSTEM_MODE];
                Set<Id> applicantIds = new Set<Id>();
                for(Applicant__c testApplicant : probableMatchApplicants){
                    applicantIds.add(testApplicant.Id);
                }
                Map<String, String> returnMap = getFieldsAndRecords('Dedupe_Match_Result__c', GlobalConstants.DEDUPE_FIELD_SET, GlobalConstants.DEDUPE_KYC_FIELD_SET, 'Applicant__r.Id', applicantIds, 'Is_Active__c = TRUE', probableMatchApplicants);
                Set<String> availableDedupeList = new Set<String>();
                if(returnMap.containsKey('AVAILABLE_APPLICANT_LIST')){
                    availableDedupeList.addAll((Set<String>)JSON.deserialize(returnMap.get('AVAILABLE_APPLICANT_LIST'), Set<String>.class));
                }
                returnMap.put('Is_Read_Only', isReadOnly);
                returnMap.put('CPC_INLINE_SELECTION_ENABLED',String.valueOf(isCpcConfiguredApplication(currentLoanApplicationId))); //PL-2010
                // PL-2010 - Start : Send Back not allowed for BOT PL (Personal_Loan + PL_Product_Type__c or Contract_Type__c PQXPL)
                Opportunity loanRec = [SELECT RecordType.DeveloperName, PL_Product_Type__c, Contract_Type__c FROM Opportunity
                                       WHERE Id = :currentLoanApplicationId WITH SYSTEM_MODE LIMIT 1];
                // returnMap.put('Hide_Send_Back', String.valueOf(loanRec.RecordType.DeveloperName == 'Personal_Loan'
                //                                                && (loanRec.PL_Product_Type__c == 'PQXPL' || loanRec.Contract_Type__c == 'PQXPL')));
                
                //Can create a label to store these values later
                //Set<String> targetTypes = new Set<String>(System.Label.Hide_Send_Back_Product_Types_Dedupe_Screen.split(','));
                //SN-12722 - Start
                Set<String> targetTypes = new Set<String>{'PQXPL', 'SALPL_Web', 'EPL'};

                Boolean isHideSendBack = loanRec.RecordType?.DeveloperName == 'Personal_Loan' && (
                    targetTypes.contains(loanRec.PL_Product_Type__c) || 
                    targetTypes.contains(loanRec.Contract_Type__c)
                );
                //SN-12722 - End
                returnMap.put('Hide_Send_Back', String.valueOf(isHideSendBack));

                // PL-2010 - End
                returnMap.put('APPLICANT_PARTY_RELATIONSHIP_DATA', JSON.serialize(getApplicantPartyRelationshipData(probableMatchApplicants)));
                Map<Id, Map<String, String>> noDedupeApplicants = getApplicantBasicDetails(probableMatchApplicants, availableDedupeList);
                if(!noDedupeApplicants.isEmpty()){
                    returnMap.put('NODEDUPE_APPLICANT_LIST', JSON.serialize(noDedupeApplicants));
                }
                finalResultString = JSON.serialize(returnMap);
            
            return finalResultString; 
        }catch(Exception ex){
            //Log.error(ex, Log.SeverityType.High);
            //Log.saveLogs();
            //throw new AuraHandledException(ex.getMessage());
            throw processException(ex);
        }  
    }

    /**
    * @description getFieldsAndRecords
    * @param strObjectApiName
    * @param strfieldSetName
    * @param relatedFieldApiName
    * @param recordId
    * @param filterConditions
    * @param applicantsList
    * @param currentLoanApplicationId
    * @return String
    */
    public static Map<String, String> getFieldsAndRecords(String strObjectApiName, String strfieldSetName, String strKycFieldSetName, String relatedFieldApiName, Set<Id> applicantIds, String filterConditions, List<Applicant__c> applicantsList){
        List<String> dedupeApplicationIdList = new List<String>();    
        Map<String, PosidexStatusUtility.StatusWrapper> dedupeApplicationStatusMapp = new Map<String, PosidexStatusUtility.StatusWrapper>();
        Set<String> availableDedupeList = new Set<String>(); 
        Map<String, String> returnMap = new Map<String,String>();
            if(!String.isEmpty(strObjectApiName) && !String.isEmpty(strfieldSetName)){
                SObject sObj = (SObject)(Type.forName('Schema.'+ strObjectApiName).newInstance());
                Map<String, Schema.FieldSet> fieldSetMap = sObj.getSObjectType().getDescribe().fieldSets.getMap();

                //get main fields from FieldSet
                List<Schema.FieldSetMember> lstFSMember = fieldSetMap.get(strfieldSetName).getFields();

                //get KYC fields from KYC FieldSet
                List<Schema.FieldSetMember> lstKycFSMember = new List<Schema.FieldSetMember>();
                if(String.isNotBlank(strKycFieldSetName) && fieldSetMap.containsKey(strKycFieldSetName)){
                    lstKycFSMember = fieldSetMap.get(strKycFieldSetName).getFields();
                }

                //prepare SOQL query with both main and KYC fields
                Set<String> fieldPathSet = new Set<String>();
                String fields = '';
                for(Schema.FieldSetMember f : lstFSMember) {
                    if(!fieldPathSet.contains(f.getFieldPath())){
                        fields += f.getFieldPath() + ', ';
                        fieldPathSet.add(f.getFieldPath());
                    }
                }
                for(Schema.FieldSetMember f : lstKycFSMember) {
                    if(!fieldPathSet.contains(f.getFieldPath())){
                        fields += f.getFieldPath() + ', ';
                        fieldPathSet.add(f.getFieldPath());
                    }
                }
                fields += 'Id';
                
                String queryTemplate = 'Select {0},Applicant__r.BE_Selected_UCIC__c '+ 'From {1}'+ ' WHERE {2} IN : applicantIds '+'{3}' + ' WITH SYSTEM_MODE';
                List<sObject> lstRecords = Database.query(String.format(queryTemplate, new List<String> {fields, strObjectApiName, relatedFieldApiName, String.isNotBlank(filterConditions) ? ' AND '+filterConditions: ''}));
                for(sObject rec : lstRecords){
                    availableDedupeList.add(String.valueOf(rec.get('Applicant__c')));
                    if(rec.get('ApplicationId__c') != null && rec.get('ApplicationId__c') != ''){
                        dedupeApplicationIdList.add(String.ValueOf(rec.get('ApplicationId__c')));
                    }
                }
                returnMap.put('AVAILABLE_APPLICANT_LIST', JSON.serialize(availableDedupeList));
                for(sObject rec : lstRecords){
                    if(rec.get('ApplicationId__c') != null && rec.get('ApplicationId__c') != ''){
                        dedupeApplicationIdList.add(String.ValueOf(rec.get('ApplicationId__c')));
                    }
                }
                if(!dedupeApplicationIdList.isEmpty() && dedupeApplicationIdList != null){
                    dedupeApplicationStatusMapp = PosidexStatusUtility.getApplicationStatusAndRemark(dedupeApplicationIdList);
                }
                for(sObject rec : lstRecords){
                    String applicationid = String.ValueOf(rec.get('ApplicationId__c') != null ? rec.get('ApplicationId__c') : '');
                    if(applicationid != null && dedupeApplicationStatusMapp.containsKey(applicationid) && dedupeApplicationStatusMapp.get(applicationid).stage != null){
                        rec.put('AcceptanceOrRejectionRemarks__c' ,!dedupeApplicationStatusMapp.get(applicationid).statusList.isEmpty() ? String.join(dedupeApplicationStatusMapp.get(applicationid).statusList, ' - ') : '');
                        rec.put('AcceptanceStatus__c', dedupeApplicationStatusMapp.get(applicationid).stage != null ? dedupeApplicationStatusMapp.get(applicationid).stage : '');
                    }
                }
                returnMap.put('FIELD_LIST', JSON.serialize(lstFSMember));
                returnMap.put('KYC_FIELD_LIST', JSON.serialize(lstKycFSMember));
                returnMap.put('RECORD_LIST', JSON.serialize(lstRecords));
                returnMap.put('REMARKS_LIST', JSON.serialize(getBEAndCPCRemarks(applicantsList)));
                return returnMap;
            }  
        return NULL;
    }

    /**
* @description getBEAndCPCRemarks - Getting BE and CPC Remarks Per Applicant
* @param currentLoanApplicationId
* @return Map<String, List<RemarksWrapper>>
*/
public static Map<String, List<RemarksWrapper>> getBEAndCPCRemarks(List<Applicant__c> applicantsList){
    String beRemarks;
    String cpcRemarks;
    String timeStamp;
    String wholeRemark;
    String actualRemark;
    Boolean toSortOrNot = TRUE;
    
    Map<String, List<RemarksWrapper>> applicantMap = new Map<String, List<RemarksWrapper>>();
    Map<String,String> parsingMetadata = new Map<String,String>(); 
        parsingMetadata = getDifferentiatorMetadata();
        for(Applicant__c testApplicant : applicantsList){
            List<RemarksWrapper> remarksWrapperList = new List<RemarksWrapper>(); 
            beRemarks = testApplicant.BE_Remarks__c;
            if(String.isNotBlank(beRemarks)){
                if(beRemarks.contains(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR))){
                    List<String> beRemarksList = beRemarks.split(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR));
                    for(String testRemark : beRemarksList){
                        if(testRemark.contains(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK))){
                            timeStamp =  testRemark.substringBefore(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK)); 
                            actualRemark = testRemark.substringAfterLast(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK));
                            try{
                            remarksWrapperList.add(new RemarksWrapper(TRUE, DateTime.parse((timeStamp)), actualRemark));
                            }
                            catch(Exception ex){
                                remarksWrapperList.add(new RemarksWrapper(TRUE, null, actualRemark));
                            }
                        }else{
                            toSortOrNot = false;
                            remarksWrapperList.add(new RemarksWrapper(TRUE, NULL, beRemarks)); 
                        }                
                    }
                }else{
                        if(beRemarks.contains(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK))){
                            timeStamp =  beRemarks.substringBefore(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK)); 
                            actualRemark = beRemarks.substringAfterLast(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK));
                            try{
                            remarksWrapperList.add(new RemarksWrapper(TRUE, DateTime.parse((timeStamp)), actualRemark)); 
                            }
                            catch(Exception ex){
                                remarksWrapperList.add(new RemarksWrapper(TRUE, null, actualRemark));
                            }
                        }else{
                            toSortOrNot = false;
                            remarksWrapperList.add(new RemarksWrapper(TRUE, NULL, beRemarks)); 
                        }                
                    }
                }   
            
            timeStamp = '';
            actualRemark = ''; 
            wholeRemark = '';
            
            CPCRemarks = testApplicant.CPC_Remarks__c;
            if(String.isNotBlank(cpcRemarks)){
                if(CPCRemarks.contains(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR))){
                    List<String> cpcRemarksList = CPCRemarks.split(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR));
                    for(String testRemark : cpcRemarksList){
                        if(testRemark.contains(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK))){
                            timeStamp =  testRemark.substringBefore(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK));
                            actualRemark = testRemark.substringAfterLast(parsingMetadata.get(GlobalConstants.DIFFERENTIATOR_BETWEEN_TIMESTAMP_AND_REMARK));
                            try{
                            remarksWrapperList.add(new RemarksWrapper(FALSE, DateTime.parse((timeStamp)), actualRemark));
                            }
                            catch(Exception ex){
                                remarksWrapperList.add(new RemarksWrapper(FALSE, null, actualRemark));
                            }
                        }else{
                            toSortOrNot = false;
                            remarksWrapperList.add(new RemarksWrapper(FALSE, NULL, cpcRemarks)); 
                        }
                    }  
                }else{
                    toSortOrNot = false;
                    remarksWrapperList.add(new RemarksWrapper(FALSE, NULL, cpcRemarks)); 
                }
            }
            if(toSortOrNot){
                remarksWrapperList.sort();
            }
            if(!applicantMap.keySet().contains(testApplicant.Id)){
                applicantMap.put(testApplicant.Id, remarksWrapperList);
            }
        }
        return applicantMap;
}
    /**
    * @description getApplicantPartyRelationshipData - Getting Party Relationship Data Per Applicant
    * @param applicantsList
    * @return Map<String, Map<String, String>>
    */
    public static Map<String, Map<String, String>> getApplicantPartyRelationshipData(List<Applicant__c> applicantsList){
        Map<String, Map<String, String>> applicantPartyRelationshipMap = new Map<String, Map<String, String>>();
        for(Applicant__c applicant : applicantsList){
            if(applicant.Entity_Type__c == 'Non-Individual'){
                Map<String, String> partyRelationshipData = new Map<String, String>();
                partyRelationshipData.put('Applicant_Type__c', applicant.Applicant_Type__c != null ? applicant.Applicant_Type__c : '');
                partyRelationshipData.put('Applicant_Full_Name__c', applicant.Applicant_Full_Name__c != null ? applicant.Applicant_Full_Name__c : '');
                if(applicant.Party_Relationships__r != null && !applicant.Party_Relationships__r.isEmpty()){
                    Party_Relationship__c primaryRelationship = applicant.Party_Relationships__r[0];
                    partyRelationshipData.put('Type__c', primaryRelationship.Type__c != null ? primaryRelationship.Type__c : '');
                    partyRelationshipData.put('Related_Party_Name__c', primaryRelationship.Related_Party__r != null && primaryRelationship.Related_Party__r.Applicant_Full_Name__c != null ? primaryRelationship.Related_Party__r.Applicant_Full_Name__c : '');
                    partyRelationshipData.put('Related_Party_Applicant_Type__c', primaryRelationship.Related_Party__r != null && primaryRelationship.Related_Party__r.Applicant_Type__c != null ? primaryRelationship.Related_Party__r.Applicant_Type__c : '');
                }
                applicantPartyRelationshipMap.put(applicant.Id, partyRelationshipData);
            }
        }
        system.debug('applicantPartyRelationshipMap: ' + applicantPartyRelationshipMap);
        return applicantPartyRelationshipMap;
    }
    public class RemarksWrapper implements Comparable {
        DateTime dateTimeRemarks;
        Boolean isRemarkByBE;
        String remarksText;
        public RemarksWrapper( Boolean isRemarkByBE, DateTime dateTimeRemarks,String remarksText){
            this.isRemarkByBE = isRemarkByBE;
            this.dateTimeRemarks = dateTimeRemarks;
            this.remarksText = remarksText;
        }
        public Integer compareTo(Object compareTo) 
        {
            RemarksWrapper remarksWrapperInstance = (RemarksWrapper) compareTo;
            if (dateTimeRemarks == remarksWrapperInstance.dateTimeRemarks) return 0;
            if (dateTimeRemarks > remarksWrapperInstance.dateTimeRemarks) return 1;
            return -1;        
        }      
    }
    /**
* @description saveCPCRemarks - Saving current remarks in Applicant CPC Remarks
* @param dataToSave
* @return void
*/
    @AuraEnabled
    public static void saveCPCRemarks(Object dataToSave){
        Set<Id> applicantIds = new Set<Id>();
        Map<Id, String> applicantCurrentCPCRemarks = new Map<Id, String>();
        List<Applicant__c> applicantsToBeUpdated = new List<Applicant__c>();
        Map<String,String> parsingMetadata = new Map<String,String>();         
        try{
            parsingMetadata = getDifferentiatorMetadata();
            if(dataToSave != NULL){
                List<Object> dataInMap =  (List<Object>)dataToSave;
                for(Object testObjEntry : dataInMap){
                    Map<Object, Object> singleRecord = (Map<Object, Object>)testObjEntry;
                    if(singleRecord != NULL && singleRecord.get('applicantRecordId') != NULL && String.isNotBlank((String)singleRecord.get('currentCPCRemarks'))){
                        applicantCurrentCPCRemarks.put((Id)singleRecord.get('applicantRecordId'), (String)singleRecord.get('currentCPCRemarks'));
                        applicantIds.add((Id)singleRecord.get('applicantRecordId'));
                    }
                }
                for(Applicant__c currentApplicant : [SELECT Id, CPC_Remarks__c FROM Applicant__c WHERE Id IN : applicantIds WITH SYSTEM_MODE]){
                    if(currentApplicant.CPC_Remarks__c != NULL){
                        currentApplicant.CPC_Remarks__c = currentApplicant.CPC_Remarks__c + String.valueOf(System.now().format())+parsingMetadata.get('Differentiator Between Timestamp&Remarks')+applicantCurrentCPCRemarks.get(currentApplicant.Id)+parsingMetadata.get('Differentiator Between Two Remarks');
                        applicantsToBeUpdated.add(currentApplicant);
                    }else{
                        currentApplicant.CPC_Remarks__c = String.valueOf(System.now().format())+parsingMetadata.get('Differentiator Between Timestamp&Remarks')+applicantCurrentCPCRemarks.get(currentApplicant.Id)+parsingMetadata.get('Differentiator Between Two Remarks');
                        applicantsToBeUpdated.add(currentApplicant);
                    }
                }
                if(applicantsToBeUpdated != NULL && !applicantsToBeUpdated.isEmpty()){
                    update as system applicantsToBeUpdated;
                }
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
            throw new AuraHandledException(ex.getMessage());
        }
    }
/**
* @description getDifferentiatorMetadata - Getting CPC_Remarks_Parsing_Logic__mdt metadata record
* @param No
* @return List<CPC_Remarks_Parsing_Logic__mdt>
*/
    public static Map<String,String> getDifferentiatorMetadata(){
        Map<String,String> metadataMap = new Map<String,String>();  
            for(App_Constants__mdt testMetadata : [select Id, masterlabel, name__c, value__c 
                                                   from App_Constants__mdt 
                                                   where label='Differentiator Between Timestamp&Remarks' OR 
                                                   label='Differentiator Between Two Remarks' 
                                                   WITH USER_MODE]){
                metadataMap.put(testMetadata.masterlabel, testMetadata.value__c);
            }
            return metadataMap;
    }
    /**
* @description updatePosidexTasksAndCallPosidexAPI - Completing Dedupe Tasks and updating CPC_Dedupe_Tasks_Status__c on Opportunity
* @param No
* @return List<CPC_Remarks_Parsing_Logic__mdt>
*/
    @AuraEnabled
    public static String updatePosidexTasksAndCallPosidexAPI(Id currentOpportunityId, Boolean isSendBack){
        String exceptionString = '';
        Map<Id,String> mergeUCICFailedApplicants = new Map<Id,String>();
        try{ 
             // PL-2010 - Start : Send Back is not allowed for BOT PL (Personal_Loan + PL_Product_Type__c or Contract_Type__c PQXPL)
            if(isSendBack == true){
                List<Opportunity> botCheck = [SELECT RecordType.DeveloperName, PL_Product_Type__c, Contract_Type__c
                                              FROM Opportunity WHERE Id = :currentOpportunityId WITH SYSTEM_MODE LIMIT 1];
                if(!botCheck.isEmpty() && botCheck[0].RecordType.DeveloperName == 'Personal_Loan'
                   && (botCheck[0].PL_Product_Type__c == 'PQXPL' || botCheck[0].Contract_Type__c == 'PQXPL')){
                    return 'Send Back is not allowed for this application. Please select the matching UCIC and Proceed.';
                }
            }
            // PL-2010 - End
            List<Opportunity> currentOpportunity = [SELECT Id, CPC_Dedupe_Tasks_Status__c,
                                                            (SELECT Id,Is_Dedupe_Rerun__c,Is_Dedupe_SentBack__c FROM 
                                                             Applicants__r WHERE Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH 
                                                             AND (
                                                                    (Loan__r.Is_PostSanction_Resubmitted__c = true AND ( Is_Dedupe_Rerun__c = true OR Is_Dedupe_SentBack__c = true OR CIF_Number__c = null )) OR 
                                                                    (Loan__r.Is_PostSanction_Resubmitted__c = false )
                                                                )
                                                            ) 
                                                    FROM Opportunity 
                                                    WHERE Id =: currentOpportunityId And IsClosed = false WITH USER_MODE];
            if(!currentOpportunity.isEmpty()){
                if(isSendBack){
                    currentOpportunity[0].CPC_Dedupe_Tasks_Status__c = GlobalConstants.SEND_BACK;
                }else{
                    currentOpportunity[0].CPC_Dedupe_Tasks_Status__c = GlobalConstants.COMPLETED;
                }
                List<Case> relatedCase = [SELECT Id, Status 
                                          FROM case 
                                          WHERE Type = 'Dedupe' AND 
                                          Loan_Application__c =: currentOpportunity[0].Id AND Status =: GlobalConstants.CASE_IN_Progress WITH USER_MODE];
                Boolean caseUpdFlag=false;
                if(currentOpportunity[0].CPC_Dedupe_Tasks_Status__c == GlobalConstants.COMPLETED){
                    if(!relatedCase.isEmpty()){
                        for(Case relCase : relatedCase){
                            relCase.Status = GlobalConstants.COMPLETED;
                            caseUpdFlag=true;
                        }
                    }  
                }
                else if(currentOpportunity[0].CPC_Dedupe_Tasks_Status__c == GlobalConstants.SEND_BACK && !relatedCase.isEmpty()){
                   
                        for(Case relCase : relatedCase){
                            relCase.Status = GlobalConstants.SENT_BACK; //'Sent Back' 
                            caseUpdFlag=true;
                        }
                      
                }
                if(!isSendBack){
                    mergeUCICFailedApplicants = PosidexIntegrationHandler.getMergedUCICFromPosidex(currentOpportunityId);
                    if(mergeUCICFailedApplicants.size() > 0){
                        String applicantNamesMergeUCICFailure = String.join(mergeUCICFailedApplicants.values(),',');
                        exceptionString  = 'Merge UCIC is failed for Applicants - '+applicantNamesMergeUCICFailure+'. Please Proceed Again !';
                    }else{
                                                if(!currentOpportunity.isEmpty())
                        {
                            update as system currentOpportunity;
                        }
                        if(caseUpdFlag && relatedCase.size()!=0)
                		{
                        	update as system relatedCase;
                		}
                        exceptionString = null; 
                    }
                }else{
                     if(!currentOpportunity.isEmpty())
                        {
                            update as system currentOpportunity;
                        }
                    if(caseUpdFlag && relatedCase.size()!=0)
                    {
                        update as system relatedCase;
                    }
                }

                // added as part of MT-4881 story to reset Is_Dedupe_Rerun__c boolean when the dedupe case is completed
                if(((!isSendBack && mergeUCICFailedApplicants.isEmpty()) || isSendBack) && currentOpportunity[0].Applicants__r != null){
                    for(Applicant__c applicant : currentOpportunity[0].Applicants__r){
                        applicant.Is_Dedupe_Rerun__c = isSendBack ? applicant.Is_Dedupe_Rerun__c : false;
                         applicant.Is_Dedupe_SentBack__c = isSendBack ? true : false;
                    }
                    update as system currentOpportunity[0].Applicants__r;
                }else if((!isSendBack && !mergeUCICFailedApplicants.isEmpty())){
                    List<Applicant__c> mergeUCICSuccessApplicants = new List<Applicant__c>();
                    if(currentOpportunity[0].Applicants__r != null){
                        for(Applicant__c applicant : currentOpportunity[0].Applicants__r){
                            if(!mergeUCICFailedApplicants.containsKey(applicant.Id)){
                                applicant.Is_Dedupe_Rerun__c = false;
                                applicant.Is_Dedupe_SentBack__c = false;
                                mergeUCICSuccessApplicants.add(applicant);
                            }
                        }
                    }
                    if(!mergeUCICSuccessApplicants.isEmpty()){
                        update as system mergeUCICSuccessApplicants;
                    }
                }
                
            }
            return exceptionString;
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
            //throw new AuraHandledException(ex.getMessage());
            throw processException(ex);
        }
    }
    @TestVisible
    private static AuraHandledException processException(Exception ex){
         Log.error(ex.getMessage(),Log.SeverityType.HIGH);
            Log.saveLogs();
            AuraHandledException e = new AuraHandledException(ex.getMessage());
            e.setMessage(ex.getMessage());
        return e;
    }

    /**
    * @description getContractDetailRecordsByUCIC - Getting Contract Detail records based on UCIC and Applicant
    * @param No
    * @return String
    */
    @AuraEnabled(cacheable=true)
    public static String getContractDetailRecordsByUCIC(String currentUCIC, Id applicantId){
     
        Map<String,String> dataAndMetadata = new Map<String,String>();
        try{    
            List<Dedupe_Contract_Detail__c> contractDetailRecords = new List<Dedupe_Contract_Detail__c>();
            
            if(String.isNotBlank(currentUCIC)){
                 //get fields from FieldSet
                 List<Schema.FieldSetMember> lstFSMember = Dedupe_Contract_Detail__c.getSObjectType().getDescribe().fieldSets.getMap().get('Dedupe_Contract_Detail').getFields();
                 //prepare SOQL query based on fieldAPIs	
                 String fields = '';
                 for(Schema.FieldSetMember f : lstFSMember) {
                    fields += f.getFieldPath() + ', ';
                 }
                 fields += 'Id';
                 String criteriaString = '';
                                                         
                 String queryTemplate = 'Select {0} '+ 'From Dedupe_Contract_Detail__c'+ ' WHERE Contract_UCIC__c = \''+currentUCIC+'\' AND Applicant__c = \''+applicantId+'\' ';
                
                 contractDetailRecords = Database.query(String.format(queryTemplate, new List<String> {fields}), AccessLevel.SYSTEM_MODE);
                
                 dataAndMetadata.put('RECORD_LIST',JSON.serialize(contractDetailRecords));
                 dataAndMetadata.put('FIELD_LIST',JSON.serialize(lstFSMember));
                
            }
        }catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
            Log.saveLogs();
            throw new AuraHandledException(ex.getMessage());
        }
        return JSON.serialize(dataAndMetadata);
    }

     /**
    * @description isValidCaseStatus - To check whether case status is valid to performt the action
    * @param currentLoanApplicationId
    * @return Boolean
    */
    @AuraEnabled
    public static Boolean isValidCaseStatus(Id currentLoanApplicationId){
        Boolean isValid = true;
        try{   
            Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('CPC_Activity').getRecordTypeId();
            Case caseRecord = CaseService.getApplicationRelatedLatestCase(currentLoanApplicationId, caseRecordTypeId, new Set<String>(), 'Dedupe');
            if(caseRecord != null)
            {
                if(caseRecord.OwnerId != UserInfo.getUserId() || caseRecord.Status != GlobalConstants.CASE_IN_Progress){
                    isValid= false;
                }
            }
        }catch(Exception ex){
            throw new AuraHandledException(ex.getMessage());
        }
        return isValid;
    }

     /**
    * @description getDedupeReportRecords - Returns dedupe records for all applicants on the loan
    *              irrespective of Posidex output. Always read-only. Used by the Reports section.
    * @param currentLoanApplicationId
    * @return String
    */
    @AuraEnabled(cacheable=true)
    public static String getDedupeReportRecords(Id currentLoanApplicationId){
        try{
            List<Applicant__c> allApplicants = [SELECT Id, Applicant_Full_Name__c, Applicant_Type__c, BE_Remarks__c, CPC_Remarks__c, RecordType.Name, Entity_Type__c,
                                                    (SELECT ID, Type__c, Related_Party__r.Applicant_Full_Name__c, Related_Party__r.Applicant_Type__c
                                                     FROM Party_Relationships__r WHERE Is_Primary__c = true AND Is_Active__c = true)
                                               FROM Applicant__c
                                               WHERE Loan__c =: currentLoanApplicationId
                                               WITH SYSTEM_MODE];
            Set<Id> applicantIds = new Set<Id>();
            for(Applicant__c appl : allApplicants){
                applicantIds.add(appl.Id);
            }
            Map<String, String> returnMap = getFieldsAndRecords('Dedupe_Match_Result__c', GlobalConstants.DEDUPE_FIELD_SET, GlobalConstants.DEDUPE_KYC_FIELD_SET, 'Applicant__r.Id', applicantIds, 'Is_Active__c = TRUE', allApplicants);
            returnMap.put('Is_Read_Only', 'true');
            returnMap.put('APPLICANT_PARTY_RELATIONSHIP_DATA', JSON.serialize(getApplicantPartyRelationshipData(allApplicants)));
            return JSON.serialize(returnMap);
        } catch(Exception ex){
            throw processException(ex);
        }
    }

    /**
    * @description getApplicantBasicDetails - Basic details (Id -> Name/Type) for every probable-match applicant.
    *              Used by the dedupe screen LWC to render an entry per applicant even when no
    *              Dedupe_Match_Result__c records exist, so the user can still enter CPC remarks
    *              and send the application back.
    * @param applicantsList
    * @return Map<Id, Map<String, String>>
    */
    public static Map<Id, Map<String, String>> getApplicantBasicDetails(List<Applicant__c> applicantsList, Set<String> availabelApplicantList){
        Map<Id, Map<String, String>> applicantBasicDetails = new Map<Id, Map<String, String>>();
        if(applicantsList != null){
            for(Applicant__c applicant : applicantsList){
                Map<String, String> info = new Map<String, String>();
                if(!availabelApplicantList.contains(applicant.Id) ){
                    info.put('Applicant_Id', applicant.Id);
                    info.put('Applicant_Full_Name__c', applicant.Applicant_Full_Name__c != null ? applicant.Applicant_Full_Name__c : '');
                    info.put('Applicant_Type__c', applicant.Applicant_Type__c != null ? applicant.Applicant_Type__c : '');
                    applicantBasicDetails.put(applicant.Id, info);
                }
            }
        }
        return applicantBasicDetails;
    }
}