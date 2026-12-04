/**
** @author        Mukund Mundada
** @date          21/02/2024
** @description   Test class for FOSNotificationOnTaskCompletionHandler
** Modification Log:
** Test class : 
** --------------------------------------------------------------------------------------------
** Developer               Date            Story          Description
** --------------------------------------------------------------------------------------------
** Abdul Hussain         21/02/2024        UDBTEY-2236      Initial Version
*/
@isTest
public class QCValidationFrameworkHandlerTest {
    /********************************************************
	* @description To created test data
	*/
    @testSetup
    public static void testSetup(){
        // Create test data
        List<Opportunity> oppList = TestDataFactory.createLoanApplication(1);
        oppList[0].StageName = 'Sanction';
        oppList[0].Sub_Stage__c = 'Credit decision';
        oppList[0].Credit_Approver__c = UserInfo.getUserId();
        insert oppList;
        
        List<BRE_Output__c> breList =  TestDataFactory.createBREOutputRecords(1, oppList[0].Id);
		insert breList;
        
        List<Applicant__c> loanapplicant = TestDataFactory.createLoanApplicant(1,oppList[0].Id);
        loanapplicant[0].Nature_of_Employment__c = 'Manufacturing';
        loanapplicant[0].Loan__c = oppList[0].Id;
        loanapplicant[0].Posidex_Output__c = 'Probable Match';
        loanapplicant[0].CPC_Remarks__c ='19/10/2023, 6:57 pm$Agree with you;19/10/2023, 7:07 pm$Thats final then.;';
        Insert loanapplicant;

        List<Integration_Master__c> integrationMasterList = new List<Integration_Master__c>();

        Integration_Master__c objIntMaster = new Integration_Master__c();
        objIntMaster.Name = GlobalConstants.FOSNotificationMaster;
        objIntMaster.Http_Method__c = 'POST';
        objIntMaster.End_Point_URL__c = 'callout:APIGee_Credentials/fos/notify';
        objIntMaster.Content_Type__c = 'application/json';
        objIntMaster.Mock_Response__c = '{"status": "success"}';
        objIntMaster.Is_Mocked_Response__c = false;
        objIntMaster.Success_Code__c=200;
       
        
        Integration_Master__c objIntMaster2 = new Integration_Master__c();
        objIntMaster2.Name = GlobalConstants.ESIGN_PDF_GENERATION_API;
        objIntMaster2.Http_Method__c = 'POST';
        objIntMaster2.End_Point_URL__c = 'callout:APIGee_Credentials/Esign/v1/generatePdfFromTemplate';
        objIntMaster2.Content_Type__c = 'application/json';
        objIntMaster2.Mock_Response__c = '{"status": "success"}';
        objIntMaster2.Is_Mocked_Response__c = false;
        objIntMaster2.Success_Code__c=200;
        
        List<Integration_Master__c> dmsIntgMasterList = TestDataFactory.createIntegrationMasterAddDMS(1);
        dmsIntgMasterList[0].Is_Mocked_Response__c = false;
        
        integrationMasterList.addAll(dmsIntgMasterList);
        integrationMasterList.add(objIntMaster);
        integrationMasterList.add(objIntMaster2);
        Insert integrationMasterList;
    }

    /**
	* @description To test the Proceed Post Sanction
	*/
    @isTest
    public static void testProceedPostSanction(){

        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Limit 1];
      
        existingApplications.StageName = 'Post Sanction';
        existingApplications.Sub_Stage__c = 'QC Audit';
        existingApplications.Documents_QCRemarks__c='Agreed With CPC';
        existingApplications.Documents_QC_SendBack__c='RC Copy;Agreed With CPC';
        existingApplications.Cash_Flow_Details_QC_SendBack__c='Agreed With CPC';
        update existingApplications;
		
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
       

        List<ValidationFrameworkService.InputVariables> inputVariablesList=new List<ValidationFrameworkService.InputVariables>();
        ValidationFrameworkService.InputVariables inputVariables=new ValidationFrameworkService.InputVariables();
        inputVariables.recId=existingApplications.Id;
        inputVariables.actionName='Proceed';
        inputVariables.stage='Post Sanction';
        inputVariables.subStage='QC Audit';
        inputVariablesList.add(inputVariables);
        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
         QCValidationFrameworkHandler.intitiateAction(inputVariablesList);         
        }
        Test.stopTest();
        
    }
    /**
	* @description To test the Send Back Post Sanction
	*/
    @isTest
    public static void testSendBackPostSanction(){

        Opportunity existingApplications = [SELECT Id, Application_Id__c,StageName,
                                                         CPC_Dedupe_Tasks_Status__c,
                                                         CPC_Post_Sanction_Task_Status__c,
                                                         CPC_Pre_DO_Verification_Task_Status__c,
                                                         CPC_Disbursement_Task_Status__c,CPC_TVR_Task_Status__c
                                                     From Opportunity Limit 1];
      
        existingApplications.StageName = 'Post Sanction';
        existingApplications.Sub_Stage__c = 'QC Audit';
        existingApplications.Documents_QCRemarks__c='Agreed With CPC';
        existingApplications.Documents_QC_SendBack__c='RC Copy;Agreed With CPC';
        existingApplications.Cash_Flow_Details_QC_SendBack__c='Agreed With CPC';
        update existingApplications;
		
        Document_Master__c objDocMaster = new Document_Master__c();
        objDocMaster.Document_Name__c = 'Delivery Order';
        objDocMaster.Document_Id__c = 'DM-000000234';
        objDocMaster.Active__c = true;
        Insert objDocMaster;
       

        List<ValidationFrameworkService.InputVariables> inputVariablesList=new List<ValidationFrameworkService.InputVariables>();
        ValidationFrameworkService.InputVariables inputVariables=new ValidationFrameworkService.InputVariables();
        inputVariables.recId=existingApplications.Id;
        inputVariables.actionName='Send Back';
        inputVariables.stage='Post Sanction';
        inputVariables.subStage='QC Audit';
        inputVariablesList.add(inputVariables);
        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
         QCValidationFrameworkHandler.intitiateAction(inputVariablesList);         
        }
        Test.stopTest();
    }
    /**
	* @description To test the Exception
	*/
    @isTest
    public static void testException(){

        List<ValidationFrameworkService.InputVariables> inputVariablesList=new List<ValidationFrameworkService.InputVariables>();
        ValidationFrameworkService.InputVariables inputVariables=new ValidationFrameworkService.InputVariables();
        
        inputVariablesList.add(inputVariables);
        Test.startTest();
        System.runas(New User(Id = Userinfo.getUserId())){
         QCValidationFrameworkHandler.intitiateAction(inputVariablesList);         
        }
        Test.stopTest();
    }
}