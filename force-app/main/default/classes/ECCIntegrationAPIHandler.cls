/**
** @author        Kavithanbabu
** @date          16/10/2024
** @description   This class is used to call Customer Search API
** Test class :   ECCIntegrationAPIHandlerTest
** --------------------------------------------------------------------------------------------
** Developer             Date            Story          Description
** --------------------------------------------------------------------------------------------
** Kavithanbabu        16/10/2024       MT-2797      Initial Version
**
*/
public without sharing class ECCIntegrationAPIHandler extends IntegrationHandler {
    
    private static boolean skipDML = false;
    private static IntegrationUtility utilityInstance;
    
    /**
* @description Calling ECC API
* @param hpaOrCluster  The HPA number or The Cluster ID
* @param opptyId    The Opportunity Id
* @param searchType  Pass either HPA or CLUSTER
* @return String
*/
    public static IntegrationUtility.ResponseWrapper searchCustomerWithHpaOrClusterId(String hpaOrCluster, String opptyId, string searchType) {
        CSRequestWrapper requestBody = new CSRequestWrapper();
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        IntegrationUtility.ResponseWrapper response;
        Map<String, Object> mapToBeReturned = New Map<String, Object>();
        try{
        
        if (String.isNotBlank(hpaOrCluster) && String.isNotBlank(opptyId)) {
            utilityInstance = new IntegrationUtility(GlobalConstants.CUSTOMER_SEARCH_API);
            
            // Unique Reference Id to be passed in the request
            Uuid uuId = new Uuid();
            Integration_Checklist__c integrationChecklist = new Integration_Checklist__c(
                Reference_ID__c = uuId.getValue(),
                Is_Latest__c = true,
                Loan__c = opptyId
            );
            
            utilityInstance.deferDML();
            utilityInstance.requestInstance.checklistRecord = integrationChecklist;
            utilityInstance.requestInstance.contentType = 'application/json';
            if(searchType == 'HPA'){
                requestBody.HPA_NO = hpaOrCluster;
            } else if(searchType == 'CLUSTER'){
                requestBody.CLUSTER_ID = hpaOrCluster.split(',');
                //requestBody.CLUSTER_ID.add('60000804186');
            }
            

            System.debug('Request :: '+JSON.serialize(requestBody));        
            utilityInstance.requestInstance.request = JSON.serialize(requestBody, true);
            
            response = utilityInstance.initiateCallout();
            System.debug('response :: '+JSON.serialize(response));
        }
        // Return an empty structure if no data found
        // mapToBeReturned.put('CustomerContract',JSON.serialize(new ECCResult(new List<CustomerContract>())));
        return response;
            
        }catch(Exception e){
            throw new GenericException('ER0071',true); //throwing exception - Error in calling ECC API
        }
       
    }
    
    /** 
* @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
* @param  recordList pass a list of objects
* @return : List<Object>
*/
    public List<Object> generateRequest(List<Object> recordList) {
        return NULL;
    }
    
    /**
    * @description Perform DML
    **/
    public static void performDML(){
        if(utilityInstance != null){
        	utilityInstance.save();
        }
    }
    
    /**
* @description wrapper for details for Object
*/
    public class CSRequestWrapper {
        /* property for holding HPA Number */
        public String HPA_NO;
        public List<String> CLUSTER_ID;
    }
    
    
    /**
* @description wrapper for CustomerContract
*/
    public class CustomerContract {
        /**
        * @description To store the HPA_NO
        */
        public String HPA_NO { get; set; }
        /**
        * @description To store the CHILD_CONTRACT details
        */
        public String CHILD_CONTRACT { get; set; } // Include any additional fields here
      /**
        * @description To store the CONTRACT_TYPE
        */
        public String CONTRACT_TYPE { get; set; }

        /**
        * @description To store the CHILD_CONTRACT_STATUS
        */
        public String CHILD_CONTRACT_STATUS{ get; set; }
        
        /**
        * @description To store the STATUS
        */
        public String STATUS{ get; set; }
        
        /**
        * @description To store the Number_of_Instalment_Pending
        */
        public Integer Number_of_Instalment_Pending{ get; set; }
        
        /**
        * @description To store the remaining_soh
        */
        public Decimal remaining_soh{ get; set; }
        
        /**
        * @description To store the CHILD_CONTRACT_PRDCTY
        */
        public String CHILD_CONTRACT_PRDCTY{ get; set; }
        
        /**
        * @description To store the CHILD_CONTRACT_FUTCNT
        */
        public Integer CHILD_CONTRACT_FUTCNT{ get; set; }
        
        /**
        * @description To store the CHILD_LOAN_SOH
        */
        public Decimal CHILD_LOAN_SOH{ get; set; }
        
       /**
		* @description To store the Role_in_existing_contract
		*/ 
        public String Role_in_existing_contract{ get; set; }
        /**
        * @description To store the SOH Value
        */
        public Decimal SOH;
        /**
        * @description To store the BILL1 Value
        */
        public Decimal BILL1;
        /**
        * @description To store the PRDCTY Value
        */
        public String PRDCTY;
        /**
        * @description To store the FIN_AMOUNT Value
        */
        public Decimal FIN_AMOUNT;
         /**
        * @description To store the CHILD_LOAN_FIN_AMOUNT Value
        */
        public Decimal CHILD_LOAN_FIN_AMOUNT;
         /**
        * @description To store the Minimum_Instalment Value
        */
        public Decimal Minimum_Instalment;
         /**
        * @description To store the CHILD_MINIMUM_INSTALMENT Value
        */
        public Decimal CHILD_MINIMUM_INSTALMENT;
        
    }
}