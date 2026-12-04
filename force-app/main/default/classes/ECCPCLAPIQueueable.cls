/**
** @author        Deepesh Bansal 
** @date          13/10/2025
** @description   This class is used for 2 Callouts - ECC, PCL API
** Test class : ECCPCLAPIQueueableTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Deepesh Bansal       13/10/2025       MT-12666    Initial Version
**
*/
public class ECCPCLAPIQueueable implements System.Queueable,Database.AllowsCallouts{

    public RequestWrapper requestWrapper;

    /*
    * @description This is the constructor to assign the Request Wrapper.
    **/
    public ECCPCLAPIQueueable(RequestWrapper requestWrapper){
        this.requestWrapper = requestWrapper;
    }

    /**
    * @description This method Queueble's Execute methods calls performs.   
    * @author Deepesh Bansal | 13/10/2025
    * @param qtx 
    **/
    public void execute(QueueableContext qtx){
        String validateRequest;
        try{
            validateRequest = validateRequest(requestWrapper);
            if(validateRequest == null){
                makeAPICalls(requestWrapper);
            }
        } catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
    }

    /*
    * @description This method processes the request do validation and needful actions.
    **/
    public static string validateRequest(RequestWrapper requestWrapper){
        if(requestWrapper == null){
            return 'No Details are passed in the request';
        } else if(requestWrapper.loanApplicationId == null || requestWrapper.loanApplicationId == ''){
            return 'No Loan Application Id is passed in the request';
        } else{
            requestWrapper.loanApplication = [SELECT Id, Parent_Contract_Number__c, BE_Code__c FROM Opportunity WHERE Id =: requestWrapper.loanApplicationId WITH SYSTEM_MODE];
            return null;
        }
    }

    /**
    * @description This method is used to update the records with the Gethered Details.   
    * @author Deepesh Bansal | 13/10/2025
    * @param 
    **/
    public static void updateRecords(IntegrationsResponseWrapper responseWrapper){
        Map<String, PCLAPIHandler.SinglePCLResponse> pclContractResponseMap = new Map<String, PCLAPIHandler.SinglePCLResponse>();
        Map<String, ECCAPIResponseWrapper.cls_data> eccResponseMap = new Map<String, ECCAPIResponseWrapper.cls_data>();
        Map<String, String> pclChargeDetials = new Map<String, String>();
		Set<String> eligibleLiveContractStatusSet = new Set<String>();
        Set<String> eligibleCompletedContractStatusSet = new Set<String>();
        for(String statusValue : System.Label.Eligible_live_contract_status.split(',')){
            if(String.isNotBlank(statusValue)){
                eligibleLiveContractStatusSet.add(statusValue.trim());
            }
        }
        for(String statusValue : System.Label.Eligible_completed_contract_status.split(',')){
            if(String.isNotBlank(statusValue)){
                eligibleCompletedContractStatusSet.add(statusValue.trim());
            }
        }
        if(responseWrapper?.loanApplication == null && responseWrapper.loanApplicationId != null && responseWrapper.loanApplicationId != ''){
            responseWrapper.loanApplication = [SELECT Id, Parent_Contract_Number__c, BE_Code__c FROM Opportunity WHERE Id =: responseWrapper.loanApplicationId WITH SYSTEM_MODE];
        }

        if(responseWrapper?.latestPCLResponseWrapper != null && responseWrapper.latestPCLResponseWrapper.statusCode == 200 && !String.isblank(responseWrapper.latestPCLResponseWrapper.response)){
            List<PCLAPIHandler.SinglePCLResponse> pclResponseList = (List<PCLAPIHandler.SinglePCLResponse>) JSON.deserialize((String)responseWrapper.latestPCLResponseWrapper.response, List<PCLAPIHandler.SinglePCLResponse>.class);
            for(PCLAPIHandler.SinglePCLResponse pclResponse : pclResponseList){
                if(!pclContractResponseMap.containsKey(pclResponse.contract_number)){
                    pclContractResponseMap.put(pclResponse.contract_number, pclResponse);
                }
                for(PCLAPIHandler.chargeTypes charge : pclResponse.chargeTypes){
                    if(!pclChargeDetials.containsKey(pclResponse.contract_number + '-' + charge.chargeDescription)){
                        pclChargeDetials.put(pclResponse.contract_number + '-' + charge.chargeDescription, charge.chargeAmount);
                    }                
                }
            }
        }

        if (responseWrapper?.latestECCResponseWrapper != null && responseWrapper.latestECCResponseWrapper.statusCode == 200 && !String.isblank(responseWrapper.latestECCResponseWrapper.response)) {
            ECCAPIResponseWrapper eccResponse = (ECCAPIResponseWrapper) System.JSON.deserialize(responseWrapper.latestECCResponseWrapper.response, ECCAPIResponseWrapper.class);
            for(ECCAPIResponseWrapper.cls_data eccResponseNode : eccResponse.data){
                if(!eccResponseMap.containsKey(eccResponseNode.HPA_NO)){
                    eccResponseMap.put(eccResponseNode.HPA_NO, eccResponseNode);
                }
            }
        }

        List<Parent_Child_Contract_Detail__c> parentContractDetails = new List<Parent_Child_Contract_Detail__c>();
        parentContractDetails = [SELECT Id, Sanctioned_Loan_Amount__c,Instalment_Amount__c,Is_Child__c, SOH_Balance__c, SOH_Paid__c, Installment_Due_Date__c, Principal_Outstanding__c, 
                                                                AFC__c, CRA__c, Contract_Number__c, 
                                                                Frequency__c, Customer_AIR__c, Loan_Tenure__c, Asset_Finance_Amount__c, Closure_Value__c, No_of_Pending_Installments__c, 
                                                                Pending_Installment_Amount__c, Peak_DPD_In_Days__c, Current_DPD_In_Days__c, Customer_Segmentation__c, Contract_Status__c, Received_Contract_Status__c 
                                                                 FROM Parent_Child_Contract_Detail__c
                                                                 WHERE Loan_Application__c =: responseWrapper.LoanApplication.Id AND Contract_Number__c IN :pclContractResponseMap.keySet()
                                								 WITH SYSTEM_MODE 
                                                                 ORDER BY Createddate DESC ];
        
        for(Parent_Child_Contract_Detail__c pccdRecord : parentContractDetails){
            PCLAPIHandler.SinglePCLResponse currentPCLResponse = pclContractResponseMap.get(pccdRecord.Contract_Number__c);
            ECCAPIResponseWrapper.cls_data currentECCResponse = eccResponseMap.get(pccdRecord.Contract_Number__c);
            pccdRecord.Principal_Outstanding__c = pclChargeDetials.get(pccdRecord.Contract_Number__c + '-Principal Outstanding - Intervening Charges') != null ? Decimal.valueOf(pclChargeDetials.get(pccdRecord.Contract_Number__c + '-Principal Outstanding - Intervening Charges')) : null;
            pccdRecord.AFC__c = pclChargeDetials.get(pccdRecord.Contract_Number__c + '-NET AFC') != null ? Decimal.valueOf(pclChargeDetials.get(pccdRecord.Contract_Number__c + '-NET AFC')) : null;
            pccdRecord.CRA__c = pclChargeDetials.get(pccdRecord.Contract_Number__c + '-Memo - Cheque Return Charges') != null ? Decimal.valueOf(pclChargeDetials.get(pccdRecord.Contract_Number__c + '-Memo - Cheque Return Charges')) : null;
            pccdRecord.SOH_Balance__c = Decimal.valueOf(currentECCResponse.SOH);
            pccdRecord.SOH_Paid__c = Decimal.valueOf(currentECCResponse.remaining_soh);
            pccdRecord.Installment_Due_Date__c = formatDateddMMyyyy(currentECCResponse.DUE_DATE);
            pccdRecord.Frequency__c = currentECCResponse.PRDCTY;
            pccdRecord.Customer_AIR__c = Decimal.valueOf(currentECCResponse.ACC_IRR);
            pccdRecord.Loan_Tenure__c = Decimal.valueOf(currentECCResponse.TENURE);
            pccdRecord.Asset_Finance_Amount__c = Decimal.valueOf(currentECCResponse.FIN_AMOUNT);
            pccdRecord.Closure_Value__c = Decimal.valueOf(currentPCLResponse.closureAmount);
            pccdRecord.No_of_Pending_Installments__c = Decimal.valueOf(currentECCResponse.Number_of_Instalment_Pending);
            pccdRecord.Pending_Installment_Amount__c = Decimal.valueOf(currentECCResponse.SOH);
            pccdRecord.Peak_DPD_In_Days__c = Decimal.valueOf(currentECCResponse.MAX_DPD);
            pccdRecord.Current_DPD_In_Days__c = Decimal.valueOf(currentECCResponse.AGE_CNT_DPD);
            pccdRecord.Customer_Segmentation__c = currentECCResponse.CUSTOMER_SEGMENT;
            //pccdRecord.Contract_Status__c = currentECCResponse.CONTRACT_STATUS;
            pccdRecord.Received_Contract_Status__c = currentECCResponse.CONTRACT_STATUS;
            if(eligibleLiveContractStatusSet.contains(currentECCResponse.CONTRACT_STATUS)){
                pccdRecord.Contract_Status__c = 'L';
            } else if(eligibleCompletedContractStatusSet.contains(currentECCResponse.CONTRACT_STATUS)){
                pccdRecord.Contract_Status__c = 'C';
            }
            pccdRecord.Instalment_Amount__c = Decimal.valueOf(currentECCResponse.Minimum_Instalment);
            pccdRecord.Sanctioned_Loan_Amount__c = Decimal.valueOf(currentECCResponse.FIN_AMOUNT);
            pccdRecord.Contract_Source__c = currentPCLResponse.Source;
        }
        if(parentContractDetails.size() > 0){
            update AS SYSTEM parentContractDetails;
        }
    }               

        /**
    * @description This method is used to format date to yyyy-MM-dd.   
    * @author Deepesh Bansal | 13/10/2025
    * @param 
    **/
    public static date formatDateddMMyyyy(String dateString){
        if(dateString == null){
            return null;
        }
        List<String> parts = dateString.split('-');
        // Rearranged to 'yyyy-MM-dd'
        String reformatted = parts[2] + '-' + parts[1] + '-' + parts[0];
        // Now use Date.valueOf()
        return Date.valueOf(reformatted);

    }

    /**
    * @description This method is used to Make Calls to the PCL and ECC API.   
    * @author Deepesh Bansal | 13/10/2025
    * @param 
    **/
    public static void makeAPICalls(RequestWrapper requestWrapper){
        IntegrationsResponseWrapper responseWrapper = new IntegrationsResponseWrapper();
        if(requestWrapper?.loanApplication == null){
            requestWrapper.loanApplication = [SELECT Id, Parent_Contract_Number__c, BE_Code__c FROM Opportunity WHERE Id =: requestWrapper.loanApplicationId WITH SYSTEM_MODE];
        }
        responseWrapper.loanApplication = requestWrapper.loanApplication;
        if(requestWrapper.callAPI == true){
            responseWrapper.latestECCResponseWrapper = ECCIntegrationAPIHandler.searchCustomerWithHpaOrClusterId(requestWrapper.loanApplication.Parent_Contract_Number__c, requestWrapper.loanApplication.Id,'HPA');
            responseWrapper.latestPCLResponseWrapper = PCLAPIHandler.callPCLAPI(requestWrapper.loanApplication);
        } else if(requestWrapper.pclResponseWrapper == null && requestWrapper.eccResponseWrapper == null){
            responseWrapper.latestECCResponseWrapper = ECCIntegrationAPIHandler.searchCustomerWithHpaOrClusterId(requestWrapper.loanApplication.Parent_Contract_Number__c, requestWrapper.loanApplication.Id,'HPA');
            responseWrapper.latestPCLResponseWrapper = PCLAPIHandler.callPCLAPI(requestWrapper.loanApplication);
        } else if(requestWrapper.eccResponseWrapper == null){
            responseWrapper.latestECCResponseWrapper = ECCIntegrationAPIHandler.searchCustomerWithHpaOrClusterId(requestWrapper.loanApplication.Parent_Contract_Number__c, requestWrapper.loanApplication.Id,'HPA');
        } else if(requestWrapper.pclResponseWrapper == null){
            responseWrapper.latestPCLResponseWrapper = PCLAPIHandler.callPCLAPI(requestWrapper.loanApplication);
        } else{
            responseWrapper.latestECCResponseWrapper = requestWrapper.eccResponseWrapper;
            responseWrapper.latestPCLResponseWrapper = requestWrapper.pclResponseWrapper;
        }

        if(requestWrapper.skipDML == false){
            IntegrationUtility.createChecklist();
        }
        updateRecords(responseWrapper);

    }

    /**
    * @description This Wrapper used to get request parameters.   
    * @author Deepesh Bansal | 13/10/2025
    **/
    public Class IntegrationsResponseWrapper{
        public IntegrationUtility.ResponseWrapper latestPCLResponseWrapper;
        public IntegrationUtility.ResponseWrapper latestECCResponseWrapper;
        public Opportunity loanApplication;
        public String loanApplicationId;
    }

    /**
    * @description This Wrapper used to get request parameters.   
    * @author Deepesh Bansal | 13/10/2025
    **/
    public Class RequestWrapper{
        public String loanApplicationId;
        public Opportunity loanApplication;
        public Boolean callAPI;
        public IntegrationUtility.ResponseWrapper pclResponseWrapper;
        public IntegrationUtility.ResponseWrapper eccResponseWrapper;
        public Boolean skipDML;
    }
}