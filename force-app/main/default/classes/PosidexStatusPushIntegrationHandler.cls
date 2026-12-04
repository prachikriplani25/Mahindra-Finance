/**
 * @author          Nikhil Kulkarni
 * @date            2026-04-13
 * @description     Self-contained integration handler for the Posidex Status Push API.
 *
 * Modification Log:
 * ----------------------------------------------------------------------------------
 * Developer          Date           Story                     Description
 * ----------------------------------------------------------------------------------
 * Nikhil Kulkarni     2026-04-13     MT-14694/MT-15901      Initial Version
 */
public with sharing class PosidexStatusPushIntegrationHandler extends IntegrationHandler {

    /** Posidex API field length constraints. */
    @TestVisible
    private static  Integer MAX_STATUS_LENGTH; 
    @TestVisible
    private static  Integer MAX_REMARKS_LENGTH;
    @TestVisible
    private static List<String> ACCEPTED_APPLICANT_TYPE;

    public static Boolean skipDML = false;

    public static List<IntegrationUtility> utilityInstanceList =new List<IntegrationUtility>();

    public static void deferDML(){
        skipDML = true;
    }

    public static void performDML(){
        if(!utilityInstanceList.isEmpty()){
            for(IntegrationUtility utility :utilityInstanceList){
                utility.save();
            }
        }
    }

    /**
     * MAP populated through Custommetadata Posidex_App_Status_Update_Field_Mapping__mdt
     */
    @TestVisible
    private static Map<String, String> FCU_STATUS_OPP_FIELD = new Map<String, String>();

    @TestVisible
    private static final String LOAN_APPROVAL_COMMENT = 'LOAN_APPROVAL_COMMENT';

    @TestVisible
    private static final String FCU_STATUS = 'FCU_STATUS';

    /**
     * @description create a Map of FCu staus and refernce field api name from custom metadata
     */
    public static Map<String, String> getStatusFieldApiNameMap() {
    Map<String, String> statusToFieldApiNameMap = new Map<String, String>();

    for (Posidex_App_Status_Update_Field_Mapping__mdt record : [
        SELECT FCU_Status__c, Reference_Field_API_Name__c
        FROM Posidex_App_Status_Update_Field_Mapping__mdt 
        WHERE Is_Active__c = true
    ]) {
        statusToFieldApiNameMap.put(record.FCU_Status__c, record.Reference_Field_API_Name__c);
    }

    return statusToFieldApiNameMap;
}

    /**
     * @description Fully resolves AcceptanceStatus and AcceptanceOrRejectionRemarks for the
     *              given Opportunity, queries its Posidex-matched applicants, and calls the
     *              Posidex Status Push API once per applicant.
     * @param applicationId        Application_Id__c from Opportunity/Loan Application
     */
    public static void sendDedupeAcceptanceStatus(string applicationId) {
        try{
            FCU_STATUS_OPP_FIELD = getStatusFieldApiNameMap();
            MAX_STATUS_LENGTH = Integer.valueOf(App_Constants__mdt.getInstance('POSIDEX_STATUS_API_MAX_STATUS_LENGTH').Value__c);
            MAX_REMARKS_LENGTH = Integer.valueOf(App_Constants__mdt.getInstance('POSIDEX_STATUS_API_MAX_REMARKS_LENGTH').Value__c);
            ACCEPTED_APPLICANT_TYPE = App_Constants__mdt.getInstance('POSIDEX_STATUS_API_ACCEPTED_APPLICANTS').Value__c.split(',');
            List<Integration_Checklist__c> checklists = new List<Integration_Checklist__c>();
            String acceptanceStatus;
            String remarks;
            Opportunity opp = getOpportunityDetails(applicationId);
            if (opp == null) {
                return;
            }
            

            Map<String, PosidexStatusUtility.StatusWrapper> dedupeApplicationStatusMapp = new Map<String, PosidexStatusUtility.StatusWrapper>();
            dedupeApplicationStatusMapp = PosidexStatusUtility.getApplicationStatusAndRemark(new List<String>{applicationId});

            if(applicationid != null && dedupeApplicationStatusMapp.containsKey(applicationid) && dedupeApplicationStatusMapp.get(applicationid).stage != null){
                remarks = !dedupeApplicationStatusMapp.get(applicationid).statusList.isEmpty() ? String.join(dedupeApplicationStatusMapp.get(applicationid).statusList, ' - ') : '';
                acceptanceStatus = dedupeApplicationStatusMapp.get(applicationid).stage != null ? dedupeApplicationStatusMapp.get(applicationid).stage : '';
            }

            /*// ── 1. Resolve AcceptanceStatus from CMDT ─────────────────────────────────
            Posidex_App_Status_Mapping__mdt config = getStageConfig(opp.StageName, opp.Sub_Stage__c);
            if (config == null) {
                return;
            }

            String acceptanceStatus = config.Acceptance_Status__c;
            if (String.isNotBlank(config.Remarks_Source__c)
                && config.Remarks_Source__c.contains(FCU_STATUS)
                && String.isNotBlank(opp.FCU_Status__c)) {
                acceptanceStatus = acceptanceStatus + '_' + opp.FCU_Status__c;
            }

            String remarks = resolveRemarks(opp, config);
            */

            List<Applicant__c> applicants = [
                SELECT Id, Applicant_Type__c,Loan__r.Application_Id__c,
                    Posidex_Customer_Unique_Id__c, Posidex_Request_Id__c,
                    (SELECT Type__c
                        FROM   Party_Relationships__r
                        WHERE  Is_Primary__c = true
                        AND  Is_Active__c  = true
                        LIMIT  1)
                FROM   Applicant__c
                WHERE  Loan__c = :opp.Id
                AND  Posidex_Customer_Unique_Id__c != null
                AND  Posidex_Request_Id__c != null
                AND Applicant_Type__c IN : ACCEPTED_APPLICANT_TYPE
                WITH   SYSTEM_MODE
            ];

            if (applicants.isEmpty()) {
                return;
            }

            PosidexStatusPushIntegrationHandler.deferDML();
            
            // ── 4. One API call per applicant ─────────────────────────────────────────
            for (Applicant__c applicant : applicants) {
                checklists.add(callout(opp.Id, applicant, acceptanceStatus, remarks));
            }

            PosidexStatusPushIntegrationHandler.performDML();
        }Catch(Exception ex){
            List<Object> values = new List<Object>();
            values.add(' Application Id : '+applicationId);
            Log.error(ex.getMessage(), values, Log.SeverityType.High);
        }finally{
             Log.saveLogs();
        }
    }

    public List<Object> generateRequest(List<Object> recordList) {
        return null;
    }

    /**
     * @description Finds the active Posidex_App_Status_Mapping__mdt record for the Opportunity's
     *              Stage + Sub-Stage.
     * @param stage    Opportunity StageName
     * @param subStage Opportunity Sub_Stage__c
     * @return         Matching config record, or null if none found
     */
    private static Posidex_App_Status_Mapping__mdt getStageConfig(String stage, String subStage) {
        // TODO : Handle the withdrawn case
        Posidex_App_Status_Mapping__mdt exactMatch     = null;
        Posidex_App_Status_Mapping__mdt stageOnlyMatch = null;

        for (Posidex_App_Status_Mapping__mdt cfg : [
            SELECT Stage__c, Sub_Stage__c, Acceptance_Status__c,Remarks_Source__c
            FROM   Posidex_App_Status_Mapping__mdt
            WHERE  Is_Active__c = true
              AND  Stage__c     = :stage
        ]) {
            if (cfg.Sub_Stage__c == subStage) {
                exactMatch = cfg;
                break;
            }
            if (String.isBlank(cfg.Sub_Stage__c) && stageOnlyMatch == null) {
                stageOnlyMatch = cfg;
            }
        }

        return exactMatch != null ? exactMatch : stageOnlyMatch;
    }

    /**
     * @description Queries the Opportunity with required fields for Posidex API.
     * @param applicationId Opportunity (Loan Application) Id
     * @return      Opportunity record or null if not found
     */
    private static Opportunity getOpportunityDetails(string applicationId) {
        List<String> fields = Utility.getFields(Opportunity.SobjectType);
        string query = 'SELECT '+ String.join(fields, ',') + ' FROM Opportunity WHERE Application_Id__c = :applicationId WITH SYSTEM_MODE';
        List<Opportunity> opps = Database.query(query);
        system.debug('opps : '+opps);
        return opps.isEmpty() ? null : opps[0];
    }

    /**
     * @description Routes remark resolution based on the Remarks_Source__c value from CMDT.
     * @param opp           Opportunity with all remarks fields pre-loaded
     * @param remarksSource Posidex_App_Status_Mapping__mdt.Remarks_Source__c value
     * @return              Resolved remark string (never null)
     */
    private static String resolveRemarks(Opportunity opp, Posidex_App_Status_Mapping__mdt config) {
        string remarks = '';
        List<String> remarksList = new List<String>();
        List<string> remakResourceLst = String.isBlank(config.Remarks_Source__c)
            ? new List<String>()
            : config.Remarks_Source__c.split(',');
        Map<String, Schema.SObjectField> oppFields = Schema.SObjectType.Opportunity.fields.getMap();

        for(string str : remakResourceLst){
            str = str.trim();

            if(str == FCU_STATUS) {
                String fcuRemark = resolveFcuRemark(opp);
                if(String.isNotBlank(fcuRemark)) {
                    remarksList.add(fcuRemark);
                }
            }

            if(str == LOAN_APPROVAL_COMMENT) {
                String approvalRemark = resolveLoanApprovalRemark(opp);
                if(String.isNotBlank(approvalRemark)) {
                    remarksList.add(approvalRemark);
                }
            }

            if(oppFields.containsKey(str)) {
                Object val = opp.get(str);
                if(val != null) {
                    remarksList.add(String.valueOf(val));
                }
            }
        }
        remarks = String.join(remarksList, ' - ');
            
        return remarks;
    }

    /**
     * @description this method is get loan Approval comments for Sanction Approval.
     */
    private static string resolveLoanApprovalRemark(opportunity opp){

            return resolveLatestApprovalComment(opp.Id,'Sanction');
    }

    /**
     * @description Resolves the FCU remark using one of two strategies based on the current FCU_Status__c value:
     * @param opp  Opportunity with FCU_Status__c and all Opportunity remarks fields pre-loaded
     * @return     Resolved remark string, or empty string if status is blank / unmapped
     */
    private static String resolveFcuRemark(Opportunity opp) {
        if (String.isBlank(opp.FCU_Status__c)) {
            return '';
        }
        system.debug(opp.FCU_Status__c);
        system.debug('FCU_STATUS_OPP_FIELD : '+FCU_STATUS_OPP_FIELD);
        // FCU Send Back / FCU Screened / FCU Positive → read from Opportunity field
        String remarksField = FCU_STATUS_OPP_FIELD.get(opp.FCU_Status__c);
		system.debug(remarksField);
        // FCU Rejected / FCU Approved → latest Loan_Approval_Comments__c (Type = FCU)
        if (remarksField == LOAN_APPROVAL_COMMENT) {
            return resolveLatestApprovalComment(opp.Id,'FCU');
        }
        
        if (String.isBlank(remarksField)) {
            return '';
        }
        Object val = opp.get(remarksField);
        return val != null ? String.valueOf(val) : '';
    }

    /**
     * @description Queries the most recent Loan_Approval_Comments__c record of Type 'FCU'
     *              for the given Opportunity and returns its Comments__c value.
     * @param oppId  Opportunity (Loan Application) Id
     * @return       Latest FCU comment text, or empty string if none found
     */
    private static String resolveLatestApprovalComment(Id oppId, string type) {
        List<Loan_Approval_Comments__c> comments = [
            SELECT Comments__c
            FROM   Loan_Approval_Comments__c
            WHERE  Loan__c  = :oppId
              AND  Approval__r.Type__c =:type
            WITH   SYSTEM_MODE
            ORDER BY CreatedDate DESC
            LIMIT  1
        ];
        return (!comments.isEmpty() && String.isNotBlank(comments[0].Comments__c))
               ? comments[0].Comments__c
               : '';
    }

    /**
     * @description Executes a single Posidex Status Push API callout for one applicant and
     *              returns the Integration_Checklist__c record for audit.
     */
    private static Integration_Checklist__c callout(
            Id oppId,
            Applicant__c applicant,
            String acceptanceStatus,
            String remarks) {

        IntegrationUtility utilityInstance = new IntegrationUtility(GlobalConstants.POSIDEX_ACCEPTANCE_STATUS_API);
        Uuid uuId = new Uuid();

        Integration_Checklist__c checklistRecord = new Integration_Checklist__c(
            Reference_ID__c = uuId.getValue(),
            Is_Latest__c    = true,
            Loan__c         = oppId 
        );

        if(skipDML){
            utilityInstance.deferDML();
        }

        utilityInstance.requestInstance.checklistRecord = checklistRecord;
        utilityInstance.requestInstance.contentType     = 'application/json';
        utilityInstance.requestInstance.request         = buildRequestBody(applicant, acceptanceStatus, remarks);

        IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();

        utilityInstanceList.add(utilityInstance);

        return response.checklistRecord;
    }

    /**
     * @description Serialises the Posidex API payload for a single applicant.
     * @param applicant 
     * @param acceptanceStatus 
     * @param remarks 
     * @return String
     */
    private static String buildRequestBody(
            Applicant__c applicant,
            String acceptanceStatus,
            String remarks) {

        RequestBodyWrapper body           = new RequestBodyWrapper();
        body.RequestId                    = applicant.Posidex_Request_Id__c; // TODO: If Posidex_Request_Id__c avaiable then 
                															// triger the API.
        body.CustUnqId                    = applicant.Posidex_Customer_Unique_Id__c;
        body.AcceptanceStatus             = truncate(acceptanceStatus, MAX_STATUS_LENGTH);// TODO: Do we need to truncate this
        body.AcceptanceOrRejectionRemarks = remarks == '' ? '' : truncate(remarks, MAX_REMARKS_LENGTH); // TODO: Do we need to truncate this // null check
        body.ApplicationId                = applicant.Loan__r.Application_Id__c;
        return JSON.serialize(body);
    }


    /**
     * @description Returns the value truncated to maxLength characters.
     * @param value 
     * @param maxLength 
     * @return String
     */
    private static String truncate(String value, Integer maxLength) {
        if (String.isBlank(value)) {
            return '';
        }
        return value.length() > maxLength ? value.left(maxLength) : value;
    }


    /**
     * @description Posidex Status Push API request payload — one object per applicant callout.
     */
    public class RequestBodyWrapper {
        public String RequestId;
        public String CustUnqId;
        public String AcceptanceStatus;
        public String AcceptanceOrRejectionRemarks;
        public String ApplicationId;
    }
}