/**
 * Sends the completed EPL dedupe data to the Super Web integration master.
 * The endpoint and Integration Master configuration are managed in Salesforce.
 */
public without sharing class SuperWebDedupeCompletionQueueable implements Queueable, Database.AllowsCallouts {
    // Match the action used by the existing Post Sanction FOS notification.
    private static final String SUPER_WEB_ACTION = GlobalConstants.POST_SANCTION_FOS_INTEGRATION;
    private static final String EPL_PRODUCT_TYPE = 'EPL';
    private static final String COMPLETED = 'Completed';

    private final Id opportunityId;

    public SuperWebDedupeCompletionQueueable(Id opportunityId) {
        this.opportunityId = opportunityId;
    }

    public void execute(QueueableContext context) {
        try {
            Opportunity application = [
                SELECT Id, Application_Id__c, PL_Product_Type__c, Contract_Type__c,
                       CPC_Dedupe_Tasks_Status__c, FCU_Status__c, FCU_Sampled_Status__c,
                       FCU_Sampler_Remarks__c, FCU_Vendor_Remarks__c, FCU_Manager_Remarks__c,
                       FCU_Action_Date_Time__c, CPC1_Sendback_Count__c,
                       CPC1_Entry_TimeStamp__c, CPC1_Exit_Timestamp__c,
                       CPC1_Actual_Time_Spent_In_Mins__c
                FROM Opportunity
                WHERE Id = :opportunityId
                WITH SYSTEM_MODE
                LIMIT 1
            ];
            System.debug('Super Web Dedupe Completion Queueable: Opportunity Id: ' + opportunityId + ', Application Id: ' + application.Application_Id__c);
            // Guard against duplicate flow invocations and non-EPL applications.
            if (application.PL_Product_Type__c != EPL_PRODUCT_TYPE || application.CPC_Dedupe_Tasks_Status__c != COMPLETED) {
                return;
            }

            Case dedupeCase;
            List<Case> cases = [
                SELECT Id, OwnerId, Total_Time_Spent_In_Mins__c,
                       Actual_Time_Spent_In_Mins__c, Idle_Time_Spent_In_Mins__c
                FROM Case
                WHERE Loan_Application__c = :application.Id
                  AND Type = :GlobalConstants.DEDUPE_CASE_TYPE
                  AND Status = :COMPLETED
                WITH SYSTEM_MODE
                ORDER BY LastModifiedDate DESC
                LIMIT 1
            ];
            System.debug('Super Web Dedupe Completion Queueable: Found ' + cases.size() + ' completed dedupe cases for Opportunity Id: ' + opportunityId);
            if (!cases.isEmpty()) {
                dedupeCase = cases[0];
            }
            System.debug('Super Web Dedupe Completion Queueable: Dedupe Case Id: ' + (dedupeCase != null ? dedupeCase.Id : 'null'));
            List<Applicant__c> applicants = [
                SELECT Applicant_Id__c, External_Customer_Id__c, CIF_Number__c,
                       CPC_Remarks__c, Posidex_Output__c
                FROM Applicant__c
                WHERE Loan__c = :application.Id
                  AND Posidex_Output__c = :GlobalConstants.PROBABLE_MATCH
                WITH SYSTEM_MODE
            ];
            System.debug('Super Web Dedupe Completion Queueable: Found ' + applicants.size() + ' applicants with probable match for Opportunity Id: ' + opportunityId);
            User caseOwner = CaseService.getLatestCaseOwner(application.Id, GlobalConstants.DEDUPE_CASE_TYPE);
            Map<String, Object> dedupeVerification = buildDedupeVerification(applicants, caseOwner, dedupeCase);
            System.debug('Super Web Dedupe Completion Queueable: Dedupe Verification Payload: ' + dedupeVerification);
            Map<String, Object> postSanctionWrapper = new Map<String, Object>();
            postSanctionWrapper.put('sanctionVerification', buildSanctionVerification(application));
            postSanctionWrapper.put('loanApplication', buildLoanApplication(application));
            postSanctionWrapper.put('dedupeVerification', dedupeVerification);
            postSanctionWrapper.put('cpcOverallTAT', buildCpcOverallTat(application));

            // Keep the same envelope and records sections as the existing FOS Post Sanction request.
            CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(application.Application_Id__c, SUPER_WEB_ACTION);
            CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo, postSanctionWrapper, false);
            CustomAPIResponse payload = new CustomAPIResponse(GlobalConstants.SUCCESS, data);
            System.debug('Super Web Dedupe Completion Queueable: Final Payload to send to Super Web: ' + payload);
            SuperWebAPIIntegrationHandler.sendNotification(application.Id, payload, SUPER_WEB_ACTION);
        } catch (Exception ex) {
            Log.error(ex, Log.SeverityType.valueOf('High'));
        } finally {
            Log.saveLogs();
        }
    }

    private static Map<String, Object> buildDedupeVerification(
        List<Applicant__c> applicants, User caseOwner, Case dedupeCase
    ) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('status', COMPLETED);
        List<Object> applicantDetails = new List<Object>();
        for (Applicant__c applicant : applicants) {
            Map<String, Object> detail = new Map<String, Object>();
            detail.put('applicantId', applicant.Applicant_Id__c);
            if (String.isNotBlank(applicant.External_Customer_Id__c)) {
                detail.put('recordId', applicant.External_Customer_Id__c);
            }
            if (String.isNotBlank(applicant.CIF_Number__c)) {
                detail.put('cifNumber', applicant.CIF_Number__c);
            }
            applicantDetails.add(detail);
        }
        result.put('applicantDetails', applicantDetails);
        result.put('cpcName', caseOwner == null ? '' : caseOwner.Name);
        result.put('cpcCode', caseOwner == null || String.isBlank(caseOwner.SAP_Id__c) ? '' : caseOwner.SAP_Id__c);
        result.put('caseTAT', new Map<String, Object>{
            'TotalInMins' => dedupeCase == null || dedupeCase.Total_Time_Spent_In_Mins__c == null ? 0 : (Integer)dedupeCase.Total_Time_Spent_In_Mins__c,
            'ActualInMins' => dedupeCase == null || dedupeCase.Actual_Time_Spent_In_Mins__c == null ? 0 : (Integer)dedupeCase.Actual_Time_Spent_In_Mins__c,
            'IdleInMins' => dedupeCase == null || dedupeCase.Idle_Time_Spent_In_Mins__c == null ? 0 : (Integer)dedupeCase.Idle_Time_Spent_In_Mins__c
        });
        return result;
    }

    /** Mirrors the completed postSanctionVerification section built by FOS. */
    private static Map<String, Object> buildSanctionVerification(Opportunity application) {
        List<Case> cases = [
            SELECT Id, Total_Time_Spent_In_Mins__c, Actual_Time_Spent_In_Mins__c,
                   Idle_Time_Spent_In_Mins__c
            FROM Case
            WHERE Loan_Application__c = :application.Id
              AND Type = :GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE
            WITH SYSTEM_MODE
            ORDER BY LastModifiedDate DESC
            LIMIT 1
        ];
        Case verificationCase = cases.isEmpty() ? new Case() : cases[0];
        User owner = CaseService.getLatestCaseOwner(
            application.Id, GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE
        );

        Map<String, Object> result = new Map<String, Object>{
            'status' => COMPLETED,
            'caseTAT' => new Map<String, Object>{
                'TotalInMins' => verificationCase.Total_Time_Spent_In_Mins__c == null
                    ? 0 : (Integer) verificationCase.Total_Time_Spent_In_Mins__c,
                'IdleInMins' => verificationCase.Idle_Time_Spent_In_Mins__c == null
                    ? 0 : (Integer) verificationCase.Idle_Time_Spent_In_Mins__c,
                'ActualInMins' => verificationCase.Actual_Time_Spent_In_Mins__c == null
                    ? 0 : (Integer) verificationCase.Actual_Time_Spent_In_Mins__c
            }
        };
        if (owner != null) {
            result.put('cpcName', owner.Name);
            result.put('cpcCode', String.isBlank(owner.SAP_Id__c) ? '' : owner.SAP_Id__c);
        }
        return result;
    }

    /** Mirrors the loanApplication fields included by PostSanctionNotificationToFOS. */
    private static Map<String, Object> buildLoanApplication(Opportunity application) {
        List<Loan_Approval_Comments__c> approvalComments = [
            SELECT Comments__c
            FROM Loan_Approval_Comments__c
            WHERE Loan__c = :application.Id AND Approval__r.Type__c = 'FCU'
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        Integer sendbackCount = application.CPC1_Sendback_Count__c == null
            ? 0 : Integer.valueOf(application.CPC1_Sendback_Count__c);
        Map<String, Object> result = new Map<String, Object>{
            'Id' => application.Id,
            'Application_Id__c' => application.Application_Id__c,
            'FCU_Status__c' => application.FCU_Status__c,
            'FCU_Sampled_Status__c' => application.FCU_Sampled_Status__c,
            'FCU_Sampler_Remarks__c' => application.FCU_Sampler_Remarks__c,
            'FCU_Vendor_Remarks__c' => application.FCU_Vendor_Remarks__c,
            'CPC1_Sendback_Count__c' => sendbackCount,
            'FCU_Manager_Remarks__c' => application.FCU_Manager_Remarks__c,
            'FCU_Action_Date_Time__c' => application.FCU_Action_Date_Time__c == null
                ? null : application.FCU_Action_Date_Time__c.format('yyyy-MM-dd\'T\'HH:mm:ss.SSSZ'),
            'FCU_Approver_Remarks' => approvalComments.isEmpty() ? null : approvalComments[0].Comments__c
        };
        return result;
    }

    /** Mirrors calculateOverallTATPostSanction, including its output key casing. */
    private static Map<String, Object> buildCpcOverallTat(Opportunity application) {
        Map<String, Object> result = new Map<String, Object>();
        Integer totalMinutes;
        Integer actualMinutes = application.CPC1_Actual_Time_Spent_In_Mins__c == null
            ? null : (Integer) application.CPC1_Actual_Time_Spent_In_Mins__c;
        if (application.CPC1_Exit_Timestamp__c != null && application.CPC1_Entry_TimeStamp__c != null) {
            totalMinutes = (Integer) ((application.CPC1_Exit_Timestamp__c.getTime() -
                application.CPC1_Entry_TimeStamp__c.getTime()) / (1000 * 60));
        }
        if (totalMinutes != null) {
            result.put('totalTimeSpentInMins', totalMinutes);
        }
        if (actualMinutes != null) {
            result.put('actualTimeSpentInMins', actualMinutes);
        }
        if (totalMinutes != null && actualMinutes != null) {
            result.put('IdleTimeSpentInMins', totalMinutes - actualMinutes);
        }
        result.put('CPC1EntryTime', application.CPC1_Entry_TimeStamp__c == null
            ? '' : application.CPC1_Entry_TimeStamp__c.format('HH:mm:ss', 'Asia/Kolkata'));
        result.put('CPC1ExitTime', application.CPC1_Exit_Timestamp__c == null
            ? '' : application.CPC1_Exit_Timestamp__c.format('HH:mm:ss', 'Asia/Kolkata'));
        return result;
    }
}