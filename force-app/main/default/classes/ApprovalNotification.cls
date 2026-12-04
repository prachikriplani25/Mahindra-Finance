/**
** @author        
** @date          07/07/2023
** @description   This class is used to notify FOS for Approval UpDATE
** Test class : ApprovalNotificationTest
**
*/
public class ApprovalNotification {

    // Starts: FOS Notificaiton: Set the approver to integration user if approver is null, so that FOS can send notification to integration user -Amit Sagar
    @TestVisible
    private static final String FOS_DEFAULT_APPROVER_TOGGLE = 'FOS_Default_Approver_Enabled';
    @TestVisible
    private static Boolean fosDefaultApproverEnabledOverride;
    @TestVisible
    private static User cachedIntegrationApprover;
    @TestVisible
    private static Boolean isFosDefaultApproverEnabled() {
        // Allows unit tests to cover enabled and disabled behavior.
        if (Test.isRunningTest() && fosDefaultApproverEnabledOverride != null) {
            return fosDefaultApproverEnabledOverride;
        }
        App_Constants__mdt toggle = App_Constants__mdt.getInstance(FOS_DEFAULT_APPROVER_TOGGLE);
        // Fail closed: missing or invalid configuration means disabled.
        return toggle != null && String.isNotBlank(toggle.Value__c) && toggle.Value__c.trim().toLowerCase() == 'true';
    }

    private static User getIntegrationApprover() {
        if (cachedIntegrationApprover != null) {
            return cachedIntegrationApprover;
        }
        Id integrationUserId = Utility.getIntegrationUser();
        if (integrationUserId == null) {
            return null;
        }
        // List<User> users = [SELECT Id, Name, SAP_ID__c, FirstName, LastName, IsActive FROM User WHERE Id = '00572000006NRP6AAO' 
        List<User> users = [SELECT Id, Name, SAP_ID__c, FirstName, LastName, IsActive FROM User WHERE Id = :integrationUserId 
                            AND IsActive = true
                            WITH SYSTEM_MODE
                            LIMIT 1
        ];

        if (!users.isEmpty()) {
            cachedIntegrationApprover = users[0];
        }
        return cachedIntegrationApprover;
    }
    // Ends: FOS Notificaiton: Set the approver to integration user if approver is null, so that FOS can send notification to integration user -Amit Sagar

    /*******************************************************************************************************
    * @description notifyAprrovalFOS
    * @param  request 
    * @return List<NotificationResult>
    */
	@InvocableMethod(callout=true label='Notify Approval' description='Notify FOS on Approval status update')
    public static List<NotificationResult> notifyAprrovalFOS(List<NotificationRequest> request){
        
        String action = GlobalConstants.ACTION_APPROVAL_UPDATE;
        App_Constants__mdt setting = App_Constants__mdt.getInstance('Approval_Notification_Status');
         List<NotificationResult> resultList = new List<NotificationResult>();
        list<Id> apprIdList = new List<Id>();        
        for(NotificationRequest req : request){
        apprIdList.add(req.approval.Id);
        //parse inputs and variables
        Approval__c approval = req.approval;
        // to get the parent fields referencing in the request
        List<Approval__c> approvals = ApprovalService.getApproval(approval.Id);
        NotificationResult result = new NotificationResult();
        if(approvals !=null && !approvals.isEmpty()){
            approval = approvals[0];
            
            if(setting != null){ 
                List<String> statuses = setting.Value__c.split(',');
                if(statuses.contains(approval.Approval_Status__c)){          
// Starts: FOS Notificaiton: Set the approver to integration user if approver is null, so that FOS can send notification to integration user -Amit Sagar
                    Approval__c approvalForNotification = approval;
                    if (approvalForNotification.Approver__c == null && isFosDefaultApproverEnabled()) {
                        User integrationApprover = getIntegrationApprover();
                        if (integrationApprover != null) {
                            // approvalForNotification = approval.clone(true, true, true, true);
                            approvalForNotification.Approver__c = integrationApprover.Id;
                            // Required because FOS also receives Approver relationship fields.
                            approvalForNotification.putSObject('Approver__r', integrationApprover);
                        }
                    }
                    // Ends: FOS Notificaiton
                    // creating request wrapper
                    DeferralDocumentWrapper deferWrap = new DeferralDocumentWrapper();
                    
                    // deferWrap.approval = approval; // Commented as part of FOS Notification
                    deferWrap.approval = approvalForNotification; // FOS Notification: Use the modified approval record with integration user as approver if original approver is null
                    List<Loan_Approval_Comments__c> loanApprovalComments = ApprovalService.getLoanApprovalComments(approval.Id);
                    deferWrap.loanApprovalComments = loanApprovalComments;

                    // Yash - Pre-sanction AI outcome (Red/Green/Amber/White) for Sanction approvals, so FOS
                    // knows the AI result behind an approval or an SV1 send back.
                    if(approval.Type__c == GlobalConstants.SANCTION){
                        deferWrap.preSanctionAIOutcome = approval.Loan__r?.Pre_Sanction_AI_Outcome__c;
                    }

                    // deferral documents can be sent in pre-sanction and post sanction
                    if(approval.Type__c == GlobalConstants.SANCTION){
                        deferWrap.deferralDocuments = DocumentService.getDeferredDocumentChecklist(approval.Loan__c,approval.Id);
                    }
                    //Pre sanction Verification
                    if(approval.Approval_Status__c == GlobalConstants.SYSTEM_VALIDATION_SEND_BACK){
                         // Create verification wrapper and set common properties
                        VerificationResponseWrapper verificationWrapper = new VerificationResponseWrapper();

                        // Set the Wrapper's Post Sanction Task Status based on send back task types
                        verificationWrapper.status = GlobalConstants.SEND_BACK_ACTION;

                        // Determine status and set conditional properties, if it is send back task, then get the send back fields
                            ValidationFrameworkService.InputVariables inputvar = new ValidationFrameworkService.InputVariables();
                            inputvar.actionName = GlobalConstants.SEND_BACK_ACTION;
                            inputvar.recId = approval.Loan__c;
                            inputvar.stage = GlobalConstants.SANCTION;
                            inputvar.subStage = GlobalConstants.SV1_STAGE;

                            verificationWrapper.objectWrapperList = (List<ObjectWrapper>) JSON.deserialize(
                                JSON.serialize(FOSNotificationOnTaskCompletionHandler.getbjectWrapper(inputvar)),
                                List<ObjectWrapper>.class
                            );
                        // Final Wrapper for Post Sanction Verification
                        deferWrap.preSanctionVerification = verificationWrapper;
                        System.debug('Request : '+ deferWrap);
                    }
                    
                    CustomAPIResponse.RequestInfo requestInfo = new CustomAPIResponse.RequestInfo(approval.Loan__r.Application_Id__c,action);
                    CustomAPIResponse.Data data = new CustomAPIResponse.Data(requestInfo, 'Approval Record Is Updated', new List<Object>{deferWrap}, false);
                    CustomAPIResponse notifyRequest = new CustomAPIResponse(GlobalConstants.SUCCESS,data);
                    result.response = FOSAPIIntegrationHandler.sendNotification(approval.Loan__c, notifyRequest, SALPLWebUtility.getUnderwriterNotificationMaster(approval.Loan__c)); //SN-12738
                    
                    //Insert Sendback history
        			System.enqueueJob(new SendBackHistoryController(JSON.Serialize(deferWrap), GlobalConstants.SANCTION_STAGE,approval.Loan__c));

                }
            }
        }

        resultList.add(result);
        }
         return resultList;
    }
    
    /**
    ** @description   request wrapper
    */
    public class NotificationRequest{
        
        @InvocableVariable
        public Approval__c approval;

    }
    
    /**
    ** @description   response wrapper
    */
    public class NotificationResult{
        @InvocableVariable
        public IntegrationUtility.ResponseWrapper response;
    }

    /**
    ** @description   response wrapper
    */
    public class DeferralDocumentWrapper{
        public  Approval__c approval;
        public  List<Document_Checklist__c> deferralDocuments;
        public  List<Loan_Approval_Comments__c> loanApprovalComments;
        /*property for holding preDOVerification details*/
        public Object preSanctionVerification;  
        /*Yash - property for holding the pre-sanction AI outcome (Red/Green/Amber/White)*/
        public String preSanctionAIOutcome;
    }


    /**
    * @description wrapper for details for Object
    */
    public class VerificationResponseWrapper{
        
        /*property for holding  objectWrapperList*/
        public List<ObjectWrapper> objectWrapperList;
        
        /*property for holding  status*/
        public String status;
       
    }

    /**
    * @description wrapper for details for Object
    */
    public class ObjectWrapper{

        /*property for holding object external Id*/
        public String recordId;

        /*property for holding Object Name*/
        public String objectName;

        /*property for holding list section details */
        public List<SectionWrapper> sectionDetails;
        
        //ADDED AS PART OF AS & BO
        /*property for holding Primary Applicant with with BO/AS is associated*/
        public String primaryApplicantId;

        /*property for holding if this is Primary role with above Primary Applicant*/
        public String primaryRole;
    }

    /**
    * @description wrapper for holding section details
    */
    public class SectionWrapper{

        /*property for holding section name*/
        public String sectionName;

        /*property for holding CPC Remarks for a section*/
        public String CPCRemarks;

        /*property for holding section wise Send Back fields list*/
        public List<String> fieldsList;
    }
}