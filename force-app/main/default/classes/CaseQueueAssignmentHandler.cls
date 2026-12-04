/**
** @author        Abdul Hussain
** @date          11/12/2023
** @description   This class is used to assign queue to case based on Branch Logical Group Configuration
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story                  Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         11/12/2023      UDBTEY-5400            Initial Version
** 
*/
public with sharing class CaseQueueAssignmentHandler {
    

    private static Map<String,String> branchLogicalQueueMap = new Map<String,String>();
   
    /**
    * @description To assign queue to case
    * @param caseList
    * @return List<Case>
    */
    public static List<case> assignCaseQueue(List<Case> caseList) {
		List<Case> updateCaseList = new List<Case>();
        try{
            // to populate required details from Branch_Logical_Group_Mapping__c object
            updateCaseList = populateCaseQueueDetails(caseList, true);
            
        }catch(Exception ex) {
            Log.error(ex,Log.SeverityType.High);
        }
        finally{
            Log.saveLogs();
        } 
        return updateCaseList;
    }
    /**
    * @description To get opportunity with asset
    * @param caseList
    * @return Map<String, Loan_Asset__c>
    */
    private static Map<String, Loan_Asset__c> getLoanAssetMap(Set<String> oppId){
        List<Loan_Asset__c> oppList = [Select Id, Dealer_Broker_Name__r.Dealer_Code__c, Loan__c
                                       From Loan_Asset__c 
                                       where Loan__c in : oppId WITH SYSTEM_MODE];
        Map<String, Loan_Asset__c> oppLoanAssetMap = new Map<String, Loan_Asset__c>();
        for(Loan_Asset__c la: oppList){
            oppLoanAssetMap.put(la.Loan__c,la);
        }
        
        return oppLoanAssetMap;
    }
    /**
    * @description To get opportunity for which case assignment is required
    * @param oppId
    * @return  Map<String, Set<String>>
    */
    public static  Map<String, Set<String>> checkIfCaseAssignmentIsReq(Set<String> oppId){
        List<String> forceLogoutCaseStatus = App_Constants__mdt.getInstance('Force_Logout_Case_Status').Value__c.split(',');
        Map<String, Set<String>> oppIdForWhichCaseAssignmentIsReq = new Map<String, Set<String>>();
        oppIdForWhichCaseAssignmentIsReq.put('Post Sanction Verification', new Set<String>());
        oppIdForWhichCaseAssignmentIsReq.put('Pre-DO Verification', new Set<String>());
        List<Case> caseList = [Select Id, Status,Type,Loan_Application__c From Case where Type in ('Post Sanction Verification', 'Pre-DO Verification') and Status in: forceLogoutCaseStatus and Loan_Application__c in : oppId WITH SYSTEM_MODE];
        if(caseList != null && caseList.size() > 0){
            for(Case c : caseList){
                oppIdForWhichCaseAssignmentIsReq.get(c.Type).add(c.Loan_Application__c);
            }
        }
        return oppIdForWhichCaseAssignmentIsReq;
    }
    /**
    * @description To get required record details from  Branch Logical Group Configuration object
    * @param caseList
    * @return List<Case>
    */
    public static List<Case> populateCaseQueueDetails(List<Case> caseList, Boolean isFromTrigger){
        
        Boolean isSABAssignmentEnabled = App_Constants__mdt.getInstance('Skip_SBA_Assignment').Value__c == 'true'? false : true;
        Map<Id, Case> cpcExecutiveCase = new Map<Id, Case>();
        Set<String> branchTypeVerticalMap = new Set<String>();
        Map<String,String> branchLogicalQueueMap = new Map<String,String>();
        Set<String> oppId = new Set<String>();
        for(Case caseRecord : caseList){
            oppId.add(caseRecord.Loan_Application__c);
        }
        Map<Id, Opportunity> oppSegmentMap = new Map<Id, Opportunity>([SELECT Id, Name, Segment__c FROM Opportunity WHERE Id IN: oppId]);
        Map<String, Set<String>> oppIdForWhichCaseAssignmentIsReq =  isFromTrigger ? new Map<String, Set<String>>() : checkIfCaseAssignmentIsReq(oppId);
        Map<String, Loan_Asset__c> oppMap = isSABAssignmentEnabled ? getLoanAssetMap(oppId) : new Map<String, Loan_Asset__c>();
        
        for(Case caseRecord : caseList){
            if(caseRecord.Run_Assignment_Logic__c){
                // Create external id for dealer sba mappig
                if( isSABAssignmentEnabled && oppMap.containsKey(caseRecord.Loan_Application__c)){
                    Loan_Asset__c la =  oppMap.get(caseRecord.Loan_Application__c);
                    branchTypeVerticalMap.add(la.Dealer_Broker_Name__r.Dealer_Code__c);
                } 
                String segment=oppSegmentMap.get(caseRecord.Loan_Application__c).Segment__c;
                String specificConfig = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+caseRecord.Business_vertical__c+'-'+segment;
                String allType = caseRecord.Branch_Name__c+'-'+'All'+'-'+caseRecord.Business_vertical__c+'-'+segment;
                String allVertical = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+'All'+'-'+segment;
                String allTypeSegment = caseRecord.Branch_Name__c+'-'+'All'+'-'+caseRecord.Business_vertical__c+'-'+'All';
                String allTypeVertical = caseRecord.Branch_Name__c+'-'+'All'+'-'+'All'+'-'+segment;
                String allTypeVerticalSegment = caseRecord.Branch_Name__c+'-'+'All'+'-'+'All'+'-'+'All';
                
                branchTypeVerticalMap.add(specificConfig);
                branchTypeVerticalMap.add(allType);
                branchTypeVerticalMap.add(allVertical);
                branchTypeVerticalMap.add(allTypeVertical);
                branchTypeVerticalMap.add(allTypeSegment);
                branchTypeVerticalMap.add(allTypeVerticalSegment);
                
            } else if(oppIdForWhichCaseAssignmentIsReq.size() > 0){
                if(caseRecord.Type == 'Dedupe' && oppIdForWhichCaseAssignmentIsReq.get('Post Sanction Verification').size() > 0){
                    if(oppIdForWhichCaseAssignmentIsReq.get('Post Sanction Verification').contains(caseRecord.Loan_Application__c))
                        cpcExecutiveCase.put(caseRecord.Id,caseRecord);
                } else if((caseRecord.Type == 'Disbursement' || caseRecord.Type == 'TVR') && oppIdForWhichCaseAssignmentIsReq.get('Pre-DO Verification').size() > 0){
                    if(oppIdForWhichCaseAssignmentIsReq.get('Pre-DO Verification').contains(caseRecord.Loan_Application__c))
                        cpcExecutiveCase.put(caseRecord.Id,caseRecord);
                }
            }
        }
       List<Branch_Logical_Group_Mapping__c> branchLogicalGroupConfiguration = [SELECT Id,Branch__r.Name,Branch__c,
                                                                                       Sector__c,Unique_Key__c,
                                                                                       Logical_Group_Queue_Name__c,
                                                                                       Activity_Type__c
                                                                                FROM Branch_Logical_Group_Mapping__c
                                                                                WHERE Unique_Key__c IN:branchTypeVerticalMap 
                                                                                and Is_Active__c = true
                                                                                WITH SYSTEM_MODE];
       Set<String> queueNames = new Set<String>();                                                                  
       for(Branch_Logical_Group_Mapping__c logicalGroupConfiguration : branchLogicalGroupConfiguration){
            String key =  logicalGroupConfiguration.Unique_Key__c;
            branchLogicalQueueMap.put(key,logicalGroupConfiguration.Logical_Group_Queue_Name__c);
            queueNames.add(logicalGroupConfiguration.Logical_Group_Queue_Name__c);
       }
       queueNames.add('CPC_Executives');
       List<Group> queueList = [SELECT Id,Type,DeveloperName 
                                FROM Group 
                                Where Type='Queue' and DeveloperName IN:queueNames
                                WITH SYSTEM_MODE];

       Map<String,Id> queueIdMap = new Map<String,Id>();
       for(Group queueRecord : queueList){
        queueIdMap.put(queueRecord.DeveloperName,queueRecord.Id);
       }
        //To update case owner details
        return updateCaseQueueDetails(caseList,branchLogicalQueueMap,queueIdMap, oppMap, cpcExecutiveCase,oppSegmentMap);
    }

     /**
    * @description To update case owner details
    * @param caseList
    * @param branchLogicalQueueMap
    * @param queueIdMap
    * @param oppMap
    * @return List<Case>
    */
    private static List<Case> updateCaseQueueDetails(List<Case> caseList,
                                               Map<String,String> branchLogicalQueueMap ,
                                               Map<String,Id> queueIdMap,  Map<String, Loan_Asset__c> oppMap, Map<Id, Case> cpcExecutiveCase,Map<Id, Opportunity> oppSegmentMap){
        //List opp to be mapped for sba branch
        List<Opportunity> sbaOpportunity = new List<Opportunity>();
        List<Case> updatedList = new List<Case>();
        for(Case caseRecord : caseList){
            String queueName;
            String dealerKey;
            if(caseRecord.Run_Assignment_Logic__c){
                if(oppMap != null && oppMap.containsKey(caseRecord.Loan_Application__c)){
                    Loan_Asset__c la =  oppMap.get(caseRecord.Loan_Application__c);
                    dealerKey = la.Dealer_Broker_Name__r.Dealer_Code__c;
                } 
                if(dealerKey != null && branchLogicalQueueMap.containsKey(dealerKey)){
                    queueName = branchLogicalQueueMap.get(dealerKey);
                    Opportunity opp = new Opportunity(Id = caseRecord.Loan_Application__c , Is_SBA_Branch__c = true);
                    if(!sbaOpportunity.contains(opp)){
                    	sbaOpportunity.add(opp);
                    }
                } else {
                    String segment=oppSegmentMap.get(caseRecord.Loan_Application__c).Segment__c;
                    String specificConfig = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+caseRecord.Business_vertical__c+'-'+segment;
                    String allType = caseRecord.Branch_Name__c+'-'+'All'+'-'+caseRecord.Business_vertical__c+'-'+segment;
                    String allVertical = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+'All'+'-'+segment;
                    String allTypeSegment = caseRecord.Branch_Name__c+'-'+'All'+'-'+caseRecord.Business_vertical__c+'-'+'All';
                    String allTypeVertical = caseRecord.Branch_Name__c+'-'+'All'+'-'+'All'+'-'+segment;
                    String allTypeVerticalSegment = caseRecord.Branch_Name__c+'-'+'All'+'-'+'All'+'-'+'All';
                    
                    if(branchLogicalQueueMap.containsKey(specificConfig)){
                        queueName = branchLogicalQueueMap.get(specificConfig);
                    }else if(branchLogicalQueueMap.containsKey(allType)){
                        queueName = branchLogicalQueueMap.get(allType);
                    }
                    else if(branchLogicalQueueMap.containsKey(allVertical)){
                        queueName = branchLogicalQueueMap.get(allVertical);
                    }
                    else if(branchLogicalQueueMap.containsKey(allTypeSegment)){
                        queueName = branchLogicalQueueMap.get(allTypeSegment);
                    }
                    else if(branchLogicalQueueMap.containsKey(allTypeVertical)){
                        queueName = branchLogicalQueueMap.get(allTypeVertical);
                    }
                    else if(branchLogicalQueueMap.containsKey(allTypeVerticalSegment)){
                        queueName = branchLogicalQueueMap.get(allTypeVerticalSegment);
                    }
                }
            } else if( cpcExecutiveCase.size() > 0 && cpcExecutiveCase.containsKey(caseRecord.Id)){
                queueName = 'CPC_Executives';
            }   
			
            if(String.isNotBlank(queueName) && queueIdMap.containsKey(queueName)){
                caseRecord.OwnerId = queueIdMap.get(queueName);
                caseRecord.Logical_Group__c = queueName ;
                caseRecord.status = 'In Queue';
                updatedList.add(caseRecord);
            }
        }
        if(sbaOpportunity.size() > 0){
            update AS SYSTEM sbaOpportunity;
        }                                  
		return updatedList;
    }
    
    /**
    * @description To assign QC cases to Queue
    * @param caseList
    */
    public static void qcAssignCaseQueue(List<Case> caseList) {

        try{
            // to populate required details from Branch_Logical_Group_Mapping__c object
            qcPopulateCaseQueueDetails(caseList);
            
        }catch(Exception ex) {
            Log.error(ex,Log.SeverityType.High);
        }
        finally{
            Log.saveLogs();
        } 
    }

     /**
    * @description To get required record details from Branch Logical Group Configuration object
    * @param caseList
    */
    private static void qcPopulateCaseQueueDetails(List<Case> caseList){
       
       Set<String> branchTypeVerticalMap = new Set<String>();
       Map<String, List<Branch_Logical_Group_Mapping__c>> branchLogicalQueueMap = new Map<String, List<Branch_Logical_Group_Mapping__c>>();

       for(Case caseRecord : caseList){
            String specificConfig = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+caseRecord.Business_vertical__c;
            String allType = caseRecord.Branch_Name__c+'-'+'All'+'-'+caseRecord.Business_vertical__c;
            String allVertical = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+'All';
            String allTypeVertical = caseRecord.Branch_Name__c+'-'+'All'+'-'+'All';

            branchTypeVerticalMap.add(specificConfig);
            branchTypeVerticalMap.add(allType);
            branchTypeVerticalMap.add(allVertical);
            branchTypeVerticalMap.add(allTypeVertical);
       }
       List<Branch_Logical_Group_Mapping__c> branchLogicalGroupConfiguration = [SELECT Id,Branch__r.Name,Branch__c,
                                                                                       Sector__c,
                                                                                       Logical_Group_Queue_Name__c,
                                                                                       Activity_Type__c,
                                                                                	   Logical_Group_Type__c
                                                                                FROM Branch_Logical_Group_Mapping__c
                                                                                WHERE Unique_Key__c IN:branchTypeVerticalMap
                                                                                AND Activity_Type__c =:GlobalConstants.QUALITY_CONTROL_CASE_TYPE
                                                                                WITH SYSTEM_MODE];
       Set<String> queueNames = new Set<String>();                                                                  
       for(Branch_Logical_Group_Mapping__c logicalGroupConfiguration : branchLogicalGroupConfiguration){
           String key = logicalGroupConfiguration.Branch__r.Name+'-'+logicalGroupConfiguration.Activity_Type__c+'-'+logicalGroupConfiguration.Sector__c;
           queueNames.add(logicalGroupConfiguration.Logical_Group_Queue_Name__c);
		   if(branchLogicalQueueMap.get(key) != NULL && branchLogicalQueueMap.get(key).size() > 0){
               List<Branch_Logical_Group_Mapping__c> blgRecordList = new List<Branch_Logical_Group_Mapping__c>();
               blgRecordList = branchLogicalQueueMap.get(key);
               blgRecordList.add(logicalGroupConfiguration);
               branchLogicalQueueMap.put(key,blgRecordList);
           } else {
               List<Branch_Logical_Group_Mapping__c> blgRecordList = new List<Branch_Logical_Group_Mapping__c>();
               blgRecordList.add(logicalGroupConfiguration);
               branchLogicalQueueMap.put(key,blgRecordList);
           }
       }
        
       List<Group> queueList = [SELECT Id,Type,DeveloperName 
                                FROM Group 
                                Where Type='Queue' and DeveloperName IN:queueNames
                                WITH SYSTEM_MODE];

       Map<String,Id> queueIdMap = new Map<String,Id>();
       for(Group queueRecord : queueList){
        queueIdMap.put(queueRecord.DeveloperName,queueRecord.Id);
       }
        //To update case owner details
        qcUpdateCaseQueueDetails(caseList,branchLogicalQueueMap,queueIdMap);
    }

     /**
    * @description To update case owner details
    * @param caseList
    * @param branchLogicalQueueMap
    * @param queueIdMap
    */
    private static void qcUpdateCaseQueueDetails(List<Case> caseList,
                                               Map<String,List<Branch_Logical_Group_Mapping__c>> branchLogicalQueueMap ,
                                               Map<String,Id> queueIdMap){
        TVR_Sampling_Logic__c qcCaseAssignment = [SELECT Current_Counter__c FROM TVR_Sampling_Logic__c where Sampling_Type__c = 'QC_ALL' WITH SYSTEM_MODE LIMIT 1];
		Integer qcCaseAssignmentCounter = Integer.valueOf(qcCaseAssignment.Current_Counter__c);

        for(Case caseRecord : caseList){
            String specificConfig = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+caseRecord.Business_vertical__c;
            String allType = caseRecord.Branch_Name__c+'-'+'All'+'-'+caseRecord.Business_vertical__c;
            String allVertical = caseRecord.Branch_Name__c+'-'+caseRecord.Type+'-'+'All';
            String allTypeVertical = caseRecord.Branch_Name__c+'-'+'All'+'-'+'All';
            String queueName;
            List<Branch_Logical_Group_Mapping__c> blgRecordList = new List<Branch_Logical_Group_Mapping__c>();
            if(branchLogicalQueueMap.containsKey(specificConfig)){
                blgRecordList = branchLogicalQueueMap.get(specificConfig);
            }else if(branchLogicalQueueMap.containsKey(allType)){
                blgRecordList = branchLogicalQueueMap.get(allType);
            }else if(branchLogicalQueueMap.containsKey(allVertical)){
                blgRecordList = branchLogicalQueueMap.get(allVertical);
            }else if(branchLogicalQueueMap.containsKey(allTypeVertical)){
                blgRecordList = branchLogicalQueueMap.get(allTypeVertical);
            }
            
            for(Branch_Logical_Group_Mapping__c blgRecord : blgRecordList){
                if(blgRecord.Logical_Group_Type__c == NULL){
                    queueName = blgRecord.Logical_Group_Queue_Name__c;
                }
                if(math.mod(QCCaseAssignmentCounter, 3) == 0) {
                    if(blgRecord.Logical_Group_Type__c == 'On Roll'){
                        queueName = blgRecord.Logical_Group_Queue_Name__c;
                    }
                } else {
                    if(blgRecord.Logical_Group_Type__c == 'Off Roll'){
                        queueName = blgRecord.Logical_Group_Queue_Name__c;
                    }
                }
            }
            if(String.isNotBlank(queueName) && queueIdMap.containsKey(queueName)){
                caseRecord.OwnerId = queueIdMap.get(queueName);
            }
            qcCaseAssignmentCounter++;
        }
        qcCaseAssignment.Current_Counter__c = Decimal.valueOf(qcCaseAssignmentCounter);
        update AS SYSTEM qcCaseAssignment;
    }
    
    @InvocableMethod(label='Calculate Duration considering business hours' description='To notify FOS after task completion'  category='Notifications')
    public static list<OutputVariables> calculateTATInMinutesBusinessHours(List<InputVariables> inputVariables){
		List<OutputVariables> results = new List<OutputVariables>();
		if(inputVariables == null || inputVariables.isEmpty()){
			return results;
		}
		BusinessHours samplerBH = [SELECT Id FROM BusinessHours WHERE Name = 'CPCBusinessHours' WITH SYSTEM_MODE LIMIT 1];
		Datetime nowTs = System.Now();
         
		for(InputVariables iv : inputVariables){
			OutputVariables returnDuration = new OutputVariables();
			Case currentCase = iv != null ? iv.currentCase : null;
			CaseHistory inProgressCaseHistoryRecord = iv != null ? iv.inProgressCaseHistoryRecord : null;
            DateTime fcuApprovalSubmissionDateTime = iv != null ? iv.fcuApprovalSubmissionDateTime : null;
            String oppStage = iv != null ? iv.oppStage : null;
            String previousStatus = iv != null ? iv.previousStatus : null;

			if(currentCase != null){
                // Determine if a FCU Hold cycle is ending in this run (FCU Hold → any other status)
                Boolean isFCUHoldExiting = GlobalConstants.HOLD_DUE_TO_FCU == previousStatus;

                // Compute accumulated FCU BH TAT in minutes
                Decimal existingFCUBHMins = currentCase.FCU_Approval_Rejection_TAT_in_BH__c != null
                    ? currentCase.FCU_Approval_Rejection_TAT_in_BH__c : 0;

                if(isFCUHoldExiting && fcuApprovalSubmissionDateTime != null){
                    // Add BH time for the FCU cycle that just ended (fcuHoldStart → now)
                    Long cycleBHMs = BusinessHours.diff(samplerBH.Id, fcuApprovalSubmissionDateTime, nowTs);
                    returnDuration.fcuBHTATInMins = existingFCUBHMins + (cycleBHMs / 60000.0);
                } else {
                    // Not exiting FCU Hold — use stored value as-is (already fully accumulated)
                    returnDuration.fcuBHTATInMins = existingFCUBHMins;
                }

                Long fcuBHMs = (Long)(returnDuration.fcuBHTATInMins * 60000);

                // Queueing TAT — set once when case first moves to In Progress
                if(currentCase.Status == GlobalConstants.CASE_IN_Progress && currentCase.Queuing_TAT_in_Business_Hours__c == NULL){
                    Long queueingBHMs = BusinessHours.diff(samplerBH.Id, currentCase.createdDate, nowTs);
                    if(oppStage == GlobalConstants.POST_SANCTION_STAGE){
                        returnDuration.queueingTATInBH = (Integer)((queueingBHMs - fcuBHMs) / 60000);
                    } else {
                        returnDuration.queueingTATInBH = (Integer)queueingBHMs / 60000;
                    }
                }

                // Processing TAT + Total TAT — set at terminal status
                if(inProgressCaseHistoryRecord != NULL &&
                   (currentCase.Status == GlobalConstants.COMPLETED ||
                    currentCase.Status == GlobalConstants.SENT_BACK_ACTION ||
                    currentCase.Status == GlobalConstants.SKIPPED)){
                    Long processingBHMs = BusinessHours.diff(samplerBH.Id, inProgressCaseHistoryRecord.createddate, nowTs);
                    returnDuration.processingTATInBH = (processingBHMs - fcuBHMs) / 60000.0;

                    Long totalBHMs = BusinessHours.diff(samplerBH.Id, currentCase.createdDate, nowTs);
                    returnDuration.TotalTATInBH = (totalBHMs - fcuBHMs) / 60000.0;
				}
			}
			results.add(returnDuration);
		}
		return results;
    }
    
    public class InputVariables{
        
        @InvocableVariable(label='Assigned Case History Record')
        public CaseHistory assignedCaseHistoryRecord;
        
        @InvocableVariable(label='In Progress Case History Record')
        public CaseHistory inProgressCaseHistoryRecord;
        
        @InvocableVariable(label='Case Record')
        public Case currentCase;
        
        @InvocableVariable(label='FCU Approval Submission DateTime')
        public DateTime fcuApprovalSubmissionDateTime; 
        
        @InvocableVariable(label='Opportunity Stage')
        public String oppStage; 
       
        @InvocableVariable(label='Previous Case Status')
        public String previousStatus;

    }
    
    public class OutputVariables{
        
        @InvocableVariable
        public Decimal queueingTATInBH;
        
         @InvocableVariable
        public Decimal processingTATInBH;
        
        @InvocableVariable
        public Decimal TotalTATInBH;
     
        @InvocableVariable
        public Decimal fcuBHTATInMins;

    }
}