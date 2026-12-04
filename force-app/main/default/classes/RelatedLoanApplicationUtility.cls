/**
** @author        Deepesh Bansal
** @date          07/01/2026
** @description   This class is used to make Query or DML for Multi Asset
** Modification Log:
** Test class     
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       07/01/2026         MT-14284      Initial Version
**
*/
public with sharing class RelatedLoanApplicationUtility {

    /**
    * @description This method is used to get the fields with proper analysis
    * @param fieldApiNames
    * @return List<String>
    **/
    public static List<String> getRelatedLoanApplicationFields(List<String> fieldApiNames) {
        if (fieldApiNames != null && !fieldApiNames.isEmpty()) {
            return new List<String>(new Set<String>(fieldApiNames)); // de-duplicate
        }
        Map<String, Schema.SObjectField> fieldMap =
        Schema.SObjectType.Related_Loan_Application__c.fields.getMap();
        List<String> allFields = new List<String>();
        for (Schema.SObjectField f : fieldMap.values()) {
            Schema.DescribeFieldResult dfr = f.getDescribe();
            if (dfr.isAccessible()) { // respects FLS for reads
                allFields.add(dfr.getName());
            }   
        }
        allFields.sort();
        if (allFields.isEmpty()) {
            allFields.add('Id'); // guardrail: ensure valid SOQL
        }
        return allFields;
    }

    /**
    * @description Helper to build a SELECT clause safely
    * @param fieldApiNames
    * @return String
    **/
    public static String toSelectClause(List<String> fieldApiNames) {
        List<String> fields = getRelatedLoanApplicationFields(fieldApiNames);
        // Guardrail: avoid empty field list which would break SOQL
        if (fields.isEmpty()) {
            // Fallback to Id if nothing accessible
            fields.add('Id');
        }
        return String.join(fields, ', ');
    }

    /**
    * @description Convenience query method: returns records with either provided fields or all fields
    * @param fieldApiNames
    * @param additionalWhereClause
    * @return List<Related_Loan_Application__c>
    **/
    public static List<Related_Loan_Application__c> queryRelatedLoanApplications(List<String> fieldApiNames, String additionalWhereClause) {
        String selectClause = toSelectClause(fieldApiNames);
        String baseSoql = 'SELECT ' + selectClause + ' FROM Related_Loan_Application__c';
        if (String.isNotBlank(additionalWhereClause)) {
            baseSoql += ' WHERE ' + additionalWhereClause;
        }
        system.debug(baseSoql);
        return Database.query(baseSoql, AccessLevel.SYSTEM_MODE);
    }

    //Utility To Update the Record 
    /**
    * @description To Update the Records
    * @param relatedLoanApplications
    **/
    public static void updateRelatedLoanApplications(List<Related_Loan_Application__c> relatedLoanApplications) {
        if (!relatedLoanApplications.isEmpty()) {
            UPDATE AS SYSTEM relatedLoanApplications;
        }
    }
}