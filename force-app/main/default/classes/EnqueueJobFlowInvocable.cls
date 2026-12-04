/**
 * @description       : Flow Invocable Class for Queueable 
 * @author            : Rohit Goel
 * @group             : 
 * @last modified on  : 31-01-2024
 * @last modified by  : Rohit Goel
**/
public with sharing class EnqueueJobFlowInvocable {
    @InvocableMethod(label='Invoke Queueable Class' 
    description='Invoking the Queueable class based on class name provided.' category='Notifications')
    
    /**
    * @description Enqueue job 
    * @author Rohit Goel | 29-01-2024 
    * @param inputVariables 
    * @return List<String> 
    **/
    public static List<String> enqueueJob(List<InputVariables> inputVariables) {
        String response ='Success';
        String jobId ;
        if(inputVariables[0].className == 'InvokeTALMSAPIQueueable'){
            jobId = System.enqueueJob(new InvokeTALMSAPIQueueable(inputVariables[0].loanId,0));    
        } 
        if(inputVariables[0].className == 'InvokeIBTClosureAPIQueueable'){
            jobId = System.enqueueJob(new InvokeIBTClosureAPIQueueable(inputVariables[0].loanId,0));    
        } 
        return new List<String>{jobId};
    }
    /**
        * @description Custom Wrapper for Invocable Class inputs
    */
    public class InputVariables{
        @InvocableVariable
        public Id loanId;
        @InvocableVariable
        public String className;
    }
}