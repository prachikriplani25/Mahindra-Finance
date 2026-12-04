/**
** @author         
** @date          17/12/2024
** @description   This class is used to get contract details for the applicant.
** Test class : DynamicReportOrganizerControllerTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
**                     17/12/2024                       Initial Version
**
*/
public without sharing class CustomerService {
  
     
    /**
    * @description    This class is used to get contract details for the applicant
    * @param applicantId 
    **/
 public static ECCResult getCustomerContracts(String applicantId) {
    List<Applicant__c> applicantList = ApplicantService.getApplicants(new Set<Id> {applicantId});
    if (!applicantList.isEmpty()) {
        Applicant__c applicant = applicantList[0];
        Set<String> clusterIds = new Set<String>();
        if (String.isNotBlank(applicant.CIF_Number__c)) {
            clusterIds.add(applicant.CIF_Number__c);
        }
        if (applicant.Posidex_Output__c == GlobalConstants.PROBABLE_MATCH &&
            applicant.Loan__r.Contract_Type__c != GlobalConstants.CONTRACT_TYPE_INTERNAL_BT_REFINANCE) {
            for (Dedupe_Match_Result__c match : [SELECT CIF_Cluster_ID__c FROM Dedupe_Match_Result__c
                                               WHERE Applicant__c = :applicant.Id
                                               AND Is_Selected__c = true AND Is_Active__c = true
                                               WITH SYSTEM_MODE]) {
                if (String.isNotBlank(match.CIF_Cluster_ID__c)) {
                    clusterIds.add(match.CIF_Cluster_ID__c);
                }
            }
        }
        Object result = null;//Object result = MFOrgCacheController.getContractDetails(applicant.CIF_Number__c);

        if (result == null) {
            IntegrationUtility.ResponseWrapper eccResult = ECCIntegrationAPIHandler.searchCustomerWithHpaOrClusterId(
               String.join(new List<String>(clusterIds), ','), applicant.Loan__c, 'CLUSTER'
            );
            if(eccResult != null && String.isNotBlank(applicant.CIF_Number__c) &&
               (eccResult.statusCode == 200 || eccResult.statusCode == 201)){
                 MFOrgCacheController.addContractDetails(applicant.CIF_Number__c, eccResult);
            }
            result = eccResult; // Assign ResponseWrapper to result
        }


        if (result instanceof IntegrationUtility.ResponseWrapper) {
            IntegrationUtility.ResponseWrapper wrapper = (IntegrationUtility.ResponseWrapper) result;

           
            if (wrapper.response != null) {
                String responseJson = wrapper.response;
                System.debug(LoggingLevel.INFO,'Response JSON: ' + responseJson);
                ECCResult eccResult = (ECCResult) JSON.deserialize(responseJson, ECCResult.class);// Parse result to ECCResult Wrapper
                ECCIntegrationAPIHandler.performDML();
                return eccResult;
            } else {
                //throw new CustomException('Response field is null');
            }
        } else {
           //throw new CustomException('Unexpected result type: ' + result.getClass());
        }
    }
    return null;
}

    /**
* @description :  ECCResult  Wrapper Class
*/
    public class ECCResult {
        public List<CustomerContract> data { get; set; }
    }
  /**
* @description :  CustomerContract  Wrapper Class
*/  
    public class CustomerContract {
        public String CLUSTER_ID { get; set; }
        public String HPA_NO { get; set; }
        public String HPA_DATE { get; set; }
        public String SRC_SYSTEM_NAME { get; set; }
        public String CHILD_CONTRACT { get; set; } // Include any additional fields here
    }
}