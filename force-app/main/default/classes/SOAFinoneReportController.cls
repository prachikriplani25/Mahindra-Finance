/**
** @author        Gutha Yashwanth
** @date          17/10/2024
** @description   This class is used to call RC Limit Update API
** Test class :   SOAFinoneReportControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Gutha Yashwanth      17/10/2024        MT-2823      Initial Version
**
*/
public without sharing class SOAFinoneReportController {
    
	private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
    * @description Calling SOA Report Finone API
    * @param inputVariables  opptyId
    * @return  ResponseWrapper
    */
    @AuraEnabled
    public static IntegrationUtility.ResponseWrapper callFinoneSOAAPI(String opptyId, String contractNumber) {
        SOAFinAPIRequestWrapper requestBody = new SOAFinAPIRequestWrapper();
        Map<String, Object> result;
        List<Object> responseData = new List<Object>();
     
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        if(String.isNotBlank(opptyId)){
            
            Opportunity loanApplication = [Select Id,Name,Application_Id__c,Application_Number__c,BE_Code__c,Branch__r.Branch_ID__c
                                           FROM Opportunity 
                                           WHERE Id =: opptyId WITH SYSTEM_MODE];
            
            utilityInstance = new IntegrationUtility(GlobalConstants.SOA_FINONE_API);
            
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid(); 
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(Reference_ID__c = uuId.getValue(),
                                                                                         Is_Latest__c = true,
                                                                                         Loan__c = opptyId);
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
                        
            UserDetailWrapper userDetail = new UserDetailWrapper();
            userDetail.userCode = App_Constants__mdt.getInstance('SOA_UserCode').Value__c;
            userDetail.branchId = GlobalConstants.SOA_REPORT_BRANCH;
                        
            HeaderWrapper head = new HeaderWrapper();
            head.tenantId = Integer.valueOf(App_Constants__mdt.getInstance('lms_tenantId').Value__c);
            head.userDetail = userDetail;
            
            requestBody.loanId = '';
            requestBody.loanAccountNumber = contractNumber;
            requestBody.requestHeader = head;
            
            
            utilityInstance.requestInstance.request = JSON.serialize(requestBody);
            
            IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();
            utilityInstance.save();
            return response;
        }else{
            return null;
        }   
    }
    /**
    * @description wrapper for details for Object
    */
    public class SOAFinAPIRequestWrapper{
        public String loanId;
        public String loanAccountNumber;
        public HeaderWrapper requestHeader;
    }
    public class HeaderWrapper{
        public Integer tenantId;
        public UserDetailWrapper userDetail;
    }
    public class UserDetailWrapper{
        public String userCode;
        public Integer branchId;
    }
}