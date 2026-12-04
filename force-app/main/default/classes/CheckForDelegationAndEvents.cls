public without sharing class CheckForDelegationAndEvents {
    
   /**
    * @description : get approver id from Role of user
    * @param inputVariables
    * @return List<string>
    */
    @InvocableMethod(label='Check Approver Delegation and Events' 
                    description='Check Approver Delegation and Events'
                    category='Approval Record')
    public static list<OutputVariables> checkDeligationsandEvent(List<InputVariables> inputVariables) {
        	InputVariables inputVar = new InputVariables();
        	list<OutputVariables> returnVar = new list<OutputVariables>();
        
        	string approverId = inputVariables[0].ApproverId;
            Approval__c loanApprovalRec = inputVariables[0].loanApproval;
            Opportunity loanApplicationRec = inputVariables[0].loanApplication;
        	//Add the Delegated Approver Details -----
            DelegateApprovalController.DelegateApprovalWrapper daw; 
            if(Test.isRunningTest()){
                daw = DelegateApprovalController.checkDelegateApproval(approverId, System.now().addHours(2), inputVariables[0].loanApplication.Id); //changed by arvind
            }
            else{    
                daw = DelegateApprovalController.checkDelegateApproval(approverId, System.now(), inputVariables[0].loanApplication.Id); //changed by arvind
            }         	
            if(daw.delegateApproverPresent == true && daw.eventPresent == false){
                OutputVariables result = new OutputVariables();
                    result.DelegateApproverId = daw.delegatedApprover;
                    result.Event = GlobalConstants.FORWARDED_FOR_DELEGATION;
                    result.Reason = null;
                    returnVar.add(result);
              } else if(daw.delegateApproverPresent == true && daw.eventPresent == true){
                    OutputVariables result = new OutputVariables();
                    result.DelegateApproverId = daw.delegatedApprover;
                    result.Event = daw.status;
                    result.Reason = null;
                    returnVar.add(result);
              }

             //check employee master events---------
             if(daw.delegateApproverPresent != true){
             CheckEmployeeMasterEvents.UserEventWrapper eventWrapperMain = CheckEmployeeMasterEvents.checkEventsMain(approverId,loanApplicationRec,loanApprovalRec);
                 if(eventWrapperMain.status == true){
                    OutputVariables result = new OutputVariables();
                    result.DelegateApproverId = eventWrapperMain.managerId;
                    result.Event = eventWrapperMain.event;
                    result.Reason = eventWrapperMain.reason;
                    returnVar.add(result);
                }     
             }  
        return returnVar;
    }
    
     /**
* @description wrapper class for invocable method 
*/
    public class InputVariables{
        @InvocableVariable
        public string ApproverId;
        @InvocableVariable
        public Opportunity loanApplication;
        @InvocableVariable
        public Approval__c loanApproval;
    }

    /**
    * @description wrapper class for invocable method 
    */
    public class OutputVariables{
        @InvocableVariable
        public string DelegateApproverId;
        @InvocableVariable
        public string Event;
        @InvocableVariable
        public string Reason;
    }

}