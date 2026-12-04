/**
** @author        Ashutosh Rao
** @date          02/12/2026
** @description   This is a controller class for Tele PD Report VF Page
** Modification Log:
** Test class :
** --------------------------------------------------------------------------------------------
** Developer               Date          Description
** --------------------------------------------------------------------------------------------
** Ashutosh Rao          02/12/2026      Initial Version
**
*/
public with sharing class TelePDReportController {

    private String applicationId;

    /**
     * @description Loan Application displayed in the report header.
     */
    public Opportunity loanApplication { get; private set; }

    /**
     * @description Non-reference applicants displayed in the report.
     */
    public List<Applicant__c> applicants { get; private set; }

    /**
     * @description Formatted branch address displayed in the report footer.
     */
    public String branchAddress { get; private set; }

    /**
     * @description Initializes the report using the Loan Application ID URL parameter.
     */
    public TelePDReportController() {
        applicationId = ApexPages.currentPage().getParameters().get('id');
        applicants = new List<Applicant__c>();
        branchAddress = '';
        loadReportData();
    }

    private void loadReportData() {
        if (String.isBlank(applicationId)) {
            return;
        }

        List<Opportunity> loanApplications = [
            SELECT Id,
                   Application_Id__c,
                   Application_Number__c,
                   Branch__r.Branch_Flat__c,
                   Branch__r.Branch_Address_Line_2__c,
                   Branch__r.Branch_Address_Line_3__c,
                   Branch__r.Branch_City__c,
                   Branch__r.Branch_Pincode__c
            FROM Opportunity
            WHERE Id = :applicationId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        if (loanApplications.isEmpty()) {
            return;
        }

        loanApplication = loanApplications[0];
        setBranchAddress();

        applicants = [
            SELECT Id,
                   Name,
                   Applicant_Type__c,
                   Customer_Segment_as_per_Tele_PD__c,
                   Tele_PD_Additional_Remarks_1__c,
                   Tele_PD_Additional_Remarks_2__c,
                   Tele_PD_Completed__c,
                   Tele_PD_Current_Residence__c,
                   Tele_PD_Done_With__c,
                   Tele_PD_Family_Background__c,
                   Tele_PD_Observation_Status__c,
                   Tele_PD_Other_Income_Sources__c,
                   Tele_PD_Overall_Final_Remarks__c,
                   Tele_PD_PD_Type_c__c,
                   Tele_PD_Permanent_Address_Details__c,
                   Tele_PD_Remarks_History__c,
                   Tele_PD_Stablity_In_case_of_Rented__c
            FROM Applicant__c
            WHERE Loan__c = :applicationId
              AND Applicant_Type__c != :GlobalConstants.REFERENCE
            WITH SYSTEM_MODE
            ORDER BY Applicant_Type__c
        ];
    }

    private void setBranchAddress() {
        if (loanApplication.Branch__r == null) {
            return;
        }

        branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Flat__c)
            ? loanApplication.Branch__r.Branch_Flat__c
            : '';
        branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Address_Line_2__c)
            ? ', ' + loanApplication.Branch__r.Branch_Address_Line_2__c
            : '';
        branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Address_Line_3__c)
            ? ', ' + loanApplication.Branch__r.Branch_Address_Line_3__c
            : '';
        branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_City__c)
            ? ', ' + loanApplication.Branch__r.Branch_City__c
            : '';
        branchAddress += String.isNotBlank(loanApplication.Branch__r.Branch_Pincode__c)
            ? ' - ' + loanApplication.Branch__r.Branch_Pincode__c
            : '';
    }
}