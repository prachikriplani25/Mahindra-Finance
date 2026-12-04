/**
* @author Salesforce.com Foundation
* @date 07/07/2025
* @testclass 
* @description Class written to create sendback history
**/
public without sharing class SendBackHistoryController implements Queueable {

    public static string postSanctionField = 'Is_PostSanction_Resubmitted__c';
    public static string preDoField = 'Is_PreDO_Resubmitted__c';
    public static string noSendBack = 'No Send Back';
    public static string sendbackTypeCPC = 'CPC';
    public static string sendbackTypeFCU = 'FCU';
    private String sendbackWrap;
    private string stage;
    private string loanId;

    /**
    * @description Constructor to Get the Parameters.
    * @param sendbackWrap
    * @param stage
    * @param loanId
    * @return void
    */
    public SendBackHistoryController(String sendbackWrap,string stage,string loanId) {
        this.sendbackWrap = sendbackWrap;
        this.stage = stage;
        this.loanId = loanId;
    }
    
    /**
    * @description Used to Process Sendback History for Sendback Method on Queueable Call.
    * @param context
    * @return void
    */
    public void execute(QueueableContext context) {
        processSendbackHistory(sendbackWrap,stage,loanId);
    }


    /**
    * @description Used to Process Sendback History for Sendback.
    * @param sendbackWrap
    * @param stage
    * @param loanId
    * @return void
    */
    public static void processSendbackHistory(String sendbackWrap,string stage,string loanId){
        try {
            sendbackWrap = sendbackWrap.replaceAll('Loan__r', 'loanRecWrap');
            Map<String, Case> caseTypeMap = new Map<String, Case>();
            Opportunity loanDetails = [SELECT Id, FCU_Resubmission_Date_Time__c, StageName, FCU_Sampler__c FROM Opportunity WHERE Id =: loanId WITH SYSTEM_MODE];
            NotificationWrapper sendbackWrapper = (NotificationWrapper)JSON.deserialize(sendbackWrap, NotificationWrapper.Class);
            List<Case> caseList = getreleventCases(loanId, loanDetails.StageName);  
            //This is used to check if the Histroy is present for the Latest Cases present - To avoid duplication when the Notification is retriggered
            if(checkHistoryAlreadyPresent(caseList, loanDetails) == false){  
                // Prepare the map of the cases based on the type
                if(caseList!= null && caseList.size() > 0 && caseList.isEmpty() == false){
                    for(Case caseRec : caseList){
                        if(!caseTypeMap.containsKey(caseRec.Type)){
                            caseTypeMap.put(caseRec.Type, caseRec);
                        }
                    }
                }
                List<Sendback_Comment_History__c> sendBackHistoryList = new List<Sendback_Comment_History__c>();
                // This is used to Get Post Sanction Verification case Sendback Information
                if(sendbackWrapper?.postSanctionVerification?.objectWrapperList != null){
                    sendBackHistoryList.addAll(getDetailsFromWrapper(sendbackWrapper.postSanctionVerification.objectWrapperList, caseTypeMap.get(GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE), loanId));
                }
                // This is used to Get Dedupe case Sendback Information
                if(sendbackWrapper?.dedupeVerification?.objectWrapperList != null){
                    if(sendbackWrapper.dedupeVerification.status == GlobalConstants.SEND_BACK_ACTION){
                        sendBackHistoryList.addAll(getDetailsFromWrapperDedupe(sendbackWrapper.dedupeVerification.objectWrapperList, caseTypeMap.get(GlobalConstants.DEDUPE_CASE_TYPE), loanId));
                    }
                }
                // This is used to Get PreDo Verification case Sendback Information
                if(sendbackWrapper?.preDOVerification?.objectWrapperList != null){
                    sendBackHistoryList.addAll(getDetailsFromWrapper(sendbackWrapper.preDOVerification.objectWrapperList, caseTypeMap.get(GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE), loanId));
                }
                // This is used to Get Disbursment case Sendback Information
                if(sendbackWrapper?.disbursementVerification?.objectWrapperList != null){
                    sendBackHistoryList.addAll(getDetailsFromWrapper(sendbackWrapper.disbursementVerification.objectWrapperList, caseTypeMap.get(GlobalConstants.DISBURSEMENT_CASE_TYPE), loanId));
                } 
                // This is used to TVR case Sendback Information
                if(sendbackWrapper?.tvrVerification != null){
                    if(sendbackWrapper?.tvrVerification?.status == GlobalConstants.SEND_BACK_ACTION || sendbackWrapper?.tvrVerification?.status == GlobalConstants.SENT_BACK_ACTION){
                        Case caseRec = caseTypeMap.get(GlobalConstants.TVR_CASE_TYPE);
                        Sendback_Comment_History__c sendbackHistoryRecord = new Sendback_Comment_History__c();
                        sendbackHistoryRecord.Loan_Application__c = loanId;
                        sendbackHistoryRecord.Case__c = caseRec?.Id;
                        sendbackHistoryRecord.Activity__c = caseRec?.Type;
                        sendbackHistoryRecord.From_Stage__c = caseRec?.Loan_Application__r.StageName;
                        sendbackHistoryRecord.Sendback_Remark__c = caseRec?.Loan_Application__r.TVR_Comments__c;
                        sendbackHistoryRecord.OwnerId = caseRec?.OwnerId != null ? caseRec?.OwnerId : UserInfo.getUserId() ;
                        sendBackHistoryList.add(sendbackHistoryRecord);
                    }
                }
                if((sendbackWrapper?.loanApplication != null && sendbackWrapper?.loanApplication?.FCU_Status__c != null && sendbackWrapper?.loanApplication?.FCU_Status__c == GlobalConstants.FCU_STATUS_SEND_BACK) ){
                    sendBackHistoryList.addAll(getDetailsFromWrapperFCU(sendbackWrapper.loanApplication, loanDetails));
                }
                if((sendbackWrapper?.approval?.loanRecWrap != null && sendbackWrapper?.approval?.loanRecWrap?.FCU_Status__c != null && sendbackWrapper?.approval?.loanRecWrap?.FCU_Status__c == GlobalConstants.FCU_STATUS_SEND_BACK) ){
                    sendBackHistoryList.addAll(getDetailsFromWrapperFCU(sendbackWrapper.approval.loanRecWrap, loanDetails));
                } 
                //Inserts all at once
                if(sendBackHistoryList.size() > 0){
                    INSERT AS System sendBackHistoryList;  
                }
            }    
        }
        catch (Exception ex) {
            Log.error(ex, Log.SeverityType.LOW);
        }
    }

    /**
    * @description Used to Get the FCU Sendback Comments
    * @param loanWrapperDetails
    * @param loanId
    * @return List<Sendback_Comment_History__c>
    */

    public static List<Sendback_Comment_History__c> getDetailsFromWrapperFCU(Opportunity loanWrapperDetails, Opportunity loanRec){
        List<Sendback_Comment_History__c> sendBackHistoryList = new List<Sendback_Comment_History__c>();
        List<Sendback_Comment_History__c> sendbackHistoryFCU = getLatestSendbackHistoryFCU(loanRec.Id);
        if(sendbackHistoryFCU != null && sendbackHistoryFCU.size() > 0){
            if(sendbackHistoryFCU[0].FCU_Resubmission_Timestamp__c != loanRec.FCU_Resubmission_Date_Time__c){
                Sendback_Comment_History__c sendbackHistoryRecord = new Sendback_Comment_History__c();
                sendbackHistoryRecord.Loan_Application__c = loanRec.Id;
                sendbackHistoryRecord.FCU_Resubmission_Timestamp__c = loanRec.FCU_Resubmission_Date_Time__c;
                sendbackHistoryRecord.Activity__c = sendbackTypeFCU;
                sendbackHistoryRecord.Sendback_Type__c = sendbackTypeFCU;
                sendbackHistoryRecord.From_Stage__c = loanRec.StageName;
                sendbackHistoryRecord.Sendback_Remark__c = loanWrapperDetails.FCU_Sampler_Remarks__c;
                sendbackHistoryRecord.OwnerId = loanRec.FCU_Sampler__c ;
                sendBackHistoryList.add(sendbackHistoryRecord);
                return sendBackHistoryList;
            }
        } else{
            Sendback_Comment_History__c sendbackHistoryRecord = new Sendback_Comment_History__c();
            sendbackHistoryRecord.Loan_Application__c = loanRec.Id;
            sendbackHistoryRecord.FCU_Resubmission_Timestamp__c = loanRec.FCU_Resubmission_Date_Time__c;
            sendbackHistoryRecord.Activity__c = sendbackTypeFCU;
            sendbackHistoryRecord.Sendback_Type__c = sendbackTypeFCU;
            sendbackHistoryRecord.From_Stage__c = loanRec.StageName;
            sendbackHistoryRecord.Sendback_Remark__c = loanWrapperDetails.FCU_Sampler_Remarks__c;
            sendbackHistoryRecord.OwnerId = loanRec.FCU_Sampler__c ;
            sendBackHistoryList.add(sendbackHistoryRecord);
            return sendBackHistoryList;
        }
        return sendBackHistoryList;
    }

    /**
    * @description Used to Get the Sendback Comments
    * @param objectWrapperList
    * @param caseRec
    * @param loanId
    * @return List<Sendback_Comment_History__c>
    */

    public static List<Sendback_Comment_History__c> getDetailsFromWrapper(List<cls_objectWrapperList> objectWrapperList, Case caseRec, String loanId){
        List<Sendback_Comment_History__c> sendBackHistoryList = new List<Sendback_Comment_History__c>();
        for(cls_objectWrapperList wrapperListRec : objectWrapperList){
            for(cls_sectionDetails sectionRec : wrapperListRec.sectionDetails){
                if(sectionRec?.fieldsList != null && !sectionRec.fieldsList.contains(noSendBack)){
                    Sendback_Comment_History__c sendbackHistoryRecord = new Sendback_Comment_History__c();
                    sendbackHistoryRecord.Loan_Application__c = loanId;
                    sendbackHistoryRecord.Case__c = caseRec?.Id;
                    sendbackHistoryRecord.Sendback_Type__c = sendbackTypeCPC;
                    sendbackHistoryRecord.Activity__c = caseRec?.Type;
                    sendbackHistoryRecord.From_Stage__c = caseRec?.Loan_Application__r.StageName;
                    sendbackHistoryRecord.Sendback_Object__c = wrapperListRec?.objectName;
                    sendbackHistoryRecord.Sendback_Category__c = sectionRec?.sectionName;
                    sendbackHistoryRecord.Sendback_Fields__c = sectionRec?.fieldsList != null ? String.join(sectionRec.fieldsList, ';') : null;
                    sendbackHistoryRecord.Sendback_Remark__c = sectionRec?.CPCRemarks;
                    sendbackHistoryRecord.OwnerId = caseRec?.OwnerId != null ? caseRec?.OwnerId : UserInfo.getUserId() ;
                    sendBackHistoryList.add(sendbackHistoryRecord);
                }
            }
		}
        return sendBackHistoryList;
    }
    
    /**
    * @description Used to Get the Sendback Comments for Dedup
    * @param objectWrapperList
    * @param caseRec
    * @param loanId
    * @return List<Sendback_Comment_History__c>
    */

    public static List<Sendback_Comment_History__c> getDetailsFromWrapperDedupe(List<cls_objectWrapperList> objectWrapperList, Case caseRec, String loanId){
        List<Sendback_Comment_History__c> sendBackHistoryList = new List<Sendback_Comment_History__c>();
        for(cls_objectWrapperList wrapperListRec : objectWrapperList){ 
            Sendback_Comment_History__c sendbackHistoryRecord = new Sendback_Comment_History__c();
            sendbackHistoryRecord.Loan_Application__c = loanId;
            sendbackHistoryRecord.Case__c = caseRec?.Id;
            sendbackHistoryRecord.Activity__c = caseRec?.Type;
            sendbackHistoryRecord.Sendback_Type__c = sendbackTypeCPC;
            sendbackHistoryRecord.From_Stage__c = caseRec?.Loan_Application__r.StageName;
            sendbackHistoryRecord.Sendback_Object__c = GlobalConstants.APPLICANT_OBJECT;
            sendbackHistoryRecord.Sendback_Category__c = wrapperListRec.applicantId;
            sendbackHistoryRecord.Sendback_Remark__c = wrapperListRec?.CPCRemarks;
            sendbackHistoryRecord.OwnerId = caseRec?.OwnerId != null ? caseRec?.OwnerId : UserInfo.getUserId() ;
            sendBackHistoryList.add(sendbackHistoryRecord);
		}
        return sendBackHistoryList;
    }

	/**
    * @description Check the Aleady Present Comments in the Sendback Comments History Object and Return the Boolean Value
    * @param caseList
    * @param loanRecord
    * @return boolean
    */
    public static boolean checkHistoryAlreadyPresent(List<Case> caseList, Opportunity loanRecord){
        List<Sendback_Comment_History__c> sendbackHistoryRecord = getLatestSendbackHistory(loanRecord.Id);
        if(sendbackHistoryRecord.size() > 0 && sendbackHistoryRecord.isEmpty() == false){
            if(caseList != null && caseList.size() > 0 && caseList.isEmpty() == false){
                for(Case caserecord : caseList){
                    if(sendbackHistoryRecord[0].Case__c == caserecord.Id){
                        return true;
                    }
                }
            }
        }
        return false;
        
    }

    /**
    * @description Get Latest Sendback Histroy Record Using Query to the Database for FCU
    * @param loanId
    * @return List<Sendback_Comment_History__c>
    */
    public static List<Sendback_Comment_History__c> getLatestSendbackHistoryFCU(String loanId){
        return [SELECT Id, Case__c, FCU_Resubmission_Timestamp__c FROM Sendback_Comment_History__c WHERE Loan_Application__c =: loanId AND Sendback_Type__c =: sendbackTypeFCU WITH SYSTEM_MODE ORDER BY Createddate DESC LIMIT 1 ];
    }
    
    /**
    * @description Get Latest Sendback Histroy Record Using Query to the Database
    * @param loanId
    * @return List<Sendback_Comment_History__c>
    */
    public static List<Sendback_Comment_History__c> getLatestSendbackHistory(String loanId){
        return [SELECT Id, Case__c FROM Sendback_Comment_History__c WHERE Loan_Application__c =: loanId AND Sendback_Type__c =: sendbackTypeCPC WITH SYSTEM_MODE ORDER BY Createddate DESC LIMIT 1 ];
    }

	/**
	* @description Used To Get the Latest Case Against the Loan Application
	* @param opportunityId
    * @param stageName
	* @return List<Case>
	*/
    public static List<Case> getreleventCases(String opportunityId, String stageName){
        if(stageName == GlobalConstants.STAGE_POST_SANCTION){
            List<String> postsanctionCaseType = new List<String>();
            postsanctionCaseType.add(GlobalConstants.DEDUPE_CASE_TYPE);
            postsanctionCaseType.add(GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE);
            return getreleventCasesQuery(opportunityId, postSanctionField, postsanctionCaseType);
        } else if(stageName == GlobalConstants.STAGE_PRE_DO){
            List<String> preDoCaseType = new List<String>();
            preDoCaseType.add(GlobalConstants.DISBURSEMENT_CASE_TYPE);
            preDoCaseType.add(GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE);
            preDoCaseType.add(GlobalConstants.TVR_CASE_TYPE);
            return getreleventCasesQuery(opportunityId, preDoField, preDoCaseType);
        } else{
            return null;
        }
    }

    /**
	* @description Used To Get the Latest Case Based on the History of the Flag Change on Loan Application 
	* @param opportunityId
    * @param fieldName
    * @param caseType
	* @return List<Case>
	*/
    public static List<Case> getreleventCasesQuery(String opportunityId, String fieldName, List<String> caseType){
        List<OpportunityFieldHistory> ofhList = new List<OpportunityFieldHistory>();
        ofhList = [SELECT Id, NewValue, Createddate FROM OpportunityFieldHistory 
                WHERE OpportunityId =: opportunityId 
                AND Field =: fieldName 
                WITH SYSTEM_MODE ORDER BY Createddate DESC LIMIT 2];           
        
        if(ofhList.size() > 0 && ofhList.isEmpty() == false){
            for(OpportunityFieldHistory ofh : ofhList){
                system.debug(ofh.CreatedDate.addMinutes(-1));
                if(ofh.NewValue == true){
                    return [SELECT Id, Loan_Application__r.TVR_Comments__c, Loan_Application__r.StageName, Type, OwnerId FROM Case WHERE Loan_Application__c =: opportunityId 
                            AND CreatedDate >=: ofh.CreatedDate.addMinutes(-1) 
                            AND Type IN: caseType 
                            AND Status =: GlobalConstants.SENT_BACK 
                            WITH SYSTEM_MODE];
                }
            }
        } else{
            return [SELECT Id, Loan_Application__r.TVR_Comments__c, Loan_Application__r.StageName, Type, OwnerId FROM Case WHERE Loan_Application__c =: opportunityId 
                    AND Type IN: caseType 
                    AND Status =: GlobalConstants.SENT_BACK 
                    WITH SYSTEM_MODE];
        }
        return null;
    }
    
    /** 
    * @description Notification Request Wrapper
    */ 
    public class NotificationWrapper{
        public cls_postSanctionVerification postSanctionVerification;
        public cls_tvrVerification tvrVerification;
        public cls_preDOVerification preDOVerification;
        public cls_disbursementVerification disbursementVerification;
        public cls_dedupeVerification dedupeVerification;
        public Opportunity loanApplication;
        public cls_approval approval;
    }
    
    /**
    * @description Underwriter Notification Approval Request Wrapper
    */ 
    class cls_approval {
        public Opportunity loanRecWrap;
    }
    
    /**
    * @description PostSanction Notification Request Wrapper
    */ 
    class cls_postSanctionVerification {
        public String status;	//Send Back
        public List<cls_objectWrapperList> objectWrapperList;
    }
    /**
    * @description Category Notification Request Wrapper
    */ 
    class cls_objectWrapperList {
        public String cpcRemarks;	
        public List<cls_sectionDetails> sectionDetails;
        public String objectName;
        public String applicantId;	//APPID-01135322
        public String recordId;	//e38a2162-57d0-11f0-98cd-c3b4a7293389
    }
    /**
    * @description Section Notification Request Wrapper
    */ 
    class cls_sectionDetails {
        public String sectionName;	//Disbursemnet Details
        public List<String> fieldsList;
        public String CPCRemarks;	//Sendback for Disbursment
    }
    /**
    * @description TVR Notification Request Wrapper
    */ 
    class cls_tvrVerification {
        public String status;	//Send Back
    }
     /**
    * @description PreDO Notification Request Wrapper
    */ 
    class cls_preDOVerification {
        public String status;	//Send Back
        public cls_objectWrapperList[] objectWrapperList;
    }
     /**
    * @description Disbursment Notification Request Wrapper
    */ 
    class cls_disbursementVerification {
        public String status;	//Send Back
        public cls_objectWrapperList[] objectWrapperList;
    }
     /**
    * @description Dedupe Notification Request Wrapper
    */ 
    class cls_dedupeVerification {
        public cls_objectWrapperList[] objectWrapperList;
        public String status;	//Send Back
    }
}