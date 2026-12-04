/**
** @author        Abdul Hussain
** @date          08/11/2023
** @description   This class is used as controller for deferralDocumentsRelatedList LWC component
** Test class : DeferralDocumentsRelatedListContrTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      08/11/2023      UDBTEY-3940      Initial Version
**
*/
public with sharing class DeferralDocumentsRelatedListController {
    
    /**
    * @description To get the deferral document checklist records and other data
    * @param applicationId
    * @return String - serailized map of data
    */
    @AuraEnabled
    public static String getDocumentChecklistRecords(Id applicationId){
        try {
            Map<String, Object> resultMap = new Map<String,Object>();
            String fieldSetName = GlobalConstants.DEFERRAL_DOCUMENT_CHECKLIST_FIELDSET_NAME;
            List<Document_Checklist__c> documentChecklistRecords = new List<Document_Checklist__c>();
            // To get document checlist records using fieldset
            String query = 'SELECT ';
            Schema.SObjectType documentChecklistSobjectType = ((SObject)Type.forName('Document_Checklist__c').newInstance()).getSObjectType();
            List<Schema.FieldSetMember>  fieldSetMemberList = documentChecklistSobjectType.getDescribe()
                                                                 .FieldSets.getMap().get(fieldSetName)
                                                                 .getFields();
            resultMap.put('fieldList',fieldSetMemberList);
            for(Schema.FieldSetMember field : fieldSetMemberList) {
                query += field.getFieldPath() +',';
            }
            // this field is required to provide edit access to current approval related deferral documents
            query +='Approval__c,Applicant__r.Name';
            query = query.removeEnd(',');
            query+=' FROM Document_Checklist__c WHERE Loan__c=:applicationId AND Deferred__c = TRUE WITH SYSTEM_MODE';
            documentChecklistRecords = Database.query(String.escapeSingleQuotes(query));
            resultMap.put('records',documentChecklistRecords);
            
            List<Opportunity> loanApplicationRecords  = [SELECT Id,
                                                                Credit_Approver__c, Requested_Loan_Amount__c ,
                                                                Stagename, Credit_Approver__r.User_Level__c ,
                                                                OwnerId, Group_Exposure__c, Sector__c,Branch__c, Is_Final_Approval__c, 
                                                                Branch__r.Branch_State__c
                                                                From Opportunity where Id =: applicationId
                                                                WITH SYSTEM_MODE
                                                        ];
            // to get the current apptoval id and can be editable by current logged in user
            if(loanApplicationRecords!=null && !loanApplicationRecords.isEmpty()){
                resultMap = getCurrentApprovalId(loanApplicationRecords[0],resultMap);
            }
            return JSON.serialize(resultMap);
        } catch (Exception e) {throw new AuraHandledException(e.getMessage());}
    }

    /**
    * @description To get the current aprroval id and enabling edit
    * @param applicantionRecord
    * @param resultMap
    * @return Map<String, Object>
    */
    private static Map<String, Object> getCurrentApprovalId(Opportunity applicantionRecord,
                                          Map<String, Object> resultMap){

     Approval__c approvalRecord;
     List<Approval__c> approvalRecords = [SELECT Id,Approving_Authority_Level__c 
                                            FROM Approval__c
                                            WHERE Approval_Status__c NOT IN :GlobalConstants.APPROVAL_OPEN_STATUS
                                            AND Type__c IN :GlobalConstants.APPROVAL_TYPES
                                            AND Loan__c =:applicantionRecord.Id
                                            WITH SYSTEM_MODE
                                            ORDER BY CreatedDate DESC
                                            LIMIT 1
                                            ];
    if(approvalRecords!=null && !approvalRecords.isEmpty()){
        approvalRecord = approvalRecords[0];
    }
    Boolean enableEdit = false;
    Id approvalId;
    if(approvalRecord!=null){
        approvalId = approvalRecord.Id;
        Boolean isApprovingAuthority = isCurrentUserApprovingAuthority(applicantionRecord,
                                                                        approvalRecord.Approving_Authority_Level__c);
        enableEdit = isApprovingAuthority;
    }   
    resultMap.put('currentApprovalId',approvalId);
    resultMap.put('enableEdit',enableEdit);
    return resultMap;
    }

    /**
    * @description To check if current logged in user, approving authority and approver are same
    * @param applicantionRecord
    * @param userLevel
    * @return Boolean
    */
    private static Boolean isCurrentUserApprovingAuthority(Opportunity applicantionRecord,
                                                           String userLevel
                                                            ){
        Boolean result = false;
        // Id userId;
        String recordTypeName = GlobalConstants.SALES_UNDERWRITING;                                                           
        List<Approval_Matrix__c> approvalMatrixList = [Select User__c 
                                                        from Approval_Matrix__c 
                                                        where Product__c =:GlobalConstants.PASS_VEHICLE and RecordType.Name =:recordTypeName 
                                                        and Approving_Authority_Level__c= :userLevel 
                                                        and User__c =:applicantionRecord.Credit_Approver__c
                                                        WITH SYSTEM_MODE
                                                        ];
        if(approvalMatrixList!=null && !approvalMatrixList.isEmpty() && 
                 UserInfo.getUserId() == applicantionRecord.Credit_Approver__c){
            result = true;
        } 
        //to check if current logged in user, approving authority and approver are same
        // if(userId != null && applicantionRecord.Credit_Approver__c == userId && 
        //         UserInfo.getUserId() == applicantionRecord.Credit_Approver__c){
        //     result = true;
        // }
        return result;
    }
}