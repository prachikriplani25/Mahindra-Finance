/**
** @author        Sayalee
** @date         
** @description   Test class for OppHighlightsPanelController
** Modification Log:
** Test class : OppHighlightsPanelControllerTest
**/
@isTest
public class OppHighlightsPanelControllerTest {
    private static final String TEST_APP_ID = 'MT25061900010932';
    private static final String TEST_APP_ID_LIKE = 'MT25061900010932%';

    
    /********************************************************
    * @description To created test data
    */
    @testSetup
    static void setupTestData() {
        //Create Branch
         Branch__c brnch = new Branch__c();
            brnch.Name = 'Mumbai';
            brnch.Branch_Code__c = 'MUM001';
            insert brnch;
        // Create Opportunity
        Opportunity opp = new Opportunity(
            Name = 'MT25061900010932',
            StageName = 'Sanction',
            Sub_Stage__c = 'Deviation',
            FCU_Status__c = null,
            FCU_Required__c = false,
            FCU_Skipped__c = false,
            CPC_Post_Sanction_Task_Status__c = 'Open',
            CPC_Dedupe_Tasks_Status__c = 'Open',
            CPC_Pre_DO_Verification_Task_Status__c = 'Open',
            CPC_Disbursement_Task_Status__c = 'Open',
            CPC1_Entry_TimeStamp__c = DateTime.now().addHours(-1),
            CPC2_Entry_Timestamp__c = DateTime.now().addHours(-1), 
            Lead_Id__c = 'MT25061900010932', 
            Application_Id__c = TEST_APP_ID , 
            DateTimeCreated__c = System.now(), 
            LastModifiedDate__c = System.now(), 
            MMFSL_Executive_Name__c = 'Suresh Velusamy', 
            BE_Code__c = '12345', 
            Branch__c = brnch.Id
        );
        insert opp;
        
        // Create Approval__c record
        Approval__c approval = new Approval__c(
            Loan__c = opp.Id,
            Approval_Status__c = 'Approved',
            Type__c = 'Sanction',
            Stage__c = 'Sanction',
            Sub_Stage__c = 'Deviation',
            Approver__c = UserInfo.getUserId()
        );
        insert approval;
        
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/underwriter',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        // Create Case record for CPC Data
        Case c = new Case(
            Loan_Application__c = opp.Id,
            Loan_Application_Stage__c = 'Post Sanction',
            Type = GlobalConstants.POST_SANCTION_VERIFICATION_CASE_TYPE,
            Status = GlobalConstants.CASE_IN_Progress,
            OwnerId = UserInfo.getUserId()
        );
        insert c;
    }
     /********************************************************
    * @description To test Sanction Approval Sucess
    */ 
    @isTest static void testGetStageWiseData_Sanction_WithNotification() {
      
        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.FCU_Required__c = FALSE;
        update opp;
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assert(result.contains('Underwriter approved the application'));
    }
    
    /********************************************************
    * @description To test Sanction Approval With FOS Notification Failed
    */ 
    @isTest static void testGetStageWiseData_Sanction_WithoutNotification() {
        
        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.FCU_Required__c = FALSE;
        update opp;
        
        List<Integration_Checklist__c> checkList = [SELECT Id FROM Integration_Checklist__c WHERE End_Point__c = 'callback/underwriter'];
        delete checkList;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assert(result.contains('Underwriter approved the application and notification to FOS failed.'));
    }
    
    /********************************************************
    * @description To test Sanction Approval With FCU SendBack
    */ 
    @isTest static void testGetStageWiseData_Sanction_FCU_SendBack() {
    
        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c,FCU_Status__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.FCU_Required__c = TRUE;
        opp.FCU_Skipped__c = FALSE;
        opp.FCU_Status__c = GlobalConstants.FCU_STATUS_SEND_BACK;
        update opp;
        
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/underwriter',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
       // System.assert(result.contains('FCU sent back the application and notification triggered to FOS successfully'));
    }
    
    /********************************************************
    * @description To test Post Sanction CPC Cases Open State
    */
    @isTest static void testGetStageWiseData_PostSanctionCPC_OpenCases() {

        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576;
        opp.FCU_Required__c = false;
        opp.FCU_Status__c = null;
        update opp;

        List<Integration_Checklist__c> existingChk = [SELECT Id FROM Integration_Checklist__c WHERE Loan__c = :opp.Id];
        if(!existingChk.isEmpty()) { delete existingChk; }
        
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('Application is in CPC review pending'));
    }
    
    /********************************************************
    * @description To test Post Sanction CPC Cases Completed State
    */ 
    @isTest static void testGetStageWiseData_PostSanctionCPC_CaseCompleted() {

        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.CPC_Post_Sanction_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_Dedupe_Tasks_Status__c = GlobalConstants.COMPLETED;
        opp.Margin_Amount__c = 6576;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        opp.FCU_Required__c = false;
        opp.FCU_Status__c = null;
        update opp;

        List<Integration_Checklist__c> existingChk = [SELECT Id FROM Integration_Checklist__c WHERE Loan__c = :opp.Id];
        if(!existingChk.isEmpty()) { delete existingChk; }

        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/postsanction',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        //System.assert(result.contains(GlobalConstants.FCU_SKIPPED_MANAGER_NOT_AVAILABLE));
        System.assert(result.contains('CPC approved the application and notification triggered to FOS successfully.'));
    }
    
    /********************************************************
    * @description To test Post Sanction CPC Cases Send Back State
    */  
    @isTest static void testGetStageWiseData_PostSanctionCPC_CaseSendBack() {

        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.CPC_Post_Sanction_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.CPC_Dedupe_Tasks_Status__c = GlobalConstants.COMPLETED;
        opp.Margin_Amount__c = 6576;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        opp.FCU_Required__c = false;
        opp.FCU_Status__c = null;
        update opp;

        List<Integration_Checklist__c> existingChk = [SELECT Id FROM Integration_Checklist__c WHERE Loan__c = :opp.Id];
        if(!existingChk.isEmpty()) { delete existingChk; }

        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/postsanction',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
       // System.assert(result.contains(GlobalConstants.FCU_SKIPPED_MANAGER_NOT_AVAILABLE));
        System.assert(result.contains('CPC sent back the application and notification triggered to FOS successfully.'));
    }
    
    /********************************************************
    * @description To test Post Sanction CPC Cases Send Back State with Notification failed
    */ 
    @isTest static void testGetStageWiseData_PostSanctionCPC_CaseSendBack_NotificationFail() {

        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.CPC_Post_Sanction_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.CPC_Dedupe_Tasks_Status__c = GlobalConstants.COMPLETED;
        opp.Margin_Amount__c = 6576;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        opp.FCU_Required__c = false;
        opp.FCU_Status__c = null;
        update opp;

        List<Integration_Checklist__c> existingChk = [SELECT Id FROM Integration_Checklist__c WHERE Loan__c = :opp.Id];
        if(!existingChk.isEmpty()) { delete existingChk; }

        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/postsanction',
            Http_Status_Code__c = '400'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('CPC sent back the application and notification to FOS failed.'));
    }
    
    /********************************************************
    * @description To test Post Sanction CPC Cases Send Back State with FCU Send Back
    */ 
    @isTest static void testGetStageWiseData_PostSanctionCPC_CaseSendBack_FCUSendBack() {
      
        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.CPC_Post_Sanction_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.CPC_Dedupe_Tasks_Status__c = GlobalConstants.COMPLETED;
        opp.Margin_Amount__c = 6576; 
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        opp.FCU_Required__c = true;
        opp.FCU_Status__c = GlobalConstants.FCU_STATUS_SAMPLED;
        update opp;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        System.debug('SVK1111 result : '+result);
       // System.assert(result.contains(GlobalConstants.PENDING_WITH_FCU));
    }
    
    /********************************************************
    * @description To test Post Sanction CPC Cases Send Back State with QC Audit Sub Stage
    */
    @isTest static void testGetStageWiseData_PostSanctionCPC_QC_WithNotification() {
      
        Opportunity opp = [SELECT Id,StageName,Sub_Stage__c FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_QC_AUDIT;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.CPC_Post_Sanction_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.CPC_Dedupe_Tasks_Status__c = GlobalConstants.COMPLETED;
        opp.Margin_Amount__c = 6576; 
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        opp.FCU_Required__c = true;
        opp.FCU_Skipped__c = FALSE;
        opp.FCU_Status__c = GlobalConstants.FCU_STATUS_SEND_BACK_BY_APPROVER;
        update opp;
        
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/postsanction',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
       // System.assert(result.contains('FCU sent back the application and notification triggered to FOS successfully.'));
    }

    /********************************************************
    * @description To test Pre-Do Approval
    */
    @isTest static void testGetStageWiseData_PreDO_NoApproval() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = 'Pre-DO';
        opp.Sub_Stage__c = 'Validation';
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('No Underwriter Approval for this Application.'));
    }
    
    /********************************************************
    * @description To test Pre-Do Approval With Notification
    */ 
    @isTest static void testGetStageWiseData_PreDO() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = 'Pre-DO';
        opp.Sub_Stage__c = 'Validation';
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
         // Create Approval__c record
        Approval__c approval = new Approval__c(
            Loan__c = opp.Id,
            Approval_Status__c = 'Approved',
            Type__c = GlobalConstants.PRE_DO_APPROVAL,
            Stage__c = 'Pre-DO',
            Sub_Stage__c = 'Deviation',
            Approver__c = UserInfo.getUserId()
        );
        insert approval;
         
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/underwriter',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('Underwriter approved the application and notification triggered to FOS successfully'));
    }
    
    /********************************************************
    * @description To test Pre-Do Approval With Notification Success
    */  
    @isTest static void testGetStageWiseData_PreDO_Approval_Notification_SUCCESS() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = 'Pre-DO';
        opp.Sub_Stage__c = 'Validation';
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
         // Create Approval__c record
        Approval__c approval = new Approval__c(
            Loan__c = opp.Id,
            Approval_Status__c = 'Approved',
            Type__c = GlobalConstants.PRE_DO_APPROVAL,
            Stage__c = 'Pre-DO',
            Sub_Stage__c = 'Deviation',
            Approver__c = UserInfo.getUserId()
        );
        insert approval;
         
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/underwriter',
            Http_Status_Code__c = '400'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('Underwriter approved the application and notification to FOS failed.'));
    }
    
    /********************************************************
    * @description To test Pre-Do Approval Send Back With Notification Success
    */  
    @isTest static void testGetStageWiseData_PreDO_ApprovalSendBack_Notification_SUCCESS() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = 'Pre-DO';
        opp.Sub_Stage__c = 'Validation';
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
         // Create Approval__c record
        Approval__c approval = new Approval__c(
            Loan__c = opp.Id,
            Approval_Status__c = GlobalConstants.SEND_BACK_ACTION,
            Type__c = GlobalConstants.PRE_DO_APPROVAL,
            Stage__c = 'Pre-DO',
            Sub_Stage__c = 'Deviation',
            Approver__c = UserInfo.getUserId()
        );
        insert approval;
         
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'callback/underwriter',
            Http_Status_Code__c = '400'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('Underwriter sent back the application and notification to FOS failed.'));
    }
    
    /********************************************************
    * @description To test CPC Cases in Open State
    */ 
    @isTest static void testGetStageWiseData_PreDO_CPC() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.STAGE_PRE_DO;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.POSIDEX_TASK_STATUS_OPEN;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.POSIDEX_TASK_STATUS_OPEN;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
        // Create Case record for CPC Data
        Case c = new Case(
            Loan_Application__c = opp.Id,
            Loan_Application_Stage__c = GlobalConstants.STAGE_PRE_DO,
            Type = GlobalConstants.PRE_DO_VERIFICATION_CASE_TYPE,
            Status = GlobalConstants.CASE_IN_Progress,
            OwnerId = UserInfo.getUserId()
        );
        insert c;
       
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('Application is in CPC review pending'));
    }
    /********************************************************
    * @description To test CPC Cases in Send Back State with Notification Failed
    */
    @isTest static void testGetStageWiseData_PreDO_CPC_SendBack_Failed() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.STAGE_PRE_DO;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
       
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'sf-callback/pre-do',
            Http_Status_Code__c = '400'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('CPC sent back the application and notification to FOS failed.'));
    }
    
    /********************************************************
    * @description To test CPC Cases in Send Back State with Notification Success
    */
    @isTest static void testGetStageWiseData_PreDO_CPC_SendBack_Success() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.STAGE_PRE_DO;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.SEND_BACK_ACTION;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
       
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'sf-callback/pre-do',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('CPC sent back the application and notification triggered to FOS successfully.'));
    }
    
    /********************************************************
    * @description To test CPC Cases in Completion State with Notification Success
    */
    @isTest static void testGetStageWiseData_PreDO_CPC_Completion_Success() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.STAGE_PRE_DO;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
       
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'sf-callback/pre-do',
            Http_Status_Code__c = '200'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('CPC approved the application and notification triggered to FOS successfully.'));
    }
    
     /********************************************************
    * @description To test CPC Cases in Completion State with Notification Failure
    */
    @isTest static void testGetStageWiseData_PreDO_CPC_Completion_Failed() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.STAGE_PRE_DO;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
       
        // Create Integration_Checklist__c record
        Integration_Checklist__c checklist = new Integration_Checklist__c(
            Loan__c = opp.Id,
            End_Point__c = 'sf-callback/pre-do',
            Http_Status_Code__c = '400'
        );
        insert checklist;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('CPC approved the application and notification to FOS failed.'));
    }
    
    /********************************************************
    * @description To test CPC Cases in Completion State with No Notification 
    */
    @isTest static void testGetStageWiseData_PreDO_CPC_Completion_No_Notification() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.STAGE_PRE_DO;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('FOS Notification is not yet triggered.'));
    }
    
    /********************************************************
    * @description To test Do Issuance Stage with DO Issued Sub Stage
    */ 
    @isTest static void testGetStageWiseData_DoIssuance_DOIssued() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.DO_ISSUANCE;
        opp.Sub_Stage__c = GlobalConstants.DO_ISSUED_SUB_STAGE;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, opp.Sub_Stage__c, opp.Id);
        Test.stopTest();
        
        System.assert(result.contains('DO is issued for this application!'));
    }
    
    /********************************************************
    * @description To test Do Issuance Stage
    */
    @isTest static void testGetStageWiseData_DoIssuance_DOGeneration() {
       
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        opp.StageName = GlobalConstants.DO_ISSUANCE;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        opp.CPC_Pre_DO_Verification_Task_Status__c = GlobalConstants.COMPLETED;
        opp.CPC_Disbursement_Task_Status__c = GlobalConstants.COMPLETED;
        opp.Deferral_Deviation_Sanction_Verified__c = true;
        update opp;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(opp.StageName, '', opp.Id);
        Test.stopTest(); 
        
        System.assertEquals(result,'DO Issuance in progress.');
    }
    @isTest
    static void testSanction_PendingWithApprover() {
        
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        
        Approval__c appr = new Approval__c(
            Loan__c = opp.Id,
            Approval_Status__c = 'Submitted',
            Type__c = GlobalConstants.SANCTION_STAGE,
            Approver__c = UserInfo.getUserId(),
            Stage__c = 'Sanction',
            Sub_Stage__c = 'Deviation'
        );
        insert appr;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(
            GlobalConstants.SANCTION_STAGE,
            '',
            opp.Id
        );
        Test.stopTest();
       
        System.assert(result.contains(GlobalConstants.APPLICATION_PENDING_FOR_APPROVAL));
    }
    
    @isTest
    static void testPostSanction_PendingWithFCU() {
        
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_CPC_VERIFICATION;
        opp.FCU_Required__c = true;
        opp.FCU_Skipped__c = false;
        opp.FCU_Status__c = null;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        update opp;
        
        // Remove checklist if exists
        List<Integration_Checklist__c> chk =
            [SELECT Id FROM Integration_Checklist__c WHERE Loan__c = :opp.Id];
        if(!chk.isEmpty()){
            delete chk;
        }
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(
            opp.StageName,
            opp.Sub_Stage__c,
            opp.Id
        );
        Test.stopTest();
        
       // System.assert(result.contains(GlobalConstants.APPLICATION_PENDING_FOR_CPC_APPROVAL));
    }
    
    
    @isTest
    static void testPostSanction_QC_Normal() {
        
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];
        
        opp.StageName = GlobalConstants.POST_SANCTION_STAGE;
        opp.Sub_Stage__c = GlobalConstants.STAGE_QC_AUDIT;
        opp.FCU_Required__c = false;
        opp.Sanctioned_Loan_Amount__c = 23545;
        opp.Cash_Flow_Collectible__c = 'No';
        opp.Margin_Collectible__c = 'No';
        opp.Margin_Amount__c = 6576; 
        update opp;
        
        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(
            opp.StageName,
            opp.Sub_Stage__c,
            opp.Id
        );
        Test.stopTest();
        
        System.assert(result.contains(GlobalConstants.APPLICATION_PENDING_FOR_QC_APPROVAL));
    }
    @isTest
    static void testDefaultStage() {

        Opportunity opp = [SELECT Id FROM Opportunity WHERE Application_Id__c = :TEST_APP_ID LIMIT 1];

        Test.startTest();
        String result = OppHighlightsPanelController.getStageWiseData(
            'Random Stage',
            'Random SubStage',
            opp.Id
        );
        Test.stopTest();

        System.assert(result.contains(GlobalConstants.NO_ACTION_PENDING_FROM_SFDC));
    }


    
}