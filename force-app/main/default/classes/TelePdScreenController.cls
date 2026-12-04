/**
 * @description Controller for Credit Tele PD questionnaire,
 * eligibility, read/write access, form submission and remarks.
 */
public without sharing class TelePdScreenController {

    /**
     * @description Default constructor for Tele PD controller.
     */
    public TelePdScreenController() {
    }

    private static final List<String> QUESTION_FIELDS = new List<String>{
        'Tele_PD_PD_Type_c__c',
        'Tele_PD_Done_With__c',
        'Tele_PD_Current_Residence__c',
        'Tele_PD_Stablity_In_case_of_Rented__c',
        'Tele_PD_Permanent_Address_Details__c',
        'Customer_Segment_as_per_Tele_PD__c',
        'Tele_PD_Family_Background__c',
        'Tele_PD_Other_Income_Sources__c',
        'Tele_PD_Observation_Status__c',
        'Tele_PD_Overall_Final_Remarks__c',
        'Tele_PD_Additional_Remarks_1__c',
        'Tele_PD_Additional_Remarks_2__c'
    };

    /**
     * @description Wrapper containing Tele PD eligibility,
     * edit access, applicant details, questionnaire values
     * and remarks history for the LWC.
     */
    public class ScreenData {
        @AuraEnabled public Boolean isEligible { get; set; }
        @AuraEnabled public Boolean isCreditUser { get; set; }
        @AuraEnabled public Boolean canEdit { get; set; }
        @AuraEnabled public Boolean isCompleted { get; set; }

        @AuraEnabled public String message { get; set; }
        @AuraEnabled public String applicantName { get; set; }
        @AuraEnabled public String mobileNumber { get; set; }
        @AuraEnabled public String dialerApplicationId { get; set; }

        @AuraEnabled public Id loanId { get; set; }
        @AuraEnabled public Id recordTypeId { get; set; }

        @AuraEnabled public Map<String, String> autoValues { get; set; }
        @AuraEnabled public Map<String, String> formValues { get; set; }
        @AuraEnabled public String remarksHistory { get; set; }
    }

    /**
     * @description Retrieves Applicant, Opportunity, Loan Asset
     * and Tele PD details. Checks eligibility for Applicant,
     * Co-Applicant, Guarantor and Authorised Signatory.
     * Determines Credit UW access using User Branch Mapping
     * and permits editing only for the assigned C1 user
     * before Tele PD submission.
     * @param applicantId Id of the Applicant record.
     * @return ScreenData containing form data and access flags.
     */
    @AuraEnabled
    public static ScreenData getScreenData(Id applicantId) {

        ScreenData result = new ScreenData();
        result.isEligible = false;
        result.isCreditUser = false;
        result.canEdit = false;
        result.isCompleted = false;
        result.autoValues = new Map<String, String>();
        result.formValues = new Map<String, String>();

        if (applicantId == null) {
            result.message = 'Applicant record not found.';
            return result;
        }

        List<Applicant__c> applicants = [
            SELECT Id, Name, RecordTypeId,
                   Applicant_Type__c,
                   Entity_Type__c,
                   Marital_Status__c,
                   Constitution__c,
                   Mobile_Number__c,
                   Representative_Mobile_Number__c,
                   Loan__c,
                   Loan__r.Name,
                   Loan__r.Application_Id__c,
                   Loan__r.Vertical__c,
                   Loan__r.Tenure__c,
                   Loan__r.Contract_Type__c,
                   Loan__r.Sanctioned_Loan_Amount__c,
                   Loan__r.Loan_Asset__r.Name,
                   Loan__r.Loan_Asset__r.Asset_Usage__c,
                   Loan__r.Branch__c,
                   Loan__r.Credit_Approver__c,
                   Tele_PD_PD_Type_c__c,
                   Tele_PD_Done_With__c,
                   Tele_PD_Current_Residence__c,
                   Tele_PD_Stablity_In_case_of_Rented__c,
                   Tele_PD_Permanent_Address_Details__c,
                   Customer_Segment_as_per_Tele_PD__c,
                   Tele_PD_Family_Background__c,
                   Tele_PD_Other_Income_Sources__c,
                   Tele_PD_Observation_Status__c,
                   Tele_PD_Overall_Final_Remarks__c,
                   Tele_PD_Additional_Remarks_1__c,
                   Tele_PD_Additional_Remarks_2__c,
                   Tele_PD_Remarks_History__c,
                   Tele_PD_Completed__c
            FROM Applicant__c
            WHERE Id = :applicantId
            LIMIT 1
        ];

        if (applicants.isEmpty()) {
            result.message = 'Applicant record not found.';
            return result;
        }

        Applicant__c applicant = applicants[0];

        if (applicant.Loan__c == null) {
            result.message = 'Loan Application not found.';
            return result;
        }

        Id loanId = applicant.Loan__c;

        Set<String> eligibleTypes = new Set<String>{
            'Applicant', 'Co-Applicant', 'Guarantor'
        };

        Boolean isEligible = eligibleTypes.contains(
            applicant.Applicant_Type__c
        );

        if (!isEligible) {
            List<Party_Relationship__c> signatories = [
                SELECT Id
                FROM Party_Relationship__c
                WHERE Related_Party__c = :applicantId
                AND Applicant__r.Loan__c = :loanId
                AND Type__c = :GlobalConstants.AUTHORISED_SIGNATORY
                AND Is_Active__c = true
                LIMIT 1
            ];

            isEligible = !signatories.isEmpty();
        }

        result.isEligible = isEligible;

        if (!isEligible) {
            result.message =
                'Tele PD is only applicable for Applicant, Co-Applicant, Guarantor or Authorised Signatory.';
            return result;
        }

        result.loanId = loanId;
        result.recordTypeId = applicant.RecordTypeId;
        result.applicantName = applicant.Name;
        result.dialerApplicationId =
            applicant.Loan__r.Application_Id__c;

        Boolean useApplicantMobile =
            applicant.Entity_Type__c ==
                GlobalConstants.ENTITY_TYPE_INDIVIDUAL ||
            (
                applicant.Entity_Type__c ==
                    GlobalConstants.NON_INDIVIDUAL &&
                applicant.Constitution__c ==
                    GlobalConstants.SOLE_PROPRIETOR
            );

        result.mobileNumber = useApplicantMobile
            ? applicant.Mobile_Number__c
            : applicant.Representative_Mobile_Number__c;

        result.isCompleted = applicant.Tele_PD_Completed__c == true;
        result.remarksHistory = applicant.Tele_PD_Remarks_History__c;

        Loan_Asset__c loanAsset = applicant.Loan__r.Loan_Asset__r;

        result.autoValues.put(
            'Vertical',
            toText(applicant.Loan__r.Vertical__c)
        );
        result.autoValues.put(
            'Appl ID',
            toText(applicant.Loan__r.Name)
        );
        result.autoValues.put(
            'Name',
            toText(applicant.Name)
        );
        result.autoValues.put(
            'Marital Status',
            toText(applicant.Marital_Status__c)
        );
        result.autoValues.put(
            'Entity Type',
            toText(applicant.Entity_Type__c)
        );
        result.autoValues.put(
            'Asset',
            toText(loanAsset?.Name)
        );
        result.autoValues.put(
            'Asset Type',
            toText(loanAsset?.Asset_Usage__c)
        );
        result.autoValues.put(
            'Loan Amount',
            toText(applicant.Loan__r.Sanctioned_Loan_Amount__c)
        );
        result.autoValues.put(
            'Tenor',
            toText(applicant.Loan__r.Tenure__c)
        );
        result.autoValues.put(
            'Loan Type',
            toText(applicant.Loan__r.Contract_Type__c)
        );

        for (String fieldName : QUESTION_FIELDS) {
            result.formValues.put(
                fieldName,
                toText(applicant.get(fieldName))
            );
        }

        Id currentUserId = UserInfo.getUserId();
        Id branchId = applicant.Loan__r.Branch__c;

        if (branchId != null) {
            List<User_Branch_Mapping__c> mappings = [
                SELECT Id, Role__c
                FROM User_Branch_Mapping__c
                WHERE User__c = :currentUserId
                AND Branch__c = :branchId
                AND Type__c = :GlobalConstants.CREDIT_MANAGER
                AND Is_Active__c = true
                AND User__r.IsActive = true
                WITH SYSTEM_MODE
                LIMIT 1
            ];

            if (!mappings.isEmpty()) {
                String role = mappings[0].Role__c;

                Set<String> creditRoles = new Set<String>{
                    'C1', 'C2', 'C3', 'C4', 'C5', 'C6'
                };

                result.isCreditUser = creditRoles.contains(role);

                result.canEdit =
                    role == 'C1' &&
                    applicant.Loan__r.Credit_Approver__c ==
                        currentUserId &&
                    !result.isCompleted;
            }
        }

        if (!result.isCreditUser) {
            result.message =
                'Tele PD is available only for Credit Underwriters.';
        }

        return result;
    }

    /**
     * @description Converts a nullable value to its String
     * representation, returning an empty String for null.
     * @param value Value to convert.
     * @return String representation of the supplied value.
     */
    private static String toText(Object value) {
        return value == null ? '' : String.valueOf(value);
    }

    /**
     * @description Saves Tele PD questionnaire values on
     * Applicant. Marks Tele PD as completed when submitted
     * and prevents further changes to completed questionnaires.
     * @param applicantId Id of the Applicant record.
     * @param formValues Map of questionnaire field API names
     * and their values.
     * @param markComplete True to submit and lock the form,
     * false to save as draft.
     */
    @AuraEnabled
    public static void saveForm(
        Id applicantId,
        Map<String, String> formValues,
        Boolean markComplete
    ) {
        if (applicantId == null) {
            throw new AuraHandledException(
                'Applicant is required.'
            );
        }

        Applicant__c existing = [
            SELECT Id, Tele_PD_Completed__c
            FROM Applicant__c
            WHERE Id = :applicantId
            LIMIT 1
            FOR UPDATE
        ];

        if (existing.Tele_PD_Completed__c == true) {
            throw new AuraHandledException(
                'Tele PD has already been submitted.'
            );
        }

        Applicant__c recordToUpdate =
            new Applicant__c(Id = applicantId);

        if (formValues != null) {
            for (String fieldName : QUESTION_FIELDS) {
                if (!formValues.containsKey(fieldName)) {
                    continue;
                }

                String value = formValues.get(fieldName);

                recordToUpdate.put(
                    fieldName,
                    String.isBlank(value) ? null : value
                );
            }
        }

        if (markComplete == true) {
            recordToUpdate.Tele_PD_Completed__c = true;
        }

        update as system recordToUpdate;
    }

    /**
     * @description Appends a new Tele PD remark to Applicant
     * remarks history with employee name, SAP code and timestamp.
     * Existing remarks remain preserved after each addition.
     * @param applicantId Id of the Applicant record.
     * @param remark New remark entered by the Credit UW.
     * @return Updated remarks history containing the new entry.
     */
    @AuraEnabled
    public static String addRemark(
        Id applicantId,
        String remark
    ) {
        if (applicantId == null || String.isBlank(remark)) {
            throw new AuraHandledException(
                'Please enter a remark.'
            );
        }

        Applicant__c applicant = [
            SELECT Id, Tele_PD_Remarks_History__c
            FROM Applicant__c
            WHERE Id = :applicantId
            LIMIT 1
            FOR UPDATE
        ];

        User currentUser = [
            SELECT Name, SAP_ID__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        String timestamp =
            System.now().format('dd/MM/yyyy HH:mm:ss') +
            ' (' + UserInfo.getTimeZone().getID() + ')';

        String entry =
            timestamp +
            '\nEmployee: ' + currentUser.Name +
            '\nSAP Code: ' + toText(currentUser.SAP_ID__c) +
            '\nRemark: ' + remark.trim();

        String previous = applicant.Tele_PD_Remarks_History__c;

        String updatedHistory = String.isBlank(previous)
            ? entry
            : previous + '\n\n' + entry;

        if (updatedHistory.length() > 32768) {
            throw new AuraHandledException(
                'Tele PD remarks history has reached its maximum length.'
            );
        }

        Applicant__c remarkToUpdate = new Applicant__c(
            Id = applicantId,
            Tele_PD_Remarks_History__c = updatedHistory
        );

        update as system remarkToUpdate;

        return updatedHistory;
    }
}