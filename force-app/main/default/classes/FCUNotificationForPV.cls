public without sharing class FCUNotificationForPV extends IntegrationHandler{

      /** 
* @description : In the method implementation, this list can be typecasted to any inner class list or sObject list
* This will allow more flexibility to pass parameters from multiple object entities wherever applicable
* @param  recordList pass a list of objects
* @return : List<sObject>
*/
    public List<Object> generateRequest(List<Object> recordList){
        return NULL;
    }
        
     @InvocableMethod(label='FCU Notification FOR PV' description='To notify FOS after FCU completion and CPC is Pending'  category='Notifications')
    public static void validateFCUDetails(List<InputVariables> inputVariables) {
        string recordtypeId = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Vehicle_Loan').getRecordTypeId();
        Opportunity oppRecord=new Opportunity ();
        for(InputVariables invars : inputVariables){
            oppRecord= invars.oppRecord;
        }
        // SN-12738 - SALPL Web loans notify the SALPL Web app on FCU cleared and on FCU Send Back
        if(SALPLWebUtility.isSalplWebLoan(oppRecord.Id)){ //SN-12738
            if((oppRecord.FCU_Status__c=='FCU Approved' || oppRecord.FCU_Status__c=='FCU Screened' || oppRecord.FCU_Status__c=='FCU Positive' || oppRecord.FCU_Status__c=='FCU Approval In Progress' || oppRecord.FCU_Status__c==GlobalConstants.FCU_STATUS_SEND_BACK) //SN-12738
               && oppRecord.CPC_Post_Sanction_Task_Status__c!='Completed' && oppRecord.CPC_Dedupe_Tasks_Status__c!='Completed'){ //SN-12738
                sendFCUDetails(oppRecord, GlobalConstants.SALPL_WEB_FCU_NOTIFICATION_MASTER); //SN-12738
            } //SN-12738
            return; //SN-12738
        } //SN-12738
        if((oppRecord.FCU_Status__c=='FCU Approved' || oppRecord.FCU_Status__c=='FCU Screened' || oppRecord.FCU_Status__c=='FCU Positive' || oppRecord.FCU_Status__c=='FCU Approval In Progress') 
           && oppRecord.CPC_Post_Sanction_Task_Status__c!='Completed' && oppRecord.CPC_Dedupe_Tasks_Status__c!='Completed' 
           && oppRecord.RecordTypeId==recordtypeId){
               sendFCUDetails(oppRecord);
           }
    }
    public class InputVariables{
        @InvocableVariable public Opportunity oppRecord;
    }
    
    /**
* @description This method performs the api call
* @param applicant
* @return IntegrationUtility.ResponseWrapper 
**/

    public static void sendFCUDetails(Opportunity oppRecord){
        sendFCUDetails(oppRecord, GlobalConstants.FCU_NOTIFICATION_FOR_PV); //SN-12738
    } //SN-12738

    /**
* @description SN-12738 - performs the api call using the given integration master (FOS or SALPL Web)
* @param oppRecord
* @param masterName
**/
    public static void sendFCUDetails(Opportunity oppRecord, String masterName){ //SN-12738
        List<Integration_Checklist__c> integrationChecklists = new List<Integration_Checklist__c>();
        IntegrationUtility utilityInstance = new IntegrationUtility(String.isNotBlank(masterName) ? masterName : GlobalConstants.FCU_NOTIFICATION_FOR_PV); //SN-12738
        Uuid uuId = new Uuid();  
        Integration_Checklist__c integrationChecklist = new Integration_Checklist__C(Reference_ID__c = uuId.getValue(),
                                                                                     Is_Latest__c = true,
                                                                                     Loan__c = oppRecord.Id) ;
        list<Loan_Approval_Comments__c> approvalComments=[SELECT Comments__c FROM Loan_Approval_Comments__c where Type__c ='FCU' and Loan__c =:oppRecord.Id];
        String approverComments='';
        for(Loan_Approval_Comments__c lac:approvalComments){
            if(!String.isBlank(lac.Comments__c)){
                approverComments+= lac.Comments__c+' | ';   
            }
        }
        utilityInstance.deferDML();
        utilityInstance.requestInstance.checklistRecord = integrationChecklist;
        utilityInstance.requestInstance.contentType = 'application/json';
        String refId = String.valueOf(integrationChecklist?.Reference_ID__c);
        
        LoanApplicationWrapper requestBody = new LoanApplicationWrapper();
        requestBody.Id=oppRecord.Id;
        requestBody.Application_Id = oppRecord.Application_Id__c;
        requestBody.FCU_Status = oppRecord.FCU_Status__c;
        requestBody.FCU_Sampled_Status = oppRecord.FCU_Sampled_Status__c;
        requestBody.FCU_Sampler_Remarks = oppRecord.FCU_Sampler_Remarks__c;
        requestBody.FCU_Vendor_Remarks=oppRecord.FCU_Vendor_Remarks__c;
        requestBody.FCU_Manager_Remarks = oppRecord.FCU_Manager_Remarks__c;
        requestBody.FCU_Action_Date_Time = oppRecord.FCU_Action_Date_Time__c;
        requestBody.FCU_Approver_Remarks = approverComments;
        String finalRequestBody= '{"status":"Success","refId":"' + refId + '","data":{"fcuResponse":'+JSON.serialize(requestBody)+'},"custom_parameter": {"appName": ""}}';
        utilityInstance.requestInstance.request =finalRequestBody;  
        
        IntegrationUtility.ResponseWrapper response = utilityInstance.initiateCallout();
        integrationChecklists.add(response.checklistRecord);
        
        if(!integrationChecklists.isEmpty()){
            upsert as system integrationChecklists;  
        }  
    }
    
    /**
* @description wrapper for holding FCU details
*/
    private class LoanApplicationWrapper{
        
        /*property for holding Id*/
        String Id;
        
        /*property for holding Application Id*/
        String Application_Id;
        
        /*property for holding FCU Status*/
        String FCU_Status;
        
        /*property for holding FCU Sampled Status*/
        String FCU_Sampled_Status;
        
        /*property for holding FCU Sampler Remarks*/
        String FCU_Sampler_Remarks;
        
        /*property for holding FCU Vendor Remarks*/
        String FCU_Vendor_Remarks;
        
        /*property for holding FCU Manager Remarks*/
        String FCU_Manager_Remarks;
        
        /*property for holding FCU Action Date Time*/
        datetime FCU_Action_Date_Time;
        
        /*property for holding FCU Approver Remarks*/
        String FCU_Approver_Remarks;
    }
}