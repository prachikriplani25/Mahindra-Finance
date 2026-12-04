public with sharing class ColendingSummaryController {

    @AuraEnabled(cacheable=true)
    public static ColendingSummaryResponse getColendingSummary(Id loanApplicationRecordId) {
        ColendingSummaryResponse response = new ColendingSummaryResponse();
        response.detailRows = new List<RecordsWrapper>();
        response.applicantSummaries = new List<ApplicantSummaryWrapper>();

        if (String.isBlank(loanApplicationRecordId)) {
            return response;
        }

        try {
            // 1. Fetch Application-Level Co-Lending Detail (latest record)
            List<Co_Lending_Detail__c> detailList = [
                SELECT Id,
                       Co_Lending_Flag__c,
                       toLabel(Co_Lending_Partner__c),
                       Discount__c,
                       Outlet__c,
                       Supplier_ID__c,
                       Dealer_Funding_Flag__c,
                       Re_Enter_Account_Number__c,
                       toLabel(Loan_Purpose__c),
                       toLabel(Allow_Promotional_Calls__c),
                       MICR__c,
                       Bank_Branch__c,
                       Sol_ID__c,
                       toLabel(Co_Lender_Status__c),
                       Co_Lending_Approved_Amount__c,
                       Co_Lending_Approved_Tenure__c,
                       toLabel(Repayment_Frequency__c),
                       toLabel(Repayment_Type__c)
                FROM Co_Lending_Detail__c
                WHERE Loan_Application__c = :loanApplicationRecordId
                WITH SYSTEM_MODE
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            if (!detailList.isEmpty()) {
                Co_Lending_Detail__c detail = detailList[0];

                // Top header summary values
                response.coLendingFlag = formatValue(detail.Co_Lending_Flag__c);
                response.coLendingPartner = formatValue(detail.Co_Lending_Partner__c);
                response.coLenderStatus = formatValue(detail.Co_Lender_Status__c);

                // Detail section rows
                response.detailRows.add(prepareRecordInfo('Co-Lending Flag', formatValue(detail.Co_Lending_Flag__c)));
                response.detailRows.add(prepareRecordInfo('Co-Lending Partner', formatValue(detail.Co_Lending_Partner__c)));
                response.detailRows.add(prepareRecordInfo('Discount', formatValue(detail.Discount__c)));
                response.detailRows.add(prepareRecordInfo('Outlet', formatValue(detail.Outlet__c)));
                response.detailRows.add(prepareRecordInfo('Supplier ID', formatValue(detail.Supplier_ID__c)));
                response.detailRows.add(prepareRecordInfo('Dealer Funding Flag', formatValue(detail.Dealer_Funding_Flag__c)));
                response.detailRows.add(prepareRecordInfo('Re-Enter Account Number', formatValue(detail.Re_Enter_Account_Number__c)));
                response.detailRows.add(prepareRecordInfo('Loan Purpose', formatValue(detail.Loan_Purpose__c)));
                response.detailRows.add(prepareRecordInfo('Allow Promotional Calls', formatValue(detail.Allow_Promotional_Calls__c)));
                response.detailRows.add(prepareRecordInfo('MICR', formatValue(detail.MICR__c)));
                response.detailRows.add(prepareRecordInfo('Bank Branch', formatValue(detail.Bank_Branch__c)));
                response.detailRows.add(prepareRecordInfo('Sol ID', formatValue(detail.Sol_ID__c)));
                response.detailRows.add(prepareRecordInfo('Co-Lender Status', formatValue(detail.Co_Lender_Status__c)));
                response.detailRows.add(prepareRecordInfo('Co-Lending Approved Amount', formatValue(detail.Co_Lending_Approved_Amount__c)));
                response.detailRows.add(prepareRecordInfo('Co-Lending Approved Tenure', formatValue(detail.Co_Lending_Approved_Tenure__c)));
                response.detailRows.add(prepareRecordInfo('Repayment Frequency', formatValue(detail.Repayment_Frequency__c)));
                response.detailRows.add(prepareRecordInfo('Repayment Type', formatValue(detail.Repayment_Type__c)));
            }

            // 2. Fetch Applicant-Level Co-Lending Applicant records
            List<Applicant__c> applicantList = ApplicantService.getApplicants(loanApplicationRecordId);
            if (applicantList != null && !applicantList.isEmpty()) {
                Set<Id> applicantIds = new Set<Id>();
                for (Applicant__c app : applicantList) {
                    applicantIds.add(app.Id);
                }

                Map<Id, Co_Lending_Applicant__c> colendingAppMap = new Map<Id, Co_Lending_Applicant__c>();
                for (Co_Lending_Applicant__c clApp : [
                    SELECT Id,
                           Applicant__c,
                           toLabel(If_Others__c),
                           Membership_No__c,
                           Is_Official_Email_Available__c,
                           Official_Email__c,
                           toLabel(Source_of_Income__c),
                           GST_Input_Credit_Required__c,
                           Name_as_per_ID__c
                    FROM Co_Lending_Applicant__c
                    WHERE Applicant__c IN :applicantIds
                    WITH SYSTEM_MODE
                    ORDER BY CreatedDate DESC
                ]) {
                    // Retain latest record per Applicant
                    if (!colendingAppMap.containsKey(clApp.Applicant__c)) {
                        colendingAppMap.put(clApp.Applicant__c, clApp);
                    }
                }

                for (Applicant__c tempApplicant : applicantList) {
                    Co_Lending_Applicant__c clApp = colendingAppMap.get(tempApplicant.Id);
                    List<RecordsWrapper> rows = new List<RecordsWrapper>();

                    rows.add(prepareRecordInfo('Applicant Type', formatValue(tempApplicant.Applicant_Type__c)));
                    rows.add(prepareRecordInfo('If Others', clApp != null ? formatValue(clApp.If_Others__c) : ''));
                    rows.add(prepareRecordInfo('Membership No', clApp != null ? formatValue(clApp.Membership_No__c) : ''));
                    rows.add(prepareRecordInfo('Is Official Email Available', clApp != null ? formatValue(clApp.Is_Official_Email_Available__c) : ''));
                    rows.add(prepareRecordInfo('Official Email', clApp != null ? formatValue(clApp.Official_Email__c) : ''));
                    rows.add(prepareRecordInfo('Source of Income', clApp != null ? formatValue(clApp.Source_of_Income__c) : ''));
                    rows.add(prepareRecordInfo('GST Input Credit Required', clApp != null ? formatValue(clApp.GST_Input_Credit_Required__c) : ''));
                    rows.add(prepareRecordInfo('Name as per ID', clApp != null ? formatValue(clApp.Name_as_per_ID__c) : ''));

                    ApplicantSummaryWrapper wrapper = new ApplicantSummaryWrapper();
                    wrapper.applicantId = tempApplicant.Id;
                    wrapper.applicantName = tempApplicant.Name;
                    wrapper.applicantType = tempApplicant.Applicant_Type__c;
                    wrapper.rows = rows;
                    response.applicantSummaries.add(wrapper);
                }
            }
        } catch (Exception ex) {
            System.debug('ColendingSummaryController Exception: ' + ex.getMessage() + ' at line ' + ex.getLineNumber());
            throw new AuraHandledException(ex.getMessage());
        }

        return response;
    }

    private static RecordsWrapper prepareRecordInfo(String label, String value) {
        RecordsWrapper rec = new RecordsWrapper();
        rec.label = label;
        rec.value = value;
        return rec;
    }

    private static String formatValue(Object val) {
        return val == null ? '' : String.valueOf(val);
    }

    public class ColendingSummaryResponse {
        @AuraEnabled public String coLendingFlag;
        @AuraEnabled public String coLendingPartner;
        @AuraEnabled public String coLenderStatus;
        @AuraEnabled public List<RecordsWrapper> detailRows;
        @AuraEnabled public List<ApplicantSummaryWrapper> applicantSummaries;
    }

    public class ApplicantSummaryWrapper {
        @AuraEnabled public Id applicantId;
        @AuraEnabled public String applicantName;
        @AuraEnabled public String applicantType;
        @AuraEnabled public List<RecordsWrapper> rows;
    }

    public class RecordsWrapper {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
    }
}