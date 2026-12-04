/**
* @description flow action to call IHM Receipt Integration
* @author Bhavesh Sharma
* @date 13/12/2023
* Test class for IHMReceiptIntegrationHandlerTest
*/
public without sharing class IHMFlowAction {

    /**
    * @description flow action to call IHM Receipt Integration
    * @param input 
    **/
	@InvocableMethod(label='Get IHM Receipts' description='Get Receipts')
    public static void getIHMReceipts(List<input> input){
        Id loanId = input[0].loanId;
        if(loanId != Null){
            IntegrationUtility.ResponseWrapper response = IHMReceiptIntegrationHandler.getIHMReceipts(loanId);
        }
    }
    
    /**
    * @description flow input params
    **/
    public class input{
        @InvocableVariable
        public id loanId;
    }
}