/**
* @author Salesforce.com Foundation
* @date 23/07/2023
* @testclass LoanApprovalControllerTest
* @description Controller class for LoanApplicationAapproval visualforce component which is used in the approval template to send approval email 
**/
public without sharing class LoanApprovalController {
    
    /** @description Get opportunity id passed in from email template*/
    public static Id loanId { get; set; }
    /** @description opportunityLink*/
    public static String opportunityLink {get; set;}
    /** @description strApplicantName*/
    public static String strApplicantName {get; set;}
    /** @description strAssetName*/
    public static String strAssetName {get; set;}
    /** @description strComments*/
    public static String strComments {get; set;}
    /** @description strValue*/
    public static String strValue {get; set;}
    
    /**
* @description Return a list of contacts for the associated account
* @return List<Approval__c> 
*/
    public static List<Approval__c> getApprovals(){
        opportunityLink = URL.getSalesforceBaseUrl().toExternalForm() + '/'+ loanId;
        strApplicantName = getApplicantName();
        strAssetName = getAssetName();
        strComments = getApprovalHistoryComment();
        strValue = getLogo();
        return [Select Id, Loan__r.Application_Id__c ,Loan__r.Credit_Approver__r.Name,Loan__r.Credit_Approver__r.SAP_ID__c,Loan__r.MMFSL_Executive_Name__c,Loan__r.BE_Code__c,Loan__r.Branch__r.Name,Loan__r.Branch__r.Branch_Code__c, toLabel(Loan__r.Contract_Type__c),Loan__r.Requested_Loan_Amount__c,Approval_Status__c, Requested_Tenure__c, Requested_LTV__c, Requested_Annual_Interest_Rate__c, Requested_Processing_Charges__c, Offered_Tenure__c, Offered_LTV__c, Offered_Annual_Interest_Rate__c, Offered_Processing_Charges__c,
                Credit_Underwriting__c, Requested_Sanctioned_Loan_Amount__c, Offered_Sanctioned_Loan_Amount__c, Requested_Documentation_Charges__c, Offered_Documentation_Charges__c, Requested_Stamp_Duty_fees__c, Offered_Stamp_Duty_fees__c,
                Approved_Tenure__c, Approved_LTV__c, Approved_Annual_Interest_Rate__c, Approved_Processing_Charges__c, Approved_Sanctioned_Loan_Amount__c, Approved_Documentation_Charges__c, Approved_Stamp_Duty_fees__c, Referred_To__r.Name
                from Approval__c WHERE Loan__c = :loanId WITH SYSTEM_MODE order by CreatedDate desc Limit 1 ];
    }
    
    /**
* @description Returns the Primary Applicant
* @return String
*/
    public static String getApplicantName(){
        opportunityLink = URL.getSalesforceBaseUrl().toExternalForm() + '/'+ loanId;
        
        
        List<Applicant__c> lstApplicant = [Select Id,First_Name__c,Middle_Name__c,Last_Name__c,Applicant_Full_Name__c   from Applicant__c where Applicant_Type__c =: GlobalConstants.APPLICANT and Loan__c = :loanId WITH SYSTEM_MODE order by CreatedDate desc Limit 1 ];
        if(!lstApplicant.isEmpty()){
            if(!String.isblank(lstApplicant[0].Applicant_Full_Name__c)){
                strApplicantName = lstApplicant[0].Applicant_Full_Name__c;
            }
        }
        return strApplicantName;
    }
    
    /**
* @description Returns the Asset Name
* @return String
*/
    public static String getAssetName(){
        opportunityLink = URL.getSalesforceBaseUrl().toExternalForm() + '/'+ loanId;
        
        List<Loan_Asset__c> lstAsset = [Select Id,Name from Loan_Asset__c where Loan__c = :loanId WITH SYSTEM_MODE order by CreatedDate desc Limit 1 ];
        if(!lstAsset.isEmpty()){
            if(!String.isblank(lstAsset[0].Name)){
                strAssetName = lstAsset[0].Name;
            }
            
        }
        return strAssetName;
    }
    
    /**
* @description Returns the Logo URL
* @return String
*/
    public static String getLogo(){
        opportunityLink = URL.getSalesforceBaseUrl().toExternalForm() + '/'+ loanId;
        List<Document> imageList = [SELECT Id, Name, Body, ContentType FROM Document WHERE Name = 'Mahindra Finance' WITH SYSTEM_MODE LIMIT 1  ];
        String docUrl  = URL.getSalesforceBaseUrl().toExternalForm() ;
        Id OrgId = UserInfo.getOrganizationId();
        strValue = docUrl + '/servlet/servlet.ImageServer?id='+imageList[0].Id+'&oid='+OrgId;
        return strValue;
    }
    
    
    
    /**
* @description Return approver last comment in approval history 
* @return String 
*/
    public static String getApprovalHistoryComment(){
        opportunityLink = URL.getSalesforceBaseUrl().toExternalForm() + '/'+ loanId;
        List<Loan_Approval_Comments__c> lstLoanApprovalComments = [Select Id,Comments__c from Loan_Approval_Comments__c where Loan__c = :loanId WITH SYSTEM_MODE order by LastModifiedDate desc Limit 1 ];
        if(!lstLoanApprovalComments.isEmpty()){
            if(!String.isblank(lstLoanApprovalComments[0].Comments__c)){
                strComments = lstLoanApprovalComments[0].Comments__c;
            }
            
        }
        return strComments;
    }
}