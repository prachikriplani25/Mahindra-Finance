/**
 * @description       : This class is created to send e-sign request to mahindra rep in case applicant signature fails and are taken manually.
 * In that case we will only send e-sign request to Mahindra Rep.
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 10-10-2023
 * @last modified by  : Rohit Goel
**/
public without sharing class ESignPhysicalDocFlowInvocable {
     /**
    * @description This method is called when Pre-DO verification is completed and checklist records exist with Physical Signed = true and esign status = eSign - failed
    * @author Rohit Goel | 09-10-2023 
    **/
    @InvocableMethod(label='Get Mahindra Rep Signature' 
    description='If Pre-DO Task is completed then we will check if any document checklist exists with is physicalsigned as true then initiate request for mahindra rep signature' category='Notifications')
    public static List<String> getMahindraRepSignature(List<InputVariables> inputVariables) {
        List<String> returnList = new List<String>();
        String HSM_Signature = App_Constants__mdt.getInstance(GlobalConstants.Is_HSM_Signature_Needed_for_Physical_SignAPI).Value__c;
        String response = '';
        if(Test.isRunningTest()){
            HSM_Signature = 'true';
        }
        if(HSM_Signature == 'true')//added if condtion as part of 8606
        {
            for(InputVariables var : inputVariables){
                response ='Success';
                List<Document_Checklist__c> docList = var?.documentChecklist;
                for(Document_Checklist__c doc : docList){
                    doc.eSign_Status__c ='Initiated';
                }
                UPDATE as system docList;
                // RG : We are already checking size in the Flow, hence not checking here.
                // RG : Removed try catch as GenerateDocument Queueable already has try catch
                GenerateDocumentQueueable d = new GenerateDocumentQueueable(var.loanId,GlobalConstants.ACTION_INITIATE_ESIGN,docList[0]);    
                System.enqueueJob(d);
                returnList.add(response);
            }
        }
        else{
            for(InputVariables vars : inputVariables){
                returnList.add(vars.loanId);
            }
        }
        return returnList;
    }
    /**
        * @description Custom Wrapper for Invocable Class inputs
    */
    public class InputVariables{
        @InvocableVariable
        public Id loanId;
        @InvocableVariable
        public List<Document_Checklist__c> documentChecklist;
    }
}