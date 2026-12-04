/**
** @author        Sayalee Kulkarni
** @date          06/05/2024
** @description   This class is not being used anywhere. Logic is moved to AdditonalValidationService Class.
** Test class :   RCLimitOperationsTest
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Sayalee Kulkarni      06/05/2024       UT-1504      Initial Version
**
*/
public without sharing class RCLimitOperations implements Queueable,Database.AllowsCallouts{
    public static String rcStatus;
    public List<Opportunity> opptyList;
    
    public RCLimitOperations(List<Opportunity> opptyList) {
        this.opptyList = opptyList;
    }
    /**
     * @description This method does callout for every dealer.
     * @param inputVariables  List of Opportunity
	 */
    public static String getRCLimitForRelatedDealers(List<Opportunity> opptyList, Boolean isRetry){
        
        Set<String> opportunityIds = new Set<String>();
        List<Opportunity> opptyToBeUpdated = new List<Opportunity>();
        Map<String,String> dealerCodeAndLoanApplicationId = new Map<String,String>();
        List<String> sendBackTypes = new List<String>{};
        try{
            
            if(!opptyList.isEmpty()){
                
                for(Opportunity currentOppty : opptyList){
                    opportunityIds.add(currentOppty.Id);
                }
                Map<Id, Opportunity> opportunityMap = new Map<Id, Opportunity>(opptyList);

                //Getting all Loan Assets related to all opportunities passed
                for(Loan_Asset__c currentAsset : Utility.getLoanAssetRecords(opportunityIds)){
                    dealerCodeAndLoanApplicationId.put(currentAsset.Loan__c,currentAsset.Dealer_Broker_Code__c);
                }
                /*for(Opportunity currentOpportunity : opportunityMap.values()){
                    Map<String,String> RCAPIResponseWithDealerCode = new Map<String,String>();
                    
                    RCAPIResponseWithDealerCode = RCLimitAPIHandler.callRCLimitAPI(dealerCodeAndLoanApplicationId.get(currentOpportunity.Id),currentOpportunity.Id);

                    if(currentOpportunity.RC_Limit_Check_Date__c == NULL){
                        currentOpportunity.RC_Limit_Check_Date__c = Date.Today();
                    }
                    if(RCAPIResponseWithDealerCode.get(dealerCodeAndLoanApplicationId.get(currentOpportunity.Id)) != NULL){
                        String finalResponseString = RCAPIResponseWithDealerCode.get(dealerCodeAndLoanApplicationId.get(currentOpportunity.Id));
                        
                        RCAPIResponse responseVariable  = (RCAPIResponse)JSON.deserialize(finalResponseString,RCAPIResponse.class);
                        currentOpportunity.RC_Limit_Amount__c =responseVariable.amount;
                        currentOpportunity.RC_Limit_Count__c =responseVariable.count;
                        currentOpportunity.RC_Limit_Days__c =responseVariable.max_Allowable_Lmt_Dys;
                        currentOpportunity.RC_Utilisation_Amount__c =responseVariable.rc_Amt_Pending;
                        currentOpportunity.RC_Utilisation_Count__c =responseVariable.rc_Pending;
                        currentOpportunity.RC_Utilisation_Days__c =responseVariable.aging_Days;
                        currentOpportunity.RC_Dealer_End_Date__c =String.isNotBlank(responseVariable.dealer_End_Date) ? DateTime.valueof(responseVariable.dealer_End_Date) : NULL;
                        
                        if(((responseVariable.rc_Amt_Pending + currentOpportunity.Sanctioned_Loan_Amount__c) <= responseVariable.amount) &&
                           (responseVariable.rc_Pending < responseVariable.count && responseVariable.count>0) &&
                           (responseVariable.aging_Days <= responseVariable.max_Allowable_Lmt_Dys)){
rcStatus = GlobalConstants.RC_LIMIT_AVAILABLE;
                               currentOpportunity.RC_Limit_Status__c = GlobalConstants.RC_LIMIT_AVAILABLE;
                                                                  //  currentOpportunity = FOSNotificationOnTaskCompletionHandler.sendNotificationAndUpdateStage(currentOpportunity,sendBackTypes)[0];
                                
                           }else{
rcStatus = GlobalConstants.RC_LIMIT_NOT_AVAILABLE;
                               currentOpportunity.RC_Limit_Status__c = GlobalConstants.RC_LIMIT_NOT_AVAILABLE;
                                if(!isRetry){
                                    // FOSNotificationOnTaskCompletionHandler.PreDOnotificationToFOS(currentOpportunity,sendBackTypes);
                               }
                           }
                        opptyToBeUpdated.add(currentOpportunity);
                    }
                    
                }*/
                
                if(!opptyToBeUpdated.isEmpty()){
                    Utility.updateLoanApplication(opptyToBeUpdated,0); // Updated as part of MT-4606 story to avoid duplicate do number issue
                    // update AS SYSTEM opptyToBeUpdated;
                }
            }
        }
        catch(Exception ex){
            Log.error(ex, Log.SeverityType.High);
        }
        finally{
            Log.saveLogs();
        }   
return rcStatus;
    }
    
    /**
    * @description This method does callout for every dealer.
    * @param inputVariables  List of Opportunity
    */
        @InvocableMethod(label='RC Limit API' description='To call RC Limit API'  category='Callout')
        public static List<OutputVariables> callRCAPIFromFlow(List<Opportunity> opptyList){
            
            String currentRCStatus;
            List<OutputVariables> outputVariableFlow = new List<OutputVariables>();
            currentRCStatus = getRCLimitForRelatedDealers(opptyList,false);
            OutputVariables currentOutput; 
           
            if(currentRCStatus == GlobalConstants.RC_LIMIT_AVAILABLE){
                currentOutput = new OutputVariables(TRUE, GlobalConstants.RC_LIMIT_FLOW_DISPLAY_MESSAGE_AVAILABLE);
            }else if(currentRCStatus == GlobalConstants.NOT_AVAILABLE){
                currentOutput = new OutputVariables(FALSE, GlobalConstants.RC_LIMIT_FLOW_DISPLAY_MESSAGE_NOT_AVAILABLE);
            }
            outputVariableFlow.add(currentOutput);
            return outputVariableFlow;
    }
        
    /** @description wrapper for output variable to flow */
    public class RCAPIResponse{
        public Decimal amount;
        public String dealer_Code;
        public String dealer_End_Date;
        public Integer rc_Updated;
    	public Integer count;
        public Integer no_Of_Busi_Done;
        public Integer aging_Days;
        public Integer max_Allowable_Lmt_Dys;
        public Integer rc_Pending;
    	public Decimal rc_Amt_Pending;
    }

    public void execute(QueueableContext context) {
        getRCLimitForRelatedDealers(this.opptyList,false);
    }


    /** @description wrapper for output variable to flow */
    public class OutputVariables{
        @InvocableVariable
        public Boolean isRCBalanceAvailable;
        @InvocableVariable
        public String messageToDisplay;
        public OutputVariables(Boolean isRCBalanceAvailable,String messageToDisplay){
            this.isRCBalanceAvailable = isRCBalanceAvailable;
            this.messageToDisplay = messageToDisplay;
        }
    }

}