/**
** @author        
** @date          07/07/2023
** @description   This class is used for Approval related methods
** Test class : 
**
*/
public Without Sharing class ApprovalService {
    
    /**====================================================================================
    Method Name: generateApprovalQuery
    Author Name: Bhavesh Sharma
    * @description  This method returns generated quary with all the fields of Approval object
    * @return String
    * ===========================================================================================
    */  
	public static String generateApprovalQuery(){
        List<String> fields = Utility.getFields(Approval__c.SobjectType);
        
        fields.add('Loan__r.FCU_Status__c');
        fields.add('Loan__r.FCU_Sampled_Status__c');
        fields.add('Loan__r.FCU_Sampler_Remarks__c');
        fields.add('Loan__r.FCU_Vendor_Remarks__c');
        fields.add('Loan__r.FCU_Manager_Remarks__c');
        fields.add('Loan__r.FCU_Action_Date_Time__c');
        fields.add('Loan__r.Application_Id__c');
        fields.add('Loan__r.Source_System__c');
        fields.add('Loan__r.PreDO_Approval_Sendback_Count__c');
        fields.add('Loan__r.Sanction_Approval_Sendback_Count__c');
        fields.add('Loan__r.Pre_Sanction_AI_Outcome__c');
        return 'SELECT '+ String.join(fields, ',');

    }
    
    /**====================================================================================
    Method Name: getDocCheckListRecordByStage
    Author Name: Bhavesh Sharma
    * @description  This method returns a list of Approval records
    * @param approvalId
    * @return List<Approval__c>
    * ===========================================================================================
    */  
    public static List<Approval__c> getApproval(Id approvalId){
        String queryTemplate = '{0}, Approver__r.SAP_ID__c, Approver__r.Name '+
                               'FROM Approval__c WHERE Id = :approvalId '+
                               'WITH SYSTEM_MODE';
        SYSTEM.debug(LoggingLevel.INFO,String.format(queryTemplate,new List<String>{generateApprovalQuery()} ));
        return Database.query(String.format(queryTemplate,
                                            new List<String>{generateApprovalQuery()}
                              ));
    }

      /**====================================================================================
    Method Name: getLoanApprovalComments
    Author Name: Abdul Hussain
    * @description  This method returns a list of Approval records
    * @param approvalId
    * @return List<Approval__c>
    * ===========================================================================================
    */  
    public static List<Loan_Approval_Comments__c> getLoanApprovalComments(Id approvalId){
        List<String> fields = Utility.getFields(Loan_Approval_Comments__c.SobjectType);
        String queryTemplate = 'SELECT {0}, From_User__r.SAP_Id__c, From_User__r.Name '+
                                'FROM Loan_Approval_Comments__c WHERE Approval__c=:approvalId '+
                                'WITH SYSTEM_MODE';
        return Database.query(String.format(queryTemplate,new List<String>{String.join(fields, ',')}));
    }
    /**====================================================================================
        Method Name: CheckPVOpportutyAndSantionAprovalRecord
        Author Name: Abdul Hussain
    * @description  This method returns whether the given loan application is PV and Sanction Approval Record exists
    * @param opportunityId
    * @return Boolean
    * ===========================================================================================
    */  
    public static Boolean CheckPVOpportutyAndSantionAprovalRecord(Id opportunityId){
        Boolean result = false;
        
        Opportunity loanAplicationRecord = [ SELECT RecordType.Name,RecordType.DeveloperName
                                FROM Opportunity WHERE Id=:opportunityId 
                                WITH SYSTEM_MODE];
        if(loanAplicationRecord!=null && loanAplicationRecord.RecordType.DeveloperName == GlobalConstants.LOAN_APPLICATION_RECORD_TYPE_API_NAME){
            result = true;
        }
        return result;
    } 
    
     /**====================================================================================
    Method Name: getApprovalByType
    Author Name: Abdul Hussain
    * @description  This method returns approval for the loan appplication of specific type
    * @param applicationId
    * @param approvalType
    * @return List<Approval__c> 
    * ===========================================================================================
    */  
	public static List<Approval__c> getApprovalByType(Id applicationId,String approvalType){
        String queryTemplate = '{0}, Approver__r.SAP_ID__c,  Approver__r.Name '+
                                'FROM Approval__c WHERE Loan__c = :applicationId AND Type__c=:approvalType '+
                                'WITH SYSTEM_MODE ORDER BY CreatedDate Desc';
         SYSTEM.debug(LoggingLevel.INFO,String.format(queryTemplate,new List<String>{generateApprovalQuery()} ));
         return Database.query(String.format(queryTemplate,
                                             new List<String>{generateApprovalQuery()}
                               ));
 
     }

    /**====================================================================================
    Method Name: checkOASApprovalIsAvailable
    Author Name: Kavithanbabu
    * @description  This method returns OAS Approval is availble or not
    * @param applicationId
    * @return Boolean
    * ===========================================================================================
    */  
	public static Boolean checkOASApprovalIsAvailable(Id applicationId){
        Boolean result = false;
        Boolean isApprovedByL1 = false;
        List<Opportunity> loanlst = [Select Id,Sector__c From Opportunity where Id =:applicationId];
        if(loanlst[0].Sector__c == globalConstants.BPL_SECTOR){
            result = true;
        }else{
        List<Deviations_Conditions__c> oasDeviations = [ SELECT Id,Loan__r.Sector__c FROM Deviations_Conditions__c where 
                                Loan__c =:applicationId and OAS_Approval_Id__c != NULL and Is_Active__c = TRUE
                                WITH SYSTEM_MODE];

        List<Approval__c> approvalData = ApprovalUtility.getApprovalData(applicationId);
        if(approvalData!=null && approvalData.size() > 0){
            Approval__c approvalRecord = approvalData[0];
            // Added condition for PL Journey to consider submitted status as ABM approval wont be there.
            Boolean isBplSubmitted = (approvalRecord.Loan__r.Sector__c == GlobalConstants.BPL_SECTOR
                                        && (approvalRecord.Approval_status__c == GlobalConstants.SUBMITTED
                                            || (approvalRecord.Approval_status__c == GlobalConstants.REFERRED_COMMENTS 
                                                && approvalRecord.Old_Approval_Status__c == GlobalConstants.SUBMITTED)));
            
            Boolean isL1Approved = (approvalRecord.Approval_status__c == GlobalConstants.APPROVED_SALES_L1
                || (approvalRecord.Approval_status__c == GlobalConstants.REFERRED_COMMENTS
                    && approvalRecord.Old_Approval_Status__c == GlobalConstants.APPROVED_SALES_L1));
            
            if ((isBplSubmitted || isL1Approved) && approvalRecord.Credit_Approving_Authority_Level__c != null) {
                isApprovedByL1 = true;
            }
        	}
        	if(oasDeviations!=null && oasDeviations.size() > 0 && isApprovedByL1){
            	result = true;
        	}
        }
        return result;    
     }
}