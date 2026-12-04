public with sharing class PersonalDiscussionController {

    private static final String C1_LEVEL = 'C1';

    @AuraEnabled(cacheable=true)
    public static Boolean isC1User() {
        List<User_Branch__c> userBranch = [
            SELECT Id, Sales_User_Level__c
            FROM User_Branch__c
            WHERE User__c = :UserInfo.getUserId()
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        return !userBranch.isEmpty() && C1_LEVEL.equalsIgnoreCase(userBranch[0].Sales_User_Level__c);
    }

    @AuraEnabled(cacheable=false)
    public static List<ApplicantPDWrapper> getApplicantDiscussions(Id opportunityId) {
        if (opportunityId == null) return new List<ApplicantPDWrapper>();

        List<Applicant__c> applicants = [
            SELECT Id, Name
            FROM Applicant__c
            WHERE Loan__c = :opportunityId
            WITH SYSTEM_MODE
            ORDER BY CreatedDate ASC
        ];

        if (applicants.isEmpty()) return new List<ApplicantPDWrapper>();

        Set<Id> applicantIds = new Map<Id, Applicant__c>(applicants).keySet();

        Map<Id, Personal_Discussion__c> pdByApplicant = new Map<Id, Personal_Discussion__c>();
        for (Personal_Discussion__c pd : [
            SELECT Id, Name, Applicant__c,
                   Group_Company_Name__c, Designation__c, Grade_And_Employee_ID__c,
                   Employment_Type__c, Joining_Date__c, Previous_Org_Name_And_Designation__c,
                   Total_Work_Experience__c, Business_Name__c, Nature_of_Business__c,
                   Type_of_Business__c, Industry__c, Industry_Sub_Type__c,
                   Business_Start_Date__c, Business_Turnover__c, Current_Business_Address__c,
                   Business_Vintage__c, Highest_Qualification_Passing_Year__c,
                   Current_Residence__c, Staying_Since__c, Family_Members__c,
                   Earning_Members__c, Ownership_of_Permanent_Address__c,
                   Loan_Amount_And_Tenure__c, Address_Proof_Documents__c,
                   Observations_in_CIBIL_Banking__c, End_Use_of_Loan__c,
                   Notice_Period_Served__c, Payslip_Collected_from_Customer__c
            FROM Personal_Discussion__c
            WHERE Applicant__c IN :applicantIds
            WITH SYSTEM_MODE
        ]) {
            pdByApplicant.put(pd.Applicant__c, pd);
        }

        List<ApplicantPDWrapper> result = new List<ApplicantPDWrapper>();
        for (Applicant__c app : applicants) {
            ApplicantPDWrapper wrapper = new ApplicantPDWrapper();
            wrapper.applicantId = app.Id;
            wrapper.applicantName = app.Name;
            wrapper.pdRecord = pdByApplicant.containsKey(app.Id)
                ? pdByApplicant.get(app.Id)
                : null;
            result.add(wrapper);
        }

        return result;
    }

    @AuraEnabled
    public static Personal_Discussion__c savePersonalDiscussion(Personal_Discussion__c record) {
        if (record == null) throw new AuraHandledException('Record cannot be null.');
        upsert record;
        return [
            SELECT Id, Name, Applicant__c,
                   Group_Company_Name__c, Designation__c, Grade_And_Employee_ID__c,
                   Employment_Type__c, Joining_Date__c, Previous_Org_Name_And_Designation__c,
                   Total_Work_Experience__c, Business_Name__c, Nature_of_Business__c,
                   Type_of_Business__c, Industry__c, Industry_Sub_Type__c,
                   Business_Start_Date__c, Business_Turnover__c, Current_Business_Address__c,
                   Business_Vintage__c, Highest_Qualification_Passing_Year__c,
                   Current_Residence__c, Staying_Since__c, Family_Members__c,
                   Earning_Members__c, Ownership_of_Permanent_Address__c,
                   Loan_Amount_And_Tenure__c, Address_Proof_Documents__c,
                   Observations_in_CIBIL_Banking__c, End_Use_of_Loan__c,
                   Notice_Period_Served__c, Payslip_Collected_from_Customer__c
            FROM Personal_Discussion__c
            WHERE Id = :record.Id
            WITH SYSTEM_MODE
        ];
    }

    public class ApplicantPDWrapper {
        @AuraEnabled public Id applicantId;
        @AuraEnabled public String applicantName;
        @AuraEnabled public Personal_Discussion__c pdRecord;
    }
}